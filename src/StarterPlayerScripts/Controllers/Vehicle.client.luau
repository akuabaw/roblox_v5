--!strict
-- Tampilan mobil di tiap client: tombol naik, dan efek kerusakan yang dibaca dari attribute Chassis.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Vehicles = require(ReplicatedStorage.Config.Vehicles)
local TAG = require(ReplicatedStorage.Simulation.Vehicle).Tag

local BLACK = Color3.fromRGB(15, 14, 14)
local SMOKE_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local WHEELS = { "WheelFL", "WheelFR", "WheelRL", "WheelRR" }

local player = Players.LocalPlayer

local function burst(position: Vector3, count: number, properties: { [string]: any })
	local point = Instance.new("Attachment")
	point.Position = position
	point.Parent = workspace.Terrain
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = SMOKE_TEXTURE
	emitter.Enabled = false
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rotation = NumberRange.new(0, 360)
	for name, value in properties do
		(emitter :: any)[name] = value
	end
	emitter.Parent = point
	emitter:Emit(count)
	Debris:AddItem(point, emitter.Lifetime.Max)
end

local function showTirePop(position: Vector3)
	burst(position, 22, { -- angin dan debu
		Color = ColorSequence.new(Color3.fromRGB(200, 195, 185)),
		Size = NumberSequence.new(0.8, 4),
		Transparency = NumberSequence.new(0.25, 1),
		Lifetime = NumberRange.new(0.4, 0.8),
		Speed = NumberRange.new(8, 18),
		Drag = 5,
	})
	burst(position, 18, { -- serpihan karet
		Color = ColorSequence.new(BLACK),
		Size = NumberSequence.new(0.45),
		Transparency = NumberSequence.new(0),
		Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(14, 28),
		Acceleration = Vector3.new(0, -70, 0),
	})
end

local function showExplosion(position: Vector3)
	local explosion = Instance.new("Explosion") -- hanya tampilan; damage dihitung server
	explosion.BlastPressure = 0
	explosion.DestroyJointRadiusPercent = 0
	explosion.ExplosionType = Enum.ExplosionType.NoCraters
	explosion.BlastRadius = Vehicles.Explosion.Radius / 2
	explosion.Position = position
	explosion.Parent = workspace
	burst(position, 30, {
		Color = ColorSequence.new(BLACK),
		Size = NumberSequence.new(5, 14),
		Transparency = NumberSequence.new(0.2, 1),
		Lifetime = NumberRange.new(1.5, 3),
		Speed = NumberRange.new(8, 22),
		Drag = 2,
	})
end

local function setEffect(parent: Instance, class: string, properties: { [string]: any }?)
	local effect = parent:FindFirstChildOfClass(class) :: any
	if not properties then
		if effect then
			effect:Destroy()
		end
		return
	end
	if not effect then
		effect = Instance.new(class)
		effect.Parent = parent
	end
	for name, value in properties do
		effect[name] = value
	end
end

-- Kejadian yang sudah ditampilkan per mobil. Mobil yang baru masuk layar tidak mengulang ledakan lama.
local shown: { [Instance]: { [string]: boolean } } = setmetatable({}, { __mode = "k" }) :: any

RunService.RenderStepped:Connect(function()
	for _, car in CollectionService:GetTagged(TAG) do
		local chassis = car:FindFirstChild("Chassis") :: BasePart?
		local health = chassis and chassis:GetAttribute("Health") :: number?
		local hood, body = car:FindFirstChild("HoodCollider"), car:FindFirstChild("BodyCollider")
		if not (chassis and health and hood and body) then
			continue
		end
		local first = shown[chassis] == nil
		local events = shown[chassis] or {}
		shown[chassis] = events
		for _, name in WHEELS do
			local wheel = car:FindFirstChild(name) :: BasePart?
			if wheel and chassis:GetAttribute(name) == 0 and not events[name] then
				events[name] = true
				if not first then
					showTirePop(wheel.Position)
				end
			end
		end
		local exploded = chassis:GetAttribute("Exploded") == true
		if exploded and not events.Exploded then
			events.Exploded = true
			if not first then
				showExplosion(chassis.Position)
			end
		end

		local left = health / Vehicles.Types[car:GetAttribute("VehicleType") :: string].MaxHealth
		setEffect(hood, "Smoke", if left < Vehicles.SmokeBelow
			then { Color = BLACK, Opacity = 0.5 - 0.35 * left / Vehicles.SmokeBelow, Size = 3, RiseVelocity = 8 }
			else nil)
		local burning = health <= 0 and not exploded
		setEffect(hood, "Fire", if burning then { Size = 9, Heat = 14 } else nil)
		setEffect(body, "Fire", if burning then { Size = 12, Heat = 14 } else nil)
	end
end)

RunService.RenderStepped:Connect(function()
	-- Tombol naik hanya untuk pemain sentuh yang sedang berjalan; pemain PC memakai F
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	ProximityPromptService.Enabled = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		and humanoid ~= nil and humanoid.SeatPart == nil
end)
