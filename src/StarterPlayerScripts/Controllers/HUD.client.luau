--!strict
-- HUD tempur (HUD v2) dan tombol sentuh. Sama dengan Test Fire, ditambah panel mobil dan ronde pistol. Kalau salah satu diubah, samakan yang lain.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local Melee = require(ReplicatedStorage.Config.Melee)
local Rules = require(ReplicatedStorage.Config.Rules)
local Vehicles = require(ReplicatedStorage.Config.Vehicles)
local Weapons = require(ReplicatedStorage.Config.Weapons)
local Combat = require(ReplicatedStorage.Simulation.Combat)
local Reticle = require(ReplicatedStorage:WaitForChild("Reticle"))
local Vehicle = require(ReplicatedStorage.Simulation.Vehicle)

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

local center = Vector2.new(0.5, 0.5)

-- Panel senjata (HUD v2): nama, siluet, peluru, dan slot 1-5
local COLORS = Interface.Colors
local SLOT_NAMES = { "Primary", "Secondary", "Melee", "Vest", "Heal" }
local weaponPanel = Instance.new("Frame")
weaponPanel.Name = "Weapon"
weaponPanel.BackgroundTransparency = 1
weaponPanel.Size = UDim2.fromOffset(490, 212)
weaponPanel.Parent = gui
Interface.Fit(weaponPanel, 1920, 1080, 0.3)

local function outlined(label: TextLabel): TextLabel
	label.TextStrokeTransparency = 0.6 -- tanpa panel di belakangnya, jadi perlu garis tepi
	return label
end
local weaponName = outlined(Interface.Label("WeaponName", "", 4, 0, 300, 30, Interface.Heavy, COLORS.Bone, Enum.TextXAlignment.Left, weaponPanel))
local ammoCount = outlined(Interface.Label("Ammo", "", 250, 16, 162, 100, Interface.Heavy, COLORS.Bone, Enum.TextXAlignment.Right, weaponPanel))
local magazine = outlined(Interface.Label("Magazine", "", 420, 68, 70, 36, Interface.Heavy, COLORS.Bone, Enum.TextXAlignment.Left, weaponPanel))
local meleeLabel = outlined(Interface.Label("Melee", "MELEE", 270, 52, 200, 46, Interface.Heavy, COLORS.Bone, Enum.TextXAlignment.Right, weaponPanel))

type Slot = { Plate: Frame, Key: TextLabel, View: ViewportFrame?, Weapon: string?, Icon: { Frame } }
local slots: { [string]: Slot } = {}
for index, slotName in SLOT_NAMES do
	local plate = Interface.Plate("Frame", slotName, (index - 1) * 93, 152, 100, 56, COLORS.Ink, 0.28, weaponPanel)
	local key = Interface.Label("Key", tostring(index), 18, 3, 20, 15, Interface.Heavy, COLORS.Bone, Enum.TextXAlignment.Left, plate)
	local icon: { Frame } = {}
	local shapes: { { number } } = if slotName == "Vest"
		then { { 39, 12, 7, 12 }, { 56, 12, 7, 12 }, { 36, 22, 30, 22 }, { 36, 32, 30, 2, 1 }, { 50, 24, 2, 20, 1 } }
		elseif slotName == "Heal" then { { 45, 13, 14, 3 }, { 45, 13, 3, 6 }, { 56, 13, 3, 6 }, { 35, 18, 34, 26 }, { 49, 23, 6, 16, 1 }, { 44, 28, 16, 6, 1 } }
		else {}
	for _, shape in shapes do
		local part = Instance.new("Frame")
		part.Position = UDim2.fromOffset(shape[1], shape[2])
		part.Size = UDim2.fromOffset(shape[3], shape[4])
		part.BackgroundColor3 = COLORS.Bone
		part.BorderSizePixel = 0
		part:SetAttribute("Cut", shape[5] == 1) -- lubang di ikon: sewarna panelnya
		part.Parent = plate
		table.insert(icon, part)
	end
	slots[slotName] = { Plate = plate, Key = key, Icon = icon }
end

