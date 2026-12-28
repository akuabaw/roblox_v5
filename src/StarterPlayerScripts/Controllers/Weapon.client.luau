--!strict
-- Efek senjata semua pemain: jejak peluru dari Muzzle dan gerakan reload. Hanya membaca attribute simulasi.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Animations = require(ReplicatedStorage.Config.Animations)
local Combat = require(ReplicatedStorage.Simulation.Combat)
local TAG = Combat.Tag
local CAR_TAG = require(ReplicatedStorage.Simulation.Vehicle).Tag
local ReloadTiming = require(ReplicatedStorage.Config.Reload)
local Weapons = require(ReplicatedStorage.Config.Weapons)

local KICK_TIME = 0.1 -- detik senjata kembali setelah tersentak
local KICK_BACK = 0.04 -- studs senjata mundur di dalam genggaman; sisanya dari hentakan lengan (Combat.PoseKick)
local KICK_ANGLE = math.rad(0.7) -- moncong naik tiap peluru
local FLASH_TIME = 0.04
local LEFT_HAND_TIME = 0.25 -- detik tangan kiri meraih senjata yang baru dikeluarkan

local shownShots: { [Instance]: number } = {}
local lastShotAt: { [Instance]: number } = {}
local kicks: { [Weld]: number } = {} -- sambungan senjata ke tangan -> waktu peluru terakhir

local function showTracer(from: Vector3, to: Vector3)
	local tracer = Instance.new("Part")
	tracer.Anchored = true
	tracer.CanCollide = false
	tracer.CanQuery = false
	tracer.CanTouch = false
	tracer.CastShadow = false
	tracer.Material = Enum.Material.Neon
	tracer.Color = Color3.fromRGB(255, 220, 120)
	tracer.Size = Vector3.new(0.08, 0.08, (to - from).Magnitude)
	tracer.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -tracer.Size.Z / 2)
	tracer.Parent = workspace
	Debris:AddItem(tracer, 0.05)
end

-- ShotAt tidak menghitung mobil (posisinya beda antara client dan server), jadi jejak dipotong di sini
local function stopAtCar(model: Model, from: Vector3, to: Vector3): Vector3
	local cars = CollectionService:GetTagged(CAR_TAG)
	local own = table.find(cars, Combat.CarOf(model) :: Instance)
	if own then
		table.remove(cars, own)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = cars
	params.RespectCanCollide = true
	local hit = workspace:Raycast(from, to - from, params)
	return if hit then hit.Position else to
end

local function showFlash(muzzle: Attachment)
	local flash = Instance.new("Part")
	flash.Anchored = true
	flash.CanCollide = false
	flash.CanQuery = false
	flash.CanTouch = false
	flash.CastShadow = false
	flash.Material = Enum.Material.Neon
	flash.Color = Color3.fromRGB(255, 210, 90)
	flash.Size = Vector3.one * 0.35
	flash.CFrame = muzzle.WorldCFrame * CFrame.Angles(0, 0, math.random() * math.pi)
	local light = Instance.new("PointLight")
	light.Color = flash.Color
	light.Range = 12
	light.Brightness = 3
	light.Parent = flash
	flash.Parent = workspace
	Debris:AddItem(flash, FLASH_TIME)
end

-- Senjata mundur dan moncongnya naik, lalu kembali. Hanya tampilan; arah peluru tidak berubah.
RunService.RenderStepped:Connect(function()
	for weld, shotAt in kicks do
		local grip = weld.Part0 and weld.Part0:FindFirstChild("RightGripAttachment") :: Attachment?
		local left = math.clamp(1 - (os.clock() - shotAt) / KICK_TIME, 0, 1)
		if grip then
			weld.C0 = grip.CFrame * CFrame.new(0, 0, KICK_BACK * left * left) * CFrame.Angles(KICK_ANGLE * left * left, 0, 0)
		end
		if left == 0 or not grip then
			kicks[weld] = nil
		end
	end
end)

