--!strict
-- HUD match 5v5, gayanya sama dengan HUD FFA di Test Fire: papan skor tim, rekan setim, kill feed, layar mati, spectate, papan lengkap (Tab), dan hasil match.
-- Hanya membaca data dari Services/Round: attribute Workspace, folder MatchStats (kill, mati, assist, dan damage), dan remote KillFeed.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Fighters = require(ReplicatedStorage.Fighters)
local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local FeedMotion = require(ReplicatedStorage:WaitForChild("FeedMotion")) -- animasi kill feed
local Nametag = require(ReplicatedStorage:WaitForChild("Nametag"))
local RankLogo = require(ReplicatedStorage:WaitForChild("RankLogo"))
local Reticle = require(ReplicatedStorage:WaitForChild("Reticle"))
local Rules = require(ReplicatedStorage.Config.Rules)
local Vehicles = require(ReplicatedStorage.Config.Vehicles)
local ZoneConfig = require(ReplicatedStorage.Config.Zone)
local Zone = require(ReplicatedStorage.Simulation.Zone)

local COLORS, HEAVY, BOLD = Interface.Colors, Interface.Heavy, Interface.Bold
local LEFT, CENTER, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local GOAL, SIZE = Rules.Score.RoundsToWin, Rules.TeamSize

local STREAK_NAMES = { [2] = "DOUBLE KILL", [3] = "TRIPLE KILL", [4] = "QUAD KILL", [5] = "PENTA KILL" }
local FEED_ROWS, FEED_TIME = 4, 6
local NAME_LENGTH = 16
local DEATH_TIME = 3 -- detik layar "KILLED BY" sebelum menonton rekan setim
local FIGHT_TIME = 1.3 -- detik tulisan "FIGHT" di awal tempur
local UNKNOWN_DELAY = 0.6 -- detik menunggu kabar pembunuh sebelum mati dianggap karena zona atau ledakan

local player = Players.LocalPlayer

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
local function makeGroup(name: string, anchor: Vector2, position: UDim2, width: number, height: number, parent: Instance, size: number?): (Frame, UIScale)
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.AnchorPoint = anchor
	holder.Position = position
	holder.Size = UDim2.fromOffset(width, height)
	holder.BackgroundTransparency = 1
	holder.Parent = parent
	Interface.Fit(holder, 1920 / (size or 1), 1080 / (size or 1), 0.45)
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

-- ===== Data =====
type Member = { Id: number, Name: string, Character: Model?, Health: number, Kills: number, Deaths: number, Assists: number, Damage: number }

local function read(name: string): any
	return workspace:GetAttribute(name)
end

local function healthOf(character: Model?): number
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root and root:GetAttribute("Health") or 0
end

local function stat(id: number, name: string): number
	local folder = ReplicatedStorage:FindFirstChild("MatchStats")
	local entry = folder and folder:FindFirstChild(tostring(id))
	return entry and entry:GetAttribute(name) or 0
end

-- Di layar hasil hanya tim pemenang yang punya badan, dan bot tanpa badan tidak ada di Fighters; sisanya diambil dari ronde terakhir
local roster: { Fighters.Fighter } = {} -- diisi onState
local function everyone(): { Fighters.Fighter }
	local list = Fighters.All()
	if read("RoundState") == "MatchEnd" then
		local here: { [number]: boolean } = {}
		for _, other in list do
			here[other.Id] = true
		end
		for _, other in roster do
			if not here[other.Id] then
				table.insert(list, other)
			end
		end
	end
	return list
end

-- Tim sendiri (true) atau musuh (false), kill terbanyak dulu
local function membersOf(own: boolean): { Member }
	local list: { Member } = {}
	local team = player.Team
	for _, other in everyone() do
		if team and other.Team and (other.Team == team.Name) == own then
			table.insert(list, {
				Id = other.Id,
				Name = shortName(other.Name),
				Character = other.Character,
				Health = healthOf(other.Character),
				Kills = stat(other.Id, "Kills"),
				Deaths = stat(other.Id, "Deaths"),
				Assists = stat(other.Id, "Assists"),
				Damage = stat(other.Id, "Damage"),
			})
		end
	end
	table.sort(list, function(a, b)
		if a.Kills ~= b.Kills then
			return a.Kills > b.Kills
		elseif a.Deaths ~= b.Deaths then
			return a.Deaths < b.Deaths
		end
		return a.Id > b.Id
	end)
	return list
end

local function colorOf(fighter: Fighters.Fighter?): Color3
	return if fighter and player.Team and fighter.Team == player.Team.Name then COLORS.Ally else COLORS.Enemy
end

local function weaponTitle(name: string): string
	local config = require(ReplicatedStorage.Config.Weapons)[name] or require(ReplicatedStorage.Config.Melee)[name]
	return string.upper(if config then config.DisplayName else name)
end

-- ===== Papan skor (atas tengah, desain Figma HUD 5v5) =====
local hud = makeGui("RoundHud", 3)
local scoreGui = makeGui("RoundScore", 5) -- terpisah supaya menempel ke tepi atas, sejajar tombol Roblox di kirinya
scoreGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
local score = makeGroup("Score", Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0), 746, 104, scoreGui)

-- Kotak pemain: ikon orang berwarna tim selama hidup, abu-abu setelah mati. Yang hidup selalu di dekat angka
local DEAD = Color3.fromRGB(84, 86, 88)
type Person = { Frame }
local function makePerson(x: number, left: boolean): Person
	local tile = Interface.Plate("Frame", "Player", x, 0, 50, 40, COLORS.Ink, 0.05, score)
	if left then
		mirror(tile)
	end
	local parts: Person = {}
	for index, shape in { { 19, 10, 12, 10, 0.3 }, { 22, 18, 6, 6, 0 }, { 14, 23, 22, 7, 0.3 } } do
		local part = Instance.new("Frame")
		part.Name = "Icon"
		part.BorderSizePixel = 0
		part.Position, part.Size = UDim2.fromOffset(x + shape[1], shape[2]), UDim2.fromOffset(shape[3], shape[4])
		part.ZIndex = 2
		if shape[5] > 0 then
			Instance.new("UICorner", part).CornerRadius = UDim.new(shape[5], 0)
		end
		part.Parent = score
		parts[index] = part
	end
	return parts
end
local allyAlive: { Person }, enemyAlive: { Person } = {}, {}
for index = 1, SIZE do
	allyAlive[index] = makePerson(141 - (index - 1) * 41, true)
	enemyAlive[index] = makePerson(555 + (index - 1) * 41, false)
end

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
-- Angka tim dengan pendar tipis di belakangnya
for _, glow in { { 7, 0.9 }, { 4, 0.8 } } do
	local grow = glow[1]
	mirror(Interface.Plate("Frame", "Glow", 181 - grow, -grow, 104 + grow * 2, 66 + grow * 2, COLORS.Ally, glow[2], score))
	Interface.Plate("Frame", "Glow", 461 - grow, -grow, 104 + grow * 2, 66 + grow * 2, COLORS.Enemy, glow[2], score)
end
mirror(Interface.Plate("Frame", "AllyPlate", 181, 0, 104, 66, COLORS.Ally, 0, score))
Interface.Plate("Frame", "EnemyPlate", 461, 0, 104, 66, COLORS.Enemy, 0, score)
local allyScore = Interface.Label("AllyScore", "0", 181, 1, 104, 64, HEAVY, COLORS.Ink, CENTER, score)
local enemyScore = Interface.Label("EnemyScore", "0", 461, 1, 104, 64, HEAVY, COLORS.Ink, CENTER, score)
local clock = Interface.Label("Time", "", 290, 1, 166, 48, HEAVY, COLORS.Bone, CENTER, score)
local modeLabel = Interface.Label("Mode", "", 290, 47, 166, 15, BOLD, COLORS.Amber, CENTER, score)

-- Di bawah angka: satu potong tiap ronde yang dimenangkan
local allyRounds: { Frame }, enemyRounds: { Frame } = {}, {}
for index = 1, GOAL do
	allyRounds[index] = Interface.Plate("Frame", "Round", 207 + (index - 1) * 16, 71, 15, 7, COLORS.Ink, 0, score)
	mirror(allyRounds[index])
	enemyRounds[index] = Interface.Plate("Frame", "Round", 460 + (index - 1) * 16, 71, 15, 7, COLORS.Ink, 0, score)
end

local zoneLabel = outlined(Interface.Label("Zone", "", 253, 73, 240, 20, BOLD, COLORS.Bone, CENTER, score))
local zoneBack = Instance.new("Frame")
zoneBack.Name = "ZoneBar"
zoneBack.BorderSizePixel = 0
zoneBack.BackgroundColor3 = COLORS.Ink
zoneBack.Position, zoneBack.Size = UDim2.fromOffset(295, 97), UDim2.fromOffset(156, 5)
zoneBack.Parent = score
local zoneFill = zoneBack:Clone()
zoneFill.Name = "Fill"
zoneFill.BackgroundColor3 = COLORS.Amber
zoneFill.Position = UDim2.new()
zoneFill.Parent = zoneBack

