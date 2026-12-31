--!strict
-- Logo rank di menu dan HUD, dengan efek bergerak untuk logo besar (GDD: Ranked). Gambarnya dari tools/make_rank_logos.ps1.
-- Efeknya makin ramai di tier yang makin tinggi; Iron sampai Gold sama. Hanya bergerak selama logonya terlihat.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local Ranked = require(ReplicatedStorage.Config.Ranked)

local TAU = 2 * math.pi
local WHITE = Color3.new(1, 1, 1)
local BACK, LOGO, FRONT = 1, 2, 3 -- ZIndex
local Cell = { Glow = 0, Flame = 1, Crystal = 2, Spark = 3, Rays = 4, Ring = 5, Comet = 6 } -- urutan di effects.png
local NUMBER_SIZE = 40 -- piksel; di bawah ini angka divisi tidak terbaca, jadi memakai logo tanpa angka
local TRAIL, TRAIL_STEP = 5, 0.26 -- potongan ekor cahaya, dan jaraknya dalam radian

type Move = (time: number) -> ()

local RankLogo = {}

local function newImage(name: string, id: string, x: number, y: number, size: number, layer: number, parent: Instance): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = name
	image.BackgroundTransparency = 1
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(0.5, 0.5)
	image.Size = UDim2.fromScale(1, 1)
	image.Image = id
	image.ImageRectOffset = Vector2.new(x, y)
	image.ImageRectSize = Vector2.new(size, size)
	image.ZIndex = layer
	image.Parent = parent
	return image
end

local function wave(time: number, period: number): number
	return 0.5 + 0.5 * math.sin(time / period * TAU)
end

-- Acak tetapi tetap untuk n yang sama
local function rand(n: number): number
	return math.abs(math.sin(n * 127.1 + 11.7) * 43758.5453) % 1
end

-- Ukuran dan jarak dalam bagian dari ukuran logo, dihitung dari tengahnya
local function place(image: ImageLabel, x: number, y: number, width: number, height: number, alpha: number, angle: number?)
	image.Position = UDim2.fromScale(0.5 + x, 0.5 + y)
	image.Size = UDim2.fromScale(width, height)
	image.ImageTransparency = 1 - alpha
	image.Rotation = math.deg(angle or 0)
end

