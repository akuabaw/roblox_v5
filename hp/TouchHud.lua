--!strict
-- Susunan HUD untuk layar sentuh (HP dan tablet). Sama persis di Test Fire dan Test Ingame; kalau diubah, salin ke yang satunya.
-- Dipakai Controllers.HUD (tombol, senjata, bar darah), dan Resize dipakai peta, LEAVE, dan HUD Lobby. Versi PC tidak tersentuh.
-- Semua angka dalam satuan rancangan: layar setinggi HEIGHT dan selebar WIDTH, diperbesar mengikuti layar.
-- Mengubah posisi tombol cukup di ROUND: dari tepi (x, y ke tengah tombol) dan garis tengahnya.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local Weapons = require(ReplicatedStorage.Config:WaitForChild("Weapons"))

local COLORS, HEAVY = Interface.Colors, Interface.Heavy
local LEFT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center

local WIDTH, HEIGHT = 586, 289
local FINE = 4 -- isi digambar 4x lebih besar lalu dikecilkan, supaya huruf dan miringnya halus
local ICONS, CELL = "rbxassetid://110158169228964", 128 -- 4 kolom, 3 baris
local ROW = 512 / 3 -- jarak antar baris di gambarnya
local CELLS: { [string]: number } = { Fire = 0, Aim = 1, Run = 2, Jump = 3, Crouch = 4, Roll = 5, Reload = 6, Mark = 7, Knife = 8, Vest = 9, Heal = 10, Leave = 11 }
local DARK, SOLID = 0.55, 0.15 -- tembus pandang: tombol gelap, dan yang kuning
local ROUNDS = 10 -- potongan bar peluru di kartu

type Spec = { Icon: string, Text: string, Side: number, X: number, Y: number, Size: number, Main: boolean? }
-- Side: 0 = dari kiri, 1 = dari kanan. Y selalu dari bawah
local ROUND: { [string]: Spec } = {
	FireAction = { Icon = "Fire", Text = "FIRE", Side = 1, X = 90, Y = 101, Size = 66, Main = true },
	FireLeft = { Icon = "Fire", Text = "FIRE", Side = 0, X = 43, Y = 134, Size = 46, Main = true },
	SprintAction = { Icon = "Run", Text = "RUN", Side = 0, X = 109, Y = 103, Size = 42 },
	AimAction = { Icon = "Aim", Text = "AIM", Side = 1, X = 23, Y = 163, Size = 42 },
	Jump = { Icon = "Jump", Text = "JUMP", Side = 1, X = 25, Y = 101, Size = 42 },
	CrouchAction = { Icon = "Crouch", Text = "CROUCH", Side = 1, X = 33, Y = 37, Size = 42 },
	RollAction = { Icon = "Roll", Text = "ROLL", Side = 1, X = 86, Y = 33, Size = 42 },
	ReloadAction = { Icon = "Reload", Text = "RELOAD", Side = 1, X = 149, Y = 31, Size = 42 },
	Mark = { Icon = "Mark", Text = "MARK", Side = 1, X = 71, Y = 162, Size = 42 },
	EnterAction = { Icon = "Leave", Text = "EXIT", Side = 1, X = 119, Y = 159, Size = 42 },
}
local LOBBY_Y = 125 -- CROUCH dan JUMP di Lobby: di atas party dan PLAY. Dari tepi layar, bukan dari area aman (BottomInset)
local TOGGLES = { AimAction = true, SprintAction = true } -- ketuk untuk aktif, ketuk lagi untuk lepas, supaya jempol bebas

local player = Players.LocalPlayer

local TouchHud = {}