local function fill(parts: { Frame }, amount: number, color: Color3)
	for index, part in parts do
		part.BackgroundColor3 = if index <= amount then color else COLORS.Ink
	end
end
local function fillPeople(people: { Person }, amount: number, color: Color3)
	for index, person in people do
		for _, part in person do
			part.BackgroundColor3 = if index <= amount then color else DEAD
		end
	end
end
local function clockText(seconds: number): string
	local whole = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", whole // 60, whole % 60)
end

local zoneTotal = 0 -- detik dari awal tempur sampai zona habis
for _, stage in ZoneConfig.Stages do
	zoneTotal += stage.Wait + stage.Shrink
end

local function updateScore(state: string, side: string, other: string)
	local mine, theirs = read("Score" .. side) or 0, read("Score" .. other) or 0
	allyScore.Text, enemyScore.Text = tostring(mine), tostring(theirs)
	fill(allyRounds, mine, COLORS.Ally)
	fill(enemyRounds, theirs, COLORS.Enemy)
	fillPeople(allyAlive, read("Alive" .. side) or 0, COLORS.Ally)
	fillPeople(enemyAlive, read("Alive" .. other) or 0, COLORS.Enemy)

	-- Ronde tidak punya batas waktu, jadi saat tempur jam menghitung sampai zona habis
	local now = workspace:GetServerTimeNow()
	local zone = if state == "Combat" then Zone.Get(now) else nil
	local left = if zone then math.max(0, (read("ZoneStartsAt") or now) + zoneTotal - now) else math.max(0, (read("StateEndsAt") or now) - now)
	clock.Text = if left == math.huge then "--:--" else clockText(left)
	clock.TextColor3 = if state ~= "Waiting" and left <= 10 then COLORS.Enemy else COLORS.Bone
	modeLabel.Text = if state == "Waiting" then "WAITING" elseif state == "MatchEnd" then "MATCH OVER" elseif read("PistolRound") then "PISTOL ROUND" else `ROUND {read("Round")}`

	zoneBack.Visible = zone ~= nil and zone.Remaining > 0
	if zone and zone.Remaining > 0 then
		local stage = ZoneConfig.Stages[zone.Stage]
		zoneLabel.Text = `{if zone.Shrinking then "ZONE CLOSING" else "NEXT ZONE"} {clockText(zone.Remaining)}`
		zoneFill.Size = UDim2.fromScale(math.clamp(zone.Remaining / (if zone.Shrinking then stage.Shrink else stage.Wait), 0, 1), 1)
	else
		zoneLabel.Text = if zone then "ZONE CLOSED" elseif state == "Waiting" then "WAITING FOR PLAYERS" elseif state == "MatchEnd" or state == "Prep" then "" else `FIRST TO {GOAL} ROUNDS`
	end
end

-- ===== Rekan setim (kiri bawah) =====
type Mate = { Frame: Frame, Name: TextLabel, Health: TextLabel, Bar: Frame }
local squad = makeGroup("Squad", Vector2.new(0, 1), UDim2.new(0, 24, 1, -84), 300, (SIZE - 1) * 48 - 6, hud)
local mates: { Mate } = {}
for index = 1, SIZE - 1 do
	local row = Instance.new("Frame")
	row.Name = "Mate"
	row.BackgroundTransparency = 1
	row.Position = UDim2.fromOffset(0, (index - 1) * 48)
	row.Size = UDim2.fromOffset(300, 42)
	row.Parent = squad
	Interface.Plate("Frame", "Plate", 0, 0, 300, 42, COLORS.Ink, 0.15, row)
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.BorderSizePixel = 0
	back.BackgroundColor3, back.BackgroundTransparency = COLORS.Bone, 0.8
	back.Position, back.Size = UDim2.fromOffset(18, 31), UDim2.fromOffset(262, 4)
	back.Parent = row
	local bar = back:Clone()
	bar.Name = "Fill"
	bar.BackgroundTransparency = 0
	bar.Position = UDim2.new()
	bar.Parent = back
	local name = Interface.Label("Name", "", 22, 6, 200, 22, BOLD, COLORS.Bone, LEFT, row)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	mates[index] = { Frame = row, Name = name, Health = Interface.Label("Health", "", 200, 5, 80, 24, HEAVY, COLORS.Bone, RIGHT, row), Bar = bar }
end
local function updateSquad(watchedId: number?)
	local list = {}
	for _, member in membersOf(true) do
		if member.Id ~= player.UserId then
			table.insert(list, member)
		end
	end
	table.sort(list, function(a, b)
		return a.Id > b.Id -- urutan tetap: pemain dulu, lalu bot
	end)
	for index, row in mates do
		local shift = #mates - math.min(#list, #mates) -- rapat ke bawah
		local member = list[index - shift]
		row.Frame.Visible = member ~= nil
		if member then
			local down = member.Health <= 0
			local part = math.clamp(member.Health / Rules.Player.MaxHealth, 0, 1)
			row.Name.Text = member.Name
			row.Name.TextColor3 = if member.Id == watchedId then COLORS.Amber else COLORS.Bone
			row.Name.TextTransparency = if down then 0.5 else 0
			row.Health.Text = if down then "DOWN" else tostring(math.ceil(member.Health))
			row.Health.TextColor3 = if down then COLORS.Enemy else COLORS.Bone
			row.Bar.Size = UDim2.fromScale(part, 1)
			row.Bar.BackgroundColor3 = if part <= 0.3 then COLORS.Enemy else COLORS.Ally
		end
	end
end

-- ===== Kill feed (kanan atas) =====
local feed = makeGroup("Feed", Vector2.new(1, 0), UDim2.new(1, -28, 0, 4), 600, FEED_ROWS * 46, hud)
type FeedRow = { Frame: Frame, EndsAt: number }
local feedRows: { FeedRow } = {}
local function layoutFeed()
	for index, row in feedRows do
		FeedMotion.Move(row.Frame, (index - 1) * 46)
	end
end
local function addFeed(killer: string?, victim: string, weapon: string?, own: boolean, lost: boolean, killerColor: Color3?, victimColor: Color3?)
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
		Interface.Label("Killer", killer, 22, 7, killerWidth + 4, 23, BOLD, if own or lost then front else killerColor or front, LEFT, row)
	end
	if killer and weapon then
		Interface.Silhouette(ReplicatedStorage.WeaponModels[weapon], 22 + killerWidth + 8, 5, 62, 28, front, row)
	end
	Interface.Label("Victim", victimText, 22 + killerWidth + gun, 7, victimWidth + 4, 23, BOLD, if own or lost then front else victimColor or front, LEFT, row)
	table.insert(feedRows, 1, { Frame = row, EndsAt = os.clock() + FEED_TIME })
	while #feedRows > FEED_ROWS do
		FeedMotion.Hide((table.remove(feedRows) :: FeedRow).Frame)
	end
	layoutFeed()
	row.Parent = feed
	FeedMotion.Show(row, own or lost)
end
local function clearFeed(all: boolean)
	for index = #feedRows, 1, -1 do
		if all or os.clock() > feedRows[index].EndsAt then
			FeedMotion.Hide((table.remove(feedRows, index) :: FeedRow).Frame)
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

-- ===== Kill sendiri: nama korban ditebas jadi dua, X di crosshair, badan korban menyala =====
local KILL_TIME = 1.5 -- detik tampil
local CUT_ANGLE, CUT_RISE = 7, 42 -- derajat paling miring; nama panjang lebih landai supaya garisnya tetap memotong semua huruf
local NAME_SIZE = 76
local killGroup = makeGroup("Kill", Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.56), 1200, 160, hud)
local NAME_X, NAME_Y = 600, 48

type Half = { Label: TextLabel, Scale: UIScale, Gradient: UIGradient, Side: number }
local killHalves: { Half } = {}
for index, color in { COLORS.Bone, Color3.fromRGB(212, 207, 194) } do
	local label = Interface.Label("Half", "", 0, 0, 1100, NAME_SIZE + 14, HEAVY, color, CENTER, killGroup)
	label.TextSize = NAME_SIZE
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.TextStrokeTransparency = 0.7
	-- Gradient dengan potongan tajam di tengah: hanya separuh huruf yang terlihat, garis potongnya miring
	local upper = index == 1
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90 - CUT_ANGLE
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, if upper then 0 else 1),
		NumberSequenceKeypoint.new(0.5, if upper then 0 else 1),
		NumberSequenceKeypoint.new(0.502, if upper then 1 else 0),
		NumberSequenceKeypoint.new(1, if upper then 1 else 0),
	})
	gradient.Parent = label
	local scale = Instance.new("UIScale")
	scale.Parent = label
	killHalves[index] = { Label = label, Scale = scale, Gradient = gradient, Side = if upper then 1 else -1 }
end

