--!strict
-- Kamera third person di atas bahu untuk mouse dan sentuh. Recoil dibaca dari attribute simulasi.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage.Config.Rules)
local Fighters = require(ReplicatedStorage.Fighters)

local OFFSET = Vector3.new(1.8, 0.3, 9) -- Y 0,3 = crosshair sejajar mata dan dekat tinggi laras; X makin dekat ke titik keluar peluru (0,8), makin jarang peluru terhalang tepi dinding; di bawah 1,7 topi lebar menutupi crosshair
local EYE = Vector3.new(0, 1.5, 0)
local MAX_PITCH = math.rad(75)
local FIELD_OF_VIEW = 70
local ZOOM_SPEED = 9
-- Tahan klik kanan lalu scroll: derajat FOV per klik roda, dan batas maju (negatif) dan mundur dari FOV awal
local SCROLL_STEP = 3
local SCROLL_AIM = NumberRange.new(-9, 9)
local SCROLL_FREE = NumberRange.new(-15, 0) -- tanpa senjata; tidak bisa mundur melebihi kamera biasa
local SPRINT_DISTANCE = 4 -- studs kamera mundur saat lari
local SPRINT_BLEND_SPEED = 6
local CAR_OFFSET = Vector3.new(0, 2.5, 16) -- kamera di belakang mobil saat duduk
local FADE_FROM, FADE_TO = 5, 2.5 -- jarak kamera saat badan sendiri mulai memudar dan hilang penuh
local MOUSE_RADIANS = 0.0063 -- per piksel; Delta sudah memuat sensitivitas dari menu Roblox
local TOUCH_RADIANS = 0.007

local player = Players.LocalPlayer
local yaw, pitch = 0, 0
local lastRecoil = 0 -- derajat recoil yang sudah masuk ke pitch
local climb = 0 -- radian recoil yang belum kembali; tarikan pemain ke bawah menguranginya
local BURST_GAP = 0.4 -- detik; peluru yang lebih rapat dari ini satu rentetan (Raptor 0,33)
local origin = 0 -- pitch sebelum peluru pertama rentetan ini
local lastShotAt = 0
local lastCharacter: Model? = nil
local lookTouch: InputObject? = nil
local scrollZoom = 0 -- derajat FOV; kembali 0 saat klik kanan dilepas
local sprint = 0 -- 0 = jalan, 1 = lari penuh
local faded = false

-- CATATAN (getar, 2026-12-30): peredam kamera. Kamera mengikuti laju badan, dan hanya loncatan yang tidak sesuai laju itu
-- (koreksi server, benturan, tepi trotoar) yang disimpan di cameraLag lalu dihabiskan pelan-pelan. Gerak biasa tidak tertinggal.
-- Makin kecil angkanya makin halus, tetapi makin lama kamera kembali tepat di belakang badan.
local SETTLE_WALK, SETTLE_CAR = 14, 7 -- per detik
local MAX_LAG_WALK, MAX_LAG_CAR = 0.8, 2.5 -- studs
local TELEPORT = 6 -- studs dalam satu frame: pindah tempat, jangan diredam
local cameraLag = Vector3.zero
local lastPosition: Vector3? = nil
local lastVelocity = Vector3.zero

local function steadyPosition(position: Vector3, velocity: Vector3, inCar: boolean, deltaTime: number): Vector3
	local before = lastPosition
	local expected = (velocity + lastVelocity) * 0.5 * deltaTime
	lastPosition, lastVelocity = position, velocity
	if not before or (position - before - expected).Magnitude > TELEPORT then
		cameraLag = Vector3.zero
		return position
	end
	cameraLag += before + expected - position
	cameraLag *= math.exp(-(if inCar then SETTLE_CAR else SETTLE_WALK) * deltaTime)
	local limit = if inCar then MAX_LAG_CAR else MAX_LAG_WALK
	if cameraLag.Magnitude > limit then
		cameraLag = cameraLag.Unit * limit
	end
	return position + cameraLag
end

-- Badan sendiri memudar saat kamera terdorong tembok. LocalTransparencyModifier tidak direplikasi,
-- jadi pemain lain tetap melihat badan ini utuh.
local function fadeCharacter(character: Model, distance: number)
	local amount = math.clamp((FADE_FROM - distance) / (FADE_FROM - FADE_TO), 0, 1)
	if amount == 0 and not faded then
		return
	end
	faded = amount > 0
	for _, item in character:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") then
			item.LocalTransparencyModifier = amount
		end
	end
end

local function turn(delta: Vector3, scale: number)
	if player:GetAttribute("MenuOpen") then
		return
	end
	local root = lastCharacter and lastCharacter:FindFirstChild("HumanoidRootPart")
	if root and root:GetAttribute("Aiming") then
		scale *= Rules.Player.AimSensitivity
	end
	yaw -= delta.X * scale
	pitch = math.clamp(pitch - delta.Y * scale, -MAX_PITCH, MAX_PITCH)
	climb = math.max(0, climb - math.max(0, delta.Y * scale))
end

