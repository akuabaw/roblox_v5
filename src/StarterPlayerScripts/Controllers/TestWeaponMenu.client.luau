--!strict
-- SEMENTARA, hanya untuk testing: menu pilih senjata saat mulai, dibuka lagi dengan M.
-- Hapus bersama Services/TestRange saat fase persiapan ronde dibuat.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Combat = require(ReplicatedStorage.Simulation.Combat)
local Weapons = require(ReplicatedStorage.Config.Weapons)

local player = Players.LocalPlayer
local remote = ReplicatedStorage.Remotes:WaitForChild("TestSelectWeapon") :: RemoteEvent
local context = player:WaitForChild("GameplayContext") :: InputContext

local gui = Instance.new("ScreenGui")
gui.Name = "TestWeaponMenu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10

local function makeButton(text: string, parent: Instance): TextButton
	local button = Instance.new("TextButton")
	button.Text = text
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextScaled = true
	button.Font = Enum.Font.GothamBold
	button.BackgroundColor3 = Color3.fromRGB(45, 45, 54)
	button.BorderSizePixel = 0
	button.Parent = parent
	return button
end

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromScale(0.5, 0.85)
panel.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
panel.BackgroundTransparency = 0.15
panel.BorderSizePixel = 0
panel.Parent = gui
local layout = Instance.new("UIListLayout")
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.VerticalAlignment = Enum.VerticalAlignment.Center
layout.Padding = UDim.new(0.02, 0)
layout.SortOrder = Enum.SortOrder.Name
layout.Parent = panel

local title = Instance.new("TextLabel")
title.Name = "0"
title.Size = UDim2.fromScale(0.9, 0.1)
title.BackgroundTransparency = 1
title.Text = "CHOOSE YOUR WEAPON (TEST)"
title.TextColor3 = Color3.new(1, 1, 1)
title.TextScaled = true
title.Font = Enum.Font.GothamBold
title.Parent = panel

local toggle = makeButton("WEAPONS (M)", gui)
toggle.Name = "Toggle"
toggle.Position = UDim2.fromScale(0.02, 0.12)
toggle.Size = UDim2.fromScale(0.13, 0.06)

local function setOpen(open: boolean)
	if open and player:GetAttribute("MenuOpen") then
		return -- menu lain sedang terbuka
	end
	panel.Visible = open
	player:SetAttribute("MenuOpen", open)
	context.Enabled = not open -- klik di menu tidak ikut menembak
end

for name, weapon in Weapons do
	local button = makeButton(`{weapon.DisplayName}  |  DMG {weapon.BodyDamage}  |  RPM {weapon.RoundsPerMinute}  |  MAG {weapon.MagazineSize}`, panel)
	button.Name = weapon.Slot .. name -- urut: primary dulu
	button.Size = UDim2.fromScale(0.9, 0.08)
	if weapon.Slot == "Secondary" then
		button.BackgroundColor3 = Color3.fromRGB(38, 56, 74)
	end
	button.Activated:Connect(function()
		remote:FireServer(name)
		setOpen(false)
	end)
end

toggle.Activated:Connect(function()
	setOpen(not panel.Visible)
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.M and toggle.Visible and not processed then
		setOpen(not panel.Visible)
	end
end)

local zoned = workspace:GetAttribute("WeaponZone") ~= nil
setOpen(not zoned)
toggle.Visible = not zoned
gui.Parent = player:WaitForChild("PlayerGui")

-- Lobby: menu hanya ada di dalam shooting range
while zoned do
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	toggle.Visible = root ~= nil and Combat.WeaponsAllowed(root.Position)
	if panel.Visible and not toggle.Visible then
		setOpen(false)
	end
	task.wait(0.2)
end
