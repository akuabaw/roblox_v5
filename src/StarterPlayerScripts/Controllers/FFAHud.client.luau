--!strict
-- HUD FFA (desain Figma "Versus 5 - HUD", page HUD FFA): skor, papan peringkat, kill feed, layar mati, dan hasil match.
-- Hanya membaca data dari Services/FFA: leaderstats, serta attribute Workspace MatchEndsAt dan MatchResult.
-- Menggantikan tampilan sementara Controllers/FFA (dimatikan). Tampil di Match mode FFA, dan di Lobby selama pemain InArena.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local Rules = require(ReplicatedStorage.Config.Rules)

while not workspace:GetAttribute("MapSiap") do
	task.wait()
end
local everyone = workspace:GetAttribute("Mode") == "FFA"
if not everyone and not workspace:GetAttribute("ArenaZone") then
	return
end

local COLORS, HEAVY, BOLD = Interface.Colors, Interface.Heavy, Interface.Bold
local LEFT, CENTER, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local GOAL = Rules.FFA.KillsToWin

local STREAK_TIME = 5 -- detik antar kill supaya dihitung beruntun
local STREAK_NAMES = { [2] = "DOUBLE KILL", [3] = "TRIPLE KILL", [4] = "QUAD KILL", [5] = "PENTA KILL" }
local LAST_KILLS = 5 -- peringatan saat pemimpin tinggal sekian kill lagi
local FEED_ROWS, FEED_TIME = 4, 6
local BOARD_ROWS = 5
local NAME_LENGTH = 16
local MATCH_WINDOW = 1 -- detik; kill dan mati yang datang sedekat ini dianggap satu kejadian

local player = Players.LocalPlayer

type Entry = { Player: any, Name: string, Kills: number, Deaths: number }

