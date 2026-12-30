--!strict
-- Tampilan zona: dinding lingkaran di dunia, minimap, dan peringatan saat di luar zona. Tahap zona ditulis di papan skor (Controllers/RoundHud).
-- Letak dan damage ditentukan server (Services/Round); di sini hanya digambar.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MarkConfig = require(ReplicatedStorage.Config.Mark)
local Minimap = require(ReplicatedStorage.Config.Minimap)
local Fighters = require(ReplicatedStorage.Fighters)
local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local Zone = require(ReplicatedStorage.Simulation.Zone)

local COLORS = Interface.Colors
local ZONE_COLOR, ALLY = Color3.fromRGB(60, 130, 255), COLORS.Ally
local WHITE = Color3.new(1, 1, 1)
local SEGMENTS = 40
local WALL_HEIGHT, WALL_CENTER = 400, 150 -- studs; menutupi lembah sampai bukit di ketiga map

local player = Players.LocalPlayer

----------------------------------------------------------------------
-- Dinding: ring dari balok tipis, karena silinder tidak terlihat dari dalam
----------------------------------------------------------------------

local ring = Instance.new("Folder")
ring.Name = "ZoneWall"
local segments: { Part } = {}
for index = 1, SEGMENTS do
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = ZONE_COLOR
	part.Transparency = 0.7
	part.Parent = ring
	segments[index] = part
end

local drawn = Vector3.zero
local function drawWall(circle: Vector3)
	if circle == drawn then
		return
	end
	drawn = circle
	local center = Vector3.new(circle.X, WALL_CENTER, circle.Z)
	local size = Vector3.new(math.max(0.1, 2 * circle.Y * math.tan(math.pi / SEGMENTS)), WALL_HEIGHT, 0.2)
	for index, part in segments do
		part.Size = size
		part.CFrame = CFrame.new(center) * CFrame.Angles(0, 2 * math.pi * index / SEGMENTS, 0) * CFrame.new(0, 0, circle.Y)
	end
end

----------------------------------------------------------------------
-- Minimap: pemain di tengah, arah kamera di atas. Hanya rekan setim yang tampil, musuh tidak pernah
----------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "ZoneHud"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function make(class: string, name: string, anchor: Vector2, position: UDim2, size: UDim2, parent: Instance): any
	local object = Instance.new(class) :: any
	object.Name = name
	object.AnchorPoint = anchor
	object.Position = position
	object.Size = size
	object.BorderSizePixel = 0
	object.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	object.BackgroundTransparency = 0.4
	if class == "TextLabel" then
		object.TextColor3 = WHITE
		object.TextScaled = true
		object.Font = Enum.Font.GothamBold
	end
	object.Parent = parent
	return object
end

local center = Vector2.new(0.5, 0.5)
-- Kiri atas, dengan bingkai gelap dan garis kuning di bawahnya
local holder = make("Frame", "MapHolder", Vector2.zero, UDim2.fromOffset(24, 12), UDim2.fromOffset(250, 266), gui)
holder.BackgroundTransparency = 1
Interface.Fit(holder, 1920, 1080, 0.45)
local border = make("Frame", "Border", Vector2.zero, UDim2.new(), UDim2.fromOffset(250, 250), holder)
border.BackgroundColor3, border.BackgroundTransparency = COLORS.Ink, 0.1
make("Frame", "Accent", Vector2.zero, UDim2.fromOffset(0, 250), UDim2.fromOffset(250, 5), holder).BackgroundColor3 = COLORS.Amber
holder.Accent.BackgroundTransparency = 0
local minimap = make("Frame", "Minimap", Vector2.zero, UDim2.fromOffset(5, 5), UDim2.fromOffset(240, 240), holder)
minimap.ClipsDescendants = true

