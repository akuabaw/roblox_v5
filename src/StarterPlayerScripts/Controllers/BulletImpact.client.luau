--!strict
-- Bekas tembakan: lubang di permukaan, serpihan, dan debu. Hanya tampilan di client; membaca ShotCount/ShotAt.

local CollectionService = game:GetService("CollectionService")
local EncodingService = game:GetService("EncodingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Combat = require(ReplicatedStorage.Simulation.Combat)
local CAR_TAG = require(ReplicatedStorage.Simulation.Vehicle).Tag

local MAX_HOLES = 120 -- lubang paling lama dihapus duluan
local LIFE = 12 -- detik lubang bertahan, termasuk memudar
local FADE = 2 -- detik memudar di akhir
local VIEW = 300 -- studs dari kamera; lebih jauh dari ini tidak digambar
local BURSTS = 10

-- Size = lebar gambar (studs), lubangnya sendiri kira-kira 40% dari itu
local KINDS = {
	Beton = { Images = { 92689684446166, 126150506931430, 92714380000630 }, Size = 1.3, Dust = Color3.fromRGB(196, 186, 172), Chips = Color3.fromRGB(150, 142, 130) },
	Besi = { Images = { 107489402460883, 92232552609080, 101735632099550 }, Size = 0.9, Dust = Color3.fromRGB(120, 120, 124), Sparks = true },
	Kayu = { Images = { 134515180840818, 97745064870160 }, Size = 1.2, Dust = Color3.fromRGB(176, 142, 100), Chips = Color3.fromRGB(196, 150, 92), Upright = true },
	Kaca = { Images = { 123388121874677, 105095268425513 }, Size = 2.2, Dust = Color3.fromRGB(225, 235, 240), Chips = Color3.fromRGB(215, 235, 245) },
	Kain = { Size = 0, Dust = Color3.fromRGB(190, 172, 140) }, -- tanpa lubang: bentuknya tidak rata dengan collider
	Mobil = { Size = 0, Dust = Color3.fromRGB(120, 120, 124), Sparks = true },
} :: { [string]: any }

-- Nama collider -> bahan. Yang tidak tertulis dianggap beton.
local BY_NAME: { [string]: string } = {
	Container = "Besi", ContainerWall = "Besi", ContainerRoof = "Besi", ContainerFloor = "Kayu", Barrel = "Besi",
	CraneLeg = "Besi", CraneBase = "Besi", CraneBeam = "Besi", CraneGirder = "Mobil", Crate = "Kayu", Pallet = "Kayu", StepBox = "Kayu",
	Plywood_Wall = "Kayu", Target = "Kayu", Desk = "Kayu", Counter = "Kayu", Bench = "Kayu", Table = "Kayu", Divider = "Kaca", TV = "Kaca",
	Leaderboard = "Kaca", Top_Players = "Kaca", Car_Platform = "Besi", Door_Frame = "Besi", Shelf = "Mobil", Rack_Shelf = "Mobil",
	Gun_Rack = "Mobil", Car = "Mobil", Sofa = "Kain", Sandbags = "Kain", Berm = "Kain", Tires = "Kain", TyreStack = "Kain",
}
local INVISIBLE = { BatasMap = true, Garage_Barrier = true, Dasar = true }
local ROUND = { Barrel = true } -- collider kotak, bentuk aslinya silinder tegak

local folder = Instance.new("Folder")
folder.Name = "BulletImpact"
folder.Parent = workspace

----------------------------------------------------------------------
-- Kaca: kotak jendela tiap map tersimpan di StringValue KacaPeta (int16, 1/8 stud, relatif terhadap pivot map)
----------------------------------------------------------------------

local GLASS_SCALE = 8
local GLASS_SLACK = 1 -- 1/8 stud
local GLASS_DEPTH = 1.3 -- kaca menjorok ke dalam, collider-nya rata dengan tembok
local GLASS_STEP = 0.08
local glassMaps: { [Instance]: buffer } = setmetatable({}, { __mode = "k" }) :: any

-- Seberapa dalam kaca di belakang titik kena (studs); nil kalau bukan kaca
local function glassDepth(part: Instance, position: Vector3, normal: Vector3): number?
	local map = part:FindFirstAncestorOfClass("Model")
	while map and not map:FindFirstChild("KacaPeta") do
		map = map:FindFirstAncestorOfClass("Model")
	end
	if not map then
		return nil
	end
	local value = map:FindFirstChild("KacaPeta") :: StringValue
	local data = glassMaps[value]
	if not data then
		data = EncodingService:Base64Decode(buffer.fromstring(value.Value))
		glassMaps[value] = data
	end
	local point = (position - map:GetPivot().Position) * GLASS_SCALE
	local step = normal * -GLASS_STEP * GLASS_SCALE
	local x, y, z = point.X, point.Y, point.Z
	local reach = GLASS_DEPTH * GLASS_SCALE + GLASS_SLACK
	local found: number? = nil
	for at = 0, buffer.len(data) - 12, 12 do
		local x0, x1 = buffer.readi16(data, at), buffer.readi16(data, at + 6)
		if x < x0 - reach or x > x1 + reach then
			continue
		end
		local z0, z1 = buffer.readi16(data, at + 4), buffer.readi16(data, at + 10)
		if z < z0 - reach or z > z1 + reach then
			continue
		end
		local low = Vector3.new(x0, buffer.readi16(data, at + 2), z0) - Vector3.one * GLASS_SLACK
		local high = Vector3.new(x1, buffer.readi16(data, at + 8), z1) + Vector3.one * GLASS_SLACK
		if y < low.Y or y > high.Y then
			continue
		end
		for index = 0, GLASS_DEPTH // GLASS_STEP do
			local spot = point + step * index
			if spot:Max(low) == spot and spot:Min(high) == spot then
				found = math.min(found or math.huge, index * GLASS_STEP)
				break
			end
		end
	end
	return found
end

----------------------------------------------------------------------
-- Debu, serpihan, percikan
----------------------------------------------------------------------

local function emitter(parent: Instance, name: string, props: { [string]: any }): ParticleEmitter
	local item = Instance.new("ParticleEmitter")
	item.Name = name
	item.Enabled = false
	for key, value in props do
		(item :: any)[key] = value
	end
	item.Parent = parent
	return item
end

local bursts: { Attachment } = {}
for index = 1, BURSTS do
	local spot = Instance.new("Attachment")
	spot.Name = "BulletImpact"
	emitter(spot, "Dust", {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Lifetime = NumberRange.new(0.35, 0.7),
		Speed = NumberRange.new(2, 6),
		Drag = 5,
		SpreadAngle = Vector2.new(28, 28),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-60, 60),
		Size = NumberSequence.new(0.25, 1.5),
		Transparency = NumberSequence.new(0.45, 1),
		LightInfluence = 1,
	})
	emitter(spot, "Chips", {
		Texture = "rbxasset://textures/whiteCircle.png",
		Lifetime = NumberRange.new(0.3, 0.6),
		Speed = NumberRange.new(8, 18),
		Acceleration = Vector3.new(0, -60, 0),
		SpreadAngle = Vector2.new(45, 45),
		Size = NumberSequence.new(0.09, 0.04),
		LightInfluence = 1,
	})
	emitter(spot, "Sparks", {
		Texture = "rbxasset://textures/whiteCircle.png",
		Color = ColorSequence.new(Color3.fromRGB(255, 236, 170), Color3.fromRGB(255, 140, 40)),
		Lifetime = NumberRange.new(0.1, 0.25),
		Speed = NumberRange.new(18, 40),
		Acceleration = Vector3.new(0, -50, 0),
		SpreadAngle = Vector2.new(50, 50),
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NumberSequence.new(2.5),
		Size = NumberSequence.new(0.1, 0.03),
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 4,
	})
	spot.Parent = workspace.Terrain
	bursts[index] = spot
