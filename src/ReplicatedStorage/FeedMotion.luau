--!strict
-- CATATAN (kill feed, 2026-12-30): animasi "Hentak" untuk baris kill feed di kanan atas.
-- Dipakai Controllers/RoundHud (Test Ingame) dan Controllers/FFAHud (Test Fire); isi modul ini sama di kedua place.
-- Show = baris baru: muncul besar, menghantam ke ukuran asli, berkilat putih, dan senjatanya tersentak.
-- Move = geser halus ke urutan baru; aman dipanggil tiap frame. Hide = mengecil dan memudar, lalu dihapus.

local TweenService = game:GetService("TweenService")

local Interface = require(script.Parent.Interface)

local START_SCALE, HIT_SCALE = 1.55, 0.95 -- ukuran saat muncul, dan sesaat setelah menghantam
local HIT_TIME, SETTLE_TIME = 0.14, 0.1 -- detik
local FLASH_OWN, FLASH_OTHER = 0, 0.45 -- transparansi kilat: kill sendiri atau mati, dan kill orang lain
local FLASH_TIME = 0.28
local KICK_PIXELS, KICK_ANGLE = 6, -8 -- senjata tersentak ke belakang
local MOVE_TIME, HIDE_TIME = 0.22, 0.2

local FeedMotion = {}

local function tween(object: Instance, time: number, style: Enum.EasingStyle, goal: { [string]: any }, direction: Enum.EasingDirection?)
	local item = TweenService:Create(object, TweenInfo.new(time, style, direction or Enum.EasingDirection.Out), goal)
	item:Play()
	return item
end

-- Panggil setelah isi baris lengkap dan baris sudah punya Parent. strong = kill sendiri atau diri sendiri mati
function FeedMotion.Show(row: Frame, strong: boolean)
	local width, height = row.Size.X.Offset, row.Size.Y.Offset
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = UDim2.fromScale(0.5, 0.5)
	body.Size = UDim2.fromScale(1, 1)
	for _, item in row:GetChildren() do
		item.Parent = body
	end
	local scale = Instance.new("UIScale")
	scale.Scale = START_SCALE
	scale.Parent = body
	body.Parent = row

	local flash = Interface.Plate("Frame", "Flash", 0, 0, width, height, Interface.Colors.Bone, if strong then FLASH_OWN else FLASH_OTHER, body) :: Frame
	local pieces: { any } = flash:GetDescendants()
	table.insert(pieces, flash)
	for _, piece in pieces do
		if piece:IsA("GuiObject") then
			piece.ZIndex = 5
			if piece.BackgroundTransparency < 1 then
				tween(piece, FLASH_TIME, Enum.EasingStyle.Quad, { BackgroundTransparency = 1 })
			end
		end
	end
	task.delay(FLASH_TIME + 0.05, flash.Destroy, flash)

	tween(scale, HIT_TIME, Enum.EasingStyle.Quad, { Scale = HIT_SCALE }, Enum.EasingDirection.In)
	task.delay(HIT_TIME, function()
		tween(scale, SETTLE_TIME, Enum.EasingStyle.Quad, { Scale = 1 })
		local gun = body:FindFirstChild("Silhouette") :: ViewportFrame?
		if gun then
			local rest = gun.Position
			gun.Position, gun.Rotation = rest - UDim2.fromOffset(KICK_PIXELS, 0), KICK_ANGLE
			tween(gun, 0.16, Enum.EasingStyle.Back, { Position = rest, Rotation = 0 })
		end
	end)
end

function FeedMotion.Move(row: Frame, y: number)
	local before = row:GetAttribute("Y")
	if before == y then
		return
	end
	row:SetAttribute("Y", y)
	local goal = UDim2.new(1, 0, 0, y)
	if before == nil then
		row.Position = goal
	else
		tween(row, MOVE_TIME, Enum.EasingStyle.Quart, { Position = goal })
	end
end

function FeedMotion.Hide(row: Frame)
	local body = row:FindFirstChild("Body")
	local scale = body and body:FindFirstChildOfClass("UIScale")
	if not (body and scale) then
		row:Destroy()
		return
	end
	tween(scale, HIDE_TIME, Enum.EasingStyle.Quad, { Scale = 0.85 }, Enum.EasingDirection.In)
	for _, item in body:GetDescendants() do
		local goal: { [string]: any } = {}
		if item:IsA("GuiObject") and item.BackgroundTransparency < 1 then
			goal.BackgroundTransparency = 1
		end
		if item:IsA("TextLabel") then
			goal.TextTransparency = 1
		elseif item:IsA("ViewportFrame") or item:IsA("ImageLabel") then
			goal.ImageTransparency = 1
		end
		if next(goal) then
			tween(item, HIDE_TIME, Enum.EasingStyle.Quad, goal, Enum.EasingDirection.In)
		end
	end
	task.delay(HIDE_TIME + 0.02, row.Destroy, row)
end

return FeedMotion