RunService.RenderStepped:Connect(function()
	for _, model in CollectionService:GetTagged(TAG) do
		local root = model:FindFirstChild("HumanoidRootPart")
		local count = root and root:GetAttribute("ShotCount")
		if not (root and count) then
			continue
		end
		local shown = shownShots[model]
		if shown == nil then
			shownShots[model] = count
		elseif count > shown then -- setelah rollback count bisa turun sebentar; jangan gambar ulang
			shownShots[model] = count
			lastShotAt[model] = os.clock()
			local weapons = model:FindFirstChild("Weapons")
			local body = weapons and weapons:FindFirstChild(root:GetAttribute(root:GetAttribute("Slot")))
			local muzzle = body and body:FindFirstChild("Muzzle", true) :: Attachment?
			if muzzle then
				showTracer(muzzle.WorldPosition, stopAtCar(model :: Model, muzzle.WorldPosition, root:GetAttribute("ShotAt")))
				showFlash(muzzle)
			end
			local base = body and body:FindFirstChild("Root")
			local weld = base and base:FindFirstChildOfClass("Weld")
			if weld then
				kicks[weld] = os.clock()
			end
		end
	end
end)

-- Tangan kiri lepas saat lari satu tangan, dan pose bidik pemain lain mengikuti attribute karena TimePosition belum tentu direplikasi.
-- AimPitch datang bertahap per derajat, jadi dihaluskan.
local shownPitch: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
RunService.RenderStepped:Connect(function(deltaTime)
	for _, model in CollectionService:GetTagged(TAG) do
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local handIK = humanoid and humanoid:FindFirstChild("LeftHandIK") :: IKControl?
		if not (humanoid and handIK) then
			continue
		end
		handIK.Enabled = handIK.Target ~= nil and not humanoid:GetAttribute("OneHanded")
		handIK.Weight = if handIK.Enabled then math.min(1, handIK.Weight + deltaTime / LEFT_HAND_TIME) else 0
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if animator and model ~= Players.LocalPlayer.Character then
			local target = humanoid:GetAttribute("AimPitch") or 0
			local pitch = shownPitch[model] or target
			pitch += (target - pitch) * (1 - math.exp(-20 * deltaTime))
			shownPitch[model] = pitch
			for _, name in { "PrimaryAim", "PrimaryAimStand", "SecondaryAim", "SecondaryAimStand" } do
				Combat.PoseAim(animator, name, pitch)
			end
			local root = model:FindFirstChild("HumanoidRootPart")
			local slot = root and root:GetAttribute("Slot") or ""
			local gun = slot ~= "" and Weapons[root:GetAttribute(slot)]
			local since = os.clock() - (lastShotAt[model] or 0)
			if gun and since < 0.4 then
				local stand = animator:GetTrackByAnimationId(Animations[slot .. "AimStand"])
				local hold = slot .. (if stand and stand.IsPlaying then "AimStand" else "Aim")
				Combat.PoseKick(animator, hold, pitch, since, gun.Handling.RecoilVertical)
			end
		end
	end
end)

----------------------------------------------------------------------
-- Reload: magazin lama dilepas dan jatuh, yang baru diambil dari pinggang dan dipasang, lalu dikokang kalau pelurunya habis.
-- Waktunya di Config.Reload. Semua hanya tampilan di client.
-- Magazin yang bergerak adalah salinan; menggeser MagazineJoint asli bentrok dengan rollback Server Authority.
----------------------------------------------------------------------

-- Posisi grip senjata terhadap UpperTorso selama reload: laras naik, magazin menghadap ke kiri
local function gunPose(x: number, y: number, z: number, pitch: number, yaw: number, roll: number): CFrame
	return CFrame.new(x, y, z) * CFrame.fromOrientation(math.rad(pitch), math.rad(yaw), math.rad(roll))