local function makeEffects(tier: number, division: number?, logo: ImageLabel, holder: Frame): { Move }
	local moves: { Move } = {}
	local function add(cell: number, color: Color3, layer: number): ImageLabel
		local image = newImage("Effect", Ranked.Logos.Effects, cell % 4 * 256, 384 + cell // 4 * 256, 256, layer, holder)
		image.ImageColor3 = color
		return image
	end
	local function glow(color: Color3, x: number, y: number, radius: number, low: number, high: number, period: number, layer: number)
		local image = add(Cell.Glow, color, layer)
		table.insert(moves, function(time)
			place(image, x, y, radius * 2, radius * 2, low + (high - low) * wave(time, period))
		end)
	end
	-- Kilau yang lewat di atas logo
	local function shine(period: number, alpha: number)
		local image = newImage("Effect", Ranked.Logos.Effects, (tier - 1) * 128, ((division or 3) - 1) * 128, 128, FRONT, holder)
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = 20
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.4, 1),
			NumberSequenceKeypoint.new(0.5, 1 - alpha),
			NumberSequenceKeypoint.new(0.6, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
		gradient.Parent = image
		table.insert(moves, function(time)
			local progress = time % period / 0.9
			image.Visible = progress < 1
			gradient.Offset = Vector2.new(progress * 2 - 1, 0)
		end)
	end
	-- Cahaya yang mengelilingi logo, setengah putaran di belakangnya. Ekornya beberapa potong yang bertumpuk, supaya ikut melengkung
	local function orbit(color: Color3, count: number, tilt: number, speed: number, thickness: number)
		local cos, sin, sign = math.cos(tilt), math.sin(tilt), math.sign(speed)
		local function at(angle: number): (number, number)
			local x, y = math.cos(angle) * 0.54, math.sin(angle) * 0.17
			return x * cos - y * sin, x * sin + y * cos + 0.04
		end
		for index = 1, count do
			for piece = 0, TRAIL - 1 do
				local image, fade = add(Cell.Comet, WHITE:Lerp(color, math.min(1, 0.4 + piece * 0.3)), FRONT), 1 - piece / TRAIL
				table.insert(moves, function(time)
					local angle = time * speed + index * TAU / count - sign * piece * TRAIL_STEP
					local x, y = at(angle)
					local tailX, tailY = at(angle - sign * TRAIL_STEP * 2)
					local dx, dy = (x - tailX) / 0.85, (y - tailY) / 0.85
					image.ZIndex = if math.sin(angle) > 0 then FRONT else BACK
					-- Gambarnya digeser supaya kepalanya yang berada di jalur, bukan tengahnya
					place(image, x - dx * 0.39, y - dy * 0.39, math.sqrt(dx * dx + dy * dy), thickness * (0.4 + 0.6 * fade), fade, math.atan2(dy, dx))
				end)
			end
		end
	end
	-- Lidah api di belakang logo: terang di tepi logo, naik sambil mengecil dan menggelap
	local function flames(count: number, hot: Color3, cool: Color3, height: number)
		for index = 1, count do
			local image, side = add(Cell.Flame, hot, BACK), (index - 0.5) / count * 2 - 1
			table.insert(moves, function(time)
				local progress = (time / 1.3 + rand(index + 300)) % 1
				local size = 0.19 * (1 - progress * 0.7)
				local x = side * 0.46 * (1 - progress * 0.35) + math.sin(time * 3 + index * 2.3 + progress * 4) * 0.025
				local y = 0.1 - math.abs(side) * 0.1 - progress * height * (1.15 - math.abs(side) * 0.4)
				image.ImageColor3 = hot:Lerp(cool, progress)
				place(image, x, y, size * 2.7, size * 3.6, math.min(1, progress * 5) * (1 - progress * progress) * 0.85)
			end)
		end
	end
	-- Bara atau asap yang naik lalu hilang
	local function rise(count: number, life: number, color: Color3, size: number, alpha: number, seed: number)
		for index = 1, count do
			local image = add(Cell.Glow, color, if index % 2 == 0 then FRONT else BACK)
			table.insert(moves, function(time)
				local cycle = time / life + rand(index + seed)
				local progress, key = cycle % 1, index * 17 + cycle // 1 * 5 + seed
				local x = (rand(key) - 0.5) * 0.95 + math.sin(progress * 5 + key) * 0.04
				local width = size * (0.5 + rand(key + 7))
				place(image, x, 0.42 - progress * (0.7 + rand(key + 3) * 0.35), width, width, math.sin(progress * math.pi) * alpha)
			end)
		end
	end

	local name = Ranked.Tiers[tier].Name
	if name == "PLATINUM" then
		glow(Color3.fromRGB(50, 215, 195), 0, 0, 0.6, 0.26, 0.38, 3.2, BACK)
		orbit(Color3.fromRGB(90, 240, 220), 2, -0.32, 1.9, 0.24)
	elseif name == "DIAMOND" then
		glow(Color3.fromRGB(70, 150, 255), 0, 0, 0.64, 0.34, 0.5, 2.8, BACK)
		for index = 1, 6 do -- pecahan kristal yang melayang mengelilingi logo
			local image = add(Cell.Crystal, WHITE, FRONT)
			table.insert(moves, function(time)
				local angle = time * 0.7 + index * TAU / 6
				local depth = math.sin(angle)
				local size = (0.05 + 0.018 * (index % 3)) * (1 + depth * 0.25) * 2.13
				image.ZIndex = if depth > 0 then FRONT else BACK
				place(image, math.cos(angle) * 0.56, 0.05 + depth * 0.2 + math.sin(time * 1.7 + index * 2) * 0.025, size, size, 0.8 + depth * 0.2, math.sin(time + index * 1.7) * 0.35)
			end)
		end
		shine(2.5, 0.8)
		for index, spot in { Vector2.new(-0.38, -0.36), Vector2.new(0.36, -0.2), Vector2.new(0.02, -0.33), Vector2.new(-0.3, 0.16), Vector2.new(0.22, 0.32) } do
			local image = add(Cell.Spark, WHITE, FRONT)
			table.insert(moves, function(time)
				local progress = (time + index * 0.63) % 2.5 / 0.7
				local size = 0.21 * math.sin(math.min(progress, 1) * math.pi)
				image.Visible = progress < 1
				place(image, spot.X, spot.Y, size, size, 1, progress * 0.8)
			end)
		end
	elseif name == "PHANTOM" then
		glow(Color3.fromRGB(140, 60, 255), 0, 0, 0.65, 0.5, 0.75, 2.4, BACK)
		flames(11, Color3.fromRGB(225, 170, 255), Color3.fromRGB(135, 50, 255), 0.6)
		-- Bayangan logo yang membesar lalu hilang
		local echo = newImage("Effect", logo.Image, logo.ImageRectOffset.X, logo.ImageRectOffset.Y, 256, BACK, holder)
		table.insert(moves, function(time)
			local progress = time / 2.4 % 1
			place(echo, 0, -0.05 * progress, 1 + 0.28 * progress, 1 + 0.28 * progress, 0.5 * (1 - progress) * math.min(1, progress * 8))
			logo.Position = UDim2.fromScale(0.5, 0.5 + math.sin(time / 3 * TAU) * 0.015)
		end)
		orbit(Color3.fromRGB(165, 90, 255), 3, 0.3, 1.5, 0.34)
		for _, side in { -1, 1 } do
			glow(Color3.fromRGB(225, 180, 255), side * 0.095, 0, 0.12, 0.35, 1, 2.4, FRONT)
		end
		rise(4, 3.4, Color3.fromRGB(110, 50, 210), 0.3, 0.35, 90)
	elseif name == "OVERLORD" then
		glow(Color3.fromRGB(255, 60, 20), 0, 0, 0.64, 0.6, 0.85, 1.8, BACK)
		for index, color in { Color3.fromRGB(255, 200, 80), Color3.fromRGB(255, 90, 30) } do
			local image = add(Cell.Rays, color, BACK)
			table.insert(moves, function(time)
				place(image, 0, 0, 1.3, 1.3, 0.7, if index == 1 then time * 0.3 else -time * 0.45)
			end)
		end
		local ring = add(Cell.Ring, Color3.fromRGB(255, 205, 110), BACK)
		table.insert(moves, function(time)
			local progress = math.min(time % 1.8 / 1.1, 1)
			local size = (0.3 + 0.34 * math.sqrt(progress)) * 2.46
			place(ring, 0, 0, size, size, 0.75 * (1 - progress))
			local beat = 1 + 0.035 * wave(time, 1.8) ^ 2
			logo.Size = UDim2.fromScale(beat, beat)
		end)
		flames(11, Color3.fromRGB(255, 225, 120), Color3.fromRGB(255, 70, 15), 0.68)
		rise(8, 2.4, Color3.fromRGB(255, 170, 70), 0.08, 1, 40)
		orbit(Color3.fromRGB(255, 130, 30), 2, -0.42, 2.2, 0.38)
		orbit(Color3.fromRGB(255, 75, 25), 2, 0.42, -2.2, 0.38)
		shine(2.5, 0.6)
		glow(Color3.fromRGB(255, 90, 60), 0, -0.235, 0.12, 0.3, 0.9, 1.8, FRONT)
		for _, side in { -1, 1 } do
			glow(Color3.fromRGB(255, 210, 120), side * 0.12, 0.03, 0.11, 0.35, 1, 1.8, FRONT)
		end
	else
		shine(4, 0.45)
	end
	return moves
end

local function isShown(item: Instance?): boolean
	while item do
		if (item:IsA("GuiObject") and not item.Visible) or (item:IsA("LayerCollector") and not item.Enabled) then
			return false
		end
		item = item.Parent
	end
	return true
end

local moving: { [Frame]: { Move } } = {}
RunService.Heartbeat:Connect(function() -- bukan RenderStepped, karena server juga memakai logonya (Services/Leaderboard)
	local time = os.clock()
	for holder, moves in moving do
		if isShown(holder) then
			for _, move in moves do
				move(time)
			end
		end
	end
end)

-- Mengembalikan wadahnya, dan fungsi untuk memasang rating (nil = belum punya rank). effects = logo besar yang bergerak
function RankLogo.New(x: number, y: number, size: number, parent: Instance, effects: boolean?): (Frame, (number?) -> ())
	local holder = Instance.new("Frame")
	holder.Name = "RankLogo"
	holder.BackgroundTransparency = 1
	holder.Position = UDim2.fromOffset(x, y)
	holder.Size = UDim2.fromOffset(size, size)
	holder.Parent = parent
	local logo = newImage("Logo", "", 0, 0, 256, LOGO, holder)
	holder.Destroying:Once(function()
		moving[holder] = nil
	end)

	local shown = ""
	return holder, function(rating: number?)
		local title = Ranked.TitleOf(rating)
		if title == shown then
			return
		end
		shown = title
		local tier, division = Ranked.TierOf(rating or 0)
		logo.Image = Ranked.Logos.Images[if rating and size >= NUMBER_SIZE then division or 0 else 0]
		logo.ImageRectOffset = Vector2.new((tier - 1) % 4 * 256, (tier - 1) // 4 * 256)
		logo.ImageColor3 = if rating then WHITE else Color3.new(0.55, 0.55, 0.6)
		logo.ImageTransparency = if rating then 0 else 0.4
		logo.Position, logo.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
		moving[holder] = nil
		for _, item in holder:GetChildren() do
			if item.Name == "Effect" then
				item:Destroy()
			end
		end
		if effects and rating then
			moving[holder] = makeEffects(tier, division, logo, holder)
		end
	end
end

-- Tulisan rank seorang pemain dan warnanya; tier baru tampil setelah penempatan selesai
function RankLogo.Describe(player: Player): (string, Color3)
	local rating = player:GetAttribute("Rank") :: number?
	if rating then
		return Ranked.TitleOf(rating), Ranked.Tiers[(Ranked.TierOf(rating))].Color
	end
	local played = player:GetAttribute("RankPlayed") or 0
	return if played > 0 then `PLACEMENT {played}/{Ranked.Placement}` else "UNRANKED", Interface.Colors.Bone
end

return RankLogo
