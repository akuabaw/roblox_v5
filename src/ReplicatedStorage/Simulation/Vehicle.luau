--!strict
-- Mobil: naik-turun, handling, HP, dan ban pecah. HP ada di attribute Chassis: Health, dan satu per roda (WheelFL, ...). Mobil = model ber-tag Vehicle dengan attribute VehicleType (Config/Vehicles).
-- Roda tidak punya gesekan; gas, rem, belok, dan cengkeram dihitung di sini sebagai satu gaya dan satu torsi pada Chassis.
-- Suspensi juga dihitung di sini (lihat SUSPENSION); pantulan dan tabrakan tetap dari fisika. Di dalam Simulate: jangan yield, jangan os.clock.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local TweenService = game:GetService("TweenService")

local Vehicles = require(ReplicatedStorage.Config.Vehicles)

local TAG = "Vehicle"
local CHARACTER_TAG = "Damageable"
local WHEELS = { "FL", "FR", "RL", "RR" }
local SEATS = { "DriverSeat", "PassengerSeat" } -- GDD: 2 orang per mobil; kursi belakang tidak dipakai
-- CATATAN (ban, 2026-12-30): suspensi dihitung di sini, bukan SpringConstraint. Badan dan roda satu benda padat; tiap roda
-- mengukur jarak tanah dengan Spherecast lalu mendorong badan ke atas. Roda fisik di atas pegas bergetar halus 17 kali per
-- detik walau jalannya rata, dan itu yang terasa seperti ban tidak bulat. Part WheelFL dst. tetap ada untuk hit dan ban pecah,
-- tetapi menembus map. Naik-turun, belok, dan putaran ban yang terlihat digambar di Controllers.Vehicle.
local SUSPENSION = {
	Rest = 1.62, -- studs dari pangkal pegas ke as roda saat mobil diam
	Droop = 0.7, -- roda bisa turun sejauh ini dari posisi diam
	Bump = 0.55, -- roda bisa naik sejauh ini, setelah itu pegas jadi sangat keras
	Stiffness = 210, -- per detik²; makin kecil makin empuk
	Damping = 17.5, -- per detik; makin kecil makin lama mengayun
	Cast = 0.8, -- jari-jari Spherecast; melewati sambungan jalan dan tepi trotoar dengan halus
}
-- CATATAN (belok, 2026-12-30): cengkeram dihitung per gandar (depan dan belakang), bukan satu untuk seluruh badan.
-- Badan berputar karena ban depan menarik ke samping, jadi ada selip kecil, badan miring, dan mobil melebar kalau terlalu kencang.
local SIDE_GRIP = 11 -- laju selip tiap gandar dihentikan, per detik; makin kecil makin meluncur
local FRONT_GRIP, REAR_GRIP = 1.2, 1.4 -- batas gaya samping, pengali Grip mobil; belakang lebih besar supaya mobil tidak mudah melintir
local PEDAL_GRIP = 0.25 -- bagian cengkeram yang terpakai saat gas atau rem penuh
local WEIGHT_SHIFT = 0.12 -- rem memindah cengkeram ke depan, gas ke belakang
local HEAVY_STEER = 0.45 -- setir makin berat di laju tinggi; 0 = sama di semua laju
local STOP_GRIP = 40 -- pengganti SIDE_GRIP saat hampir berhenti, supaya mobil parkir tidak merayap
local HOLDS = { HoldFront = -5, HoldRear = 5 } -- pengunci mobil diam: nama dan jarak dari tengah
local DRIVEN_CONSTRAINTS = { "HoldFront", "HoldRear", "Lift" } -- nilainya ditulis simulateCar
local RIDER_CONSTRAINTS = { "Turn", "Glide" } -- di HumanoidRootPart; dinyalakan lagi oleh Combat setelah turun
local HOLD_SPEED, RELEASE_SPEED = 1, 8 -- tanpa gas: dikunci di bawah yang pertama, baru lepas di atas yang kedua (ditabrak mobil)
local HOLD_ACCELERATION = 300 -- kekuatan tiap pengunci; menahan badan pemain, tetapi kalah oleh tabrakan mobil
local RIGHTING_RATE = 2.5 -- rad/detik menuju tegak saat roda tidak menapak
local WOBBLE_RATE = 5 -- rad/detik oleng karena ban pecah
local WRECK_COLOR = Color3.fromRGB(28, 26, 25)
local BLAST_LIFT = 35 -- studs/detik; mobil terlempar ke atas saat meledak
local AIR_RIGHTING, FLIPPED_RIGHTING = 3, 30 -- kekuatannya: di udara lembut; tergeletak terbalik cukup kuat untuk mengangkat mobil
local ROLL_DRAG, AIR_DRAG = 5, 0.3 -- perlambatan saat gas dilepas: tetap, dan per studs/detik
local FORCE_HEIGHT = -1.7 -- studs dari Chassis; di bawah titik berat, jadi badan sedikit miring saat belok dan menunduk saat mengerem
local DOOR_SIDE = 3.4 -- studs dari tengah mobil ke pintu
local EXIT_SIDE = 5
local EXIT_BOX, EXIT_LIFT = Vector3.new(2, 3.4, 2), 2.5 -- ruang badan yang harus kosong saat turun, dan tingginya dari Chassis (melewati trotoar)
local EXIT_DROP = 9 -- studs; tanpa tanah sedekat ini di bawahnya, sisi itu dianggap terhalang
local DOOR_ANGLE = math.rad(62)
local DOOR_TIME = 0.3
local BOARD_RANGE = 35 -- studs; mobil sedekat ini selalu ditebak walau disetir orang lain, karena bisa kita naiki
local PREDICT_RANGE, FORGET_RANGE = 100, 140 -- studs; mobil sedekat ini ikut diprediksi selama kita di mobil, dilepas di atas yang kedua
-- Collision group. Ghost = sedang disetir: menembus pemain, tetap menabrak mobil lain dan map
local GROUPS = { Character = "Character", Rider = "Rider", Body = "CarBody", Wheel = "CarWheel", GhostBody = "GhostCarBody", GhostWheel = "GhostCarWheel" }