end
-- Hand: geseran target tangan kiri dari magazin, hasil ukur supaya telapak di sisi kirinya
type Pose = {
	Gun: CFrame,
	Hand: Vector3,
	Rack: CFrame?, -- pose saat mengokang
	Handle: string?, -- part yang ditarik tangan kiri
	HandleHand: Vector3?, -- letak telapak terhadap part itu, di ruang senjata
	Moving: { string }, -- part yang ikut mundur
	Travel: number, -- studs part itu mundur
	HipHand: Vector3?, -- seperti Hand, saat magazin masih di pinggang
	Lift: number?, -- studs telapak naik di magazin
	Lock: boolean?, -- bolt terkunci terbuka saat peluru habis, dilepas dengan tamparan telapak kiri (tipe AR)
	Rock: number?, -- derajat magazin diayun ke depan saat dicabut (AK)
}
local RIFLE_GUN = gunPose(0.25, 0.15, -0.8, 15, 40, -35)
local PISTOL_GUN = gunPose(0.25, 0.6, -1, 20, 25, -25)
local PISTOL_HAND = Vector3.new(-0.1, -0.1, 0)
local POSES: { [string]: Pose } = {
	-- AK: kokang di sisi kanan, jadi senjata dimiringkan ke sisi lain dan tangan kiri lewat bawah
	Rifle = {
		Gun = RIFLE_GUN, Hand = Vector3.new(-0.1, 0.15, -0.25), Rock = 28,
		Rack = gunPose(0.3, 0.1, -0.85, 12, 38, 38), Handle = "Bolt", HandleHand = Vector3.new(0.2, 0.12, -0.15),
		Moving = { "Bolt" }, Travel = 0.32,
	},
	Wraith = {
		Gun = RIFLE_GUN, Hand = Vector3.new(-0.1, 0.15, -0.25),
		Lock = true, Rack = gunPose(0.25, 0.1, -0.88, 14, 38, -22), Handle = "Bolt", HandleHand = Vector3.new(-0.3, -0.08, 0.02),
		Moving = { "Bolt" }, Travel = 0.26,
	},
	Warden = {
		Gun = RIFLE_GUN, Hand = Vector3.new(-0.1, 0.15, -0.25),
		Lock = true, Rack = gunPose(0.25, 0.1, -0.88, 14, 38, -22), Handle = "Bolt", HandleHand = Vector3.new(-0.36, -0.1, 0.02),
		Moving = { "Bolt" }, Travel = 0.26,
	},
	-- Bullpup: magazin di belakang grip, jadi laras diangkat tinggi. Kokangnya di kiri depan
	Bastion = {
		Gun = gunPose(-0.05, 0.35, -1.35, 45, 35, -45), Hand = Vector3.new(-0.45, 0, -0.25), Lift = 0.38, HipHand = Vector3.new(-0.1, 0.15, -0.25),
		Rack = gunPose(0.3, 0.1, -0.85, 12, 35, -18), Handle = "ChargingHandle", HandleHand = Vector3.new(-0.16, 0.05, 0),
		Moving = { "ChargingHandle", "Bolt" }, Travel = 0.3,
	},
	-- Pistol: magazin di dalam grip, jadi cukup dimiringkan di depan dada
	Viper = { Gun = PISTOL_GUN, Hand = PISTOL_HAND, Lift = 0.16, Moving = { "Slide" }, Travel = 0.27 },
	Talon = { Gun = PISTOL_GUN, Hand = PISTOL_HAND, Lift = 0.16, Moving = { "Slide", "Optic", "ScopeGlass", "ScopeReticle" }, Travel = 0.27 },
	Raptor = { Gun = PISTOL_GUN, Hand = PISTOL_HAND, Lift = 0.16, Moving = { "Slide" }, Travel = 0.27 },
	Cobra = { Gun = PISTOL_GUN, Hand = PISTOL_HAND, Lift = 0.16, Moving = { "Bolt" }, Travel = 0.2 },
}

local HIP = CFrame.new(-0.62, 0.1, -0.35) * CFrame.Angles(math.rad(-25), 0, math.rad(12)) -- kantong magazin, dari LowerTorso
local PULL = 0.6 -- studs magazin keluar lurus dari lubangnya
local DROP_VELOCITY = Vector3.new(-1.6, -1.5, -0.6) -- terhadap badan: dijatuhkan, bukan dilempar
local DROP_REST, DROP_FADE = 1.2, 0.4 -- detik magazin kosong tergeletak, lalu memudar
local MAGAZINE_PARTS = { "Magazine", "MagRounds" }
local GUN_ARM = { "RightUpperArm", "RightLowerArm", "RightHand" }

type Reload = {
	Grip: Attachment,
	HandIK: IKControl,
	HandTarget: Attachment,
	Limits: { BallSocketConstraint },
	GunTarget: Attachment,
	GunIK: IKControl,
	Copies: { [BasePart]: BasePart }, -- magazin
	Action: { [BasePart]: BasePart }, -- slide, bolt, atau kokang
	Dropped: boolean,
	Empty: boolean, -- peluru habis saat mulai, jadi perlu mengokang
}
local reloads: { [Instance]: Reload } = {} -- key: model senjata yang sedang reload

local function ease(progress: number, from: number, to: number): number
	local t = math.clamp((progress - from) / (to - from), 0, 1)
	return t * t * t * (t * (6 * t - 15) + 10)