end

local nextBurst = 0
local function burst(position: Vector3, normal: Vector3, kind: any)
	nextBurst = nextBurst % BURSTS + 1
	local spot = bursts[nextBurst] :: any
	local side = normal:Cross(if math.abs(normal.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis).Unit
	spot.WorldCFrame = CFrame.fromMatrix(position + normal * 0.05, side, normal) -- partikel keluar ke arah Y
	spot.Dust.Color = ColorSequence.new(kind.Dust)
	spot.Dust:Emit(if kind.Sparks then 2 else 5)
	if kind.Chips then
		spot.Chips.Color = ColorSequence.new(kind.Chips)
		spot.Chips:Emit(7)
	end
	if kind.Sparks then
		spot.Sparks:Emit(9)
	end
end

----------------------------------------------------------------------
-- Lubang
----------------------------------------------------------------------

type Hole = { Part: Part, Decal: Decal, At: number }
local holes: { Hole } = {} -- urut dari yang paling lama
local spare: { Hole } = {}

local function takeHole(): Hole
	if #holes >= MAX_HOLES then
		return table.remove(holes, 1) :: Hole
	end
	local old = table.remove(spare)
	if old then
		return old
	end
	local part = Instance.new("Part")
	part.Name = "Lubang"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Front
	decal.Parent = part
	return { Part = part, Decal = decal, At = 0 }
end

local function drawHole(position: Vector3, normal: Vector3, kind: any, params: RaycastParams)
	local up = if math.abs(normal.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
	local roll = if kind.Upright then math.random(0, 1) * math.pi + math.rad(math.random(-6, 6)) else math.random() * 2 * math.pi
	local face = CFrame.lookAlong(position, normal, up)
	local size = kind.Size * (0.85 + math.random() * 0.3)
	-- dekat tepi tembok: kecilkan supaya tidak menggantung di udara
	for _, offset in { Vector3.xAxis, -Vector3.xAxis, Vector3.yAxis, -Vector3.yAxis } do
		local from = face * (offset * size * 0.3) + normal * 1.3
		if not workspace:Raycast(from, normal * -1.5, params) then
			size *= 0.5
			break
		end
	end
	local hole = takeHole()
	hole.At = os.clock()
	hole.Decal.Texture = "rbxassetid://" .. kind.Images[math.random(#kind.Images)]
	hole.Decal.Transparency = 0
	hole.Part.Size = Vector3.new(size, size, 0.02)
	hole.Part.CFrame = face * CFrame.Angles(0, 0, roll) * CFrame.new(0, 0, -0.02 - math.random() * 0.02)
	hole.Part.Parent = folder
	table.insert(holes, hole)
end

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	while holes[1] and now - holes[1].At > LIFE do
		local hole = table.remove(holes, 1) :: Hole
		hole.Part.Parent = nil
		table.insert(spare, hole)
	end
	for _, hole in holes do
		local left = LIFE - (now - hole.At)
		if left > FADE then
			break
		end
		hole.Decal.Transparency = 1 - left / FADE
	end
end)

----------------------------------------------------------------------
-- Tembakan
----------------------------------------------------------------------

-- Titik kena pada silinder di dalam collider kotaknya; nil kalau lewat di sudut kotak yang kosong
local function onCylinder(part: BasePart, from: Vector3, direction: Vector3): (Vector3?, Vector3?)
	local origin, ray = part.CFrame:PointToObjectSpace(from), part.CFrame:VectorToObjectSpace(direction)
	local radius = part.Size.X / 2 * (if part.Size.X < 2.2 then 1.15 else 1) -- tong arena lebih gemuk dari collider-nya
	local a = ray.X ^ 2 + ray.Z ^ 2
	local b = origin.X * ray.X + origin.Z * ray.Z
	local root = b * b - a * (origin.X ^ 2 + origin.Z ^ 2 - radius * radius)
	if a < 1e-6 or root < 0 then
		return nil, nil
	end
	local point = origin + ray * ((-b - math.sqrt(root)) / a)
	if math.abs(point.Y) > part.Size.Y / 2 then
		return nil, nil
	end
	return part.CFrame * point, part.CFrame:VectorToWorldSpace(Vector3.new(point.X, 0, point.Z).Unit)
end

local function impact(model: Model, from: Vector3, to: Vector3)
	local camera = workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - to).Magnitude > VIEW or (to - from).Magnitude < 0.1 then
		return
	end
	local direction = (to - from).Unit
	local cars = CollectionService:GetTagged(CAR_TAG)

	-- Mobil lebih dulu: ShotAt tidak menghitung mobil
	local others = table.clone(cars)
	local own = table.find(others, Combat.CarOf(model) :: Instance)
	if own then
		table.remove(others, own)
	end
	local carParams = RaycastParams.new()
	carParams.FilterType = Enum.RaycastFilterType.Include
	carParams.FilterDescendantsInstances = others
	carParams.RespectCanCollide = true
	local car = workspace:Raycast(from, to - from, carParams)
	if car then
		burst(car.Position, car.Normal, KINDS.Mobil)
		return
	end

	local params = RaycastParams.new()
	params.FilterDescendantsInstances = CollectionService:GetTagged(Combat.Tag)
	params:AddToFilter(cars)
	params.RespectCanCollide = true
	local hit = workspace:Raycast(to - direction * 0.5, direction, params)
	if not hit or INVISIBLE[hit.Instance.Name] then
		return
	end
	local position: Vector3?, normal: Vector3? = hit.Position, hit.Normal
	if ROUND[hit.Instance.Name] and math.abs(hit.Normal.Y) < 0.5 then
		position, normal = onCylinder(hit.Instance :: BasePart, from, direction)
	end
	if not (position and normal) then
		return
	end
	local name = BY_NAME[hit.Instance.Name] or "Beton"
	if name == "Beton" and math.abs(normal.Y) < 0.5 then
		local depth = glassDepth(hit.Instance, position, normal)
		if depth then
			name = "Kaca"
			position -= normal * depth
		end
	end
	local kind = KINDS[name]
	burst(position, normal, kind)
	if kind.Images then
		drawHole(position, normal, kind, params)
	end
end

local shownShots: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
RunService.RenderStepped:Connect(function()
	for _, model in CollectionService:GetTagged(Combat.Tag) do
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		local count = root and root:GetAttribute("ShotCount")
		if not (root and count) then
			continue
		end
		local shown = shownShots[model]
		if shown == nil then
			shownShots[model] = count
		elseif count > shown then -- setelah rollback count bisa turun sebentar; jangan gambar ulang
			shownShots[model] = count
			local shotAt = root:GetAttribute("ShotAt")
			if shotAt then
				impact(model :: Model, root.Position + Vector3.new(0, 1.5, 0), shotAt)
			end
		end
	end
end)
