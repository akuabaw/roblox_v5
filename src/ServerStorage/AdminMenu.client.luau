--!strict
-- Tampilan admin menu (GDD: Admin menu). Services/Admin menyalinnya ke PlayerGui admin saja; semua izin tetap diperiksa server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Config:WaitForChild("Admin"))
local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local Ranked = require(ReplicatedStorage.Config:WaitForChild("Ranked"))
local Rewards = require(ReplicatedStorage.Config:WaitForChild("Rewards"))

local COLORS, HEAVY, BOLD = Interface.Colors, Interface.Heavy, Interface.Bold
local LEFT, CENTER, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local GRAY = Color3.fromRGB(50, 52, 54)
local KEY = Enum.KeyCode.Semicolon
local CONFIRM_TIME = 3 -- detik untuk menekan tombol kedua kalinya
local VIEW, EYE = Vector3.new(1.8, 0.3, 9), Vector3.new(0, 1.5, 0) -- sama dengan kamera bahu pemain
local CAR_VIEW = Vector3.new(0, 2.5, 16)

type Shown = {
	Id: number, Name: string, Role: string?, Place: string?, Crew: string?, Ban: { Reason: string, Until: number }?, BanKnown: boolean, Data: any,
}

local player = Players.LocalPlayer
local gui = script.Parent :: ScreenGui
local role = gui:GetAttribute("Role") :: string
local power = Config.Powers[role]
local remote = ReplicatedStorage.Remotes:WaitForChild("Admin") :: RemoteFunction
local shown: Shown? = nil
local mode = "" -- tindakan yang formulirnya terbuka
local picked = { Reason = 0, Days = 0 }
local logDay = 0
local watched: Player? = nil -- selama menonton, MenuOpen tetap menyala supaya HUD permainan tersembunyi

gui.DisplayOrder = 30
gui.ScreenInsets = Enum.ScreenInsets.None