end

local function startReload(character: Instance, weapon: Instance, empty: boolean): Reload?
	local grip = weapon:FindFirstChild("GripLeft", true) :: Attachment?
	local torso = character:FindFirstChild("UpperTorso")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local handIK = humanoid and humanoid:FindFirstChild("LeftHandIK") :: IKControl?
	if not (grip and torso and humanoid and handIK and weapon:FindFirstChild("Magazine")) then
		return nil
	end
	local pose = POSES[weapon.Name]
	if not pose then
		return nil
	end
	local function copyParts(names: { string }): { [BasePart]: BasePart }
		local copies: { [BasePart]: BasePart } = {}
		for _, name in names do
			local part = weapon:FindFirstChild(name) :: BasePart?
			if part then
				local copy = part:Clone()
				for _, child in copy:GetChildren() do
					if not child:IsA("SurfaceAppearance") then
						child:Destroy()
					end
				end
				copy.Anchored = true
				copy.LocalTransparencyModifier = 1
				copy.Parent = workspace
				copies[part] = copy
			end
		end
		return copies
	end
	local copies = copyParts(MAGAZINE_PARTS)

	-- Batas sendi bawaan avatar menahan pergelangan kanan, jadi pose reload tidak tercapai.
	-- Lengan kiri tetap dibatasi; tanpa batas, sikunya melompat ke arah tekuk lain.
	local limits: { BallSocketConstraint } = {}
	for _, name in GUN_ARM do
		local part = character:FindFirstChild(name)
		local limit = part and part:FindFirstChildOfClass("BallSocketConstraint")
		if limit then
			limit.LimitsEnabled = false
			table.insert(limits, limit)
		end
	end

	-- Target tangan kiri di badan, bukan di senjata: IK membaca letak senjata sebelum senjata diangkat
	local handTarget = Instance.new("Attachment")
	handTarget.Parent = torso
	handIK.Target = handTarget
	Combat.SetLeftGrip(handIK, false)

	local target = Instance.new("Attachment")
	target.Parent = torso
	local ik = Instance.new("IKControl")
	ik.Type = Enum.IKControlType.Transform
	ik.ChainRoot = character:FindFirstChild("RightUpperArm")
	ik.EndEffector = character:FindFirstChild("RightHand")
	ik.Target = target
	ik.SmoothTime = 0
	ik.Weight = 0
	ik.Parent = humanoid

	local reload: Reload = {
		Grip = grip,
		HandIK = handIK,
		HandTarget = handTarget,
		Limits = limits,
		GunTarget = target,
		GunIK = ik,
		Copies = copies,
		Action = copyParts(pose.Moving),
		Dropped = false,
		Empty = empty,
	}
	reloads[weapon] = reload
	return reload
end

local function stopReload(weapon: Instance, reload: Reload)
	if reload.HandIK.Target == reload.HandTarget then -- server mungkin sudah mengganti ke senjata lain
		reload.HandIK.Target = reload.Grip
	end
	local character = reload.HandIK:FindFirstAncestorOfClass("Model")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	Combat.SetLeftGrip(reload.HandIK, root ~= nil and root:GetAttribute("Slot") == "Primary")
	reload.HandTarget:Destroy()
	for _, limit in reload.Limits do
		limit.LimitsEnabled = true
	end
	reload.GunIK:Destroy()
	reload.GunTarget:Destroy()
	for _, copies in { reload.Copies, reload.Action } do
		for part, copy in copies do
			part.LocalTransparencyModifier = 0
			copy:Destroy()
		end
	end
	reloads[weapon] = nil
end

-- Magazin lama jatuh ke lantai, tergeletak sebentar, lalu hilang
type Drop = { Parts: { [BasePart]: CFrame }, From: CFrame, Velocity: Vector3, At: number, Floor: number, Spin: Vector3 }
local drops: { Drop } = {}

local function dropMagazine(character: Instance, reload: Reload, from: CFrame, velocity: Vector3, magazine: BasePart)
	local parts: { [BasePart]: CFrame } = {}
	for part, copy in reload.Copies do
		if part.Name == "Magazine" then
			local old = copy:Clone()
			old.LocalTransparencyModifier = 0
			old.Parent = workspace
			parts[old] = magazine.CFrame:ToObjectSpace(part.CFrame)
		end
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	local hit = workspace:Raycast(from.Position, Vector3.new(0, -12, 0), params)
	table.insert(drops, {
		Parts = parts,
		From = from,
		Velocity = velocity,
		At = os.clock(),
		Floor = (if hit then hit.Position.Y else from.Position.Y - 12) + magazine.Size.X / 2,
		Spin = Vector3.new(math.random() * 3 + 2, 0, math.random() * 4 - 2),
	})
