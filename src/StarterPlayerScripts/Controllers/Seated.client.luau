--!strict
-- Lengan pemain di mobil: tangan di setir, dan pistol mengikuti arah bidikan. Hanya tampilan di client.
-- Dada dan kepala diputar Controllers/Body; batas arah tembak ada di Vehicle.CanAim.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Combat = require(ReplicatedStorage.Simulation.Combat)

local WHEEL_RADIUS = 0.53 -- studs; SteeringWheel di DriverSeat ada di tengah setir, menghadap menjauhi pengemudi
local WHEEL_TURN = math.rad(55) -- shortcut: setir menyatu dengan model mobil, jadi hanya tangan yang bergeser di lingkarannya; putar setirnya kalau sudah jadi part terpisah
local HAND_HEIGHT = math.rad(20) -- letak tangan di atas garis tengah setir
local HAND_LOW = math.rad(-50) -- tangan kiri pengemudi turun ke sini saat pistol lewat di atasnya
local FOLLOW = 14 -- laju pistol menyusul bidikan
local FADE_TIME = 0.2 -- detik tangan berpindah dari atau ke pose animasi
local KICK_TIME = 0.12
local MIN_PITCH, MAX_PITCH = -30, 35 -- derajat lengan; di luar ini menembus atap atau pintu
local ARM = { "UpperArm", "LowerArm", "Hand" }

-- Letak pistol terhadap HumanoidRootPart. Angle = derajat dari depan mobil ke arah jendela sendiri.
type Key = { Angle: number, At: Vector3 }
local DRIVER: { Key } = { -- jendela di kanan, searah tangan yang memegang pistol; ke kiri pistol lewat di atas lengan yang memegang setir
	{ Angle = -120, At = Vector3.new(-0.65, 1.8, -1.25) },
	{ Angle = -90, At = Vector3.new(-0.6, 1.8, -1.45) },
	{ Angle = -60, At = Vector3.new(-0.3, 1.75, -1.65) },
	{ Angle = -30, At = Vector3.new(0.3, 1.65, -1.8) },
	{ Angle = 0, At = Vector3.new(0.75, 1.4, -1.8) },
	{ Angle = 45, At = Vector3.new(1.6, 1.5, -1.3) },
	{ Angle = 90, At = Vector3.new(2.35, 1.55, 0) },
	{ Angle = 120, At = Vector3.new(2.25, 1.55, 0.7) },
}
local PASSENGER: { Key } = { -- jendela di kiri, pistol menyilang dada; ke kanan pistol lewat di depan pengemudi
	{ Angle = -120, At = Vector3.new(0.6, 1.75, -1.3) },
	{ Angle = -90, At = Vector3.new(0.6, 1.75, -1.5) },
	{ Angle = -60, At = Vector3.new(0.6, 1.7, -1.65) },
	{ Angle = 0, At = Vector3.new(0.4, 1.4, -1.8) },
	{ Angle = 45, At = Vector3.new(-0.7, 1.7, -1.6) },
	{ Angle = 90, At = Vector3.new(-1.5, 1.9, -0.95) },
	{ Angle = 120, At = Vector3.new(-1.5, 1.95, -0.75) },
}
-- Siku kanan: biasanya ke bawah; saat lengan menyilang dada atau melewati kursi sebelah naik ke samping, supaya tidak menembus lengan kiri atau badan orang di sebelah
local ELBOW, ELBOW_CROSS = Vector3.new(2.2, -1, 0.6), Vector3.new(2.2, 1.6, -1.6)
local DRIVER_READY = CFrame.new(1.05, 0.75, -1.05) * CFrame.Angles(math.rad(40), 0, 0)
local LEFT_REST = CFrame.new(-0.75, -0.05, -0.95) * CFrame.Angles(math.rad(65), 0, 0) -- tangan kiri penumpang di paha saat membidik satu tangan
local PASSENGER_READY = CFrame.new(0.2, 0.55, -1.25) * CFrame.Angles(math.rad(20), 0, 0)

type Arm = { IK: IKControl, Target: Attachment, Pole: Attachment, Limits: { any }, Shown: CFrame? }
type State = { Right: Arm, Left: Arm, Shots: number, ShotAt: number, Glass: BasePart? }
local states: { [Instance]: State } = {}

