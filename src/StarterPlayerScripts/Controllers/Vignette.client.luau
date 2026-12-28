--!strict
-- Vignette tipis di bawah, kiri, dan kanan layar supaya HUD di pinggir lebih terbaca. Bagian atas sengaja tidak digelapkan.

local Players = game:GetService("Players")

local COLOR = Color3.fromRGB(8, 6, 12)
local BOTTOM = { Size = 0.42, Strength = 0.7 } -- bagian tinggi layar, dan pekatnya tepat di tepi (0-1)
local SIDES = { Size = 0.26, Strength = 0.6 } -- bagian lebar layar per sisi
local SIDE_TOP = 0.12 -- sisi mulai muncul dari sini (bagian tinggi layar), penuh di tengah ke bawah
local STEPS = 8 -- titik gradient; memudarnya melengkung supaya tidak terlihat garis batas

local gui = Instance.new("ScreenGui")
gui.Name = "Vignette"
gui.ResetOnSpawn = false
gui.DisplayOrder = -1 -- di belakang semua HUD
gui.ScreenInsets = Enum.ScreenInsets.None

-- Pekat di awal gradient, hilang di ujungnya
local function fade(strength: number): NumberSequence
	local points = {}
	for index = 0, STEPS do
		local along = index / STEPS
		points[index + 1] = NumberSequenceKeypoint.new(along, 1 - strength * (1 - along) ^ 2)
	end
	return NumberSequence.new(points)
end

local function makeShade(name: string, anchor: Vector2, position: UDim2, size: UDim2, rotation: number, strength: number, parent: Instance)
	local shade = Instance.new("Frame")
	shade.Name = name
	shade.AnchorPoint = anchor
	shade.Position = position
	shade.Size = size
	shade.BackgroundColor3 = COLOR
	shade.BorderSizePixel = 0
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = rotation
	gradient.Transparency = fade(strength)
	gradient.Parent = shade
	shade.Parent = parent
end

makeShade("Bottom", Vector2.new(0, 1), UDim2.fromScale(0, 1), UDim2.fromScale(1, BOTTOM.Size), -90, BOTTOM.Strength, gui)

-- CanvasGroup menambah gradient tegak di atas gradient mendatar, jadi sisi kiri dan kanan memudar ke arah atas
local sides = Instance.new("CanvasGroup")
sides.Name = "Sides"
sides.BackgroundTransparency = 1
sides.Size = UDim2.fromScale(1, 1)
local rise = Instance.new("UIGradient")
rise.Rotation = 90
rise.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(SIDE_TOP, 1),
	NumberSequenceKeypoint.new(0.5, 0.25),
	NumberSequenceKeypoint.new(0.7, 0),
	NumberSequenceKeypoint.new(1, 0),
})
rise.Parent = sides
makeShade("Left", Vector2.zero, UDim2.new(), UDim2.fromScale(SIDES.Size, 1), 0, SIDES.Strength, sides)
makeShade("Right", Vector2.new(1, 0), UDim2.fromScale(1, 0), UDim2.fromScale(SIDES.Size, 1), 180, SIDES.Strength, sides)
sides.Parent = gui

gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