-- ===== Bahan =====
local function makeGui(name: string, order: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.DisplayOrder = order
	gui.Enabled = false
	return gui
end

-- Dua lapis: luar mengikuti ukuran layar, dalam untuk animasi muncul
local function makeGroup(name: string, anchor: Vector2, position: UDim2, width: number, height: number, parent: Instance): (Frame, UIScale)
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.AnchorPoint = anchor
	holder.Position = position
	holder.Size = UDim2.fromOffset(width, height)
	holder.BackgroundTransparency = 1
	holder.Parent = parent
	Interface.Fit(holder, 1920, 1080, 0.45)
	local content = Instance.new("Frame")
	content.Name = "Content"
	content.AnchorPoint = Vector2.new(0.5, 0.5)
	content.Position = UDim2.fromScale(0.5, 0.5)
	content.Size = UDim2.fromScale(1, 1)
	content.BackgroundTransparency = 1
	content.Parent = holder
	local scale = Instance.new("UIScale")
	scale.Parent = content
	return content, scale
end

local function pop(scale: UIScale)
	scale.Scale = 1.2
	TweenService:Create(scale, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- Panel lebar tersusun dari beberapa potongan, jadi warnanya diganti di potongannya
local function paint(plate: Instance, color: Color3, transparency: number)
	local wide = plate:FindFirstChild("Piece") ~= nil
	for _, part in if wide then plate:GetChildren() else { plate } do
		if part:IsA("Frame") and (part.Name == "Piece" or not wide) then
			part.BackgroundColor3 = color
			part.BackgroundTransparency = transparency
		end
	end
end

-- Sisi kiri papan skor miring ke arah sebaliknya
local function mirror(plate: Instance)
	for _, item in plate:GetDescendants() do
		if item:IsA("UIGradient") then
			item.Rotation = -item.Rotation
		end
	end
end

local function outlined(label: TextLabel): TextLabel
	label.TextStrokeTransparency = 0.6
	return label
end

local function textWidth(text: string, size: number, font: Font): number
	local params = Instance.new("GetTextBoundsParams")
	params.Text = text
	params.Size = size
	params.Font = font
	params.Width = 4000
	local ok, bounds = pcall(TextService.GetTextBoundsAsync, TextService, params)
	return if ok then bounds.X else #text * size * 0.5
end

local function shortName(name: string): string
	local upper = string.upper(name)
	local cut = utf8.offset(upper, NAME_LENGTH + 1)
	return if cut then string.sub(upper, 1, cut - 1) else upper
end

local function ordinal(place: number): string
	local last = place % 10
	local teen = place % 100 >= 11 and place % 100 <= 13
	return place .. (if teen then "TH" elseif last == 1 then "ST" elseif last == 2 then "ND" elseif last == 3 then "RD" else "TH")
end

-- ===== Data =====
local function inFFA(target: any): boolean
	return everyone or target:GetAttribute("InArena") == true
end

local function stat(target: any, name: string): number
	local stats = target:FindFirstChild("leaderstats")
	local object = stats and stats:FindFirstChild(name)
	return if object then object.Value else 0
end

local function rootOf(target: any): Instance?
	return target.Character and target.Character:FindFirstChild("HumanoidRootPart")
end

local function weaponOf(target: any): string?
	local root = rootOf(target)
	local slot = root and root:GetAttribute("Slot")
	local name = if root and slot and slot ~= "" then root:GetAttribute(slot) else nil
	return if name and ReplicatedStorage.WeaponModels:FindFirstChild(name) then name else nil
end

local function weaponTitle(name: string): string
	local config = require(ReplicatedStorage.Config.Weapons)[name] or require(ReplicatedStorage.Config.Melee)[name]
	return string.upper(if config then config.DisplayName else name)
end

-- Urutannya sama dengan Services/FFA: kill terbanyak, lalu mati paling sedikit
local function getRanking(): { Entry }
	local list: { Entry } = {}
	for _, other in Players:GetPlayers() do
		if inFFA(other) then
			table.insert(list, { Player = other, Name = shortName(other.DisplayName), Kills = stat(other, "Kills"), Deaths = stat(other, "Deaths") })
		end
	end
	table.sort(list, function(a, b)
		if a.Kills ~= b.Kills then
			return a.Kills > b.Kills
		elseif a.Deaths ~= b.Deaths then
			return a.Deaths < b.Deaths
		end
		return a.Player.UserId < b.Player.UserId
	end)
	return list
end

local function placeOf(ranking: { Entry }, target: any): number
	for place, entry in ranking do
		if entry.Player == target then
			return place
		end
	end
	return #ranking + 1
end

-- ===== Papan skor (atas tengah) =====
local hud = makeGui("FFAHud", 3)
local score = makeGroup("Score", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 4), 746, 120, hud)

local youWing = Interface.Plate("Frame", "YouWing", 32, 0, 154, 44, COLORS.Ink, 0.1, score)
mirror(youWing)
Interface.Plate("Frame", "EnemyWing", 560, 0, 154, 44, COLORS.Ink, 0.1, score)
-- Tengah: dua panel miring berlawanan, sambungannya ditutup persegi
mirror(Interface.Plate("Frame", "MiddleLeft", 274, 0, 110, 66, COLORS.Ink, 0, score))
Interface.Plate("Frame", "MiddleRight", 362, 0, 110, 66, COLORS.Ink, 0, score)
local middle = Instance.new("Frame")
middle.Name = "Middle"
middle.BorderSizePixel = 0
middle.BackgroundColor3 = COLORS.Ink
middle.Position = UDim2.fromOffset(320, 0)
middle.Size = UDim2.fromOffset(106, 66)
middle.Parent = score
mirror(Interface.Plate("Frame", "YouPlate", 181, 0, 104, 66, COLORS.Amber, 0, score))
Interface.Plate("Frame", "EnemyPlate", 461, 0, 104, 66, COLORS.Enemy, 0, score)

local youRank = Interface.Label("Rank", "", 52, 6, 70, 32, HEAVY, COLORS.Amber, LEFT, score)
Interface.Label("You", "YOU", 118, 12, 54, 21, BOLD, COLORS.Bone, RIGHT, score)
local youKills = Interface.Label("Kills", "0", 181, 5, 104, 56, HEAVY, COLORS.Ink, CENTER, score)
local clock = Interface.Label("Time", "0:00", 290, 3, 166, 42, HEAVY, COLORS.Bone, CENTER, score)
Interface.Label("Mode", "FREE FOR ALL", 290, 45, 166, 17, BOLD, COLORS.Amber, CENTER, score)
local enemyKills = Interface.Label("EnemyKills", "0", 461, 5, 104, 56, HEAVY, COLORS.Ink, CENTER, score)
local enemyName = Interface.Label("EnemyName", "", 576, 12, 74, 21, BOLD, COLORS.Bone, LEFT, score)
enemyName.TextTruncate = Enum.TextTruncate.AtEnd
local enemyRank = Interface.Label("EnemyRank", "", 630, 6, 70, 32, HEAVY, COLORS.Enemy, RIGHT, score)
local goalParts: { Frame } = {}
do
	local step = 346 / GOAL
	for index = 1, GOAL do
		goalParts[index] = Interface.Plate("Frame", "Goal", 200 + (index - 1) * step, 76, step + 0.5, 13, COLORS.Ink, 0.1, score)
	end
end
outlined(Interface.Label("Goal", `FIRST TO {GOAL} KILLS`, 200, 94, 346, 19, BOLD, COLORS.Bone, CENTER, score))

local function updateScore(ranking: { Entry })
	local place = placeOf(ranking, player)
	local mine = stat(player, "Kills")
	local rival = if place == 1 then ranking[2] else ranking[1]
	local theirs = if rival then rival.Kills else 0
	youRank.Text, youKills.Text = ordinal(place), tostring(mine)
	enemyKills.Text = tostring(theirs)
	enemyName.Text = if rival then rival.Name else "NO RIVAL"
	enemyName.Size = UDim2.fromOffset(if rival then 74 else 110, 21)
	enemyRank.Text = if rival then ordinal(placeOf(ranking, rival.Player)) else ""
	-- Yang tertinggal di depan, sisa jarak ke pemimpin memakai warna pemimpin
	local behind = math.min(mine, theirs)
	for index, part in goalParts do
		local color = COLORS.Ink
		if index <= math.max(mine, theirs) then
			local own = if index <= behind then mine <= theirs else mine > theirs
			color = if own then COLORS.Amber else COLORS.Enemy
		end
		part.BackgroundColor3 = color
		part.BackgroundTransparency = if color == COLORS.Ink then 0.1 else 0
	end
	local left = math.max(0, math.ceil((workspace:GetAttribute("MatchEndsAt") or 0) :: number - workspace:GetServerTimeNow()))
	clock.Text = `{left // 60}:{string.format("%02d", left % 60)}`
	clock.TextColor3 = if left <= 30 then COLORS.Enemy else COLORS.Bone
end

-- ===== Papan peringkat (kiri bawah, di atas petunjuk ALT) =====
type Row = { Rank: Frame, Plate: Frame, Place: TextLabel, Name: TextLabel, Kills: TextLabel }
local function makeRow(x: number, y: number, width: number, parent: Instance): Row
	local rank = Interface.Plate("Frame", "RankPlate", x, y, 50, 38, COLORS.Ink, 0.15, parent)
	local plate = Interface.Plate("Frame", "NamePlate", x + 44, y, width - 44, 38, COLORS.Ink, 0.15, parent)
	local name = Interface.Label("Name", "", x + 66, y + 7, width - 130, 25, BOLD, COLORS.Bone, LEFT, parent)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	return {
		Rank = rank,
		Plate = plate,
		Place = Interface.Label("Place", "", x, y + 6, 50, 27, HEAVY, COLORS.Bone, CENTER, parent),
		Name = name,
		Kills = Interface.Label("Kills", "", x + width - 74, y + 5, 58, 29, HEAVY, COLORS.Bone, RIGHT, parent),
	}
end
local function setRow(row: Row, place: number, entry: Entry?)
	for _, object in row :: any do
		object.Visible = entry ~= nil
	end
	if not entry then
		return
	end
	local own = entry.Player == player
	local text = if own then COLORS.Ink else COLORS.Bone
	paint(row.Plate, if own then COLORS.Amber else COLORS.Ink, if own then 0 else 0.15)
	paint(row.Rank, if own then COLORS.Amber elseif place == 1 then COLORS.Enemy else COLORS.Ink, if own or place == 1 then 0 else 0.15)
	row.Place.Text, row.Name.Text, row.Kills.Text = tostring(place), entry.Name, tostring(entry.Kills)
	row.Place.TextColor3 = if own or place == 1 then COLORS.Ink else COLORS.Bone
	row.Name.TextColor3, row.Kills.TextColor3 = text, text
end

local board = makeGroup("Board", Vector2.new(0, 1), UDim2.new(0, 24, 1, -92), 290, BOARD_ROWS * 45 - 7, hud)
local boardRows: { Row } = {}
for index = 1, BOARD_ROWS do
	boardRows[index] = makeRow(0, (index - 1) * 45, 290, board)
end
local function updateBoard(ranking: { Entry })
	local own = placeOf(ranking, player)
	for index, row in boardRows do
		local shift = BOARD_ROWS - math.min(#ranking, BOARD_ROWS) -- rapat ke bawah saat pemain sedikit
		local place = index - shift
		if index == BOARD_ROWS and own > BOARD_ROWS then
			place = own -- diri sendiri selalu tampil
		end
		setRow(row, place, if place >= 1 then ranking[place] else nil)
	end
end

-- ===== Kill feed (kanan atas) =====
local feed = makeGroup("Feed", Vector2.new(1, 0), UDim2.new(1, -28, 0, 4), 600, FEED_ROWS * 46, hud)
type FeedRow = { Frame: Frame, EndsAt: number }
local feedRows: { FeedRow } = {}
local function layoutFeed()
	for index, row in feedRows do
		row.Frame.Position = UDim2.new(1, 0, 0, (index - 1) * 46)
	end
end
local function addFeed(killer: string?, victim: string, weapon: string?, own: boolean, lost: boolean)
	local killerWidth = if killer then textWidth(killer, 23, BOLD) else 0
	local victimText = if killer then victim else victim .. " DIED"
	local victimWidth = textWidth(victimText, 23, BOLD)
	local gun = if killer then (if weapon then 78 else 12) else 0
	local width = 22 + killerWidth + gun + victimWidth + 24
	local row = Instance.new("Frame")
	row.Name = "Row"
	row.AnchorPoint = Vector2.new(1, 0)
	row.Size = UDim2.fromOffset(width, 38)
	row.BackgroundTransparency = 1
	local back = if own then COLORS.Amber elseif lost then COLORS.Enemy else COLORS.Ink
	local front = if own or lost then COLORS.Ink else COLORS.Bone
	Interface.Plate("Frame", "Plate", 0, 0, width, 38, back, if own or lost then 0 else 0.12, row)
	if killer then
		Interface.Label("Killer", killer, 22, 7, killerWidth + 4, 23, BOLD, front, LEFT, row)
	end
	if killer and weapon then
		Interface.Silhouette(ReplicatedStorage.WeaponModels[weapon], 22 + killerWidth + 8, 5, 62, 28, front, row)
	end
	Interface.Label("Victim", victimText, 22 + killerWidth + gun, 7, victimWidth + 4, 23, BOLD, front, LEFT, row)
	table.insert(feedRows, 1, { Frame = row, EndsAt = os.clock() + FEED_TIME })
	while #feedRows > FEED_ROWS do
		(table.remove(feedRows) :: FeedRow).Frame:Destroy()
	end
	layoutFeed()
	row.Parent = feed
end
local function clearFeed(all: boolean)
	for index = #feedRows, 1, -1 do
		if all or os.clock() > feedRows[index].EndsAt then
			(table.remove(feedRows, index) :: FeedRow).Frame:Destroy()
		end
	end
end

-- ===== Judul besar dengan garis di kedua sisi (kill, mati, dan hasil) =====
type Heading = { Small: TextLabel, Big: TextLabel, Slashes: { Frame }, Width: number, Size: number }
local function makeHeading(parent: Instance, width: number, smallSize: number, bigSize: number, slashHeight: number): Heading
	local small = outlined(Interface.Label("Small", "", 0, 0, width, smallSize, BOLD, COLORS.Bone, CENTER, parent))
	-- Roblox membatasi TextSize di 100; yang lebih besar memakai UIScale
	local zoom = math.max(1, bigSize / 100)
	local big = outlined(Interface.Label("Big", "", 0, smallSize, width / zoom, bigSize / zoom, HEAVY, COLORS.Bone, CENTER, parent))
	Instance.new("UIScale", big).Scale = zoom
	local slashes: { Frame } = {}
	for index, wide in { 0.55, 0.95, 0.95, 0.55 } do
		slashes[index] = Interface.Plate("Frame", "Slash", 0, smallSize + (bigSize - slashHeight) / 2, slashHeight * wide, slashHeight, COLORS.Bone, 0, parent)
	end
	return { Small = small, Big = big, Slashes = slashes, Width = width, Size = bigSize }
end
local function setHeading(heading: Heading, small: string, big: string, color: Color3)
	local half = textWidth(big, 100, HEAVY) * heading.Size / 200
	heading.Small.Text, heading.Small.TextColor3 = small, color
	heading.Big.Text = big
	local center, height = heading.Width / 2, heading.Slashes[1].Size.Y.Offset
	local gap = height * 0.35
	local narrow, wide = heading.Slashes[1].Size.X.Offset, heading.Slashes[2].Size.X.Offset
	local x = {
		center - half - gap - wide - narrow - height * 0.02,
		center - half - gap - wide + height * 0.04,
		center + half + gap - height * 0.04,
		center + half + gap + wide + height * 0.02,
	}
	for index, slash in heading.Slashes do
		slash.Position = UDim2.fromOffset(x[index], slash.Position.Y.Offset)
		slash.BackgroundColor3 = color
	end
end

-- ===== Kill sendiri: nama menghantam plat, X di crosshair, kilat di tepi layar, dan bunyi =====
local KILL_TIME = 1.8 -- detik tampil
local killGroup = makeGroup("Kill", Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.55), 1100, 122, hud)
local killTop = outlined(Interface.Label("Top", "", 0, 0, 1100, 32, HEAVY, COLORS.Amber, CENTER, killGroup))
local killClip = Instance.new("Frame") -- melebar dari tengah, membuka plat di dalamnya
killClip.Name = "Clip"
killClip.AnchorPoint = Vector2.new(0.5, 0)
killClip.Position = UDim2.fromOffset(550, 38)
killClip.Size = UDim2.fromOffset(0, 62)
killClip.BackgroundTransparency = 1
killClip.ClipsDescendants = true
killClip.Parent = killGroup
local killName = Interface.Label("Name", "", 0, 0, 1000, 54, HEAVY, COLORS.Ink, CENTER, killGroup)
killName.AnchorPoint = Vector2.new(0.5, 0.5)
killName.Position = UDim2.fromOffset(550, 69)
killName.ZIndex = 3
local killNameScale = Instance.new("UIScale")
killNameScale.Parent = killName
local killSlashes: { Frame } = {}
for index, width in { 20, 36, 36, 20 } do
	killSlashes[index] = Interface.Plate("Frame", "Slash", 0, 48, width, 42, COLORS.Amber, 0, killGroup)
end
local killPips: { Frame } = {}
for index = 1, 5 do
	killPips[index] = Interface.Plate("Frame", "Pip", 550 - 105 + (index - 1) * 42, 108, 40, 11, COLORS.Amber, 0, killGroup)
end

local effects = makeGui("FFAEffects", 1)
effects.ScreenInsets = Enum.ScreenInsets.None
local marker = Instance.new("Frame") -- X di crosshair
marker.Name = "Marker"
marker.AnchorPoint = Vector2.new(0.5, 0.5)
marker.Position = UDim2.fromScale(0.5, 0.5)
marker.Size = UDim2.fromOffset(60, 60)
marker.BackgroundTransparency = 1
marker.Parent = effects
local markerScale = Instance.new("UIScale")
markerScale.Parent = marker
local markerBars: { Frame } = {}
for _, corner in { Vector2.new(-1, -1), Vector2.new(1, -1), Vector2.new(-1, 1), Vector2.new(1, 1) } do
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 0.5)
	bar.Position = UDim2.fromOffset(30 + corner.X * 15, 30 + corner.Y * 15)
	bar.Size = UDim2.fromOffset(20, 5)
	bar.Rotation = if corner.X == corner.Y then 45 else -45
	bar.BorderSizePixel = 0
	bar.BackgroundTransparency = 1
	bar.Parent = marker
	table.insert(markerBars, bar)