local function newArm(character: Instance, humanoid: Humanoid, root: BasePart, side: string, pole: Vector3): Arm?
	local upper, hand = character:FindFirstChild(side .. "UpperArm"), character:FindFirstChild(side .. "Hand")
	if not (upper and hand) then
		return nil
	end
	local target, elbow = Instance.new("Attachment"), Instance.new("Attachment")
	target.Parent = root
	elbow.Position = pole
	elbow.Parent = root
	local ik = Instance.new("IKControl")
	ik.Name = "Seat" .. side .. "HandIK"
	ik.Type = Enum.IKControlType.Transform
	ik.ChainRoot = upper
	ik.EndEffector = hand
	ik.Target = target
	ik.Pole = elbow
	ik.SmoothTime = 0
	ik.Weight = 0
	ik.Parent = humanoid
	local limits = {}
	for _, name in ARM do
		local part = character:FindFirstChild(side .. name)
		for _, limit in if part then part:GetChildren() else {} do
			if limit:IsA("BallSocketConstraint") or limit:IsA("HingeConstraint") then
				table.insert(limits, limit)
			end
		end
	end
	return { IK = ik, Target = target, Pole = elbow, Limits = limits, Shown = nil }
end

-- Batas sendi bawaan avatar menahan lengan sebelum sampai ke setir atau jendela
local function setLimits(arm: Arm, enabled: boolean)
	for _, limit in arm.Limits do
		if limit.LimitsEnabled ~= enabled then
			limit.LimitsEnabled = enabled
		end
	end
end

local function moveArm(arm: Arm, goal: CFrame?, deltaTime: number)
	local weight = math.clamp(arm.IK.Weight + (if goal then deltaTime else -deltaTime) / FADE_TIME, 0, 1)
	if goal then
		arm.Shown = if arm.Shown and arm.IK.Weight > 0 then arm.Shown:Lerp(goal, 1 - math.exp(-FOLLOW * deltaTime)) else goal
		arm.Target.CFrame = arm.Shown :: CFrame
		setLimits(arm, false)
	elseif weight == 0 and arm.IK.Weight > 0 then
		setLimits(arm, true)
	end
	arm.IK.Weight = weight
	arm.IK.Enabled = weight > 0
end

local function removeArm(arm: Arm)
	setLimits(arm, true)
	arm.IK:Destroy()
	arm.Target:Destroy()
	arm.Pole:Destroy()
end

local function gunAt(keys: { Key }, angle: number): Vector3
	for i = 2, #keys do
		local from, to = keys[i - 1], keys[i]
		if angle <= to.Angle or i == #keys then
			return from.At:Lerp(to.At, math.clamp((angle - from.Angle) / (to.Angle - from.Angle), 0, 1))
		end
	end
	return keys[1].At
end

-- side: -1 = tangan kiri, 1 = kanan. Telapak di sisi luar lingkaran, jari ke depan.
local function handOnWheel(root: BasePart, wheel: Attachment, side: number, steer: number, height: number): CFrame
	local rim = root.CFrame:ToObjectSpace(wheel.WorldCFrame) * CFrame.Angles(0, 0, -steer * WHEEL_TURN)
	local at = rim * Vector3.new(side * math.cos(height), math.sin(height), 0.1)
	at = rim.Position + (at - rim.Position) * WHEEL_RADIUS
	return CFrame.new(at) * CFrame.Angles(0, 0, -steer * WHEEL_TURN * 0.6) * CFrame.Angles(math.rad(105), 0, 0)
end

-- Kaca pintu di samping kursi; disembunyikan selama pistol dipegang, supaya lengan tidak menembusnya
local function windowOf(car: Instance, seat: BasePart): BasePart?
	local best, found = math.huge, nil
	for _, part in car:GetChildren() do
		if part:IsA("BasePart") and part.Name:match("^Door.*Glass$") then
			local distance = (part.Position - seat.Position).Magnitude
			if distance < best then
				best, found = distance, part
			end
		end
	end
	return found
end