-- Garis tebasan: lapisan yang makin pendek dan tebal, jadi ujungnya meruncing halus
local cutLine = Instance.new("Frame")
cutLine.Name = "Cut"
cutLine.AnchorPoint = Vector2.new(0.5, 0.5)
cutLine.Position = UDim2.fromOffset(NAME_X, NAME_Y)
cutLine.Rotation = -CUT_ANGLE
cutLine.BackgroundTransparency = 1
cutLine.ZIndex = 3
cutLine.Parent = killGroup
local cutParts: { Frame } = {}
for index = 1, 9 do
	local part = Instance.new("Frame")
	part.AnchorPoint = Vector2.new(0.5, 0.5)
	part.Position = UDim2.fromScale(0.5, 0.5)
	part.Size = UDim2.new(1 - (index - 1) * 0.095, 0, 0, index)
	part.BorderSizePixel = 0
	part.ZIndex = 3
	part.Parent = cutLine
	cutParts[index] = part
end
local killPips: { Frame } = {}
for index = 1, 5 do
	killPips[index] = Interface.Plate("Frame", "Pip", NAME_X - 88 + (index - 1) * 35, 102, 33, 12, COLORS.Amber, 0, killGroup)
end
local killTag = outlined(Interface.Label("Tag", "", 0, 120, 1200, 27, HEAVY, COLORS.Amber, CENTER, killGroup))

local effects = makeGui("RoundEffects", 1)
effects.ScreenInsets = Enum.ScreenInsets.None

-- Suara kill: mundur KILL_SOUND_DELAY supaya tidak tertutup tembakan terakhir; hantamannya 0,06 detik setelah mulai, pas garis memotong nama
local KILL_SOUND_DELAY = 0.05
local killSound = Instance.new("Sound")
killSound.Name = "Kill"
killSound.SoundId = "rbxassetid://99268273020261"
killSound.Volume = 2 -- hantaman sekitar -8 dB, 7 dB di atas tembakan paling keras; di atas 2,2 suaranya mulai pecah
killSound.Parent = game:GetService("SoundService")
task.spawn(function()
	game:GetService("ContentProvider"):PreloadAsync({ killSound }) -- supaya kill pertama tidak telat bunyi
end)

local function animate(object: Instance, time: number, style: Enum.EasingStyle, goal: { [string]: any }, delay: number?)
	TweenService:Create(object, TweenInfo.new(time, style, Enum.EasingDirection.Out, 0, false, delay or 0), goal):Play()
end

-- Kamera bergoyang tipis, hanya pada sumbu pandang, jadi arah bidikan tidak bergeser
local shakeAt = -1
RunService:BindToRenderStep("RoundKillKick", Enum.RenderPriority.Camera.Value + 2, function()
	local since = os.clock() - shakeAt
	if since < 0.35 then
		workspace.CurrentCamera.CFrame *= CFrame.Angles(0, 0, math.rad(0.7 * math.exp(-since * 11) * math.sin(since * 42)))
	end
end)

local function lightBody(character: Model?, color: Color3)
	if not character then
		return
	end
	local glow = Instance.new("Highlight")
	glow.FillColor, glow.OutlineColor = color, COLORS.Bone
	glow.FillTransparency, glow.OutlineTransparency = 0.2, 0.2
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Adornee = character
	glow.Parent = effects
	animate(glow, 0.45, Enum.EasingStyle.Quad, { FillTransparency = 1, OutlineTransparency = 1 })
	Debris:AddItem(glow, 0.6)
end

local killShown = 0 -- nomor kill terakhir; yang lama tidak menutup yang baru
local killActive = false
local function showKill(name: string, count: number, headshot: boolean, victim: Model?)
	local width = textWidth(name, NAME_SIZE, HEAVY)
	killShown += 1
	local id = killShown
	local color = if count >= 4 then COLORS.Enemy else COLORS.Amber
	local angle = math.min(CUT_ANGLE, math.deg(math.atan(CUT_RISE / width)))
	cutLine.Rotation = -angle
	killActive = true

	-- 1. Nama muncul utuh
	for _, half in killHalves do
		half.Label.Text = name
		half.Gradient.Rotation = 90 - angle
		half.Label.Position = UDim2.fromOffset(NAME_X, NAME_Y)
		half.Label.TextTransparency, half.Label.TextStrokeTransparency = 0, 0.7
		half.Scale.Scale = 1.25
		animate(half.Scale, 0.1, Enum.EasingStyle.Quad, { Scale = 1 })
	end
	local streakName = if count < 2 then "ELIMINATED" else STREAK_NAMES[count] or `{count} KILLS IN A ROW`
	killTag.Text = if headshot then streakName .. "  /  HEADSHOT" else streakName
	killTag.TextColor3, killTag.TextTransparency, killTag.TextStrokeTransparency = color, 1, 1
	animate(killTag, 0.12, Enum.EasingStyle.Quad, { TextTransparency = 0, TextStrokeTransparency = 0.6 }, 0.2)
	for index, pip in killPips do
		local filled = index <= count
		pip.Visible = count >= 2
		pip.BackgroundColor3 = if filled and index ~= count then color else COLORS.Bone
		pip.BackgroundTransparency = if filled then 0 else 0.75
		if index == count then
			animate(pip, 0.25, Enum.EasingStyle.Quad, { BackgroundColor3 = color }, 0.2)
		end
	end
	-- 2. Garis melesat menembus nama
	cutLine.Size = UDim2.fromOffset(0, 10)
	for _, part in cutParts do
		part.BackgroundColor3, part.BackgroundTransparency = COLORS.Bone, 0
		animate(part, 0.2, Enum.EasingStyle.Quad, { BackgroundColor3 = color }, 0.18)
	end
	animate(cutLine, 0.1, Enum.EasingStyle.Quint, { Size = UDim2.fromOffset(width + 170, 10) }, KILL_SOUND_DELAY + 0.06)

	Reticle.Kill() -- hitmark merah di crosshair
	task.spawn(lightBody, victim, color)
	task.delay(KILL_SOUND_DELAY, function()
		killSound:Play()
	end)

	-- 3. Kedua belahan terpental, lalu diam
	task.wait(KILL_SOUND_DELAY + 0.13)
	if killShown ~= id then
		return
	end
	shakeAt = os.clock()
	for _, half in killHalves do
		animate(half.Label, 0.32, Enum.EasingStyle.Back, { Position = UDim2.fromOffset(NAME_X + half.Side * 12, NAME_Y - half.Side * 6) })
	end

	-- 4. Belahan meluncur menjauh sambil memudar
	task.wait(KILL_TIME)
	if killShown ~= id then
		return
	end
	for _, half in killHalves do
		TweenService:Create(half.Label, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.fromOffset(NAME_X + half.Side * 80, NAME_Y - half.Side * 14),
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		}):Play()
	end
	for _, part in cutParts do
		animate(part, 0.15, Enum.EasingStyle.Quad, { BackgroundTransparency = 1 })
	end
	for _, pip in killPips do
		animate(pip, 0.15, Enum.EasingStyle.Quad, { BackgroundTransparency = 1 })
	end
	animate(killTag, 0.15, Enum.EasingStyle.Quad, { TextTransparency = 1, TextStrokeTransparency = 1 })
	task.wait(0.24)
	if killShown == id then
		killActive = false
	end
end

-- ===== Spanduk (di bawah papan skor) =====
type Banner = { Title: string, Text: string, Badge: string, Color: Color3 }
local banner, bannerScale = makeGroup("Banner", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 40), 470, 92, hud)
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

-- ===== Pemberitahuan semua lawan keluar (attribute Unscored dari Services/Round) =====
local NOTICE_TIME = 8 -- detik; setelah itu tersisa "NOT SCORED" di papan Tab
local notice, noticeScale = makeGroup("AllEnemiesLeft", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.1, 40), 800, 100, hud)
Interface.Plate("Frame", "Accent", 0, 0, 60, 100, COLORS.Amber, 0, notice)
Interface.Plate("Frame", "Plate", 30, 0, 770, 100, COLORS.Ink, 0.06, notice)
Interface.Label("Title", "ALL ENEMIES LEFT", 30, 14, 770, 46, HEAVY, COLORS.Bone, CENTER, notice)
Interface.Label("Text", "YOU STILL EARN XP AND COINS, BUT THIS MATCH WON'T BE SCORED", 30, 66, 770, 18, BOLD, COLORS.Amber, CENTER, notice)
local noticeAt: number? = nil
local function updateNotice(side: string)
	if read("Unscored") ~= side then
		noticeAt = nil
	elseif not noticeAt then
		noticeAt = os.clock()
		pop(noticeScale)
	end
	notice.Visible = noticeAt ~= nil and os.clock() - noticeAt < NOTICE_TIME
end

-- ===== Layar mati dan hasil match =====
local overlay = makeGui("RoundOverlay", 2) -- di atas HUD tempur, di bawah papan skor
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

