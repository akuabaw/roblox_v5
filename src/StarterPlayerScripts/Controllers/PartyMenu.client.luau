--!strict
-- Layar lobby (pilih mode dan party), slot party di HUD, dan pop up undangan (party dan crew). Isi party dari Services.Party
-- lewat remote "Party".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")
local TeleportService = game:GetService("TeleportService")
local UserInputService = game:GetService("UserInputService")

if workspace:GetAttribute("WeaponZone") == nil then
	return -- bukan Lobby
end

local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local Modes = require(ReplicatedStorage.Config.Modes)
local Ranked = require(ReplicatedStorage.Config:WaitForChild("Ranked"))
local RankLogo = require(ReplicatedStorage:WaitForChild("RankLogo"))
local Rules = require(ReplicatedStorage.Config.Rules)

local COLORS, HEAVY, BOLD = Interface.Colors, Interface.Heavy, Interface.Bold
local LEFT, CENTER, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local CARD_ORDER = { 3, 2, 4, 1, 5 } -- ketua di tengah, anggota berikutnya mengisi ke samping
local CARD_STEP, CARD_WIDTH, CARD_HEIGHT = 277, 384, 470

type Member = { UserId: number, Name: string, Level: number, Ready: boolean }
type State = { Mode: string, ModeId: string, Members: { Member }, Starting: boolean, Gap: number }

local player = Players.LocalPlayer
local remote = ReplicatedStorage.Remotes:WaitForChild("Party") :: RemoteEvent
local playRemote = ReplicatedStorage.Remotes:WaitForChild("Play") :: RemoteEvent
local state: State? = nil

local function makeImage(name: string, x: number, y: number, size: number, parent: Instance): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = name
	image.BackgroundTransparency = 1
	image.Position = UDim2.fromOffset(x, y)
	image.Size = UDim2.fromOffset(size, size)
	image.Parent = parent
	return image
end

local function headshot(userId: number): string
	return `rbxthumb://type=AvatarHeadShot&id={userId}&w=150&h=150`
end

local function makeButton(name: string, text: string, x: number, y: number, width: number, height: number, size: number, color: Color3, textColor: Color3, parent: Instance): (TextButton, TextLabel)
	local button = Interface.Plate("TextButton", name, x, y, width, height, color, if color == COLORS.Ink then 0.1 else 0, parent) :: TextButton
	return button, Interface.Label("Title", text, 0, (height - size) / 2, width, size, HEAVY, textColor, CENTER, button)
end

-- Layar party
local gui = Instance.new("ScreenGui")
gui.Name = "PartyMenu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 12
gui.ScreenInsets = Enum.ScreenInsets.None

local function makeLayer(name: string, transparency: number, order: number): (Frame, Frame)
	local layer = Instance.new("Frame")
	layer.Name = name
	layer.Size = UDim2.fromScale(1, 1)
	layer.BackgroundColor3 = COLORS.Shade
	layer.BackgroundTransparency = transparency
	layer.BorderSizePixel = 0
	layer.Active = true
	layer.Visible = false
	layer.ZIndex = order
	layer.Parent = gui
	local content = Instance.new("Frame")
	content.Name = "Content"
	content.AnchorPoint = Vector2.new(0.5, 0.5)
	content.Position = UDim2.fromScale(0.5, 0.5)
	content.Size = UDim2.fromOffset(1492, 860)
	content.BackgroundTransparency = 1
	content.Parent = layer
	Interface.Fit(content, 1600, 940, 0.3)
	Interface.Plate("Frame", "Accent1", 40, 16, 40, 88, COLORS.Amber, 0, content)
	Interface.Plate("Frame", "Accent2", 64, 16, 56, 88, COLORS.Amber, 0, content)
	return layer, content
end

gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local panel, content = makeLayer("Panel", 0.12, 1)
Interface.Label("Title", "LOBBY", 136, 8, 300, 104, HEAVY, COLORS.Bone, LEFT, content)
type Tab = { Mode: Modes.Mode, Button: TextButton, Label: TextLabel }
local tabs: { Tab } = {}
for index, mode in Modes.List do
	local tab = Interface.Plate("TextButton", mode.Id, 440 + (index - 1) * 238, 22, 250, 62, COLORS.Ink, 0.15, content) :: TextButton
	local label = Interface.Label("Title", mode.DisplayName, 0, 15, 250, 32, HEAVY, COLORS.Bone, CENTER, tab)
	tabs[index] = { Mode = mode, Button = tab, Label = label }
	-- Syarat Ranked yang belum terpenuhi, atau mode yang ditutup dari admin menu. Yang menolak tetap server (Queue.Refusal), dan
	-- alasannya tampil saat tab ini ditekan
	local lock = Interface.Label("Lock", "", 0, 40, 240, 16, BOLD, COLORS.Enemy, CENTER, tab)
	task.spawn(function()
		while true do
			local closed = workspace:GetAttribute("Switch_" .. mode.Id) == "Off"
			local reason = if mode.Id == "Ranked" then Ranked.LockOf(player) elseif closed then "CLOSED FOR NOW" else nil
			lock.Text = reason or ""
			label.Position = UDim2.fromOffset(0, if reason then 8 else 15)
			label.TextTransparency = if reason then 0.6 else 0
			task.wait(1)
		end
	end)
end
local description = Interface.Label("Description", "", 446, 96, 700, 24, BOLD, COLORS.Bone, LEFT, content)
description.TextTransparency = 0.25
local size = Interface.Label("Size", "", 1150, 44, 300, 44, HEAVY, COLORS.Bone, RIGHT, content)
local message = Interface.Label("Message", "", 0, 706, 1492, 26, BOLD, COLORS.Bone, CENTER, content)
local main, mainTitle = makeButton("Main", "START", 529, 746, 434, 104, 78, COLORS.Amber, COLORS.Ink, content)
main:SetAttribute("NoSound", true) -- dibaca Controllers/ButtonSound
local close = makeButton("Close", "BACK", 1222, 776, 270, 68, 38, COLORS.Ink, COLORS.Bone, content)
local leaveButton = makeButton("Leave", "LEAVE PARTY", 0, 776, 290, 68, 34, COLORS.Ink, COLORS.Enemy, content)

local pickLayer, pick = makeLayer("Invite", 0.05, 2)
pickLayer:GetPropertyChangedSignal("Visible"):Connect(function()
	content.Visible = not pickLayer.Visible -- isi party tidak tembus di belakang daftar undangan
end)

local function setOpen(open: boolean)
	if open == panel.Visible or (open and player:GetAttribute("MenuOpen")) then
		return
	end
	panel.Visible = open
	pickLayer.Visible = false
	player:SetAttribute("MenuOpen", open)
end

type Card = {
	Plate: TextButton, Body: ImageLabel, Name: TextLabel, Level: TextLabel, Status: TextLabel, Plus: TextLabel, Hint: TextLabel, Kick: TextButton,
	Rank: Frame, SetRank: (number?) -> (),
}
local cards: { Card } = {}
local openPick: () -> ()
for index = 1, Rules.TeamSize do
	local x = (CARD_ORDER[index] - 1) * CARD_STEP
	local plate = Interface.Plate("TextButton", "Slot" .. index, x, 140, CARD_WIDTH, CARD_HEIGHT, COLORS.Ink, 0.15, content) :: TextButton
	local kick = makeButton("Kick", "REMOVE", x + 20, 620, 200, 46, 24, COLORS.Ink, COLORS.Enemy, content)
	local rank, setRank = RankLogo.New(262, 50, 84, plate)
	cards[index] = {
		Plate = plate,
		Rank = rank,
		SetRank = setRank,
		Status = Interface.Label("Status", "", 100, 18, 270, 26, HEAVY, COLORS.Amber, CENTER, plate),
		Body = makeImage("Body", 12, 26, 360, plate),
		Name = Interface.Label("PlayerName", "", 20, 372, 280, 34, HEAVY, COLORS.Bone, CENTER, plate),
		Level = Interface.Label("Level", "", 10, 416, 280, 24, BOLD, COLORS.Bone, CENTER, plate),
		Plus = Interface.Label("Plus", "+", 0, 160, CARD_WIDTH, 100, HEAVY, COLORS.Bone, CENTER, plate),
		Hint = Interface.Label("Hint", "INVITE", 0, 268, CARD_WIDTH - 20, 28, BOLD, COLORS.Bone, CENTER, plate),
		Kick = kick,
	}
	cards[index].Name.TextTruncate = Enum.TextTruncate.AtEnd
	plate.Activated:Connect(function()
		if state and not state.Starting and not state.Members[index] then
			openPick()
		end
	end)
	kick.Activated:Connect(function()
		local member = state and state.Members[index]
		if member then
			remote:FireServer("Kick", member.UserId)
		end
	end)