local function setGlass(state: State, glass: BasePart?)
	if state.Glass ~= glass then
		if state.Glass then
			state.Glass.LocalTransparencyModifier = 0
		end
		state.Glass = glass
	end
	if glass then
		glass.LocalTransparencyModifier = 1
	end
end

RunService.PreRender:Connect(function(deltaTime: number)
	local seen: { [Instance]: boolean } = {}
	for _, model in CollectionService:GetTagged(Combat.Tag) do
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		local seat = humanoid and humanoid.SeatPart
		local car = seat and seat.Parent
		if not (humanoid and root and seat and car and (root:GetAttribute("Health") or 0) > 0) then
			continue
		end
		local state = states[model]
		if not state then
			local right = newArm(model, humanoid, root, "Right", ELBOW)
			local left = newArm(model, humanoid, root, "Left", Vector3.new(-2.2, -1, 0.6))
			if not (right and left) then
				continue
			end
			state = { Right = right, Left = left, Shots = root:GetAttribute("ShotCount") or 0, ShotAt = 0, Glass = nil }
			states[model] = state
		end
		seen[model] = true

		local driver = seat.Name == "DriverSeat"
		local wheel = if driver then seat:FindFirstChild("SteeringWheel") :: Attachment? else nil
		local chassis = car:FindFirstChild("Chassis")
		local steer = chassis and chassis:GetAttribute("Steer") or 0
		local reloading, item = (root:GetAttribute("ReloadEndsAt") or 0) > 0, root:GetAttribute("Item") ~= ""
		local weapons = model:FindFirstChild("Weapons")
		local weapon = if root:GetAttribute("Slot") == "Secondary" and weapons then weapons:FindFirstChild(root:GetAttribute("Secondary")) else nil
		local base = weapon and weapon:FindFirstChild("Root")
		local weld = base and base:FindFirstChildOfClass("Weld")
		local hand = model:FindFirstChild("RightHand")
		local grip = hand and hand:FindFirstChild("RightGripAttachment") :: Attachment?
		setGlass(state, if weapon then windowOf(car, seat) else nil)

		local shots = root:GetAttribute("ShotCount") or 0
		if shots > state.Shots then
			state.ShotAt = os.clock()
		end
		state.Shots = math.max(state.Shots, shots)

		local right: CFrame?, cross = nil, 0
		if weld and grip then
			if not (reloading or item) then
				local yaw, pitch, raised = Combat.SeatAim(humanoid, root)
				local gun = if driver then DRIVER_READY else PASSENGER_READY
				if raised then
					cross = math.clamp((if driver then yaw else math.abs(yaw)) / 60, 0, 1)
					local kick = math.clamp(1 - (os.clock() - state.ShotAt) / KICK_TIME, 0, 1) ^ 2
					gun = CFrame.new(gunAt(if driver then DRIVER else PASSENGER, if driver then -yaw else yaw))
						* CFrame.fromOrientation(math.rad(math.clamp(pitch, MIN_PITCH, MAX_PITCH) + 6 * kick), math.rad(yaw), 0)
						* CFrame.new(0, 0, 0.15 * kick)
				end
				right = gun * weld.C1 * grip.CFrame:Inverse()
			end
		elseif wheel and not item then
			right = handOnWheel(root, wheel, 1, steer, HAND_HEIGHT)
		end
		state.Right.Pole.Position = state.Right.Pole.Position:Lerp(ELBOW:Lerp(ELBOW_CROSS, cross), 1 - math.exp(-FOLLOW * deltaTime))
		moveArm(state.Right, right, deltaTime)
		local left = if reloading then nil
			elseif wheel then handOnWheel(root, wheel, -1, steer, HAND_HEIGHT + (HAND_LOW - HAND_HEIGHT) * math.min(cross * 2, 1))
			elseif weapon and humanoid:GetAttribute("OneHanded") then LEFT_REST
			else nil
		moveArm(state.Left, left, deltaTime)
	end
	for model, state in states do
		if not seen[model] then -- turun, mati, atau pemainnya pergi
			setGlass(state, nil)
			removeArm(state.Right)
			removeArm(state.Left)
			states[model] = nil
		end
	end
end)
