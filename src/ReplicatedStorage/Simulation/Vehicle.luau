--!strict
-- Mobil: naik-turun, handling, HP, dan ban pecah. HP ada di attribute Chassis: Health, dan satu per roda (WheelFL, ...). Mobil = model ber-tag Vehicle dengan attribute VehicleType (Config/Vehicles).
-- Roda tidak punya gesekan; gas, rem, belok, dan cengkeram dihitung di sini sebagai satu gaya dan satu torsi pada Chassis.
-- Suspensi, pantulan, dan tabrakan tetap dari fisika. Di dalam Simulate: jangan yield, jangan os.clock.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Vehicles = require(ReplicatedStorage.Config.Vehicles)

local TAG = "Vehicle"
local CHARACTER_TAG = "Damageable"
local WHEELS = { "FL", "FR", "RL", "RR" }
local SEATS = { "DriverSeat", "PassengerSeat" } -- GDD: 2 orang per mobil; kursi belakang tidak dipakai
local GROUND_REACH = 0.5 -- studs di bawah roda yang masih dihitung menapak
local SIDE_GRIP = 9 -- laju gerak menyamping dihentikan, per detik; makin kecil makin meluncur
local STOP_GRIP = 40 -- pengganti SIDE_GRIP saat hampir berhenti, supaya mobil parkir tidak merayap
local HOLDS = { HoldFront = -5, HoldRear = 5 } -- pengunci mobil diam: nama dan jarak dari tengah
local HOLD_SPEED, RELEASE_SPEED = 1, 8 -- tanpa gas: dikunci di bawah yang pertama, baru lepas di atas yang kedua (ditabrak mobil)
local HOLD_ACCELERATION = 300 -- kekuatan tiap pengunci; menahan badan pemain, tetapi kalah oleh tabrakan mobil
local MAX_SIDE_GRIP = 150 -- studs/detik²; benturan dari samping tetap bisa menggeser mobil
local TURN_RESPONSE = 10 -- laju putaran badan menyusul setir, per detik
local RIGHTING_RATE = 2.5 -- rad/detik menuju tegak saat roda tidak menapak
local WOBBLE_RATE = 5 -- rad/detik oleng karena ban pecah
local WRECK_COLOR = Color3.fromRGB(28, 26, 25)
local BLAST_LIFT = 35 -- studs/detik; mobil terlempar ke atas saat meledak
local AIR_RIGHTING, FLIPPED_RIGHTING = 3, 30 -- kekuatannya: di udara lembut; tergeletak terbalik cukup kuat untuk mengangkat mobil
local ROLL_DRAG, AIR_DRAG = 5, 0.3 -- perlambatan saat gas dilepas: tetap, dan per studs/detik
local FORCE_HEIGHT = -2 -- studs dari Chassis; di bawah titik berat, jadi badan sedikit miring saat belok dan menunduk saat mengerem
local DOOR_SIDE = 3.4 -- studs dari tengah mobil ke pintu
local EXIT_SIDE = 5
local DOOR_ANGLE = math.rad(62)
local DOOR_TIME = 0.3

local Vehicle = {}

Vehicle.Tag = TAG
Vehicle.OnExplode = function(_car: Instance, _chassis: BasePart) end -- diisi Combat, yang mengatur damage ke pemain
Vehicle.Actions = {
	EnterAction = { Enum.KeyCode.F },
}

local function doorPosition(chassis: BasePart, seat: BasePart, side: number): Vector3
	local offset = chassis.CFrame:PointToObjectSpace(seat.Position)
	return chassis.CFrame * Vector3.new(math.sign(offset.X) * side, 1, offset.Z)
end

-- yaw = derajat dari depan mobil. Di luar batas badan tidak bisa berputar lebih jauh, jadi tidak bisa menembak.
function Vehicle.CanAim(yaw: number): boolean
	return math.abs(yaw) <= Vehicles.AimArc
end

----------------------------------------------------------------------
-- Naik dan turun; hanya di server, di luar simulasi
----------------------------------------------------------------------

local boarding: { [Instance]: boolean } = {} -- kursi yang pintunya sedang dibuka