local Vehicle = {}

Vehicle.Tag = TAG
Vehicle.Suspension = SUSPENSION -- dipakai Controllers.Vehicle untuk menggambar roda
Vehicle.OnExplode = function(_car: Instance, _chassis: BasePart) end -- diisi Combat, yang mengatur damage ke pemain
Vehicle.Actions = {
	EnterAction = { Enum.KeyCode.F },
}

local function doorPosition(chassis: BasePart, seat: BasePart, side: number): Vector3
	local offset = chassis.CFrame:PointToObjectSpace(seat.Position)
	return chassis.CFrame * Vector3.new(math.sign(offset.X) * side, 1, offset.Z)
end

-- Titik berdiri di samping pintu kursi ini
function Vehicle.DoorPosition(car: Instance, seat: BasePart): Vector3
	return doorPosition(car:FindFirstChild("Chassis") :: BasePart, seat, EXIT_SIDE)
end

-- Mobil bertanda attribute Team hanya untuk tim itu; tanpa tanda bebas dipakai
function Vehicle.CanUse(car: Instance, player: Player): boolean
	local owner = car:GetAttribute("Team")
	return owner == nil or (player.Team ~= nil and player.Team.Name == owner)
end

-- Cat badan dan pintu: warna tim atau skin
function Vehicle.Paint(car: Instance, color: Color3)
	for _, part in car:GetChildren() do
		local surface = part.Name:match("Paint$") and part:FindFirstChildOfClass("SurfaceAppearance")
		if surface then
			surface.Color = color
		end
	end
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
	if boarding[seat] or not Vehicle.CanUse(car, player) or not allowed() then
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

