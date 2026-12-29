--!strict
-- Hadiah match 5v5 dan layar akhir match, dipakai Controllers/RoundHud: "+XP" dan coins tiap kill, lalu hasil match, kedua tim, dan rincian hadiah.
-- Hanya tampilan: angkanya dihitung dan disimpan server (ServerScriptService/Earnings), lalu dikirim lewat remote Earnings.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Interface = require(ReplicatedStorage.Interface)
local Levels = require(ReplicatedStorage.Config.Rewards)
local Rules = require(ReplicatedStorage.Config.Rules)
local COLORS, HEAVY, BOLD = Interface.Colors, Interface.Heavy, Interface.Bold
local LEFT, CENTER, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

local POPUP_TIME = 1.7 -- detik "+XP" tampil setelah kill
local ROW_DELAY = 0.22 -- detik antar baris hadiah
local PAYOUT_TIMEOUT = 3 -- detik menunggu rincian dari server
local GROUPS = { { "KILLS", "KILLS" }, { "HEADSHOTS", "HEADSHOTS" }, { "STREAKS", "STREAK BONUS" }, { "SKILL BONUS", "SKILL BONUS" } }

local player = Players.LocalPlayer

type Line = { Name: string, Group: string, XP: number, Coins: number }

local function commas(value: number): string
	local text = tostring(math.floor(value + 0.5))
	while true do
		local replaced, count = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
		text = replaced
		if count == 0 then
			return text
		end
	end
end

local function tween(object: Instance, time: number, goal: { [string]: any }, delay: number?)
	TweenService:Create(object, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delay or 0), goal):Play()
end

local function makeCoin(x: number, y: number, size: number, parent: Instance): Frame
	local coin = Instance.new("Frame")
	coin.Name = "Coin"
	coin.Position = UDim2.fromOffset(x, y)
	coin.Size = UDim2.fromOffset(size, size)
	coin.BackgroundColor3 = COLORS.Amber
	coin.BorderSizePixel = 0
	Instance.new("UICorner", coin).CornerRadius = UDim.new(0.5, 0)
	coin.Parent = parent
	return coin
end

