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
local FeedMotion = require(ReplicatedStorage:WaitForChild("FeedMotion")) -- animasi kill feed
local Nametag = require(ReplicatedStorage:WaitForChild("Nametag"))
local Reticle = require(ReplicatedStorage:WaitForChild("Reticle"))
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
local scoreGui = makeGui("FFAScore", 5) -- terpisah supaya menempel ke tepi atas, sejajar tombol Roblox di kirinya
scoreGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
local score = makeGroup("Score", Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0), 746, 120, scoreGui)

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
	local count = math.min(GOAL, 25) -- lebih dari ini garisnya terlalu tipis; satu potong mewakili beberapa kill
	local step = 346 / count
	for index = 1, count do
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
	local each = GOAL / #goalParts
	local behind, ahead = math.min(mine, theirs) // each, math.ceil(math.max(mine, theirs) / each)
	for index, part in goalParts do
		local color = COLORS.Ink
		if index <= ahead then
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
		FeedMotion.Move(row.Frame, (index - 1) * 46)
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

local effects = makeGui("FFAEffects", 1)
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
RunService:BindToRenderStep("FFAKillKick", Enum.RenderPriority.Camera.Value + 2, function()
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
local banner, bannerScale = makeGroup("Banner", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 136), 470, 92, scoreGui)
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

-- Hadiah tiap kill dan layar akhir match
local rewards = require(script.Rewards)({
	Gui = makeGui, Group = makeGroup, Pop = pop, Outlined = outlined, Heading = makeHeading, SetHeading = setHeading,
	Row = makeRow, SetRow = setRow, Ranking = getRanking, PlaceOf = placeOf, Ordinal = ordinal,
})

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
	local killerName = Nametag.Tagged(shortName(entry.Killer.DisplayName), entry.Killer)
	task.spawn(addFeed, killerName, Nametag.Tagged(victim.Name, victim.Victim), entry.Weapon, entry.Killer == player, victim.Victim == player)
	if victim.Victim == player then
		killedBy = entry
	elseif entry.Killer == player then
		streak = if entry.At - lastKillAt <= Rules.StreakTime then streak + 1 else 1
		lastKillAt = entry.At
		local headshot = player:GetAttribute("LastHitHead") == true
		task.spawn(showKill, victim.Name, streak, headshot, victim.Victim.Character)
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
			task.spawn(addFeed, nil, Nametag.Tagged(victim.Name, victim.Victim), nil, false, victim.Victim == player)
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
local tabHint = makeGroup("TabHint", Vector2.new(0, 1), UDim2.new(0, 24, 1, -28), 560, 44, hud, Interface.LobbyScale) -- sama dengan petunjuk ALT
Interface.Plate("Frame", "KeyPlate", 236, 0, 74, 44, COLORS.Ink, 0.15, tabHint)
Interface.Label("Key", "TAB", 236, 10, 74, 24, HEAVY, COLORS.Bone, CENTER, tabHint)
outlined(Interface.Label("Title", "LEADERBOARD", 318, 11, 200, 22, BOLD, COLORS.Bone, LEFT, tabHint))

local function reset()
	seen, kills, deaths, bannerQueue = {}, {}, {}, {}
	streak, lastKillAt, bannerUntil = 0, 0, 0
	killActive = false
	killShown += 1
	leading, warned, deadAt, killedBy, resultAt = false, false, nil, nil, nil
	clearFeed(true)
end

local playerGui = player:WaitForChild("PlayerGui")
hud.Parent = playerGui
scoreGui.Parent = playerGui
overlay.Parent = playerGui
effects.Parent = playerGui
fullGui.Parent = playerGui
rewards.Mount(playerGui)

while true do
	local active = inFFA(player)
	if active then
		local ranking = getRanking()
		local over = workspace:GetAttribute("MatchResult") ~= nil
		if over and not resultAt then
			resultAt = os.clock()
			bannerQueue = {}
			rewards.Finish()
		elseif not over then
			resultAt = nil
			rewards.Play()
		end
		collect(ranking)
		updateScore(ranking) -- juga setelah match selesai, supaya kill terakhir tampil
		if over then
			clock.Text = "END"
		else
			checkLead(ranking)
			updateBoard(ranking)
		end
		updateDeath()
		clearFeed(false)
		layoutFeed()
		updateBanner()

		local menu = player:GetAttribute("MenuOpen") == true
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		if over then
			rewards.SetHidden(menu or tabHeld)
			death.Visible = false
			setCountdown("NEXT MATCH IN", os.clock() - (resultAt :: number), Rules.FFA.ResultTime)
		end
		killGroup.Visible = killActive and not deadAt and not over
		board.Visible = not touch and not over -- di layar sentuh tempatnya dipakai tombol
		feed.Visible = not touch and not over
		overlay.Enabled = (over or deadAt ~= nil) and not menu
		local full = tabHeld and not menu
		if full then
			updateFullBoard(ranking)
		end
		fullGui.Enabled = full
		tabHint.Visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		effects.Enabled = not menu and not deadAt
		hud.Enabled = not menu and not full
		scoreGui.Enabled = hud.Enabled
		player:SetAttribute("HudHidden", over or deadAt ~= nil) -- dibaca Controllers/HUD
	elseif hud.Enabled or overlay.Enabled or next(seen) ~= nil then
		hud.Enabled, overlay.Enabled, effects.Enabled, fullGui.Enabled = false, false, false, false
		scoreGui.Enabled = false
		player:SetAttribute("HudHidden", false)
		rewards.Leave()
		reset()
	end
	task.wait(if active then 0.05 else 0.2)
end