end

local noticeId = 0
local function showNotice(text: string, color: Color3)
	noticeId += 1
	local current = noticeId
	message.Text = text
	message.TextColor3 = color
	task.delay(4, function()
		if noticeId == current then
			message.Text = ""
		end
	end)
end

local function render()
	if not state then
		return
	end
	local members, starting = state.Members, state.Starting
	local isLeader = members[1].UserId == player.UserId
	local allReady, meReady = true, false
	for _, tab in tabs do
		local selected = tab.Mode.Id == state.ModeId
		tab.Button.BackgroundColor3 = if selected then COLORS.Amber else COLORS.Ink
		tab.Button.BackgroundTransparency = if selected then 0 else 0.15
		tab.Label.TextColor3 = if selected then COLORS.Ink else COLORS.Bone
		if selected then
			description.Text = string.upper(tab.Mode.Description)
		end
	end
	description.TextColor3 = COLORS.Bone
	if state.Gap > 3 then
		description.Text = if state.Gap > Ranked.MaxGap then "RANKS ARE TOO FAR APART TO QUEUE TOGETHER" else "RANKS ARE FAR APART: WINS GIVE LESS RATING, LOSSES COST MORE"
		description.TextColor3 = COLORS.Enemy
	end
	size.Text = `PARTY {#members}/{Rules.TeamSize}`
	for index, card in cards do
		local member = members[index]
		local filled = member ~= nil
		card.Body.Visible, card.Name.Visible, card.Level.Visible, card.Status.Visible, card.Rank.Visible = filled, filled, filled, filled, filled
		card.Plus.Visible, card.Hint.Visible = not filled, not filled
		card.Plate.BackgroundTransparency = if filled then 0.1 else 0.45
		card.Kick.Visible = filled and isLeader and index > 1 and not starting
		if member then
			card.Body.Image = `rbxthumb://type=Avatar&id={member.UserId}&w=420&h=420`
			card.Name.Text = string.upper(member.Name)
			card.Name.TextColor3 = if member.UserId == player.UserId then COLORS.Amber else COLORS.Bone
			local other = Players:GetPlayerByUserId(member.UserId)
			card.SetRank(if other then other:GetAttribute("Rank") else nil)
			card.Level.Text = `LV {member.Level}`
			card.Status.Text = if index == 1 then "LEADER" elseif member.Ready then "READY" else "NOT READY"
			card.Status.TextColor3 = if member.Ready then COLORS.Amber else COLORS.Bone
			allReady = allReady and member.Ready
			meReady = meReady or (member.UserId == player.UserId and member.Ready)
		end
	end
	mainTitle.Text = if starting then "JOINING" elseif isLeader then "START" elseif meReady then "CANCEL" else "READY"
	-- Kuning = bisa ditekan sekarang
	local active = not starting and (if isLeader then allReady else not meReady)
	main.BackgroundColor3 = if active then COLORS.Amber else COLORS.Ink
	mainTitle.TextColor3 = if active then COLORS.Ink else COLORS.Bone
	leaveButton.Visible = #members > 1 and not starting
end

for _, tab in tabs do
	tab.Button.Activated:Connect(function()
		if not state or state.Starting or tab.Mode.Id == state.ModeId then
			return
		elseif state.Members[1].UserId ~= player.UserId then
			showNotice("ONLY THE LEADER CAN CHANGE THE MODE", COLORS.Bone)
		else
			TeleportService:SetTeleportSetting("LastMode", tab.Mode.Id)
			remote:FireServer("Create", tab.Mode.Id)
		end
	end)
end

main.Activated:Connect(function()
	if state then
		remote:FireServer(if state.Members[1].UserId == player.UserId then "Start" else "Ready")
	end
end)
leaveButton.Activated:Connect(function()
	remote:FireServer("Leave")
end)
close.Activated:Connect(function()
	-- Party berisi orang lain tetap jalan; sendirian berarti batal
	if state and #state.Members == 1 and not state.Starting then
		remote:FireServer("Leave")
	end
	setOpen(false)
end)

