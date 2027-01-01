--!strict
-- Lobby: siaran langsung arena FFA di layar MatchTV, bergantian antara kamera tetap (Part "CAMERA_FFA_n" di folder Penanda arena,
-- menyorot pemain terdekat yang terlihat; kalau tidak ada, ke arah sisi Front) dan kamera yang mengikuti pemain.
-- Kameranya boleh digeser, ditambah, atau dihapus di Studio.
-- Roblox tidak bisa menayangkan Workspace ke sebuah layar, jadi arena dan badan pemain disalin ke ViewportFrame lalu digerakkan
-- mengikuti aslinya. Semuanya di client, dan hanya berjalan selama layarnya terlihat.
-- ViewportFrame tidak menggambar cahaya dan partikel, tetapi menggambar Part: jejak peluru dan api laras ditiru dengan Part.
-- shortcut: debu dan lubang peluru, dan senjata di punggung tidak ikut tampil; buat salinannya kalau siarannya terasa kurang hidup

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local zone = workspace:GetAttribute("ArenaZone") :: Rect?
if not zone then
	return -- bukan Lobby
end

local REACH = 150 -- studs dari kamera pemain ke layar
local FRAME_TIME = 1 / 40 -- detik paling cepat antar gambar: 30 gambar per detik di layar 60 FPS
local SHOT_TIME = 6 -- detik tiap kamera
local FIXED_FOV, BODY_FOV = 60, 70
local ZOOM_FOV, ZOOM_HEIGHT = 15, 22 -- kamera tetap mendekat sampai gambarnya setinggi ini (studs) di tempat pemain
local BODY_CAMERA = CFrame.new(2.5, 2.2, 9) * CFrame.Angles(math.rad(-7), 0, 0) -- dari HumanoidRootPart
local FOLLOW = 10 -- laju kamera menyusul pemain
local SHOT_GLOW = 0.03 -- detik jejak peluru dan api laras terlihat: satu gambar, supaya berondongan berkedip dan tidak jadi garis laser

local tv = workspace:WaitForChild("Lobby"):WaitForChild("Screens"):WaitForChild("MatchTV") :: BasePart
local idle = tv:WaitForChild("SurfaceGui") :: SurfaceGui -- "WAITING FOR MATCH"
local arena = workspace:WaitForChild("ContainerYard")

local gui = Instance.new("SurfaceGui") -- di PlayerGui: ViewportFrame di dalam Workspace tidak digambar
gui.Name = "ArenaScreen"
gui.ResetOnSpawn = false
gui.Adornee = tv
gui.Face = idle.Face
gui.SizingMode = idle.SizingMode
gui.CanvasSize = idle.CanvasSize
gui.Brightness = idle.Brightness
gui.LightInfluence = 0
gui.Enabled = false

local view = Instance.new("ViewportFrame")
view.Size = UDim2.fromScale(1, 1)
view.BorderSizePixel = 0
view.BackgroundColor3 = Color3.fromRGB(95, 120, 150) -- langit
view.Ambient = Color3.fromRGB(150, 150, 160)
view.LightColor = Color3.fromRGB(255, 240, 215)
view.LightDirection = Vector3.new(-0.5, -1, -0.4)
view.Parent = gui

local world = Instance.new("WorldModel")
world.Parent = view
local camera = Instance.new("Camera")
camera.Parent = view
view.CurrentCamera = camera
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

-- Arena bisa datang bertahap, atau datang lagi, karena streaming
local scenery: { [Instance]: boolean } = {}
local function addScenery(object: Instance)
	if not scenery[object] then
		scenery[object] = true
		object:Clone().Parent = world
	end
end
local visuals = arena:WaitForChild("Kota")
visuals.ChildAdded:Connect(addScenery)
for _, object in visuals:GetChildren() do
	addScenery(object)
end

type Copy = {
	Model: Model?,
	Sources: { BasePart },
	Parts: { BasePart },
	Links: { RBXScriptConnection },
	Tracer: Part?,
	Flash: Part?,
	Shots: number?, -- ShotCount yang sudah digambar
	GlowUntil: number,
}
local copies: { [Model]: Copy } = {} -- per karakter di arena

