--!strict
-- Gaya bersama semua UI (desain Figma "Versus 5 - HUD", page HUD v2): warna, font, dan panel miring.
-- Panel miring dibuat dari UIGradient dengan potongan transparansi tajam, jadi tidak perlu gambar yang diunggah.

local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ANGLE = 14 -- derajat; miring 1/4 dari tinggi panel
local SIN, COS = math.sin(math.rad(ANGLE)), math.cos(math.rad(ANGLE))
local FAMILY = "rbxasset://fonts/families/RobotoCondensed.json"

local Interface = {}

Interface.Colors = {
	Bone = Color3.fromRGB(244, 241, 232), -- teks dan HP
	Amber = Color3.fromRGB(245, 179, 53), -- diri sendiri dan yang aktif
	Ally = Color3.fromRGB(91, 184, 232),
	Enemy = Color3.fromRGB(240, 80, 60),
	Ink = Color3.fromRGB(15, 18, 20), -- panel
	Shade = Color3.fromRGB(28, 22, 38), -- latar menu
}
Interface.Heavy = Font.new(FAMILY, Enum.FontWeight.Heavy, Enum.FontStyle.Italic) -- angka dan judul
Interface.Bold = Font.new(FAMILY, Enum.FontWeight.Bold, Enum.FontStyle.Italic) -- label

