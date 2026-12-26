--!strict
-- Kamera third person di atas bahu untuk mouse dan sentuh. Recoil dibaca dari attribute simulasi.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Rules = require(game:GetService("ReplicatedStorage").Config.Rules)

local OFFSET = Vector3.new(2.5, 1, 9)
local EYE = Vector3.new(0, 1.5, 0)
local MAX_PITCH = math.rad(75)
local FIELD_OF_VIEW = 70
local ZOOM_SPEED = 15
local SPRINT_DISTANCE = 4 -- studs kamera mundur saat lari
local SPRINT_BLEND_SPEED = 6
local MOUSE_RADIANS = 0.0063 -- per piksel; Delta sudah memuat sensitivitas dari menu Roblox
local TOUCH_RADIANS = 0.007

local player = Players.LocalPlayer
local yaw, pitch = 0, 0
local lastCharacter: Model? = nil
local lookTouch: InputObject? = nil
local sprint = 0 -- 0 = jalan, 1 = lari penuh

local function turn(delta: Vector3, scale: number)
	local root = lastCharacter and lastCharacter:FindFirstChild("HumanoidRootPart")
	if root and root:GetAttribute("Aiming") then
		scale *= Rules.Player.AimSensitivity
	end
	yaw -= delta.X * scale
	pitch = math.clamp(pitch - delta.Y * scale, -MAX_PITCH, MAX_PITCH)
end

-- Sentuhan di sisi kanan layar menggeser kamera, termasuk yang mulai dari tombol tembak.
UserInputService.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch and not lookTouch then
		if input.Position.X > workspace.CurrentCamera.ViewportSize.X * 0.45 then
			lookTouch = input
		end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input == lookTouch then
		lookTouch = nil
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if input == lookTouch then
		turn(input.Delta, TOUCH_RADIANS)
	elseif input.UserInputType == Enum.UserInputType.MouseMovement then
		turn(input.Delta, MOUSE_RADIANS)
	end
end)

RunService:BindToRenderStep("ShoulderCamera", Enum.RenderPriority.Camera.Value + 1, function(deltaTime: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (character and root) then
		return
	end
	if character ~= lastCharacter then
		-- Baru spawn: hadap ke pusat map (0, 0)
		lastCharacter = character
		yaw, pitch = math.atan2(root.Position.X, root.Position.Z), 0
	end
	UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
	UserInputService.MouseIconEnabled = false

	local recoilPitch = math.rad(root:GetAttribute("RecoilPitch") or 0)
	local pivot = CFrame.new(root.Position + EYE)
		* CFrame.fromOrientation(math.clamp(pitch + recoilPitch, -MAX_PITCH, MAX_PITCH), yaw, 0)

	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	-- Efek lari dan roll: kamera mundur perlahan, lalu kembali saat berhenti
	local rolling = time() < (root:GetAttribute("RollEndsAt") or 0)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	local sprinting = humanoid ~= nil and humanoid.WalkSpeed >= Rules.Player.SprintSpeed and speed > 1
	sprint += ((if sprinting or rolling then 1 else 0) - sprint) * (1 - math.exp(-SPRINT_BLEND_SPEED * deltaTime))
	local offset = pivot:VectorToWorldSpace(OFFSET + Vector3.new(0, 0, SPRINT_DISTANCE * sprint))
	local wall = workspace:Spherecast(pivot.Position, 0.5, offset, params)

	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	local fieldOfView = if root:GetAttribute("Aiming") and not rolling then Rules.Player.AimFieldOfView else FIELD_OF_VIEW
	camera.FieldOfView += (fieldOfView - camera.FieldOfView) * (1 - math.exp(-ZOOM_SPEED * deltaTime))
	camera.CFrame = pivot.Rotation + pivot.Position + (if wall then offset.Unit * wall.Distance else offset)
end)