end
local edges: { Frame } = {}
for side = 0, 1 do
	local edge = Instance.new("Frame")
	edge.Name = "Edge"
	edge.AnchorPoint = Vector2.new(side, 0)
	edge.Position = UDim2.fromScale(side, 0)
	edge.Size = UDim2.fromScale(0.2, 1)
	edge.BorderSizePixel = 0
	edge.BackgroundTransparency = 1
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = side * 180
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.4, 0.7),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Parent = edge
	edge.Parent = effects
	edges[side + 1] = edge
end

-- Dentuman dari suara kena yang sudah ada, ditambah denting yang naik tiap kill beruntun
local function makeSound(asset: string, volume: number): Sound
	local sound = Instance.new("Sound")
	sound.Name = "Kill"
	sound.SoundId = asset
	sound.Volume = volume
	sound.Parent = effects
	return sound
end
local thump = makeSound(require(ReplicatedStorage.Config.Sounds).Sounds.HitConfirm.Asset, 1.1)
local ding = makeSound("rbxasset://sounds/electronicpingshort.wav", 0.55)

local function animate(object: Instance, time: number, style: Enum.EasingStyle, goal: { [string]: any }): Tween
	local tween = TweenService:Create(object, TweenInfo.new(time, style, Enum.EasingDirection.Out), goal)
	tween:Play()
	return tween