-- Daftar pemain yang bisa diundang: teman Roblox dulu
Interface.Label("Title", "INVITE", 136, 8, 700, 104, HEAVY, COLORS.Bone, LEFT, pick)
local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.Position = UDim2.fromOffset(246, 150)
list.Size = UDim2.fromOffset(1010, 580)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 8
list.ScrollBarImageColor3 = COLORS.Bone
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = pick
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 10)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list
local empty = Interface.Label("Empty", "NO OTHER PLAYERS HERE. INVITE YOUR ROBLOX FRIENDS", 0, 380, 1492, 40, HEAVY, COLORS.Bone, CENTER, pick)
local pickBack = makeButton("Back", "BACK", 1222, 776, 270, 68, 38, COLORS.Ink, COLORS.Bone, pick)
local roblox, robloxTitle = makeButton("Roblox", "ROBLOX FRIENDS", 0, 770, 340, 80, 38, COLORS.Ally, COLORS.Ink, pick)
pickBack.Activated:Connect(function()
	pickLayer.Visible = false
end)
roblox.Activated:Connect(function()
	local ok, allowed = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
	if ok and allowed then
		pcall(SocialService.PromptGameInvite, SocialService, player)
	else
		robloxTitle.Text = "NOT AVAILABLE"
		task.wait(1.5)
		robloxTitle.Text = "ROBLOX FRIENDS"
	end
end)

local friends: { [number]: boolean } = {}
local function isFriend(other: Player): boolean
	if friends[other.UserId] == nil then
		local ok, result = pcall(player.IsFriendsWith, player, other.UserId)
		friends[other.UserId] = ok and result
	end
	return friends[other.UserId]
end

local refreshId = 0
local function refreshPick()
	refreshId += 1
	local current = refreshId
	local others: { { Player: Player, Friend: boolean } } = {}
	for _, other in Players:GetPlayers() do
		local inParty = false
		for _, member in if state then state.Members else {} do
			inParty = inParty or member.UserId == other.UserId
		end
		if other ~= player and not inParty then
			table.insert(others, { Player = other, Friend = isFriend(other) })
		end
	end
	if refreshId ~= current then
		return -- daftar sudah dibuat ulang selama menunggu cek teman
	end
	for _, item in list:GetChildren() do
		if item:IsA("GuiObject") then
			item:Destroy()
		end
	end
	empty.Visible = #others == 0
	for index, entry in others do
		local other = entry.Player
		local row = Interface.Plate("Frame", other.Name, 0, 0, 990, 88, COLORS.Ink, 0.1, list)
		row.LayoutOrder = if entry.Friend then index else index + 1000
		makeImage("Headshot", 34, 8, 72, row).Image = headshot(other.UserId)
		Interface.Label("PlayerName", string.upper(other.DisplayName), 128, if entry.Friend then 14 else 26, 500, 36, HEAVY, COLORS.Bone, LEFT, row)
		if entry.Friend then
			Interface.Label("Friend", "FRIEND", 120, 56, 300, 20, BOLD, COLORS.Ally, LEFT, row)
		end
		local _, setRank = RankLogo.New(636, 12, 64, row)
		setRank(other:GetAttribute("Rank"))
		local button, text = makeButton("Send", "INVITE", 720, 14, 230, 60, 32, COLORS.Amber, COLORS.Ink, row)
		button.Activated:Connect(function()
			if text.Text == "INVITE" then
				remote:FireServer("Invite", other)
				text.Text = "SENT"
				button.BackgroundColor3, text.TextColor3 = COLORS.Shade, COLORS.Bone
				task.wait(5)
				text.Text = "INVITE"
				button.BackgroundColor3, text.TextColor3 = COLORS.Amber, COLORS.Ink
			end
		end)
	end
end
function openPick()
	pickLayer.Visible = true
	refreshPick()
end
local function refreshIfOpen()
	if pickLayer.Visible then
		task.defer(refreshPick)
	end
end
Players.PlayerAdded:Connect(refreshIfOpen)
Players.PlayerRemoving:Connect(refreshIfOpen)