local function rootOf(character: Instance): BasePart?
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function glow(color: Color3, size: Vector3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Size = size
	part.Transparency = 1
	part.Parent = parent
	return part
end

-- Hanya yang terlihat: tanpa script, sendi, suara, dan tag, supaya salinannya tidak dianggap pemain oleh script lain
local function build(character: Model, copy: Copy)
	local model = Instance.new("Model")
	copy.Model, copy.Sources, copy.Parts = model, {}, {}
	for _, object in character:GetDescendants() do
		if object:IsA("BasePart") and object.Name ~= "HumanoidRootPart" then
			local part = object:Clone()
			for _, child in part:GetChildren() do
				if not (child:IsA("Decal") or child:IsA("SurfaceAppearance") or child:IsA("DataModelMesh") or child:IsA("BaseWrap")) then
					child:Destroy()
				end
			end
			part.Anchored = true
			part.Parent = model
			table.insert(copy.Sources, object)
			table.insert(copy.Parts, part)
		elseif object:IsA("Clothing") or object:IsA("BodyColors") then
			object:Clone().Parent = model
		end
	end
	local humanoid = Instance.new("Humanoid") -- baju hanya tampil di model yang punya Humanoid
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.RequiresNeck = false
	humanoid.EvaluateStateMachine = false
	humanoid.Parent = model
	-- Satu pasang per pemain, dipakai ulang tiap tembakan. Jejaknya lebih tebal dari aslinya (Controllers/Weapon) supaya terbaca di layar
	copy.Tracer = glow(Color3.fromRGB(255, 220, 120), Vector3.one * 0.12, model)
	copy.Flash = glow(Color3.fromRGB(255, 210, 90), Vector3.one * 0.35, model)
	model.Parent = world
end

-- Membaca ShotCount dan ShotAt yang sudah ada di HumanoidRootPart, sama seperti Controllers/Weapon
local function showShot(character: Model, copy: Copy)
	local root, tracer, flash = rootOf(character), copy.Tracer, copy.Flash
	local count = root and root:GetAttribute("ShotCount")
	if not (root and count and tracer and flash) then
		return
	end
	if count > (copy.Shots or count) then
		local weapons = character:FindFirstChild("Weapons")
		local weapon = weapons and weapons:FindFirstChild(root:GetAttribute(root:GetAttribute("Slot")))
		local muzzle = weapon and weapon:FindFirstChild("Muzzle", true) :: Attachment?
		if muzzle then
			local from, to = muzzle.WorldPosition, root:GetAttribute("ShotAt") :: Vector3
			tracer.Size = Vector3.new(0.12, 0.12, math.max((to - from).Magnitude, 0.12))
			tracer.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -tracer.Size.Z / 2)
			flash.CFrame = muzzle.WorldCFrame * CFrame.Angles(0, 0, math.random() * math.pi)
			copy.GlowUntil = os.clock() + SHOT_GLOW
		end
	end
	copy.Shots = count
	local hidden = if os.clock() < copy.GlowUntil then 0 else 1
	tracer.Transparency, flash.Transparency = hidden, hidden
end

local function watch(character: Model)
	local copy: Copy = { Sources = {}, Parts = {}, Links = {}, GlowUntil = 0 }
	-- Senjata atau aksesori berganti: disalin ulang di gambar berikutnya
	local function changed(object: Instance)
		if copy.Model and object:IsA("BasePart") then
			copy.Model:Destroy()
			copy.Model = nil
		end
	end
	copy.Links = { character.DescendantAdded:Connect(changed), character.DescendantRemoving:Connect(changed) }
	copies[character] = copy
end

-- Menyamakan salinan dengan pemain di arena. false = tidak ada yang bermain
local function refresh(): boolean
	local playing = false
	local present: { [Model]: boolean } = {}
	for _, player in Players:GetPlayers() do
		if not player:GetAttribute("InArena") then
			continue
		end
		playing = true
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local at = root and root.Position
		-- InArena dipasang server sebelum badannya pindah dari Lobby
		if character and at and at.X > zone.Min.X and at.X < zone.Max.X and at.Z > zone.Min.Y and at.Z < zone.Max.Y then
			present[character] = true
			if not copies[character] then
				watch(character)
			end
		end
	end
	for character, copy in copies do
		if not present[character] then
			for _, link in copy.Links do
				link:Disconnect()
			end
			if copy.Model then
				copy.Model:Destroy()
			end
			copies[character] = nil
		end
	end
	return playing
end

local function pose()
	local parts: { BasePart }, places: { CFrame } = {}, {}
	for character, copy in copies do
		if not copy.Model then
			build(character, copy)
		end
		for index, source in copy.Sources do
			local part = copy.Parts[index]
			if part.Transparency ~= source.Transparency then -- senjata yang tidak dipegang hanya disembunyikan
				part.Transparency = source.Transparency
			end
			if source.Transparency < 1 then
				table.insert(parts, part)
				table.insert(places, source.CFrame)
			end
		end
		showShot(character, copy)
	end
	world:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