-- Turun di sisi kursinya; kalau terhalang di sisi lain, dan kalau keduanya terhalang di atap
local function placeOutside(car: Model, seat: BasePart, character: Model, humanoid: Humanoid)
	local chassis = car:FindFirstChild("Chassis") :: BasePart
	local at = chassis.CFrame:PointToObjectSpace(seat.Position)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { car, table.unpack(CollectionService:GetTagged(CHARACTER_TAG)) } -- orang di samping mobil tidak menghalangi
	params.RespectCanCollide = true
	local standing = humanoid.HipHeight + (humanoid.RootPart :: BasePart).Size.Y / 2 + 0.1
	local roof = car:FindFirstChild("RoofCollider") :: BasePart?
	local position = (if roof then roof.Position + Vector3.new(0, roof.Size.Y / 2, 0) else chassis.Position + Vector3.new(0, 3.5, 0)) + Vector3.new(0, standing, 0)
	for _, side in { math.sign(at.X), -math.sign(at.X) } do
		local lift = Vector3.new(0, EXIT_LIFT, 0)
		local from = chassis.CFrame * Vector3.new(0, 0, at.Z) + lift
		local beside = chassis.CFrame * Vector3.new(side * EXIT_SIDE, 0, at.Z) + lift
		-- Blockcast, bukan GetPartBoundsInBox: kotak pembatas jalan yang miring menutupi sisi yang sebenarnya kosong
		local ground = not workspace:Blockcast(CFrame.new(from), EXIT_BOX, beside - from, params) and workspace:Raycast(beside, Vector3.new(0, -EXIT_DROP, 0), params)
		if ground then
			position = ground.Position + Vector3.new(0, standing, 0)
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
		if not Vehicle.CanUse(car, player) then
			continue -- mobil musuh tidak menghalangi mobil sendiri di dekatnya
		end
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

local function setupGroups()
	for _, group in GROUPS do
		PhysicsService:RegisterCollisionGroup(group)
	end
	for _, wheel in { GROUPS.Wheel, GROUPS.GhostWheel } do -- roda menonjol dari badan; tanpa ini roda yang berputar saling menggigit saat mobil bergesekan
		for _, other in { GROUPS.Body, GROUPS.Wheel, GROUPS.GhostBody, GROUPS.GhostWheel } do
			PhysicsService:CollisionGroupSetCollidable(wheel, other, false)
		end
	end
	for _, wheel in { GROUPS.Wheel, GROUPS.GhostWheel } do -- roda ditahan suspensi, bukan tabrakan
		PhysicsService:CollisionGroupSetCollidable(wheel, "Default", false)
	end
	PhysicsService:CollisionGroupSetCollidable(GROUPS.Character, GROUPS.GhostBody, false)
	PhysicsService:CollisionGroupSetCollidable(GROUPS.Character, GROUPS.GhostWheel, false)
	for _, group in GROUPS do -- badan orang di kursi ikut bergerak bersama mobil; tanpa ini badannya yang menyeret pemain
		PhysicsService:CollisionGroupSetCollidable(GROUPS.Rider, group, false)
	end
end

local function groupCharacter(character: Instance)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local group = if humanoid and humanoid.SeatPart then GROUPS.Rider else GROUPS.Character
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = group
		end
	end
end

local surfaces: { [BasePart]: PhysicalProperties } = {} -- permukaan asli badan mobil

-- Badan licin hanya saat disetir, supaya meluncur di badan mobil lain; di mobil kosong pemain akan ikut meluncur di atasnya
local function setGhost(car: Instance, ghost: boolean)
	for _, part in car:GetDescendants() do
		if part:IsA("BasePart") and part.CanCollide then
			local wheel = part.Name:match("^Wheel") ~= nil
			part.CollisionGroup = if ghost then (if wheel then GROUPS.GhostWheel else GROUPS.GhostBody) else (if wheel then GROUPS.Wheel else GROUPS.Body)
			if not wheel then
				if not surfaces[part] then
					surfaces[part] = part.CurrentPhysicalProperties
					part.Destroying:Once(function()
						surfaces[part] = nil
					end)
				end
				local surface = surfaces[part]
				part.CustomPhysicalProperties = if ghost then PhysicalProperties.new(surface.Density, 0, 0, 100, 100) else surface
			end
		end
	end
end

-- Mobil padat lagi setelah berhenti tanpa sopir, dan setelah tidak ada orang di dalam badannya (kalau tidak, orang itu terlempar)
local function updateGhost(car: Instance)
	local chassis, seat = car:FindFirstChild("Chassis") :: BasePart?, car:FindFirstChild("DriverSeat") :: VehicleSeat?
	if not (chassis and seat and chassis:FindFirstChild("DrivePoint")) then
		return
	end
	local ghost = chassis.CollisionGroup == GROUPS.GhostBody
	local moving = seat.Occupant ~= nil or chassis.AssemblyLinearVelocity.Magnitude > RELEASE_SPEED
	if moving == ghost then
		return
	end
	if ghost then -- kotaknya berhenti di bawah atap: orang yang berdiri di atap tidak dihitung
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = CollectionService:GetTagged(CHARACTER_TAG)
		params.RespectCanCollide = true
		for _, part in workspace:GetPartBoundsInBox(chassis.CFrame * CFrame.new(0, 0.35, 0), Vector3.new(chassis.Size.X, 4.7, chassis.Size.Z), params) do
			local character = part:FindFirstAncestorOfClass("Model")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid and not humanoid.SeatPart then
				return
			end
		end
	end
	setGhost(car, moving)
