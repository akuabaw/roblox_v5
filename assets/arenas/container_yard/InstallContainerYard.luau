--!strict
-- Pasang arena Container yard dari kit hasil impor.
-- 1. Impor ContainerYardKit.fbx lewat 3D Importer (hasilnya boleh di Workspace atau ServerStorage).
-- 2. Jalankan file ini di Command Bar. Undo (Ctrl+Z) membatalkan semuanya.
-- Dibuat otomatis: kalau susunan di ContainerYard.blend diubah, file ini harus dibuat ulang.

local ORIGIN = CFrame.new(800, 0, 0) -- pusat arena, y = permukaan lantai
local KIT_NAME = "ContainerYardKit"

-- Ukuran asli tiap mesh dalam studs, jadi skala impor tidak berpengaruh.
local SIZES: { [string]: Vector3 } = {
	Container = Vector3.new(40, 10, 10),
	ContainerOpen = Vector3.new(40, 10, 10.48),
	Crate = Vector3.new(8, 4, 8),
	StepBox = Vector3.new(8, 6.7, 10),
	Barrel = Vector3.new(2.3, 3.6, 2.3),
	Pallet = Vector3.new(4.4, 0.71, 4.14),
	Cone = Vector3.new(1.3, 2.1, 1.3),
	TyreStack = Vector3.new(2.9, 2.46, 2.87),
	Barrier = Vector3.new(8, 3.4, 2),
	LightPole = Vector3.new(6.2, 47.45, 1.77),
	Crane = Vector3.new(96.2, 43, 44.5),
	Ground = Vector3.new(260, 1, 260),
	Markings = Vector3.new(196.7, 0.05, 180.7),
}

local COLORS: { [string]: Color3 } = {
	Blue = Color3.fromRGB(34, 80, 111),
	Red = Color3.fromRGB(138, 47, 32),
	Green = Color3.fromRGB(47, 91, 70),
	Orange = Color3.fromRGB(181, 86, 28),
	Grey = Color3.fromRGB(128, 135, 138),
	Yellow = Color3.fromRGB(178, 130, 30),
	Cream = Color3.fromRGB(169, 165, 149),
	Navy = Color3.fromRGB(60, 63, 88),
	Crane = Color3.fromRGB(196, 138, 20),
	Asphalt = Color3.fromRGB(90, 88, 83),
}

