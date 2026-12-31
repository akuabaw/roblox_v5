--!strict
-- Menu Crew di Lobby: daftar crew, membuat crew, anggota, undangan, permintaan masuk, dan leaderboard. Isinya dari Services.Crew lewat
-- remote "Crew"; syarat dan jabatan diperiksa server. Pop up undangannya ada di Controllers.PartyMenu.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

if workspace:GetAttribute("WeaponZone") == nil then
	return -- bukan Lobby
end

local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local Config = require(ReplicatedStorage.Config:WaitForChild("Crew"))
local Melee = require(ReplicatedStorage.Config.Melee)
local RankLogo = require(ReplicatedStorage:WaitForChild("RankLogo"))
local Weapons = require(ReplicatedStorage.Config.Weapons)

local COLORS, HEAVY, BOLD = Interface.Colors, Interface.Heavy, Interface.Bold
local LEFT, CENTER, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local GRAY = Color3.fromRGB(50, 52, 54) -- tombol kedua di atas panel; tidak tembus supaya sambungan potongannya tidak terlihat
local CONFIRM_TIME = 3 -- detik untuk menekan tombol kedua kalinya
local REFRESH = 15 -- detik antar pembaruan selama menu terbuka

type Member = {
	UserId: number, Name: string, Role: string, Level: number, Kills: number, Deaths: number, Wins: number,
	Rank: number?, Weapon: string?, WeaponKills: number, Place: string?, Server: string?,
}
type Listed = { Id: string, Name: string, Tag: string?, Color: number, Logo: number?, Points: number, Ratio: number, Count: number, Open: boolean, Asked: boolean }
type Board = { Crews: { Listed }?, Position: number? } -- kosong = gagal dibaca
type Request = { UserId: number, Name: string, Level: number, Kills: number, Deaths: number }
type State = {
	Status: string,
	Wait: number, Crews: { Listed }, -- "None"
	Name: string, Tag: string?, Color: number, Logo: number?, Points: number, Open: boolean, Role: string, Members: { Member }, Requests: { Request }, -- "Crew"
}

local player = Players.LocalPlayer
local remote = ReplicatedStorage.Remotes:WaitForChild("Crew") :: RemoteEvent
local state: State? = nil
local selected: number? = nil -- UserId yang profilnya dibuka
local creating = false -- formulir membuat crew sedang dibuka
local ranking = false -- leaderboard crew sedang dibuka
local view = "Members" -- isi daftar di kanan: "Members", "Invite", atau "Requests"

local gui = Instance.new("ScreenGui")
gui.Name = "CrewMenu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 11
gui.ScreenInsets = Enum.ScreenInsets.None

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.fromScale(1, 1)
panel.BackgroundColor3 = COLORS.Shade
panel.BackgroundTransparency = 0.12
panel.BorderSizePixel = 0
panel.Active = true
panel.Visible = false
panel.Parent = gui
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
local pageTitle = Interface.Label("Title", "CREW", 136, 8, 1000, 104, HEAVY, COLORS.Bone, LEFT, content)
local noticeGui = Instance.new("ScreenGui") -- tampil juga saat menunya tertutup, misalnya setelah menjawab undangan
noticeGui.Name = "CrewNotice"
noticeGui.ResetOnSpawn = false
noticeGui.DisplayOrder = 20
local message = Interface.Label("Message", "", 0, 0, 1000, 32, BOLD, COLORS.Amber, CENTER, noticeGui)
message.AnchorPoint = Vector2.new(0.5, 0)
message.Position = UDim2.new(0.5, 0, 0, 24)
message.TextStrokeTransparency = 0.5
Interface.Fit(message, 1600, 940, 0.5)
local waitText = Interface.Label("Wait", "LOADING", 0, 380, 1490, 44, HEAVY, COLORS.Bone, CENTER, content)

local function makeButton(name: string, text: string, x: number, y: number, width: number, height: number, size: number, color: Color3, textColor: Color3, parent: Instance): (TextButton, TextLabel)
	local button = Interface.Plate("TextButton", name, x, y, width, height, color, 0, parent) :: TextButton
	return button, Interface.Label("Title", text, 0, (height - size) / 2, width, size, HEAVY, textColor, CENTER, button)
end