end

local function onCharacterAdded(character: Instance)
	groupCharacter(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
		groupCharacter(character)
	end)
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
				placeOutside(car, seat, left.Parent :: Model, left)
				updateGhost(car) -- langsung padat; menunggu langkah berikutnya memberi celah untuk menembus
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
		chassis:SetAttribute("Wheel" .. wheel, Vehicles.TireMaxHealth)
	end
	setGhost(car, false)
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
	local center = Instance.new("Attachment")
	center.Name = "LiftPoint"
	center.Parent = chassis
	local lift = Instance.new("VectorForce")
	lift.Name = "Lift"
	lift.Attachment0 = center
	lift.ApplyAtCenterOfMass = true
	lift.RelativeTo = Enum.ActuatorRelativeTo.World
	lift.Force = Vector3.zero
	lift.Enabled = false
	lift.Parent = chassis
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
	point.Parent = chassis -- terakhir: DrivePoint menandai mobil siap disimulasikan (dulu DriveTorque)
end

----------------------------------------------------------------------
-- Simulasi
----------------------------------------------------------------------

function Vehicle.Held(context: Instance, name: string): boolean
	local action = context:FindFirstChild(name) :: InputAction?
	return action ~= nil and action:GetState() == true
end

function Vehicle.SimulatePlayer(player: Player, _character: Model, humanoid: Humanoid, _root: BasePart, context: Instance, _deltaTime: number)
	-- Spasi tidak boleh menurunkan pemain. Harus di client dan server: kalau hanya di server, layar pemain
	-- mengira ia sudah turun dan badannya tertinggal di tempat naik.
	local canJump = humanoid.SeatPart == nil and time() >= (humanoid:GetAttribute("JumpLockUntil") or 0)
		and (time() >= (humanoid:GetAttribute("JumpReadyAt") or 0) or humanoid:GetState() == Enum.HumanoidStateType.Jumping) -- lompatan yang sedang naik tidak dipotong
	if humanoid:GetStateEnabled(Enum.HumanoidStateType.Jumping) ~= canJump then
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, canJump)
	end

	local held = Vehicle.Held(context, "EnterAction") and not Vehicle.Held(context, "MenuAction")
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
	local rider = occupant and occupant.Parent -- nil sesaat kalau karakternya dihapus saat ganti ronde
	local drive = rider and rider:GetAttribute("Drive") :: Vector2? -- setir bot; attribute, supaya client memprediksi mobilnya sama
	if drive then
		return true, drive
	end
	local player = rider and Players:GetPlayerFromCharacter(rider)
	if not player then
		return false, Vector2.zero
	end
	if not RunService:IsServer() and player ~= Players.LocalPlayer then
		return true, (car:FindFirstChild("Chassis") :: BasePart):GetAttribute("Input") or Vector2.zero -- tombol pemain lain hanya sampai ke server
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

-- Sudut roda depan (radian, positif ke kanan). Makin cepat makin kecil, supaya belokan tidak pernah melebihi cengkeram.
function Vehicle.WheelAngle(config: Vehicles.Vehicle, turned: number, speed: number, wheelBase: number, tireGrip: number): number
	return turned * math.min(math.rad(Vehicles.SteerAngle), math.atan(config.Grip * tireGrip * wheelBase / math.max(speed * speed, 1)))
end

