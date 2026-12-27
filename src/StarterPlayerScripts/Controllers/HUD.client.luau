--!strict
-- HUD tempur placeholder dan tombol sentuh. Tampilan final menyusul dari Figma.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Rules = require(ReplicatedStorage.Config.Rules)
local Weapons = require(ReplicatedStorage.Config.Weapons)
local Combat = require(ReplicatedStorage.Simulation.Combat)

local player = Players.LocalPlayer
local context = player:WaitForChild("GameplayContext")

local gui = Instance.new("ScreenGui")
gui.Name = "CombatHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function make(class: string, name: string, anchor: Vector2, position: UDim2, size: UDim2, parent: Instance): any
	local object = Instance.new(class) :: any
	object.Name = name
	object.AnchorPoint = anchor
	object.Position = position
	object.Size = size
	object.BorderSizePixel = 0
	object.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	object.BackgroundTransparency = 0.4
	if class ~= "Frame" then
		object.TextColor3 = Color3.new(1, 1, 1)
		object.TextScaled = true
		object.Font = Enum.Font.GothamBold
	end
	object.Parent = parent
	return object
end

local function makeBar(name: string, anchor: Vector2, position: UDim2, color: Color3): (Frame, Frame, TextLabel)
	local back = make("Frame", name, anchor, position, UDim2.fromScale(0.22, 0.035), gui)
	local fill = make("Frame", "Fill", Vector2.zero, UDim2.new(), UDim2.fromScale(1, 1), back)
	fill.BackgroundColor3 = color
	fill.BackgroundTransparency = 0
	local label = make("TextLabel", "Label", Vector2.zero, UDim2.new(), UDim2.fromScale(1, 1), back)
	label.BackgroundTransparency = 1
	return back, fill, label
end

local center = Vector2.new(0.5, 0.5)
local _, energyFill, energyLabel = makeBar("Energy", Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.88), Color3.fromRGB(225, 190, 60))
energyLabel.Text = "ENERGY"
local _, vestFill, vestLabel = makeBar("Vest", Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.92), Color3.fromRGB(70, 130, 220))
local _, healthFill, healthLabel = makeBar("Health", Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.96), Color3.fromRGB(70, 180, 90))
local progress, progressFill, progressLabel = makeBar("Progress", center, UDim2.fromScale(0.5, 0.7), Color3.fromRGB(200, 160, 60))
local ammoLabel = make("TextLabel", "Ammo", Vector2.new(1, 0), UDim2.fromScale(0.98, 0.03), UDim2.fromScale(0.2, 0.06), gui)

-- Tepat di tengah viewport, sama dengan arah kamera
local crosshairGui = Instance.new("ScreenGui")
crosshairGui.Name = "Crosshair"
crosshairGui.ResetOnSpawn = false
crosshairGui.ScreenInsets = Enum.ScreenInsets.None
crosshairGui.Parent = player.PlayerGui
local crosshair = make("Frame", "Dot", center, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(5, 5), crosshairGui)
crosshair.BackgroundTransparency = 0

-- Muncul di titik yang akan kena saat tembok menghalangi peluru sebelum sampai ke crosshair
local blockedMark = make("TextLabel", "Blocked", center, UDim2.new(), UDim2.fromOffset(22, 22), crosshairGui)
blockedMark.BackgroundTransparency = 1
blockedMark.TextColor3 = Color3.fromRGB(255, 70, 70)
blockedMark.Text = "X"

-- Sentuh: tombol mengisi InputAction yang sama dengan keyboard
local touch = make("Frame", "TouchControls", Vector2.zero, UDim2.new(), UDim2.fromScale(1, 1), gui)
touch.BackgroundTransparency = 1
for action, spec in {
	FireAction = { "FIRE", 0.8, 0.55, 0.2 },
	AimAction = { "AIM", 0.68, 0.5, 0.12 },
	SprintAction = { "RUN", 0.68, 0.35, 0.12 },
	RollAction = { "ROLL", 0.68, 0.66, 0.12 },
	CrouchAction = { "CROUCH", 0.8, 0.78, 0.12 },
	ReloadAction = { "RELOAD", 0.93, 0.5, 0.12 },
	HealAction = { "HEAL", 0.93, 0.2, 0.12 },
	VestAction = { "VEST", 0.93, 0.35, 0.12 },
	PrimaryAction = { "1", 0.6, 0.2, 0.12 },
	SecondaryAction = { "2", 0.7, 0.2, 0.12 },
	MeleeAction = { "3", 0.8, 0.2, 0.12 },
} :: { [string]: { any } } do
	local button = make("TextButton", action, center, UDim2.fromScale(spec[2], spec[3]), UDim2.fromScale(spec[4], spec[4]), touch)
	button.SizeConstraint = Enum.SizeConstraint.RelativeYY
	button.Text = spec[1]
	Instance.new("UICorner", button).CornerRadius = UDim.new(0.5, 0)
	local binding = Instance.new("InputBinding")
	if action == "AimAction" or action == "SprintAction" then
		-- Sentuh: ketuk untuk aktif, ketuk lagi untuk lepas, supaya jempol bebas
		local on = false
		binding.Type = Enum.InputBindingType.Scriptable
		button.Activated:Connect(function()
			on = not on
			button.BackgroundColor3 = if on then Color3.fromRGB(200, 160, 60) else Color3.fromRGB(20, 20, 24)
			binding:Fire(on)
		end)
	else
		binding.UIButton = button
	end
	binding.Parent = context:WaitForChild(action)