local function setDoor(car: Model, seat: BasePart, open: boolean)
	local chassis = car:FindFirstChild("Chassis") :: BasePart
	local at = chassis.CFrame:PointToObjectSpace(seat.Position)
	local best, bestJoint: Motor6D?, side = math.huge, nil, 0
	for _, joint in car:GetDescendants() do
		if joint:IsA("Motor6D") and joint.Part0 == chassis then
			local rest = joint:GetAttribute("Rest") :: CFrame
			-- Engsel ada di depan kursinya
			local ahead = at.Z - rest.Position.Z
			if rest.Position.X * at.X > 0 and ahead > 0 and ahead < best then
				best, bestJoint, side = ahead, joint, math.sign(at.X)
			end
		end
	end
	if bestJoint then
		local goal = (bestJoint:GetAttribute("Rest") :: CFrame) * CFrame.Angles(0, if open then side * DOOR_ANGLE else 0, 0)
		TweenService:Create(bestJoint, TweenInfo.new(DOOR_TIME), { C0 = goal }):Play()
	end
end

-- Telapak kaki ditahan di lantai mobil; tanpa ini kaki menembus kolong. Batas sendi avatar menahan paha, jadi dilepas selama duduk.
local function holdFeet(seat: Instance, character: Instance, humanoid: Humanoid): () -> ()
	local controls: { IKControl }, limits: { any } = {}, {}
	for suffix, side in { L = "Left", R = "Right" } do
		local thigh, foot = character:FindFirstChild(side .. "UpperLeg"), character:FindFirstChild(side .. "Foot")
		local target, pole = seat:FindFirstChild("Kaki" .. suffix), seat:FindFirstChild("Lutut" .. suffix)
		if not (thigh and foot and target and pole) then
			continue
		end
		local control = Instance.new("IKControl")
		control.Name = side .. "FootIK"
		control.Type = Enum.IKControlType.Position
		control.ChainRoot = thigh
		control.EndEffector = foot
		control.Target = target
		control.Pole = pole
		control.SmoothTime = 0
		control.Parent = humanoid
		table.insert(controls, control)
		for _, name in { "UpperLeg", "LowerLeg", "Foot" } do
			local part = character:FindFirstChild(side .. name)
			for _, limit in if part then part:GetChildren() else {} do
				if (limit:IsA("BallSocketConstraint") or limit:IsA("HingeConstraint")) and limit.LimitsEnabled then
					limit.LimitsEnabled = false
					table.insert(limits, limit)
				end
			end
		end
	end
	return function()
		for _, control in controls do
			control:Destroy()
		end
		for _, limit in limits do
			limit.LimitsEnabled = true
		end
	end
end

-- Topi menembus atap mobil; yang tersisa di kepala hanya rambut
-- shortcut: partikel dan cahaya di aksesoris tidak ikut mati, tambahkan kalau ada pemain yang memakainya
local KEPT = { [Enum.AccessoryType.Hair] = true, [Enum.AccessoryType.Eyebrow] = true, [Enum.AccessoryType.Eyelash] = true }
local function hideHeadwear(character: Instance): () -> ()
	local hidden: { [BasePart]: number } = {}
	local head = character:FindFirstChild("Head")
	for _, accessory in character:GetChildren() do
		if not (head and accessory:IsA("Accessory")) or KEPT[accessory.AccessoryType] then
			continue
		end
		local handle = accessory:FindFirstChild("Handle") :: BasePart?
		local attachment = handle and handle:FindFirstChildWhichIsA("Attachment")
		if handle and attachment and head:FindFirstChild(attachment.Name) then -- terpasang di kepala
			hidden[handle] = handle.Transparency
			handle.Transparency = 1
		end
	end
	return function()
		for handle, transparency in hidden do
			handle.Transparency = transparency
		end
	end
end