end

-- Serpihan plat, cincin di crosshair, "+1" ke papan skor, dan badan korban menyala
type Shard = { Frame: Frame, X: number, Y: number, VX: number, VY: number, Spin: number, Born: number, Life: number }
local shards: { Shard } = {}
local random = Random.new()
local function burst(width: number, count: number, color: Color3)
	for _ = 1, count do
		local side = random:NextNumber(-1, 1)
		local size = random:NextNumber(8, 24)
		local frame = Interface.Plate("Frame", "Shard", 0, 0, size, size * random:NextNumber(0.4, 1), if random:NextNumber() < 0.3 then COLORS.Bone else color, 0, killGroup)
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.ZIndex = 4
		table.insert(shards, {
			Frame = frame,
			X = 550 + side * width / 2,
			Y = 69 + random:NextNumber(-26, 26),
			VX = side * random:NextNumber(250, 760),
			VY = random:NextNumber(-520, -60),
			Spin = random:NextNumber(-500, 500),
			Born = os.clock(),
			Life = random:NextNumber(0.4, 0.75),
		})
	end
end

local ring = Instance.new("Frame")
ring.Name = "Ring"
ring.AnchorPoint = Vector2.new(0.5, 0.5)
ring.Position = UDim2.fromScale(0.5, 0.5)
ring.BackgroundTransparency = 1
ring.Parent = effects
Instance.new("UICorner", ring).CornerRadius = UDim.new(0.5, 0)
local ringStroke = Instance.new("UIStroke")
ringStroke.Transparency = 1
ringStroke.Parent = ring

local flash = Instance.new("Frame")
flash.Name = "Flash"
flash.Size = UDim2.fromScale(1, 1)
flash.BorderSizePixel = 0
flash.BackgroundColor3 = COLORS.Bone
flash.BackgroundTransparency = 1
flash.Parent = effects

-- Kamera: tersentak maju lalu bergoyang. Hanya diputar pada sumbu pandang, jadi arah bidikan tidak bergeser
local shakeAt, shakePower = -1, 0
RunService:BindToRenderStep("FFAKillKick", Enum.RenderPriority.Camera.Value + 2, function(deltaTime: number)
	local since = os.clock() - shakeAt
	if since < 0.45 then
		local camera = workspace.CurrentCamera
		camera.CFrame *= CFrame.Angles(0, 0, math.rad(shakePower * math.exp(-since * 9) * math.sin(since * 42)))
	end
	for index = #shards, 1, -1 do
		local shard = shards[index]
		local age = os.clock() - shard.Born
		if age > shard.Life then
			shard.Frame:Destroy()
			table.remove(shards, index)
			continue
		end
		shard.VY += 1500 * deltaTime
		shard.X += shard.VX * deltaTime
		shard.Y += shard.VY * deltaTime
		shard.Frame.Position = UDim2.fromOffset(shard.X, shard.Y)
		shard.Frame.Rotation = shard.Spin * age
		shard.Frame.BackgroundTransparency = (age / shard.Life) ^ 2
	end
end)

local plusOne = outlined(Interface.Label("PlusOne", "+1", 0, 0, 90, 54, HEAVY, COLORS.Amber, CENTER, hud))
plusOne.AnchorPoint = Vector2.new(0.5, 0.5)
plusOne.Visible = false
local plusScale = Instance.new("UIScale")
plusScale.Parent = plusOne
youKills.AnchorPoint = Vector2.new(0.5, 0.5)
youKills.Position = UDim2.fromOffset(233, 33)
local scoreScale = Instance.new("UIScale")
scoreScale.Parent = youKills
local function flyToScore(id: number, isLatest: () -> boolean)
	local from = killGroup.AbsolutePosition + killGroup.AbsoluteSize * Vector2.new(0.5, 0.55) - hud.AbsolutePosition
	local to = youKills.AbsolutePosition + youKills.AbsoluteSize / 2 - hud.AbsolutePosition
	plusOne.Visible, plusOne.TextTransparency = true, 0
	plusOne.Position = UDim2.fromOffset(from.X + killGroup.AbsoluteSize.X * 0.1, from.Y - killGroup.AbsoluteSize.Y * 0.95) -- di kanan crosshair
	plusScale.Scale = 0.4
	animate(plusScale, 0.16, Enum.EasingStyle.Back, { Scale = 1.1 })
	task.wait(0.22)
	if not isLatest() then
		return
	end
	TweenService:Create(plusScale, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.7 }):Play()
	local move = TweenService:Create(plusOne, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromOffset(to.X, to.Y) })
	move:Play()
	move.Completed:Wait()
	if isLatest() then
		plusOne.Visible = false
	end
	scoreScale.Scale = 1.7
	animate(scoreScale, 0.35, Enum.EasingStyle.Elastic, { Scale = 1 })
end