-- mesh, x, y, z, putaran Y, warna, skala tinggi
local LAYOUT: { { any } } = {
	{ "Ground", 0, -0.5, 0, 0, "Grey", 1 },
	{ "Markings", 0, 0.07, 0, 0, "Asphalt", 1 },
	{ "Container", -60, 5, -75, 0, "Blue", 1 },
	{ "Container", -60, 5, -65, 180, "Grey", 1 },
	{ "Container", -5, 5, -66, 90, "Green", 1 },
	{ "ContainerOpen", 55, 5, -75, 180, "Orange", 1 },
	{ "Container", 80, 5, -30, 90, "Navy", 1 },
	{ "Container", 0, 5, -10, 0, "Red", 1 },
	{ "Container", 0, 15, -10, 180, "Red", 1 },
	{ "Container", 0, 5, 0, 0, "Orange", 1 },
	{ "Container", -83, 5, -5, 270, "Cream", 1 },
	{ "ContainerOpen", -50, 5, 20, 90, "Green", 1 },
	{ "Container", 57, 5, -2, 270, "Yellow", 1 },
	{ "Container", 75, 5, 50, 0, "Grey", 1 },
	{ "ContainerOpen", -60, 5, 70, 0, "Blue", 1 },
	{ "Container", -5, 5, 65, 90, "Orange", 1 },
	{ "Container", 45, 5, 80, 180, "Green", 1 },
	{ "Container", -90.3, 5, -115.3, 0, "Yellow", 1 },
	{ "Container", -90.3, 15, -115.3, 0, "Grey", 1 },
	{ "Container", -50.3, 5, -115.3, 0, "Yellow", 1 },
	{ "Container", -50.3, 15, -115.3, 0, "Grey", 1 },
	{ "Container", -10.3, 5, -115.3, 0, "Cream", 1 },
	{ "Container", -10.3, 15, -115.3, 0, "Navy", 1 },
	{ "Container", 29.7, 5, -115.3, 0, "Red", 1 },
	{ "Container", 29.7, 15, -115.3, 180, "Grey", 1 },
	{ "Container", 69.7, 5, -115.3, 180, "Cream", 1 },
	{ "Container", 69.7, 15, -115.3, 0, "Green", 1 },
	{ "Container", 109.7, 5, -115.3, 180, "Navy", 1 },
	{ "Container", 109.7, 15, -115.3, 180, "Green", 1 },
	{ "Container", 115.3, 5, -90.3, 90, "Blue", 1 },
	{ "Container", 115.3, 15, -90.3, 270, "Cream", 1 },
	{ "Container", 115.3, 5, -50.3, 270, "Red", 1 },
	{ "Container", 115.3, 15, -50.3, 90, "Yellow", 1 },
	{ "Container", 115.3, 5, -10.3, 90, "Red", 1 },
	{ "Container", 115.3, 15, -10.3, 270, "Yellow", 1 },
	{ "Container", 115.3, 5, 29.7, 270, "Blue", 1 },
	{ "Container", 115.3, 15, 29.7, 90, "Orange", 1 },
	{ "Container", 115.3, 5, 69.7, 90, "Red", 1 },
	{ "Container", 115.3, 15, 69.7, 270, "Navy", 1 },
	{ "Container", 115.3, 5, 109.7, 270, "Red", 1 },
	{ "Container", 115.3, 15, 109.7, 270, "Grey", 1 },
	{ "Container", 90.3, 5, 115.3, 180, "Orange", 1 },
	{ "Container", 90.3, 15, 115.3, 180, "Navy", 1 },
	{ "Container", 50.3, 5, 115.3, 0, "Green", 1 },
	{ "Container", 50.3, 15, 115.3, 180, "Yellow", 1 },
	{ "Container", 10.3, 5, 115.3, 180, "Red", 1 },
	{ "Container", 10.3, 15, 115.3, 0, "Grey", 1 },
	{ "Container", -29.7, 5, 115.3, 180, "Blue", 1 },
	{ "Container", -29.7, 15, 115.3, 0, "Yellow", 1 },
	{ "Container", -69.7, 5, 115.3, 0, "Blue", 1 },
	{ "Container", -69.7, 15, 115.3, 0, "Green", 1 },
	{ "Container", -109.7, 5, 115.3, 180, "Yellow", 1 },
	{ "Container", -109.7, 15, 115.3, 180, "Green", 1 },
	{ "Container", -115.3, 5, 90.3, 270, "Yellow", 1 },
	{ "Container", -115.3, 15, 90.3, 90, "Blue", 1 },
	{ "Container", -115.3, 5, 50.3, 90, "Cream", 1 },
	{ "Container", -115.3, 15, 50.3, 270, "Orange", 1 },
	{ "Container", -115.3, 5, 10.3, 90, "Yellow", 1 },
	{ "Container", -115.3, 15, 10.3, 270, "Orange", 1 },
	{ "Container", -115.3, 5, -29.7, 270, "Grey", 1 },
	{ "Container", -115.3, 15, -29.7, 270, "Navy", 1 },
	{ "Container", -115.3, 5, -69.7, 270, "Orange", 1 },
	{ "Container", -115.3, 15, -69.7, 270, "Navy", 1 },
	{ "Container", -115.3, 5, -109.7, 270, "Cream", 1 },
	{ "Container", -115.3, 15, -109.7, 90, "Blue", 1 },
	{ "Crate", -34, 2, -34, 0, "Grey", 1 },
	{ "Crate", 22, 2, -34, 90, "Grey", 1 },
	{ "Crate", 29, 2, 34, 180, "Grey", 1 },
	{ "Crate", -28, 2, 34, 270, "Grey", 1 },
	{ "Crate", -61, 2, -18, 0, "Grey", 1 },
	{ "Crate", 82, 2, 16, 90, "Grey", 1 },
	{ "StepBox", 24, 3.35, 0, 0, "Green", 1 },
	{ "StepBox", 32, 1.65, 0, 0, "Green", 0.493 },
	{ "Crane", 6, 21.5, -3, 0, "Crane", 1 },
	{ "Barrel", -36, 1.8, -77, 269, "Blue", 1 },
	{ "Barrel", -33.5, 1.8, -79, 169, "Orange", 1 },
	{ "Barrel", 71, 1.8, 42.6, 268, "Yellow", 1 },
	{ "Barrel", -90, 1.8, 18, 266, "Red", 1 },
	{ "Barrel", -88, 1.8, 20.6, 221, "Orange", 1 },
	{ "Barrel", -12, 1.8, 42.4, 215, "Green", 1 },
	{ "Barrel", 23, 1.8, 71.8, 12, "Red", 1 },
	{ "Barrel", 25.6, 1.8, 70.6, 164, "Blue", 1 },
	{ "Barrel", 86.4, 1.8, -47, 27, "Yellow", 1 },
	{ "Barrel", 87, 1.8, -44, 151, "Green", 1 },
	{ "Pallet", -58, 0.355, -30, 356, "Grey", 1 },
	{ "Pallet", -58, 1.065, -30, 0, "Grey", 1 },
	{ "Pallet", -58, 1.775, -30, 4, "Grey", 1 },
	{ "Pallet", 68, 0.355, 70, 356, "Grey", 1 },
	{ "Pallet", 68, 1.065, 70, 0, "Grey", 1 },
	{ "Pallet", 68, 1.775, 70, 4, "Grey", 1 },
	{ "Pallet", 68, 2.485, 70, 359, "Grey", 1 },
	{ "Pallet", 68, 3.195, 70, 3, "Grey", 1 },
	{ "Pallet", -22, 0.355, -50, 356, "Grey", 1 },
	{ "Pallet", -22, 1.065, -50, 0, "Grey", 1 },
	{ "Pallet", -22, 1.775, -50, 4, "Grey", 1 },
	{ "Pallet", 10, 0.355, 18, 356, "Grey", 1 },
	{ "Pallet", 10, 1.065, 18, 0, "Grey", 1 },
	{ "TyreStack", -92.975, 1.23, -51.996, 315, "Grey", 1 },
	{ "TyreStack", 99.995, 1.23, -19.976, 221, "Grey", 1 },
	{ "TyreStack", 1.984, 1.23, 89.019, 192, "Grey", 1 },
	{ "Cone", -35, 1.05, 23, 76, "Grey", 1 },
	{ "Cone", -24, 1.05, 23.5, 41, "Grey", 1 },
	{ "Cone", 36, 1.05, 24, 39, "Grey", 1 },
	{ "Cone", 50, 1.05, 26, 75, "Grey", 1 },
	{ "Cone", 33, 1.05, 40, 8, "Grey", 1 },
	{ "Barrier", 96, 1.7, -66, 90, "Grey", 1 },
	{ "Barrier", 96, 1.7, -56, 90, "Grey", 1 },
	{ "Barrier", -50, 1.7, 96, 0, "Grey", 1 },
	{ "Barrier", -41, 1.7, 96, 0, "Grey", 1 },
	{ "Barrier", -99, 1.7, -10, 90, "Grey", 1 },
	{ "LightPole", -106.742, 23.725, -106.742, 45, "Grey", 1 },
	{ "LightPole", 106.742, 23.725, -106.742, 315, "Grey", 1 },
	{ "LightPole", -106.742, 23.725, 106.742, 135, "Grey", 1 },
	{ "LightPole", 106.742, 23.725, 106.742, 225, "Grey", 1 },
}