local function enter(player: Player, car: Model, seat: Seat)
	local chassis = car:FindFirstChild("Chassis") :: BasePart
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local function allowed(): boolean
		return root ~= nil and humanoid ~= nil and root:IsDescendantOf(workspace) and humanoid.SeatPart == nil and seat.Occupant == nil
			and chassis:GetAttribute("Health") > 0
			and (root:GetAttribute("Health") or 0) > 0 and time() >= (root:GetAttribute("RollEndsAt") or 0)
			and chassis.AssemblyLinearVelocity.Magnitude <= Vehicles.EnterMaxSpeed
			and (doorPosition(chassis, seat, DOOR_SIDE) - root.Position).Magnitude <= Vehicles.EnterDistance + 1
	end
	if boarding[seat] or not allowed() then
		return
	end
	boarding[seat] = true
	setDoor(car, seat, true)
	task.wait(DOOR_TIME)
	if allowed() then
		(root :: BasePart):SetAttribute("Item", "") -- GDD: naik mobil membatalkan heal dan vest
		-- Dipindah dulu ke kursi, supaya sambungan kursi tidak menarik mobil ke arah pemain
		;(character :: Model):PivotTo(seat.CFrame * CFrame.new(0, 1.6, 0))
		seat:Sit(humanoid :: Humanoid)
	end
	boarding[seat] = nil
	task.wait(DOOR_TIME)
	setDoor(car, seat, false)
end

-- Turun di samping pintu; kalau terhalang, sisi lain, belakang, lalu atap
local function placeOutside(car: Model, seat: BasePart, character: Model)
	local chassis = car:FindFirstChild("Chassis") :: BasePart
	local own = doorPosition(chassis, seat, EXIT_SIDE)
	local params = OverlapParams.new()
	params.FilterDescendantsInstances = { car, character }
	params.RespectCanCollide = true
	local rayParams = RaycastParams.new()
	rayParams.FilterDescendantsInstances = params.FilterDescendantsInstances
	rayParams.RespectCanCollide = true
	local position = chassis.Position + Vector3.new(0, 7, 0)
	for _, candidate in { own, doorPosition(chassis, seat, -EXIT_SIDE), chassis.CFrame * Vector3.new(0, 1, 10) } do
		candidate += Vector3.new(0, 1.5, 0)
		local reachable = not workspace:Raycast(chassis.Position + Vector3.new(0, 1.5, 0), candidate - chassis.Position - Vector3.new(0, 1.5, 0), rayParams)
		if reachable and #workspace:GetPartBoundsInBox(CFrame.new(candidate), Vector3.new(2.5, 4, 2.5), params) == 0 then
			position = candidate
			break
		end
	end
	local look = chassis.CFrame.LookVector * Vector3.new(1, 0, 1)
	character:PivotTo(if look.Magnitude > 0.01 then CFrame.lookAlong(position, look) else CFrame.new(position))
end