-- Ukuran dalam piksel pada layar rancangan 1920x1080.
-- Roblox membentang gradient sepanjang garis lewat tengah panel, dipotong tepi panel: min(lebar/cos, tinggi/sin).
function Interface.Slant(object: GuiObject, width: number, height: number)
	local length = math.min(width / COS, height / SIN)
	local cut, edge = 0.5 - (width * COS - height * SIN) / (2 * length), 1 / length
	cut = math.clamp(cut, 0.001, 0.49 - edge)
	local gradient = object:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient") -- dipakai lagi saat ukurannya berubah
	gradient.Rotation = ANGLE
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(cut, 1),
		NumberSequenceKeypoint.new(cut + edge, 0),
		NumberSequenceKeypoint.new(1 - cut - edge, 0),
		NumberSequenceKeypoint.new(1 - cut, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Parent = object
end

local MAX_RATIO = 4.4 -- lebar/tinggi; di atas ini satu gradient tidak sampai ke ujung panel
local OVERLAP = 2 -- piksel; menutup garis tipis di sambungan potongan

local FEEDBACK = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- GuiState dan MouseLeave tidak berubah saat tombol hilang di bawah mouse (menunya ditutup atau HUD disembunyikan),
-- jadi keadaan dikembalikan ke Idle setiap kali tombol atau induknya disembunyikan atau ditampilkan lagi.
-- Keduanya juga bisa terlewat saat mouse pindah cepat ke tombol di ScreenGui lain, jadi hanya satu tombol yang aktif
local activeButton: GuiButton? = nil
local resets: { [GuiButton]: { () -> () } } = {}

function Interface.OnState(button: GuiButton, callback: (Enum.GuiState) -> ())
	local current = Enum.GuiState.Idle
	local function set(state: Enum.GuiState)
		if state ~= current then
			current = state
			callback(state)
		end
	end
	local function reset()
		set(Enum.GuiState.Idle)
	end
	if not resets[button] then
		resets[button] = {}
		button.Destroying:Once(function()
			resets[button] = nil
		end)
	end
	table.insert(resets[button], reset)
	local function read()
		local state = button.GuiState
		if (state == Enum.GuiState.Hover or state == Enum.GuiState.Press) and activeButton ~= button then
			for _, resetOther in (activeButton and resets[activeButton]) or {} do
				resetOther()
			end
			activeButton = button
		end
		set(state)
	end
	button:GetPropertyChangedSignal("GuiState"):Connect(read)
	button.MouseMoved:Connect(read) -- hanya terpicu di atas tombol; menangkap hover lagi setelah reset
	button.MouseLeave:Connect(reset)
	task.defer(function() -- tunggu sampai tombol terpasang di ScreenGui-nya
		local item: Instance? = button
		while item do
			if item:IsA("GuiObject") then
				item:GetPropertyChangedSignal("Visible"):Connect(reset)
			elseif item:IsA("LayerCollector") then
				item:GetPropertyChangedSignal("Enabled"):Connect(reset)
			end
			item = item.Parent
		end
	end)
end

-- Semua tombol: membesar dan lebih terang saat disorot, mengecil saat ditekan. Atribut "NoHover" mematikannya
local function addFeedback(button: TextButton, width: number, height: number)
	button.AnchorPoint = Vector2.new(0.5, 0.5) -- membesar dari tengah
	button.Position += UDim2.fromOffset(width / 2, height / 2)
	local scale = Instance.new("UIScale")
	scale.Parent = button
	local shine = Interface.Plate("Frame", "Shine", 0, 0, width, height, Interface.Colors.Bone, 1, button) :: Frame
	local parts: { GuiObject } = {}
	for _, piece in shine:GetChildren() do
		if piece:IsA("Frame") then
			table.insert(parts, piece)
		end
	end
	if #parts == 0 then
		parts = { shine }
	end
	Interface.OnState(button, function(state: Enum.GuiState)
		if button:GetAttribute("NoHover") then
			state = Enum.GuiState.Idle
		end
		local pressed, hovered = state == Enum.GuiState.Press, state == Enum.GuiState.Hover
		TweenService:Create(scale, FEEDBACK, { Scale = if pressed then 0.97 elseif hovered then 1.04 else 1 }):Play()
		for _, part in parts do
			TweenService:Create(part, FEEDBACK, { BackgroundTransparency = if pressed then 0.6 elseif hovered then 0.72 else 1 }):Play()
		end
	end)
end

-- Panel yang lebih lebar dari MAX_RATIO disusun dari beberapa potongan, jadi warnanya tidak bisa diganti lewat panelnya
function Interface.Plate(class: string, name: string, x: number, y: number, width: number, height: number, color: Color3, transparency: number, parent: Instance): any
	local plate = Instance.new(class) :: any
	plate.Name = name
	plate.Position = UDim2.fromOffset(x, y)
	plate.Size = UDim2.fromOffset(width, height)
	plate.BackgroundColor3 = color
	plate.BackgroundTransparency = transparency
	plate.BorderSizePixel = 0
	if class == "TextButton" then
		plate.Text = ""
		plate.AutoButtonColor = false
	end
	if width <= height * MAX_RATIO then
		Interface.Slant(plate, width, height)
	else
		plate.BackgroundTransparency = 1
		local slant = height * SIN / COS
		local count = math.ceil((width - slant) / (height * MAX_RATIO - slant))
		local step = (width - slant) / count
		for index = 1, count do
			local piece = Instance.new("Frame")
			piece.Name = "Piece"
			piece.Position = UDim2.fromOffset((index - 1) * step, 0)
			piece.Size = UDim2.fromOffset(step + slant + OVERLAP, height)
			piece.BackgroundColor3 = color
			piece.BackgroundTransparency = transparency
			piece.BorderSizePixel = 0
			Interface.Slant(piece, step + slant + OVERLAP, height)
			piece.Parent = plate
		end
	end
	if class == "TextButton" then
		addFeedback(plate, width, height)
	end
	plate.Parent = parent
	return plate
end

-- Tinggi label sama dengan ukuran hurufnya; align mengikuti sisi x
function Interface.Label(name: string, text: string, x: number, y: number, width: number, size: number, font: Font, color: Color3, align: Enum.TextXAlignment, parent: Instance): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(x, y)
	label.Size = UDim2.fromOffset(width, size)
	label.FontFace = font
	label.Text = text
	label.TextColor3 = color
	label.TextSize = size
	label.TextXAlignment = align
	label.Parent = parent
	return label
end

Interface.LobbyScale = 0.8 -- ukuran HUD Lobby (kartu, tombol, Play, party); menu yang dibuka tidak ikut

-- Mengecilkan atau membesarkan isi mengikuti layar, dihitung dari ukuran rancangan
function Interface.Fit(object: GuiObject, width: number, height: number, minimum: number)
	local scale = Instance.new("UIScale")
	scale.Parent = object
	local function update()
		local viewport = (Workspace.CurrentCamera :: Camera).ViewportSize
		scale.Scale = math.clamp(math.min(viewport.X / width, viewport.Y / height), minimum, 2)
	end
	;(Workspace.CurrentCamera :: Camera):GetPropertyChangedSignal("ViewportSize"):Connect(update)
	update()
end

-- Model dari samping, laras senjata atau depan mobil ke kanan. copy dipindah ke dalamnya, jadi kirim salinan
function Interface.View(copy: Model, x: number, y: number, width: number, height: number, parent: Instance): ViewportFrame
	local view = Instance.new("ViewportFrame")
	view.Name = "View"
	view.BackgroundTransparency = 1
	view.Position = UDim2.fromOffset(x, y)
	view.Size = UDim2.fromOffset(width, height)
	view.Ambient, view.LightColor, view.LightDirection = Color3.new(1, 1, 1), Color3.new(1, 1, 1), Vector3.new(-1, -0.6, -0.4)
	copy.Parent = view
	local pivot, size = copy:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 10
	local distance = math.max(size.Y, size.Z * height / width) / 2 / math.tan(math.rad(5)) * 1.04
	camera.CFrame = CFrame.lookAt(pivot.Position + Vector3.new(distance, 0, 0), pivot.Position)
	camera.Parent = view
	view.CurrentCamera = camera
	view.Parent = parent
	return view
end

-- Siluet satu warna
function Interface.Silhouette(model: Model, x: number, y: number, width: number, height: number, color: Color3, parent: Instance): ViewportFrame
	local copy = model:Clone()
	for _, item in copy:GetDescendants() do
		if item:IsA("SurfaceAppearance") or item:IsA("Decal") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Color = Color3.new(1, 1, 1)
			item.Material = Enum.Material.SmoothPlastic
			if item:IsA("MeshPart") then
				item.TextureID = ""
			end
		end
	end
	local view = Interface.View(copy, x, y, width, height, parent)
	view.Name = "Silhouette"
	view.Ambient = Color3.new(1, 1, 1)
	view.LightColor = Color3.new()
	view.ImageColor3 = color
	return view
end

return Interface
