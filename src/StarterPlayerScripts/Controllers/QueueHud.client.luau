--!strict
-- Penanda antre Casual di Lobby: lama mencari, jumlah pemain di antrean semua server, dan tombol batal.
-- Dibaca dari attribute pemain QueuedAt dan MatchFound, serta attribute Workspace QueueCount (diisi ServerScriptService/Queue).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Interface = require(ReplicatedStorage:WaitForChild("Interface"))

local COLORS, HEAVY, BOLD = Interface.Colors, Interface.Heavy, Interface.Bold
local LEFT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center

local player = Players.LocalPlayer
local leaveQueue = ReplicatedStorage.Remotes:WaitForChild("LeaveQueue") :: RemoteEvent

local gui = Instance.new("ScreenGui")
gui.Name = "QueueHud"
gui.ResetOnSpawn = false
gui.DisplayOrder = 13 -- tetap terlihat di atas menu party
gui.Enabled = false

local group = Instance.new("Frame")
group.Name = "Queue"
group.AnchorPoint = Vector2.new(1, 0)
group.Position = UDim2.new(1, -28, 0.185, 0)
group.Size = UDim2.fromOffset(430, 92)
group.BackgroundTransparency = 1
group.Parent = gui
Interface.Fit(group, 1920, 1080, 0.6)
Interface.Plate("Frame", "Accent", 0, 0, 44, 92, COLORS.Amber, 0, group)
Interface.Plate("Frame", "Plate", 24, 0, 280, 92, COLORS.Ink, 0.1, group)
local title = Interface.Label("Title", "", 64, 14, 230, 36, HEAVY, COLORS.Bone, LEFT, group)
local count = Interface.Label("Count", "", 56, 56, 230, 22, BOLD, COLORS.Bone, LEFT, group)
local cancel = Interface.Plate("TextButton", "Cancel", 286, 0, 144, 92, COLORS.Ink, 0.1, group) :: TextButton
Interface.Label("Title", "CANCEL", 0, 22, 144, 30, HEAVY, COLORS.Enemy, CENTER, cancel)
local key = Interface.Label("Key", "BACKSPACE", 0, 56, 136, 16, BOLD, COLORS.Bone, CENTER, cancel)

local function leave()
	if player:GetAttribute("QueuedAt") and not player:GetAttribute("MatchFound") then
		leaveQueue:FireServer()
	end
end
cancel.Activated:Connect(leave)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.Backspace then
		leave()
	end
end)

gui.Parent = player:WaitForChild("PlayerGui")

while true do
	local since, found = player:GetAttribute("QueuedAt") :: number?, player:GetAttribute("MatchFound") == true
	gui.Enabled = since ~= nil or found
	cancel.Visible = not found
	key.Visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	if found then
		title.Text, count.Text = "MATCH FOUND", "JOINING..."
	elseif since then
		local seconds = math.max(0, math.floor(workspace:GetServerTimeNow() - since))
		local waiting = workspace:GetAttribute("QueueCount") or 1
		title.Text = `SEARCHING {seconds // 60}:{string.format("%02d", seconds % 60)}`
		count.Text = if waiting == 1 then "1 PLAYER IN QUEUE" else `{waiting} PLAYERS IN QUEUE`
	end
	task.wait(0.2)
end