local touch: any -- tombol sentuh, dibuat di bawah
-- Darah, vest, dan energy (HUD v2)
local BAR_WIDTH, LOW_HEALTH = 560, 0.3
local TRAIL_DELAY, TRAIL_SPEED = 0.4, 0.6 -- detik, lalu bagian bar per detik: potongan merah untuk darah yang baru hilang
local vitals = Instance.new("Frame")
vitals.Name = "Vitals"
vitals.AnchorPoint = Vector2.new(0.5, 1)
vitals.Position = UDim2.new(0.5, 0, 1, -28)
vitals.Size = UDim2.fromOffset(620, 62)
vitals.BackgroundTransparency = 1
vitals.Parent = gui
Interface.Fit(vitals, 1920, 1080, 0.5)
-- Satu lapisan bar dari potongan miring. Potongan yang terisi sebagian dipersempit, jadi ujungnya ikut miring
type Layer = { Parts: { Frame }, Starts: { number }, Widths: { number }, Overlaps: { number }, Slant: number, Height: number, Shown: number }
local PIECE_RATIO = 4 -- lebar/tinggi; potongan yang lebih lebar disusun dari beberapa bagian supaya miringnya tepat
local function makeLayer(name: string, x: number, y: number, height: number, count: number, gap: number, color: Color3, transparency: number): Layer
	local slant, step = height / 4, BAR_WIDTH / count
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.BackgroundTransparency = 1
	holder.Position = UDim2.fromOffset(x, y)
	holder.Size = UDim2.fromOffset(BAR_WIDTH + slant, height)
	holder.Parent = vitals
	local layer: Layer = { Parts = {}, Starts = {}, Widths = {}, Overlaps = {}, Slant = slant, Height = height, Shown = -1 }
	local split = math.ceil((step - gap) / (height * PIECE_RATIO - slant))
	local width = (step - gap) / split
	for index = 0, count * split - 1 do
		local start = math.floor(index / split) * step + index % split * width
		table.insert(layer.Starts, start)
		table.insert(layer.Widths, width)
		local overlap = if index % split < split - 1 then 2 else 0 -- menutup garis tipis di sambungan dalam satu potongan
		table.insert(layer.Overlaps, overlap)
		table.insert(layer.Parts, Interface.Plate("Frame", "Part", start, 0, width + slant + overlap, height, color, transparency, holder))
	end
	return layer
end
local function setLayer(layer: Layer, amount: number)
	local filled = math.clamp(amount, 0, 1) * BAR_WIDTH
	if math.abs(filled - layer.Shown) < 0.25 then
		return
	end
	layer.Shown = filled
	for index, part in layer.Parts do
		local width = math.clamp(filled - layer.Starts[index], 0, layer.Widths[index])
		part.Visible = width > 0.5
		local shown = width + layer.Slant + (if width >= layer.Widths[index] then layer.Overlaps[index] else 0)
		local size = UDim2.fromOffset(shown, layer.Height)
		if part.Visible and part.Size ~= size then
			part.Size = size
			Interface.Slant(part, shown, layer.Height)
		end
	end
end
-- Angka di dalam bar: gelap di atas bagian terisi, terang di bagian kosong, batasnya miring mengikuti ujung bar
local SLOPE = math.rad(14)
type Readout = { Label: TextLabel, Gradient: UIGradient, X: number, Y: number }
local function makeReadout(name: string, layerX: number, layerY: number, x: number, y: number, width: number, size: number): Readout
	local label = Interface.Label(name, "", layerX + x, layerY + y, width, size, Interface.Heavy, Color3.new(1, 1, 1), Enum.TextXAlignment.Left, vitals)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 14
	gradient.Parent = label
	return { Label = label, Gradient = gradient, X = x + width / 2, Y = y + size / 2 }
end
local function setReadout(readout: Readout, layer: Layer, value: number)
	readout.Label.Text = tostring(math.ceil(value))
	local edge = layer.Shown + layer.Slant * (1 - readout.Y / layer.Height) - readout.X
	local size = readout.Label.Size
	local length = math.min(size.X.Offset / math.cos(SLOPE), size.Y.Offset / math.sin(SLOPE))
	local cut = 0.5 + edge * math.cos(SLOPE) / length
	if cut <= 0.01 then
		readout.Gradient.Color = ColorSequence.new(COLORS.Bone)
	elseif cut >= 0.98 then
		readout.Gradient.Color = ColorSequence.new(COLORS.Ink)
	else
		readout.Gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, COLORS.Ink),
			ColorSequenceKeypoint.new(cut, COLORS.Ink),
			ColorSequenceKeypoint.new(cut + 0.01, COLORS.Bone),
			ColorSequenceKeypoint.new(1, COLORS.Bone),
		})
	end
