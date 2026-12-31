--!strict
-- Pengumuman dari admin menu, di Lobby dan Match (GDD: Admin menu). Teksnya sudah difilter server (Services/Admin).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Interface = require(ReplicatedStorage:WaitForChild("Interface"))

local COLORS, CENTER = Interface.Colors, Enum.TextXAlignment.Center
local SHOW_TIME = 12 -- detik

local gui = Instance.new("ScreenGui")
gui.Name = "Announcement"
gui.ResetOnSpawn = false
gui.DisplayOrder = 28 -- di atas HUD dan menu, di bawah admin menu
gui.Enabled = false
local frame = Instance.new("Frame")
frame.Name = "Frame"
frame.AnchorPoint = Vector2.new(0.5, 0)
frame.Position = UDim2.fromScale(0.5, 0.14) -- di bawah papan skor
frame.Size = UDim2.fromOffset(900, 116)
frame.BackgroundColor3 = COLORS.Ink
frame.BackgroundTransparency = 0.15
frame.BorderSizePixel = 0
frame.Parent = gui
Interface.Fit(frame, 1920, 1080, 0.5)
Interface.Label("Title", "ANNOUNCEMENT", 0, 12, 900, 20, Interface.Bold, COLORS.Amber, CENTER, frame)
local label = Interface.Label("Text", "", 24, 36, 852, 28, Interface.Bold, COLORS.Bone, CENTER, frame)
label.Size = UDim2.fromOffset(852, 68)
label.TextWrapped = true
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local shown = 0
;(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Announcement") :: RemoteEvent).OnClientEvent:Connect(function(text: string)
	shown += 1
	local current = shown
	label.Text = text
	gui.Enabled = true
	task.wait(SHOW_TIME)
	if shown == current then
		gui.Enabled = false
	end
end)