local function makePage(name: string): Frame
	local page = Instance.new("Frame")
	page.Name = name
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundTransparency = 1
	page.Visible = false
	page.Parent = content
	return page
end

local function makeHead(x: number, y: number, size: number, parent: Instance): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = "Headshot"
	image.BackgroundTransparency = 1
	image.Position = UDim2.fromOffset(x, y)
	image.Size = UDim2.fromOffset(size, size)
	image.Parent = parent
	return image
end
local function headshot(userId: number): string
	return `rbxthumb://type=AvatarHeadShot&id={userId}&w=150&h=150`
end

local function setLogo(image: ImageLabel, logo: number?)
	local index = (logo or 1) - 1
	image.ImageRectOffset = Vector2.new(index % 4, index // 4) * Config.Logos.Size
end
local function makeLogo(logo: number?, x: number, y: number, size: number, parent: Instance): ImageLabel
	local image = makeHead(x, y, size, parent)
	image.Name = "Logo"
	image.Image = Config.Logos.Image
	image.ImageRectSize = Vector2.one * Config.Logos.Size
	image.ImageColor3 = COLORS.Ink
	setLogo(image, logo)
	return image
end

local function tagged(name: string, tag: string?): string
	return if tag then `[{tag}] {name}` else name
end
local function ratio(kills: number, deaths: number): string
	return string.format("%.2f", kills / math.max(deaths, 1))
end

local function makeList(x: number, width: number, page: Frame): ScrollingFrame
	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.Position = UDim2.fromOffset(x, 150)
	list.Size = UDim2.fromOffset(width, 590)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 8
	list.ScrollBarImageColor3 = COLORS.Bone
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = page
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	return list
end
local function makeRow(name: string, order: number, height: number, list: ScrollingFrame): Frame
	local row = Instance.new("Frame") -- pembungkus, supaya tombol yang membesar tidak menggeser daftar
	row.Name = name
	row.Size = UDim2.new(1, -14, 0, height)
	row.BackgroundTransparency = 1
	row.LayoutOrder = order
	row.Parent = list
	return row
end
local function clear(list: ScrollingFrame)
	for _, item in list:GetChildren() do
		if item:IsA("GuiObject") then
			item:Destroy()
		end
	end
end

local noticeId = 0
local function showNotice(text: string)
	noticeId += 1
	local current = noticeId
	message.Text = text
	task.delay(4, function()
		if noticeId == current then
			message.Text = ""
		end
	end)
end

-- Tombol yang tidak bisa dibatalkan harus ditekan dua kali
local function onConfirm(button: TextButton, title: TextLabel, action: () -> ())
	local waiting = 0
	button.Activated:Connect(function()
		if os.clock() < waiting then
			waiting = 0
			action()
			return
		end
		waiting = os.clock() + CONFIRM_TIME
		local text = title.Text
		title.Text = "PRESS AGAIN"
		task.wait(CONFIRM_TIME)
		if title.Text == "PRESS AGAIN" then
			title.Text = text
		end
	end)
end

----------------------------------------------------------------------
-- Daftar crew: untuk memilih crew kalau belum punya, dan sebagai leaderboard kalau sudah
----------------------------------------------------------------------

local browsePage = makePage("Browse")
local crewList = makeList(0, 1490, browsePage)
local noCrews = Interface.Label("Empty", "NO CREWS YET. START THE FIRST ONE", 0, 400, 1490, 44, HEAVY, COLORS.Bone, CENTER, browsePage)
local openCreate = makeButton("CreateCrew", "CREATE CREW", 0, 776, 420, 68, 38, COLORS.Amber, COLORS.Ink, browsePage)
local waitLabel = Interface.Label("WaitTime", "", 440, 796, 700, 28, BOLD, COLORS.Amber, LEFT, browsePage)
local boardBack = makeButton("Back", "BACK", 0, 776, 270, 68, 38, GRAY, COLORS.Bone, browsePage)

local function crewRow(crew: Listed, order: number, waiting: boolean)
	local own = player:GetAttribute("CrewId") == crew.Id
	local plate = Interface.Plate("Frame", "Plate", 0, 0, 1460, 96, COLORS.Ink, if own then 0 else 0.15, makeRow(crew.Id, order, 96, crewList))
	Interface.Label("Position", tostring(order), 26, 26, 80, 44, HEAVY, if order <= 3 then COLORS.Amber else COLORS.Bone, CENTER, plate)
	local badge = Interface.Plate("Frame", "Emblem", 108, 8, 130, 80, Config.Colors[crew.Color] or COLORS.Amber, 0, plate)
	makeLogo(crew.Logo, 35, 10, 60, badge)
	Interface.Label("CrewName", tagged(crew.Name, crew.Tag), 262, 14, 430, 40, HEAVY, if own then COLORS.Amber else COLORS.Bone, LEFT, plate).TextTruncate = Enum.TextTruncate.AtEnd
	local level, points = `LEVEL {(Config.LevelOf(crew.Points))}`, `{crew.Points} POINTS`
	Interface.Label("Detail", if ranking then points else level, 252, 60, 300, 22, BOLD, COLORS.Amber, LEFT, plate)
	Interface.Label("Ratio", string.format("AVG K/D %.2f", crew.Ratio), 706, 34, 190, 28, BOLD, COLORS.Bone, LEFT, plate)
	Interface.Label("Count", `{crew.Count}/{Config.MaxMembers} MEMBERS`, 890, 34, 200, 28, BOLD, COLORS.Bone, LEFT, plate)
	if ranking then
		Interface.Label("Level", level, 1130, 28, 280, 40, HEAVY, COLORS.Bone, RIGHT, plate)
		return
	end
	Interface.Label("Mode", if crew.Open then "OPEN" else "REQUEST", 1090, 34, 110, 28, HEAVY, if crew.Open then COLORS.Ally else COLORS.Bone, LEFT, plate)
	local text = if crew.Asked then "SENT" elseif crew.Open and crew.Count >= Config.MaxMembers then "FULL" elseif crew.Open then "JOIN" else "REQUEST"
	local usable = not waiting and (text == "JOIN" or text == "REQUEST")
	local button, title = makeButton("Join", text, 1200, 14, 230, 68, 36, if usable then COLORS.Amber else GRAY, if usable then COLORS.Ink else COLORS.Bone, plate)
	button:SetAttribute("NoHover", not usable)
	button.Activated:Connect(function()
		if usable then
			usable = false
			title.Text = "WAIT"
			remote:FireServer("Join", crew.Id)
		end
	end)
end

----------------------------------------------------------------------
-- Membuat crew: formulir di kiri, contoh hasil dan pilihan logo di kanan
----------------------------------------------------------------------

local createPage = makePage("Create")
local form = Interface.Plate("Frame", "Form", 0, 150, 640, 590, COLORS.Ink, 0.1, createPage)
Interface.Label("Header", "START YOUR CREW", 160, 26, 400, 40, HEAVY, COLORS.Bone, LEFT, form)
local function makeBox(name: string, placeholder: string, x: number, y: number, width: number): TextBox
	Interface.Plate("Frame", name .. "Plate", x, y, width, 60, COLORS.Bone, 0.85, form)
	local box = Instance.new("TextBox")
	box.Name = name
	box.BackgroundTransparency = 1
	box.Position = UDim2.fromOffset(x + 30, y)
	box.Size = UDim2.fromOffset(width - 60, 60)
	box.FontFace = HEAVY
	box.TextSize = 38
	box.TextColor3 = COLORS.Bone
	box.PlaceholderText = placeholder
	box.PlaceholderColor3 = Color3.fromRGB(150, 148, 142)
	box.Text = ""
	box.TextXAlignment = LEFT
	box.ClearTextOnFocus = false
	box.Parent = form
	return box
end
Interface.Label("NameTitle", "NAME", 132, 84, 300, 24, BOLD, COLORS.Amber, LEFT, form)
local nameBox = makeBox("NameBox", "CREW NAME", 107, 112, 430)
Interface.Label("TagTitle", "TAG", 107, 184, 300, 24, BOLD, COLORS.Amber, LEFT, form)
local tagBox = makeBox("TagBox", "TAG", 82, 212, 180)
Interface.Label("TagHint", `{Config.MinTag}-{Config.MaxTag} LETTERS OR NUMBERS`, 280, 230, 280, 24, BOLD, COLORS.Bone, LEFT, form)
Interface.Label("ColorTitle", "COLOR", 82, 284, 300, 24, BOLD, COLORS.Amber, LEFT, form)
local needs = Interface.Label("Needs", "", 56, 418, 430, 24, BOLD, COLORS.Bone, LEFT, form)
local create, createTitle = makeButton("CreateButton", "CREATE", 28, 460, 430, 98, 54, COLORS.Amber, COLORS.Ink, form)

local preview = Interface.Plate("Frame", "Preview", 503, 150, 920, 590, COLORS.Ink, 0.1, createPage)
local previewEmblem = Interface.Plate("Frame", "Emblem", 126, 30, 220, 170, COLORS.Amber, 0, preview)
local previewLogo = makeLogo(1, 50, 25, 120, previewEmblem)
local previewName = Interface.Label("CrewName", "", 372, 54, 500, 64, HEAVY, COLORS.Bone, LEFT, preview)
local previewTag = Interface.Label("Tag", "", 356, 126, 400, 40, HEAVY, COLORS.Amber, LEFT, preview)
Interface.Label("LogoTitle", "LOGO", 100, 228, 300, 24, BOLD, COLORS.Amber, LEFT, preview)

local function updatePreview()
	local name = string.sub(string.upper((string.gsub(nameBox.Text, "[^%w ]", ""))), 1, Config.MaxName)
	local tag = string.sub(Config.CleanTag(tagBox.Text), 1, Config.MaxTag)
	if nameBox.Text ~= name or tagBox.Text ~= tag then
		nameBox.Text, tagBox.Text = name, tag
		return -- perubahan Text memanggil fungsi ini lagi
	end
	name = Config.CleanName(name)
	previewName.Text = if name == "" then "YOUR CREW" else name
	previewTag.Text = if tag == "" then "TAG" else tag
end
nameBox:GetPropertyChangedSignal("Text"):Connect(updatePreview)
tagBox:GetPropertyChangedSignal("Text"):Connect(updatePreview)
updatePreview()

local color, logo = 1, 1
local marks: { Frame } = {}
local logoTiles: { { Button: TextButton, Image: ImageLabel } } = {}
local function updateLook()
	previewEmblem.BackgroundColor3 = Config.Colors[color]
	setLogo(previewLogo, logo)
	for index, mark in marks do
		mark.Visible = index == color
	end
	for index, tile in logoTiles do
		tile.Button.BackgroundColor3 = if index == logo then Config.Colors[color] else COLORS.Bone
		tile.Button.BackgroundTransparency = if index == logo then 0 else 0.88
		tile.Image.ImageColor3 = if index == logo then COLORS.Ink else COLORS.Bone
	end
end
for index, value in Config.Colors do
	local swatch = Interface.Plate("TextButton", "Color" .. index, 57 + (index - 1) * 86, 314, 94, 68, value, 0, form) :: TextButton
	marks[index] = Interface.Plate("Frame", "Mark", 55 + (index - 1) * 86, 390, 78, 8, COLORS.Bone, 0, form)
	swatch.Activated:Connect(function()
		color = index
		updateLook()
	end)
end
for index = 1, Config.Logos.Count do
	local column, row = (index - 1) % 6, (index - 1) // 6
	local tile = Interface.Plate("TextButton", "Logo" .. index, 66 + column * 121 - row * 34, 264 + row * 138, 144, 130, COLORS.Bone, 0.88, preview) :: TextButton
	logoTiles[index] = { Button = tile, Image = makeLogo(index, 32, 25, 80, tile) }
	tile.Activated:Connect(function()
		logo = index
		updateLook()
	end)
end
updateLook()
local cancel = makeButton("Back", "BACK", 0, 776, 270, 68, 38, GRAY, COLORS.Bone, createPage)
onConfirm(create, createTitle, function()
	createTitle.Text = "CREATING"
	remote:FireServer("Create", nameBox.Text, tagBox.Text, color, logo)
end)

----------------------------------------------------------------------
-- Punya crew: info atau profil anggota di kiri, daftar di kanan
----------------------------------------------------------------------

local crewPage = makePage("Crew")
local openBoard = makeButton("Leaderboard", "LEADERBOARD", 0, 776, 420, 68, 38, COLORS.Amber, COLORS.Ink, crewPage)
local info = Interface.Plate("Frame", "Info", 0, 150, 640, 590, COLORS.Ink, 0.1, crewPage)
local emblem = Interface.Plate("Frame", "Emblem", 124, 30, 190, 124, COLORS.Amber, 0, info)
local emblemLogo = makeLogo(1, 49, 16, 92, emblem)
local levelLabel = Interface.Label("Level", "", 326, 42, 280, 56, HEAVY, COLORS.Bone, LEFT, info)
local pointsLabel = Interface.Label("Points", "", 312, 108, 280, 26, BOLD, COLORS.Amber, LEFT, info)
local nameLabel = Interface.Label("CrewName", "", 124, 184, 480, 44, HEAVY, COLORS.Bone, LEFT, info)
local bar: { Frame } = {}
for part = 1, 10 do
	bar[part] = Interface.Plate("Frame", "Part", 102 + (part - 1) * 43, 250, 43, 22, COLORS.Bone, 0.85, info)
end
local countLabel = Interface.Label("Count", "", 96, 288, 450, 26, BOLD, COLORS.Bone, LEFT, info)
local joinLabel = Interface.Label("JoinTitle", "", 84, 334, 450, 22, BOLD, COLORS.Amber, LEFT, info)
local openButton, openTitle = makeButton("Open", "OPEN", 57, 362, 222, 54, 30, GRAY, COLORS.Bone, info)
local requestButton, requestTitle = makeButton("Request", "REQUEST", 276, 362, 222, 54, 30, GRAY, COLORS.Bone, info)
local invite, inviteTitle = makeButton("Invite", "INVITE", 41, 426, 222, 62, 32, COLORS.Amber, COLORS.Ink, info)
local asks, asksTitle = makeButton("Requests", "", 258, 426, 222, 62, 32, GRAY, COLORS.Bone, info)
local leave, leaveTitle = makeButton("Leave", "LEAVE CREW", 23, 498, 440, 62, 32, GRAY, COLORS.Enemy, info)

local profile = Interface.Plate("Frame", "Profile", 0, 150, 640, 590, COLORS.Ink, 0.1, crewPage)
profile.Visible = false
local head = makeHead(140, 24, 140, profile)
local whoName = Interface.Label("PlayerName", "", 298, 34, 310, 44, HEAVY, COLORS.Bone, LEFT, profile)
whoName.TextTruncate = Enum.TextTruncate.AtEnd
local whoRole = Interface.Label("Role", "", 286, 86, 300, 26, BOLD, COLORS.Amber, LEFT, profile)
local whoLevel = Interface.Label("Level", "", 278, 122, 200, 26, BOLD, COLORS.Bone, LEFT, profile)
local _, setWhoRank = RankLogo.New(486, 82, 92, profile, true)
local stats: { [string]: TextLabel } = {}
for index, name in { "KILLS", "WINS", "K/D" } do
	Interface.Label(name .. "Title", name, 122 + (index - 1) * 150, 186, 140, 22, BOLD, COLORS.Bone, LEFT, profile)
	stats[name] = Interface.Label(name, "", 112 + (index - 1) * 150, 212, 146, 52, HEAVY, COLORS.Amber, LEFT, profile)
end
Interface.Label("FavoriteTitle", "FAVORITE WEAPON", 94, 284, 400, 22, BOLD, COLORS.Bone, LEFT, profile)
local favorite = Interface.Label("Favorite", "", 86, 312, 450, 40, HEAVY, COLORS.Bone, LEFT, profile)
local promote, promoteTitle = makeButton("Promote", "", 56, 376, 440, 58, 30, COLORS.Amber, COLORS.Ink, profile)
local remove, removeTitle = makeButton("Remove", "REMOVE FROM CREW", 40, 442, 440, 58, 30, GRAY, COLORS.Enemy, profile)
local back = makeButton("Back", "BACK", 24, 508, 440, 58, 30, GRAY, COLORS.Bone, profile)

local list = makeList(640, 850, crewPage)
local empty = Interface.Label("Empty", "", 640, 380, 830, 36, HEAVY, COLORS.Bone, CENTER, crewPage)

local render: () -> ()

local function memberRow(member: Member, order: number)
	local plate = Interface.Plate("TextButton", "Plate", 12, 2, 806, 84, COLORS.Ink, if member.UserId == selected then 0 else 0.15, makeRow(tostring(member.UserId), order, 88, list)) :: TextButton
	makeHead(30, 7, 70, plate).Image = headshot(member.UserId)
	Interface.Label("PlayerName", string.upper(member.Name), 120, 13, 200, 34, HEAVY, if member.UserId == player.UserId then COLORS.Amber else COLORS.Bone, LEFT, plate).TextTruncate = Enum.TextTruncate.AtEnd
	local _, setRank = RankLogo.New(326, 12, 60, plate)
	setRank(member.Rank)
	Interface.Label("Role", string.upper(member.Role), 111, 52, 200, 20, BOLD, COLORS.Amber, LEFT, plate)
	Interface.Label("Level", `LV {member.Level}`, 396, 28, 90, 28, BOLD, COLORS.Bone, LEFT, plate)
	Interface.Label("Ratio", `K/D {ratio(member.Kills, member.Deaths)}`, 486, 28, 130, 28, BOLD, COLORS.Bone, LEFT, plate)
	local place = Interface.Label("Place", string.upper(member.Place or "OFFLINE"), 610, if member.Place then 14 else 28, 170, 28, HEAVY, if member.Place then COLORS.Ally else COLORS.Bone, RIGHT, plate)
	if member.Place then
		Interface.Label("Server", `SERVER {member.Server}`, 602, 50, 170, 20, BOLD, COLORS.Bone, RIGHT, plate)
	else
		place.TextTransparency = 0.5
	end
	plate.Activated:Connect(function()
		selected = member.UserId
		render()
	end)
end

local function personRow(userId: number, name: string, detail: string, order: number): Frame
	local plate = Interface.Plate("Frame", "Plate", 12, 2, 806, 84, COLORS.Ink, 0.15, makeRow(tostring(userId), order, 88, list))
	makeHead(30, 7, 70, plate).Image = headshot(userId)
	Interface.Label("PlayerName", string.upper(name), 120, 13, 320, 34, HEAVY, COLORS.Bone, LEFT, plate).TextTruncate = Enum.TextTruncate.AtEnd
	Interface.Label("Detail", detail, 111, 52, 320, 20, BOLD, COLORS.Bone, LEFT, plate)
	return plate
end

local function requestRow(request: Request, order: number)
	local plate = personRow(request.UserId, request.Name, `LV {request.Level}   K/D {ratio(request.Kills, request.Deaths)}`, order)
	local answered = false
	for index, text in { "ACCEPT", "DECLINE" } do
		local button, title = makeButton(text, text, 452 + (index - 1) * 163, 12, 168, 60, 28, if index == 1 then COLORS.Amber else GRAY, if index == 1 then COLORS.Ink else COLORS.Bone, plate)
		button.Activated:Connect(function()
			if not answered then
				answered = true
				title.Text = "WAIT"
				remote:FireServer("Answer", request.UserId, index == 1)
			end
		end)
	end
end

local function inviteRow(other: Player, order: number)
	local plate = personRow(other.UserId, other.DisplayName, `LV {other:GetAttribute("Level") or 1}`, order)
	local button, title = makeButton("Send", "INVITE", 570, 12, 210, 60, 32, COLORS.Amber, COLORS.Ink, plate)
	button.Activated:Connect(function()
		if title.Text == "INVITE" then
			remote:FireServer("Invite", other)
			title.Text = "SENT"
			task.wait(CONFIRM_TIME)
			title.Text = "INVITE"
		end
	end)
end

local function setActive(button: TextButton, title: TextLabel, active: boolean)
	button.BackgroundColor3 = if active then COLORS.Amber else GRAY
	title.TextColor3 = if active then COLORS.Ink else COLORS.Bone
end

local function renderCrew(crew: State)
	local level, inside, needed = Config.LevelOf(crew.Points)
	emblem.BackgroundColor3 = Config.Colors[crew.Color] or COLORS.Amber
	setLogo(emblemLogo, crew.Logo)
	nameLabel.Text = tagged(crew.Name, crew.Tag)
	levelLabel.Text, pointsLabel.Text = `LEVEL {level}`, `{inside}/{needed} POINTS`
	for part, segment in bar do
		local filled = part <= inside / needed * #bar
		segment.BackgroundColor3 = if filled then COLORS.Amber else COLORS.Bone
		segment.BackgroundTransparency = if filled then 0 else 0.85
	end
	local online = 0
	local member: Member? = nil
	for _, item in crew.Members do
		online += if item.Place then 1 else 0
		if item.UserId == selected then
			member = item
		end
	end
	countLabel.Text = `{#crew.Members}/{Config.MaxMembers} MEMBERS   {online} ONLINE`
	local staff = crew.Role ~= "Member"
	for _, button in { openButton, requestButton, invite, asks } do
		button.Visible = staff
	end
	if not staff then
		view = "Members"
	end
	joinLabel.Text = if staff then "WHO CAN JOIN" elseif crew.Open then "ANYONE CAN JOIN THIS CREW" else "NEW MEMBERS JOIN BY REQUEST"
	setActive(openButton, openTitle, crew.Open)
	setActive(requestButton, requestTitle, not crew.Open)
	setActive(asks, asksTitle, #crew.Requests > 0)
	inviteTitle.Text = if view == "Invite" then "MEMBERS" else "INVITE"
	asksTitle.Text = if view == "Requests" then "MEMBERS" else `REQUESTS {#crew.Requests}`
	info.Visible, profile.Visible = member == nil, member ~= nil
	if member then
		head.Image = headshot(member.UserId)
		whoName.Text, whoRole.Text, whoLevel.Text = string.upper(member.Name), string.upper(member.Role), `LEVEL {member.Level}`
		setWhoRank(member.Rank)
		stats.KILLS.Text, stats.WINS.Text, stats["K/D"].Text = tostring(member.Kills), tostring(member.Wins), ratio(member.Kills, member.Deaths)
		local weapon = if member.Weapon then Weapons[member.Weapon] or Melee[member.Weapon] else nil
		favorite.Text = if weapon then `{string.upper(weapon.DisplayName)}  {member.WeaponKills} KILLS` else "NOT YET"
		promote.Visible = crew.Role == "Leader" and member.UserId ~= player.UserId
		promoteTitle.Text = if member.Role == "Officer" then "DEMOTE TO MEMBER" else "PROMOTE TO OFFICER"
		remove.Visible = Config.Rank[crew.Role] < Config.Rank[member.Role] and crew.Role ~= "Member"
	end
	clear(list)
	empty.Visible = false
	if view == "Members" then
		for index, item in crew.Members do
			memberRow(item, index)
		end
		return
	end
	local count = 0
	if view == "Requests" then
		for index, request in crew.Requests do
			requestRow(request, index)
		end
		count = #crew.Requests
	else
		for _, other in Players:GetPlayers() do
			if other ~= player and other:GetAttribute("CrewId") == "" then
				count += 1
				inviteRow(other, count)
			end
		end
	end
	empty.Text = if view == "Requests" then "NO REQUESTS RIGHT NOW" else "EVERYONE HERE ALREADY HAS A CREW"
	empty.Visible = count == 0
end

local function renderNone(none: State)
	local minutes = math.ceil(none.Wait / 60)
	waitLabel.Text = if minutes > 0 then `YOU CAN JOIN A CREW IN {minutes // 60}H {minutes % 60}M` else ""
	createTitle.Text = "CREATE"
	needs.Text = if minutes > 0 then waitLabel.Text else `NEEDS LEVEL {Config.MinLevel} AND {Config.Cost} COINS`
	noCrews.Text = "NO CREWS YET. START THE FIRST ONE"
	noCrews.Visible = #none.Crews == 0
	clear(crewList)
	for index, crew in none.Crews do
		crewRow(crew, index, minutes > 0)
	end
end

-- nil = masih menunggu server
local function renderBoard(board: Board?)
	local crews, position = board and board.Crews, board and board.Position
	waitLabel.Text = if not position then "" elseif position > Config.MaxPosition then `YOUR CREW IS #{Config.MaxPosition}+` else `YOUR CREW IS #{position}`
	noCrews.Text = if board then "CREW DATA IS BUSY. TRY AGAIN" else "LOADING"
	noCrews.Visible = crews == nil
	clear(crewList)
	for index, crew in crews or {} do
		crewRow(crew, index, false)
	end
end

function render()
	local status = if state then state.Status else "Loading"
	ranking = ranking and status ~= "None"
	pageTitle.Text = if ranking then "CREW LEADERBOARD" else "CREW"
	openCreate.Visible, boardBack.Visible = not ranking, ranking
	if ranking then -- isinya diperbarui renderBoard
		browsePage.Visible, createPage.Visible, crewPage.Visible, waitText.Visible = true, false, false, false
		return
	end
	browsePage.Visible, createPage.Visible, crewPage.Visible = status == "None" and not creating, status == "None" and creating, status == "Crew"
	waitText.Visible = status ~= "None" and status ~= "Crew"
	waitText.Text = if status == "Error" then "CREW DATA IS BUSY. TRYING AGAIN" else "LOADING"
	if status == "None" then
		renderNone(state :: State)
	elseif status == "Crew" then
		creating = false
		renderCrew(state :: State)
	end
end
render()

for button, name in { [invite] = "Invite", [asks] = "Requests" } do
	button.Activated:Connect(function()
		view = if view == name then "Members" else name
		render()
	end)
end
for button, open in { [openButton] = true, [requestButton] = false } do
	button.Activated:Connect(function()
		if state and state.Open ~= open then
			remote:FireServer("SetOpen", open)
		end
	end)
end
for button, open in { [openCreate] = true, [cancel] = false } do
	button.Activated:Connect(function()
		creating = open
		render()
	end)
end
back.Activated:Connect(function()
	selected = nil
	render()
end)
openBoard.Activated:Connect(function()
	ranking = true
	renderBoard(nil)
	crewList.CanvasPosition = Vector2.zero
	render()
	remote:FireServer("Board")
end)
boardBack.Activated:Connect(function()
	ranking = false
	render()
end)
onConfirm(leave, leaveTitle, function()
	leaveTitle.Text = "LEAVE CREW"
	remote:FireServer("Leave")
end)
onConfirm(remove, removeTitle, function()
	removeTitle.Text = "REMOVE FROM CREW"
	remote:FireServer("Kick", selected)
end)
promote.Activated:Connect(function()
	remote:FireServer("SetRole", selected, if promoteTitle.Text == "DEMOTE TO MEMBER" then "Member" else "Officer")
end)

local function refreshInvites()
	if panel.Visible and view == "Invite" then
		render()
	end
end
Players.PlayerAdded:Connect(refreshInvites)
Players.PlayerRemoving:Connect(function()
	task.defer(refreshInvites)
end)

----------------------------------------------------------------------

local opened = 0
local function setOpen(open: boolean)
	if open and (player:GetAttribute("MenuOpen") or player:GetAttribute("InRange")) then
		return -- menu lain sedang terbuka, atau pemain di shooting range
	end
	panel.Visible = open
	player:SetAttribute("MenuOpen", open)
	opened += 1
	if not open then
		return
	end
	local current = opened
	selected, creating, ranking, view = nil, false, false, "Members"
	render()
	while opened == current do
		remote:FireServer(if ranking then "Board" else "View")
		task.wait(REFRESH)
	end
end

remote.OnClientEvent:Connect(function(kind: string, value: any)
	if kind == "State" then
		state = value
		render()
		if (value.Status == "Loading" or value.Status == "Error") and panel.Visible then
			task.wait(if value.Status == "Error" then 5 else 1)
			if panel.Visible then
				remote:FireServer("View")
			end
		end
	elseif kind == "Board" then
		if ranking then
			renderBoard(value)
		end
	elseif kind == "Notice" then
		showNotice(value)
	end
end)

local close = makeButton("Close", "CLOSE", 1200, 776, 270, 68, 38, COLORS.Ink, COLORS.Bone, content)
close.Activated:Connect(function()
	setOpen(false)
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.G and not processed and (panel.Visible or not player:GetAttribute("MenuOpen")) then
		setOpen(not panel.Visible)
	end
end)

local playerGui = player:WaitForChild("PlayerGui")
gui.Parent = playerGui
noticeGui.Parent = playerGui
local button = playerGui:WaitForChild("LobbyPanels"):WaitForChild("Nav"):WaitForChild("Crew") :: TextButton
button.Activated:Connect(function()
	setOpen(true)
end)