local function lightBody(character: Model?, color: Color3)
	if not character then
		return
	end
	local glow = Instance.new("Highlight")
	glow.FillColor, glow.OutlineColor = color, COLORS.Bone
	glow.FillTransparency, glow.OutlineTransparency = 0.05, 0
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Adornee = character
	glow.Parent = effects
	animate(glow, 0.7, Enum.EasingStyle.Quad, { FillTransparency = 1, OutlineTransparency = 1 })
	Debris:AddItem(glow, 0.8)
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		local spot = Instance.new("Attachment")
		spot.WorldPosition = root.Position
		spot.Parent = workspace.Terrain
		local sparks = Instance.new("ParticleEmitter")
		sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparks.Color = ColorSequence.new(COLORS.Bone, color)
		sparks.LightEmission = 1
		sparks.Size = NumberSequence.new(0.7, 0)
		sparks.Lifetime = NumberRange.new(0.35, 0.8)
		sparks.Speed = NumberRange.new(12, 28)
		sparks.SpreadAngle = Vector2.new(180, 180)
		sparks.Acceleration = Vector3.new(0, -35, 0)
		sparks.Drag = 2
		sparks.Enabled = false
		sparks.Parent = spot
		sparks:Emit(36)
		Debris:AddItem(spot, 1.2)
	end
end

-- Bayangan merah dan biru yang menyatu dengan nama
local ghosts: { TextLabel } = {}
for index, color in { COLORS.Enemy, COLORS.Ally } do
	local ghost = Interface.Label("Ghost", "", 0, 0, 1000, 54, HEAVY, color, CENTER, killGroup)
	ghost.AnchorPoint = Vector2.new(0.5, 0.5)
	ghost.ZIndex = 2
	ghost.TextTransparency = 1
	ghosts[index] = ghost
end

local killShown = 0 -- nomor kill terakhir; yang lama tidak menutup yang baru
local killActive = false
local function showKill(name: string, count: number, headshot: boolean, victim: Model?)
	local width = textWidth(name, 54, HEAVY) + 84
	killShown += 1
	local id = killShown
	local color = if count >= 4 then COLORS.Enemy else COLORS.Amber
	local streakName = if count < 2 then "ELIMINATED" else STREAK_NAMES[count] or `{count} KILLS IN A ROW`
	killTop.Text = if headshot then streakName .. "  /  HEADSHOT" else streakName
	killTop.TextColor3, killTop.TextTransparency, killTop.TextStrokeTransparency = if count >= 4 then COLORS.Bone else color, 0, 0.6
	killTop.Position = UDim2.fromOffset(0, 14)
	animate(killTop, 0.18, Enum.EasingStyle.Quad, { Position = UDim2.fromOffset(0, 0) })

	-- Plat dibuat ulang karena lebarnya mengikuti nama
	killClip:ClearAllChildren()
	for _, layer in { { color, 0 }, { COLORS.Bone, 0 } } :: { { any } } do
		local plate = Interface.Plate("Frame", "Plate", 0, 0, width, 62, layer[1], layer[2], killClip)
		plate.AnchorPoint = Vector2.new(0.5, 0)
		plate.Position = UDim2.fromScale(0.5, 0)
		if layer[1] == COLORS.Bone then -- kilat putih yang memudar
			local wide = plate:FindFirstChild("Piece") ~= nil
			for _, part in if wide then plate:GetChildren() else { plate } do
				if part:IsA("Frame") then
					animate(part, 0.3, Enum.EasingStyle.Quad, { BackgroundTransparency = 1 })
				end
			end
		end
	end
	killClip.Size = UDim2.fromOffset(width * 0.3, 62)
	animate(killClip, 0.14, Enum.EasingStyle.Quint, { Size = UDim2.fromOffset(width, 62) })

	-- Kilap yang menyapu plat setelah hantaman
	local shine = Interface.Plate("Frame", "Shine", -90, 0, 70, 62, COLORS.Bone, 0.35, killClip)
	shine.ZIndex = 2
	TweenService:Create(shine, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, 0, false, 0.3), { Position = UDim2.fromOffset(width + 40, 0) }):Play()

	killName.Text, killName.TextTransparency = name, 0
	killName.Rotation = random:NextNumber(-7, 7)
	killNameScale.Scale = 2.8
	animate(killNameScale, 0.22, Enum.EasingStyle.Back, { Scale = 1 })
	animate(killName, 0.22, Enum.EasingStyle.Back, { Rotation = 0 })
	for index, ghost in ghosts do
		ghost.Text = name
		ghost.Position = UDim2.fromOffset(550 + (index * 2 - 3) * 90, 69)
		ghost.TextTransparency = 0.15
		animate(ghost, 0.35, Enum.EasingStyle.Quint, { Position = UDim2.fromOffset(550, 69) })
		TweenService:Create(ghost, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
	end
	burst(width, math.min(14 + count * 5, 38), color)
	shakeAt, shakePower = os.clock(), math.min(1.1 + count * 0.25, 2.4)
	workspace.CurrentCamera.FieldOfView -= math.min(3 + count, 7) -- Controllers/Camera mengembalikannya perlahan
	task.spawn(lightBody, victim, color)
	task.spawn(flyToScore, id, function()
		return killShown == id
	end)
	ring.Size = UDim2.fromOffset(24, 24)
	ringStroke.Color, ringStroke.Thickness, ringStroke.Transparency = color, 7, 0
	animate(ring, 0.4, Enum.EasingStyle.Quint, { Size = UDim2.fromOffset(150 + count * 22, 150 + count * 22) })
	animate(ringStroke, 0.4, Enum.EasingStyle.Quad, { Thickness = 0.5, Transparency = 1 })
	if count >= 3 then
		flash.BackgroundTransparency = 0.72
		animate(flash, 0.25, Enum.EasingStyle.Quad, { BackgroundTransparency = 1 })
	end

	for index, slash in killSlashes do
		local left = index <= 2
		local offset = if index == 1 or index == 4 then width / 2 + 34 else width / 2 + 2
		local x = if left then 550 - offset - slash.Size.X.Offset + 4 else 550 + offset - 4
		slash.BackgroundColor3, slash.BackgroundTransparency = color, 0
		slash.Position = UDim2.fromOffset(if left then x + 90 else x - 90, 48)
		animate(slash, 0.28, Enum.EasingStyle.Back, { Position = UDim2.fromOffset(x, 48) })
	end
	for index, pip in killPips do
		pip.Visible = count >= 2
		pip.BackgroundColor3 = if index <= count then color else COLORS.Ink
		pip.BackgroundTransparency = if index <= count then 0 else 0.35
		-- Potongan yang baru terisi jatuh dari atas dengan kilat putih
		pip.Position = UDim2.fromOffset(pip.Position.X.Offset, if index == count then 84 else 108)
		if index == count then
			pip.BackgroundColor3 = COLORS.Bone
			TweenService:Create(pip, TweenInfo.new(0.35, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out, 0, false, 0.12), { Position = UDim2.fromOffset(pip.Position.X.Offset, 108), BackgroundColor3 = color }):Play()
		end
	end
	killActive = true

	-- X di crosshair: kuning untuk headshot, merah untuk badan
	markerScale.Scale = 2.1
	animate(markerScale, 0.13, Enum.EasingStyle.Quint, { Scale = 1 })
	for _, bar in markerBars do
		bar.BackgroundColor3 = if headshot then COLORS.Amber else COLORS.Enemy
		bar.BackgroundTransparency = 0
		TweenService:Create(bar, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.3), { BackgroundTransparency = 1 }):Play()
	end
	for _, edge in edges do
		edge.BackgroundColor3 = color
		edge.BackgroundTransparency = math.max(0.25, 0.7 - count * 0.1)
		animate(edge, 0.5, Enum.EasingStyle.Quad, { BackgroundTransparency = 1 })
	end
	thump.PlaybackSpeed = 0.6
	thump:Play()
	ding.PlaybackSpeed = math.min(2, (if headshot then 1.15 else 0.95) + (count - 1) * 0.14)
	ding:Play()

	task.delay(KILL_TIME, function()
		if killShown ~= id then
			return
		end
		animate(killClip, 0.16, Enum.EasingStyle.Quad, { Size = UDim2.fromOffset(0, 62) })
		animate(killName, 0.12, Enum.EasingStyle.Quad, { TextTransparency = 1 })
		animate(killTop, 0.12, Enum.EasingStyle.Quad, { TextTransparency = 1, TextStrokeTransparency = 1 })
		for _, slash in killSlashes do
			animate(slash, 0.12, Enum.EasingStyle.Quad, { BackgroundTransparency = 1 })
		end
		task.wait(0.18)
		if killShown == id then
			killActive = false
		end
	end)
