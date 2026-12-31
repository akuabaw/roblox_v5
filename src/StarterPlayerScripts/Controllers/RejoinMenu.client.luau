--!strict
-- Pilihan untuk match yang ditinggalkan dan masih berjalan: REJOIN atau ABANDON. Tampil selama attribute pemain ActiveMatch ada
-- (diisi Services/Matchmaking), dan hilang sendiri kalau match-nya selesai.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Interface = require(ReplicatedStorage:WaitForChild("Interface"))

local COLORS, HEAVY, BOLD = Interface.Colors, Interface.Heavy, Interface.Bold
local CENTER = Enum.TextXAlignment.Center
local CONFIRM_TIME = 4 -- detik untuk menekan ABANDON kedua kalinya
local SENT_TIME = 5 -- detik tombol terkunci setelah memilih

local player = Players.LocalPlayer
local remote = ReplicatedStorage.Remotes:WaitForChild("MatchChoice") :: RemoteEvent

local gui = Instance.new("ScreenGui")
gui.Name = "RejoinMenu"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 12
gui.Enabled = false

local layer = Instance.new("Frame")
layer.Name = "Shade"
layer.Size = UDim2.fromScale(1, 1)
layer.BackgroundColor3 = COLORS.Shade
layer.BackgroundTransparency = 0.2
layer.BorderSizePixel = 0
layer.Active = true
layer.Parent = gui

local content = Instance.new("Frame")
content.Name = "Content"
content.AnchorPoint = Vector2.new(0.5, 0.5)
content.Position = UDim2.fromScale(0.5, 0.5)
content.Size = UDim2.fromOffset(900, 360)
content.BackgroundTransparency = 1
content.Parent = layer
Interface.Fit(content, 1500, 900, 0.4)
Interface.Label("Title", "MATCH STILL RUNNING", 0, 0, 900, 84, HEAVY, COLORS.Bone, CENTER, content)
local detail = Interface.Label("Detail", "", 0, 100, 900, 28, BOLD, COLORS.Bone, CENTER, content)
local warning = Interface.Label("Warning", "", 0, 138, 900, 28, BOLD, COLORS.Enemy, CENTER, content)
local rejoin = Interface.Plate("TextButton", "Rejoin", 40, 190, 430, 110, COLORS.Amber, 0, content) :: TextButton
Interface.Label("Title", "REJOIN MATCH", 0, 30, 430, 50, HEAVY, COLORS.Ink, CENTER, rejoin)
local abandon = Interface.Plate("TextButton", "Abandon", 450, 190, 430, 110, COLORS.Ink, 0.1, content) :: TextButton
local abandonTitle = Interface.Label("Title", "", 0, 32, 430, 46, HEAVY, COLORS.Enemy, CENTER, abandon)

local confirmUntil, sentUntil = 0, 0
local function send(value: boolean)
	if os.clock() >= sentUntil then
		sentUntil = os.clock() + SENT_TIME
		remote:FireServer(value)
	end
end
rejoin.Activated:Connect(function()
	send(true)
end)
-- Tidak bisa dibatalkan, jadi harus ditekan dua kali
abandon.Activated:Connect(function()
	if os.clock() < confirmUntil then
		confirmUntil = 0
		send(false)
	else
		confirmUntil = os.clock() + CONFIRM_TIME
	end
end)

gui.Parent = player:WaitForChild("PlayerGui")

while true do
	local mode = player:GetAttribute("ActiveMatch") -- nama mode-nya
	local show = mode ~= nil and not player:GetAttribute("MatchFound") and not player:GetAttribute("InArena")
	detail.Text = if mode == "Ranked" then "YOUR TEAM IS ONE PLAYER SHORT. YOU SPAWN AGAIN NEXT ROUND." else "A BOT IS HOLDING YOUR SLOT. YOU TAKE IT BACK NEXT ROUND."
	warning.Text = if mode == "Ranked" then "ABANDONING IS A LOSS, EXTRA RATING LOST, AND A RANKED COOLDOWN." else "ABANDONING COUNTS AS A LOSS."
	if show then
		player:SetAttribute("MenuOpen", true) -- diulang: menu lain yang menutup di bawahnya mematikannya
	elseif gui.Enabled then
		player:SetAttribute("MenuOpen", false)
		sentUntil = 0
	end
	gui.Enabled = show
	abandonTitle.Text = if os.clock() < confirmUntil then "SURE? PRESS AGAIN" else "ABANDON MATCH"
	task.wait(0.1)
end
