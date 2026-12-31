--!strict
-- HUD Lobby: kartu pemain, tombol Play, dan petunjuk kursor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local UserInputService = game:GetService("UserInputService")

local Combat = require(ReplicatedStorage.Simulation.Combat)
local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local RankLogo = require(ReplicatedStorage:WaitForChild("RankLogo"))

local COLORS, HEAVY, BOLD = Interface.Colors, Interface.Heavy, Interface.Bold
local LEFT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center

local player = Players.LocalPlayer
local leaveArena = ReplicatedStorage.Remotes:WaitForChild("LeaveArena") :: RemoteEvent
local partyRemote = ReplicatedStorage.Remotes:WaitForChild("Party") :: RemoteEvent

local function makeGui(name: string, order: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.DisplayOrder = order
	return gui
end

local function makeGroup(name: string, anchor: Vector2, position: UDim2, width: number, height: number, parent: Instance): Frame
	local group = Instance.new("Frame")
	group.Name = name
	group.AnchorPoint = anchor
	group.Position = position
	group.Size = UDim2.fromOffset(width, height)
	group.BackgroundTransparency = 1
	group.Parent = parent
	return group
end

local hud = makeGui("LobbyHUD", 1)

-- Kiri atas: siapa saya. Level, XP (0-1), dan Rank dari attribute pemain (ServerScriptService/PlayerData)
local card = makeGroup("PlayerCard", Vector2.zero, UDim2.fromOffset(24, 12), 540, 92, hud)
Interface.Fit(card, 1920 / Interface.LobbyScale, 1080 / Interface.LobbyScale, 0.5)
local cardPlate = Interface.Plate("Frame", "Plate", 84, 0, 404, 92, COLORS.Ink, 0.12, card)
-- Seluruh kartu bisa diklik; menu Profile ada di Controllers.LobbyPanels
local profileButton = Instance.new("TextButton")
profileButton.Name = "Profile"
profileButton.Text = ""
profileButton.BackgroundTransparency = 1
profileButton.Size = UDim2.fromOffset(488, 92)
profileButton.ZIndex = 5
profileButton.Parent = card
Interface.OnState(profileButton, function(state)
	local hovered = state == Enum.GuiState.Hover
	cardPlate.BackgroundColor3 = if hovered then Color3.fromRGB(78, 76, 74) else COLORS.Ink
	cardPlate.BackgroundTransparency = if hovered then 0 else 0.12
end)
Interface.Plate("Frame", "Portrait", 0, 0, 104, 92, COLORS.Amber, 0, card)
local portrait = Instance.new("ImageLabel")
portrait.Name = "Headshot"
portrait.BackgroundTransparency = 1
portrait.Position = UDim2.fromOffset(12, 6)
portrait.Size = UDim2.fromOffset(80, 80)
portrait.Image = `rbxthumb://type=AvatarHeadShot&id={player.UserId}&w=150&h=150`
portrait.Parent = card
local nameLabel = Interface.Label("PlayerName", string.upper(player.DisplayName), 124, 12, 230, 38, HEAVY, COLORS.Bone, LEFT, card)
nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
local level = Interface.Label("Level", "", 116, 56, 70, 24, HEAVY, COLORS.Bone, LEFT, card)
local profileKey = Interface.Label("Key", "I", 360, 20, 24, 22, BOLD, COLORS.Bone, CENTER, card)
profileKey.TextTransparency = 0.45
local xpParts: { Frame } = {}
for index = 1, 8 do
	xpParts[index] = Interface.Plate("Frame", "XP", 184 + (index - 1) * 26, 61, 26, 13, COLORS.Bone, 0.8, card)
end
local function updateLevel()
	level.Text = `LV {player:GetAttribute("Level") or 1}`
	local filled = (player:GetAttribute("XP") or 0) * #xpParts
	for index, part in xpParts do
		part.BackgroundTransparency = if index <= filled then 0 else 0.8
	end
end
player:GetAttributeChangedSignal("Level"):Connect(updateLevel)
player:GetAttributeChangedSignal("XP"):Connect(updateLevel)
updateLevel()
local _, setRank = RankLogo.New(394, 9, 74, card)
local function updateRank()
	setRank(player:GetAttribute("Rank"))
end
player:GetAttributeChangedSignal("Rank"):Connect(updateRank)
updateRank()

-- Kanan bawah: Play membuka layar lobby (Controllers.PartyMenu); mode dan party diatur di sana
local playGroup = makeGroup("Play", Vector2.one, UDim2.new(1, -28, 1, -28), 500, 112, hud)
Interface.Fit(playGroup, 1920 / Interface.LobbyScale, 1080 / Interface.LobbyScale, 0.5)
local accent1 = Interface.Plate("Frame", "Accent1", 0, 0, 46, 112, COLORS.Amber, 0, playGroup)
local accent2 = Interface.Plate("Frame", "Accent2", 26, 0, 60, 112, COLORS.Amber, 0, playGroup)
local open = Interface.Plate("TextButton", "Open", 66, 0, 434, 112, COLORS.Amber, 0, playGroup) :: TextButton
-- Dua garis di kiri melebar saat Play disorot
Interface.OnState(open, function(state)
	local spread = if state == Enum.GuiState.Hover then 1 else 0
	accent1:TweenPosition(UDim2.fromOffset(-30 * spread, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Quad, 0.15, true)
	accent2:TweenPosition(UDim2.fromOffset(26 - 18 * spread, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Quad, 0.15, true)
end)
local playTitle = Interface.Label("Title", "PLAY", 0, 13, 434, 86, HEAVY, COLORS.Ink, CENTER, open)
local playKey = Interface.Label("Key", "P", 350, 42, 50, 28, HEAVY, COLORS.Ink, CENTER, open)
playKey.TextTransparency = 0.35

local function play()
	if player:GetAttribute("InArena") then
		leaveArena:FireServer()
	elseif not player:GetAttribute("MenuOpen") then
		-- Teleport setting ikut pemain ke Match dan kembali lagi selama sesi yang sama
		local last = TeleportService:GetTeleportSetting("LastMode")
		partyRemote:FireServer("Create", if type(last) == "string" then last else "Casual")
	end
end
open.Activated:Connect(play)

-- Kiri bawah: Alt melepas atau mengunci kursor (PC), supaya tombol di HUD bisa diklik
local cursorGroup = makeGroup("Cursor", Vector2.new(0, 1), UDim2.new(0, 24, 1, -28), 260, 44, hud)
Interface.Fit(cursorGroup, 1920 / Interface.LobbyScale, 1080 / Interface.LobbyScale, 0.5)
local cursorKey = Interface.Plate("Frame", "KeyPlate", 0, 0, 74, 44, COLORS.Ink, 0.15, cursorGroup)
Interface.Label("Key", "ALT", 0, 10, 74, 24, HEAVY, COLORS.Bone, CENTER, cursorKey)
local cursorLabel = Interface.Label("Title", "", 82, 11, 180, 22, BOLD, COLORS.Bone, LEFT, cursorGroup)
cursorLabel.TextStrokeTransparency = 0.5

local function setCursorFree(value: boolean)
	player:SetAttribute("CursorFree", value) -- klik dengan kursor bebas tidak ikut menembak atau membidik (Simulation/Combat)
	cursorLabel.Text = if value then "LOCK CURSOR" else "FREE CURSOR"
end
setCursorFree(false)

UserInputService.InputBegan:Connect(function(input, processed)
	if (input.KeyCode == Enum.KeyCode.LeftAlt or input.KeyCode == Enum.KeyCode.RightAlt) and hud.Enabled then
		setCursorFree(not player:GetAttribute("CursorFree"))
	elseif processed then
		return
	elseif input.KeyCode == Enum.KeyCode.P then
		play()
	end
end)

-- Menu apa pun yang terbuka menutup HUD Lobby
local function updateHud()
	hud.Enabled = not player:GetAttribute("MenuOpen")
	if not hud.Enabled then
		setCursorFree(false) -- menu melepas kursor sendiri
	end
end
player:GetAttributeChangedSignal("MenuOpen"):Connect(updateHud)
updateHud()

local playerGui = player:WaitForChild("PlayerGui")
hud.Parent = playerGui

while true do
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local range = root ~= nil and workspace:GetAttribute("WeaponZone") ~= nil and Combat.WeaponsAllowed(root.Position)
	local keyboard = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	player:SetAttribute("InRange", range)
	-- Di shooting range pojok kanan bawah dipakai panel senjata; di layar sentuh dipakai tombol lompat
	playKey.Visible = keyboard
	profileKey.Visible = keyboard and not range
	cursorGroup.Visible = keyboard
	-- Di arena FFA tombol ini menjadi jalan kembali ke Lobby, di tempat kartu pemain
	local arena = player:GetAttribute("InArena") == true
	card.Visible = not arena
	playTitle.Text = if arena then "LOBBY" else "PLAY"
	if arena then
		playGroup.AnchorPoint, playGroup.Position = Vector2.zero, UDim2.fromOffset(24, 4)
	elseif range then
		playGroup.AnchorPoint, playGroup.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 12)
	elseif keyboard then
		playGroup.AnchorPoint, playGroup.Position = Vector2.one, UDim2.new(1, -28, 1, -28)
	else
		playGroup.AnchorPoint, playGroup.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -8)
	end
	if not keyboard and player:GetAttribute("CursorFree") then
		setCursorFree(false)
	end
	task.wait(0.2)
end