end

local function updateTouch()
	touch.Visible = UserInputService.PreferredInput == Enum.PreferredInput.Touch
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateTouch)
updateTouch()

local hitUntil = 0
player:GetAttributeChangedSignal("HitCount"):Connect(function()
	hitUntil = os.clock() + 0.12
end)

RunService.RenderStepped:Connect(function()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local health = root and root:GetAttribute("Health")
	gui.Enabled = health ~= nil
	if not (root and health) then
		return
	end

	healthFill.Size = UDim2.fromScale(health / Rules.Player.MaxHealth, 1)
	healthLabel.Text = `HP {math.ceil(health)}`
	local vest = root:GetAttribute("Vest")
	vestFill.Size = UDim2.fromScale(vest / Rules.Player.MaxVest, 1)
	vestLabel.Text = `VEST {math.ceil(vest)}`

	touch.RollAction.Visible = root:GetAttribute("Aiming") == true
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		energyFill.Size = UDim2.fromScale(Combat.Energy(humanoid), 1)
		touch.CrouchAction.BackgroundColor3 = if humanoid:GetAttribute("Crouching") then Color3.fromRGB(200, 160, 60) else Color3.fromRGB(20, 20, 24)
	end
	local onFoot = not (humanoid and humanoid.SeatPart)
	touch.PrimaryAction.Visible = onFoot
	touch.MeleeAction.Visible = onFoot

	local slot = root:GetAttribute("Slot")
	local weapon = if slot ~= "" then Weapons[root:GetAttribute(slot)] else nil
	ammoLabel.Visible = weapon ~= nil
	if weapon then
		ammoLabel.Text = `{weapon.DisplayName}  {root:GetAttribute(slot .. "Ammo")} / {weapon.MagazineSize}`
	end

	local item, reloadEndsAt = root:GetAttribute("Item"), root:GetAttribute("ReloadEndsAt")
	local text, remaining, duration = "", 0, 1
	if item ~= "" then
		duration = Rules.Items[item].UseTime
		text, remaining = if item == "Heal" then "Healing" else "Equipping vest", root:GetAttribute("ItemEndsAt") - time()
	elseif weapon and reloadEndsAt > 0 then
		duration = (weapon.Handling :: Weapons.Handling).ReloadTime
		text, remaining = "Reloading", reloadEndsAt - time()
	end
	progress.Visible = text ~= ""
	progressLabel.Text = text
	progressFill.Size = UDim2.fromScale(math.clamp(1 - remaining / duration, 0, 1), 1)

	local blocked = false
	if weapon then
		local camera = workspace.CurrentCamera
		local trace = Combat.Trace(character, root, camera.CFrame, (weapon.Handling :: Weapons.Handling).Range, 0)
		blocked = (trace.AimPoint - trace.Origin).Magnitude - (trace.HitPoint - trace.Origin).Magnitude > 1
		local point = camera:WorldToViewportPoint(trace.HitPoint)
		blockedMark.Position = UDim2.fromOffset(point.X, point.Y)
	end
	blockedMark.Visible = blocked

	local hit = os.clock() < hitUntil
	crosshair.Size = if hit then UDim2.fromOffset(12, 12) else UDim2.fromOffset(5, 5)
	crosshair.BackgroundColor3 = if not hit
		then Color3.new(1, 1, 1)
		elseif player:GetAttribute("LastHitHead") then Color3.fromRGB(255, 200, 40)
		else Color3.fromRGB(255, 70, 70)
end)