local function toggleSeat(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (humanoid and root) then
		return
	end
	if humanoid.SeatPart then
		humanoid.Sit = false
		return
	end
	local best, bestCar: Model?, bestSeat: Seat? = Vehicles.EnterDistance, nil, nil
	for _, car in CollectionService:GetTagged(TAG) do
		local chassis = car:FindFirstChild("Chassis") :: BasePart?
		for _, name in SEATS do
			local seat = car:FindFirstChild(name) :: Seat?
			if chassis and seat and not seat.Occupant and (chassis:GetAttribute("Health") or 0) > 0 then
				local distance = (doorPosition(chassis, seat, DOOR_SIDE) - root.Position).Magnitude
				if distance < best then
					best, bestCar, bestSeat = distance, car :: Model, seat
				end
			end
		end
	end
	if bestCar and bestSeat then
		enter(player, bestCar, bestSeat)
	end
end

----------------------------------------------------------------------
-- HP dan ban; hanya di server
----------------------------------------------------------------------

-- Roda mengecil sampai pelek, jadi mobil benar-benar turun di sudut itu
-- shortcut: ban hanya disembunyikan, ganti dengan model ban kempes kalau sudah ada
local function popTire(car: Instance, name: string)
	local wheel = car:FindFirstChild(name) :: BasePart
	local suffix = name:sub(-2)
	local rim = car:FindFirstChild("Rim" .. suffix) :: BasePart
	wheel.Size = Vector3.new(wheel.Size.X, rim.Size.Y, rim.Size.Y)
	;(car:FindFirstChild("Tire" .. suffix) :: BasePart).Transparency = 1
end

-- Bangkai tetap jadi cover sampai mobil di-reset. Efeknya di Controllers/Vehicle.
local function explode(car: Instance)
	local chassis = car:FindFirstChild("Chassis") :: BasePart?
	if not (chassis and car:IsDescendantOf(workspace)) then
		return
	end
	chassis:SetAttribute("Exploded", true)
	Vehicle.OnExplode(car, chassis) -- sebelum penumpang diturunkan, supaya yang masih di dalam kena penuh
	for _, object in car:GetDescendants() do
		if object:IsA("Seat") or object:IsA("VehicleSeat") then
			local occupant = (object :: Seat).Occupant
			if occupant then
				occupant.Sit = false
			end
		elseif object:IsA("MeshPart") or object:IsA("SurfaceAppearance") then
			(object :: any).Color = WRECK_COLOR
		end
	end
	chassis:ApplyImpulse(Vector3.new(0, BLAST_LIFT * chassis.AssemblyMass, 0))
end

-- Mesin mati dan tidak bisa dinaiki lagi, tetapi penumpang masih sempat keluar
local function burn(car: Instance)
	for _, object in car:GetDescendants() do
		if object:IsA("ProximityPrompt") then
			object:Destroy()
		end
	end
	task.delay(Vehicles.BurnTime, explode, car)
end

-- part = nama part yang kena; roda punya HP sendiri. Mengembalikan false kalau sudah hancur.
function Vehicle.Damage(car: Instance, part: string, damage: number): boolean
	local chassis = car:FindFirstChild("Chassis") :: BasePart
	local name = if chassis:GetAttribute(part) then part else "Health"
	local before = chassis:GetAttribute(name) :: number
	if before <= 0 then
		return false
	end
	chassis:SetAttribute(name, math.max(0, before - damage))
	if before <= damage then
		-- Ditunda: dipanggil dari dalam simulasi
		if name == "Health" then
			task.defer(burn, car)
		else
			task.defer(popTire, car, name)
		end
	end
	return true
end

local function setupSeat(car: Model, seat: Seat, displayName: string)
	-- Tombol di layar untuk pemain sentuh; Controllers/Vehicle menyembunyikannya di PC
	local attachment = Instance.new("Attachment")
	attachment.Name = "Door"
	attachment.Parent = seat
	attachment.WorldPosition = doorPosition(car:FindFirstChild("Chassis") :: BasePart, seat, DOOR_SIDE)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = if seat.Name == "DriverSeat" then "Drive" else "Ride"
	prompt.ObjectText = displayName
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.MaxActivationDistance = Vehicles.EnterDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = attachment
	prompt.Triggered:Connect(function(player)
		enter(player, car, seat)
	end)

	local rider: Humanoid? = nil
	local releaseFeet: (() -> ())? = nil
	local showHeadwear: (() -> ())? = nil
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occupant = seat.Occupant
		prompt.Enabled = occupant == nil
		if occupant == rider then
			return
		end
		local left = rider
		rider = occupant
		if releaseFeet then
			releaseFeet()
			releaseFeet = nil
		end
		if showHeadwear then
			showHeadwear()
			showHeadwear = nil
		end
		if left and left.Parent then
			if left.Health > 0 then
				placeOutside(car, seat, left.Parent :: Model)
				setDoor(car, seat, true)
				task.delay(0.8, setDoor, car, seat, false)
			end
		end
		if occupant then
			releaseFeet = holdFeet(seat, occupant.Parent :: Instance, occupant)
			showHeadwear = hideHeadwear(occupant.Parent :: Instance)
		end
	end)
end

