--!strict
-- Penanda antre di Lobby: lama mencari, jumlah pemain di antrean semua server, dan tombol batal. Untuk Ranked juga layar ACCEPT.
-- Dibaca dari attribute pemain yang diisi ServerScriptService/Queue, RankedAccept, dan Services/Matchmaking.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local RankLogo = require(ReplicatedStorage:WaitForChild("RankLogo"))
local Rules = require(ReplicatedStorage.Config.Rules)

local COLORS, HEAVY, BOLD = Interface.Colors, Interface.Heavy, Interface.Bold
local LEFT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center

local player = Players.LocalPlayer
local leaveQueue = ReplicatedStorage.Remotes:WaitForChild("LeaveQueue") :: RemoteEvent
local acceptMatch = ReplicatedStorage.Remotes:WaitForChild("AcceptMatch") :: RemoteEvent

local function makeGui(name: string, order: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.DisplayOrder = order
	gui.Enabled = false
	return gui
end

local function makeGroup(name: string, anchor: Vector2, position: UDim2, width: number, height: number, minimum: number, parent: Instance): Frame
	local group = Instance.new("Frame")
	group.Name = name
	group.AnchorPoint = anchor
	group.Position = position
	group.Size = UDim2.fromOffset(width, height)
	group.BackgroundTransparency = 1
	group.Parent = parent
	Interface.Fit(group, 1920, 1080, minimum)
	return group
end

local gui = makeGui("QueueHud", 13) -- tetap terlihat di atas menu party
local group = makeGroup("Queue", Vector2.new(1, 0), UDim2.new(1, -28, 0.185, 0), 430, 92, 0.6, gui)
Interface.Plate("Frame", "Accent", 0, 0, 44, 92, COLORS.Amber, 0, group)
Interface.Plate("Frame", "Plate", 24, 0, 280, 92, COLORS.Ink, 0.1, group)
local title = Interface.Label("Title", "", 64, 14, 230, 36, HEAVY, COLORS.Bone, LEFT, group)
local count = Interface.Label("Count", "", 56, 56, 230, 22, BOLD, COLORS.Bone, LEFT, group)
local cancel = Interface.Plate("TextButton", "Cancel", 286, 0, 144, 92, COLORS.Ink, 0.1, group) :: TextButton
Interface.Label("Title", "CANCEL", 0, 22, 144, 30, HEAVY, COLORS.Enemy, CENTER, cancel)
local key = Interface.Label("Key", "BACKSPACE", 0, 56, 136, 16, BOLD, COLORS.Bone, CENTER, cancel)

-- Layar ACCEPT. Tidak membuka kursor, supaya yang sedang main FFA tidak terganggu; di PC cukup tekan Enter
local foundGui = makeGui("RankedFound", 21)
local found = makeGroup("Found", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.36), 760, 270, 0.6, foundGui)
Interface.Plate("Frame", "Plate", 0, 0, 760, 260, COLORS.Ink, 0.04, found)
local _, setRank = RankLogo.New(72, 36, 180, found, true)
Interface.Label("Title", "RANKED MATCH FOUND", 288, 30, 430, 46, HEAVY, COLORS.Bone, LEFT, found)
local accepted = Interface.Label("Accepted", "", 276, 84, 420, 26, BOLD, COLORS.Bone, LEFT, found)
local accept = Interface.Plate("TextButton", "Accept", 252, 132, 420, 96, COLORS.Amber, 0, found) :: TextButton
local acceptTitle = Interface.Label("Title", "", 0, 24, 420, 48, HEAVY, COLORS.Ink, CENTER, accept)
local timer = Instance.new("Frame")
timer.Name = "Timer"
timer.Position = UDim2.fromOffset(0, 262)
timer.BackgroundColor3 = COLORS.Amber
timer.BorderSizePixel = 0
timer.Parent = found

local function leave()
	if player:GetAttribute("QueuedAt") and not player:GetAttribute("MatchFound") and not player:GetAttribute("AcceptUntil") then
		leaveQueue:FireServer()
	end
end
local function acceptNow()
	if player:GetAttribute("AcceptUntil") and not player:GetAttribute("Accepted") then
		acceptMatch:FireServer()
	end
end
cancel.Activated:Connect(leave)
accept.Activated:Connect(acceptNow)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	elseif input.KeyCode == Enum.KeyCode.Backspace then
		leave()
	elseif input.KeyCode == Enum.KeyCode.Return then
		acceptNow()
	end
end)

local playerGui = player:WaitForChild("PlayerGui")
gui.Parent = playerGui
foundGui.Parent = playerGui

local total = 1 -- detik waktu menekan saat layarnya muncul, untuk panjang garis waktu
while true do
	local since, joining = player:GetAttribute("QueuedAt") :: number?, player:GetAttribute("MatchFound") == true
	local deadline = player:GetAttribute("AcceptUntil") :: number?
	local keyboard = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	gui.Enabled = since ~= nil or joining
	cancel.Visible = not joining and not deadline
	key.Visible = keyboard
	if joining then
		title.Text, count.Text = "MATCH FOUND", "JOINING..."
	elseif deadline then
		title.Text, count.Text = "MATCH FOUND", "WAITING FOR PLAYERS"
	elseif since then
		local mode = player:GetAttribute("QueueMode") or "Casual"
		local seconds = math.max(0, math.floor(workspace:GetServerTimeNow() - since))
		title.Text = `SEARCHING {seconds // 60}:{string.format("%02d", seconds % 60)}`
		count.Text = `{string.upper(mode)}  {workspace:GetAttribute(mode .. "QueueCount") or 1} IN QUEUE`
	end

	if deadline then
		local left = math.max(0, deadline - workspace:GetServerTimeNow())
		if not foundGui.Enabled then
			total = math.max(left, 1)
			setRank(player:GetAttribute("Rank"))
		end
		local done = player:GetAttribute("Accepted") == true
		accept.Visible = left > 0 or done
		accept.BackgroundColor3 = if done then COLORS.Shade else COLORS.Amber
		acceptTitle.TextColor3 = if done then COLORS.Bone else COLORS.Ink
		acceptTitle.Text = if done then "ACCEPTED" elseif keyboard then `ACCEPT  {math.ceil(left)}  [ENTER]` else `ACCEPT  {math.ceil(left)}`
		accepted.Text = `{player:GetAttribute("AcceptCount") or 0}/{Rules.TeamSize * 2} PLAYERS ACCEPTED`
		timer.Size = UDim2.fromOffset(696 * math.clamp(left / total, 0, 1), 6)
	end
	foundGui.Enabled = deadline ~= nil
	task.wait(0.1)
end