end
local HEALTH_X, HEALTH_Y, HEALTH_HEIGHT, HEALTH_PARTS = 26, 22, 30, 5
local VEST_X, VEST_Y, VEST_HEIGHT = 34, 0, 18
local VEST_ICON_X = 13
makeLayer("VestBack", VEST_X, VEST_Y, VEST_HEIGHT, 4, 4, COLORS.Ink, 0.3)
local vestLayer = makeLayer("Vest", VEST_X, VEST_Y, VEST_HEIGHT, 4, 4, COLORS.Ally, 0)
makeLayer("HealthBack", HEALTH_X, HEALTH_Y, HEALTH_HEIGHT, HEALTH_PARTS, 4, COLORS.Ink, 0.3)
local trailLayer = makeLayer("HealthLost", HEALTH_X, HEALTH_Y, HEALTH_HEIGHT, HEALTH_PARTS, 4, COLORS.Enemy, 0)
local healthLayer = makeLayer("Health", HEALTH_X, HEALTH_Y, HEALTH_HEIGHT, HEALTH_PARTS, 4, COLORS.Bone, 0)
local healthReadout = makeReadout("HealthAmount", HEALTH_X, HEALTH_Y, 16, 1, 60, 28)
local vestReadout = makeReadout("VestAmount", VEST_X, VEST_Y, 34, 0, 60, 18)
local vestIcon: { Frame } = {}
for index, shape in { { 2, 0, 3, 5 }, { 10, 0, 3, 5 }, { 0, 4, 15, 9 } } do
	local part = Instance.new("Frame")
	part.Name = "VestIcon"
	part.Position = UDim2.fromOffset(VEST_X + VEST_ICON_X + shape[1], VEST_Y + 3 + shape[2])
	part.Size = UDim2.fromOffset(shape[3], shape[4])
	part.BorderSizePixel = 0
	part.Parent = vitals
	vestIcon[index] = part
end
local energyBack = Instance.new("Frame")
energyBack.Name = "Energy"
energyBack.Position = UDim2.fromOffset(HEALTH_X - 2, 56)
energyBack.Size = UDim2.fromOffset(BAR_WIDTH - 3, 5)
energyBack.BackgroundColor3 = COLORS.Ink
energyBack.BackgroundTransparency = 0.3
energyBack.BorderSizePixel = 0
energyBack.Parent = vitals
local energyFill = energyBack:Clone()
energyFill.Name = "Fill"
energyFill.Position = UDim2.new()
energyFill.BackgroundColor3 = COLORS.Amber
energyFill.BackgroundTransparency = 0
energyFill.Parent = energyBack

local trail, lastHealth, hurtAt = 1, 1, 0
local function updateVitals(health: number, vest: number, energy: number, deltaTime: number)
	local amount = health / Rules.Player.MaxHealth
	if amount < lastHealth then
		hurtAt = os.clock()
	end
	lastHealth = amount
	if os.clock() - hurtAt > TRAIL_DELAY then
		trail -= TRAIL_SPEED * deltaTime
	end
	trail = math.max(trail, amount)
	setLayer(trailLayer, trail)
	setLayer(healthLayer, amount)
	setLayer(vestLayer, vest / Rules.Player.MaxVest)
	energyFill.Size = UDim2.fromScale(math.clamp(energy, 0, 1), 1)
	local color = if amount <= LOW_HEALTH then COLORS.Enemy else COLORS.Bone
	for _, part in healthLayer.Parts do
		part.BackgroundColor3 = color
	end
	-- Saat darah kritis bar utamanya merah, jadi yang baru hilang dibuat putih pudar
	local critical = amount <= LOW_HEALTH
	for _, part in trailLayer.Parts do
		part.BackgroundColor3 = if critical then COLORS.Bone else COLORS.Enemy
		part.BackgroundTransparency = if critical then 0.7 else 0
	end
	setReadout(healthReadout, healthLayer, health)
	setReadout(vestReadout, vestLayer, vest)
	local iconColor = if vestLayer.Shown > VEST_ICON_X + 8 then COLORS.Ink else COLORS.Bone
	for _, part in vestIcon do
		part.BackgroundColor3 = iconColor
	end