-- nama, x, y, z, lebar, tinggi, dalam, putaran Y
local SOLIDS: { { any } } = {
	{ "Ground", 0, -2, 0, 260, 4, 260, 0 },
	{ "Container", -60, 5, -75, 40, 10, 10, 0 },
	{ "Container", -60, 5, -65, 40, 10, 10, 0 },
	{ "Container", -5, 5, -66, 10, 10, 40, 0 },
	{ "ContainerWall", 55, 5, -70.3, 40, 10, 0.6, 0 },
	{ "ContainerWall", 55, 5, -79.7, 40, 10, 0.6, 0 },
	{ "ContainerFloor", 55, 0.225, -75, 40, 0.45, 8.8, 0 },
	{ "ContainerRoof", 55, 9.7, -75, 40, 0.6, 8.8, 0 },
	{ "Container", 80, 5, -30, 10, 10, 40, 0 },
	{ "Container", 0, 5, -10, 40, 10, 10, 0 },
	{ "Container", 0, 15, -10, 40, 10, 10, 0 },
	{ "Container", 0, 5, 0, 40, 10, 10, 0 },
	{ "Container", -83, 5, -5, 10, 10, 40, 0 },
	{ "ContainerWall", -54.7, 5, 20, 0.6, 10, 40, 0 },
	{ "ContainerWall", -45.3, 5, 20, 0.6, 10, 40, 0 },
	{ "ContainerFloor", -50, 0.225, 20, 8.8, 0.45, 40, 0 },
	{ "ContainerRoof", -50, 9.7, 20, 8.8, 0.6, 40, 0 },
	{ "Container", 57, 5, -2, 10, 10, 40, 0 },
	{ "Container", 75, 5, 50, 40, 10, 10, 0 },
	{ "ContainerWall", -60, 5, 74.7, 40, 10, 0.6, 0 },
	{ "ContainerWall", -60, 5, 65.3, 40, 10, 0.6, 0 },
	{ "ContainerFloor", -60, 0.225, 70, 40, 0.45, 8.8, 0 },
	{ "ContainerRoof", -60, 9.7, 70, 40, 0.6, 8.8, 0 },
	{ "Container", -5, 5, 65, 10, 10, 40, 0 },
	{ "Container", 45, 5, 80, 40, 10, 10, 0 },
	{ "BatasMap", 0, 50, -115.3, 240.6, 100, 10, 0 },
	{ "BatasMap", 115.3, 50, 0, 240.6, 100, 10, 270 },
	{ "BatasMap", 0, 50, 115.3, 240.6, 100, 10, 180 },
	{ "BatasMap", -115.3, 50, 0, 240.6, 100, 10, 90 },
	{ "Crate", -34, 2, -34, 8, 4, 8, 0 },
	{ "Crate", 22, 2, -34, 8, 4, 8, 0 },
	{ "Crate", 29, 2, 34, 8, 4, 8, 0 },
	{ "Crate", -28, 2, 34, 8, 4, 8, 0 },
	{ "Crate", -61, 2, -18, 8, 4, 8, 0 },
	{ "Crate", 82, 2, 16, 8, 4, 8, 0 },
	{ "StepBox", 24, 3.35, 0, 8, 6.7, 10, 0 },
	{ "StepBox", 32, 1.65, 0, 8, 3.3, 10, 0 },
	{ "CraneLeg", -30, 17, 16, 3, 34, 3, 0 },
	{ "CraneBase", -30, 1.3, 16, 5, 2.6, 6.5, 0 },
	{ "CraneLeg", -30, 17, -22, 3, 34, 3, 0 },
	{ "CraneBase", -30, 1.3, -22, 5, 2.6, 6.5, 0 },
	{ "CraneBeam", -30, 35.5, -3, 3, 3, 43, 0 },
	{ "CraneBeam", -30, 20, -3, 1.6, 1.6, 35, 0 },
	{ "CraneLeg", 42, 17, 16, 3, 34, 3, 0 },
	{ "CraneBase", 42, 1.3, 16, 5, 2.6, 6.5, 0 },
	{ "CraneLeg", 42, 17, -22, 3, 34, 3, 0 },
	{ "CraneBase", 42, 1.3, -22, 5, 2.6, 6.5, 0 },
	{ "CraneBeam", 42, 35.5, -3, 3, 3, 43, 0 },
	{ "CraneBeam", 42, 20, -3, 1.6, 1.6, 35, 0 },
	{ "CraneGirder", 6, 38.8, -3, 96, 3.6, 12.4, 0 },
	{ "Barrel", -36, 1.8, -77, 2, 3.6, 2, 0 },
	{ "Barrel", -33.5, 1.8, -79, 2, 3.6, 2, 0 },
	{ "Barrel", 71, 1.8, 42.6, 2, 3.6, 2, 0 },
	{ "Barrel", -90, 1.8, 18, 2, 3.6, 2, 0 },
	{ "Barrel", -88, 1.8, 20.6, 2, 3.6, 2, 0 },
	{ "Barrel", -12, 1.8, 42.4, 2, 3.6, 2, 0 },
	{ "Barrel", 23, 1.8, 71.8, 2, 3.6, 2, 0 },
	{ "Barrel", 25.6, 1.8, 70.6, 2, 3.6, 2, 0 },
	{ "Barrel", 86.4, 1.8, -47, 2, 3.6, 2, 0 },
	{ "Barrel", 87, 1.8, -44, 2, 3.6, 2, 0 },
	{ "Pallet", -58, 1.065, -30, 4.4, 2.13, 4.2, 0 },
	{ "Pallet", 68, 1.775, 70, 4.4, 3.55, 4.2, 0 },
	{ "Pallet", -22, 1.065, -50, 4.4, 2.13, 4.2, 0 },
	{ "Pallet", 10, 0.71, 18, 4.4, 1.42, 4.2, 0 },
	{ "TyreStack", -93, 1.2, -52, 2.4, 2.4, 2.4, 0 },
	{ "TyreStack", 100, 1.2, -20, 2.4, 2.4, 2.4, 0 },
	{ "TyreStack", 2, 1.2, 89, 2.4, 2.4, 2.4, 0 },
	{ "Barrier", 96, 1.7, -66, 8, 3.4, 1.2, 90 },
	{ "Barrier", 96, 1.7, -56, 8, 3.4, 1.2, 90 },
	{ "Barrier", -50, 1.7, 96, 8, 3.4, 1.2, 0 },
	{ "Barrier", -41, 1.7, 96, 8, 3.4, 1.2, 0 },
	{ "Barrier", -99, 1.7, -10, 8, 3.4, 1.2, 90 },
}