end

RunService.RenderStepped:Connect(function()
	for index = #drops, 1, -1 do
		local drop = drops[index]
		local age = os.clock() - drop.At
		-- Waktu jatuh sampai lantai, lalu pantulan kecil
		local fall, speed, gravity = drop.From.Position.Y - drop.Floor, -drop.Velocity.Y, workspace.Gravity * 0.4
		local landAt = (-speed + math.sqrt(speed * speed + 2 * gravity * math.max(0, fall))) / gravity
		local t = math.min(age, landAt)
		local after = math.clamp((age - landAt) / 0.22, 0, 1)
		local slide = Vector3.new(drop.Velocity.X, 0, drop.Velocity.Z) * (t + 0.08 * (1 - (1 - after) ^ 2))
		local height = if age < landAt then fall - speed * t - gravity / 2 * t * t else 0.35 * 4 * after * (1 - after)
		local position = Vector3.new(drop.From.Position.X, drop.Floor + height, drop.From.Position.Z) + slide
		local tumbling = drop.From.Rotation * CFrame.Angles(drop.Spin.X * t, 0, drop.Spin.Z * t)
		-- Rebah: sisi tipis magazin (sumbu X) tegak lurus lantai
		local forward = tumbling.UpVector * Vector3.new(1, 0, 1)
		forward = if forward.Magnitude > 0.05 then forward.Unit else Vector3.zAxis
		local flat = CFrame.fromMatrix(Vector3.zero, Vector3.yAxis, forward)
		local rotation = tumbling:Lerp(flat, 1 - (1 - after) ^ 3)
		local fade = math.clamp((age - landAt - DROP_REST) / DROP_FADE, 0, 1)
		for part, offset in drop.Parts do
			part.CFrame = (rotation + position) * offset
			part.LocalTransparencyModifier = fade
			if fade >= 1 then
				part:Destroy()
			end
		end
		if fade >= 1 then
			table.remove(drops, index)
		end
	end
end)