local function setupCar(car: Instance)
	local chassis = car:WaitForChild("Chassis") :: BasePart
	local config = Vehicles.Types[car:GetAttribute("VehicleType") :: string]
	for _, wheel in WHEELS do
		local part = car:WaitForChild("Wheel" .. wheel) :: BasePart
		part.CustomPhysicalProperties = PhysicalProperties.new(part.CurrentPhysicalProperties.Density, 0, 0, 100, 100)
		local suspension = chassis:WaitForChild("Susp" .. wheel) :: Attachment
		suspension:SetAttribute("Rest", suspension.CFrame)
		chassis:SetAttribute("Wheel" .. wheel, Vehicles.TireMaxHealth)
	end
	for _, joint in car:GetDescendants() do
		if joint:IsA("Motor6D") and joint.Part0 == chassis then
			joint:SetAttribute("Rest", joint.C0)
		elseif joint:IsA("Seat") or joint:IsA("VehicleSeat") then
			(joint :: BasePart).CanTouch = false -- tersentuh saja tidak membuat pemain duduk
		end
	end
	local point = Instance.new("Attachment")
	point.Name = "DrivePoint"
	point.Position = Vector3.new(0, FORCE_HEIGHT, 0)
	point.Parent = chassis
	local force = Instance.new("VectorForce")
	force.Name = "DriveForce"
	force.Attachment0 = point
	force.RelativeTo = Enum.ActuatorRelativeTo.World
	force.Force = Vector3.zero
	force.Parent = chassis
	-- Dua titik, supaya mobil juga tidak bisa diputar
	for name, offset in HOLDS do
		local attachment = Instance.new("Attachment")
		attachment.Name = name .. "Point"
		attachment.Position = Vector3.new(0, 0, offset)
		attachment.Parent = chassis
		local hold = Instance.new("LinearVelocity")
		hold.Name = name
		hold.Attachment0 = attachment
		hold.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
		hold.PrimaryTangentAxis, hold.SecondaryTangentAxis = Vector3.xAxis, Vector3.zAxis
		hold.PlaneVelocity = Vector2.zero
		hold.MaxForce = chassis.AssemblyMass * HOLD_ACCELERATION
		hold.Enabled = false
		hold.Parent = chassis
	end
	chassis:SetAttribute("Steer", 0)
	chassis:SetAttribute("Pedal", 0)
	chassis:SetAttribute("Health", config.MaxHealth)
	for _, name in SEATS do
		setupSeat(car :: Model, car:WaitForChild(name) :: Seat, config.DisplayName)
	end
	local torque = Instance.new("Torque")
	torque.Name = "DriveTorque"
	torque.Attachment0 = point
	torque.RelativeTo = Enum.ActuatorRelativeTo.World
	torque.Torque = Vector3.zero
	torque.Parent = chassis -- terakhir: menandai mobil siap disimulasikan
end

----------------------------------------------------------------------
-- Simulasi
----------------------------------------------------------------------

function Vehicle.SimulatePlayer(player: Player, _character: Model, humanoid: Humanoid, _root: BasePart, context: Instance, _deltaTime: number)
	-- Spasi tidak boleh menurunkan pemain. Harus di client dan server: kalau hanya di server, layar pemain
	-- mengira ia sudah turun dan badannya tertinggal di tempat naik.
	local canJump = humanoid.SeatPart == nil and time() >= (humanoid:GetAttribute("JumpLockUntil") or 0)
	if humanoid:GetStateEnabled(Enum.HumanoidStateType.Jumping) ~= canJump then
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, canJump)
	end

	local action = context:FindFirstChild("EnterAction") :: InputAction?
	local held = action ~= nil and action:GetState() == true
	if held == (humanoid:GetAttribute("EnterHeld") == true) then
		return
	end
	humanoid:SetAttribute("EnterHeld", held)
	if held and RunService:IsServer() then
		task.defer(toggleSeat, player) -- Seat:Sit tidak boleh dipanggil di dalam simulasi
	end
end

-- X = belok (-1 sampai 1), Y = gas atau rem. Tombol gerak bawaan, jadi stik di layar sentuh ikut bekerja.
local function readDriver(car: Instance): (boolean, Vector2)
	local seat = car:FindFirstChild("DriverSeat") :: VehicleSeat?
	local occupant = seat and seat.Occupant
	local player = occupant and Players:GetPlayerFromCharacter(occupant.Parent)
	if not player then
		return false, Vector2.zero
	end
	local contexts = player:FindFirstChild("InputContexts")
	local action = contexts and contexts:FindFirstChild("MoveAction", true) :: InputAction?
	local direction = if action then action:GetState() :: any else Vector2.zero
	local size = math.max(math.abs(direction.X), math.abs(direction.Y))
	if size < 0.1 then
		return true, Vector2.zero
	end
	return true, direction * math.min(1, direction.Magnitude) / size -- W dan D bersamaan tetap gas penuh