-- ===== Tulisan raksasa sebagai gambar: huruf Roblox dibatasi ukuran 100, dan kalau diperbesar jauh jadi pecah =====
local WORDS_IMAGE = "rbxassetid://116985428463648" -- 1024x1024, font sama dengan Interface.Heavy; angka di bawah = letak dan ukuran tiap kata
local WORDS: { [string]: { number } } = {
	["ROUND WON"] = { 2, 2, 922, 143 },
	["ROUND LOST"] = { 2, 147, 959, 143 },
	["ROUND DRAW"] = { 2, 292, 1014, 143 },
	["FIGHT"] = { 2, 437, 653, 200 },
	["3"] = { 657, 437, 160, 234 },
	["2"] = { 819, 437, 161, 230 },
	["1"] = { 2, 673, 160, 227 },
}
local function makeWord(anchor: number, color: Color3, parent: Instance): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = "Word"
	label.BackgroundTransparency = 1
	label.Image = WORDS_IMAGE
	label.ImageColor3 = color
	label.AnchorPoint = Vector2.new(anchor, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.ZIndex = 4
	label.Parent = parent
	return label
end
local function setWord(label: ImageLabel, word: string)
	local rect = WORDS[word]
	label.ImageRectOffset, label.ImageRectSize = Vector2.new(rect[1], rect[2]), Vector2.new(rect[3], rect[4])
	label.Size = UDim2.fromOffset(rect[3], rect[4])
end
task.spawn(function()
	game:GetService("ContentProvider"):PreloadAsync({ WORDS_IMAGE }) -- supaya hitungan pertama tidak kosong
end)

-- ===== Awal ronde: sabuk tipis berisi nomor ronde, petunjuk kecil di bawah skor, hitungan 3 2 1, lalu FIGHT =====
local COUNT_FROM = 3 -- detik terakhir yang dihitung dengan angka besar
local startGui = makeGui("RoundStart", 4)
startGui.ScreenInsets = Enum.ScreenInsets.None
local start = { Id = 0, Intro = -1, IntroUntil = 0, Count = 0 } :: any -- Intro = ronde yang sabuk pembukanya sudah tampil
do
	local OUT, IN = Enum.EasingDirection.Out, Enum.EasingDirection.In
	local QUINT, QUART, LINEAR = Enum.EasingStyle.Quint, Enum.EasingStyle.Quart, Enum.EasingStyle.Linear
	local SIDE, FAR = 790, 2600 -- letak teks dari tengah, dan titik di luar layar
	local function move(object: Instance, time: number, style: Enum.EasingStyle, direction: Enum.EasingDirection, goal: { [string]: any }, delay: number?)
		TweenService:Create(object, TweenInfo.new(time, style, direction, 0, false, delay or 0), goal):Play()
	end
	local function makeHolder(name: string, y: number, rotation: number): Frame
		local holder = Instance.new("Frame")
		holder.Name = name
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromScale(0.5, y)
		holder.Size = UDim2.fromOffset(4200, 400) -- lebih lebar dari layar paling lebar
		holder.Rotation = rotation
		holder.BackgroundTransparency = 1
		holder.Visible = false
		holder.Parent = startGui
		Interface.Fit(holder, 1920, 1080, 0.3)
		return holder
	end
	local function makeBand(order: number, parent: Instance): Frame
		local band = Instance.new("Frame")
		band.Name = "Band"
		band.AnchorPoint = Vector2.new(0.5, 0.5)
		band.Position = UDim2.fromScale(0.5, 0.5)
		band.BorderSizePixel = 0
		band.BackgroundColor3 = COLORS.Ink
		band.ZIndex = order
		band.Parent = parent
		return band
	end
	local function makeText(anchor: number, align: Enum.TextXAlignment, parent: Instance): (TextLabel, UIScale)
		local label = Interface.Label("Text", "", 0, 0, 1200, 100, HEAVY, COLORS.Bone, align, parent)
		label.AnchorPoint = Vector2.new(anchor, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.5)
		label.ZIndex = 4
		local zoom = Instance.new("UIScale") -- TextSize dibatasi 100
		zoom.Parent = label
		return label, zoom
	end
	local function flat(height: number): UDim2
		return UDim2.new(1, 0, 0, height)
	end

	local intro = makeHolder("Intro", 0.375, -4.5)
	local introEdge, introBand = makeBand(1, intro), makeBand(2, intro)
	local introTitle, introZoom = makeText(0, LEFT, intro)
	local introScore, scoreZoom = makeText(1, RIGHT, intro)
	introZoom.Scale = 1.46
	local fight = makeHolder("Fight", 0.445, -4.5)
	local fightEdge, fightBand = makeBand(1, fight), makeBand(2, fight)
	local fightText = makeWord(0.5, COLORS.Ink, fight)
	setWord(fightText, "FIGHT")
	local fightZoom = Instance.new("UIScale")
	fightZoom.Parent = fightText
	local count = makeHolder("Count", 0.4, 0)
	local countShadow = makeWord(0.5, COLORS.Ink, count)
	countShadow.Position, countShadow.ZIndex = UDim2.new(0.5, 6, 0.5, 8), 3
	local countText = makeWord(0.5, COLORS.Bone, count)
	local countZoom, shadowZoom = Instance.new("UIScale"), Instance.new("UIScale")
	countZoom.Parent, shadowZoom.Parent = countText, countShadow
	local countLine = makeBand(3, count)
	countLine.Position = UDim2.new(0.5, 0, 0.5, 190)

	function start.ShowIntro(text: string, scoreText: string, color: Color3)
		start.Id += 1
		local id = start.Id
		introEdge.BackgroundColor3 = color
		introEdge.Size, introBand.Size = flat(0), flat(0)
		introTitle.Text, introTitle.Position = text, UDim2.new(0.5, -SIDE - FAR, 0.5, 0)
		introScore.Text, introScore.TextColor3, introScore.TextTransparency = scoreText, color, 1
		introScore.Position, scoreZoom.Scale = UDim2.new(0.5, SIDE, 0.5, 0), 2.3
		intro.Visible = true
		move(introEdge, 0.32, QUINT, OUT, { Size = flat(184) })
		move(introBand, 0.32, QUINT, OUT, { Size = flat(158) }, 0.06)
		move(introTitle, 0.42, QUINT, OUT, { Position = UDim2.new(0.5, -SIDE, 0.5, 0) }, 0.11)
		move(introScore, 0.1, LINEAR, OUT, { TextTransparency = 0 }, 0.4)
		move(scoreZoom, 0.22, QUART, OUT, { Scale = 1.15 }, 0.4)
		task.wait(1.64)
		if start.Id ~= id then
			return
		end
		move(introTitle, 0.24, QUART, IN, { Position = UDim2.new(0.5, FAR, 0.5, 0) })
		move(introScore, 0.14, LINEAR, OUT, { TextTransparency = 1 })
		move(introBand, 0.22, QUART, IN, { Size = flat(0) }, 0.08)
		move(introEdge, 0.24, QUART, IN, { Size = flat(0) }, 0.11)
		task.wait(0.37)
		if start.Id == id then
			intro.Visible = false
		end
	end

	function start.ShowCount(number: number, color: Color3)
		start.Id += 1
		local id = start.Id
		intro.Visible = false
		setWord(countText, tostring(number))
		setWord(countShadow, tostring(number))
		countText.ImageTransparency, countShadow.ImageTransparency = 1, 1
		countZoom.Scale, shadowZoom.Scale = 1.85, 1.85
		countLine.BackgroundColor3, countLine.Size = color, UDim2.fromOffset(576, 9)
		count.Visible = true
		move(countText, 0.08, LINEAR, OUT, { ImageTransparency = 0 })
		move(countShadow, 0.08, LINEAR, OUT, { ImageTransparency = 0.5 })
		move(countZoom, 0.2, QUINT, OUT, { Scale = 1 })
		move(shadowZoom, 0.2, QUINT, OUT, { Scale = 1 })
		move(countLine, 0.9, LINEAR, OUT, { Size = UDim2.fromOffset(0, 9) })
		task.wait(0.72)
		if start.Id == id then
			for _, object in { countText, countShadow } do
				move(object, 0.2, LINEAR, OUT, { ImageTransparency = 1 })
			end
			move(countZoom, 0.2, QUART, IN, { Scale = 0.8 })
			move(shadowZoom, 0.2, QUART, IN, { Scale = 0.8 })
		end
	end

	function start.ShowFight(color: Color3)
		start.Hide()
		local id = start.Id
		fightBand.BackgroundColor3 = color
		fightEdge.Size, fightBand.Size = flat(0), flat(0)
		fightText.ImageTransparency, fightZoom.Scale = 1, 1.7
		fight.Visible = true
		move(fightEdge, 0.3, QUINT, OUT, { Size = flat(378) })
		move(fightBand, 0.3, QUINT, OUT, { Size = flat(313) }, 0.05)
		move(fightText, 0.06, LINEAR, OUT, { ImageTransparency = 0 }, 0.07)
		move(fightZoom, 0.2, QUINT, OUT, { Scale = 1 }, 0.07)
		task.wait(FIGHT_TIME - 0.28)
		if start.Id ~= id then
			return
		end
		move(fightText, 0.18, LINEAR, OUT, { ImageTransparency = 1 })
		move(fightZoom, 0.2, QUART, IN, { Scale = 1.5 })
		move(fightBand, 0.2, QUART, IN, { Size = flat(0) }, 0.06)
		move(fightEdge, 0.22, QUART, IN, { Size = flat(0) }, 0.08)
		task.wait(0.32)
		if start.Id == id then
			fight.Visible = false
		end
	end

	function start.Hide()
		start.Id += 1
		start.Count = 0
		intro.Visible, count.Visible, fight.Visible = false, false, false
	end
end

-- Petunjuk kecil di bawah papan skor selama sisa persiapan
local hint = Instance.new("Frame")
hint.Name = "Hint"
hint.BackgroundTransparency = 1
hint.Position, hint.Size = UDim2.fromOffset(183, 86), UDim2.fromOffset(380, 56)
hint.Visible = false
hint.Parent = score
Interface.Plate("Frame", "Plate", 0, 0, 380, 48, COLORS.Ink, 0.05, hint)
local hintText = Interface.Label("Text", "", 0, 10, 380, 28, HEAVY, COLORS.Bone, CENTER, hint)
local hintBar = Instance.new("Frame")
hintBar.Name = "Time"
hintBar.BorderSizePixel = 0
hintBar.Position = UDim2.fromOffset(0, 48)
hintBar.Parent = hint

-- ===== Hasil ronde: sabuk miring warna tim membelah layar, lalu skor menimpa di ujungnya =====
local SASH_TIME = 3.5 -- detik terbuka sebelum menutup
local SASH_AFTER_KILL = 1.3 -- detik ditunda supaya notif kill terakhir sempat terlihat
local sashGui = makeGui("RoundSash", 4)
sashGui.ScreenInsets = Enum.ScreenInsets.None
local sashShown = 0 -- nomor sabuk; yang lama berhenti saat ada yang baru atau dibatalkan
local sashOpen = false
local showSash: (string, string, Color3, number, string, string) -> ()
do
	local BAND, EDGE, SIDE, FAR = 313, 378, 790, 2600 -- tinggi sabuk dan tepinya, letak teks dari tengah, dan titik di luar layar
	local shade = Instance.new("Frame")
	shade.Name = "Dim"
	shade.Size = UDim2.fromScale(1, 1)
	shade.BorderSizePixel = 0
	shade.BackgroundColor3 = Color3.fromRGB(11, 9, 16)
	shade.BackgroundTransparency = 1
	shade.Parent = sashGui
	local holder = Instance.new("Frame")
	holder.Name = "Sash"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.445)
	holder.Size = UDim2.fromOffset(4200, EDGE) -- lebih lebar dari layar paling lebar
	holder.Rotation = -4.5
	holder.BackgroundTransparency = 1
	holder.Parent = sashGui
	Interface.Fit(holder, 1920, 1080, 0.3)
	local function makeBand(name: string, order: number): Frame
		local band = Instance.new("Frame")
		band.Name = name
		band.AnchorPoint = Vector2.new(0.5, 0.5)
		band.Position = UDim2.fromScale(0.5, 0.5)
		band.BorderSizePixel = 0
		band.ZIndex = order
		band.Parent = holder
		return band
	end
	local edge, band = makeBand("Edge", 1), makeBand("Band", 2)
	edge.BackgroundColor3 = COLORS.Ink
	local function makeText(name: string, size: number, anchor: number, align: Enum.TextXAlignment, order: number): (TextLabel, UIScale)
		local label = Interface.Label(name, "", 0, 0, 1200, 100, HEAVY, COLORS.Ink, align, holder)
		label.AnchorPoint = Vector2.new(anchor, 0.5)
		label.ZIndex = order
		local zoom = Instance.new("UIScale") -- TextSize dibatasi 100
		zoom.Scale = size / 100
		zoom.Parent = label
		return label, zoom
	end
	local ghost = makeText("Ghost", 320, 0.5, CENTER, 3)
	local title = makeWord(0, COLORS.Ink, holder)
	local result, resultZoom = makeText("Score", 165, 1, RIGHT, 5)
	result.TextColor3 = COLORS.Bone

	local strip = makeGroup("MVP", Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.69), 660, 66, sashGui)
	Interface.Plate("Frame", "Plate", 0, 0, 660, 66, COLORS.Ink, 0.05, strip)
	Interface.Plate("Frame", "Tag", 0, 0, 130, 66, COLORS.Amber, 0, strip)
	Interface.Label("MVP", "MVP", 0, 15, 126, 36, HEAVY, COLORS.Ink, CENTER, strip)
	local mvpName = Interface.Label("Name", "", 156, 15, 320, 36, HEAVY, COLORS.Bone, LEFT, strip)
	local mvpKills = Interface.Label("Kills", "", 440, 15, 190, 36, HEAVY, COLORS.Amber, RIGHT, strip)

	local function move(object: Instance, time: number, style: Enum.EasingStyle, direction: Enum.EasingDirection, goal: { [string]: any }, delay: number?)
		TweenService:Create(object, TweenInfo.new(time, style, direction, 0, false, delay or 0), goal):Play()
	end
	local OUT, IN, SOFT, HARD = Enum.EasingDirection.Out, Enum.EasingDirection.In, Enum.EasingStyle.Quint, Enum.EasingStyle.Quart

	function showSash(text: string, scoreText: string, color: Color3, dimmed: number, name: string, killText: string)
		sashShown += 1
		local id = sashShown
		if killActive then
			task.wait(SASH_AFTER_KILL)
			if sashShown ~= id then
				return
			end
		end
		sashOpen = true
		-- Posisi awal: sabuk tertutup, teks di luar layar
		band.BackgroundColor3 = color
		edge.Size, band.Size = UDim2.new(1, 0, 0, 0), UDim2.new(1, 0, 0, 0)
		title.Position = UDim2.new(0.5, -SIDE - FAR, 0.5, 0)
		setWord(title, text)
		local word = string.gsub(text, "ROUND ", "")
		ghost.Text = string.rep(word .. "  ", 5)
		ghost.Size = UDim2.fromOffset(2400, 100)
		ghost.Position, ghost.TextTransparency = UDim2.new(0.5, 260, 0.5, 0), 1
		result.Text, result.TextTransparency, resultZoom.Scale = scoreText, 1, 3.2
		result.Position = UDim2.new(0.5, SIDE, 0.5, 0)
		mvpName.Text, mvpKills.Text = name, killText
		strip.Visible = false
		shade.BackgroundTransparency = 1

		move(shade, 0.3, SOFT, OUT, { BackgroundTransparency = 1 - dimmed })
		move(edge, 0.36, SOFT, OUT, { Size = UDim2.new(1, 0, 0, EDGE) })
		move(band, 0.36, SOFT, OUT, { Size = UDim2.new(1, 0, 0, BAND) }, 0.07)
		move(ghost, 0.2, Enum.EasingStyle.Linear, OUT, { TextTransparency = 0.9 }, 0.2)
		move(ghost, SASH_TIME + 0.6, Enum.EasingStyle.Linear, OUT, { Position = UDim2.new(0.5, -120, 0.5, 0) })
		move(title, 0.42, SOFT, OUT, { Position = UDim2.new(0.5, -SIDE, 0.5, 0) }, 0.12)
		move(result, 0.1, Enum.EasingStyle.Linear, OUT, { TextTransparency = 0 }, 0.42)
		move(resultZoom, 0.22, HARD, OUT, { Scale = 1.65 }, 0.42)
		task.wait(0.56)
		if sashShown ~= id then
			return
		end
		if name ~= "" then
			strip.Visible = true
			strip.Position = UDim2.new(0.5, -60, 0.5, 0)
			move(strip, 0.26, SOFT, OUT, { Position = UDim2.fromScale(0.5, 0.5) })
		end
		task.wait(SASH_TIME - 0.56)
		if sashShown ~= id then
			return
		end

		-- Teks melesat keluar, lalu sabuk menutup jadi garis
		move(title, 0.26, HARD, IN, { Position = UDim2.new(0.5, FAR, 0.5, 0) })
		move(result, 0.16, Enum.EasingStyle.Linear, OUT, { TextTransparency = 1 })
		move(ghost, 0.16, Enum.EasingStyle.Linear, OUT, { TextTransparency = 1 })
		move(strip, 0.2, HARD, IN, { Position = UDim2.new(0.5, 1600, 0.5, 0) })
		move(band, 0.24, HARD, IN, { Size = UDim2.new(1, 0, 0, 0) }, 0.12)
		move(edge, 0.26, HARD, IN, { Size = UDim2.new(1, 0, 0, 0) }, 0.14)
		move(shade, 0.35, Enum.EasingStyle.Linear, OUT, { BackgroundTransparency = 1 })
		task.wait(0.42)
		if sashShown == id then
			sashOpen = false
		end
	end
