--!strict
-- Daftar menu Lobby di garasi (Loadout, Shop, Crew, Daily, Invite; Quests hanya di layar sentuh), coins, dan menunya. Menu Shop ada di Controllers.ShopMenu.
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
local CoinPacks = require(ReplicatedStorage.Config:WaitForChild("CoinPacks"))
local Rewards = require(ReplicatedStorage.Config.Rewards)
local Shop = require(ReplicatedStorage.Config:WaitForChild("Shop"))
local Weapons = require(ReplicatedStorage.Config.Weapons)

local COLORS, HEAVY, BOLD = Interface.Colors, Interface.Heavy, Interface.Bold
local LEFT, CENTER, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

local player = Players.LocalPlayer
local context = player:WaitForChild("GameplayContext") :: InputContext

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

local loadoutButton = makeRow("Loadout", "LOADOUT", "L")
makeRow("Shop", "SHOP", "B")
local crewButton = makeRow("Crew", "CREW", "G")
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
	context.Enabled = not open -- klik di menu tidak ikut menembak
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

-- Loadout
local loadoutMenu = makeMenu("LoadoutMenu", "LOADOUT", Enum.KeyCode.L, loadoutButton)
type LoadoutCard = { Card: Frame, Name: TextLabel, Stats: TextLabel, View: ViewportFrame?, Weapon: string? }
local loadout: { [string]: LoadoutCard } = {}
for index, slot in { "Primary", "Secondary", "Melee" } do
	local card = Interface.Plate("Frame", slot, (index - 1) * 465, 150, 560, 440, COLORS.Ink, 0.15, loadoutMenu)
	Interface.Label("Slot", `{index}  {string.upper(slot)}`, 134, 26, 300, 26, BOLD, COLORS.Amber, LEFT, card)
	loadout[slot] = {
		Card = card,
		Name = Interface.Label("WeaponName", "", 122, 56, 400, 64, HEAVY, COLORS.Bone, LEFT, card),
		Stats = Interface.Label("Stats", "", 44, 376, 420, 30, BOLD, COLORS.Bone, LEFT, card),
	}
end
Interface.Label("Hint", "CHANGE WEAPONS IN THE SHOOTING RANGE", 40, 640, 900, 28, BOLD, COLORS.Bone, LEFT, loadoutMenu)

local function updateLoadout(root: Instance)
	for slot, entry in loadout do
		local name = root:GetAttribute(slot)
		if name and name ~= entry.Weapon then
			entry.Weapon = name
			if entry.View then
				entry.View:Destroy()
			end
			local weapon, melee = Weapons[name], Melee[name]
			if weapon then
				entry.Name.Text = string.upper(weapon.DisplayName)
				entry.Stats.Text = `DMG {weapon.BodyDamage}   RPM {weapon.RoundsPerMinute}   MAG {weapon.MagazineSize}`
			else
				local damage = {}
				for index, attack in melee.Attacks do
					damage[index] = tostring(attack.Damage)
				end
				entry.Name.Text = string.upper(melee.DisplayName)
				entry.Stats.Text = `DMG {table.concat(damage, " / ")}   RANGE {melee.Range}`
			end
			entry.View = Interface.Silhouette(ReplicatedStorage.WeaponModels:WaitForChild(name) :: Model, 84, 150, 380, 180, COLORS.Bone, entry.Card)
		end
	end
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

local function updateDaily()
	local today, claimed = player:GetAttribute("DailyDay"), player:GetAttribute("DailyClaimed") == true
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
	player:GetAttributeChangedSignal(name):Connect(updateDaily)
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
		local progress = math.min(player:GetAttribute(attribute) or 0, quest.Target)
		local claimed = player:GetAttribute("QuestClaimed_" .. id) == true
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
	player:GetAttributeChangedSignal(attribute):Connect(update)
	player:GetAttributeChangedSignal("QuestClaimed_" .. id):Connect(update)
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

-- Profile: dibuka dari kartu pemain
local function makePicture(x: number, y: number, size: number, image: string, parent: Instance)
	local picture = Instance.new("ImageLabel")
	picture.Name = "Picture"
	picture.BackgroundTransparency = 1
	picture.Position = UDim2.fromOffset(x, y)
	picture.Size = UDim2.fromOffset(size, size)
	picture.Image = image
	picture.Parent = parent
end
local profileButton = player:WaitForChild("PlayerGui"):WaitForChild("LobbyHUD"):WaitForChild("PlayerCard"):WaitForChild("Profile") :: TextButton
local profileMenu = makeMenu("ProfileMenu", "PROFILE", Enum.KeyCode.I, profileButton)
local who = Interface.Plate("Frame", "Who", 0, 150, 587, 590, COLORS.Ink, 0.1, profileMenu)
makePicture(84, 20, 420, `rbxthumb://type=Avatar&id={player.UserId}&w=420&h=420`, who)
Interface.Label("PlayerName", string.upper(player.DisplayName), 20, 462, 460, 48, HEAVY, COLORS.Bone, CENTER, who).TextTruncate = Enum.TextTruncate.AtEnd
local whoLevel = Interface.Label("Level", "", 6, 520, 460, 30, BOLD, COLORS.Amber, CENTER, who)
local statLabels: { [string]: TextLabel } = {}
for index, name in { "KILLS", "WINS", "K/D" } do
	local plate = Interface.Plate("Frame", name, 542 + (index - 1) * 298, 150, 343, 220, COLORS.Ink, 0.1, profileMenu)
	Interface.Label("Title", name, 0, 36, 353, 28, BOLD, COLORS.Bone, CENTER, plate)
	statLabels[name] = Interface.Label("Value", "", 0, 80, 343, 96, HEAVY, COLORS.Amber, CENTER, plate)