local function simulateCar(car: Instance, chassis: BasePart, config: Vehicles.Vehicle, deltaTime: number)
	local driven, input = readDriver(car)
	if (chassis:GetAttribute("Health") or 0) <= 0 then
		input = Vector2.zero
	end
	-- CATATAN (getar, 2026-12-30): client ikut menulis Input. Dulu hanya server, jadi tiap tombol gas atau setir berubah dianggap salah tebak.
	if chassis:GetAttribute("Input") ~= input then
		chassis:SetAttribute("Input", input)
	end
	local steer, pedal = chassis:GetAttribute("Steer") :: number, chassis:GetAttribute("Pedal") :: number
	local returning = math.abs(input.X) < math.abs(steer) or input.X * steer < 0
	local pace = math.min(1, chassis.AssemblyLinearVelocity.Magnitude / config.MaxSpeed)
	steer = approach(steer, input.X, (if returning then Vehicles.SteerReturnSpeed else Vehicles.SteerSpeed) * (1 - HEAVY_STEER * pace) * deltaTime)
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
	local frontGround, rearGround = 0, 0 -- bagian roda tiap gandar yang menapak
	local normal = Vector3.zero
	local whirl = chassis.AssemblyAngularVelocity
	local contacts: { { Lean: Vector3, Mount: Vector3, Push: number } } = {}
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
		-- Pegas dan peredam roda ini
		local hub = frame:PointToObjectSpace(wheel.Position)
		local mount = frame * (hub + Vector3.new(0, SUSPENSION.Rest, 0))
		local ground = workspace:Spherecast(mount, SUSPENSION.Cast, -up * (SUSPENSION.Rest + SUSPENSION.Droop + radius - SUSPENSION.Cast), params)
		if ground and ground.Normal.Y < 0.3 then
			ground = nil -- tembok, bukan tanah
		end
		if ground then
			local lean = if ground.Normal:Dot(up) > 0.9 then ground.Normal else up -- tepi trotoar tidak mendorong mobil mundur
			local length = ground.Distance + SUSPENSION.Cast - radius
			local squeeze = SUSPENSION.Rest - length
			local spring = squeeze * SUSPENSION.Stiffness + math.max(0, squeeze - SUSPENSION.Bump) * SUSPENSION.Stiffness * 4
			local rate = (velocity + whirl:Cross(mount - frame.Position)):Dot(lean)
			table.insert(contacts, { Lean = lean, Mount = mount, Push = spring - rate * SUSPENSION.Damping })
			grounded += 0.25
			if name:sub(1, 1) == "F" then
				frontGround += 0.5
			else
				rearGround += 0.5
			end
			normal += lean
		end
	end

	-- Berat mobil ditahan gaya tetap (Lift) selama keempat roda menapak, dan pegas hanya memberi selisihnya. Kalau berat juga
	-- ditahan impuls, laju tegak mobil diam terbaca 1,2 studs/detik dan rem parkir tidak pernah mengunci.
	-- Nilai Lift hanya berubah saat menapak atau melayang, jadi aman dari simulasi ulang.
	local lift = chassis:FindFirstChild("Lift") :: VectorForce
	local carried = #contacts == #WHEELS
	if lift.Enabled ~= carried then
		lift.Enabled = carried
	end
	if carried and math.abs(lift.Force.Y - mass * workspace.Gravity) > 1 then
		lift.Force = Vector3.new(0, mass * workspace.Gravity, 0)
	end
	for _, contact in contacts do
		local push = math.clamp(contact.Push, -workspace.Gravity, workspace.Gravity * 5) + (if carried then 0 else workspace.Gravity)
		chassis:ApplyImpulseAtPosition(contact.Lean * (push * mass / 4 * deltaTime), contact.Mount)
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
	local angle = Vehicle.WheelAngle(config, turned, speed, wheelBase, tireGrip)
	local spinning = chassis.AssemblyAngularVelocity
	-- Tarikan gravitasi di tanjakan ditahan Lift; saat sebagian roda melayang ditahan di sini.
	-- Memakai kemiringan tanah, bukan badan: badan yang miring sedikit membuat mobil parkir merayap.
	local gravity = if carried then Vector3.zero else Vector3.new(0, -workspace.Gravity, 0)
	normal = if grounded > 0 then normal.Unit else up
	local force = forward * drive - (gravity - normal * gravity:Dot(normal))
	-- CATATAN (getar, 2026-12-30): gaya dan torsi diberikan sebagai impuls, bukan ditulis ke VectorForce.Force dan Torque.Torque.
	-- Kedua properti itu dibandingkan persis oleh Server Authority: beda 0,1% saja antara client dan server sudah memicu
	-- simulasi ulang, 20 kali per detik selama menyetir. Impuls tidak disimpan sebagai properti, jadi hanya posisi dan laju
	-- mobil yang dibandingkan. JANGAN kembalikan ke properti yang nilainya berubah tiap langkah.
	if not parked then
		chassis:ApplyImpulseAtPosition(force * (mass * grounded * deltaTime), frame * Vector3.new(0, FORCE_HEIGHT, 0))
		-- Tiap gandar menghentikan selipnya sendiri, sampai batas cengkeram ban
		local stopping = if velocity.Magnitude < 1 then STOP_GRIP else SIDE_GRIP * tireGrip
		local shift = math.clamp(-drive / config.Brake, -1, 1) * WEIGHT_SHIFT
		local room = 1 - PEDAL_GRIP * math.min(1, math.abs(drive) / config.Brake)
		local frontRight = right * math.cos(angle) - forward * math.sin(angle)
		for _, axle in {
			{ Side = frontRight, At = -wheelBase / 2, Ground = frontGround, Limit = FRONT_GRIP * (1 + shift) },
			{ Side = right, At = wheelBase / 2, Ground = rearGround, Limit = REAR_GRIP * (1 - shift) },
		} do
			local slip = (velocity + spinning:Cross(frame:VectorToWorldSpace(Vector3.new(0, 0, axle.At)))):Dot(axle.Side)
			local limit = config.Grip * tireGrip * axle.Limit * room
			local push = math.clamp(-slip * stopping, -limit, limit)
			chassis:ApplyImpulseAtPosition(axle.Side * (push * mass / 2 * axle.Ground * deltaTime), frame * Vector3.new(0, FORCE_HEIGHT, axle.At))
		end
	end
	if grounded < 0.5 and not parked then
		-- Perkiraan momen inersia sebuah balok
		local inertia = mass / 12 * (chassis.Size.X ^ 2 + chassis.Size.Z ^ 2)
		local flipped = up.Y < 0.3 and velocity.Magnitude < 15 -- mobil yang tergeletak masih bisa meluncur pelan
		local axis = up:Cross(Vector3.yAxis)
		if flipped then
			axis = if axis.Magnitude < 0.2 then forward else axis.Unit
		end
		local torque = (axis * RIGHTING_RATE - spinning) * (if flipped then FLIPPED_RIGHTING else AIR_RIGHTING)
		chassis:ApplyAngularImpulse(torque * (inertia * deltaTime))
	end

	for name in HOLDS do
		(chassis:FindFirstChild(name) :: LinearVelocity).Enabled = parked
	end

	-- Putaran ban digambar di Controllers.Vehicle; roda fisiknya tidak berputar (lihat catatan di sana)