end
local function cancelSash()
	sashShown += 1
	sashOpen = false
end

-- ===== Spectate: Controllers/Camera mengikuti pemain atau bot di attribute SpectateUserId =====
local spectate = makeGroup("Spectate", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -28), 700, 128, hud)
outlined(Interface.Label("Title", "SPECTATING", 0, 0, 700, 20, BOLD, COLORS.Amber, CENTER, spectate))
Interface.Plate("Frame", "Plate", 90, 26, 520, 56, COLORS.Ink, 0.1, spectate)
local spectateName = Interface.Label("Name", "", 110, 36, 480, 36, HEAVY, COLORS.Bone, CENTER, spectate)
local previous = Interface.Plate("TextButton", "Previous", 14, 26, 84, 56, COLORS.Ally, 0, spectate) :: TextButton
local following = Interface.Plate("TextButton", "Next", 602, 26, 84, 56, COLORS.Ally, 0, spectate) :: TextButton
Interface.Label("Arrow", "<", 0, 9, 84, 38, HEAVY, COLORS.Ink, CENTER, previous)
Interface.Label("Arrow", ">", 0, 9, 84, 38, HEAVY, COLORS.Ink, CENTER, following)
local spectateParts: { Frame } = {}
for index = 1, 10 do
	Interface.Plate("Frame", "Back", 88 + (index - 1) * 52, 88, 54, 14, COLORS.Ink, 0.3, spectate)
	spectateParts[index] = Interface.Plate("Frame", "Fill", 88 + (index - 1) * 52, 88, 54, 14, COLORS.Bone, 0, spectate)