local function poseReload(character: Instance, weapon: Instance, reload: Reload, stage: number, spec: ReloadTiming.Spec)
	local base = reload.Grip.Parent :: BasePart
	local weld = base:FindFirstChildOfClass("Weld")
	local magazine = weapon:FindFirstChild("Magazine") :: BasePart?
	local upper = character:FindFirstChild("UpperTorso") :: BasePart?
	local lower = character:FindFirstChild("LowerTorso") :: BasePart?
	local hand = character:FindFirstChild("LeftHand") :: BasePart?
	if not (weld and magazine and upper and lower and hand) then
		return
	end
	local pose = POSES[weapon.Name]
	local function pulse(at: number, rise: number, fall: number): number
		return ease(stage, at - rise, at) - ease(stage, at, at + fall)
	end

	-- Senjata: tidak pernah diam. Tertarik saat magazin dicabut, turun sedikit saat tangan kiri mengambil yang baru,
	-- naik menyambut, terhentak saat magazin masuk dan saat kokang ditarik serta dilepas
	local racking = if reload.Empty and pose.Rack then ease(stage, spec.RackFrom, spec.Pull) - ease(stage, spec.Release + 0.02, 1) else 0
	local tug = if spec.Pistol then 0 else pulse(spec.Out + 0.06, 0.05, 0.08)
	local flick = if spec.Pistol then pulse(spec.Drop, 0.06, 0.12) else 0
	local waiting = ease(stage, spec.Drop, spec.Take) - ease(stage, spec.Take + 0.04, spec.Align)
	local seated = pulse(spec.Seat + 0.01, 0.025, 0.09)
	local pulling = if reload.Empty and not (spec.Pistol or pose.Lock) then ease(stage, spec.Pull, spec.Release) - ease(stage, spec.Release, spec.Release + 0.04) else 0
	local snapped = if reload.Empty then pulse(spec.Release + 0.015, 0.012, 0.08) else 0
	local sway = CFrame.Angles(math.sin(stage * 19) * 0.012, math.sin(stage * 13 + 1) * 0.015, math.sin(stage * 16 + 2) * 0.012)
	local gun = pose.Gun
	if pose.Rack then
		gun = gun:Lerp(pose.Rack, racking)
	end
	gun = gun * sway
		* CFrame.new(0, 0.09 * seated - 0.07 * tug - 0.06 * waiting, 0.1 * pulling - 0.06 * snapped)
		* CFrame.Angles(
			math.rad(6 * seated - 7 * tug - 5 * waiting + 3 * pulling - 4 * snapped + 5 * flick),
			math.rad(3 * waiting),
			math.rad(-7 * waiting - 14 * flick + 5 * seated)
		)
	reload.GunTarget.CFrame = gun * weld.C1 * weld.C0:Inverse()
	reload.GunIK.Weight = ease(stage, 0, 0.15) - ease(stage, spec.RackTo, 1)

	-- Magazin: keluar lurus mengikuti lubangnya, dilepas, lalu yang baru datang dari pinggang dan masuk lurus
	local inserted = magazine.CFrame
	local function rail(distance: number, rock: number): CFrame
		local pivot = CFrame.new(0, magazine.Size.Y / 2, -magazine.Size.Z / 2)
		return inserted * CFrame.new(0, -distance, 0) * pivot * CFrame.Angles(math.rad(rock), 0, 0) * pivot:Inverse()
	end
	local rock = pose.Rock or 0
	local out = ease(stage, spec.Out, spec.Out + 0.09)
	local oldAt = rail(PULL * ease(stage, spec.Out + 0.02, spec.Out + 0.11), rock * out)
	local gripDown = CFrame.new(0, -magazine.Size.Y * 0.35 + (pose.Lift or 0), 0)
	local reach = magazine.Size.Y * 0.2 -- sebelum masuk penuh berhenti sesaat, lalu didorong
	local distance = PULL + 0.15 - (PULL + 0.15 - reach) * ease(stage, spec.Align - 0.03, spec.Seat - 0.03) - reach * ease(stage, spec.Seat - 0.025, spec.Seat)
	local newRail = rail(distance, rock * (1 - ease(stage, spec.Align, spec.Seat)))
	local hip = lower.CFrame * HIP
	local rising = ease(stage, spec.Take, spec.Align)
	local newAt = hip:Lerp(newRail, rising) + upper.CFrame:VectorToWorldSpace(Vector3.new(-0.2, 0, -0.25)) * math.sin(math.pi * rising)

	-- Tangan kiri: titik pegang di badan bagian atas, berpindah lewat lengkung
	local function handAt(cframe: CFrame, lifted: number): Vector3
		return upper.CFrame:PointToObjectSpace((cframe * gripDown).Position) + (pose.HipHand or pose.Hand):Lerp(pose.Hand, lifted)
	end
	local gripAt = upper.CFrame:PointToObjectSpace(reload.Grip.WorldPosition)
	local target: Vector3
	if stage < spec.Drop then
		if spec.Pistol then
			target = gripAt:Lerp(handAt(hip, 0), ease(stage, 0.02, spec.Take - 0.02))
		else
			target = gripAt:Lerp(handAt(oldAt, 1), ease(stage, 0, spec.Out - 0.01))
		end
	elseif stage < spec.Take then
		local from = if spec.Pistol then gripAt else handAt(oldAt, 1)
		local go = if spec.Pistol then ease(stage, 0.02, spec.Take - 0.02) else ease(stage, spec.Drop - 0.01, spec.Take - 0.01)
		target = from:Lerp(handAt(hip, 0), go) + Vector3.new(-0.2, 0, -0.1) * math.sin(math.pi * go)
	else
		target = handAt(newAt, rising)
	end
	if stage > spec.Seat then
		local handle = pose.Handle and weapon:FindFirstChild(pose.Handle) :: BasePart?
		if reload.Empty and handle and not spec.Pistol then
			local move = if pose.Lock
				then Vector3.new(-0.28 * (1 - ease(stage, spec.Release - 0.04, spec.Release)) - 0.12 * ease(stage, spec.Release + 0.01, spec.RackTo), 0, 0) -- mengambil ancang-ancang, lalu menampar
				else Vector3.new(0, 0, pose.Travel * (ease(stage, spec.Pull, spec.Release - 0.005) + 0.35 * ease(stage, spec.Release - 0.005, spec.RackTo)))
			local back = base.CFrame.Rotation * ((pose.HandleHand or Vector3.zero) + move)
			local rackAt = upper.CFrame:PointToObjectSpace(handle.Position + back)
			local go = ease(stage, spec.Seat + 0.03, spec.Pull)
			target = target:Lerp(rackAt, go) + Vector3.new(-0.2, 0, -0.15) * math.sin(math.pi * go)
			target = target:Lerp(gripAt, ease(stage, spec.Release + 0.01, 0.98))
		else
			target = target:Lerp(gripAt, ease(stage, if reload.Empty then spec.Seat + 0.03 else spec.RackTo, 0.96))
		end
	end
	reload.HandTarget.Position = target

	-- Yang tampil: magazin asli, atau salinan yang mengikuti letak tangan sebenarnya supaya tidak melayang
	local miss = upper.CFrame:VectorToWorldSpace(upper.CFrame:PointToObjectSpace(hand.CFrame:PointToWorldSpace((reload.HandIK.Offset).Position)) - target)
	miss = if miss.Magnitude > 0.6 then miss.Unit * 0.6 else miss
	local loose: CFrame? = nil
	if stage >= spec.Out and stage < spec.Drop then
		loose = oldAt
	elseif stage >= spec.Drop and stage < spec.Take then
		if not reload.Dropped then
			reload.Dropped = true
			if stage < spec.Drop + 0.1 then -- baru terlihat di tengah reload: magazin lama sudah tidak ada
				local down = -inserted.UpVector * (if spec.Pistol then 5 else 0)
				dropMagazine(character, reload, oldAt, upper.AssemblyLinearVelocity * 0.6 + down + (if spec.Pistol then Vector3.zero else upper.CFrame:VectorToWorldSpace(DROP_VELOCITY)), magazine)
			end
		end
	elseif stage >= spec.Take and stage < spec.Seat then
		loose = newAt + miss * (1 - ease(stage, spec.Align - 0.04, spec.Align))
	end
	local replaced = stage >= spec.Out and stage < spec.Seat
	for part, copy in reload.Copies do
		part.LocalTransparencyModifier = if replaced then 1 else 0
		copy.LocalTransparencyModifier = if loose then 0 else 1
		if loose then
			copy.CFrame = loose * inserted:ToObjectSpace(part.CFrame)
		end
	end

	-- Slide pistol terbuka sejak peluru terakhir; kokang laras panjang ditarik lalu melenting sendiri
	local open = 0
	if reload.Empty then
		open = if spec.Pistol or pose.Lock then 1 - ease(stage, spec.Release, spec.Release + 0.02)
			else ease(stage, spec.Pull, spec.Release - 0.005) - ease(stage, spec.Release, spec.Release + 0.018)
	end
	for part, copy in reload.Action do
		part.LocalTransparencyModifier = if open > 0 then 1 else 0
		copy.LocalTransparencyModifier = if open > 0 then 0 else 1
		copy.CFrame = part.CFrame + base.CFrame.LookVector * -(pose.Travel * open)
	end