local SPAWNS: { { number } } = {
	{ -95, -95 },
	{ -25, -92 },
	{ 18, -92 },
	{ 94, -92 },
	{ 95, 0 },
	{ 95, 30 },
	{ 94, 94 },
	{ 12, 94 },
	{ -25, 94 },
	{ -95, 94 },
	{ -95, 40 },
	{ -95, -40 },
	{ -25, -55 },
	{ 15, -55 },
	{ -25, 55 },
	{ 15, 60 },
	{ 70, 30 },
	{ -65, -45 },
}

local kit: Instance? = workspace:FindFirstChild(KIT_NAME, true) or game:GetService("ServerStorage"):FindFirstChild(KIT_NAME, true)
assert(kit, `{KIT_NAME} not found: import ContainerYardKit.fbx first`)

local function findMesh(name: string): MeshPart
	for _, item in (kit :: Instance):GetDescendants() do
		if item:IsA("MeshPart") and (item.Name == name or (item.Parent and item.Parent.Name == name)) then
			return item
		end
	end
	error(`Mesh {name} is missing from {KIT_NAME}`)
end

local templates: { [string]: MeshPart } = {}
for name, size in SIZES do
	local source = findMesh(name)
	-- Perbandingan sisi harus sama; kalau beda, sumbu impornya salah.
	local ratio = source.Size.X / size.X
	if math.abs(source.Size.Z / size.Z / ratio - 1) > 0.03 then
		error(`{name} was imported with the wrong axes: size {source.Size}, expected proportions {size}`)
	end
	local part = source:Clone()
	for _, child in part:GetChildren() do
		if not child:IsA("SurfaceAppearance") then
			child:Destroy()
		end
	end
	local surface = part:FindFirstChildOfClass("SurfaceAppearance")
	if surface then
		surface.AlphaMode = Enum.AlphaMode.Overlay -- bagian cat memakai warna Part
	else
		warn(`{name} has no SurfaceAppearance: add the maps from the textures folder`)
	end
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CollisionFidelity = Enum.CollisionFidelity.Box
	part.RenderFidelity = Enum.RenderFidelity.Precise -- mesh sudah hemat; LOD otomatis menghilangkan garis lantai
	part.Material = Enum.Material.SmoothPlastic
	part.Size = size
	templates[name] = part
