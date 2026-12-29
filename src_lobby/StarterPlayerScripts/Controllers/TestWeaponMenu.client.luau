--!strict
-- SEMENTARA, hanya untuk testing: menu pilih senjata saat mulai, dibuka lagi dengan M.
-- Hapus bersama Services/TestRange saat fase persiapan ronde dibuat.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Combat = require(ReplicatedStorage.Simulation.Combat)
local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local Weapons = require(ReplicatedStorage.Config.Weapons)

local COLORS, HEAVY, BOLD = Interface.Colors, Interface.Heavy, Interface.Bold
local LEFT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center

local player = Players.LocalPlayer
local remote = ReplicatedStorage.Remotes:WaitForChild("TestSelectWeapon") :: RemoteEvent
local context = player:WaitForChild("GameplayContext") :: InputContext

local gui = Instance.new("ScreenGui")
gui.Name = "TestWeaponMenu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.ScreenInsets = Enum.ScreenInsets.None

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.fromScale(1, 1)
panel.BackgroundColor3 = COLORS.Shade
panel.BackgroundTransparency = 0.12
panel.BorderSizePixel = 0
panel.Active = true
panel.Parent = gui
local content = Instance.new("Frame")
content.Name = "Content"
content.AnchorPoint = Vector2.new(0.5, 0.5)
content.Position = UDim2.fromScale(0.5, 0.5)
content.Size = UDim2.fromOffset(1640, 860)
content.BackgroundTransparency = 1
content.Parent = panel
Interface.Fit(content, 1740, 940, 0.3)
Interface.Plate("Frame", "Accent1", 40, 16, 40, 88, COLORS.Amber, 0, content)
Interface.Plate("Frame", "Accent2", 64, 16, 56, 88, COLORS.Amber, 0, content)
Interface.Label("Title", "CHOOSE YOUR WEAPON", 136, 8, 1100, 104, HEAVY, COLORS.Bone, LEFT, content)
local close = Interface.Plate("TextButton", "Close", 1330, 784, 270, 68, COLORS.Ink, 0.1, content) :: TextButton
Interface.Label("Title", "CLOSE", 0, 15, 270, 38, HEAVY, COLORS.Bone, CENTER, close)

-- Tombol pembuka di bawah kartu pemain
local holder = Instance.new("Frame")
holder.Name = "Holder"
holder.Position = UDim2.fromOffset(24, 12)
holder.Size = UDim2.fromOffset(330, 216)
holder.BackgroundTransparency = 1
local holderGui = Instance.new("ScreenGui") -- mengikuti batas topbar, sama dengan kartu pemain
holderGui.Name = "WeaponsButton"
holderGui.ResetOnSpawn = false
holderGui.DisplayOrder = 2
holder.Parent = holderGui
Interface.Fit(holder, 1920 / Interface.LobbyScale, 1080 / Interface.LobbyScale, 0.5)
local toggle = Interface.Plate("TextButton", "Toggle", 0, 108, 262, 60, COLORS.Ink, 0.15, holder) :: TextButton
Interface.Label("Title", "WEAPONS", 0, 13, 262, 34, HEAVY, COLORS.Bone, CENTER, toggle)
local keyPlate = Interface.Plate("Frame", "KeyPlate", 252, 108, 70, 60, COLORS.Amber, 0, holder)
Interface.Label("Key", "M", 0, 13, 70, 34, HEAVY, COLORS.Ink, CENTER, keyPlate)

type Card = { Button: TextButton, Slot: string, View: ViewportFrame, Texts: { TextLabel } }
local cards: { [string]: Card } = {}

local function showSelected()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	for name, card in cards do
		local selected = root ~= nil and root:GetAttribute(card.Slot) == name
		card.Button.BackgroundColor3 = if selected then COLORS.Amber else COLORS.Ink
		card.Button.BackgroundTransparency = if selected then 0 else 0.15
		card.View.ImageColor3 = if selected then COLORS.Ink else COLORS.Bone
		for _, text in card.Texts do
			text.TextColor3 = if selected then COLORS.Ink else COLORS.Bone
		end
	end
end

local function setOpen(open: boolean)
	if open and player:GetAttribute("MenuOpen") then
		return -- menu lain sedang terbuka
	end
	if open then
		showSelected()
	end
	panel.Visible = open
	toggle.Visible = not open
	keyPlate.Visible = not open
	player:SetAttribute("MenuOpen", open)
	context.Enabled = not open -- klik di menu tidak ikut menembak
end

for row, slot in { "Primary", "Secondary" } do
	local names = {}
	for name, weapon in Weapons do
		if weapon.Slot == slot then
			table.insert(names, name)
		end
	end
	table.sort(names)
	local y = 136 + (row - 1) * 324
	Interface.Label(slot, `{row}  {string.upper(slot)}`, 44, y, 500, 30, HEAVY, COLORS.Amber, LEFT, content)
	for index, name in names do
		local weapon = Weapons[name]
		local button = Interface.Plate("TextButton", name, 0 + (index - 1) * 386, y + 40, 440, 250, COLORS.Ink, 0.15, content) :: TextButton
		local model = ReplicatedStorage.WeaponModels:WaitForChild(name) :: Model
		local view = Interface.Silhouette(model, 84, 58, 270, 104, COLORS.Bone, button)
		local title = Interface.Label("WeaponName", string.upper(weapon.DisplayName), 80, 16, 320, 40, HEAVY, COLORS.Bone, LEFT, button)
		local stats = Interface.Label("Stats", `DMG {weapon.BodyDamage}   RPM {weapon.RoundsPerMinute}   MAG {weapon.MagazineSize}`, 34, 196, 360, 28, BOLD, COLORS.Bone, LEFT, button)
		cards[name] = { Button = button, Slot = slot, View = view, Texts = { title, stats } }
		button.Activated:Connect(function()
			remote:FireServer(name)
			setOpen(false)
		end)
	end
end

toggle.Activated:Connect(function()
	setOpen(not panel.Visible)
end)
close.Activated:Connect(function()
	setOpen(false)
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.M and holder.Visible and not processed then
		setOpen(not panel.Visible)
	end
end)

local zoned = workspace:GetAttribute("WeaponZone") ~= nil
setOpen(not zoned)
holder.Visible = not zoned
gui.Parent = player:WaitForChild("PlayerGui")
holderGui.Parent = player.PlayerGui

-- Lobby: menu hanya ada di dalam shooting range
while zoned do
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	holder.Visible = root ~= nil and Combat.WeaponsAllowed(root.Position)
	if panel.Visible and not holder.Visible then
		setOpen(false)
	end
	task.wait(0.2)
end