local function makeFrame(name: string, x: number, y: number, width: number, height: number, transparency: number, parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Position = UDim2.fromOffset(x, y)
	frame.Size = UDim2.fromOffset(width, height)
	frame.BackgroundColor3 = COLORS.Ink
	frame.BackgroundTransparency = transparency
	frame.BorderSizePixel = 0
	frame.Parent = parent
	return frame
end
local function makeButton(name: string, text: string, x: number, y: number, width: number, height: number, size: number, color: Color3, textColor: Color3, parent: Instance): (TextButton, TextLabel)
	local button = Interface.Plate("TextButton", name, x, y, width, height, color, 0, parent) :: TextButton
	return button, Interface.Label("Title", text, 0, (height - size) / 2, width, size, HEAVY, textColor, CENTER, button)
end
local function makeBox(name: string, placeholder: string, x: number, y: number, width: number, parent: Instance): TextBox
	local plate = makeFrame(name .. "Plate", x, y, width, 56, 0.85, parent)
	plate.BackgroundColor3 = COLORS.Bone
	local box = Instance.new("TextBox")
	box.Name = name
	box.BackgroundTransparency = 1
	box.Position = UDim2.fromOffset(16, 0)
	box.Size = UDim2.new(1, -32, 1, 0)
	box.FontFace = BOLD
	box.TextSize = 28
	box.TextColor3 = COLORS.Bone
	box.PlaceholderText = placeholder
	box.PlaceholderColor3 = Color3.fromRGB(150, 148, 142)
	box.Text = ""
	box.TextXAlignment = LEFT
	box.ClipsDescendants = true
	box.ClearTextOnFocus = false
	box.Parent = plate
	return box
end
local function makeList(x: number, y: number, width: number, height: number, parent: Instance): ScrollingFrame
	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.Position = UDim2.fromOffset(x, y)
	list.Size = UDim2.fromOffset(width, height)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 8
	list.ScrollBarImageColor3 = COLORS.Bone
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	return list
end
local function clear(list: ScrollingFrame)
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.fromScale(1, 1)
panel.BackgroundColor3 = COLORS.Shade
panel.BackgroundTransparency = 0.08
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
Interface.Plate("Frame", "Accent1", 0, 16, 40, 88, COLORS.Amber, 0, content)
Interface.Plate("Frame", "Accent2", 24, 16, 56, 88, COLORS.Amber, 0, content)
Interface.Label("Title", "ADMIN", 96, 8, 500, 104, HEAVY, COLORS.Bone, LEFT, content)
Interface.Label("Role", string.upper(role), 400, 62, 400, 32, BOLD, COLORS.Amber, LEFT, content)
local message = Interface.Label("Message", "", 640, 64, 850, 30, BOLD, COLORS.Amber, RIGHT, content)
message.TextTruncate = Enum.TextTruncate.AtEnd

local function makePage(name: string): Frame
	local page = makeFrame(name, 0, 0, 1490, 860, 1, content)
	page.Visible = false
	return page
end
local playersPage, flagsPage, gamePage, logPage = makePage("Players"), makePage("Flags"), makePage("Game"), makePage("Log")

----------------------------------------------------------------------
-- Ke server
----------------------------------------------------------------------

local sending = false
local function ask(name: string, a: any?, b: any?, c: any?, d: any?): (boolean, any)
	if sending then
		return false, nil
	end
	sending = true
	message.Text = "PLEASE WAIT"
	local ok, done, result = pcall(function()
		return remote:InvokeServer(name, a, b, c, d)
	end)
	sending = false
	if not ok then
		done, result = false, "NO ANSWER FROM THE SERVER"
	end
	message.Text = if typeof(result) == "string" then result else ""
	message.TextColor3 = if done then COLORS.Amber else COLORS.Enemy
	return done, result
end

-- Tekan dua kali; yang pertama hanya mengganti tulisannya
local function confirm(button: TextButton, title: TextLabel, action: () -> ())
	local pressedAt = -math.huge
	button.Activated:Connect(function()
		if os.clock() - pressedAt < CONFIRM_TIME then
			pressedAt = -math.huge
			action()
			return
		end
		pressedAt = os.clock()
		local current, text = pressedAt, title.Text
		title.Text = "PRESS AGAIN"
		task.delay(CONFIRM_TIME, function()
			if title.Text == "PRESS AGAIN" and (pressedAt == current or pressedAt < 0) then
				title.Text = text
			end
		end)
	end)
end

----------------------------------------------------------------------
-- Kiri: mencari pemain
----------------------------------------------------------------------

local searchBox = makeBox("Search", "USERNAME OR USER ID", 0, 150, 430, playersPage)
local search = makeButton("SearchButton", "SEARCH", 0, 216, 430, 60, 34, COLORS.Amber, COLORS.Ink, playersPage)
Interface.Label("Here", "IN THIS SERVER", 0, 296, 430, 24, BOLD, COLORS.Amber, LEFT, playersPage)
local hereList = makeList(0, 328, 440, 432, playersPage)

----------------------------------------------------------------------
-- Kanan: data pemain dan tindakan
----------------------------------------------------------------------

local card = makeFrame("Card", 470, 150, 1020, 620, 0.1, playersPage)
card.Visible = false
local empty = Interface.Label("Empty", "SEARCH FOR A PLAYER OR PICK ONE FROM THE LIST", 470, 430, 1020, 34, BOLD, COLORS.Bone, CENTER, playersPage)
local head = Instance.new("ImageLabel")
head.Name = "Headshot"
head.Position = UDim2.fromOffset(24, 24)
head.Size = UDim2.fromOffset(140, 140)
head.BackgroundColor3 = GRAY
head.BorderSizePixel = 0
head.Parent = card
local nameLabel = Interface.Label("PlayerName", "", 188, 22, 800, 48, HEAVY, COLORS.Bone, LEFT, card)
local whereLabel = Interface.Label("Where", "", 188, 78, 800, 26, BOLD, COLORS.Amber, LEFT, card)
local banLabel = Interface.Label("Ban", "", 188, 110, 800, 26, BOLD, COLORS.Bone, LEFT, card)
local crewLabel = Interface.Label("Crew", "", 188, 142, 800, 26, BOLD, COLORS.Bone, LEFT, card)
local stats: { [string]: TextLabel } = {}
local statX = 24
for index, name in { "LEVEL", "COINS", "RANK", "CASUAL K/D", "CASUAL WINS", "RANKED K/D", "RANKED WINS" } do
	local width = ({ 80, 150, 230, 130, 130, 130, 130 })[index]
	Interface.Label(name .. "Title", name, statX, 188, width - 6, 18, BOLD, COLORS.Amber, LEFT, card)
	stats[name] = Interface.Label(name, "", statX, 210, width - 6, 28, HEAVY, COLORS.Bone, LEFT, card)
	stats[name].TextTruncate = Enum.TextTruncate.AtEnd
	statX += width
end

local matchList = makeList(24, 336, 980, 270, card)
local moderate = makeFrame("Moderate", 24, 336, 972, 270, 1, card)
local resetCrew, resetCrewTitle = makeButton("ResetCrew", "RESET CREW NAME", 0, 0, 480, 60, 30, GRAY, COLORS.Bone, moderate)
local hideBoard, hideBoardTitle = makeButton("HideBoard", "", 492, 0, 480, 60, 30, GRAY, COLORS.Bone, moderate)
Interface.Label("CrewNote", "GIVES THE CREW A NEUTRAL NAME AND TAG", 8, 72, 470, 20, BOLD, COLORS.Bone, LEFT, moderate)
Interface.Label("BoardNote", "ALL PLAYER LEADERBOARDS", 500, 72, 470, 20, BOLD, COLORS.Bone, LEFT, moderate)
local form = makeFrame("Form", 24, 336, 972, 270, 1, card)
local reasons: { TextButton } = {}
for index = 1, #Config.Reasons do
	local button = makeButton("Reason" .. index, "", (index - 1) % 3 * 316, (index - 1) // 3 * 56, 320, 50, 21, GRAY, COLORS.Bone, form)
	button.Activated:Connect(function()
		picked.Reason = index
	end)
	reasons[index] = button
end
local days: { TextButton } = {}
for index, count in Config.BanDays do
	local text = if count == math.huge then "PERMANENT" elseif count == 1 then "1 DAY" else `{count} DAYS`
	local button = makeButton("Days" .. index, text, (index - 1) * 206, 112, 210, 50, 26, GRAY, COLORS.Bone, form)
	button.Visible = count <= power.BanDays
	button.Activated:Connect(function()
		picked.Days = index
	end)
	days[index] = button
end
local amountBox = makeBox("Amount", "AMOUNT", 0, 112, 300, form)
local repeatBox = makeBox("Repeat", "TYPE THE AMOUNT AGAIN", 316, 112, 400, form)
local noteBox = makeBox("Note", "NOTE FOR ADMINS", 0, 176, 640, form)
local send, sendTitle = makeButton("Send", "", 660, 176, 312, 80, 38, COLORS.Enemy, COLORS.Ink, form)

local function paint(button: TextButton, on: boolean)
	-- Panel lebar tersusun dari potongan
	for _, piece in button:GetChildren() do
		if piece.Name == "Piece" then
			(piece :: Frame).BackgroundColor3 = if on then COLORS.Amber else GRAY
		end
	end
	button.BackgroundColor3 = if on then COLORS.Amber else GRAY
	;(button:FindFirstChild("Title") :: TextLabel).TextColor3 = if on then COLORS.Ink else COLORS.Bone
end

local function amountOf(box: TextBox): number?
	return tonumber((string.gsub(box.Text, "[,%s]", "")))
end

local tabs: { [string]: TextButton } = {}
local function updateForm()
	matchList.Visible, moderate.Visible = mode == "Matches", mode == "Moderate"
	form.Visible = mode ~= "" and not matchList.Visible and not moderate.Visible
	for name, button in tabs do
		paint(button, name == mode)
	end
	local list = if mode == "Coins" then Config.CoinReasons elseif mode == "Unban" then {} else Config.Reasons
	for index, button in reasons do
		button.Visible = list[index] ~= nil
		;(button:FindFirstChild("Title") :: TextLabel).Text = string.upper(list[index] or "")
		paint(button, picked.Reason == index)
	end
	for index, button in days do
		button.Visible = mode == "Ban" and Config.BanDays[index] <= power.BanDays
		paint(button, picked.Days == index)
	end
	local amount = amountOf(amountBox)
	;(amountBox.Parent :: Frame).Visible = mode == "Coins"
	;(repeatBox.Parent :: Frame).Visible = mode == "Coins" and amount ~= nil and math.abs(amount) > Config.ConfirmCoins
	if sendTitle.Text ~= "PRESS AGAIN" then
		sendTitle.Text = if mode ~= "Coins" then string.upper(mode) elseif amount and amount < 0 then "TAKE COINS" else "SEND COINS"
	end
end
local function openForm(name: string)
	mode = if mode == name then "" else name
	picked.Reason, picked.Days = 0, 0
	amountBox.Text, repeatBox.Text, noteBox.Text = "", "", ""
	sendTitle.Text = ""
	updateForm()
end
for _, button in reasons do
	button.Activated:Connect(updateForm)
end
for _, button in days do
	button.Activated:Connect(updateForm)
end
amountBox:GetPropertyChangedSignal("Text"):Connect(updateForm)

local function comma(value: number): string
	local text = tostring(math.floor(value))
	return (string.gsub(string.gsub(string.reverse(text), "(%d%d%d)", "%1,"):reverse(), "^,", ""))
end
local function ratio(record: any): string
	return string.format("%.2f", record.Kills / math.max(record.Deaths, 1))
end

local find: (string) -> ()
local function render()
	local target = shown
	card.Visible = target ~= nil
	empty.Visible = target == nil
	if not target then
		return
	end
	head.Image = `rbxthumb://type=AvatarHeadShot&id={target.Id}&w=150&h=150`
	nameLabel.Text = if target.Role then `{target.Name}  ({string.upper(target.Role)})` else target.Name
	whereLabel.Text = `ID {target.Id}   {if target.Place then `ONLINE: {string.upper(target.Place)}` else "OFFLINE"}`
	local ban = target.Ban
	banLabel.Text = if ban
		then `BANNED {if ban.Until < 0 then "PERMANENTLY" else `UNTIL {os.date("!%Y-%m-%d %H:%M", ban.Until)} UTC`}: {string.upper(ban.Reason)}`
		elseif target.BanKnown then "NOT BANNED"
		else "BAN HISTORY NOT AVAILABLE"
	banLabel.TextColor3 = if ban then COLORS.Enemy else COLORS.Bone
	crewLabel.Text = if not target.Data then "NO SAVED DATA" elseif target.Crew then `CREW: {target.Crew}` else "NO CREW"
	local data = target.Data
	local values: { [string]: string } = {}
	if data then
		values = {
			LEVEL = tostring((Rewards.LevelOf(data.XP))),
			COINS = comma(data.Coins),
			RANK = `{Ranked.TitleOf(if data.Ranked.Played >= Ranked.Placement then data.Ranked.Rating else nil)} ({data.Ranked.Rating})`,
			["CASUAL K/D"] = ratio(data.Casual),
			["CASUAL WINS"] = `{data.Casual.Wins} / {data.Casual.Matches}`,
			["RANKED K/D"] = ratio(data.Ranked),
			["RANKED WINS"] = `{data.Ranked.Wins} / {data.Ranked.Matches}`,
		}
	end
	for name, label in stats do
		label.Text = values[name] or "-"
	end
	hideBoardTitle.Text = if data and data.Hidden then "SHOW ON LEADERBOARDS" else "HIDE FROM LEADERBOARDS"
	clear(matchList)
	local recent = if data then data.Ranked.Recent else {}
	if #recent == 0 then
		Interface.Label("Empty", "NO RECENT RANKED MATCHES", 0, 0, 960, 28, BOLD, COLORS.Bone, LEFT, matchList)
	end
	for order, match in recent do
		local row = makeFrame("Match", 0, 0, 960, 56, 0.6, matchList)
		row.LayoutOrder = order
		Interface.Label("At", os.date("!%Y-%m-%d %H:%M", match.At) :: string, 16, 16, 260, 24, BOLD, COLORS.Bone, LEFT, row)
		Interface.Label("Outcome", string.upper(match.Outcome), 300, 14, 120, 28, HEAVY, COLORS.Amber, LEFT, row)
		Interface.Label("Change", string.format("%+d RATING", match.Change), 430, 14, 200, 28, HEAVY, COLORS.Bone, LEFT, row)
		if power.Manage then
			local cancel, title = makeButton("Cancel", "CANCEL RESULT", 690, 4, 262, 48, 24, COLORS.Enemy, COLORS.Ink, row)
			confirm(cancel, title, function()
				if ask("CancelMatch", target.Id, match.Id) then
					-- Dihitung di sini juga, karena data di server lain baru berubah beberapa saat lagi
					table.remove(recent, table.find(recent, match))
					data.Ranked.Rating -= match.Change
					data.Ranked.Matches -= 1
					data.Ranked.Wins -= if match.Outcome == "Win" then 1 else 0
					render()
				end
			end)
		end
	end
end

function find(text: string)
	local done, result = ask("Find", text)
	if done then
		if not shown or shown.Id ~= result.Id then
			mode = ""
		end
		shown = result
		render()
		updateForm()
	end
end
search.Activated:Connect(function()
	find(searchBox.Text)
end)
searchBox.FocusLost:Connect(function(enter)
	if enter then
		find(searchBox.Text)
	end
end)

confirm(send, sendTitle, function()
	local target = shown
	if not target then
		return
	end
	local done, result, note = false, nil :: any, noteBox.Text
	if mode == "Kick" then
		done, result = ask("Kick", target.Id, picked.Reason, note)
	elseif mode == "Ban" then
		done, result = ask("Ban", target.Id, picked.Days, picked.Reason, note)
	elseif mode == "Unban" then
		done, result = ask("Unban", target.Id, note)
	else
		local amount = amountOf(amountBox)
		if amount and math.abs(amount) > Config.ConfirmCoins and amountOf(repeatBox) ~= amount then
			message.Text, message.TextColor3 = "TYPE THE SAME AMOUNT TWICE", COLORS.Enemy
			return
		end
		done, result = ask("Coins", target.Id, amount, picked.Reason, note)
	end
	if done then
		openForm("")
		find(tostring(target.Id)) -- memperbarui datanya
		message.Text = result
	end
end)

confirm(resetCrew, resetCrewTitle, function()
	local target = shown
	if target then
		local done, result = ask("ResetCrew", target.Id)
		resetCrewTitle.Text = "RESET CREW NAME"
		if done then
			find(tostring(target.Id))
			message.Text = result
		end
	end
end)
confirm(hideBoard, hideBoardTitle, function()
	local target = shown
	if target and target.Data then
		if ask("HideBoard", target.Id, not target.Data.Hidden) then
			target.Data.Hidden = not target.Data.Hidden
		end
		render()
	end
end)

local setOpen: (boolean) -> ()
local function addTab(name: string, text: string, order: number, allowed: boolean)
	if allowed then
		tabs[name] = makeButton(name, text, 24 + (order - 1) * 138, 262, 144, 56, 21, GRAY, COLORS.Bone, card)
		tabs[name].Activated:Connect(function()
			if name ~= "Spectate" then
				openForm(name)
			elseif shown and ask("Spectate", shown.Id) then
				setOpen(false)
			end
		end)
	end
end
addTab("Spectate", "SPECTATE", 1, true)
addTab("Kick", "KICK", 2, true)
addTab("Ban", "BAN", 3, true)
addTab("Unban", "UNBAN", 4, power.Unban)
addTab("Coins", "COINS", 5, power.CoinsPerDay > 0)
addTab("Moderate", "MODERATE", 6, power.Moderate)
addTab("Matches", "MATCHES", 7, true)
updateForm()

local function refreshHere()
	clear(hereList)
	for order, other in Players:GetPlayers() do
		local row = makeButton("Player", "", 0, 0, 425, 48, 26, GRAY, COLORS.Bone, hereList)
		row.LayoutOrder = order
		local title = row:FindFirstChild("Title") :: TextLabel
		title.Text = other.Name
		row.Activated:Connect(function()
			find(tostring(other.UserId))
		end)
	end
end
Players.PlayerAdded:Connect(function()
	if panel.Visible then
		refreshHere()
	end
end)
Players.PlayerRemoving:Connect(function()
	task.wait()
	if panel.Visible then
		refreshHere()
	end
end)

----------------------------------------------------------------------
-- Tanda otomatis
----------------------------------------------------------------------

local showPage: (Frame) -> ()
local flagList = makeList(0, 150, 1490, 616, flagsPage)
local function since(at: number): string
	local seconds = math.max(0, os.time() - at)
	return if seconds < 3600 then `{seconds // 60} MIN AGO` elseif seconds < 86400 then `{seconds // 3600} H AGO` else `{seconds // 86400} D AGO`
end
local function readFlags()
	local done, list = ask("Flags")
	if not done then
		return
	end
	clear(flagList)
	message.Text = if #list == 0 then "NO FLAGS" else "FLAGS ARE HINTS, NOT PROOF. WATCH FIRST"
	for order, flag in list do
		local reasons = {}
		for kind, info in flag.Kinds do
			table.insert(reasons, `{string.upper(kind)} x{info.Count}: {info.Note}`)
		end
		table.sort(reasons)
		local row = makeFrame("Flag", 0, 0, 1475, 72, 0.1, flagList)
		row.LayoutOrder = order
		Interface.Label("PlayerName", flag.Name, 16, 8, 380, 28, HEAVY, COLORS.Bone, LEFT, row)
		Interface.Label("Where", `{flag.Server}   {since(flag.At)}`, 16, 42, 380, 21, BOLD, Color3.fromRGB(170, 168, 162), LEFT, row)
		local detail = Interface.Label("Reasons", table.concat(reasons, "   "), 410, 23, 640, 26, BOLD, COLORS.Amber, LEFT, row)
		detail.TextTruncate = Enum.TextTruncate.AtEnd
		makeButton("View", "VIEW", 1060, 8, 200, 56, 28, GRAY, COLORS.Bone, row).Activated:Connect(function()
			showPage(playersPage)
			find(tostring(flag.Id))
		end)
		if power.Moderate then
			local button, title = makeButton("Clear", "CLEAR", 1266, 8, 200, 56, 24, GRAY, COLORS.Bone, row)
			confirm(button, title, function()
				if ask("ClearFlags", flag.Id) then
					row:Destroy()
				end
			end)
		end
	end
end

----------------------------------------------------------------------
-- Sakelar fitur dan pengumuman
----------------------------------------------------------------------

if power.Manage then
	for index, feature in Config.Switches do
		local y = 150 + (index - 1) * 84
		Interface.Label(feature.Id, string.upper(feature.Id), 0, y + 14, 200, 34, HEAVY, COLORS.Bone, LEFT, gamePage)
		local attribute = "Switch_" .. feature.Id
		for position, state in feature.States do
			local text = if state == "Default" and #feature.States == 2 then "ON" else string.upper(state)
			local button, title = makeButton(feature.Id .. state, text, 200 + (position - 1) * 176, y, 184, 62, 26, GRAY, COLORS.Bone, gamePage)
			local function update()
				paint(button, (workspace:GetAttribute(attribute) or "Default") == state)
			end
			workspace:GetAttributeChangedSignal(attribute):Connect(update)
			update()
			confirm(button, title, function()
				ask("Switch", index, state)
				title.Text = text
			end)
		end
	end
	for index, text in {
		`RANKED DEFAULT: OPENS AT {Ranked.OpenAt} PLAYERS ONLINE, CLOSES BELOW {Ranked.CloseBelow}`,
		"RANKED OPEN: ANY NUMBER OF PLAYERS ONLINE",
		"OTHER SERVERS FOLLOW WITHIN 30 SECONDS. RUNNING MATCHES FINISH",
	} do
		Interface.Label("Note" .. index, text, 0, 580 + (index - 1) * 30, 740, 20, BOLD, COLORS.Bone, LEFT, gamePage)
	end
end
if power.Moderate then
	local x = if power.Manage then 800 else 0
	Interface.Label("AnnounceTitle", "ANNOUNCEMENT TO ALL SERVERS", x, 158, 690, 24, BOLD, COLORS.Amber, LEFT, gamePage)
	local box = makeBox("Announce", `UP TO {Config.NoteLength} LETTERS`, x, 194, 690, gamePage)
	local button, title = makeButton("SendAnnouncement", "SEND", x, 262, 330, 62, 34, COLORS.Amber, COLORS.Ink, gamePage)
	confirm(button, title, function()
		if ask("Announce", box.Text) then
			box.Text = ""
		end
		title.Text = "SEND"
	end)
end

----------------------------------------------------------------------
-- Log
----------------------------------------------------------------------

local dayLabel = Interface.Label("Day", "", 250, 158, 990, 40, HEAVY, COLORS.Amber, CENTER, logPage)
local older = makeButton("Older", "OLDER", 0, 150, 220, 56, 30, GRAY, COLORS.Bone, logPage)
local newer = makeButton("Newer", "NEWER", 1270, 150, 220, 56, 30, GRAY, COLORS.Bone, logPage)
local logList = makeList(0, 224, 1490, 546, logPage)
local function readLog(ago: number)
	if ago < 0 or ago >= Config.LogDays then
		return
	end
	local done, list = ask("Log", ago)
	if not done then
		return
	end
	logDay = ago
	dayLabel.Text = `{os.date("!%Y-%m-%d", os.time() - ago * 86400)} (UTC)`
	clear(logList)
	message.Text = if #list == 0 then "NOTHING ON THIS DAY" else ""
	for order, entry in list do
		local row = makeFrame("Entry", 0, 0, 1475, 66, 0.1, logList)
		row.LayoutOrder = order
		Interface.Label("Time", os.date("!%H:%M", entry.At) :: string, 16, 8, 80, 24, BOLD, COLORS.Bone, LEFT, row)
		Interface.Label("Do", entry.Do, 110, 8, 380, 24, HEAVY, COLORS.Amber, LEFT, row)
		Interface.Label("Who", `{entry.By}{if entry.To then `  >  {entry.To} ({entry.ToId})` else ""}`, 500, 8, 960, 24, BOLD, COLORS.Bone, LEFT, row)
		local detail = Interface.Label("Detail", `{entry.Server}   {entry.Reason or ""}   {entry.Note or ""}`, 110, 36, 1350, 21, BOLD, Color3.fromRGB(170, 168, 162), LEFT, row)
		detail.TextTruncate = Enum.TextTruncate.AtEnd
	end
end
older.Activated:Connect(function()
	readLog(logDay + 1)
end)
newer.Activated:Connect(function()
	readLog(logDay - 1)
end)

----------------------------------------------------------------------
-- Membuka menu
----------------------------------------------------------------------

-- Di bawah, karena bagian atas layar HP tertutup bar Roblox
local pages: { [Frame]: TextButton } = {}
local pageCount = 0
function showPage(page: Frame)
	for other, button in pages do
		other.Visible = other == page
		paint(button, other == page)
	end
	message.Text = ""
end
local function addPage(page: Frame, allowed: boolean, onOpen: (() -> ())?)
	if allowed then
		local button = makeButton(page.Name .. "Tab", string.upper(page.Name), pageCount * 300, 782, 290, 64, 34, GRAY, COLORS.Bone, content)
		pages[page] = button
		pageCount += 1
		button.Activated:Connect(function()
			showPage(page)
			if onOpen then
				onOpen()
			end
		end)
	end
end
addPage(playersPage, true)
addPage(flagsPage, true, readFlags)
addPage(gamePage, power.Moderate)
addPage(logPage, power.Log, function()
	readLog(0)
end)
showPage(playersPage)

function setOpen(open: boolean)
	if open and ((player:GetAttribute("MenuOpen") and not watched) or player:GetAttribute("InRange")) then
		return
	end
	panel.Visible = open
	player:SetAttribute("MenuOpen", open or watched ~= nil)
	if open then
		refreshHere()
	end
end
makeButton("Close", "CLOSE", 1200, 782, 290, 64, 36, COLORS.Ink, COLORS.Bone, content).Activated:Connect(function()
	setOpen(false)
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == KEY and not processed then
		setOpen(not panel.Visible)
	end
end)

-- Tombol pembuka untuk layar sentuh, dan bar saat menonton
local hud = Instance.new("ScreenGui")
hud.Name = "AdminHud"
hud.ResetOnSpawn = false
hud.DisplayOrder = 25
local opener = Instance.new("Frame")
opener.Name = "Opener"
opener.AnchorPoint = Vector2.new(0.5, 0)
opener.Position = UDim2.new(0.5, 0, 0, 0)
opener.Size = UDim2.fromOffset(150, 40)
opener.BackgroundTransparency = 1
opener.Parent = hud
Interface.Fit(opener, 1920, 1080, 0.6)
makeButton("Open", "ADMIN", 0, 0, 150, 40, 24, COLORS.Ink, COLORS.Amber, opener).Activated:Connect(function()
	setOpen(true)
end)
local bar = makeFrame("Watching", 0, 0, 640, 84, 0.1, hud)
bar.AnchorPoint = Vector2.new(0.5, 1)
bar.Position = UDim2.new(0.5, 0, 1, -28)
bar.Visible = false
Interface.Fit(bar, 1920, 1080, 0.5)
Interface.Label("Title", "WATCHING (HIDDEN)", 20, 10, 400, 20, BOLD, COLORS.Amber, LEFT, bar)
local watchedName = Interface.Label("Name", "", 20, 36, 420, 36, HEAVY, COLORS.Bone, LEFT, bar)
watchedName.TextTruncate = Enum.TextTruncate.AtEnd
local stop = makeButton("Stop", "STOP", 450, 12, 180, 60, 34, COLORS.Enemy, COLORS.Ink, bar)
stop.Activated:Connect(function()
	ask("Stop")
end)
local function updateHud()
	hud.Enabled = not panel.Visible and (watched ~= nil or not player:GetAttribute("MenuOpen"))
	opener.Visible = UserInputService.PreferredInput == Enum.PreferredInput.Touch
end
player:GetAttributeChangedSignal("MenuOpen"):Connect(updateHud)
panel:GetPropertyChangedSignal("Visible"):Connect(updateHud)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateHud)
updateHud()
hud.Parent = player:WaitForChild("PlayerGui")

----------------------------------------------------------------------
-- Kamera penonton: di belakang bahu pemain itu, mengikuti arah bidikannya
----------------------------------------------------------------------

local aim = CFrame.identity
local function follow(deltaTime: number)
	local character = watched and watched.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not panel.Visible then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default -- tombol STOP harus bisa ditekan
		UserInputService.MouseIconEnabled = true
	end
	if not (watched and root and humanoid) then
		return
	end
	watchedName.Text = `{watched.Name}   {math.ceil(root:GetAttribute("Health") or 0)} HP`
	local seat = humanoid.SeatPart
	local look = root.CFrame.LookVector
	local yaw = math.atan2(-look.X, -look.Z) + (if seat then math.rad(humanoid:GetAttribute("AimYaw") or 0) else 0)
	aim = aim:Lerp(CFrame.fromOrientation(math.rad(humanoid:GetAttribute("AimPitch") or 0), yaw, 0), 1 - math.exp(-15 * deltaTime))
	local pivot = CFrame.new(root.Position + EYE) * aim
	local offset = pivot:VectorToWorldSpace(if seat then CAR_VIEW else VIEW)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = if seat then { character :: Instance, seat.Parent :: Instance } else { character :: Instance }
	params.RespectCanCollide = true
	local hit = workspace:Raycast(pivot.Position, offset, params)
	local camera = workspace.CurrentCamera :: Camera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = pivot.Rotation + pivot.Position + (if hit then offset * math.max(0, hit.Distance - 0.5) / offset.Magnitude else offset)
end
;(ReplicatedStorage.Remotes:WaitForChild("AdminWatch") :: RemoteEvent).OnClientEvent:Connect(function(target: Player?)
	if target and not watched then
		RunService:BindToRenderStep("AdminWatch", Enum.RenderPriority.Camera.Value + 6, follow)
	elseif not target and watched then
		RunService:UnbindFromRenderStep("AdminWatch")
		;(workspace.CurrentCamera :: Camera).CameraType = Enum.CameraType.Custom
	end
	watched = target
	player:SetAttribute("MenuOpen", target ~= nil or panel.Visible)
	bar.Visible = target ~= nil
	updateHud()
end)