-- Pop up undangan, tampil di atas apa pun
local popupGui = Instance.new("ScreenGui")
popupGui.Name = "PartyInvite"
popupGui.ResetOnSpawn = false
popupGui.DisplayOrder = 20
local popup = Instance.new("Frame")
popup.Name = "Popup"
popup.AnchorPoint = Vector2.new(0.5, 0)
popup.Position = UDim2.new(0.5, 0, 0, 24)
popup.Size = UDim2.fromOffset(700, 196)
popup.BackgroundTransparency = 1
popup.Visible = false
popup.Parent = popupGui
Interface.Fit(popup, 1920, 1080, 0.6)
Interface.Plate("Frame", "Plate", 0, 0, 700, 184, COLORS.Ink, 0.04, popup)
Interface.Plate("Frame", "Portrait", 0, 0, 200, 184, COLORS.Amber, 0, popup)
local popupHead = makeImage("Headshot", 26, 20, 148, popup)
local popupName = Interface.Label("PlayerName", "", 218, 20, 440, 42, HEAVY, COLORS.Bone, LEFT, popup)
popupName.TextTruncate = Enum.TextTruncate.AtEnd
local popupText = Interface.Label("Text", "", 208, 66, 440, 24, BOLD, COLORS.Bone, LEFT, popup)
local accept, acceptTitle = makeButton("Accept", "ACCEPT", 178, 104, 250, 60, 34, COLORS.Amber, COLORS.Ink, popup)
local deny, denyTitle = makeButton("Deny", "DENY", 424, 104, 240, 60, 34, COLORS.Shade, COLORS.Bone, popup)
deny.BackgroundColor3, deny.BackgroundTransparency = COLORS.Bone, 0.8
local timer = Instance.new("Frame")
timer.Name = "Timer"
timer.Position = UDim2.fromOffset(0, 188)
timer.BackgroundColor3 = COLORS.Amber
timer.BorderSizePixel = 0
timer.Parent = popup

type Invite = { Remote: RemoteEvent, UserId: number, Name: string, Text: string, Time: number, ExpiresAt: number }
local invites: { Invite } = {} -- yang pertama sedang tampil; undangan party dan crew bisa datang bersamaan
local function showInvite()
	while invites[1] and invites[1].ExpiresAt <= os.clock() do
		table.remove(invites, 1) -- server yang memberi tahu pengundang
	end
	local invite = invites[1]
	popup.Visible = invite ~= nil
	if invite then
		local keyboard = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		popupHead.Image = headshot(invite.UserId)
		popupName.Text = string.upper(invite.Name)
		popupText.Text = invite.Text
		acceptTitle.Text = if keyboard then "ACCEPT  Y" else "ACCEPT"
		denyTitle.Text = if keyboard then "DENY  N" else "DENY"
	end
end
local function addInvite(source: RemoteEvent, value: any, text: string)
	table.insert(invites, { Remote = source, UserId = value.UserId, Name = value.From or value.Name, Text = text, Time = value.Time, ExpiresAt = os.clock() + value.Time })
	showInvite()
end
local function respond(value: boolean)
	local invite = table.remove(invites, 1)
	if invite then
		invite.Remote:FireServer("Respond", value)
		showInvite()
	end
end
accept.Activated:Connect(function()
	respond(true)
end)
deny.Activated:Connect(function()
	respond(false)
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.Y then
		respond(true)
	elseif not processed and input.KeyCode == Enum.KeyCode.N then
		respond(false)
	end
end)
RunService.Heartbeat:Connect(function()
	local invite = invites[1]
	if invite then
		local left = invite.ExpiresAt - os.clock()
		timer.Size = UDim2.fromOffset(654 * math.clamp(left / invite.Time, 0, 1), 6)
		if left <= 0 then
			showInvite()
		end
	end
end)