end
local favorite = Interface.Plate("Frame", "Favorite", 450, 380, 973, 360, COLORS.Ink, 0.1, profileMenu)
Interface.Label("Tag", "FAVORITE WEAPON", 104, 30, 400, 28, BOLD, COLORS.Bone, LEFT, favorite)
local favoriteName = Interface.Label("WeaponName", "", 92, 64, 700, 64, HEAVY, COLORS.Bone, LEFT, favorite)
local favoriteDetail = Interface.Label("Detail", "", 38, 304, 700, 26, BOLD, COLORS.Bone, LEFT, favorite)
local favoriteView: ViewportFrame? = nil
local function updateProfile()
	local kills, deaths = player:GetAttribute("Kills") or 0, player:GetAttribute("Deaths") or 0
	whoLevel.Text = `LEVEL {player:GetAttribute("Level") or 1}`
	statLabels.KILLS.Text = tostring(kills)
	statLabels.WINS.Text = tostring(player:GetAttribute("Wins") or 0)
	statLabels["K/D"].Text = string.format("%.2f", kills / math.max(deaths, 1))
	if favoriteView then
		favoriteView:Destroy()
		favoriteView = nil
	end
	local name = player:GetAttribute("FavoriteWeapon")
	local config = if name then Weapons[name] or Melee[name] else nil
	favoriteName.Text = if config then string.upper(config.DisplayName) else "NOT YET"
	favoriteDetail.Text = if config then `{player:GetAttribute("FavoriteWeaponKills") or 0} KILLS WITH IT` else "PLAY A MATCH TO FIND OUT"
	favoriteView = Interface.Silhouette(ReplicatedStorage.WeaponModels:WaitForChild(if config then name else "Bastion") :: Model, 300, 120, 540, 170, COLORS.Amber, favorite)
	if not config then
		(favoriteView :: ViewportFrame).ImageColor3 = COLORS.Bone
		;(favoriteView :: ViewportFrame).ImageTransparency = 0.85
	end
end
for _, name in { "Level", "Kills", "Deaths", "Wins", "FavoriteWeapon", "FavoriteWeaponKills" } do
	player:GetAttributeChangedSignal(name):Connect(updateProfile)
end
updateProfile()

-- Crew: tampilan saja. Kalau nanti disimpan, nama wajib lewat TextService:FilterStringAsync di server
local MAX_CREW_NAME = 14
local crewMenu = makeMenu("CrewMenu", "CREW", Enum.KeyCode.G, crewButton)
local form = Interface.Plate("Frame", "Form", 0, 150, 640, 590, COLORS.Ink, 0.1, crewMenu)
Interface.Label("Header", "START YOUR CREW", 160, 34, 400, 40, HEAVY, COLORS.Bone, LEFT, form)
Interface.Label("NameTitle", "NAME", 126, 110, 300, 24, BOLD, COLORS.Amber, LEFT, form)
Interface.Plate("Frame", "NamePlate", 96, 142, 430, 72, COLORS.Bone, 0.85, form)
local nameBox = Instance.new("TextBox")
nameBox.Name = "NameBox"
nameBox.BackgroundTransparency = 1
nameBox.Position = UDim2.fromOffset(126, 142)
nameBox.Size = UDim2.fromOffset(370, 72)
nameBox.FontFace = HEAVY
nameBox.TextSize = 38
nameBox.TextColor3 = COLORS.Bone
nameBox.PlaceholderText = "CREW NAME"
nameBox.PlaceholderColor3 = Color3.fromRGB(150, 148, 142)
nameBox.Text = ""
nameBox.TextXAlignment = LEFT
nameBox.ClearTextOnFocus = false
nameBox.Parent = form
Interface.Label("ColorTitle", "COLOR", 90, 254, 300, 24, BOLD, COLORS.Amber, LEFT, form)
local create = Interface.Plate("TextButton", "Create", 28, 460, 430, 98, COLORS.Amber, 0, form) :: TextButton
local createTitle = Interface.Label("Title", "CREATE", 0, 22, 430, 54, HEAVY, COLORS.Ink, CENTER, create)
create.Activated:Connect(function()
	createTitle.Text = "COMING SOON" -- belum ada sistem data untuk menyimpan crew
	task.wait(1.5)
	createTitle.Text = "CREATE"
end)