end

function Vehicle.Simulate(deltaTime: number)
	for _, car in CollectionService:GetTagged(TAG) do
		local chassis = car:FindFirstChild("Chassis") :: BasePart?
		local config = Vehicles.Types[car:GetAttribute("VehicleType") :: string]
		if chassis and config and chassis:FindFirstChild("DrivePoint") and RunService:GetPredictionStatus(chassis) ~= Enum.PredictionStatus.None then
			simulateCar(car, chassis, config, deltaTime)
		end
	end
end

-- Client: kalau koreksi server tiba tepat saat orang duduk, Roblox bisa mematikan sambungan kursinya di layar ini saja. Badannya
-- tertinggal di jalan padahal di server sudah di mobil, dan tidak pulih sendiri. Memasang ulang sambungannya memulihkan semuanya.
local function reattachRiders(car: Instance)
	for _, name in SEATS do
		local seat = car:FindFirstChild(name) :: Seat?
		local weld = seat and seat:FindFirstChild("SeatWeld") :: Weld?
		local rider = seat and seat.Occupant
		if weld and rider and rider.Sit and not weld.Enabled then -- Sit false: ia memang sedang turun
			weld.Parent = nil
			weld.Enabled = true
			weld.Parent = seat
		end
	end
end

-- CATATAN (geser saat naik, 2026-12-30): badan yang duduk menyatu dengan mobil, jadi pengatur arah dan dorongannya ikut memutar mobil.
-- Combat mematikannya, tetapi untuk bot dan pemain lain hanya di server, dan kabarnya tiba di client setelah mereka duduk.
-- JANGAN dipindah ke Simulate: sambungan kursi bisa tiba di sela langkahnya, dan fisika sudah terlanjur memutar mobil.
local function releaseRiders()
	for _, car in CollectionService:GetTagged(TAG) do
		for _, seatName in SEATS do
			local seat = car:FindFirstChild(seatName) :: Seat?
			local root = seat and seat.Occupant and seat.Occupant.RootPart
			for _, name in RIDER_CONSTRAINTS do
				local constraint = root and root:FindFirstChild(name) :: Constraint?
				if constraint and constraint.Enabled then
					constraint.Enabled = false
				end
			end
		end
	end