end

local arena = Instance.new("Model")
arena.Name = "ContainerYard"

local function folder(name: string): Folder
	local result = Instance.new("Folder")
	result.Name = name
	result.Parent = arena
	return result
end

local visuals, solids, markers = folder("Kota"), folder("Tabrakan"), folder("Penanda")

for _, entry in LAYOUT do
	local name, x, y, z, turn, color, heightScale = table.unpack(entry)
	local part = templates[name]:Clone()
	part.Size *= Vector3.new(1, heightScale, 1)
	part.Color = COLORS[color]
	part.CFrame = ORIGIN * CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(turn + 180), 0) -- 3D Importer memutar mesh 180 derajat
	part.CastShadow = name ~= "Ground" and name ~= "Markings" and name ~= "Cone"
	part.Parent = visuals
end

local function block(name: string, size: Vector3, cframe: CFrame, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanTouch = false
	part.Transparency = 1
	part.CastShadow = false
	part.Size = size
	part.CFrame = ORIGIN * cframe
	part.Parent = parent
	return part
end

for _, entry in SOLIDS do
	local name, x, y, z, width, height, depth, turn = table.unpack(entry)
	block(name, Vector3.new(width, height, depth), CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(turn), 0), solids)
end

for index, spot in SPAWNS do
	local part = block(`SPAWN_FFA_{index}`, Vector3.new(4, 1, 4), CFrame.new(spot[1], 0.5, spot[2]), markers)
	part.CanCollide = false
	part.CanQuery = false