end

-- ===== Spanduk (di bawah papan skor) =====
type Banner = { Title: string, Text: string, Badge: string, Color: Color3 }
local banner, bannerScale = makeGroup("Banner", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 136), 470, 92, hud)
local bannerAccents = {
	Interface.Plate("Frame", "Accent1", 0, 0, 36, 92, COLORS.Amber, 0, banner),
	Interface.Plate("Frame", "Accent2", 18, 0, 46, 92, COLORS.Amber, 0, banner),
}
Interface.Plate("Frame", "Plate", 46, 0, 354, 92, COLORS.Ink, 0.06, banner)
local bannerBadge = Interface.Plate("Frame", "Badge", 380, 0, 90, 92, COLORS.Amber, 0, banner)
local bannerTitle = Interface.Label("Title", "", 78, 14, 300, 46, HEAVY, COLORS.Bone, LEFT, banner)
local bannerText = Interface.Label("Text", "", 74, 62, 300, 18, BOLD, COLORS.Amber, LEFT, banner)
local bannerValue = Interface.Label("Value", "", 380, 30, 90, 34, HEAVY, COLORS.Ink, CENTER, banner)
local bannerQueue: { Banner } = {}
local bannerUntil = 0
local function updateBanner()
	if os.clock() < bannerUntil then
		return
	end
	local upcoming = table.remove(bannerQueue, 1)
	banner.Visible = upcoming ~= nil
	if upcoming then
		bannerTitle.Text, bannerText.Text, bannerValue.Text = upcoming.Title, upcoming.Text, upcoming.Badge
		bannerText.TextColor3 = upcoming.Color
		bannerBadge.BackgroundColor3 = upcoming.Color
		for _, accent in bannerAccents do
			accent.BackgroundColor3 = upcoming.Color
		end
		bannerUntil = os.clock() + 2.4
		pop(bannerScale)
	end
end
local function showBanner(title: string, text: string, badge: string, color: Color3)
	if #bannerQueue < 2 then
		table.insert(bannerQueue, { Title = title, Text = text, Badge = badge, Color = color })
	end
end

-- ===== Layar mati dan hasil match =====
local overlay = makeGui("FFAOverlay", 2) -- di atas HUD tempur, di bawah papan skor
overlay.ScreenInsets = Enum.ScreenInsets.None
local dim = Instance.new("Frame")
dim.Name = "Dim"
dim.Size = UDim2.fromScale(1, 1)
dim.BorderSizePixel = 0
dim.BackgroundColor3 = Color3.fromRGB(36, 14, 24)
dim.BackgroundTransparency = 0.4
dim.Parent = overlay

local death, deathScale = makeGroup("Death", Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.31), 1400, 300, overlay)
local deathHeading = makeHeading(death, 1400, 34, 140, 84)
local killerPanel = Instance.new("Frame")
killerPanel.Name = "Killer"
killerPanel.BackgroundTransparency = 1
killerPanel.Position = UDim2.fromOffset(430, 192)
killerPanel.Size = UDim2.fromOffset(540, 92)
killerPanel.Parent = death
Interface.Plate("Frame", "Plate", 0, 0, 540, 92, COLORS.Ink, 0.08, killerPanel)
local killerWeapon = Interface.Label("Weapon", "", 206, 14, 240, 27, HEAVY, COLORS.Bone, LEFT, killerPanel)
local killerHealth = Interface.Label("Health", "", 440, 20, 70, 50, HEAVY, COLORS.Bone, CENTER, killerPanel)
local killerParts: { Frame } = {}
for index = 1, 10 do
	killerParts[index] = Interface.Plate("Frame", "Part", 200 + (index - 1) * 22.5, 53, 22, 17, COLORS.Bone, 0, killerPanel)
end
local killerView: ViewportFrame? = nil

local respawn = makeGroup("Respawn", Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.76), 420, 80, overlay)
local respawnLabel = outlined(Interface.Label("Title", "", 0, 0, 420, 44, HEAVY, COLORS.Bone, CENTER, respawn))
local respawnParts: { Frame } = {}
for index = 1, 10 do
	Interface.Plate("Frame", "Back", 40 + (index - 1) * 34, 56, 34, 16, COLORS.Ink, 0.2, respawn)
	respawnParts[index] = Interface.Plate("Frame", "Fill", 40 + (index - 1) * 34, 56, 34, 16, COLORS.Amber, 1, respawn)
end
local function setCountdown(text: string, elapsed: number, duration: number)
	respawnLabel.Text = `{text} {math.max(1, math.ceil(duration - elapsed))}`
	local filled = math.clamp(elapsed / math.max(duration, 0.1), 0, 1) * #respawnParts
	for index, part in respawnParts do
		part.BackgroundTransparency = 1 - math.clamp(filled - index + 1, 0, 1)
	end
end

local final, finalScale = makeGroup("Result", Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.27), 1400, 380, overlay)
local finalHeading = makeHeading(final, 1400, 34, 140, 84)
local finalRows: { Row } = {}
for index = 1, 3 do
	finalRows[index] = makeRow(450, 200 + (index - 1) * 46, 500, final)
end

-- ===== Kejadian =====
type Seen = { Kills: number, Deaths: number }
type Kill = { Killer: any, Weapon: string?, At: number }
type Death = { Victim: any, Name: string, At: number }
local seen: { [any]: Seen } = {}
local kills: { Kill } = {}
local deaths: { Death } = {}
local streak, lastKillAt = 0, 0
local leading, warned = false, false
local deadAt: number? = nil
local killedBy: Kill? = nil
local resultAt: number? = nil

