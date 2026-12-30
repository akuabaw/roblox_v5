--!strict
-- Penanda tim: Z (atau tombol MARK di layar sentuh) menandai titik di crosshair, dan rekan setim melihatnya di dunia dan minimap.
-- Satu pemain satu penanda; yang baru menggantikan yang lama. Titiknya bertanda Config.Mark.Tag, dibaca minimap (Controllers/Zone).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Combat = require(ReplicatedStorage.Simulation.Combat)
local Config = require(ReplicatedStorage.Config.Mark)
local Interface = require(ReplicatedStorage:WaitForChild("Interface"))

local COLORS = Interface.Colors
local METERS = 0.28 -- per stud
local FADE = 0.5 -- detik terakhir memudar
local WIDTH, HEIGHT = 260, 110

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remote = ReplicatedStorage.Remotes:WaitForChild("Mark") :: RemoteEvent

local sound = Instance.new("Sound")
sound.Name = "Mark"
sound.SoundId = "rbxassetid://87168298816388"
sound.Volume = 0.5
sound.PlaybackSpeed = 1.5
sound.Parent = SoundService

local gui = Instance.new("ScreenGui")
gui.Name = "TeamMarks"
gui.ResetOnSpawn = false
gui.DisplayOrder = -1 -- di bawah HUD
gui.ScreenInsets = Enum.ScreenInsets.None -- sama dengan WorldToViewportPoint
gui.Parent = playerGui

type Mark = { Point: Attachment, Content: Frame, Icon: Frame, Stroke: UIStroke, Label: TextLabel, Name: string, EndsAt: number }
local marks: { [Player]: Mark } = {}

local function newMark(owner: Player): Mark
	local point = Instance.new("Attachment")
	point.Name = "TeamMark"
	point.Parent = workspace.Terrain
	local content = Instance.new("Frame")
	content.Name = "Mark"
	content.AnchorPoint = Vector2.new(0.5, 0.5)
	content.Size = UDim2.fromOffset(WIDTH, HEIGHT)
	content.BackgroundTransparency = 1
	content.Parent = gui
	Interface.Fit(content, 1920, 1080, 0.7)
	local icon = Instance.new("Frame")
	icon.Name = "Icon"
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromOffset(20, 20)
	icon.Rotation = 45
	icon.BorderSizePixel = 0
	icon.Parent = content
	local stroke = Instance.new("UIStroke")
	stroke.Color = COLORS.Ink
	stroke.Thickness = 3
	stroke.Parent = icon
	local label = Interface.Label("Label", "", 0, 10, WIDTH, 22, Interface.Heavy, COLORS.Bone, Enum.TextXAlignment.Center, content)
	return { Point = point, Content = content, Icon = icon, Stroke = stroke, Label = label, Name = string.upper(owner.DisplayName), EndsAt = 0 }
end

local function remove(owner: Player)
	local mark = marks[owner]
	if mark then
		marks[owner] = nil
		mark.Point:Destroy()
		mark.Content:Destroy()
	end
end

remote.OnClientEvent:Connect(function(owner: Player?, position: Vector3, enemy: boolean)
	if not owner then
		return -- baru saja keluar
	end
	local mark = marks[owner] or newMark(owner)
	marks[owner] = mark
	local color = if enemy then COLORS.Enemy elseif owner == player then COLORS.Amber else COLORS.Ally
	mark.Point.WorldPosition = position
	mark.Point:SetAttribute("Color", color)
	mark.Point:AddTag(Config.Tag)
	mark.Icon.BackgroundColor3, mark.Label.TextColor3 = color, color
	mark.EndsAt = os.clock() + Config.Duration
	sound:Play()
end)

Players.PlayerRemoving:Connect(remove)
workspace:GetAttributeChangedSignal("RoundState"):Connect(function()
	local state = workspace:GetAttribute("RoundState")
	if state ~= "Combat" and state ~= "RoundEnd" then -- Persiapan ke Combat: penanda rencana tetap ada
		for owner in marks do
			remove(owner)
		end
	end
end)

RunService.RenderStepped:Connect(function()
	local camera = workspace.CurrentCamera :: Camera
	gui.Enabled = not player:GetAttribute("MenuOpen")
	for owner, mark in marks do
		local left = mark.EndsAt - os.clock()
		if left <= 0 then
			remove(owner)
			continue
		end
		local position = mark.Point.WorldPosition
		local screen = camera:WorldToViewportPoint(position)
		mark.Content.Visible = screen.Z > 0 -- di belakang kamera: penunjuknya hanya di minimap
		mark.Content.Position = UDim2.fromOffset(screen.X, screen.Y)
		local faded = 1 - math.min(1, left / FADE)
		mark.Icon.BackgroundTransparency, mark.Stroke.Transparency, mark.Label.TextTransparency = faded, faded, faded
		mark.Label.TextStrokeTransparency = 0.4 + 0.6 * faded
		mark.Label.Text = `{mark.Name}  {math.round((position - camera.CFrame.Position).Magnitude * METERS)} M`
	end
end)

----------------------------------------------------------------------
-- Tombol
----------------------------------------------------------------------

local function mark()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (character and root) or player:GetAttribute("MenuOpen") or player:GetAttribute("Cinematic") then
		return
	end
	local camera = (workspace.CurrentCamera :: Camera).CFrame
	local trace = Combat.Trace(character, root, camera, Config.Range, 0)
	if (trace.AimPoint - root.Position).Magnitude > Config.Range * 0.95 then
		return -- langit
	end
	local target = trace.AimTarget and trace.AimTarget.Parent
	local team = target and Combat.TeamOf(target)
	remote:FireServer(trace.AimPoint, team ~= nil and player.Team ~= nil and team ~= player.Team.Name)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.Z and not processed then
		mark()
	end
end)

local button = Instance.new("TextButton")
button.Name = "Mark"
button.AnchorPoint = Vector2.new(0.5, 0.5)
button.Position = UDim2.fromScale(0.68, 0.82) -- di bawah ROLL
button.Size = UDim2.fromScale(0.12, 0.12)
button.SizeConstraint = Enum.SizeConstraint.RelativeYY
button.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
button.BackgroundTransparency = 0.4
button.BorderSizePixel = 0
button.Font = Enum.Font.GothamBold
button.Text = "MARK"
button.TextColor3 = Color3.new(1, 1, 1)
button.TextScaled = true
Instance.new("UICorner", button).CornerRadius = UDim.new(0.5, 0)
button.Activated:Connect(mark)
button.Parent = playerGui:WaitForChild("CombatHUD"):WaitForChild("TouchControls")