end
local spectateHint = outlined(Interface.Label("Hint", "LEFT CLICK  NEXT     RIGHT CLICK  PREVIOUS", 0, 108, 700, 18, BOLD, COLORS.Bone, CENTER, spectate))

local canSpectate = false
-- step 0 = tetap di orang yang sama selama ia masih hidup
local function choose(step: number)
	local list: { Fighters.Fighter } = {}
	if canSpectate then
		for _, other in Fighters.All() do
			if other.Id ~= player.UserId and player.Team and other.Team == player.Team.Name and Fighters.LivingRoot(other) then
				table.insert(list, other)
			end
		end
		table.sort(list, function(a, b)
			return a.Id > b.Id
		end)
	end
	local target: Fighters.Fighter? = list[1]
	for index, other in list do
		if other.Id == player:GetAttribute("SpectateUserId") then
			target = list[(index - 1 + step) % #list + 1]
		end
	end
	player:SetAttribute("SpectateUserId", if target then target.Id else nil)
	spectate.Visible = target ~= nil
	if target then
		spectateName.Text = shortName(target.Name)
		local left = healthOf(target.Character) / Rules.Player.MaxHealth
		for index, part in spectateParts do
			part.BackgroundColor3 = if left <= 0.3 then COLORS.Enemy else COLORS.Bone
			part.BackgroundTransparency = 1 - math.clamp(left * #spectateParts - index + 1, 0, 1)
		end
	end
end
previous.Activated:Connect(function()
	choose(-1)
end)
following.Activated:Connect(function()
	choose(1)
end)
-- Mouse terkunci di tengah layar, jadi di PC cukup klik kiri dan kanan
UserInputService.InputBegan:Connect(function(input)
	if not player:GetAttribute("SpectateUserId") or player:GetAttribute("MenuOpen") then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		choose(1)
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		choose(-1)
	end
end)

-- ===== Nama rekan setim di atas kepala, terlihat menembus tembok =====
local function updateNames()
	for _, other in Fighters.All() do
		local head = other.Character and other.Character:FindFirstChild("Head")
		if not head or other.Id == player.UserId then
			continue
		elseif player.Team and other.Team == player.Team.Name and Fighters.LivingRoot(other) then
			Nametag.Show(head, shortName(other.Name), other.Player, COLORS.Ally, true)
		else
			Nametag.Hide(head)
		end
	end
end

-- ===== Garis tepi badan rekan setim, warnanya sama dengan mobil tim, terlihat menembus tembok =====
local outlineGui = makeGui("TeamOutlines", 1) -- yang ditaruh langsung di PlayerGui dihapus Roblox tiap respawn
outlineGui.Enabled = true
outlineGui.Parent = player:WaitForChild("PlayerGui")
local outlines: { [number]: Highlight } = {}
local function updateOutlines(show: boolean)
	local team = player.Team
	local kept: { [number]: boolean } = {}
	for _, other in if show and team then Fighters.All() else {} do
		-- Yang sedang ditonton tidak diberi garis, karena badannya memenuhi layar
		if other.Id == player.UserId or other.Id == player:GetAttribute("SpectateUserId") or other.Team ~= (team :: Team).Name or not Fighters.LivingRoot(other) then
			continue
		end
		local outline = outlines[other.Id]
		if not outline then
			outline = Instance.new("Highlight")
			outline.Name = "TeamOutline"
			outline.FillTransparency = 1
			outline.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			outline.Parent = outlineGui
			outlines[other.Id] = outline
		end
		outline.OutlineColor = Vehicles.TeamPaint[other.Team]
		outline.Adornee = other.Character
		kept[other.Id] = true
	end
	for id, outline in outlines do
		if not kept[id] then
			outline:Destroy()
			outlines[id] = nil
		end
	end
end

-- ===== Papan lengkap (tahan Tab): dua tim =====
local fullGui = makeGui("RoundBoard", 5)
fullGui.ScreenInsets = Enum.ScreenInsets.None
type FullRow = { Frame: Frame, Plate: Frame, Head: ImageLabel, View: ViewportFrame, Texts: { TextLabel }, Key: string, Rank: Frame, SetRank: (number?) -> () }
local fullRows: { { FullRow } } = { {}, {} }
local fullScores: { TextLabel } = {}
local fullInfo: TextLabel
do
	local back = Instance.new("Frame")
	back.Name = "Dim"
	back.Size = UDim2.fromScale(1, 1)
	back.BorderSizePixel = 0
	back.BackgroundColor3 = COLORS.Shade
	back.BackgroundTransparency = 0.25
	back.Parent = fullGui
	local board = makeGroup("Panel", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), 1120, 860, fullGui)
	Interface.Plate("Frame", "Accent1", 0, 6, 32, 76, COLORS.Amber, 0, board)
	Interface.Plate("Frame", "Accent2", 20, 6, 46, 76, COLORS.Amber, 0, board)
	Interface.Label("Title", "SCOREBOARD", 82, 4, 600, 80, HEAVY, COLORS.Bone, LEFT, board)
	fullInfo = Interface.Label("Info", "", 700, 52, 402, 24, BOLD, COLORS.Amber, RIGHT, board)
	for team = 1, 2 do
		local y, color = 108 + (team - 1) * 382, if team == 1 then COLORS.Ally else COLORS.Enemy
		Interface.Plate("Frame", "TeamPlate", 0, y, 330, 48, color, 0, board)
		Interface.Label("Team", if team == 1 then "YOUR TEAM" else "ENEMY TEAM", 28, y + 8, 230, 32, HEAVY, COLORS.Ink, LEFT, board)
		fullScores[team] = Interface.Label("Score", "0", 236, y + 6, 70, 36, HEAVY, COLORS.Ink, RIGHT, board)
		for _, column in { { "KILLS", 530 }, { "DEATHS", 640 }, { "ASSISTS", 750 }, { "K/D", 860 }, { "DAMAGE", 970 } } :: { { any } } do
			Interface.Label("Column", column[1], column[2], y + 20, 120, 20, BOLD, COLORS.Bone, CENTER, board).TextTransparency = 0.35
		end
		for index = 1, SIZE do
			local row = Instance.new("Frame")
			row.Name = "Row"
			row.BackgroundTransparency = 1
			row.Position = UDim2.fromOffset(0, y + 54 + (index - 1) * 55)
			row.Size = UDim2.fromOffset(1120, 50)
			row.Parent = board
			local plate = Interface.Plate("Frame", "Plate", 0, 0, 1120, 50, COLORS.Ink, 0.12, row)
			local face = Instance.new("ImageLabel")
			face.Name = "Headshot"
			face.BackgroundTransparency = 1
			face.Position, face.Size = UDim2.fromOffset(30, 3), UDim2.fromOffset(44, 44)
			face.Parent = row
			local view = Instance.new("ViewportFrame")
			view.Name = "BotHead"
			view.BackgroundTransparency = 1
			view.Size = UDim2.fromScale(1, 1)
			view.Ambient, view.LightColor = Color3.fromRGB(190, 190, 190), Color3.fromRGB(120, 120, 120)
			view.Parent = face
			local rank, setRank = RankLogo.New(86, 2, 46, row)
			fullRows[team][index] = {
				Rank = rank,
				SetRank = setRank,
				Frame = row,
				Plate = plate,
				Head = face,
				View = view,
				Key = "",
				Texts = {
					Interface.Label("Name", "", 92, 10, 320, 30, BOLD, COLORS.Bone, LEFT, row),
					Interface.Label("Status", "", 420, 12, 110, 26, BOLD, COLORS.Enemy, CENTER, row),
					Interface.Label("Kills", "", 530, 8, 120, 34, HEAVY, COLORS.Bone, CENTER, row),
					Interface.Label("Deaths", "", 640, 8, 120, 34, HEAVY, COLORS.Bone, CENTER, row),
					Interface.Label("Assists", "", 750, 8, 120, 34, HEAVY, COLORS.Bone, CENTER, row),
					Interface.Label("Ratio", "", 860, 8, 120, 34, HEAVY, COLORS.Bone, CENTER, row),
					Interface.Label("Damage", "", 970, 8, 120, 34, HEAVY, COLORS.Bone, CENTER, row),
				},
			}
		end
	end
end
-- Bot tidak punya foto profil di Roblox, jadi kepalanya digambar dari badannya. false = badannya belum ada
local function drawHead(view: ViewportFrame, character: Model?): boolean
	view:ClearAllChildren()
	-- Badan pemain tidak bisa disalin (Archivable mati); id pemain hanya negatif saat tes beberapa pemain di Studio
	if not (character and character.Archivable and character:FindFirstChild("Head")) then
		return false
	end
	-- Badan utuh dengan Humanoid, karena rambut dan warna kulit tidak tergambar dari kepala saja
	local copy = character:Clone()
	for _, item in { copy :: Instance, table.unpack(copy:GetDescendants()) } do
		for _, tag in item:GetTags() do
			item:RemoveTag(tag) -- salinan tidak boleh terbaca sebagai bot atau target
		end
		if item:IsA("LayerCollector") or item:IsA("LuaSourceContainer") or item:IsA("Sound") then
			item:Destroy()
		elseif item:IsA("Accessory") then
			local handle = item:FindFirstChild("Handle") :: BasePart?
			if item.AccessoryType == Enum.AccessoryType.Back then
				item:Destroy()
			elseif handle then
				handle.Transparency = 0 -- topi disembunyikan selama di mobil
			end
		end
	end
	local head = copy:FindFirstChild("Head") :: BasePart
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.CFrame = CFrame.lookAt((head.CFrame * CFrame.new(0.6, 0.3, -4.6)).Position, head.Position + Vector3.yAxis * 0.1)
	camera.Parent = view
	view.CurrentCamera = camera
	local world = Instance.new("WorldModel")
	copy.Parent = world
	world.Parent = view
	return true
end

local function updateFullBoard()
	fullScores[1].Text, fullScores[2].Text = allyScore.Text, enemyScore.Text
	local ranked = read("Ranked") == true
	fullInfo.Text = `{if ranked then "RANKED  /  " else ""}{modeLabel.Text}  /  {if read("Unscored") then "NOT SCORED" else `FIRST TO {GOAL}`}`
	for team = 1, 2 do
		local list = membersOf(team == 1)
		for index, row in fullRows[team] do
			local member = list[index]
			row.Frame.Visible = member ~= nil
			if not member then
				continue
			end
			local own, down = member.Id == player.UserId, member.Health <= 0
			paint(row.Plate, if own then COLORS.Amber else COLORS.Ink, if own then 0 else 0.12)
			local owner = if ranked then Players:GetPlayerByUserId(member.Id) else nil
			row.Rank.Visible = owner ~= nil
			row.Texts[1].Position = UDim2.fromOffset(if owner then 142 else 92, 10)
			if owner then
				row.SetRank(owner:GetAttribute("Rank"))
			end
			local values = { member.Name, if down then "DOWN" else "", tostring(member.Kills), tostring(member.Deaths), tostring(member.Assists), string.format("%.2f", member.Kills / math.max(member.Deaths, 1)), tostring(math.round(member.Damage)) }
			for column, label in row.Texts do
				label.Text = values[column]
				label.TextColor3 = if own then COLORS.Ink elseif column == 2 then COLORS.Enemy else COLORS.Bone
				label.TextTransparency = if down and column == 1 and not own then 0.5 else 0
			end
			local key = `{member.Id} {member.Name}`
			if row.Key ~= key then
				row.Head.Image = if member.Id > 0 then `rbxthumb://type=AvatarHeadShot&id={member.Id}&w=150&h=150` else ""
				row.View.Visible = member.Id < 0
				row.Key = if member.Id > 0 or drawHead(row.View, member.Character) then key else ""
			end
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

-- Layar sentuh tidak punya Tab: ketuk papan skor untuk membuka, ketuk di mana saja untuk menutup
for parent, open in { [score :: Instance] = true, [fullGui :: Instance] = false } do
	local touchArea = Instance.new("TextButton")
	touchArea.Name = "TouchArea"
	touchArea.Size = UDim2.fromScale(1, 1)
	touchArea.BackgroundTransparency = 1
	touchArea.Text = ""
	touchArea.ZIndex = 10
	touchArea.Parent = parent
	touchArea.Activated:Connect(function()
		if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
			tabHeld = open
		end
	end)
end

-- Petunjuk tombol (kiri bawah)
local hints = makeGroup("Hints", Vector2.new(0, 1), UDim2.new(0, 24, 1, -28), 560, 44, hud, Interface.LobbyScale)
for _, hint in { { "TAB", "SCOREBOARD", 0, 74 }, { "P", "LEAVE", 226, 50 }, { "Z", "MARK", 370, 50 } } :: { { any } } do
	Interface.Plate("Frame", "KeyPlate", hint[3], 0, hint[4], 44, COLORS.Ink, 0.15, hints)
	Interface.Label("Key", hint[1], hint[3], 10, hint[4], 24, HEAVY, COLORS.Bone, CENTER, hints)
	outlined(Interface.Label("Title", hint[2], hint[3] + hint[4] + 8, 11, 160, 22, BOLD, COLORS.Bone, LEFT, hints))
end

-- ===== Hadiah dan layar akhir match =====
local function matchSummary(): any
	local side = if player.Team then player.Team.Name:sub(-1) else "A"
	local winner = read("MatchWinner")
	local allies, enemies = membersOf(true), membersOf(false)
	return {
		Result = if winner == side then "VICTORY" elseif winner == "Draw" or winner == nil then "DRAW" else "DEFEAT",
		Mine = read("Score" .. side) or 0,
		Theirs = read("Score" .. (if side == "A" then "B" else "A")) or 0,
		Kills = stat(player.UserId, "Kills"),
		Deaths = stat(player.UserId, "Deaths"),
		MVP = read("MatchMVP"),
		Allies = allies,
		Enemies = enemies,
	}
end
local rewards = require(script.Rewards)({
	Gui = makeGui, Group = makeGroup, Pop = pop, Outlined = outlined, Heading = makeHeading, SetHeading = setHeading, Paint = paint,
	Match = matchSummary, ShortName = shortName,
})

-- ===== Kejadian =====
type Kill = { Killer: number, Victim: number, Weapon: string?, Distance: number }
local streak, lastKillAt = 0, 0
local deadAt: number? = nil
local wasAlive = false
local killedBy: Kill? = nil
local lastState: string? = nil
local fightUntil, matchEndedAt = 0, 0
local warnedAlone, warnedLast = false, false
local wasLiving: { [number]: boolean } = {}
local unexplained: { [number]: number } = {} -- mati yang belum diketahui penyebabnya

(ReplicatedStorage.Remotes:WaitForChild("KillFeed") :: RemoteEvent).OnClientEvent:Connect(function(data: Kill)
	local killer, victim = Fighters.Find(data.Killer), Fighters.Find(data.Victim)
	if not victim then
		return
	end
	unexplained[data.Victim], wasLiving[data.Victim] = nil, false
	local own, lost = data.Killer == player.UserId, data.Victim == player.UserId
	local weapon = if data.Weapon and ReplicatedStorage.WeaponModels:FindFirstChild(data.Weapon) then data.Weapon else nil
	local victimName = shortName(victim.Name)
	local killerTitle = if killer then Nametag.Tagged(shortName(killer.Name), killer.Player) else "UNKNOWN"
	task.spawn(addFeed, killerTitle, Nametag.Tagged(victimName, victim.Player), weapon, own, lost, colorOf(killer), colorOf(victim))
	if lost then
		killedBy = data
	elseif own then
		local now = os.clock()
		streak = if now - lastKillAt <= Rules.StreakTime then streak + 1 else 1
		lastKillAt = now
		local headshot = player:GetAttribute("LastHitHead") == true
		task.spawn(showKill, victimName, streak, headshot, victim.Character)
	end
end)

-- Zona dan ledakan tidak mengirim KillFeed, jadi matinya dilihat dari darahnya
local function watchDeaths(state: string)
	local now = os.clock()
	for _, other in Fighters.All() do
		local alive = healthOf(other.Character) > 0
		if wasLiving[other.Id] and not alive and state == "Combat" then
			unexplained[other.Id] = now
		end
		wasLiving[other.Id] = alive
		local since = unexplained[other.Id]
		if since and now - since > UNKNOWN_DELAY then
			unexplained[other.Id] = nil
			task.spawn(addFeed, nil, Nametag.Tagged(shortName(other.Name), other.Player), nil, false, other.Id == player.UserId, nil, colorOf(other))
		end
	end
end

local shownKiller: Kill? = nil
local function updateDeath(state: string)
	local elapsed = if deadAt then os.clock() - deadAt else 0
	local ready = deadAt ~= nil and state == "Combat" and elapsed < DEATH_TIME and (killedBy ~= nil or elapsed > UNKNOWN_DELAY)
	if ready and not death.Visible then
		pop(deathScale)
		if not killedBy then
			task.spawn(setHeading, deathHeading, "", "YOU DIED", COLORS.Enemy)
		end
	end
	death.Visible = ready
	killerPanel.Visible = killedBy ~= nil
	if not killedBy or shownKiller == killedBy then
		return
	end
	shownKiller = killedBy
	local killer = Fighters.Find(killedBy.Killer)
	task.spawn(setHeading, deathHeading, "KILLED BY", if killer then shortName(killer.Name) else "UNKNOWN", COLORS.Enemy)
	if killerView then
		killerView:Destroy()
		killerView = nil
	end
	local weapon = killedBy.Weapon
	killerWeapon.Text = if weapon then weaponTitle(weapon) else "UNKNOWN"
	if weapon and ReplicatedStorage.WeaponModels:FindFirstChild(weapon) then
		killerView = Interface.Silhouette(ReplicatedStorage.WeaponModels[weapon], 42, 14, 146, 64, COLORS.Bone, killerPanel)
	end
	local left = healthOf(if killer then killer.Character else nil)
	killerHealth.Text = tostring(math.ceil(left))
	for index, part in killerParts do
		local filled = index <= math.ceil(left / Rules.Player.MaxHealth * #killerParts)
		part.BackgroundColor3 = if filled then COLORS.Enemy else COLORS.Bone
		part.BackgroundTransparency = if filled then 0 else 0.8
	end
end

local function onState(state: string)
	if state == "Waiting" or state == "Prep" then
		deadAt, killedBy, shownKiller, wasAlive = nil, nil, nil, false
		streak, warnedAlone, warnedLast = 0, false, false
		bannerQueue, bannerUntil, killActive = {}, 0, false
		killShown += 1
		table.clear(unexplained)
		clearFeed(true)
	elseif state == "Combat" and lastState == "Prep" then
		fightUntil = os.clock() + FIGHT_TIME
	end
	if state ~= "Combat" then
		start.Hide()
		start.Intro = -1
	end
	if state ~= "RoundEnd" then
		cancelSash()
	else
		roster = Fighters.All()
		local side = if player.Team then player.Team.Name:sub(-1) else "A"
		local winner = read("RoundWinner")
		local id, count = (read("RoundMVP") or ""):match("^(%-?%d+) (%d+)$")
		local best = id and Fighters.Find(tonumber(id) :: number)
		local won = winner == side
		task.spawn(showSash, if winner == "Draw" then "ROUND DRAW" elseif won then "ROUND WON" else "ROUND LOST",
			`{read("Score" .. side) or 0} - {read("Score" .. (if side == "A" then "B" else "A")) or 0}`,
			if winner == "Draw" then COLORS.Bone elseif won then COLORS.Ally else COLORS.Enemy,
			if won then 0.28 else 0.48,
			if best then shortName(best.Name) else "",
			if best then `{count} {if count == "1" then "KILL" else "KILLS"}` else "")
	end
	if state == "MatchEnd" then
		matchEndedAt = os.clock()
		rewards.Finish()
	else
		rewards.Play()
	end
	lastState = state
end

-- true = memenangkan ronde ini menyelesaikan match (sama dengan ServerScriptService/RoundRules)
local function isMatchPoint(own: number, against: number): boolean
	return own + 1 >= GOAL and (against < Rules.Score.DeuceAt or own + 1 - against >= Rules.Score.DeuceLead)
end

local function updateStart(state: string, side: string, other: string, menu: boolean)
	local mine, theirs = read("Score" .. side) or 0, read("Score" .. other) or 0
	local ours, point = isMatchPoint(mine, theirs), isMatchPoint(mine, theirs) or isMatchPoint(theirs, mine)
	local color = if point then COLORS.Enemy else COLORS.Amber
	if state == "Combat" and start.Intro ~= -2 and os.clock() < fightUntil then
		start.Intro = -2
		task.spawn(start.ShowFight, color)
	end
	local left = if state == "Prep" then math.max(0, (read("StateEndsAt") or 0) - workspace:GetServerTimeNow()) else 0
	local counting = state == "Prep" and left <= COUNT_FROM
	-- Menu senjata terbuka di awal ronde; sabuknya menunggu sampai menu itu ditutup
	if state == "Prep" and not menu and not counting and left > COUNT_FROM + 2 and start.Intro ~= read("Round") then
		start.Intro = read("Round")
		start.IntroUntil = os.clock() + 1.9
		task.spawn(start.ShowIntro, if point then "MATCH POINT" elseif read("PistolRound") then "PISTOL ROUND" else `ROUND {read("Round")}`, `{mine} - {theirs}`, color)
	elseif counting and not menu and left > 0 and math.ceil(left) ~= start.Count then
		start.Count = math.ceil(left)
		task.spawn(start.ShowCount, start.Count, color)
	end
	hint.Visible = state == "Prep" and not counting and os.clock() > start.IntroUntil
	if hint.Visible then
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		hintText.Text = if ours then "WIN THIS ROUND"
			elseif point then "DON'T LOSE THIS ROUND"
			elseif read("PistolRound") then "PISTOLS ONLY"
			elseif humanoid and humanoid.SeatPart then "STARTING SOON"
			else "GET IN A CAR"
		hintBar.BackgroundColor3 = color
		hintBar.Size = UDim2.fromOffset(368 * math.clamp((left - COUNT_FROM) / (Rules.Duration.Prep - COUNT_FROM), 0, 1), 5)
	end
end

local function checkAlone(side: string, other: string, alive: boolean)
	local ours, theirs = read("Alive" .. side) or 0, read("Alive" .. other) or 0
	if alive and ours == 1 and theirs >= 1 and SIZE > 1 and not warnedAlone and os.clock() > fightUntil then
		warnedAlone = true
		showBanner("LAST ALIVE", if theirs == 1 then "ONE ENEMY LEFT" else `{theirs} ENEMIES LEFT`, `1V{theirs}`, COLORS.Enemy)
	elseif ours > 1 and theirs == 1 and not warnedLast and os.clock() > fightUntil then
		warnedLast = true
		showBanner("ONE LEFT", "FINISH THE LAST ENEMY", `{ours}V1`, COLORS.Ally)
	end
end

local playerGui = player:WaitForChild("PlayerGui")
hud.Parent = playerGui
scoreGui.Parent = playerGui
startGui.Parent = playerGui
sashGui.Parent = playerGui
overlay.Parent = playerGui
effects.Parent = playerGui
fullGui.Parent = playerGui
rewards.Mount(playerGui)

while true do
	local state = read("RoundState")
	if state ~= nil and player.Team ~= nil and state ~= lastState then
		onState(state)
	end
	local cinematic = player:GetAttribute("Cinematic") == true and state ~= "MatchEnd" -- layar hadiah tampil di atas podium
	if state ~= nil and player.Team ~= nil and not cinematic then
		local side = (player.Team :: Team).Name:sub(-1)
		local other = if side == "A" then "B" else "A"
		local over = state == "MatchEnd"
		local fighting = state == "Combat" or state == "RoundEnd"
		local alive = healthOf(player.Character) > 0
		if alive then
			wasAlive, deadAt = true, nil
		elseif wasAlive and fighting and not deadAt then
			deadAt = os.clock()
			streak = 0
		end

		local menu = player:GetAttribute("MenuOpen") == true
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		canSpectate = fighting and not alive and (deadAt == nil or os.clock() - deadAt >= DEATH_TIME)
		choose(0)
		updateScore(state, side, other)
		updateSquad(player:GetAttribute("SpectateUserId"))
		if not over then
			updateNames()
		end
		updateOutlines(not over)
		watchDeaths(state)
		updateDeath(state)
		updateStart(state, side, other, menu)
		startGui.Enabled = (state == "Prep" or state == "Combat") and not menu and not tabHeld
		if state == "Combat" then
			checkAlone(side, other, alive)
		end
		updateBanner()
		updateNotice(side)
		clearFeed(false)
		layoutFeed()
		if over then
			rewards.SetHidden(menu or tabHeld)
			setCountdown(if RunService:IsStudio() then "NEXT MATCH IN" else "BACK TO LOBBY IN", os.clock() - matchEndedAt, Rules.Duration.MatchEnd)
		end

		banner.Visible = banner.Visible and state == "Combat"
		killGroup.Visible = killActive and alive and not over and not sashOpen
		sashGui.Enabled = sashOpen and not menu and not tabHeld
		squad.Visible = not touch and not over
		feed.Visible = not touch and not over
		hints.Visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		spectateHint.Visible = hints.Visible
		respawn.Visible = over and overlay.AbsoluteSize.Y > 430 -- di layar HP menimpa baris level; hitung mundurnya tetap ada di papan skor
		overlay.Enabled = (over or death.Visible) and not menu
		local full = tabHeld and not menu
		if full then
			updateFullBoard()
		end
		fullGui.Enabled = full
		effects.Enabled = not menu and alive
		hud.Enabled = not menu and not full
		scoreGui.Enabled = hud.Enabled
		player:SetAttribute("HudHidden", over or not alive) -- dibaca Controllers/HUD
	else
		updateOutlines(false)
		sashGui.Enabled, startGui.Enabled = false, false
		hud.Enabled, scoreGui.Enabled, overlay.Enabled, effects.Enabled, fullGui.Enabled = false, false, false, false, false
		player:SetAttribute("HudHidden", cinematic)
	end
	task.wait(0.05)
end