local function onKill(entry: Kill, victim: Death)
	local killerName = shortName(entry.Killer.DisplayName)
	task.spawn(addFeed, killerName, victim.Name, entry.Weapon, entry.Killer == player, victim.Victim == player)
	if victim.Victim == player then
		killedBy = entry
	elseif entry.Killer == player then
		streak = if entry.At - lastKillAt <= STREAK_TIME then streak + 1 else 1
		lastKillAt = entry.At
		task.spawn(showKill, victim.Name, streak, player:GetAttribute("LastHitHead") == true, victim.Victim.Character)
	end
end

-- Server tidak mengirim siapa membunuh siapa; kill dan mati yang naik berdekatan dipasangkan menurut urutan
local function collect(ranking: { Entry })
	local now = os.clock()
	local present: { [any]: boolean } = {}
	for _, entry in ranking do
		present[entry.Player] = true
		local last = seen[entry.Player]
		if last then
			for _ = last.Kills + 1, entry.Kills do
				table.insert(kills, { Killer = entry.Player, Weapon = weaponOf(entry.Player), At = now })
			end
			for _ = last.Deaths + 1, entry.Deaths do
				table.insert(deaths, { Victim = entry.Player, Name = entry.Name, At = now })
			end
		end
		seen[entry.Player] = { Kills = entry.Kills, Deaths = entry.Deaths }
	end
	for other in seen do
		if not present[other] then
			seen[other] = nil
		end
	end

	for index = #kills, 1, -1 do
		if now - kills[index].At > MATCH_WINDOW then
			table.remove(kills, index)
		end
	end
	local index = 1
	while index <= #deaths do
		local victim = deaths[index]
		local found: number? = nil
		for position, entry in kills do
			if entry.Killer ~= victim.Victim then
				found = position
				break
			end
		end
		if found then
			table.remove(deaths, index)
			onKill(table.remove(kills, found) :: Kill, victim)
		elseif now - victim.At > MATCH_WINDOW then
			table.remove(deaths, index)
			task.spawn(addFeed, nil, victim.Name, nil, false, victim.Victim == player)
		else
			index += 1
		end
	end
end

local function checkLead(ranking: { Entry })
	local mine, best = stat(player, "Kills"), 0
	local rival: Entry? = nil
	for _, entry in ranking do
		if entry.Player ~= player and (not rival or entry.Kills > best) then
			rival, best = entry, entry.Kills
		end
	end
	if rival and mine > best and not leading then
		leading = true
		showBanner("LEAD TAKEN", `{mine} {if mine == 1 then "KILL" else "KILLS"}`, "1ST", COLORS.Amber)
	elseif leading and rival and best > mine then
		leading = false
		showBanner("LEAD LOST", `{rival.Name} IS AHEAD`, ordinal(placeOf(ranking, player)), COLORS.Enemy)
	elseif mine == 0 then
		leading = false
	end
	local top = math.max(mine, best)
	if top >= GOAL - LAST_KILLS and top < GOAL and not warned then
		warned = true
		local own = mine >= best
		showBanner(`{LAST_KILLS} KILLS LEFT`, if own then `YOU HAVE {mine}` else `{(rival :: Entry).Name} HAS {best}`, tostring(top), if own then COLORS.Amber else COLORS.Enemy)
	elseif top < GOAL - LAST_KILLS then
		warned = false
	end
end

local function showResult(ranking: { Entry })
	local winner = ranking[1]
	local won = winner ~= nil and winner.Kills > 0 and winner.Player == player
	local small = if not winner or winner.Kills == 0 then "NO WINNER" elseif won then `{winner.Kills} KILLS` else `{winner.Name} WINS`
	for index, row in finalRows do
		setRow(row, index, ranking[index])
	end
	pop(finalScale)
	setHeading(finalHeading, small, if won then "VICTORY" else "MATCH OVER", if won then COLORS.Amber else COLORS.Enemy)
end

local shownKiller: Kill? = nil
local function updateDeath()
	local root = rootOf(player)
	local health = root and root:GetAttribute("Health")
	if health and health > 0 then
		deadAt, killedBy, shownKiller = nil, nil, nil
	elseif health and not deadAt then
		deadAt = os.clock()
		streak = 0
	end
	local elapsed = if deadAt then os.clock() - deadAt else 0
	-- Tunggu sebentar sampai pembunuhnya diketahui
	local ready = deadAt ~= nil and (killedBy ~= nil or elapsed > MATCH_WINDOW)
	if ready and not death.Visible then
		pop(deathScale)
		if not killedBy then
			task.spawn(setHeading, deathHeading, "", "YOU DIED", COLORS.Enemy)
		end
	end
	death.Visible = ready
	killerPanel.Visible = killedBy ~= nil
	if killedBy and shownKiller ~= killedBy then
		shownKiller = killedBy
		task.spawn(setHeading, deathHeading, "KILLED BY", shortName(killedBy.Killer.DisplayName), COLORS.Enemy)
		if killerView then
			killerView:Destroy()
			killerView = nil
		end
		killerWeapon.Text = if killedBy.Weapon then weaponTitle(killedBy.Weapon) else "UNKNOWN"
		if killedBy.Weapon then
			killerView = Interface.Silhouette(ReplicatedStorage.WeaponModels[killedBy.Weapon], 42, 14, 146, 64, COLORS.Bone, killerPanel)
		end
		local killerRoot = rootOf(killedBy.Killer)
		local left = killerRoot and killerRoot:GetAttribute("Health")
		killerHealth.Text = if left then tostring(math.ceil(left)) else "?"
		for index, part in killerParts do
			local filled = left ~= nil and index <= math.ceil(left / Rules.Player.MaxHealth * #killerParts)
			part.BackgroundColor3 = if filled then COLORS.Enemy else COLORS.Bone
			part.BackgroundTransparency = if filled then 0 else 0.8
		end
	end
	if deadAt then
		setCountdown("RESPAWN IN", elapsed, Players.RespawnTime)
	end
end

-- ===== Papan lengkap (tahan Tab) =====
local fullGui = makeGui("FFAFullBoard", 5)
fullGui.ScreenInsets = Enum.ScreenInsets.None
local fullClock: TextLabel
type FullRow = { Frame: Frame, Rank: Frame, Plate: Frame, Head: ImageLabel, Texts: { TextLabel }, UserId: number }
local fullRows: { FullRow } = {}
do
	local back = Instance.new("Frame")
	back.Name = "Dim"
	back.Size = UDim2.fromScale(1, 1)
	back.BorderSizePixel = 0
	back.BackgroundColor3 = COLORS.Shade
	back.BackgroundTransparency = 0.25
	back.Parent = fullGui
	local panel = makeGroup("Panel", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), 1120, 800, fullGui)
	Interface.Plate("Frame", "Accent1", 0, 6, 32, 76, COLORS.Amber, 0, panel)
	Interface.Plate("Frame", "Accent2", 20, 6, 46, 76, COLORS.Amber, 0, panel)
	Interface.Label("Title", "LEADERBOARD", 82, 4, 600, 80, HEAVY, COLORS.Bone, LEFT, panel)
	fullClock = Interface.Label("Time", "", 820, 4, 290, 50, HEAVY, COLORS.Bone, RIGHT, panel)
	Interface.Label("Goal", `FREE FOR ALL  /  FIRST TO {GOAL} KILLS`, 700, 60, 402, 21, BOLD, COLORS.Amber, RIGHT, panel)
	local columns = { { "PLAYER", 156, 400, LEFT }, { "KILLS", 700, 120, CENTER }, { "DEATHS", 830, 120, CENTER }, { "K/D", 960, 120, CENTER } } :: { { any } }
	for _, column in columns do
		Interface.Label("Column", column[1], column[2], 106, column[3], 20, BOLD, COLORS.Bone, column[4], panel).TextTransparency = 0.35
	end
	for index = 1, math.max(Rules.FFA.ArenaMaxPlayers, BOARD_ROWS) do
		local row = Instance.new("Frame")
		row.Name = "Row"
		row.BackgroundTransparency = 1
		row.Position = UDim2.fromOffset(0, 134 + (index - 1) * 55)
		row.Size = UDim2.fromOffset(1120, 50)
		row.Parent = panel
		local plate = Interface.Plate("Frame", "Plate", 64, 0, 1056, 50, COLORS.Ink, 0.12, row)
		local rank = Interface.Plate("Frame", "RankPlate", 0, 0, 70, 50, COLORS.Ink, 0.12, row)
		local head = Instance.new("ImageLabel")
		head.Name = "Headshot"
		head.BackgroundTransparency = 1
		head.Position = UDim2.fromOffset(98, 3)
		head.Size = UDim2.fromOffset(44, 44)
		head.Parent = row
		fullRows[index] = {
			Frame = row,
			Rank = rank,
			Plate = plate,
			Head = head,
			UserId = 0,
			Texts = {
				Interface.Label("Place", "", 0, 9, 70, 32, HEAVY, COLORS.Bone, CENTER, row),
				Interface.Label("Name", "", 156, 10, 500, 30, BOLD, COLORS.Bone, LEFT, row),
				Interface.Label("Kills", "", 700, 8, 120, 34, HEAVY, COLORS.Bone, CENTER, row),
				Interface.Label("Deaths", "", 830, 8, 120, 34, HEAVY, COLORS.Bone, CENTER, row),
				Interface.Label("Ratio", "", 960, 8, 120, 34, HEAVY, COLORS.Bone, CENTER, row),
			},
		}
	end
