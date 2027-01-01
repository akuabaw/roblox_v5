--!strict
-- Daftar menu Lobby di garasi (Skins, Shop, Crew, Daily, Invite; Quests hanya di layar sentuh), coins, dan menunya. Menu Shop
-- ada di Controllers.ShopMenu, menu Crew di Controllers.CrewMenu.
-- Isinya dibaca dari attribute pemain yang diisi ServerScriptService/PlayerData; klaim hadiah lewat remote Economy (Services/Economy).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

if workspace:GetAttribute("WeaponZone") == nil then
	return -- bukan Lobby
end

local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local Melee = require(ReplicatedStorage.Config.Melee)
local Nametag = require(ReplicatedStorage:WaitForChild("Nametag"))
local CoinPacks = require(ReplicatedStorage.Config:WaitForChild("CoinPacks"))
local Ranked = require(ReplicatedStorage.Config:WaitForChild("Ranked"))
local RankLogo = require(ReplicatedStorage:WaitForChild("RankLogo"))
local Rewards = require(ReplicatedStorage.Config.Rewards)
local Shop = require(ReplicatedStorage.Config:WaitForChild("Shop"))
local Weapons = require(ReplicatedStorage.Config.Weapons)
local Combat = require(ReplicatedStorage.Simulation.Combat)
local Vehicle = require(ReplicatedStorage.Simulation.Vehicle)

local COLORS, HEAVY, BOLD = Interface.Colors, Interface.Heavy, Interface.Bold
local LEFT, CENTER, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

local player = Players.LocalPlayer

