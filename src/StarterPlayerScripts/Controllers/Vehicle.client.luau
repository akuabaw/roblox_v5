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
local Vehicle = require(ReplicatedStorage.Simulation.Vehicle)
local TAG = Vehicle.Tag

local BLACK = Color3.fromRGB(15, 14, 14)
local SMOKE_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local WHEELS = { "WheelFL", "WheelFR", "WheelRL", "WheelRR" }

local player = Players.LocalPlayer

-- CATATAN (ban, 2026-12-30): roda yang terlihat digambar di sini: naik-turun mengikuti tanah, berbelok, dan berputar.
-- Part WheelFL dst. menyatu dengan badan dan tidak bergerak; yang digerakkan hanya Weld "Putar" antara roda dan ban atau pelek.
-- Fisika suspensinya di Simulation.Vehicle (SUSPENSION). Mobil baru: ban dan pelek memakai Weld "Putar" dengan attribute Rest.
local WHEEL_VIEW = 250 -- studs; mobil lebih jauh rodanya diam
local WHEEL_FOLLOW = 30 -- laju roda mengikuti tanah, per detik
type Look = { Spin: number, Lift: number }
local looks: { [Instance]: Look } = setmetatable({}, { __mode = "k" }) :: any
RunService:BindToRenderStep("DrawWheels", Enum.RenderPriority.First.Value - 1, function(deltaTime: number) -- sebelum Controllers.Smooth
	local suspension = Vehicle.Suspension
	local params = RaycastParams.new()
	local ignored = CollectionService:GetTagged(TAG)
	for _, character in CollectionService:GetTagged("Damageable") do
		table.insert(ignored, character)
	end
	params.FilterDescendantsInstances = ignored
	params.RespectCanCollide = true
	for _, car in CollectionService:GetTagged(TAG) do
		local chassis = car:FindFirstChild("Chassis") :: BasePart?
		local config = Vehicles.Types[car:GetAttribute("VehicleType") :: string]
		if not (chassis and config) or (chassis.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > WHEEL_VIEW then
			continue
		end
		local frame = chassis.CFrame
		local speed = chassis.AssemblyLinearVelocity:Dot(frame.LookVector)
		for _, name in WHEELS do
			local wheel = car:FindFirstChild(name) :: BasePart?
			if not wheel then
				continue
			end
			local radius = wheel.Size.Y / 2
			local look = looks[wheel] or { Spin = 0, Lift = 0 }
			looks[wheel] = look
			look.Spin = (look.Spin - speed / radius * deltaTime) % (2 * math.pi)
			local mount = wheel.Position + frame.UpVector * suspension.Rest
			local ground = workspace:Spherecast(mount, suspension.Cast, -frame.UpVector * (suspension.Rest + suspension.Droop + radius - suspension.Cast), params)
			local lift = if ground and ground.Normal.Y > 0.3 then suspension.Rest - (ground.Distance + suspension.Cast - radius) else -suspension.Droop
			lift = math.clamp(lift, -suspension.Droop, suspension.Bump)
			look.Lift += (lift - look.Lift) * (1 - math.exp(-WHEEL_FOLLOW * deltaTime))
			local angle = 0
			if name:sub(6, 6) == "F" then
				local wheelBase = 2 * math.abs(frame:PointToObjectSpace(wheel.Position).Z)
				angle = Vehicle.WheelAngle(config, chassis:GetAttribute("Steer") or 0, speed, wheelBase, 1)
			end
			local pose = CFrame.new(0, look.Lift, 0) * CFrame.Angles(0, -angle, 0) * CFrame.Angles(look.Spin, 0, 0)
			for _, weld in wheel:GetChildren() do
				if weld.Name == "Putar" and weld:IsA("Weld") then
					weld.C0 = pose * (weld:GetAttribute("Rest") :: CFrame)
				end
			end
		end
	end
end)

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
		if not Vehicle.CanUse(car, player) then
			-- Tombol naik mobil musuh tidak ditampilkan; server menyalakannya lagi tiap kursi kosong
			for _, name in { "DriverSeat", "PassengerSeat" } do
				local prompt = car:FindFirstChild(name) and (car :: any)[name]:FindFirstChildWhichIsA("ProximityPrompt", true)
				if prompt and prompt.Enabled then
					prompt.Enabled = false
				end
			end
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