-- Sentuhan di sisi kanan layar menggeser kamera, termasuk yang mulai dari tombol tembak.
UserInputService.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch and not lookTouch then
		if input.Position.X > workspace.CurrentCamera.ViewportSize.X * 0.45 then
			lookTouch = input
		end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input == lookTouch then
		lookTouch = nil
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if input == lookTouch then
		turn(input.Delta, TOUCH_RADIANS)
	elseif input.UserInputType == Enum.UserInputType.MouseMovement then
		turn(input.Delta, MOUSE_RADIANS)
	elseif input.UserInputType == Enum.UserInputType.MouseWheel then
		scrollZoom -= input.Position.Z * SCROLL_STEP -- dibatasi atau dibuang di langkah render
	end
end)

RunService:BindToRenderStep("ShoulderCamera", Enum.RenderPriority.Camera.Value + 1, function(deltaTime: number)
	if player:GetAttribute("Cinematic") then
		return -- ban map, perkenalan tim, dan podium (Controllers/Cinematic)
	end
	local watchedId = player:GetAttribute("SpectateUserId")
	local watched = if watchedId then Fighters.Find(watchedId) else nil -- diisi Controllers/RoundHud setelah mati
	local character = if watched then watched.Character else player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (character and root) then
		return
	end
	if character ~= lastCharacter then
		if lastCharacter then
			fadeCharacter(lastCharacter, math.huge) -- badan yang ditinggalkan kembali utuh
		end
		lastCharacter = character
		lastPosition = nil
		if not watched then
			-- Baru spawn: sesuai arah hadap badan
			local look = root.CFrame.LookVector
			yaw, pitch = math.atan2(-look.X, -look.Z), 0
		end
		lastRecoil = 0
		climb = 0
	end
	local menuOpen = player:GetAttribute("MenuOpen") == true -- menu butuh kursor bebas
	UserInputService.MouseBehavior = if menuOpen then Enum.MouseBehavior.Default else Enum.MouseBehavior.LockCenter
	UserInputService.MouseIconEnabled = menuOpen

	-- Recoil menggeser bidikan ke atas, lalu kembali ke titik awal setelah berhenti menembak.
	-- Yang sudah ditarik turun oleh pemain tidak dikembalikan lagi, jadi bidikan tidak pernah lewat ke bawah titik awal.
	local recoil = root:GetAttribute("RecoilPitch") or 0
	local raisedPitch = math.clamp(pitch + math.rad(recoil - lastRecoil), -MAX_PITCH, MAX_PITCH)
	if recoil > lastRecoil and climb < math.rad(0.1) and os.clock() - lastShotAt > BURST_GAP then
		origin = pitch
	end
	climb = math.clamp(climb + raisedPitch - pitch, 0, math.max(0, raisedPitch - origin))
	pitch = raisedPitch
	if recoil > lastRecoil then
		lastShotAt = os.clock()
	elseif os.clock() - lastShotAt > Rules.Player.RecoilRecovery.Delay then
		local back = climb * (1 - math.exp(-Rules.Player.RecoilRecovery.Speed * deltaTime))
		pitch -= back
		climb -= back
	end
	lastRecoil = recoil
	local seated = character:FindFirstChildOfClass("Humanoid")
	local inCar = seated ~= nil and seated.SeatPart ~= nil
	local pivot = CFrame.new(steadyPosition(root.Position, root.AssemblyLinearVelocity, inCar, deltaTime) + EYE)
		* CFrame.fromOrientation(pitch, yaw, 0)

	local params = RaycastParams.new()
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	params.FilterDescendantsInstances = if seat then { character, seat.Parent } else { character }
	params.RespectCanCollide = true
	-- Efek lari dan roll: kamera mundur perlahan, lalu kembali saat berhenti
	local rolling = time() < (root:GetAttribute("RollEndsAt") or 0)
	local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	local sprinting = humanoid ~= nil and humanoid.WalkSpeed >= Rules.Player.TiredSprintSpeed and speed > 1
	sprint += ((if sprinting or rolling then 1 else 0) - sprint) * (1 - math.exp(-SPRINT_BLEND_SPEED * deltaTime))
	local offset = pivot:VectorToWorldSpace(if seat then CAR_OFFSET else OFFSET + Vector3.new(0, 0, SPRINT_DISTANCE * sprint))
	local wall = workspace:Spherecast(pivot.Position, 0.5, offset, params)

	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	local aiming = root:GetAttribute("Aiming") and not rolling
	local fieldOfView = if aiming then Rules.Player.AimFieldOfView else FIELD_OF_VIEW
	if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) and not menuOpen and not watched then
		local range = if aiming then SCROLL_AIM else SCROLL_FREE
		scrollZoom = math.clamp(scrollZoom, range.Min, range.Max)
	else
		scrollZoom = 0
	end
	fieldOfView += scrollZoom
	camera.FieldOfView += (fieldOfView - camera.FieldOfView) * (1 - math.exp(-ZOOM_SPEED * deltaTime))
	local distance = if wall then wall.Distance else offset.Magnitude
	camera.CFrame = pivot.Rotation + pivot.Position + offset.Unit * distance
	fadeCharacter(character, distance)
end)