end

-- Progress reload, heal, dan vest (HUD v2): nama, sisa detik, dan 12 potongan
local PROGRESS_SEGMENTS = 12
local progress = Instance.new("Frame")
progress.Name = "Progress"
progress.AnchorPoint = Vector2.new(0.5, 0.5)
progress.Position = UDim2.fromScale(0.5, 0.7)
progress.Size = UDim2.fromOffset(420, 66)
progress.BackgroundTransparency = 1
progress.Visible = false
progress.Parent = gui
Interface.Fit(progress, 1920, 1080, 0.55)
local progressLabel = outlined(Interface.Label("Title", "", 8, 10, 300, 28, Interface.Bold, COLORS.Bone, Enum.TextXAlignment.Left, progress))
local progressTime = outlined(Interface.Label("Time", "", 300, 0, 116, 40, Interface.Heavy, COLORS.Amber, Enum.TextXAlignment.Right, progress))
local progressParts: { Frame } = {}
for index = 1, PROGRESS_SEGMENTS do
	local x = (index - 1) * 35
	Interface.Plate("Frame", "Back", x, 46, 35, 18, COLORS.Ink, 0.3, progress)
	progressParts[index] = Interface.Plate("Frame", "Fill", x, 46, 35, 18, COLORS.Amber, 1, progress)
end

local function updateProgress(text: string, color: Color3, remaining: number, duration: number)
	progress.Visible = text ~= ""
	if text == "" then
		return
	end
	progressLabel.Text = text
	progressTime.Text = string.format("%.1f", math.max(remaining, 0))
	progressTime.TextColor3 = color
	local filled = math.clamp(1 - remaining / duration, 0, 1) * PROGRESS_SEGMENTS
	for index, part in progressParts do
		part.BackgroundColor3 = color
		part.BackgroundTransparency = 1 - math.clamp(filled - index + 1, 0, 1)
	end
end

-- Panel mobil (desain Figma HUD 5v5), di atas bar darah: mobil dan ban dari atas, darah mobil, dan kecepatan
local carPanel = Instance.new("Frame")
carPanel.Name = "Car"
carPanel.AnchorPoint = Vector2.new(0.5, 1)
carPanel.BackgroundTransparency = 1
carPanel.Size = UDim2.fromOffset(600, 98)
carPanel.Visible = false
carPanel.Parent = gui
Interface.Fit(carPanel, 1920, 1080, 0.5) -- sama dengan bar darah

local function makeCarShape(name: string, x: number, y: number, width: number, height: number, corner: number, color: Color3): Frame
	local shape = Instance.new("Frame")
	shape.Name = name
	shape.BorderSizePixel = 0
	shape.BackgroundColor3 = color
	shape.Position, shape.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(width, height)
	Instance.new("UICorner", shape).CornerRadius = UDim.new(0, corner)
	shape.Parent = carPanel
	return shape
end
local tires: { [string]: Frame } = {
	WheelFL = makeCarShape("WheelFL", 0, 11, 12, 25, 3, COLORS.Bone),
	WheelFR = makeCarShape("WheelFR", 52, 11, 12, 25, 3, COLORS.Bone),
	WheelRL = makeCarShape("WheelRL", 0, 62, 12, 25, 3, COLORS.Bone),
	WheelRR = makeCarShape("WheelRR", 52, 62, 12, 25, 3, COLORS.Bone),
}
local carBody = Instance.new("UIStroke")
carBody.Thickness = 2
carBody.Color = COLORS.Bone
carBody.Parent = makeCarShape("Body", 16, 2, 32, 94, 11, COLORS.Ink)
makeCarShape("Stripe", 25, 8, 4, 18, 0, COLORS.Amber)
makeCarShape("Stripe", 35, 8, 4, 18, 0, COLORS.Amber)
makeCarShape("Windshield", 20, 30, 24, 14, 4, COLORS.Bone)
makeCarShape("RearWindow", 20, 71, 24, 10, 3, COLORS.Bone)

