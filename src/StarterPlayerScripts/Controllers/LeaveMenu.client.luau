--!strict
-- Tombol keluar dari match (P) dengan konfirmasi.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage.Remotes:WaitForChild("LeaveMatch") :: RemoteEvent

local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local COLORS, HEAVY, BOLD = Interface.Colors, Interface.Heavy, Interface.Bold
local LEFT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center

local gui = Instance.new("ScreenGui")
gui.Name = "LeaveMenu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20 -- di atas menu senjata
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
content.Size = UDim2.fromOffset(860, 300)
content.BackgroundTransparency = 1
content.Parent = panel
Interface.Fit(content, 1920, 1080, 0.45)
Interface.Plate("Frame", "Accent1", 0, 8, 40, 88, COLORS.Amber, 0, content)
Interface.Plate("Frame", "Accent2", 24, 8, 56, 88, COLORS.Amber, 0, content)
Interface.Label("Title", "LEAVE MATCH?", 96, 0, 760, 100, HEAVY, COLORS.Bone, LEFT, content)
local detail = Interface.Label("Detail", "", 70, 118, 780, 26, BOLD, COLORS.Bone, LEFT, content)
local function updateDetail()
	detail.Text = if workspace:GetAttribute("Ranked")
		then "REJOIN BEFORE IT ENDS OR LOSE EXTRA RATING AND GET A COOLDOWN"
		else "REJOIN BEFORE THE MATCH ENDS OR IT COUNTS AS A LOSS"
end
workspace:GetAttributeChangedSignal("Ranked"):Connect(updateDetail)
updateDetail()
local stay = Interface.Plate("TextButton", "Stay", 40, 190, 380, 84, COLORS.Amber, 0, content) :: TextButton
Interface.Label("Title", "STAY", 0, 19, 380, 46, HEAVY, COLORS.Ink, CENTER, stay)
local leave = Interface.Plate("TextButton", "Leave", 420, 190, 380, 84, COLORS.Enemy, 0, content) :: TextButton
local leaveTitle = Interface.Label("Title", "LEAVE", 0, 19, 380, 46, HEAVY, COLORS.Ink, CENTER, leave)

-- Tombol pembuka hanya untuk layar sentuh; di PC petunjuk P ada di kiri bawah (Controllers/RoundHud)
local buttonGui = Instance.new("ScreenGui")
buttonGui.Name = "LeaveButton"
buttonGui.ResetOnSpawn = false
local holder = Instance.new("Frame")
holder.Name = "Holder"
holder.Position = UDim2.fromOffset(24, 12)
holder.Size = UDim2.fromOffset(250, 380)
holder.BackgroundTransparency = 1
holder.Parent = buttonGui
Interface.Fit(holder, 1920, 1080, 0.45)
local toggle = Interface.Plate("TextButton", "Toggle", 0, 326, 198, 46, COLORS.Ink, 0.15, holder) :: TextButton
Interface.Label("Title", "LEAVE", 0, 10, 198, 26, HEAVY, COLORS.Bone, CENTER, toggle)
local function updateButton()
	local cinematic = player:GetAttribute("Cinematic") and workspace:GetAttribute("RoundState") ~= "MatchEnd"
	buttonGui.Enabled = UserInputService.PreferredInput == Enum.PreferredInput.Touch and not player:GetAttribute("MenuOpen") and not cinematic
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateButton)
player:GetAttributeChangedSignal("MenuOpen"):Connect(updateButton)
player:GetAttributeChangedSignal("Cinematic"):Connect(updateButton)
workspace:GetAttributeChangedSignal("RoundState"):Connect(updateButton)
updateButton()

local menuBefore = false -- menu senjata bisa sudah terbuka di bawahnya

local function setOpen(open: boolean)
	if open == panel.Visible then
		return
	end
	if open then
		menuBefore = player:GetAttribute("MenuOpen") == true
	end
	panel.Visible = open
	player:SetAttribute("MenuOpen", open or menuBefore)
end

-- Menu senjata membuka atau menutup sendiri saat fase ronde berganti, dan mengatur ulang MenuOpen
workspace:GetAttributeChangedSignal("RoundState"):Connect(function()
	panel.Visible = false
end)
player:GetAttributeChangedSignal("MenuOpen"):Connect(function()
	if not player:GetAttribute("MenuOpen") then
		panel.Visible = false
	end
end)

toggle.Activated:Connect(function()
	setOpen(not panel.Visible)
end)
stay.Activated:Connect(function()
	setOpen(false)
end)
leave.Activated:Connect(function()
	if leaveTitle.Text == "LEAVE" then
		leaveTitle.Text = "LEAVING..."
		remote:FireServer()
	end
end)
remote.OnClientEvent:Connect(function()
	leaveTitle.Text = "LEAVE"
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.P and not processed then
		setOpen(not panel.Visible)
	end
end)
gui.Parent = player:WaitForChild("PlayerGui")
buttonGui.Parent = player.PlayerGui