-- kit = bahan milik RoundHud, supaya gayanya sama dan tidak ditulis dua kali
return function(kit: any)
	local payout: any = nil -- rincian match ini dari server
	local finished: boolean? = nil -- nil = belum ada match
	local run = 0 -- nomor layar hasil; yang lama berhenti saat match baru mulai

	-- ===== "+XP" setelah kill, di bawah nama korban =====
	local popupGui = kit.Gui("RoundRewards", 3)
	local popup, popupScale = kit.Group("Popup", Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.705), 1000, 80, popupGui)
	local popupXP = kit.Outlined(Interface.Label("XP", "", 0, 0, 490, 40, HEAVY, COLORS.Bone, RIGHT, popup))
	local popupCoin = makeCoin(516, 9, 22, popup)
	local popupCoins = kit.Outlined(Interface.Label("Coins", "", 546, 0, 300, 40, HEAVY, COLORS.Amber, LEFT, popup))
	local popupBonus = kit.Outlined(Interface.Label("Bonus", "", 0, 48, 1000, 20, BOLD, COLORS.Bone, CENTER, popup))
	local popupShown = 0

	local function showPopup(lines: { Line })
		popupShown += 1
		local id = popupShown
		local names: { string } = {}
		local xp, coins = 0, 0
		for index, line in lines do
			xp += line.XP
			coins += line.Coins
			if index > 1 then
				table.insert(names, `{line.Name} +{line.XP}`)
			end
		end
		popupBonus.Text = table.concat(names, "     ")
		for _, label in { popupXP, popupCoins, popupBonus } do
			label.TextTransparency, label.TextStrokeTransparency = 0, 0.6
		end
		popupCoin.BackgroundTransparency = 0
		popupGui.Enabled = true
		kit.Pop(popupScale)
		local started = os.clock()
		repeat -- angka naik cepat
			local part = math.min((os.clock() - started) / 0.3, 1)
			popupXP.Text, popupCoins.Text = `+{commas(xp * part)} XP`, `+{math.ceil(coins * part)}`
			task.wait()
		until part >= 1 or popupShown ~= id
		task.wait(POPUP_TIME - 0.3)
		if popupShown ~= id then
			return
		end
		for _, label in { popupXP, popupCoins, popupBonus } do
			tween(label, 0.25, { TextTransparency = 1, TextStrokeTransparency = 1 })
		end
		tween(popupCoin, 0.25, { BackgroundTransparency = 1 })
		task.wait(0.3)
		if popupShown == id then
			popupGui.Enabled = false
		end
	end

	-- ===== Layar akhir match =====
	local gui = kit.Gui("RoundResult", 4)
	gui.ScreenInsets = Enum.ScreenInsets.None
	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.Size = UDim2.fromScale(1, 1)
	shade.BorderSizePixel = 0
	shade.BackgroundColor3 = COLORS.Shade
	shade.BackgroundTransparency = 1
	shade.Parent = gui

	local panel, panelScale = kit.Group("Panel", Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.175), 1500, 600, gui)
	local heading = kit.Heading(panel, 1500, 30, 110, 68)
	local RIGHT_X, RIGHT_WIDTH = 760, 740
	Interface.Label("Title", "YOUR TEAM", 14, 166, 200, 22, BOLD, COLORS.Ally, LEFT, panel)
	Interface.Label("Title", "ENEMY TEAM", 369, 166, 200, 22, BOLD, COLORS.Enemy, LEFT, panel)
	Interface.Label("Title", "K / D", 230, 166, 104, 22, BOLD, COLORS.Bone, RIGHT, panel)
	Interface.Label("Title", "K / D", 585, 166, 104, 22, BOLD, COLORS.Bone, RIGHT, panel)
	Interface.Label("Title", "REWARDS", RIGHT_X + 14, 166, 300, 22, BOLD, COLORS.Bone, LEFT, panel)
	Interface.Label("Title", "XP", RIGHT_X + 380, 166, 170, 22, BOLD, COLORS.Bone, RIGHT, panel)
	Interface.Label("Title", "COINS", RIGHT_X + 570, 166, 146, 22, BOLD, COLORS.Bone, RIGHT, panel)
	type Standing = { Plate: Frame, Name: TextLabel, Score: TextLabel }
	local standings: { { Standing } } = { {}, {} }
	for team = 1, 2 do
		for index = 1, Rules.TeamSize do
			local x, y = (team - 1) * 355, 198 + (index - 1) * 46
			local name = Interface.Label("Name", "", x + 22, y + 8, 220, 23, BOLD, COLORS.Bone, LEFT, panel)
			name.TextTruncate, name.ZIndex = Enum.TextTruncate.AtEnd, 2
			local result = Interface.Label("Score", "", x + 230, y + 6, 104, 26, HEAVY, COLORS.Bone, RIGHT, panel)
			result.ZIndex = 2
			standings[team][index] = { Plate = Interface.Plate("Frame", "Plate", x, y, 352, 38, COLORS.Ink, 0.15, panel), Name = name, Score = result }
		end
	end
	local function setStandings(team: number, members: { any }, best: number?)
		for index, row in standings[team] do
			local member = members[index]
			row.Plate.Visible, row.Name.Visible, row.Score.Visible = member ~= nil, member ~= nil, member ~= nil
			if member then
				local own = member.Id == player.UserId
				kit.Paint(row.Plate, if own then COLORS.Amber else COLORS.Ink, if own then 0 else 0.15)
				row.Name.Text = if member.Id == best then `MVP  {member.Name}` else member.Name
				row.Score.Text = `{member.Kills} / {member.Deaths}`
				row.Name.TextColor3 = if own then COLORS.Ink elseif member.Id == best then COLORS.Amber else COLORS.Bone
				row.Score.TextColor3 = if own then COLORS.Ink else COLORS.Bone
			end
		end
	end

	type Reward = { Frame: Frame, Name: TextLabel, XP: TextLabel, Coins: TextLabel }
	local rewardRows: { Reward } = {}
	for index = 1, 7 do
		local row = Instance.new("Frame")
		row.Name = "Reward"
		row.BackgroundTransparency = 1
		row.Position = UDim2.fromOffset(RIGHT_X, 198 + (index - 1) * 40)
		row.Size = UDim2.fromOffset(RIGHT_WIDTH, 36)
		row.Parent = panel
		Interface.Plate("Frame", "Plate", 0, 0, RIGHT_WIDTH, 36, COLORS.Ink, 0.15, row)
		rewardRows[index] = {
			Frame = row,
			Name = Interface.Label("Name", "", 24, 6, 340, 24, BOLD, COLORS.Bone, LEFT, row),
			XP = Interface.Label("XP", "", 380, 5, 170, 26, HEAVY, COLORS.Bone, RIGHT, row),
			Coins = Interface.Label("Coins", "", 570, 5, 146, 26, HEAVY, COLORS.Amber, RIGHT, row),
		}
	end
	local total = Instance.new("Frame")
	total.Name = "Total"
	total.BackgroundTransparency = 1
	total.Position = UDim2.fromOffset(RIGHT_X, 490)
	total.Size = UDim2.fromOffset(RIGHT_WIDTH, 60)
	total.Parent = panel
	Interface.Plate("Frame", "Plate", 0, 0, RIGHT_WIDTH, 60, COLORS.Amber, 0, total)
	Interface.Label("Name", "TOTAL", 30, 11, 200, 38, HEAVY, COLORS.Ink, LEFT, total)
	local totalXP = Interface.Label("XP", "", 280, 11, 270, 38, HEAVY, COLORS.Ink, RIGHT, total)
	local totalCoins = Interface.Label("Coins", "", 570, 11, 140, 38, HEAVY, COLORS.Ink, RIGHT, total)

	local levelLabel = Interface.Label("Level", "", 14, 474, 300, 40, HEAVY, COLORS.Bone, LEFT, panel)
	local levelText = Interface.Label("Progress", "", 300, 486, 382, 24, BOLD, COLORS.Bone, RIGHT, panel)
	local levelParts: { Frame } = {}
	for index = 1, 20 do
		Interface.Plate("Frame", "Back", (index - 1) * 34.8, 524, 35, 26, COLORS.Ink, 0.15, panel)
		levelParts[index] = Interface.Plate("Frame", "Fill", (index - 1) * 34.8, 524, 35, 26, COLORS.Amber, 1, panel)
	end

	-- before = level sebelum match
	local function drawLevel(total: number, before: number)
		local level, xp = Levels.LevelOf(total)
		local needed, raised = Levels.Needed(level), level > before
		levelLabel.Text = if raised then `LEVEL {level}  LEVEL UP!` else `LEVEL {level}`
		levelLabel.TextColor3 = if raised then COLORS.Amber else COLORS.Bone
		levelText.Text = `{commas(math.floor(xp))} / {commas(needed)} XP`
		for index, part in levelParts do
			part.BackgroundTransparency = 1 - math.clamp(xp / needed * #levelParts - index + 1, 0, 1)
		end
	end

	local function showResult(id: number)
		-- 1. Menang atau kalah sudah tampil di podium (Controllers/Cinematic); di sini kedua tim, dan rincian yang dikirim server
		panel.Visible = false
		shade.BackgroundTransparency = 1
		tween(shade, 0.4, { BackgroundTransparency = 0.72 }) -- tipis, supaya hitungan mundur di bawahnya tetap terbaca
		gui.Enabled = true
		local waitUntil = os.clock() + PAYOUT_TIMEOUT
		while not payout and run == id and os.clock() < waitUntil do
			task.wait()
		end
		if run ~= id then
			return
		end
		local match = kit.Match()
		local color = if match.Result == "VICTORY" then COLORS.Amber elseif match.Result == "DRAW" then COLORS.Bone else COLORS.Enemy
		local earned = payout or { Groups = {}, Lines = {}, XP = 0, Coins = 0 }
		local rows: { { any } } = {}
		for _, group in GROUPS do
			local sum = earned.Groups[group[1]]
			if sum then
				table.insert(rows, { `{group[2]}  x{sum.Count}`, sum.XP, sum.Coins })
			elseif group[1] == "KILLS" then
				table.insert(rows, { "KILLS  x0", 0, 0 })
			end
		end
		for _, line in earned.Lines do
			table.insert(rows, { line.Name, line.XP, line.Coins })
		end
		local before = if earned.Total then earned.Total - earned.XP else nil -- total XP sebelum match
		local startLevel = if before then Levels.LevelOf(before) else 1

		panel.Visible = true
		kit.Pop(panelScale)
		for _, row in rewardRows do
			row.Frame.Visible = false
		end
		setStandings(1, match.Allies, match.MVP)
		setStandings(2, match.Enemies, match.MVP)
		totalXP.Text, totalCoins.Text = "+0 XP", "+0"
		if before then
			drawLevel(before, startLevel)
		else -- data pemain belum selesai dimuat; hadiahnya tetap masuk begitu selesai
			levelLabel.Text, levelText.Text = "LEVEL -", "DATA STILL LOADING"
			for _, part in levelParts do
				part.BackgroundTransparency = 1
			end
		end
		kit.SetHeading(heading, `{match.Mine} - {match.Theirs}`, match.Result, color)

		-- 2. Hadiah masuk satu per satu, totalnya ikut naik
		local xp, coins = 0, 0
		for index, data in rows do
			task.wait(ROW_DELAY)
			if run ~= id then
				return
			end
			local row = rewardRows[index]
			row.Name.Text, row.XP.Text = data[1], `+{commas(data[2])}`
			row.Coins.Text = if data[3] > 0 then `+{commas(data[3])}` else "-"
			row.Frame.Visible = true
			row.Frame.Position = UDim2.fromOffset(RIGHT_X + 40, 198 + (index - 1) * 40)
			tween(row.Frame, 0.16, { Position = UDim2.fromOffset(RIGHT_X, 198 + (index - 1) * 40) })
			xp += data[2]
			coins += data[3]
			totalXP.Text, totalCoins.Text = `+{commas(xp)} XP`, `+{commas(coins)}`
		end

		-- 3. Bar level terisi
		if not before then
			return
		end
		task.wait(0.3)
		local started, time = os.clock(), math.clamp(earned.XP / 1500, 0.6, 2)
		repeat
			if run ~= id then
				return
			end
			local part = math.min((os.clock() - started) / time, 1)
			drawLevel(before + earned.XP * (1 - (1 - part) ^ 2), startLevel)
			task.wait()
		until part >= 1
	end

	local api = {}

	-- Dipanggil terus selama match berjalan; yang pertama menutup hasil match sebelumnya
	function api.Play()
		if finished == false then
			return
		end
		run += 1
		payout, finished = nil, false
		gui.Enabled = false
	end

	function api.Finish()
		finished = true
		popupShown += 1
		popupGui.Enabled = false
		run += 1
		task.spawn(showResult, run)
	end

	-- Menu yang terbuka menutup layar hasil untuk sementara
	function api.SetHidden(hidden: boolean)
		gui.Enabled = finished == true and not hidden
	end

	function api.Mount(parent: Instance)
		gui.Parent, popupGui.Parent = parent, parent
	end

	(ReplicatedStorage.Remotes:WaitForChild("Earnings") :: RemoteEvent).OnClientEvent:Connect(function(kind: string, data: any)
		if kind == "Match" then
			payout = data
		elseif not finished then
			showPopup(data)
		end
	end)

	return api
end