local carName = outlined(Interface.Label("CarName", "", 104, 7, 200, 31, Interface.Heavy, COLORS.Bone, Enum.TextXAlignment.Left, carPanel))
carName.AutomaticSize = Enum.AutomaticSize.X
carName.Size = UDim2.fromOffset(0, 31)
local tireWarning = outlined(Interface.Label("TireOut", "", 200, 17, 200, 18, Interface.Bold, COLORS.Enemy, Enum.TextXAlignment.Left, carPanel))
local carHealthLabel = outlined(Interface.Label("CarHealth", "", 400, 7, 105, 31, Interface.Heavy, COLORS.Bone, Enum.TextXAlignment.Right, carPanel))
local carSpeed = outlined(Interface.Label("Speed", "0", 522, 4, 100, 68, Interface.Heavy, COLORS.Bone, Enum.TextXAlignment.Left, carPanel))
outlined(Interface.Label("Unit", "SPEED", 524, 70, 80, 17, Interface.Bold, COLORS.Amber, Enum.TextXAlignment.Left, carPanel))

-- Bar dari potongan miring; potongan yang terisi sebagian dipersempit, jadi ujungnya tetap miring
type Strip = { Parts: { Frame }, Step: number, Width: number, Height: number }
local function makeStrip(y: number, height: number, count: number, gap: number, color: Color3): Strip
	local step = 408 / count
	local strip: Strip = { Parts = {}, Step = step, Width = step - gap + height / 4, Height = height }
	for index = 1, count do
		Interface.Plate("Frame", "Back", 94 + (index - 1) * step, y, strip.Width, height, COLORS.Ink, 0.1, carPanel)
		strip.Parts[index] = Interface.Plate("Frame", "Fill", 94 + (index - 1) * step, y, strip.Width, height, color, 0, carPanel)
	end
	return strip