end

RunService.RenderStepped:Connect(function()
	local active: { [Instance]: boolean } = {}
	for _, model in CollectionService:GetTagged(TAG) do
		local root = model:FindFirstChild("HumanoidRootPart")
		local weapons = model:FindFirstChild("Weapons")
		if not (root and weapons) then
			continue
		end
		local _, spec, empty = ReloadTiming.Of(root)
		local weapon = spec and weapons:FindFirstChild(root:GetAttribute(root:GetAttribute("Slot")))
		local reload = weapon and (reloads[weapon] or startReload(model, weapon, empty))
		if weapon and reload and spec then
			active[weapon] = true
			-- Jumlah peluru berubah tepat saat reload selesai, jadi jenis reload dipegang dari awal
			local duration = (Weapons[weapon.Name].Handling :: Weapons.Handling).ReloadTime
			local progress = math.clamp(1 - (root:GetAttribute("ReloadEndsAt") - time()) / duration, 0, 1)
			poseReload(model, weapon, reload, ReloadTiming.Stage(spec, progress, reload.Empty), spec)
		end
	end
	for weapon, reload in reloads do
		if not active[weapon] then -- selesai, dibatalkan, atau pemainnya pergi
			stopReload(weapon, reload)
		end
	end
end)

CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(model)
	shownShots[model] = nil
	lastShotAt[model] = nil
end)