local shot: Instance? = nil -- karakter yang diikuti, atau Part kamera tetap
local shotEnds = 0
local subject: Model? = nil -- yang disorot kamera tetap
local lastBody: Instance?, lastFixed: Instance? = nil, nil

local walls = RaycastParams.new()
walls.FilterType = Enum.RaycastFilterType.Include
walls.FilterDescendantsInstances = { arena }

local function pick(list: { Instance }, previous: Instance?): Instance?
	local index = if #list > 1 and previous then table.find(list, previous) else nil
	if index then
		table.remove(list, index)
	end
	return if #list > 0 then list[math.random(#list)] else nil
end

-- Bergantian: kamera tetap, pemain, kamera tetap, pemain lain
local function cut()
	local bodies: { Instance }, fixed: { Instance }, useful: { Instance } = {}, {}, {}
	local nearest: { [Instance]: Model } = {} -- pemain terdekat yang terlihat dari tiap kamera tetap
	for character in copies do
		local root = rootOf(character)
		if root and (root:GetAttribute("Health") or 0) > 0 then
			table.insert(bodies, character)
		end
	end
	local markers = arena:FindFirstChild("Penanda")
	for _, marker in markers and markers:GetChildren() or {} do
		if not (marker:IsA("BasePart") and marker.Name:match("^CAMERA_FFA")) then
			continue
		end
		table.insert(fixed, marker)
		local best = math.huge
		for _, body in bodies do
			local root = rootOf(body)
			local offset = if root then root.Position - marker.Position else nil
			if offset and offset.Magnitude < best and not workspace:Raycast(marker.Position, offset, walls) then
				best = offset.Magnitude
				nearest[marker] = body :: Model
			end
		end
		if nearest[marker] then
			table.insert(useful, marker)
		end
	end
	if #bodies > 0 and (#fixed == 0 or not (shot and shot:IsA("Model"))) then
		lastBody = pick(bodies, lastBody)
		shot = lastBody
	else
		lastFixed = pick(if #useful > 0 then useful else fixed, lastFixed)
		shot = lastFixed
		subject = lastFixed and nearest[lastFixed]
	end
	shotEnds = os.clock() + SHOT_TIME
end

local function aim(deltaTime: number)
	local valid = shot and (if shot:IsA("Model") then copies[shot] ~= nil else shot.Parent ~= nil) -- pemainnya keluar atau respawn
	local fresh = not valid or os.clock() >= shotEnds
	if fresh then
		cut()
	end
	if not shot then
		return
	end
	local goal, fov = camera.CFrame, camera.FieldOfView
	if shot:IsA("BasePart") then
		local root = subject and copies[subject] and rootOf(subject)
		if root then
			local distance = (root.Position - shot.Position).Magnitude
			goal = CFrame.lookAt(shot.Position, root.Position)
			fov = math.clamp(math.deg(2 * math.atan(ZOOM_HEIGHT / 2 / distance)), ZOOM_FOV, FIXED_FOV)
		elseif fresh then
			goal, fov = shot.CFrame, FIXED_FOV
		end
	else
		local root = rootOf(shot) :: BasePart
		goal, fov = root.CFrame * BODY_CAMERA, BODY_FOV
		local head = root.Position + Vector3.yAxis * 2
		local offset = goal.Position - head
		local hit = workspace:Spherecast(head, 0.5, offset, walls) -- tidak menembus peti kemas
		if hit then
			goal = goal.Rotation + head + offset.Unit * hit.Distance
		end
	end
	camera.FieldOfView = fov
	camera.CFrame = if fresh then goal else camera.CFrame:Lerp(goal, 1 - math.exp(-FOLLOW * deltaTime))
end

local function watching(): boolean
	local at = workspace.CurrentCamera.CFrame:PointToObjectSpace(tv.Position)
	return at.Magnitude < REACH and -at.Z > at.Magnitude * 0.3
end

local elapsed = 0
RunService.PreRender:Connect(function(deltaTime: number)
	elapsed += deltaTime
	if elapsed < FRAME_TIME then
		return
	end
	local live = watching() and refresh()
	if live then
		pose()
		aim(elapsed)
	end
	elapsed = 0
	gui.Enabled = live
	idle.Enabled = not live
end)