end

local function approach(value: number, target: number, step: number): number
	return value + math.clamp(target - value, -step, step)
end

local function simulateCar(car: Instance, chassis: BasePart, config: Vehicles.Vehicle, deltaTime: number)
	local driven, input = readDriver(car)
	if (chassis:GetAttribute("Health") or 0) <= 0 then
		input = Vector2.zero
	end
	local steer, pedal = chassis:GetAttribute("Steer") :: number, chassis:GetAttribute("Pedal") :: number
	local returning = math.abs(input.X) < math.abs(steer) or input.X * steer < 0
	steer = approach(steer, input.X, (if returning then Vehicles.SteerReturnSpeed else Vehicles.SteerSpeed) * deltaTime)
	pedal = approach(pedal, input.Y, Vehicles.PedalSpeed * deltaTime)
	chassis:SetAttribute("Steer", steer)
	chassis:SetAttribute("Pedal", pedal)

	local frame = chassis.CFrame
	local forward, right, up = frame.LookVector, frame.RightVector, frame.UpVector
	local velocity = chassis.AssemblyLinearVelocity
	local speed, slide = velocity:Dot(forward), velocity:Dot(right)

	local params = RaycastParams.new()
	local ignored = CollectionService:GetTagged(CHARACTER_TAG)
	table.insert(ignored, car)
	params.FilterDescendantsInstances = ignored
	params.RespectCanCollide = true
	local mass, grounded, wheelBase, radius = chassis.AssemblyMass, 0, 1, 1
	local normal = Vector3.zero
	local popped, pull = 0, 0 -- jumlah ban pecah, dan selisih kanan dikurangi kiri
	for _, name in WHEELS do
		if chassis:GetAttribute("Wheel" .. name) == 0 then
			popped += 1
			pull += if name:sub(2) == "R" then 1 else -1
		end
		local wheel = car:FindFirstChild("Wheel" .. name) :: BasePart?
		if not wheel then
			return -- belum selesai di-stream
		end
		radius = wheel.Size.Y / 2
		wheelBase = math.max(wheelBase, 2 * math.abs(frame:PointToObjectSpace(wheel.Position).Z))
		mass += wheel.AssemblyMass
		local ground = workspace:Raycast(wheel.Position + up, -up * (1 + radius + GROUND_REACH), params)
		if ground then
			grounded += 0.25
			normal += ground.Normal
		end
	end

	-- Rem biasa baru bekerja setelah mobil bergerak, jadi roll pemain masih bisa mendorongnya
	local held = (chassis:FindFirstChild("HoldFront") :: LinearVelocity).Enabled
	local parked = math.abs(pedal) < 0.02 and velocity.Magnitude < (if held then RELEASE_SPEED else HOLD_SPEED) and grounded >= 0.5
	if parked then
		-- Mobil diam cukup ditahan HoldFront dan HoldRear. Sisa gerak sekecil apa pun menghasilkan gaya yang sedikit berbeda
		-- di client dan server, dan tiap perbedaan memaksa client mengulang simulasi: semua pemain terlihat patah-patah.
		speed, slide = 0, 0
	end

	local speedLimit = Vehicles.PoppedTireSpeedMultiplier[popped] or 1
	local tireGrip = Vehicles.PoppedTireGripMultiplier[popped] or 1
	local rollDrag = ROLL_DRAG * (1 + popped)

	local drive: number
	if not driven then
		drive = math.clamp(-speed * STOP_GRIP, -config.Brake, config.Brake) -- rem parkir
	elseif math.abs(pedal) < 0.02 or speedLimit == 0 then
		drive = math.clamp(-speed * STOP_GRIP, -rollDrag - AIR_DRAG * math.abs(speed), rollDrag + AIR_DRAG * math.abs(speed))
	elseif pedal * speed < 0 and math.abs(speed) > 1 then
		drive = pedal * config.Brake
	else
		-- Gas di tikungan ditahan, supaya mobil tidak makin cepat lalu melebar
		local limit = if pedal > 0 then config.MaxSpeed * (1 - (1 - Vehicles.CornerSpeed) * math.abs(steer)) else Vehicles.ReverseSpeed
		drive = math.sign(pedal) * config.Acceleration * math.max(math.abs(pedal) - (speed / (limit * speedLimit)) ^ 2, -0.6)
	end

	-- Makin cepat makin kecil sudut roda, supaya belokan tidak pernah melebihi cengkeram
	local drift = pull * Vehicles.PoppedTirePull + popped * Vehicles.PoppedTireWobble * math.sin(time() * WOBBLE_RATE)
	local turned = math.clamp(steer + drift * math.min(1, math.abs(speed) / 20), -1, 1)
	local angle = turned * math.min(math.rad(Vehicles.SteerAngle), math.atan(config.Grip * tireGrip * wheelBase / math.max(speed * speed, 1)))
	local turnRate = -speed / wheelBase * math.tan(angle)
	local spinning = chassis.AssemblyAngularVelocity
	-- Suku kedua membelokkan arah laju bersama badan mobil; tanpa ini mobil selalu melebar di tikungan
	local grip = -slide * (if velocity.Magnitude < 1 then STOP_GRIP else SIDE_GRIP * tireGrip) - speed * spinning:Dot(up)
	local side = math.clamp(grip, -MAX_SIDE_GRIP, MAX_SIDE_GRIP)
	-- Roda tidak punya gesekan, jadi tarikan gravitasi di tanjakan ditahan di sini.
	-- Memakai kemiringan tanah, bukan badan: badan yang miring sedikit membuat mobil parkir merayap.
	local gravity = Vector3.new(0, -workspace.Gravity, 0)
	normal = if grounded > 0 then normal.Unit else up
	local force = forward * drive + right * side - (gravity - normal * gravity:Dot(normal))
	;(chassis:FindFirstChild("DriveForce") :: VectorForce).Force = if parked then Vector3.zero else force * mass * grounded
	-- Perkiraan momen inersia sebuah balok
	local inertia = mass / 12 * (chassis.Size.X ^ 2 + chassis.Size.Z ^ 2)
	local torque = up * (turnRate - spinning:Dot(up)) * TURN_RESPONSE * grounded
	if grounded < 0.5 then
		local flipped = up.Y < 0.3 and velocity.Magnitude < 15 -- mobil yang tergeletak masih bisa meluncur pelan
		local axis = up:Cross(Vector3.yAxis)
		if flipped then
			axis = if axis.Magnitude < 0.2 then forward else axis.Unit
		end
		torque += (axis * RIGHTING_RATE - spinning) * (if flipped then FLIPPED_RIGHTING else AIR_RIGHTING)
	end
	;(chassis:FindFirstChild("DriveTorque") :: Torque).Torque = if parked then Vector3.zero else torque * inertia

	for name in HOLDS do
		(chassis:FindFirstChild(name) :: LinearVelocity).Enabled = parked
	end

	for _, name in WHEELS do
		local spin = chassis:FindFirstChild("Roda" .. name) :: CylindricalConstraint
		spin.AngularVelocity = -speed / radius
	end
	for _, name in { "FL", "FR" } do
		local suspension = chassis:FindFirstChild("Susp" .. name) :: Attachment
		suspension.CFrame = (suspension:GetAttribute("Rest") :: CFrame) * CFrame.Angles(-angle, 0, 0)
	end
end

function Vehicle.Simulate(deltaTime: number)
	for _, car in CollectionService:GetTagged(TAG) do
		local chassis = car:FindFirstChild("Chassis") :: BasePart?
		local config = Vehicles.Types[car:GetAttribute("VehicleType") :: string]
		if chassis and config and chassis:FindFirstChild("DriveTorque") and RunService:GetPredictionStatus(chassis) ~= Enum.PredictionStatus.None then
			simulateCar(car, chassis, config, deltaTime)
		end
	end
end

function Vehicle.Start()
	if not RunService:IsServer() then
		return
	end
	local function onCarAdded(car: Instance)
		if car:IsDescendantOf(workspace) then -- cetakan di ServerStorage dilewati
			setupCar(car)
		end
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(onCarAdded)
	for _, car in CollectionService:GetTagged(TAG) do
		task.spawn(onCarAdded, car)
	end
end

return Vehicle