-- HUD: lima slot party di atas tombol Play. Slot kosong langsung membuka daftar undangan
local hud = Instance.new("ScreenGui")
hud.Name = "PartyHud"
hud.ResetOnSpawn = false
hud.DisplayOrder = 1
local rowHolder = Instance.new("Frame")
rowHolder.Name = "Row"
rowHolder.AnchorPoint = Vector2.one
rowHolder.Position = UDim2.new(1, -28, 1, -28)
rowHolder.Size = UDim2.fromOffset(500, 230) -- 120 terbawah tempat tombol Play
rowHolder.BackgroundTransparency = 1
rowHolder.Parent = hud
Interface.Fit(rowHolder, 1920 / Interface.LobbyScale, 1080 / Interface.LobbyScale, 0.5)
local rowTitle = Interface.Label("Title", "", 48, 0, 300, 24, HEAVY, COLORS.Bone, LEFT, rowHolder)
rowTitle.TextStrokeTransparency = 0.5
local wantPick = false
local slots: { { Head: ImageLabel, Plus: TextLabel } } = {}
for index = 1, Rules.TeamSize do
	local slot = Interface.Plate("TextButton", "Slot" .. index, 30 + (index - 1) * 90, 32, 110, 78, COLORS.Ink, 0.12, rowHolder) :: TextButton
	slots[index] = {
		Head = makeImage("Headshot", 21, 5, 68, slot),
		Plus = Interface.Label("Plus", "+", 0, 18, 110, 42, HEAVY, COLORS.Bone, CENTER, slot),
	}
	slot.Activated:Connect(function()
		wantPick = index > (if state then #state.Members else 1)
		local last = TeleportService:GetTeleportSetting("LastMode")
		remote:FireServer("Create", if state then state.ModeId elseif type(last) == "string" then last else "Casual")
	end)
end
local function renderHud()
	local members = if state then state.Members else { { UserId = player.UserId } }
	rowTitle.Text = `PARTY {#members}/{Rules.TeamSize}`
	for index, slot in slots do
		local member = members[index]
		slot.Head.Visible, slot.Plus.Visible = member ~= nil, member == nil
		if member then
			slot.Head.Image = headshot(member.UserId)
		end
	end
end
renderHud()
local function updateHud()
	hud.Enabled = not player:GetAttribute("MenuOpen") and not player:GetAttribute("InRange") and not player:GetAttribute("InArena") and UserInputService.PreferredInput ~= Enum.PreferredInput.Touch
end
player:GetAttributeChangedSignal("MenuOpen"):Connect(updateHud)
player:GetAttributeChangedSignal("InRange"):Connect(updateHud)
player:GetAttributeChangedSignal("InArena"):Connect(updateHud)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateHud)
updateHud()

-- Undangan diterima saat menu lain terbuka: layar party muncul begitu menu itu ditutup
local openWhenFree = false
player:GetAttributeChangedSignal("MenuOpen"):Connect(function()
	if openWhenFree and not player:GetAttribute("MenuOpen") then
		openWhenFree = false
		task.defer(setOpen, state ~= nil)
	end
end)

remote.OnClientEvent:Connect(function(kind: string, value: any)
	if kind == "State" then
		state = value
		if state then
			render()
		else
			setOpen(false)
		end
		renderHud()
		refreshIfOpen()
	elseif kind == "Open" then
		openWhenFree = not panel.Visible and player:GetAttribute("MenuOpen") == true
		setOpen(true)
		if wantPick and panel.Visible then
			openPick()
		end
		wantPick = false
	elseif kind == "Notice" then
		showNotice(value, COLORS.Bone)
	elseif kind == "Invite" then
		addInvite(remote, value, `INVITED YOU TO PLAY {value.Mode}`)
	end
end)
local crewRemote = ReplicatedStorage.Remotes:WaitForChild("Crew") :: RemoteEvent
crewRemote.OnClientEvent:Connect(function(kind: string, value: any)
	if kind == "Invite" then
		addInvite(crewRemote, value, `INVITED YOU TO JOIN {value.Crew}`)
	end
end)
playRemote.OnClientEvent:Connect(function(_, reason: string?)
	showNotice(reason or "COULDN'T JOIN. PLEASE TRY AGAIN.", COLORS.Enemy)
end)
for _, name in { "InArena", "QueuedAt" } do
	player:GetAttributeChangedSignal(name):Connect(function()
		if player:GetAttribute(name) or name == "InArena" then
			setOpen(false)
		end
	end)
end

local playerGui = player:WaitForChild("PlayerGui")
gui.Parent = playerGui
hud.Parent = playerGui
popupGui.Parent = playerGui
