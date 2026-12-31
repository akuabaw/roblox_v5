--!strict
-- Menu pilih senjata di fase persiapan ronde, dibuka lagi dengan M. Tampilannya sama dengan Test Fire.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local Weapons = require(ReplicatedStorage.Config.Weapons)

local COLORS, HEAVY, BOLD = Interface.Colors, Interface.Heavy, Interface.Bold
local LEFT, CENTER, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

local player = Players.LocalPlayer
local remote = ReplicatedStorage.Remotes:WaitForChild("TestSelectWeapon") :: RemoteEvent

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
local close = Interface.Plate("TextButton", "Close", 1330, 784, 270, 68, COLORS.Amber, 0, content) :: TextButton
Interface.Label("Title", "READY", 0, 15, 270, 38, HEAVY, COLORS.Ink, CENTER, close)
local countdown = Interface.Label("Time", "", 1300, 20, 296, 80, HEAVY, COLORS.Amber, RIGHT, content)
local pistolNote = Interface.Label("Pistol", "PISTOL ROUND  /  PRIMARY WEAPONS ARE LOCKED", 44, 300, 1100, 40, HEAVY, COLORS.Enemy, LEFT, content)

-- Tombol pembuka di bawah minimap
local holder = Instance.new("Frame")
holder.Name = "Holder"
holder.Position = UDim2.fromOffset(24, 12)
holder.Size = UDim2.fromOffset(250, 330)
holder.BackgroundTransparency = 1
local holderGui = Instance.new("ScreenGui") -- mengikuti batas topbar, sama dengan kartu pemain
holderGui.Name = "WeaponsButton"
holderGui.ResetOnSpawn = false
holderGui.DisplayOrder = 2
holder.Parent = holderGui
Interface.Fit(holder, 1920, 1080, 0.45)
local toggle = Interface.Plate("TextButton", "Toggle", 0, 272, 198, 46, COLORS.Ink, 0.15, holder) :: TextButton
Interface.Label("Title", "WEAPONS", 0, 10, 198, 26, HEAVY, COLORS.Bone, CENTER, toggle)
local keyPlate = Interface.Plate("Frame", "KeyPlate", 190, 272, 60, 46, COLORS.Amber, 0, holder)
Interface.Label("Key", "M", 0, 10, 60, 26, HEAVY, COLORS.Ink, CENTER, keyPlate)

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
	panel.Visible = open
	toggle.Visible = not open
	keyPlate.Visible = not open
	player:SetAttribute("MenuOpen", open)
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

-- Terbuka sendiri di awal fase persiapan, tertutup saat tempur mulai. Ronde pistol: primary tidak ditawarkan.
local function onState()
	if not player.Team then -- admin yang menonton
		panel.Visible, holder.Visible = false, false
		return
	end
	local state = workspace:GetAttribute("RoundState")
	local pistol = workspace:GetAttribute("PistolRound") == true
	holder.Visible = state == "Prep"
	for _, card in cards do
		card.Button.Visible = card.Slot == "Secondary" or not pistol
	end
	pistolNote.Visible = pistol
	setOpen(state == "Prep")
end
workspace:GetAttributeChangedSignal("RoundState"):Connect(onState)
player:GetPropertyChangedSignal("Team"):Connect(onState)
onState()
gui.Parent = player:WaitForChild("PlayerGui")
holderGui.Parent = player.PlayerGui

while true do
	if panel.Visible then
		showSelected() -- terus dibaca: karakter dan loadout tersimpan bisa datang setelah menu terbuka
	end
	local left = (workspace:GetAttribute("StateEndsAt") or 0) - workspace:GetServerTimeNow()
	countdown.Text = if left > 0 and left < 600 then string.format("0:%02d", math.ceil(left)) else ""
	countdown.TextColor3 = if left <= 5 then COLORS.Enemy else COLORS.Amber
	task.wait(0.1)
end