end

-- Client: tanpa ini mobil lain digambar di posisi lampau, jadi saat bergesekan mobil kita menabrak tempat yang salah lalu dikoreksi server
local function predictNearby()
	local predicted: { [Instance]: Enum.PredictionMode } = {}
	while true do
		task.wait(0.25)
		local character = (Players.LocalPlayer :: Player).Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local seat = humanoid and humanoid.SeatPart
		for _, car in CollectionService:GetTagged(TAG) do
			local chassis = car:FindFirstChild("Chassis") :: BasePart?
			if not chassis then
				continue
			end
			reattachRiders(car)
			-- CATATAN (getar, 2026-12-30): mobil jauh yang disetir orang lain tidak ditebak (Off) saat kita jalan kaki, karena
			-- tombol sopirnya hanya ada di server. Mobil dekat selalu On, termasuk yang bisa kita naiki: kalau baru dinyalakan
			-- setelah kita duduk, mobil beku 0,3 detik lalu meloncat ke posisi sebenarnya.
			local before = predicted[chassis] or Enum.PredictionMode.Automatic
			local mode = Enum.PredictionMode.Automatic
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local range = if not seat then BOARD_RANGE elseif before == Enum.PredictionMode.On then FORGET_RANGE else PREDICT_RANGE
			if root and (chassis.Position - root.Position).Magnitude < range then
				mode = Enum.PredictionMode.On
			elseif not seat then
				local driverSeat = car:FindFirstChild("DriverSeat") :: VehicleSeat?
				if driverSeat and driverSeat.Occupant then
					mode = Enum.PredictionMode.Off
				end
			end
			-- Off pada mobil yang belum ditebak hanya memunculkan warning "is not predicted"; dicoba lagi di putaran berikutnya
			local idle = mode == Enum.PredictionMode.Off and RunService:GetPredictionStatus(chassis) == Enum.PredictionStatus.None
			if mode ~= before and not idle then
				predicted[chassis] = mode
				RunService:SetPredictionMode(chassis, mode)
			end
			-- Roda dan pengunci ditebak terpisah dari Chassis, dan statusnya bisa nyangkut setelah mobil menjauh. Mobil yang tidak
			-- disimulasikan di client (status None) tidak boleh punya bagian yang masih ditebak.
			local still = RunService:GetPredictionStatus(chassis) == Enum.PredictionStatus.None
			for _, name in DRIVEN_CONSTRAINTS do
				local constraint = chassis:FindFirstChild(name)
				if not constraint then
					continue
				end
				if still and RunService:GetPredictionStatus(constraint) ~= Enum.PredictionStatus.None then
					predicted[constraint] = Enum.PredictionMode.Off
					RunService:SetPredictionMode(constraint, Enum.PredictionMode.Off)
				elseif not still and predicted[constraint] == Enum.PredictionMode.Off then
					predicted[constraint] = nil
					RunService:SetPredictionMode(constraint, Enum.PredictionMode.Automatic)
				end
			end
		end
		for chassis in predicted do
			if not chassis.Parent then
				predicted[chassis] = nil
			end
		end
	end
end

function Vehicle.Start()
	if not RunService:IsServer() then
		RunService.PreSimulation:Connect(releaseRiders)
		task.spawn(predictNearby)
		return
	end
	setupGroups()
	CollectionService:GetInstanceAddedSignal(CHARACTER_TAG):Connect(onCharacterAdded)
	for _, character in CollectionService:GetTagged(CHARACTER_TAG) do
		onCharacterAdded(character)
	end
	RunService.Heartbeat:Connect(function()
		for _, car in CollectionService:GetTagged(TAG) do
			updateGhost(car)
		end
	end)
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