end
local function setStrip(strip: Strip, amount: number, color: Color3)
	local slant = strip.Height / 4
	for index, piece in strip.Parts do
		local part = math.clamp(amount * #strip.Parts - index + 1, 0, 1)
		local width = math.round(slant + (strip.Width - slant) * part)
		piece.Visible = part > 0.05
		piece.BackgroundColor3 = color
		if piece.Visible and piece.Size.X.Offset ~= width then
			piece.Size = UDim2.fromOffset(width, strip.Height)
			Interface.Slant(piece, width, strip.Height)
		end
	end
end
local healthStrip = makeStrip(41, 21, 12, 3, COLORS.Bone)
local speedStrip = makeStrip(69, 8, 24, 3, COLORS.Amber)

local function updateCar(car: Instance?)
	local chassis = car and car:FindFirstChild("Chassis") :: BasePart?
	local left = chassis and chassis:GetAttribute("Health")
	carPanel.Visible = left ~= nil
	if not (car and chassis and left) then
		return
	end
	carPanel.Position = UDim2.new(0.5, 0, 1, -28 - vitals.AbsoluteSize.Y - 14)
	local config = Vehicles.Types[car:GetAttribute("VehicleType")]
	local part = math.clamp(left / config.MaxHealth, 0, 1)
	local color = if part <= Vehicles.SmokeBelow then COLORS.Enemy else COLORS.Bone
	carName.Text = if left > 0 then string.upper(config.DisplayName) else "GET OUT!"
	carName.TextColor3 = if left > 0 then COLORS.Bone else COLORS.Enemy
	carHealthLabel.Text, carHealthLabel.TextColor3 = tostring(math.ceil(left)), color
	setStrip(healthStrip, part, color)
	local speed = chassis.AssemblyLinearVelocity.Magnitude
	carSpeed.Text = tostring(math.round(speed))
	setStrip(speedStrip, math.clamp(speed / config.MaxSpeed, 0, 1), COLORS.Amber)

	local popped = 0
	for name, tire in tires do
		local health = (chassis:GetAttribute(name) or 0) / Vehicles.TireMaxHealth
		popped += if health <= 0 then 1 else 0
		tire.BackgroundColor3 = if health <= 0 then COLORS.Enemy elseif health < 1 then COLORS.Amber else COLORS.Bone
	end
	tireWarning.Text = if popped == 0 then "" elseif popped == 1 then "TIRE OUT" else `{popped} TIRES OUT`
	local scale = (carPanel:FindFirstChildOfClass("UIScale") :: UIScale).Scale
	tireWarning.Position = UDim2.fromOffset(104 + carName.TextBounds.X / scale + 14, 17) -- TextBounds sudah dikali skala layar
end

local shownWeapon: string? = nil
local gunView: ViewportFrame? = nil
local rounds: { Frame } = {}

-- Siluet dan potongan bar dibuat ulang hanya saat senjatanya berganti
local function showWeapon(name: string, size: number)
	if shownWeapon == name then
		return
	end
	shownWeapon = name
	if gunView then
		gunView:Destroy()
	end
	gunView = Interface.Silhouette(ReplicatedStorage.WeaponModels[name], 0, 34, 270, 82, COLORS.Bone, weaponPanel)
	for _, round in rounds do
		round:Destroy()
	end
	rounds = {}
	local step = 478 / math.max(size, 1)
	for index = 1, size do
		rounds[index] = Interface.Plate("Frame", "Round", (index - 1) * step, 124, step, 14, COLORS.Amber, 0, weaponPanel)
	end
end

local function updateWeapon(root: Instance, slot: string, item: string)
	weaponPanel.Visible = slot ~= ""
	if slot == "" then
		return
	end
	local isTouch = touch.Visible
	weaponPanel.AnchorPoint = Vector2.new(1, if isTouch then 0 else 1)
	weaponPanel.Position = if isTouch then UDim2.new(1, -8, 0, 0) else UDim2.new(1, -28, 1, -28)
	local name = root:GetAttribute(slot)
	local config = Weapons[name]
	showWeapon(name, if config then config.MagazineSize else 0)
	weaponName.Text = string.upper(if config then config.DisplayName else Melee[name].DisplayName)
	local ammo = if config then root:GetAttribute(slot .. "Ammo") else 0
	ammoCount.Visible, magazine.Visible, meleeLabel.Visible = config ~= nil, config ~= nil, config == nil
	ammoCount.Text = tostring(ammo)
	magazine.Text = if config then `/{config.MagazineSize}` else ""
	for index, round in rounds do
		local loaded = index <= ammo
		round.BackgroundColor3 = if loaded then COLORS.Amber else COLORS.Ink
		round.BackgroundTransparency = if loaded then 0 else 0.4
	end
	local active = if item ~= "" then item else slot
	for slotName, entry in slots do
		local selected = slotName == active
		local color = if selected then COLORS.Ink else COLORS.Bone
		entry.Plate.Visible = not isTouch and not (slotName == "Primary" and workspace:GetAttribute("PistolRound") == true)
		entry.Plate.BackgroundColor3 = if selected then COLORS.Amber else COLORS.Ink
		entry.Plate.BackgroundTransparency = if selected then 0 else 0.28
		entry.Key.TextColor3 = color
		for _, part in entry.Icon do
			part.BackgroundColor3 = if part:GetAttribute("Cut") then entry.Plate.BackgroundColor3 else color
		end
		local weapon = root:GetAttribute(slotName)
		if #entry.Icon == 0 and weapon and weapon ~= entry.Weapon then
			if entry.View then
				entry.View:Destroy()
			end
			entry.Weapon = weapon
			entry.View = Interface.Silhouette(ReplicatedStorage.WeaponModels[weapon], 22, 17, 60, 28, color, entry.Plate)
		end
		if entry.View then
			entry.View.ImageColor3 = color
		end
	end
end

-- Tepat di tengah viewport, sama dengan arah kamera
local crosshairGui = Instance.new("ScreenGui")
crosshairGui.Name = "Crosshair"
crosshairGui.ResetOnSpawn = false
crosshairGui.ScreenInsets = Enum.ScreenInsets.None
crosshairGui.Parent = player.PlayerGui
Reticle.Create(crosshairGui)

-- Muncul saat aim, di titik yang akan kena, kalau tembok dekat menghalangi peluru sebelum sampai ke crosshair
local blockedMark = make("TextLabel", "Blocked", center, UDim2.new(), UDim2.fromOffset(22, 22), crosshairGui)
blockedMark.BackgroundTransparency = 1
blockedMark.TextColor3 = Color3.fromRGB(255, 70, 70)
blockedMark.Text = "X"

-- Sentuh: tombol mengisi InputAction yang sama dengan keyboard
touch = make("Frame", "TouchControls", Vector2.zero, UDim2.new(), UDim2.fromScale(1, 1), gui)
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
	EnterAction = { "EXIT", 0.6, 0.35, 0.12 },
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

RunService.RenderStepped:Connect(function(deltaTime: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local health = root and root:GetAttribute("Health")
	gui.Enabled = health ~= nil and not player:GetAttribute("HudHidden") -- disembunyikan saat mati dan di layar hasil (Controllers/RoundHud)
	if not (root and health) then
		return
	end

	local vest = root:GetAttribute("Vest")

	touch.RollAction.Visible = root:GetAttribute("Aiming") == true
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		touch.CrouchAction.BackgroundColor3 = if humanoid:GetAttribute("Crouching") then Color3.fromRGB(200, 160, 60) else Color3.fromRGB(20, 20, 24)
	end
	updateVitals(health, vest, if humanoid then Combat.Energy(humanoid) else 0, deltaTime)
	local onFoot = not (humanoid and humanoid.SeatPart)
	local armed = Combat.WeaponsAllowed(root.Position)
	for _, name in { "FireAction", "AimAction", "ReloadAction", "SecondaryAction" } do
		touch[name].Visible = armed
	end
	vitals.Visible = armed
	crosshairGui.Enabled = armed and not player:GetAttribute("HudHidden")
	touch.PrimaryAction.Visible = onFoot and armed and not workspace:GetAttribute("PistolRound")
	touch.MeleeAction.Visible = onFoot and armed
	touch.EnterAction.Visible = not onFoot -- naik lewat tombol di mobilnya

	local slot = root:GetAttribute("Slot")
	local weapon = if slot ~= "" then Weapons[root:GetAttribute(slot)] else nil
	updateWeapon(root, slot, root:GetAttribute("Item"))
	updateCar(Combat.CarOf(character))

	local item, reloadEndsAt = root:GetAttribute("Item"), root:GetAttribute("ReloadEndsAt")
	local text, color, remaining, duration = "", COLORS.Amber, 0, 1
	if item ~= "" then
		duration = Rules.Items[item].UseTime
		color = if item == "Heal" then COLORS.Bone else COLORS.Ally
		text, remaining = if item == "Heal" then "HEALING" else "EQUIPPING VEST", root:GetAttribute("ItemEndsAt") - time()
	elseif weapon and reloadEndsAt > 0 then
		duration = (weapon.Handling :: Weapons.Handling).ReloadTime
		text, remaining = "RELOADING", reloadEndsAt - time()
	end
	updateProgress(text, color, remaining, duration)

	local blocked = false
	local target: Instance? = nil -- yang akan kena; crosshair memerah kalau musuh
	if weapon then
		local camera = workspace.CurrentCamera
		local trace = Combat.Trace(character, root, camera.CFrame, (weapon.Handling :: Weapons.Handling).Range, 0)
		local distance = (trace.HitPoint - trace.Origin).Magnitude
		target = trace.Target
		blocked = root:GetAttribute("Aiming") and distance <= Rules.Player.BlockedMarkRange and (trace.AimPoint - trace.Origin).Magnitude - distance > 1
		local point = camera:WorldToViewportPoint(trace.HitPoint)
		blockedMark.Position = UDim2.fromOffset(point.X, point.Y)
	end
	-- Di mobil: crosshair memudar kalau arahnya terlalu ke belakang untuk ditembak
	local seat = weapon and (humanoid :: Humanoid).SeatPart :: BasePart?
	local reachable = not seat or Vehicle.CanAim((humanoid :: Humanoid):GetAttribute("AimYaw") or 0)
	blockedMark.Visible = blocked and reachable
	Reticle.Update(deltaTime, root, weapon, target, reachable)
end)