end
local function updateFullBoard(ranking: { Entry })
	fullClock.Text, fullClock.TextColor3 = clock.Text, clock.TextColor3
	for index, row in fullRows do
		local entry = ranking[index]
		row.Frame.Visible = entry ~= nil
		if not entry then
			continue
		end
		local own = entry.Player == player
		paint(row.Plate, if own then COLORS.Amber else COLORS.Ink, if own then 0 else 0.12)
		paint(row.Rank, if own then COLORS.Amber elseif index == 1 then COLORS.Enemy else COLORS.Ink, if own or index == 1 then 0 else 0.12)
		local values = { tostring(index), string.upper(entry.Player.DisplayName), tostring(entry.Kills), tostring(entry.Deaths), string.format("%.2f", entry.Kills / math.max(entry.Deaths, 1)) }
		for column, label in row.Texts do
			label.Text = values[column]
			label.TextColor3 = if own or (column == 1 and index == 1) then COLORS.Ink else COLORS.Bone
		end
		if row.UserId ~= entry.Player.UserId then
			row.UserId = entry.Player.UserId
			row.Head.Image = `rbxthumb://type=AvatarHeadShot&id={row.UserId}&w=150&h=150`
		end
	end
end

local tabHeld = false
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.Tab and not UserInputService:GetFocusedTextBox() then
		tabHeld = true
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.Tab then
		tabHeld = false
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	tabHeld = false -- Alt+Tab: lepasnya tombol tidak terbaca
end)

-- Petunjuk tombol di sebelah ALT
local tabHint = makeGroup("TabHint", Vector2.new(0, 1), UDim2.new(0, 24, 1, -28), 560, 44, hud)
Interface.Plate("Frame", "KeyPlate", 236, 0, 74, 44, COLORS.Ink, 0.15, tabHint)
Interface.Label("Key", "TAB", 236, 10, 74, 24, HEAVY, COLORS.Bone, CENTER, tabHint)
outlined(Interface.Label("Title", "LEADERBOARD", 318, 11, 200, 22, BOLD, COLORS.Bone, LEFT, tabHint))

local function reset()
	seen, kills, deaths, bannerQueue = {}, {}, {}, {}
	streak, lastKillAt, bannerUntil = 0, 0, 0
	killActive = false
	killShown += 1
	plusOne.Visible = false
	leading, warned, deadAt, killedBy, resultAt = false, false, nil, nil, nil
	clearFeed(true)
end

local playerGui = player:WaitForChild("PlayerGui")
hud.Parent = playerGui
overlay.Parent = playerGui
effects.Parent = playerGui
fullGui.Parent = playerGui

while true do
	local active = inFFA(player)
	if active then
		local ranking = getRanking()
		local over = workspace:GetAttribute("MatchResult") ~= nil
		if over and not resultAt then
			resultAt = os.clock()
			bannerQueue = {}
			task.spawn(showResult, ranking)
		elseif not over then
			resultAt = nil
		end
		collect(ranking)
		if not over then
			checkLead(ranking)
			updateScore(ranking)
			updateBoard(ranking)
		end
		updateDeath()
		clearFeed(false)
		layoutFeed()
		updateBanner()

		local menu = player:GetAttribute("MenuOpen") == true
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		final.Visible = over
		if over then
			death.Visible = false
			setCountdown("NEXT MATCH IN", os.clock() - (resultAt :: number), Rules.FFA.ResultTime)
		end
		killGroup.Visible = killActive and not deadAt and not over
		board.Visible = not touch and not over -- di layar sentuh tempatnya dipakai tombol
		feed.Visible = not touch
		overlay.Enabled = (over or deadAt ~= nil) and not menu
		local full = tabHeld and not menu
		if full then
			updateFullBoard(ranking)
		end
		fullGui.Enabled = full
		tabHint.Visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		effects.Enabled = not menu and not deadAt
		hud.Enabled = not menu and not full
		player:SetAttribute("HudHidden", over or deadAt ~= nil) -- dibaca Controllers/HUD
	elseif hud.Enabled or overlay.Enabled or next(seen) ~= nil then
		hud.Enabled, overlay.Enabled, effects.Enabled, fullGui.Enabled = false, false, false, false
		player:SetAttribute("HudHidden", false)
		reset()
	end
	task.wait(if active then 0.05 else 0.2)
end