local preview = Interface.Plate("Frame", "Preview", 503, 150, 920, 590, COLORS.Ink, 0.1, crewMenu)
local emblem = Interface.Plate("Frame", "Emblem", 126, 40, 220, 170, COLORS.Amber, 0, preview)
local initials = Interface.Label("Initials", "", 0, 36, 220, 98, HEAVY, COLORS.Ink, CENTER, emblem)
local crewTitle = Interface.Label("CrewName", "", 372, 64, 500, 64, HEAVY, COLORS.Bone, LEFT, preview)
Interface.Label("Count", "1 MEMBER", 356, 138, 400, 28, BOLD, COLORS.Bone, LEFT, preview)
for index = 1, 3 do
	local row = Interface.Plate("Frame", "Member" .. index, 126 - 24 * index, 238 + (index - 1) * 106, 720, 96, COLORS.Bone, if index == 1 then 0.88 else 0.95, preview)
	if index == 1 then
		makePicture(36, 8, 80, `rbxthumb://type=AvatarHeadShot&id={player.UserId}&w=150&h=150`, row)
		Interface.Label("PlayerName", string.upper(player.DisplayName), 136, 28, 340, 40, HEAVY, COLORS.Bone, LEFT, row).TextTruncate = Enum.TextTruncate.AtEnd
		Interface.Label("Role", "LEADER", 480, 34, 190, 28, HEAVY, COLORS.Amber, RIGHT, row)
	else
		Interface.Label("Empty", "OPEN SPOT", 60, 34, 400, 28, BOLD, COLORS.Bone, LEFT, row).TextTransparency = 0.6
	end
end
local function updateCrew()
	local name = string.sub(string.upper(string.gsub(nameBox.Text, "[^%w ]", "")), 1, MAX_CREW_NAME)
	if nameBox.Text ~= name then
		nameBox.Text = name
		return -- perubahan Text memanggil fungsi ini lagi
	end
	crewTitle.Text = if name == "" then "YOUR CREW" else name
	local first, second = string.match(name, "^%s*(%w)%w*%s+(%w)")
	initials.Text = if first then first .. second elseif name == "" then "?" else string.sub(name, 1, 2)
end
nameBox:GetPropertyChangedSignal("Text"):Connect(updateCrew)
updateCrew()
local marks: { Frame } = {}
for index, color in { COLORS.Amber, COLORS.Enemy, COLORS.Ally, Color3.fromRGB(140, 210, 80), Color3.fromRGB(226, 92, 190) } do
	local swatch = Interface.Plate("TextButton", "Color" .. index, 60 + (index - 1) * 86, 290, 94, 80, color, 0, form) :: TextButton
	marks[index] = Interface.Plate("Frame", "Mark", 58 + (index - 1) * 86, 378, 78, 8, COLORS.Bone, if index == 1 then 0 else 1, form)
	swatch.Activated:Connect(function()
		emblem.BackgroundColor3 = color
		for position, mark in marks do
			mark.BackgroundTransparency = 1
			for _, piece in mark:GetChildren() do
				if piece:IsA("Frame") then
					piece.BackgroundTransparency = if position == index then 0 else 1
				end
			end
		end
	end)
end

-- Kartu sorotan: isi berganti sendiri, berhenti saat disorot, diklik untuk membuka menunya
local openShop = Instance.new("BindableEvent") -- didengar Controllers.ShopMenu
openShop.Name = "OpenShop"
openShop.Parent = gui

type Slide = { Tag: string, Title: string, Detail: string, Color: Color3, Big: string?, Gun: string?, Progress: number?, Open: () -> () }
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
			Tag = "SHOP", Title = `{item.DisplayName} {string.upper(item.Weapon)}`, Detail = `{item.Price} COINS`, Color = item.Color, Gun = item.Weapon,
			Open = function()
				openShop:Fire()
			end,
		}
	end)
end
table.insert(shopSlides, function(): Slide
	local today = math.clamp(player:GetAttribute("DailyDay") or 1, 1, #Rewards.Daily)
	return {
		Tag = "DAILY REWARD", Title = `DAY {today}`, Detail = if player:GetAttribute("DailyClaimed") then "CLAIMED" else "LOGIN BONUS", Color = COLORS.Amber, Big = `+{Rewards.Daily[today].Coins}`,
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
	if slide.Gun then
		spotGun = Interface.Silhouette(ReplicatedStorage.WeaponModels:WaitForChild(slide.Gun) :: Model, 74, 102, 310, 96, slide.Color, spotlight.Content)
	end
end)

-- Kiri bawah: quest yang sedang berjalan
local questSlides: { () -> Slide } = {}
for _, id in ids do
	local quest = Rewards.Quests[id]
	table.insert(questSlides, function(): Slide
		local progress = math.min(player:GetAttribute("Quest_" .. id) or 0, quest.Target)
		return {
			Tag = `{string.upper(quest.Period)} QUEST`, Title = string.upper(quest.DisplayName), Detail = `{progress}/{quest.Target}`,
			Color = COLORS.Amber, Progress = progress / quest.Target,
			Big = if player:GetAttribute("QuestClaimed_" .. id) then "CLAIMED" elseif progress >= quest.Target then "CLAIM" else `+{quest.Coins}`,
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
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		updateLoadout(root)
	end
	task.wait(0.1)
end