function TouchHud.Active(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

-- Piksel per satuan rancangan
function TouchHud.Scale(): number
	local view = (workspace.CurrentCamera :: Camera).ViewportSize
	return math.min(view.X / WIDTH, view.Y / HEIGHT)
end

-- Piksel antara bawah area aman (tempat HUD biasa) dan tepi bawah layar; 0 di HP tanpa garis home
local probes: { ScreenGui } = {}
function TouchHud.BottomInset(): number
	if #probes == 0 then
		for index, insets in { Enum.ScreenInsets.None, Enum.ScreenInsets.CoreUISafeInsets } do
			local probe = Instance.new("ScreenGui")
			probe.Name = "TouchProbe"
			probe.ResetOnSpawn = false
			probe.ScreenInsets = insets
			probe.Parent = player:WaitForChild("PlayerGui")
			probes[index] = probe
		end
	end
	local full, safe = probes[1], probes[2]
	return math.max(0, full.AbsolutePosition.Y + full.AbsoluteSize.Y - safe.AbsolutePosition.Y - safe.AbsoluteSize.Y)
end

-- Di layar sentuh, skala object (yang dibuat Interface.Fit) diganti: factor = satuan rancangan per piksel aslinya
-- at = letaknya di layar sentuh, dalam satuan rancangan dari jangkar object itu; kosong = letaknya tidak diubah
function TouchHud.Resize(object: GuiObject, factor: number, at: Vector2?)
	local scale = object:FindFirstChildOfClass("UIScale") :: UIScale
	local normal, home = scale.Scale, object.Position
	local expected = normal
	local function update()
		if math.abs(scale.Scale - expected) > 1e-4 then
			normal = scale.Scale -- Interface.Fit baru saja mengubahnya, sinyalnya belum sampai
		end
		expected = if TouchHud.Active() then TouchHud.Scale() * factor else normal
		scale.Scale = expected
		if at then
			local pixel = TouchHud.Scale()
			object.Position = if TouchHud.Active() then UDim2.new(home.X.Scale, math.round(at.X * pixel), home.Y.Scale, math.round(at.Y * pixel)) else home
		end
	end
	scale:GetPropertyChangedSignal("Scale"):Connect(function()
		if math.abs(scale.Scale - expected) > 1e-4 then -- diubah Interface.Fit
			normal = scale.Scale
			update()
		end
	end)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(update)
	;(workspace.CurrentCamera :: Camera):GetPropertyChangedSignal("ViewportSize"):Connect(function()
		task.defer(update)
	end)
	update()
end

-- Tulisan kecil yang di layar sentuh perlu lebih besar supaya terbaca
function TouchHud.Text(label: TextLabel, size: number)
	local normal = label.TextSize
	local function update()
		label.TextSize = if TouchHud.Active() then size else normal
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(update)
	update()
end

function TouchHud.Icon(name: string, x: number, y: number, size: number, color: Color3, parent: Instance): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = "Icon"
	image.BackgroundTransparency = 1
	image.Position = UDim2.fromOffset(x, y)
	image.Size = UDim2.fromOffset(size, size)
	image.Image = ICONS
	image.ImageRectSize = Vector2.one * CELL
	image.ImageRectOffset = Vector2.new(CELLS[name] % 4 * CELL, CELLS[name] // 4 * ROW)
	image.ImageColor3 = color
	image.Parent = parent
	return image
end

local function makeHolder(name: string, anchor: Vector2, parent: Instance): Frame
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.AnchorPoint = anchor
	holder.Position = UDim2.fromScale(anchor.X, anchor.Y)
	holder.Size = UDim2.fromOffset(0, 0)
	holder.BackgroundTransparency = 1
	holder.Parent = parent
	Instance.new("UIScale").Parent = holder
	return holder
end

-- Lingkaran tipis dengan ikon dan tulisan kecil
local function decorate(button: GuiObject, spec: Spec)
	local size = spec.Size * FINE
	local color = if spec.Main then COLORS.Ink else COLORS.Bone
	button.Size = UDim2.fromOffset(size, size)
	button.BackgroundColor3 = if spec.Main then COLORS.Amber else COLORS.Ink
	button.BackgroundTransparency = if spec.Main then SOLID else DARK
	button.BorderSizePixel = 0
	Instance.new("UICorner", button).CornerRadius = UDim.new(0.5, 0)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = COLORS.Bone
	stroke.Thickness = 1.3
	stroke.Transparency = if spec.Main then 0.1 else 0.5
	stroke.Parent = button
	local icon = size * 0.52
	TouchHud.Icon(spec.Icon, (size - icon) / 2, size * 0.14, icon, color, button)
	local text = size * (if spec.Main then 0.15 else 0.17)
	local label = Interface.Label("Title", spec.Text, -20, size * 0.66, size + 40, text, HEAVY, color, CENTER, button)
	if not spec.Main then
		label.TextStrokeTransparency = 0.75
	end
end

local function setActive(button: GuiObject, active: boolean)
	local color = if active then COLORS.Ink else COLORS.Bone
	button.BackgroundColor3 = if active then COLORS.Amber else COLORS.Ink
	button.BackgroundTransparency = if active then SOLID else DARK
	for _, item in button:GetChildren() do
		if item:IsA("ImageLabel") then
			item.ImageColor3 = color
		elseif item:IsA("TextLabel") then
			item.TextColor3 = color
			item.TextStrokeTransparency = if active then 1 else 0.75
		end
	end
end

-- Kartu senjata dan kotak kecil; plate lebar tersusun dari potongan, jadi semuanya diwarnai
local function paint(plate: GuiObject, active: boolean)
	local color, clear = if active then COLORS.Amber else COLORS.Ink, if active then SOLID else DARK
	local pieces = false
	for _, item in plate:GetChildren() do
		if item.Name == "Piece" then
			pieces = true
			;(item :: Frame).BackgroundColor3, (item :: Frame).BackgroundTransparency = color, clear
		end
	end
	if not pieces then
		plate.BackgroundColor3, plate.BackgroundTransparency = color, clear
	end
end

type Card = { Plate: TextButton, Name: TextLabel, Ammo: TextLabel, Size: TextLabel, Rounds: { Frame }, View: ViewportFrame?, Weapon: string?, Look: string }

export type Pad = {
	Buttons: { [string]: GuiObject },
	Step: (root: BasePart?, armed: boolean, onFoot: boolean) -> (),
}

-- touch = Frame selayar penuh milik CombatHUD. hasMark = tombol MARK ada (hanya di Match)
function TouchHud.Build(touch: Frame, context: Instance, hasMark: boolean): Pad
	local sides = { [0] = makeHolder("Left", Vector2.new(0, 1), touch), [1] = makeHolder("Right", Vector2.new(1, 1), touch) }
	local middle = makeHolder("Middle", Vector2.new(0.5, 1), touch)
	local buttons: { [string]: GuiObject } = {}

	local function bind(action: string, button: GuiButton)
		local binding = Instance.new("InputBinding")
		binding.UIButton = button
		binding.Parent = context:WaitForChild(action)
	end

	-- FIRE: kedua tombolnya mengisi satu binding. Jarinya diikuti sampai diangkat, jadi tetap menembak saat jari bergeser membidik
	local fire = Instance.new("InputBinding")
	fire.Type = Enum.InputBindingType.Scriptable
	fire.Parent = context:WaitForChild("FireAction")
	local fingers: { [InputObject]: boolean } = {}
	local function release(input: InputObject?)
		if input and not fingers[input] or next(fingers) == nil then
			return
		end
		if input then
			fingers[input] = nil
		else
			table.clear(fingers)
		end
		if next(fingers) == nil then
			fire:Fire(false)
		end
	end
	UserInputService.InputEnded:Connect(release)
	UserInputService.WindowFocusReleased:Connect(function()
		release(nil)
	end)

	for name, spec in ROUND do
		if name == "Jump" or name == "Mark" and not hasMark then
			continue -- Jump memakai tombol bawaan Roblox, lihat bawah
		end
		local button = Instance.new("TextButton")
		button.Name = name
		button.Text = ""
		button.AutoButtonColor = false
		button.AnchorPoint = Vector2.new(0.5, 0.5)
		button.Position = UDim2.fromOffset((if spec.Side == 0 then spec.X else -spec.X) * FINE, -spec.Y * FINE)
		decorate(button, spec)
		button.Parent = sides[spec.Side]
		buttons[name] = button
		if TOGGLES[name] then
			local on = false
			local binding = Instance.new("InputBinding")
			binding.Type = Enum.InputBindingType.Scriptable
			binding.Parent = context:WaitForChild(name)
			button.Activated:Connect(function()
				on = not on
				setActive(button, on)
				binding:Fire(on)
			end)
		elseif spec.Main then
			button.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.Touch and input.UserInputState == Enum.UserInputState.Begin then
					fingers[input] = true
					fire:Fire(true)
				end
			end)
		elseif name ~= "Mark" then -- MARK diisi Controllers.Mark
			bind(name, button)
		end
	end

	-- Kartu senjata di atas bar darah: secondary kiri, primary kanan
	local cards: { [string]: Card } = {}
	for slot, x in { Secondary = -79, Primary = 4 } :: { [string]: number } do
		local plate = Interface.Plate("TextButton", slot .. "Action", x * FINE, -50 * FINE, 80 * FINE, 26 * FINE, COLORS.Ink, DARK, middle) :: TextButton
		local card: Card = {
			Plate = plate,
			Name = Interface.Label("WeaponName", "", 46, 9, 150, 24, HEAVY, COLORS.Bone, LEFT, plate),
			Ammo = Interface.Label("Ammo", "", 176, 22, 84, 54, HEAVY, COLORS.Bone, Enum.TextXAlignment.Right, plate),
			Size = Interface.Label("Magazine", "", 264, 46, 50, 25, HEAVY, COLORS.Bone, LEFT, plate),
			Rounds = {}, View = nil, Weapon = nil, Look = "",
		}
		for index = 1, ROUNDS do
			card.Rounds[index] = Interface.Plate("Frame", "Round", 14 + (index - 1) * 28, 86, 27, 9, COLORS.Amber, 0, plate)
		end
		bind(slot .. "Action", plate)
		cards[slot], buttons[slot .. "Action"] = card, plate
	end

	-- Kotak kecil: pisau di kanan kartu, vest dan heal di kedua ujung bar darah
	local boxes: { [string]: { Plate: GuiObject, Active: boolean? } } = {}
	for action, spec in {
		MeleeAction = { "Knife", "KNIFE", 87, 50, 26, 26, 0 },
		VestAction = { "Vest", "VEST", -110, 22, 27, 19, -14 },
		HealAction = { "Heal", "HEAL", 80, 22, 27, 19, 14 },
	} :: { [string]: { any } } do
		local width, height = spec[5] * FINE, spec[6] * FINE
		-- Area pencetnya lebih lebar ke luar daripada gambarnya
		local extra = spec[7] * FINE
		local hit = Instance.new("TextButton")
		hit.Name = action
		hit.Text = ""
		hit.BackgroundTransparency = 1
		hit.Position = UDim2.fromOffset(spec[3] * FINE + math.min(extra, 0), -spec[4] * FINE)
		hit.Size = UDim2.fromOffset(width + math.abs(extra), height)
		hit.Parent = middle
		local plate = Interface.Plate("Frame", "Plate", math.max(-extra, 0), 0, width, height, COLORS.Ink, DARK, hit)
		local icon, text = height * 0.56, if height > 90 then 23 else 21
		TouchHud.Icon(spec[1], (width - icon) / 2 + 2, height * 0.06, icon, COLORS.Bone, plate)
		Interface.Label("Title", spec[2], -4, height - text - 7, width, text, HEAVY, COLORS.Bone, CENTER, plate)
		bind(action, hit)
		boxes[action], buttons[action] = { Plate = plate, Active = nil }, hit
	end

	local function updateCard(slot: string, card: Card, root: BasePart, active: boolean)
		local weapon = root:GetAttribute(slot)
		local config = Weapons[weapon]
		if not config then
			return
		end
		local ammo = root:GetAttribute(slot .. "Ammo") or 0
		local look = `{weapon} {ammo} {active}`
		if card.Look == look then
			return
		end
		card.Look = look
		local color = if active then COLORS.Ink else COLORS.Bone
		if card.Weapon ~= weapon then
			card.Weapon = weapon
			if card.View then
				card.View:Destroy()
			end
			card.View = Interface.Silhouette(ReplicatedStorage.WeaponModels[weapon], 24, 34, 156, 48, color, card.Plate)
		end
		;(card.View :: ViewportFrame).ImageColor3 = color
		card.Name.Text, card.Ammo.Text, card.Size.Text = string.upper(config.DisplayName), tostring(ammo), `/{config.MagazineSize}`
		card.Name.TextColor3, card.Ammo.TextColor3, card.Size.TextColor3 = color, color, color
		paint(card.Plate, active)
		local filled = math.ceil(ammo / config.MagazineSize * ROUNDS)
		for index, round in card.Rounds do
			round.BackgroundColor3 = if index <= filled then (if active then COLORS.Ink else COLORS.Amber) else COLORS.Bone
			round.BackgroundTransparency = if index <= filled then 0 else 0.7
		end
	end

	-- Tombol lompat bawaan Roblox dipindah dan digambar ulang, jadi cara kerjanya tetap bawaan
	local face: Frame? = nil
	local function placeJump(lobby: boolean, scale: number)
		local touchGui = player:FindFirstChild("PlayerGui") and player.PlayerGui:FindFirstChild("TouchGui")
		local frame = touchGui and touchGui:FindFirstChild("TouchControlFrame")
		local jump = frame and frame:FindFirstChild("JumpButton") :: ImageButton?
		if not (frame and jump) then
			return
		end
		if not face or face.Parent ~= jump then
			face = Instance.new("Frame")
			;(face :: Frame).Name = "Face"
			Instance.new("UIScale").Parent = face
			decorate(face :: Frame, ROUND.Jump)
			;(face :: Frame).Parent = jump
		end
		local spec = ROUND.Jump
		local size = spec.Size * scale
		local corner = touch.AbsolutePosition + touch.AbsoluteSize - (frame :: GuiObject).AbsolutePosition
		local at = corner - Vector2.new(spec.X, if lobby then LOBBY_Y - TouchHud.BottomInset() / scale else spec.Y) * scale - Vector2.one * size / 2
		local position, whole = UDim2.fromOffset(math.round(at.X), math.round(at.Y)), UDim2.fromOffset(math.round(size), math.round(size))
		if jump.Position ~= position or jump.Size ~= whole then
			jump.Position, jump.Size = position, whole
		end
		jump.ImageTransparency = 1
		;(face :: Frame).Visible = not player:GetAttribute("HudHidden") -- mati atau layar akhir
		;((face :: Frame):FindFirstChildOfClass("UIScale") :: UIScale).Scale = scale / FINE
	end

	local function step(root: BasePart?, armed: boolean, onFoot: boolean)
		local scale = TouchHud.Scale()
		for _, holder in { sides[0], sides[1], middle } do
			(holder:FindFirstChildOfClass("UIScale") :: UIScale).Scale = scale / FINE
		end
		placeJump(not armed, scale)
		local crouch = ROUND.CrouchAction
		buttons.CrouchAction.Position = if armed
			then UDim2.fromOffset(-crouch.X * FINE, -crouch.Y * FINE)
			else UDim2.fromOffset(-(ROUND.Jump.X + 48) * FINE, -(LOBBY_Y - TouchHud.BottomInset() / scale) * FINE)
		if not root then
			return
		end
		local humanoid = (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
		setActive(buttons.CrouchAction, humanoid ~= nil and humanoid:GetAttribute("Crouching") == true)
		local item = root:GetAttribute("Item")
		local active = if item ~= nil and item ~= "" then item else root:GetAttribute("Slot")
		for slot, card in cards do
			updateCard(slot, card, root, slot == active)
		end
		for action, box in boxes do
			local on = action == `{active}Action`
			if box.Active ~= on then
				box.Active = on
				paint(box.Plate, on)
				for _, part in box.Plate:GetChildren() do
					if part:IsA("ImageLabel") then
						part.ImageColor3 = if on then COLORS.Ink else COLORS.Bone
					elseif part:IsA("TextLabel") then
						part.TextColor3 = if on then COLORS.Ink else COLORS.Bone
					end
				end
			end
		end
		buttons.FireAction.Visible, buttons.FireLeft.Visible = armed, armed
		if not armed or player:GetAttribute("MenuOpen") then
			release(nil)
		end
		for input in table.clone(fingers) do -- pengaman kalau InputEnded terlewat
			if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
				release(input)
			end
		end
		buttons.AimAction.Visible, buttons.ReloadAction.Visible = armed, armed
		buttons.SprintAction.Visible = armed and onFoot
		buttons.RollAction.Visible = armed and root:GetAttribute("Aiming") == true
		buttons.EnterAction.Visible = not onFoot -- naik lewat tombol di mobilnya
		buttons.SecondaryAction.Visible = armed
		buttons.PrimaryAction.Visible = onFoot and armed and not workspace:GetAttribute("PistolRound")
		buttons.MeleeAction.Visible = onFoot and armed
		buttons.VestAction.Visible, buttons.HealAction.Visible = armed, armed
	end

	return { Buttons = buttons, Step = step }
end

-- Tombol kecil yang menempel di sisi kanan peta: sisi kiri lurus, sisi kanan miring, garis kuning di bawah. Tingginya 82 piksel
local function makeTab(parent: Instance): TextButton
	local button = Instance.new("TextButton")
	button.Name = "Toggle"
	button.Text = ""
	button.BackgroundTransparency = 1
	button.Size = UDim2.fromOffset(46 * FINE, 84) -- lebih lebar dari gambarnya
	button.Parent = parent
	local function slab(y: number, height: number, width: number, color: Color3)
		Interface.Plate("Frame", "Slab", 20, y, width - 20, height, color, 0, button)
		local straight = Instance.new("Frame")
		straight.Name = "Straight"
		straight.BorderSizePixel = 0
		straight.BackgroundColor3 = color
		straight.Position = UDim2.fromOffset(0, y)
		straight.Size = UDim2.fromOffset(50, height)
		straight.Parent = button
	end
	slab(0, 82, 116, Color3.fromRGB(14, 11, 20))
	slab(7, 62, 108, COLORS.Ink)
	slab(69, 7, 92, COLORS.Amber)
	return button
end

function TouchHud.LeaveTab(parent: Instance): TextButton
	local button = makeTab(parent)
	TouchHud.Icon("Leave", 31, 6, 36, COLORS.Bone, button)
	Interface.Label("Title", "LEAVE", 2, 41, 96, 24, HEAVY, COLORS.Bone, CENTER, button)
	return button
end

-- Pilih senjata: hanya gambar senjata
function TouchHud.WeaponsTab(parent: Instance): TextButton
	local button = makeTab(parent)
	button.Name = "WeaponsTab"
	Interface.Silhouette(ReplicatedStorage:WaitForChild("WeaponModels"):WaitForChild("Bastion") :: Model, 8, 17, 86, 42, COLORS.Bone, button)
	return button
end

return TouchHud