-- Gambar map ditempel di lantai ViewportFrame dan kameranya yang berputar,
-- karena ClipsDescendants tidak memotong ImageLabel yang diputar
local MAP_FOV = 20
local mapView = make("ViewportFrame", "Map", Vector2.zero, UDim2.new(), UDim2.fromScale(1, 1), minimap)
mapView.BackgroundTransparency = 1
mapView.Ambient, mapView.LightColor = WHITE, Color3.new()
local mapCamera = Instance.new("Camera", mapView)
mapCamera.FieldOfView = MAP_FOV
mapView.CurrentCamera = mapCamera
local mapFloor = Instance.new("Part")
mapFloor.Anchored = true
mapFloor.Size = Vector3.new(Minimap.ImageStuds, 1, Minimap.ImageStuds)
local mapImage = Instance.new("Decal")
mapImage.Face = Enum.NormalId.Top
mapImage.Parent = mapFloor
mapFloor.Parent = mapView

local function makeCircle(name: string, color: Color3): Frame
	local circle = make("Frame", name, center, UDim2.new(), UDim2.new(), minimap)
	circle.BackgroundTransparency = 1
	Instance.new("UICorner", circle).CornerRadius = UDim.new(0.5, 0)
	local stroke = Instance.new("UIStroke", circle)
	stroke.Color = color
	stroke.Thickness = 2
	return circle
end

local function makeDot(name: string, color: Color3, size: number): Frame
	local dot = make("Frame", name, center, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(size, size), minimap)
	dot.BackgroundColor3 = color
	dot.BackgroundTransparency = 0
	dot.ZIndex = 2
	Instance.new("UICorner", dot).CornerRadius = UDim.new(0.5, 0)
	Instance.new("UIStroke", dot).Color = Color3.new()
	return dot
end

local currentCircle, nextCircle = makeCircle("Current", ZONE_COLOR), makeCircle("Next", WHITE)
local self = make("TextLabel", "Self", center, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(16, 16), minimap)
self.BackgroundTransparency = 1
self.Text = "▲"
self.TextStrokeTransparency = 0
self.ZIndex = 3
local allyDots: { Frame } = {}
local markDots: { Frame } = {}

-- Peringatan di bawah papan skor
local alert = make("Frame", "Alert", Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.17), UDim2.fromOffset(620, 62), gui)
alert.BackgroundTransparency = 1
Interface.Fit(alert, 1920, 1080, 0.45)
Interface.Plate("Frame", "Plate", 0, 0, 620, 62, COLORS.Enemy, 0, alert)
Interface.Label("Title", "OUTSIDE THE ZONE", 34, 13, 360, 36, Interface.Heavy, COLORS.Ink, Enum.TextXAlignment.Left, alert)
local alertDamage = Interface.Label("Damage", "", 380, 13, 206, 36, Interface.Heavy, COLORS.Ink, Enum.TextXAlignment.Right, alert)
alert.Visible = false

local function livingRoot(other: Player): BasePart?
	local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if root and (root:GetAttribute("Health") or 0) > 0 then root else nil
end

-- Titik tengah, arah atas, dan panah pemain di minimap, dihitung sekali per frame. Saat menonton rekan, tengahnya kamera
local heading = CFrame.identity
local function updateHeading()
	local camera = workspace.CurrentCamera.CFrame
	local look = camera.LookVector * Vector3.new(1, 0, 1)
	local root = livingRoot(player)
	local at = if root then root.Position else camera.Position
	heading = CFrame.lookAlong(at * Vector3.new(1, 0, 1), if look.Magnitude > 0.01 then look else Vector3.zAxis)
	self.Visible = root ~= nil
	if root then
		local body = heading:VectorToObjectSpace(root.CFrame.LookVector) -- panah mengikuti arah badan, bukan kamera
		self.Rotation = math.deg(math.atan2(body.X, -body.Z))
	end
end