end

-- Kamera siaran di layar Lobby (Controllers/ArenaScreen)
for index, spot in { { -96, -98 }, { 96, 98 }, { -96, 98 }, { 96, -98 }, { 0, -104 }, { 0, 104 } } do
	local x, z = spot[1], spot[2]
	local part = block(`CAMERA_FFA_{index}`, Vector3.one * 2, CFrame.lookAt(Vector3.new(x, 30, z), Vector3.new(x * 0.2, 0, z * 0.3)), markers)
	part.CanCollide = false
	part.CanQuery = false
end

local lights = folder("Cahaya")
local function floodlight(position: Vector3, target: Vector3, angle: number, range: number, brightness: number)
	local lamp = block("Floodlight", Vector3.one, CFrame.lookAt(position, target), lights)
	lamp.CanCollide = false
	lamp.CanQuery = false
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Front
	light.Angle = angle
	light.Range = range
	light.Brightness = brightness
	light.Color = Color3.fromRGB(255, 226, 184)
	light.Shadows = false
	light.Parent = lamp
end
for _, x in { -1, 1 } do
	for _, z in { -1, 1 } do
		floodlight(Vector3.new(x * 105, 46, z * 105), Vector3.new(x * 40, 0, z * 40), 110, 120, 2.75)
	end
end
for _, x in { -22, 34 } do
	floodlight(Vector3.new(x, 36, -3), Vector3.new(x, 0, -2.9), 150, 80, 1.65)
end

arena.Parent = workspace
game:GetService("ChangeHistoryService"):SetWaypoint("Install ContainerYard")
print(`ContainerYard installed: {#LAYOUT} meshes, {#SOLIDS} collision parts, {#SPAWNS} spawns`)