local function makeGui(name: string, order: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.DisplayOrder = order
	return gui
end

local gui = makeGui("LobbyPanels", 1)

-- Kanan atas: coins
local wallet = Instance.new("Frame")
wallet.Name = "Wallet"
wallet.AnchorPoint = Vector2.new(1, 0)
wallet.Position = UDim2.new(1, -24, 0, 12)
wallet.Size = UDim2.fromOffset(234, 56)
wallet.BackgroundTransparency = 1
wallet.Parent = gui
Interface.Fit(wallet, 1920 / Interface.LobbyScale, 1080 / Interface.LobbyScale, 0.5)
Interface.Plate("Frame", "Plate", 0, 0, 170, 56, COLORS.Ink, 0.08, wallet)
local coin = Instance.new("Frame")
coin.Name = "Coin"
coin.Position = UDim2.fromOffset(30, 17)
coin.Size = UDim2.fromOffset(22, 22)
coin.BackgroundColor3 = COLORS.Amber
coin.BorderSizePixel = 0
Instance.new("UICorner", coin).CornerRadius = UDim.new(0.5, 0)
coin.Parent = wallet
local topUpButton = Interface.Plate("TextButton", "TopUp", 162, 0, 72, 56, COLORS.Amber, 0, wallet) :: TextButton
Interface.Label("Plus", "+", 0, 5, 72, 44, HEAVY, COLORS.Ink, CENTER, topUpButton)
local coins = Interface.Label("Coins", "", 56, 12, 90, 32, HEAVY, COLORS.Bone, RIGHT, wallet)
local function updateCoins()
	coins.Text = tostring(player:GetAttribute("Coins") or "...") -- data belum selesai dimuat
end
player:GetAttributeChangedSignal("Coins"):Connect(updateCoins)
updateCoins()

-- Kiri tengah: satu daftar menu, ikon dan teks. Di layar sentuh jadi deretan ikon di kanan atas
local ROW_WIDTH, ROW_HEIGHT, ROW_STEP, ICON_STEP = 302, 56, 64, 74
local nav = Instance.new("Frame")
nav.Name = "Nav"
nav.BackgroundTransparency = 1
nav.Parent = gui
Interface.Fit(nav, 1920 / Interface.LobbyScale, 1080 / Interface.LobbyScale, if UserInputService.TouchEnabled then 0.8 else 0.5) -- di HP minimumnya lebih besar, supaya tombolnya tetap sekitar 45 piksel

type Row = { Button: TextButton, Wide: Frame, Hint: TextLabel, TouchOnly: boolean? }
local rows: { Row } = {}

-- Bentuk ikon: x, y, lebar, tinggi, sudut, "line" = garis tepi saja, "cut" = lubang
local ICONS: { [string]: { { any } } } = {
	Shop = { { 11, 2, 14, 14, 7, "line" }, { 4, 11, 28, 20, 3 } },
	Crew = { { 6, 2, 24, 17, 3 }, { 9, 17, 18, 8, 3 }, { 13, 24, 10, 7, 3 }, { 15, 8, 6, 12, 1, "cut" }, { 12, 11, 12, 6, 1, "cut" } },
	Quests = { { 3, 3, 7, 7, 1 }, { 14, 4, 20, 5, 1 }, { 3, 14, 7, 7, 1 }, { 14, 15, 20, 5, 1 }, { 3, 25, 7, 7, 1 }, { 14, 26, 20, 5, 1 } },
	Daily = { { 9, 2, 8, 7, 4, "line" }, { 19, 2, 8, 7, 4, "line" }, { 3, 10, 30, 7, 1 }, { 5, 18, 26, 14, 1 }, { 16, 10, 4, 22, 0, "cut" } },
	Invite = { { 7, 2, 12, 12, 6 }, { 2, 17, 22, 14, 7 }, { 29, 7, 3, 13, 0 }, { 24, 12, 13, 3, 0 } },
}

local function makeRow(name: string, text: string, hint: string): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	button.Parent = nav
	local wide = Interface.Plate("Frame", "Wide", 62, 0, 240, ROW_HEIGHT, COLORS.Ink, 0.08, button)
	local title = Interface.Label("Title", text, 26, 14, 150, 28, HEAVY, COLORS.Bone, LEFT, wide)
	local hintLabel = Interface.Label("Hint", hint, 120, 17, 98, 22, BOLD, COLORS.Bone, RIGHT, wide)
	hintLabel.TextTransparency = 0.45
	local square = Interface.Plate("Frame", "Icon", 0, 0, 74, ROW_HEIGHT, COLORS.Ink, 0.05, button)
	local gun: ViewportFrame? = nil
	local shapes: { { Object: Frame, Stroke: UIStroke?, Cut: boolean } } = {}
	if ICONS[name] then
		for _, shape in ICONS[name] do
			local part = Instance.new("Frame")
			part.Position = UDim2.fromOffset(19 + shape[1], 11 + shape[2])
			part.Size = UDim2.fromOffset(shape[3], shape[4])
			part.BorderSizePixel = 0
			Instance.new("UICorner", part).CornerRadius = UDim.new(0, shape[5])
			local stroke: UIStroke? = nil
			if shape[6] == "line" then
				part.BackgroundTransparency = 1
				stroke = Instance.new("UIStroke", part)
				;(stroke :: UIStroke).Thickness = 3
			end
			part.Parent = square
			table.insert(shapes, { Object = part, Stroke = stroke, Cut = shape[6] == "cut" })
		end
	else
		gun = Interface.Silhouette(ReplicatedStorage.WeaponModels:WaitForChild("Viper") :: Model, 16, 12, 42, 32, COLORS.Bone, square)
	end

	local function show(active: boolean)
		local plate = if active then COLORS.Amber else COLORS.Ink
		local mark = if active then COLORS.Ink else COLORS.Bone
		square.BackgroundColor3 = plate
		wide.BackgroundColor3 = if active then COLORS.Bone else COLORS.Ink
		wide.BackgroundTransparency = if active then 0 else 0.08
		title.TextColor3 = mark
		hintLabel.TextColor3 = mark
		if gun then
			gun.ImageColor3 = mark
		end
		for _, shape in shapes do
			local color = if shape.Cut then plate else mark
			shape.Object.BackgroundColor3 = color
			if shape.Stroke then
				shape.Stroke.Color = color
			end
		end
	end
	show(false)
	Interface.OnState(button, function(state)
		show(state == Enum.GuiState.Hover or state == Enum.GuiState.Press)
	end)
	table.insert(rows, { Button = button, Wide = wide, Hint = hintLabel })
	return button
end

local skinsButton = makeRow("Skins", "SKINS", "L")
makeRow("Shop", "SHOP", "B")
makeRow("Crew", "CREW", "G")
local dailyButton = makeRow("Daily", "DAILY", "K")
local questButton = makeRow("Quests", "QUESTS", "J")
rows[#rows].TouchOnly = true -- di PC sudah ada kartu quest di kiri bawah
local invite = makeRow("Invite", "INVITE", "")
local inviteHint = rows[#rows].Hint

local function updateCount()
	inviteHint.Text = `{#Players:GetPlayers()} HERE`
end
Players.PlayerAdded:Connect(updateCount)
Players.PlayerRemoving:Connect(function()
	task.defer(updateCount)
end)
updateCount()

local function layoutNav(touch: boolean)
	nav.AnchorPoint = if touch then Vector2.new(1, 0) else Vector2.new(0, 0.5)
	nav.Position = if touch then UDim2.new(1, -16, 0, 52) else UDim2.new(0, 24, 0.5, 0)
	local count = 0
	for _, row in rows do
		row.Button.Visible = touch or not row.TouchOnly
		if row.Button.Visible then
			row.Wide.Visible = not touch
			row.Button.Position = if touch then UDim2.fromOffset(count * ICON_STEP, 0) else UDim2.fromOffset(0, count * ROW_STEP)
			row.Button.Size = UDim2.fromOffset(if touch then 74 else ROW_WIDTH, ROW_HEIGHT)
			count += 1
		end
	end
	nav.Size = if touch then UDim2.fromOffset(count * ICON_STEP, ROW_HEIGHT) else UDim2.fromOffset(ROW_WIDTH, count * ROW_STEP)
end

invite.Activated:Connect(function()
	local ok, allowed = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
	if ok and allowed then
		pcall(SocialService.PromptGameInvite, SocialService, player)
	else
		inviteHint.Text = "NOT NOW"
		task.wait(1.5)
		updateCount()
	end
end)

-- Menu
local menus = makeGui("LobbyMenus", 11)
menus.ScreenInsets = Enum.ScreenInsets.None

local function setOpen(panel: Frame, open: boolean)
	if open and (player:GetAttribute("MenuOpen") or player:GetAttribute("InRange")) then
		return -- menu lain sedang terbuka, atau pemain di shooting range
	end
	panel.Visible = open
	player:SetAttribute("MenuOpen", open)
end

local function makeMenu(name: string, title: string, key: Enum.KeyCode, button: TextButton): Frame
	local panel = Instance.new("Frame")
	panel.Name = name
	panel.Size = UDim2.fromScale(1, 1)
	panel.BackgroundColor3 = COLORS.Shade
	panel.BackgroundTransparency = 0.12
	panel.BorderSizePixel = 0
	panel.Active = true
	panel.Visible = false
	panel.Parent = menus
	local content = Instance.new("Frame")
	content.Name = "Content"
	content.AnchorPoint = Vector2.new(0.5, 0.5)
	content.Position = UDim2.fromScale(0.5, 0.5)
	content.Size = UDim2.fromOffset(1490, 860)
	content.BackgroundTransparency = 1
	content.Parent = panel
	Interface.Fit(content, 1600, 940, 0.3)
	Interface.Plate("Frame", "Accent1", 40, 16, 40, 88, COLORS.Amber, 0, content)
	Interface.Plate("Frame", "Accent2", 64, 16, 56, 88, COLORS.Amber, 0, content)
	Interface.Label("Title", title, 136, 8, 1000, 104, HEAVY, COLORS.Bone, LEFT, content)
	local close = Interface.Plate("TextButton", "Close", 1200, 776, 270, 68, COLORS.Ink, 0.1, content) :: TextButton
	Interface.Label("Title", "CLOSE", 0, 15, 270, 38, HEAVY, COLORS.Bone, CENTER, close)
	close.Activated:Connect(function()
		setOpen(panel, false)
	end)
	button.Activated:Connect(function()
		setOpen(panel, true)
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if input.KeyCode == key and not processed then
			setOpen(panel, not panel.Visible)
		end
	end)
	return content
end

local economy = ReplicatedStorage.Remotes:WaitForChild("Economy") :: RemoteEvent

-- Daily Reward
local dailyMenu = makeMenu("DailyMenu", "DAILY REWARD", Enum.KeyCode.K, dailyButton)
local days: { { Plate: Frame, Day: TextLabel, Coins: TextLabel } } = {}
for index, reward in Rewards.Daily do
	local row = if index <= 4 then 0 else 1
	local column = if row == 0 then index - 1 else index - 5
	local width = if index == 7 then 749 else 398 -- hari terakhir paling besar
	local plate = Interface.Plate("Frame", "Day" .. index, column * 351, 150 + row * 242, width, 230, COLORS.Ink, 0.15, dailyMenu)
	local day = Interface.Label("Day", `DAY {index}`, 0, 48, width, 34, BOLD, COLORS.Bone, CENTER, plate)
	local coins = Interface.Label("Coins", if reward.Skin then `{reward.Coins} + SKIN` else tostring(reward.Coins), 0, 92, width, 84, HEAVY, COLORS.Amber, CENTER, plate)
	days[index] = { Plate = plate, Day = day, Coins = coins }
end
local claim = Interface.Plate("TextButton", "Claim", 0, 660, 380, 88, COLORS.Amber, 0, dailyMenu) :: TextButton
local claimTitle = Interface.Label("Title", "CLAIM", 0, 18, 380, 52, HEAVY, COLORS.Ink, CENTER, claim)
claim.Activated:Connect(function()
	economy:FireServer("Daily")
end)

local saved = player:WaitForChild("Progress") -- quest dan daily, diisi ServerScriptService/PlayerData
local function updateDaily()
	local today, claimed = saved:GetAttribute("DailyDay"), saved:GetAttribute("DailyClaimed") == true
	for index, entry in days do
		local current = index == today and not claimed
		local passed = today ~= nil and index <= today and not current
		entry.Plate.BackgroundColor3 = if current then COLORS.Amber else COLORS.Ink
		entry.Plate.BackgroundTransparency = if current then 0 elseif passed then 0.6 else 0.15
		entry.Day.TextColor3 = if current then COLORS.Ink else COLORS.Bone
		entry.Coins.TextColor3 = if current then COLORS.Ink else COLORS.Amber
	end
	local ready = today ~= nil and not claimed
	claimTitle.Text = if ready then "CLAIM" elseif claimed then "CLAIMED" else "LOADING"
	claimTitle.TextColor3 = if ready then COLORS.Ink else COLORS.Bone
	claim.BackgroundColor3 = if ready then COLORS.Amber else COLORS.Ink
end
for _, name in { "DailyDay", "DailyClaimed" } do
	saved:GetAttributeChangedSignal(name):Connect(updateDaily)
end
updateDaily()

-- Quests: harian dulu, lalu mingguan
local questMenu = makeMenu("QuestMenu", "QUESTS", Enum.KeyCode.J, questButton)
local ids = {}
for id in Rewards.Quests do
	table.insert(ids, id)
end
table.sort(ids, function(a, b)
	local first, second = Rewards.Quests[a], Rewards.Quests[b]
	if first.Period ~= second.Period then
		return first.Period == "Daily"
	end
	return first.Coins < second.Coins
end)
for index, id in ids do
	local quest = Rewards.Quests[id]
	local plate = Interface.Plate("Frame", id, 0, 150 + (index - 1) * 104, 1470, 94, COLORS.Ink, 0.15, questMenu)
	Interface.Label("Title", string.upper(quest.DisplayName), 46, 14, 600, 36, HEAVY, COLORS.Bone, LEFT, plate)
	Interface.Label("Period", string.upper(quest.Period), 38, 58, 300, 22, BOLD, COLORS.Amber, LEFT, plate)
	local count = Interface.Label("Count", "", 1090, 28, 130, 38, HEAVY, COLORS.Bone, RIGHT, plate)
	local reward = Interface.Label("Coins", "", 1240, 28, 180, 38, HEAVY, COLORS.Amber, RIGHT, plate)
	local take = Interface.Plate("TextButton", "Claim", 1236, 14, 206, 66, COLORS.Amber, 0, plate) :: TextButton
	take.ZIndex = 2
	Interface.Label("Title", `CLAIM {quest.Coins}`, 0, 18, 206, 30, HEAVY, COLORS.Ink, CENTER, take)
	take.Activated:Connect(function()
		economy:FireServer("Quest", id)
	end)
	local parts: { Frame } = {}
	for part = 1, 10 do
		parts[part] = Interface.Plate("Frame", "Part", 660 + (part - 1) * 43, 36, 43, 22, COLORS.Bone, 0.85, plate)
	end
	local attribute = "Quest_" .. id
	local function update()
		local progress = math.min(saved:GetAttribute(attribute) or 0, quest.Target)
		local claimed = saved:GetAttribute("QuestClaimed_" .. id) == true
		take.Visible = progress >= quest.Target and not claimed
		reward.Visible = not take.Visible
		reward.Text = if claimed then "CLAIMED" else `+{quest.Coins}`
		count.Text = `{progress}/{quest.Target}`
		for part, segment in parts do
			local filled = part <= progress / quest.Target * #parts
			segment.BackgroundColor3 = if filled then COLORS.Amber else COLORS.Bone
			segment.BackgroundTransparency = if filled then 0 else 0.85
		end
	end
	saved:GetAttributeChangedSignal(attribute):Connect(update)
	saved:GetAttributeChangedSignal("QuestClaimed_" .. id):Connect(update)
	update()
end

-- Get Coins: tampilan saja, lihat syarat penjualan di Config.CoinPacks
local ROBUX = utf8.char(0xE002) -- lambang Robux di font Roblox
local topUpMenu = makeMenu("TopUpMenu", "GET COINS", Enum.KeyCode.U, topUpButton)
local openTopUp = Instance.new("BindableEvent") -- dipakai Controllers.ShopMenu
openTopUp.Name = "OpenTopUp"
openTopUp.Parent = gui
openTopUp.Event:Connect(function()
	setOpen(topUpMenu.Parent :: Frame, true)
end)

local function commas(value: number): string
	local text = tostring(value)
	while true do
		local replaced, count = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
		text = replaced
		if count == 0 then
			return text
		end
	end
end

-- Tumpukan coins, makin besar paketnya makin tinggi
local function makePile(base: number, centerX: number, bottomY: number, parent: Instance)
	for row = 0, base - 1 do
		local amount = base - row
		for index = 1, amount do
			local piece = Instance.new("Frame")
			piece.Name = "Coin"
			piece.AnchorPoint = Vector2.new(0.5, 1)
			piece.Position = UDim2.fromOffset(centerX + (index - (amount + 1) / 2) * 27, bottomY - row * 21)
			piece.Size = UDim2.fromOffset(32, 32)
			piece.BackgroundColor3 = COLORS.Amber
			piece.BorderSizePixel = 0
			Instance.new("UICorner", piece).CornerRadius = UDim.new(0.5, 0)
			local edge = Instance.new("UIStroke")
			edge.Color = Color3.fromRGB(150, 98, 18)
			edge.Thickness = 3
			edge.Parent = piece
			piece.Parent = parent
		end
	end
end

local bestRate = 0
for _, pack in CoinPacks do
	bestRate = math.max(bestRate, pack.Coins / pack.Robux)
end
local baseRate = CoinPacks[1].Coins / CoinPacks[1].Robux
for index, pack in CoinPacks do
	local plate = Interface.Plate("Frame", "Pack" .. index, (index - 1) % 3 * 470, 140 + (index - 1) // 3 * 300, 532, 290, COLORS.Ink, 0.1, topUpMenu)
	makePile(index, 172, 188, plate)
	Interface.Label("Coins", commas(pack.Coins), 250, 66, 240, 68, HEAVY, COLORS.Bone, CENTER, plate)
	local bonus = math.floor((pack.Coins / pack.Robux / baseRate - 1) * 100 + 0.5)
	Interface.Label("Bonus", if bonus > 0 then `+{bonus}% BONUS` else "COINS", 236, 142, 240, 26, BOLD, if bonus > 0 then COLORS.Amber else COLORS.Bone, CENTER, plate)
	if pack.Coins / pack.Robux == bestRate then
		local tag = Interface.Plate("Frame", "Best", 330, 0, 190, 40, COLORS.Enemy, 0, plate)
		Interface.Label("Text", "BEST VALUE", 0, 9, 190, 22, HEAVY, COLORS.Ink, CENTER, tag)
	end
	local buy = Interface.Plate("TextButton", "Buy", 16, 212, 444, 62, COLORS.Amber, 0, plate) :: TextButton
	local price = `{ROBUX} {commas(pack.Robux)}`
	local priceLabel = Interface.Label("Price", price, 0, 13, 444, 36, HEAVY, COLORS.Ink, CENTER, buy)
	buy.Activated:Connect(function()
		priceLabel.Text = "COMING SOON" -- belum ada Developer Product dan sistem data
		task.wait(1.5)
		priceLabel.Text = price
	end)
end

-- Profile: milik sendiri dari kartu pemain, atau milik pemain lain yang badannya diklik (Controllers.Nametag)
local profileButton = player:WaitForChild("PlayerGui"):WaitForChild("LobbyHUD"):WaitForChild("PlayerCard"):WaitForChild("Profile") :: TextButton
local profileMenu = makeMenu("ProfileMenu", "PROFILE", Enum.KeyCode.I, profileButton)
local who = Interface.Plate("Frame", "Who", 0, 150, 587, 590, COLORS.Ink, 0.1, profileMenu)
local picture = Instance.new("ImageLabel")
picture.Name = "Picture"
picture.BackgroundTransparency = 1
picture.Position = UDim2.fromOffset(120, 20)
picture.Size = UDim2.fromOffset(360, 360)
picture.Parent = who
local whoName = Interface.Label("PlayerName", "", 32, 394, 460, 48, HEAVY, COLORS.Bone, CENTER, who)
whoName.TextTruncate = Enum.TextTruncate.AtEnd
local whoLevel = Interface.Label("Level", "", 24, 450, 460, 28, BOLD, COLORS.Amber, CENTER, who)
Interface.Label("CrewTitle", "CREW", 12, 496, 460, 20, BOLD, COLORS.Bone, CENTER, who)
local whoCrew = Interface.Label("Crew", "", 6, 522, 460, 34, HEAVY, COLORS.Bone, CENTER, who)
local crewRemote = ReplicatedStorage.Remotes:WaitForChild("Crew") :: RemoteEvent
local addFriend = Interface.Plate("TextButton", "AddFriend", 0, 776, 360, 68, COLORS.Ally, 0, profileMenu) :: TextButton
local addFriendTitle = Interface.Label("Title", "", 0, 15, 360, 38, HEAVY, COLORS.Ink, CENTER, addFriend)
local inviteCrew = Interface.Plate("TextButton", "InviteCrew", 356, 776, 460, 68, COLORS.Amber, 0, profileMenu) :: TextButton
local inviteCrewTitle = Interface.Label("Title", "", 0, 15, 460, 38, HEAVY, COLORS.Ink, CENTER, inviteCrew)
local statLabels: { [string]: TextLabel } = {}
local rankPlate = Interface.Plate("Frame", "Rank", 540, 150, 941, 230, COLORS.Ink, 0.1, profileMenu)
local _, setProfileRank = RankLogo.New(66, 12, 206, rankPlate, true)
local rankTag = Interface.Label("Tag", "", 316, 26, 340, 24, BOLD, COLORS.Bone, LEFT, rankPlate)
local rankTitle = Interface.Label("Title", "", 306, 58, 380, 62, HEAVY, COLORS.Bone, LEFT, rankPlate)
rankTitle.TextScaled = true -- "PLACEMENT 3/5" lebih panjang dari nama tier
local rankDetail = Interface.Label("Detail", "", 288, 132, 340, 24, BOLD, COLORS.Bone, LEFT, rankPlate)
local rankParts: { Frame } = {}
for index = 1, 10 do
	rankParts[index] = Interface.Plate("Frame", "Progress", 276 + (index - 1) * 32, 172, 34, 16, COLORS.Bone, 0.8, rankPlate)
end
for index, name in { "WINS", "K/D" } do
	Interface.Label("Title", name, 640 + (index - 1) * 132, 66, 140, 24, BOLD, COLORS.Bone, CENTER, rankPlate)
	statLabels["RANKED " .. name] = Interface.Label("Value", "", 626 + (index - 1) * 132, 98, 140, 56, HEAVY, COLORS.Amber, CENTER, rankPlate)
end
for index, name in { "KILLS", "WINS", "K/D" } do
	local plate = Interface.Plate("Frame", name, 504 + (index - 1) * 298, 390, 320, 130, COLORS.Ink, 0.1, profileMenu)
	Interface.Label("Title", "CASUAL " .. name, 0, 20, 330, 22, BOLD, COLORS.Bone, CENTER, plate)
	statLabels[name] = Interface.Label("Value", "", 0, 50, 318, 62, HEAVY, COLORS.Amber, CENTER, plate)
end
local favorite = Interface.Plate("Frame", "Favorite", 449, 530, 936, 210, COLORS.Ink, 0.1, profileMenu)
Interface.Label("Tag", "FAVORITE WEAPON", 74, 28, 330, 24, BOLD, COLORS.Bone, LEFT, favorite)
local favoriteName = Interface.Label("WeaponName", "", 64, 62, 340, 56, HEAVY, COLORS.Bone, LEFT, favorite)
local favoriteDetail = Interface.Label("Detail", "", 36, 158, 400, 24, BOLD, COLORS.Bone, LEFT, favorite)
local favoriteView: ViewportFrame? = nil
local shown = player -- pemilik profil yang sedang tampil
local function updateProfile()
	local kills, deaths = shown:GetAttribute("Kills") or 0, shown:GetAttribute("Deaths") or 0
	picture.Image = `rbxthumb://type=Avatar&id={shown.UserId}&w=420&h=420`
	whoName.Text = string.upper(shown.DisplayName)
	whoLevel.Text = `LEVEL {shown:GetAttribute("Level") or 1}`
	local crew = shown:GetAttribute("CrewName")
	whoCrew.Text = if crew then Nametag.Tagged(crew, shown) else "NONE"
	whoCrew.TextColor3 = Nametag.ColorOf(shown)
	whoCrew.TextTransparency = if crew then 0 else 0.5
	local role = player:GetAttribute("CrewRole")
	inviteCrew.Visible = shown ~= player and shown:GetAttribute("CrewId") == "" and (role == "Leader" or role == "Officer")
	inviteCrewTitle.Text = "INVITE TO CREW"
	statLabels.KILLS.Text = tostring(kills)
	statLabels.WINS.Text = tostring(shown:GetAttribute("Wins") or 0)
	statLabels["K/D"].Text = string.format("%.2f", kills / math.max(deaths, 1))
	local rating = shown:GetAttribute("Rank") :: number?
	setProfileRank(rating)
	rankTag.Text = `RANKED SEASON {Ranked.SeasonOf(os.time())}`
	rankTitle.Text, rankTitle.TextColor3 = RankLogo.Describe(shown)
	rankDetail.Text = if rating then `{rating} RATING` else `PLAY {Ranked.Placement - (shown:GetAttribute("RankPlayed") or 0)} RANKED MATCHES TO GET A RANK`
	for index, part in rankParts do
		part.Visible = rating ~= nil
		part.BackgroundColor3 = rankTitle.TextColor3
		part.BackgroundTransparency = if rating and index <= Ranked.Progress(rating) * #rankParts then 0 else 0.8
	end
	statLabels["RANKED WINS"].Text = tostring(shown:GetAttribute("RankWins") or 0)
	statLabels["RANKED K/D"].Text = string.format("%.2f", (shown:GetAttribute("RankKills") or 0) / math.max(shown:GetAttribute("RankDeaths") or 0, 1))
	if favoriteView then
		favoriteView:Destroy()
		favoriteView = nil
	end
	local name = shown:GetAttribute("FavoriteWeapon")
	local config = if name then Weapons[name] or Melee[name] else nil
	favoriteName.Text = if config then string.upper(config.DisplayName) else "NOT YET"
	favoriteDetail.Text = if config then `{shown:GetAttribute("FavoriteWeaponKills") or 0} KILLS WITH IT` elseif shown == player then "PLAY A MATCH TO FIND OUT" else "NO KILLS YET"
	favoriteView = Interface.Silhouette(ReplicatedStorage.WeaponModels:WaitForChild(if config then name else "Bastion") :: Model, 390, 30, 470, 150, COLORS.Amber, favorite)
	if not config then
		(favoriteView :: ViewportFrame).ImageColor3 = COLORS.Bone
		;(favoriteView :: ViewportFrame).ImageTransparency = 0.85
	end
end
-- Tombol Add Friend: tampil di profil pemain lain, setelah Roblox menjawab apakah sudah berteman
local function updateFriend()
	local owner = shown
	addFriend.Visible = false
	if owner == player then
		return
	end
	local ok, friend = pcall(player.IsFriendsWithAsync, player, owner.UserId)
	if shown ~= owner then
		return -- profil lain sudah dibuka selama menunggu
	end
	local already = ok and friend
	addFriend.Visible = true
	addFriend.Active = not already
	addFriend:SetAttribute("NoHover", already)
	addFriend.BackgroundColor3 = if already then COLORS.Ink else COLORS.Ally
	addFriendTitle.TextColor3 = if already then COLORS.Ally else COLORS.Ink
	addFriendTitle.Text = if already then "FRIENDS" else "ADD FRIEND"
end
addFriend.Activated:Connect(function()
	if addFriendTitle.Text ~= "ADD FRIEND" then
		return
	end
	-- Jendela konfirmasi milik Roblox; permintaannya baru terkirim setelah pemain menekan tombol di sana
	if not pcall(StarterGui.SetCore, StarterGui, "PromptSendFriendRequest", shown) then
		addFriendTitle.Text = "NOT AVAILABLE"
		task.wait(1.5)
		updateFriend()
	end
end)

local profileChanges: { RBXScriptConnection } = {}
local function showProfile(owner: Player)
	shown = owner
	;(profileMenu.Parent :: Frame):SetAttribute("Owner", owner.UserId) -- dibaca Controllers.MatchHistory
	for _, connection in profileChanges do
		connection:Disconnect()
	end
	table.clear(profileChanges)
	for _, name in { "Level", "Kills", "Deaths", "Wins", "FavoriteWeapon", "FavoriteWeaponKills", "CrewId", "CrewName", "CrewTag", "Rank", "RankPlayed", "RankWins", "RankKills", "RankDeaths" } do
		table.insert(profileChanges, owner:GetAttributeChangedSignal(name):Connect(updateProfile))
	end
	updateProfile()
	task.spawn(updateFriend)
end
showProfile(player)
inviteCrew.Activated:Connect(function()
	if inviteCrewTitle.Text == "INVITE TO CREW" then
		crewRemote:FireServer("Invite", shown) -- syaratnya diperiksa server; alasannya tampil kalau ditolak
		inviteCrewTitle.Text = "SENT"
		task.wait(3)
		inviteCrewTitle.Text = "INVITE TO CREW"
	end
end)
local profilePanel = profileMenu.Parent :: Frame
player:GetAttributeChangedSignal("ViewProfile"):Connect(function()
	local owner = Players:GetPlayerByUserId(player:GetAttribute("ViewProfile") or 0)
	player:SetAttribute("ViewProfile", nil)
	if owner and not player:GetAttribute("MenuOpen") then
		showProfile(owner)
		setOpen(profilePanel, true)
	end
end)
-- Tombol I dan kartu pemain selalu membuka profil sendiri
profilePanel:GetPropertyChangedSignal("Visible"):Connect(function()
	if not profilePanel.Visible and shown ~= player then
		showProfile(player)
	end
end)

-- Kartu sorotan: isi berganti sendiri, berhenti saat disorot, diklik untuk membuka menunya
local openShop = Instance.new("BindableEvent") -- didengar Controllers.ShopMenu
openShop.Name = "OpenShop"
openShop.Parent = gui

-- Skins: semua senjata dan mobil di Config/Shop, dan skin miliknya yang bisa dipasang. Membeli tetap di menu Shop
do
	type SkinCard = { Id: string?, Name: string, Color: Color3, Button: TextButton, Title: TextLabel, Status: TextLabel }
	type Target = {
		Name: string, Source: Model, Car: boolean, Folder: Instance, Row: ScrollingFrame, Empty: TextLabel, Cards: { SkinCard }, Current: SkinCard,
		Accent: Frame, Skin: TextLabel, View: ViewportFrame,
	}
	local CARD_WIDTH, CARD_HEIGHT, CARD_STEP, MARGIN = 240, 160, 212, 8 -- MARGIN: ruang untuk kartu yang membesar saat disorot
	local menu = makeMenu("SkinsMenu", "SKINS", Enum.KeyCode.L, skinsButton)
	local preview = Interface.Plate("Frame", "Preview", 390, 150, 1090, 400, Color3.fromRGB(92, 88, 104), 0.15, menu) -- terang, karena senjatanya gelap
	local previewName = Interface.Label("ItemName", "", 122, 24, 600, 60, HEAVY, COLORS.Bone, LEFT, preview)
	local previewSkin = Interface.Label("SkinName", "", 108, 88, 600, 30, HEAVY, COLORS.Bone, LEFT, preview)
	local previewView: ViewportFrame? = nil
	local selected: Target? = nil
	local lockedUntil = 0 -- menunggu jawaban server; tanpa ini klik kedua melepas skin yang baru dipasang

	local function refresh(target: Target)
		local count = 0
		target.Current = target.Cards[1]
		for _, card in target.Cards do
			local state = if card.Id then target.Folder:GetAttribute(card.Id) else "Owned" -- nil = belum punya
			card.Button.Visible = state ~= nil
			if state then
				card.Button.Position = UDim2.fromOffset(MARGIN + CARD_WIDTH / 2 + count * CARD_STEP, MARGIN + CARD_HEIGHT / 2)
				count += 1
			end
			if state == "Equipped" then
				target.Current = card
			end
		end
		for _, card in target.Cards do
			local equipped = card == target.Current
			card.Button.BackgroundColor3 = if equipped then card.Color else COLORS.Ink
			card.Title.TextColor3 = if equipped then COLORS.Ink else card.Color
			card.Status.TextColor3 = if equipped then COLORS.Ink else COLORS.Bone
			card.Status.Text = if equipped then "EQUIPPED" else "EQUIP"
		end
		target.Row.CanvasSize = UDim2.fromOffset(MARGIN * 2 + CARD_WIDTH + (count - 1) * CARD_STEP, 0)
		target.Empty.Visible = count == 1
		target.Skin.Text, target.Skin.TextColor3, target.View.ImageColor3 = target.Current.Name, target.Current.Color, target.Current.Color
		if target ~= selected then
			return
		end
		previewName.Text, previewSkin.Text, previewSkin.TextColor3 = string.upper(target.Name), target.Current.Name, target.Current.Color
		if previewView then
			previewView:Destroy()
		end
		local copy = target.Source:Clone()
		if target.Current.Id then
			(if target.Car then Vehicle.Paint else Combat.PaintWeapon)(copy, target.Current.Color)
		end
		previewView = Interface.View(copy, 150, 130, 790, 240, preview)
	end

	local function choose(target: Target)
		local old = selected
		selected = target
		if old then
			old.Accent.Visible, old.Row.Visible = false, false
		end
		target.Accent.Visible, target.Row.Visible = true, true
		refresh(target)
	end

	local function addCard(target: Target, id: string?, name: string, color: Color3)
		local button = Interface.Plate("TextButton", id or "Default", 0, 0, CARD_WIDTH, CARD_HEIGHT, COLORS.Ink, 0.15, target.Row) :: TextButton
		local card: SkinCard = {
			Id = id, Name = name, Color = color, Button = button,
			Title = Interface.Label("SkinName", name, 46, 24, 180, 34, HEAVY, color, LEFT, button),
			Status = Interface.Label("Status", "", 28, 110, 180, 24, BOLD, COLORS.Bone, LEFT, button),
		}
		table.insert(target.Cards, card)
		button.Activated:Connect(function()
			if card ~= target.Current and os.clock() >= lockedUntil then
				lockedUntil = os.clock() + 1
				economy:FireServer("Skin", card.Id or target.Current.Id) -- skin yang sedang terpasang dikirim lagi = dilepas
			end
		end)
	end

	local tabs: { { Button: TextButton, Label: TextLabel, Page: Frame, First: Target } } = {}
	local function showTab(index: number)
		for position, tab in tabs do
			local active = position == index
			tab.Page.Visible = active
			tab.Button.BackgroundColor3 = if active then COLORS.Amber else COLORS.Ink
			tab.Button.BackgroundTransparency = if active then 0 else 0.15
			tab.Label.TextColor3 = if active then COLORS.Ink else COLORS.Bone
		end
		choose(tabs[index].First)
	end

	local folders = player:WaitForChild("Skins") -- diisi PlayerData bersamaan dengan Progress
	for index, category in Shop do
		local tab = Interface.Plate("TextButton", category.DisplayName, 440 + (index - 1) * 208, 30, 220, 62, COLORS.Ink, 0.15, menu) :: TextButton
		local page = Instance.new("Frame")
		page.Name = category.DisplayName .. "Page"
		page.Position = UDim2.fromOffset(0, 150)
		page.Size = UDim2.fromOffset(400, 620)
		page.BackgroundTransparency = 1
		page.Parent = menu
		local found: { [string]: Target } = {}
		local count = 0
		for _, item in category.Items do
			local target = found[item.Weapon]
			if not target then
				local source = ReplicatedStorage:WaitForChild(category.Models):WaitForChild(item.Weapon) :: Model
				local button = Interface.Plate("TextButton", item.Weapon, 0, count * 156, 400, 146, COLORS.Ink, 0.15, page) :: TextButton
				local row = Instance.new("ScrollingFrame")
				row.Name = item.Weapon .. "Skins"
				row.Position = UDim2.fromOffset(390 - MARGIN, 572 - MARGIN)
				row.Size = UDim2.fromOffset(1090 + MARGIN * 2, CARD_HEIGHT + MARGIN * 3)
				row.BackgroundTransparency = 1
				row.BorderSizePixel = 0
				row.ScrollingDirection = Enum.ScrollingDirection.X
				row.ScrollBarThickness = 6
				row.ScrollBarImageColor3 = COLORS.Bone
				row.Visible = false
				row.Parent = menu
				local accent = Interface.Plate("Frame", "Accent", 0, 0, 50, 146, COLORS.Amber, 0, button) :: Frame
				accent.Visible = false
				target = {
					Name = item.Weapon, Source = source, Car = category.Models == "VehicleModels", Folder = folders:WaitForChild(item.Weapon), Row = row,
					Empty = Interface.Label("Empty", "NO SKINS OWNED YET. GET ONE IN THE SHOP", 280, MARGIN + 67, 760, 26, BOLD, COLORS.Bone, LEFT, row),
					Cards = {}, Current = nil :: any, Accent = accent,
					Skin = Interface.Label("SkinName", "", 60, 52, 280, 22, BOLD, COLORS.Bone, LEFT, button),
					View = Interface.Silhouette(source, 88, 78, 250, 58, COLORS.Bone, button),
				}
				Interface.Label("ItemName", string.upper(item.Weapon), 68, 14, 280, 34, HEAVY, COLORS.Bone, LEFT, button)
				found[item.Weapon] = target
				count += 1
				addCard(target, nil, if target.Car then "TEAM COLOR" else "DEFAULT", COLORS.Bone)
				button.Activated:Connect(function()
					choose(target)
				end)
				target.Folder.AttributeChanged:Connect(function()
					lockedUntil = 0
					refresh(target)
				end)
				if count == 1 then
					tabs[index] = { Button = tab, Label = Interface.Label("Title", category.DisplayName, 0, 15, 220, 32, HEAVY, COLORS.Bone, CENTER, tab), Page = page, First = target }
				end
			end
			addCard(target, item.Id, item.DisplayName, item.Color)
		end
		for _, target in found do
			refresh(target)
		end
		tab.Activated:Connect(function()
			showTab(index)
		end)
	end
	showTab(1)

	local shopButton = Interface.Plate("TextButton", "Shop", 926, 776, 270, 68, COLORS.Amber, 0, menu) :: TextButton
	Interface.Label("Title", "SHOP", 0, 15, 270, 38, HEAVY, COLORS.Ink, CENTER, shopButton)
	shopButton.Activated:Connect(function()
		setOpen(menu.Parent :: Frame, false)
		openShop:Fire()
	end)
end

type Slide = { Tag: string, Title: string, Detail: string, Color: Color3, Big: string?, Model: Model?, Progress: number?, Open: () -> () }
type Feature = { Holder: Frame, Button: TextButton, Content: Frame, Accent: Frame, Dots: { Frame } }

local function makeFeature(name: string, anchor: Vector2, position: UDim2, width: number, height: number, count: number): Feature
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.AnchorPoint = anchor
	holder.Position = position
	holder.Size = UDim2.fromOffset(width, height)
	holder.BackgroundTransparency = 1
	holder.Parent = gui
	Interface.Fit(holder, 1920 / Interface.LobbyScale, 1080 / Interface.LobbyScale, 0.5)
	local button = Interface.Plate("TextButton", "Card", 0, 0, width, height, COLORS.Ink, 0.1, holder) :: TextButton
	local accent = Interface.Plate("Frame", "Accent", 0, 0, height / 4 + 12, height, COLORS.Amber, 0, button)
	local content = Instance.new("Frame")
	content.Name = "Content"
	content.Size = UDim2.fromScale(1, 1)
	content.BackgroundTransparency = 1
	content.Parent = button
	local dots: { Frame } = {}
	for index = 1, count do
		dots[index] = Interface.Plate("Frame", "Dot", width - height / 4 - 8 - (count - index + 1) * 24, height - 22, 24, 8, COLORS.Bone, 0.7, button)
	end
	return { Holder = holder, Button = button, Content = content, Accent = accent, Dots = dots }
end

local function runFeature(feature: Feature, slides: { () -> Slide }, interval: number, render: (Slide) -> ())
	local current: Slide
	local function show(index: number)
		current = slides[index]()
		render(current)
		feature.Accent.BackgroundColor3 = current.Color
		for position, dot in feature.Dots do
			dot.BackgroundTransparency = if position == index then 0 else 0.7
		end
		feature.Content.Position = UDim2.fromOffset(36, 0)
		TweenService:Create(feature.Content, TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.new() }):Play()
	end
	feature.Button.Activated:Connect(function()
		current.Open()
	end)
	task.spawn(function()
		local index = 1
		show(index)
		while true do
			task.wait(interval)
			if gui.Enabled and feature.Button.GuiState == Enum.GuiState.Idle then
				index = index % #slides + 1
				show(index)
			end
		end
	end)
end

-- Kanan: skin dari Shop dan hadiah harian
local shopSlides: { () -> Slide } = {}
for _, category in Shop do
	local item = category.Items[1]
	table.insert(shopSlides, function(): Slide
		return {
			Tag = "SHOP", Title = `{item.DisplayName} {string.upper(item.Weapon)}`, Detail = `{item.Price} COINS`, Color = item.Color,
			Model = ReplicatedStorage:WaitForChild(category.Models):WaitForChild(item.Weapon) :: Model,
			Open = function()
				openShop:Fire()
			end,
		}
	end)
end
table.insert(shopSlides, function(): Slide
	local today = math.clamp(saved:GetAttribute("DailyDay") or 1, 1, #Rewards.Daily)
	return {
		Tag = "DAILY REWARD", Title = `DAY {today}`, Detail = if saved:GetAttribute("DailyClaimed") then "CLAIMED" else "LOGIN BONUS", Color = COLORS.Amber, Big = `+{Rewards.Daily[today].Coins}`,
		Open = function()
			setOpen(dailyMenu.Parent :: Frame, true)
		end,
	}
end)
local spotlight = makeFeature("Spotlight", Vector2.new(1, 0.5), UDim2.new(1, -24, 0.4, 0), 460, 250, #shopSlides)
local spotTag = Interface.Label("Tag", "", 84, 18, 300, 22, BOLD, COLORS.Bone, LEFT, spotlight.Content)
local spotTitle = Interface.Label("Title", "", 74, 44, 360, 48, HEAVY, COLORS.Bone, LEFT, spotlight.Content)
local spotDetail = Interface.Label("Detail", "", 34, 208, 300, 24, BOLD, COLORS.Bone, LEFT, spotlight.Content)
local spotBig = Interface.Label("Big", "", 40, 104, 370, 92, HEAVY, COLORS.Amber, CENTER, spotlight.Content)
local spotGun: ViewportFrame? = nil
runFeature(spotlight, shopSlides, 5, function(slide)
	spotTag.Text, spotTag.TextColor3 = slide.Tag, slide.Color
	spotTitle.Text, spotDetail.Text, spotBig.Text = slide.Title, slide.Detail, slide.Big or ""
	if spotGun then
		spotGun:Destroy()
		spotGun = nil
	end
	if slide.Model then
		spotGun = Interface.Silhouette(slide.Model, 74, 102, 310, 96, slide.Color, spotlight.Content)
	end
end)

-- Kiri bawah: quest yang sedang berjalan
local questSlides: { () -> Slide } = {}
for _, id in ids do
	local quest = Rewards.Quests[id]
	table.insert(questSlides, function(): Slide
		local progress = math.min(saved:GetAttribute("Quest_" .. id) or 0, quest.Target)
		return {
			Tag = `{string.upper(quest.Period)} QUEST`, Title = string.upper(quest.DisplayName), Detail = `{progress}/{quest.Target}`,
			Color = COLORS.Amber, Progress = progress / quest.Target,
			Big = if saved:GetAttribute("QuestClaimed_" .. id) then "CLAIMED" elseif progress >= quest.Target then "CLAIM" else `+{quest.Coins}`,
			Open = function()
				setOpen(questMenu.Parent :: Frame, true)
			end,
		}
	end)
end
local tracker = makeFeature("QuestTracker", Vector2.new(0, 1), UDim2.new(0, 24, 1, -92), 460, 150, #questSlides)
local trackTag = Interface.Label("Tag", "", 60, 16, 220, 20, BOLD, COLORS.Amber, LEFT, tracker.Content)
local trackTitle = Interface.Label("Title", "", 52, 42, 390, 30, HEAVY, COLORS.Bone, LEFT, tracker.Content)
local trackReward = Interface.Label("Reward", "", 290, 12, 140, 28, HEAVY, COLORS.Amber, RIGHT, tracker.Content)
local trackCount = Interface.Label("Count", "", 320, 84, 86, 26, HEAVY, COLORS.Bone, RIGHT, tracker.Content)
local trackParts: { Frame } = {}
for part = 1, 10 do
	trackParts[part] = Interface.Plate("Frame", "Part", 38 + (part - 1) * 28, 88, 28, 18, COLORS.Bone, 0.8, tracker.Content)
end
runFeature(tracker, questSlides, 6, function(slide)
	trackTag.Text, trackTitle.Text, trackReward.Text, trackCount.Text = slide.Tag, slide.Title, slide.Big or "", slide.Detail
	for part, segment in trackParts do
		local filled = part <= (slide.Progress or 0) * #trackParts
		segment.BackgroundColor3 = if filled then COLORS.Amber else COLORS.Bone
		segment.BackgroundTransparency = if filled then 0 else 0.8
	end
end)

local playerGui = player:WaitForChild("PlayerGui")
gui.Parent = playerGui
menus.Parent = playerGui

-- Daftar pemain Roblox menempati tempat yang sama dengan tombol di kanan
task.spawn(function()
	while not pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.PlayerList, false) do
		task.wait(1)
	end
end)

-- Tombol hanya tampil di garasi, saat tidak ada menu
while true do
	gui.Enabled = not player:GetAttribute("MenuOpen") and not player:GetAttribute("InRange") and not player:GetAttribute("InArena")
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	layoutNav(touch)
	spotlight.Holder.Visible, tracker.Holder.Visible = not touch, not touch -- layar HP terlalu sempit
	task.wait(0.1)
end