-- Posisi di minimap (skala 0-1). clamp = yang di luar jangkauan ditempel di tepi
local function onMinimap(x: number, z: number, clamp: boolean?): UDim2
	local at = heading:PointToObjectSpace(Vector3.new(x, 0, z)) / (2 * Minimap.Range)
	local far = math.max(math.abs(at.X), math.abs(at.Z)) / 0.47
	if clamp and far > 1 then
		at /= far
	end
	return UDim2.fromScale(0.5 + at.X, 0.5 + at.Z)
end

local function drawMap()
	local map = Minimap.Maps[workspace:GetAttribute("MapTerpilih") :: any]
	mapView.Visible = map ~= nil
	if map then
		mapImage.Texture = map.Image
		mapFloor.CFrame = CFrame.new(map.Center) * CFrame.Angles(0, math.pi, 0) -- atas gambar Decal menghadap +Z
		local height = Minimap.Range / math.tan(math.rad(MAP_FOV / 2)) + mapFloor.Size.Y / 2
		mapCamera.CFrame = heading * CFrame.new(0, height, 0) * CFrame.Angles(-math.pi / 2, 0, 0)
	end
end

local function place(frame: Frame, circle: Vector3?)
	frame.Visible = circle ~= nil
	if circle then
		frame.Position = onMinimap(circle.X, circle.Z)
		frame.Size = UDim2.fromScale(circle.Y / Minimap.Range, circle.Y / Minimap.Range)
	end
end

local function drawAllies()
	local count = 0
	for _, other in Fighters.All() do
		local root = if other.Id ~= player.UserId and player.Team and other.Team == player.Team.Name then Fighters.LivingRoot(other) else nil
		if root then
			count += 1
			allyDots[count] = allyDots[count] or makeDot("Ally", ALLY, 6)
			allyDots[count].Position = onMinimap(root.Position.X, root.Position.Z, true)
			allyDots[count].Visible = true
		end
	end
	for index = count + 1, #allyDots do
		allyDots[index].Visible = false
	end
end

-- Penanda tim (Controllers/Mark): belah ketupat; yang jauh menempel di tepi sebagai penunjuk arah
local function drawMarks()
	local points = CollectionService:GetTagged(MarkConfig.Tag)
	for index, point in points do
		local dot = markDots[index]
		if not dot then
			dot = makeDot("Mark", WHITE, 11)
			dot.Rotation = 45
			;(dot:FindFirstChildOfClass("UICorner") :: UICorner):Destroy()
			markDots[index] = dot
		end
		local position = (point :: Attachment).WorldPosition
		dot.Position = onMinimap(position.X, position.Z, true)
		dot.BackgroundColor3 = point:GetAttribute("Color") :: Color3
		dot.Visible = true
	end
	for index = #points + 1, #markDots do
		markDots[index].Visible = false
	end
end

RunService.RenderStepped:Connect(function()
	updateHeading()
	drawMap()
	drawAllies()
	drawMarks()

	local state = workspace:GetAttribute("RoundState")
	gui.Enabled = state ~= "MatchEnd" and not player:GetAttribute("MenuOpen") and not player:GetAttribute("Cinematic")
	local zone = if state == "Prep" or state == "Combat" or state == "RoundEnd" then Zone.Get(workspace:GetServerTimeNow()) else nil
	-- Sebelum zona 1 bergerak seluruh kota aman, jadi dindingnya belum digambar
	local closing = zone ~= nil and (zone.Stage > 1 or zone.Shrinking)
	ring.Parent = if closing then workspace else nil
	if not zone then
		currentCircle.Visible, nextCircle.Visible, alert.Visible = false, false, false
		return
	end
	if closing then
		drawWall(zone.Current)
	end
	place(currentCircle, if closing then zone.Current else nil)
	place(nextCircle, if zone.Next and zone.Next.Y > 0 then zone.Next else nil)

	local root = livingRoot(player)
	local outside = root ~= nil and state == "Combat" and Zone.Outside(zone, root.Position)
	alert.Visible = outside
	if outside then
		alertDamage.Text = `-{math.floor(zone.DamagePerSecond)} HP/S`
	end
end)
