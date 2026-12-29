--!strict
-- Hadiah FFA dan layar akhir match, dipakai Controllers/FFAHud: "+XP" dan coins tiap kill, lalu MATCH OVER, peringkat, dan rincian hadiah.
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
local INTRO_TIME = 1.7 -- detik "MATCH OVER" sebelum rinciannya; kill terakhir juga sudah tercatat
local ROW_DELAY = 0.22 -- detik antar baris hadiah
local PAYOUT_TIMEOUT = 3 -- detik menunggu rincian dari server
local STANDINGS = 5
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

-- kit = bahan milik FFAHud, supaya gayanya sama dan tidak ditulis dua kali
return function(kit: any)
	local payout: any = nil -- rincian match ini dari server
	local finished: boolean? = nil -- nil = tidak sedang ikut match
	local run = 0 -- nomor layar hasil; yang lama berhenti saat match baru mulai

	-- ===== "+XP" setelah kill, di bawah nama korban =====
	local popupGui = kit.Gui("FFARewards", 3)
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
	local gui = kit.Gui("FFAResult", 4)
	gui.ScreenInsets = Enum.ScreenInsets.None
	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.Size = UDim2.fromScale(1, 1)
	shade.BorderSizePixel = 0
	shade.BackgroundColor3 = COLORS.Shade
	shade.BackgroundTransparency = 1
	shade.Parent = gui

	local intro, introScale = kit.Group("Intro", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.42), 1500, 210, gui)
	local introHeading = kit.Heading(intro, 1500, 40, 170, 104)

	local panel, panelScale = kit.Group("Panel", Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.175), 1500, 600, gui)
	local heading = kit.Heading(panel, 1500, 30, 110, 68)
	local RIGHT_X, RIGHT_WIDTH = 760, 740
	Interface.Label("Title", "STANDINGS", 14, 166, 400, 22, BOLD, COLORS.Bone, LEFT, panel)
	Interface.Label("Title", "KILLS", 560, 166, 122, 22, BOLD, COLORS.Bone, RIGHT, panel)
	Interface.Label("Title", "REWARDS", RIGHT_X + 14, 166, 300, 22, BOLD, COLORS.Bone, LEFT, panel)
	Interface.Label("Title", "XP", RIGHT_X + 380, 166, 170, 22, BOLD, COLORS.Bone, RIGHT, panel)
	Interface.Label("Title", "COINS", RIGHT_X + 570, 166, 146, 22, BOLD, COLORS.Bone, RIGHT, panel)
	local standings = {}
	for index = 1, STANDINGS do
		standings[index] = kit.Row(0, 198 + (index - 1) * 46, 700, panel)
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
		-- 1. Match berhenti
		local ranking = kit.Ranking()
		local top = ranking[1]
		local reached = top ~= nil and top.Kills >= Rules.FFA.KillsToWin
		panel.Visible, intro.Visible = false, true
		shade.BackgroundTransparency = 1
		tween(shade, 0.4, { BackgroundTransparency = 0.72 }) -- tipis, supaya hitungan mundur di bawahnya tetap terbaca
		gui.Enabled = true
		introScale.Scale = 1.5
		tween(introScale, 0.18, { Scale = 1 })
		kit.SetHeading(introHeading, if reached then `{top.Name} REACHED {top.Kills} KILLS` else "TIME'S UP", "MATCH OVER", COLORS.Amber)
		task.wait(INTRO_TIME)
		if run ~= id then
			return
		end

		-- 2. Peringkat akhir, dan rincian yang dikirim server
		local waitUntil = os.clock() + PAYOUT_TIMEOUT
		while not payout and run == id and os.clock() < waitUntil do
			task.wait()
		end
		if run ~= id then
			return
		end
		local earned = payout or { Groups = {}, Lines = {}, XP = 0, Coins = 0 }
		ranking = kit.Ranking()
		top = ranking[1]
		local place = kit.PlaceOf(ranking, player)
		local own = ranking[place] or { Kills = 0, Deaths = 0 }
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
			table.insert(rows, { if line.Group == "PLACE" then `{kit.Ordinal(place)} PLACE` else line.Name, line.XP, line.Coins })
		end
		local before = if earned.Total then earned.Total - earned.XP else nil -- total XP sebelum match
		local startLevel = if before then Levels.LevelOf(before) else 1

		local someone = top ~= nil and top.Kills > 0
		local won = someone and place == 1
		intro.Visible, panel.Visible = false, true
		kit.Pop(panelScale)
		for _, row in rewardRows do
			row.Frame.Visible = false
		end
		for index, row in standings do
			local shown = if index == STANDINGS and place > STANDINGS then place else index -- diri sendiri selalu tampil
			kit.SetRow(row, shown, ranking[shown])
		end
		totalXP.Text, totalCoins.Text = "+0 XP", "+0"
		if before then
			drawLevel(before, startLevel)
		else -- data pemain belum selesai dimuat; hadiahnya tetap masuk begitu selesai
			levelLabel.Text, levelText.Text = "LEVEL -", "DATA STILL LOADING"
			for _, part in levelParts do
				part.BackgroundTransparency = 1
			end
		end
		kit.SetHeading(
			heading,
			if not someone then "NOBODY SCORED" elseif won then `{own.Kills} KILLS` else `{top.Name} WINS WITH {top.Kills} KILLS`,
			if won then "VICTORY" elseif someone then `{kit.Ordinal(place)} PLACE` else "MATCH OVER",
			if won then COLORS.Amber elseif someone and place <= 3 then COLORS.Ally else COLORS.Enemy
		)

		-- 3. Hadiah masuk satu per satu, totalnya ikut naik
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

		-- 4. Bar level terisi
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

	-- Keluar dari arena
	function api.Leave()
		run += 1
		popupShown += 1
		payout, finished = nil, nil
		gui.Enabled, popupGui.Enabled = false, false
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
