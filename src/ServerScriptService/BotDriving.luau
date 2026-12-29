--!strict
-- Bot dan mobil: memilih kursi, naik, menyetir, dan turun. Dipakai ServerScriptService/Bots.
-- Bot naik lewat tombol EnterAction seperti pemain, dan menyetir lewat attribute Drive di karakternya (dibaca Simulation/Vehicle),
-- jadi aturan naik, kecepatan, dan tabrakannya sama dengan pemain.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config.Bots)
local Vehicles = require(ReplicatedStorage.Config.Vehicles)
local Combat = require(ReplicatedStorage.Simulation.Combat)
local Vehicle = require(ReplicatedStorage.Simulation.Vehicle)
local Nav = require(ServerScriptService.Nav)

local FLAT = Vector3.new(1, 0, 1)
local NODE = 6 -- studs antar titik jalur mobil (Nav)
local BRAKING = 35 -- studs/detik² yang diandaikan saat menghitung kapan mulai mengerem
local PRESS_GAP = 1.5 -- detik antar tekan tombol naik; pintunya perlu waktu membuka
local JAM_TIME, REVERSE_TIME = 1, 1.4 -- detik tidak bergerak sebelum mundur, dan lama mundurnya
local IDLE_TIME = 5 -- detik; penumpang turun kalau mobilnya diam selama ini di fase tempur
local MAX_JAMS = 3 -- macet sebanyak ini berturut-turut: tinggalkan mobil

local Driving = {}

local function chassisOf(car: Instance): BasePart
	return car:FindFirstChild("Chassis") :: BasePart
end

local function healthShare(car: Instance): number
	return (chassisOf(car):GetAttribute("Health") or 0) / Vehicles.Types[car:GetAttribute("VehicleType") :: string].MaxHealth
end

local function usable(car: Instance): boolean
	local chassis = chassisOf(car)
	if not chassis or not chassis:GetAttribute("Health") or healthShare(car) < Config.LeaveBelow or chassis.CFrame.UpVector.Y < 0.5 then
		return false
	end
	local popped = 0
	for _, wheel in { "WheelFL", "WheelFR", "WheelRL", "WheelRR" } do
		popped += if chassis:GetAttribute(wheel) == 0 then 1 else 0
	end
	return popped < 2
end

-- Sudah diduduki, atau sedang dituju bot lain
local function taken(bot: any, seat: Seat): boolean
	if seat.Occupant then
		return true
	end
	for _, other in Combat.Bots do
		if other ~= bot and other.Character and other.Ride and other.Ride.Seat == seat then
			return true
		end
	end
	return false
end

-- Memilih kursi: menumpang dulu, baru membawa mobil sendiri. Satu mobil disisakan untuk tiap pemain asli yang masih di dekatnya.
function Driving.Claim(bot: any, now: number): boolean
	if now < bot.NoRideUntil then
		return false
	end
	local position = bot.Root.Position
	local passenger, driver, near, free = nil, nil, Config.CarRange, 0
	local driverNear = Config.CarRange
	for _, car in CollectionService:GetTagged(Vehicle.Tag) do
		local chassis = chassisOf(car)
		if not Vehicle.CanUse(car, bot) or not usable(car) or chassis.AssemblyLinearVelocity.Magnitude > 3 then
			continue
		end
		local distance = (chassis.Position - position).Magnitude
		local wheel, side = car:FindFirstChild("DriverSeat") :: Seat, car:FindFirstChild("PassengerSeat") :: Seat
		if not taken(bot, wheel) then
			free += if distance < Config.CarRange then 1 else 0
			if distance < driverNear then
				driver, driverNear = { Car = car, Seat = wheel }, distance
			end
		elseif not taken(bot, side) and distance < near then
			passenger, near = { Car = car, Seat = side }, distance
		end
	end
	local waiting = 0
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if player.Team == bot.Team and root and (root:GetAttribute("Health") or 0) > 0 and not Combat.CarOf(character :: Model)
			and (root.Position - position).Magnitude < Config.CarRange then
			waiting += 1
		end
	end
	local ride: any = passenger or (if free > waiting then driver else nil)
	if not ride then
		return false
	end
	ride.Until = now + 12
	bot.Ride = ride
	bot.Path, bot.Goal = nil, nil
	return true
end

function Driving.GiveUp(bot: any, now: number, wait: number)
	bot.Ride, bot.Road = nil, nil
	bot.Path, bot.Goal = nil, nil
	bot.NoRideUntil = now + wait
end

-- Mobil adalah halangan yang tidak ada di peta: tiga titik sepanjang badannya
function Driving.Obstacles(except: Instance?): { Vector3 }
	local list = {}
	for _, car in CollectionService:GetTagged(Vehicle.Tag) do
		local chassis = chassisOf(car)
		if car ~= except and chassis and chassis.AssemblyLinearVelocity.Magnitude < 5 then
			for offset = -4, 4, 4 do
				table.insert(list, chassis.CFrame * Vector3.new(0, 0, offset))
			end
		end
	end
	return list
end

local function press(bot: any, now: number)
	if now > bot.PressAt + PRESS_GAP then
		bot.PressAt = now
		bot.Buttons.EnterAction = true
	end
end

-- Berjalan ke pintu mobil yang dipilih
function Driving.Approach(bot: any, now: number)
	local ride = bot.Ride
	bot.Buttons.EnterAction = false
	if now > ride.Until or not ride.Car.Parent or not usable(ride.Car) or taken(bot, ride.Seat) then
		Driving.GiveUp(bot, now, if now > ride.Until then 15 else 0)
		return
	end
	local door = Vehicle.DoorPosition(ride.Car, ride.Seat)
	local distance = ((door - bot.Root.Position) * FLAT).Magnitude
	if distance < 3.5 then
		press(bot, now)
	end
	if distance < 9 then
		bot.Path, bot.Direct = nil, door
	elseif not bot.Path then
		bot.Direct = nil
		bot.Path, bot.PathIndex = Nav.Path(bot.Root.Position, door, Driving.Obstacles()), 1
		if not bot.Path then
			bot.Direct = door
		end
	end
end

-- Jalur mobil ke tujuan di dalam lingkaran zona
local function route(bot: any, chassis: BasePart, goal: Vector3)
	local avoid = Driving.Obstacles(bot.Ride.Car)
	if bot.JamAt then
		table.insert(avoid, bot.JamAt)
	end
	for _, model in CollectionService:GetTagged(Combat.Tag) do -- rekan yang berdiri di jalan
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and Combat.TeamOf(model) == bot.Team.Name and not Combat.CarOf(model :: Model) then
			table.insert(avoid, root.Position)
		end
	end
	bot.Road, bot.RoadIndex, bot.RoadGoal = Nav.Path(chassis.Position, goal, avoid, true), 1, goal
end

-- Yang ada di depan mobil dan tidak ada di peta: mobil lain, dan rekan yang berjalan kaki
local function lookAhead(bot: any, now: number, car: Instance, chassis: BasePart, speed: number)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local seen: { Instance } = {}
	for _, other in CollectionService:GetTagged(Vehicle.Tag) do
		if other ~= car then
			table.insert(seen, other)
		end
	end
	for _, model in CollectionService:GetTagged(Combat.Tag) do
		if Combat.TeamOf(model) == bot.Team.Name and Combat.CarOf(model :: Model) ~= car then
			table.insert(seen, model)
		end
	end
	params.FilterDescendantsInstances = seen
	local hit = workspace:Blockcast(chassis.CFrame, Vector3.new(7, 3, 2), chassis.CFrame.LookVector * math.clamp(speed, 20, 60), params)
	bot.Ahead = if hit then hit.Distance - 7 else nil -- 7 = jarak dari tengah mobil ke bumper
	if hit and hit.Instance.AssemblyLinearVelocity.Magnitude < 5 and now > bot.RerouteAt then
		bot.Reroute, bot.RerouteAt = true, now + 2 -- mobil yang ditinggalkan atau rekan yang diam: jalurnya memutar sebelum menabrak
	end
end

-- Keputusan selama duduk di mobil. target = musuh yang terlihat; pickGoal memilih tujuan di zona
function Driving.Think(bot: any, now: number, target: BasePart?, outside: boolean, pickGoal: () -> Vector3?)
	local seat = bot.Humanoid.SeatPart :: Seat
	local car = seat.Parent :: Instance
	local chassis = chassisOf(car)
	local driving = seat.Name == "DriverSeat"
	bot.Buttons.EnterAction = false
	if not bot.Ride or bot.Ride.Seat ~= seat then
		bot.Ride = { Car = car, Seat = seat }
	end
	if not bot.BoardedAt then
		bot.BoardedAt, bot.Leaving, bot.Reroute, bot.Road, bot.Ahead = now, false, false, nil, nil
		bot.Jams, bot.JamAt, bot.JamFrom, bot.JamSince = 0, nil, nil, now
		bot.StoppedAt = now
		bot.ReverseUntil, bot.RerouteAt, bot.Wheel = 0, 0, 0
	end
	local fighting = workspace:GetAttribute("RoundState") == "Combat"
	local speed = chassis.AssemblyLinearVelocity.Magnitude

	if not usable(car) then
		bot.Leaving = true
	elseif not driving then
		-- Penumpang ikut sampai pengemudinya turun, atau mobilnya ditinggal diam
		if not fighting or speed > 3 then
			bot.StoppedAt = now
		end
		local alone = (car:FindFirstChild("DriverSeat") :: Seat).Occupant == nil
		bot.Leaving = now > bot.StoppedAt + (if alone or target then 1 else IDLE_TIME)
	elseif fighting then
		if target and not outside and (target.Position - chassis.Position).Magnitude < Config.DismountRange then
			bot.Leaving = true
		end
		if not bot.Road and not bot.Leaving then
			local side = car:FindFirstChild("PassengerSeat") :: Seat
			local expecting = not side.Occupant and taken(bot, side) and now < bot.BoardedAt + Config.WaitForPassenger
			if not expecting then
				local goal = pickGoal()
				if goal then
					route(bot, chassis, goal)
				end
				bot.Leaving = bot.Road == nil -- tidak ada jalan mobil ke sana: jalan kaki
			end
		end
		lookAhead(bot, now, car, chassis, speed)
	end
	if bot.Leaving and (speed < 10 or not usable(car)) then
		press(bot, now)
	end
end

-- Dipanggil saat bot tidak lagi duduk
function Driving.Left(bot: any, now: number)
	bot.BoardedAt, bot.Leaving = nil, false
	bot.Buttons.EnterAction = false
	bot.Character:SetAttribute("Drive", nil)
	Driving.GiveUp(bot, now, 8)
end

-- Laju yang masih aman menurut tikungan dan ujung jalur di depan
local function safeSpeed(bot: any, grip: number): number
	local road, best = bot.Road, Config.DriveSpeed
	for i = bot.RoadIndex + 1, math.min(#road, bot.RoadIndex + 10) do
		local limit = 0
		if i < #road then
			local a, b = (road[i] - road[i - 1]) * FLAT, (road[i + 1] - road[i]) * FLAT
			local bend = if a.Magnitude > 0.1 and b.Magnitude > 0.1 then a:Angle(b) / NODE else 0
			limit = math.sqrt(grip * Config.CornerGrip / math.max(bend, 0.001))
		end
		best = math.min(best, math.sqrt(limit * limit + 2 * BRAKING * NODE * (i - bot.RoadIndex - 1)))
	end
	return best
end

-- Setir dan gas, tiap langkah simulasi. X = belok (positif ke kanan), Y = gas atau rem
local function control(bot: any, now: number, chassis: BasePart, config: Vehicles.Vehicle): Vector2
	local frame = chassis.CFrame
	local velocity = chassis.AssemblyLinearVelocity
	local speed = velocity:Dot(frame.LookVector)
	local stop = Vector2.new(0, if math.abs(speed) > 2 then -math.sign(speed) else 0)
	local road = bot.Road
	if not road or bot.Leaving then
		return stop
	end
	if now < bot.ReverseUntil then
		return Vector2.new(-bot.Wheel, -1) -- mundur sambil berbelok ke arah sebaliknya, jadi moncongnya mengarah ke jalur
	end

	local position = chassis.Position
	local function distanceTo(index: number): number
		return ((road[index] - position) * FLAT).Magnitude
	end
	-- Titik jalur yang terdekat, hanya maju
	for i = bot.RoadIndex + 1, math.min(#road, bot.RoadIndex + 5) do
		if distanceTo(i) <= distanceTo(bot.RoadIndex) then
			bot.RoadIndex = i
		end
	end
	if bot.RoadIndex >= #road - 1 then
		bot.Leaving = true -- sampai
		return stop
	end
	local reach, index = math.clamp(6 + speed * 0.35, 9, 26), bot.RoadIndex + 1
	while index < #road and distanceTo(index) < reach do
		index += 1
	end
	local offset = frame:PointToObjectSpace(road[index])
	local angle = math.atan2(offset.X, -offset.Z)
	local wheelBase = 2 * math.abs((chassis:FindFirstChild("SuspFL") :: Attachment).Position.Z)
	local widest = math.min(math.rad(Vehicles.SteerAngle), math.atan(config.Grip * wheelBase / math.max(speed * speed, 1)))
	local wheel = math.clamp(math.atan(2 * wheelBase * math.sin(angle) / math.max(Vector2.new(offset.X, offset.Z).Magnitude, 1)) / widest, -1, 1)
	if math.abs(angle) > math.pi / 2 then
		wheel = math.sign(angle)
	end
	bot.Wheel = wheel

	local wanted = safeSpeed(bot, config.Grip)
	if math.abs(angle) > math.rad(45) then
		wanted = math.min(wanted, 16) -- berputar arah
	end
	if bot.Ahead then
		wanted = math.min(wanted, math.sqrt(2 * BRAKING * math.max(0, bot.Ahead - 4)))
	end
	wanted = math.max(wanted, 8) -- halangan yang tidak pergi akhirnya disentuh pelan, lalu dianggap macet

	if speed > 4 or bot.JamFrom == nil then
		bot.JamSince = now
		if bot.JamFrom == nil or (position - bot.JamFrom).Magnitude > 40 then
			bot.JamFrom, bot.Jams = position, 0
		end
	elseif now > bot.JamSince + JAM_TIME then
		bot.Jams += 1
		bot.JamSince, bot.JamFrom = now + REVERSE_TIME, position
		bot.ReverseUntil = now + REVERSE_TIME
		if bot.Jams >= MAX_JAMS then
			bot.Leaving = true
		else
			bot.JamAt = position + frame.LookVector * 10
			bot.Reroute = true
		end
	end
	return Vector2.new(wheel, if speed > wanted + 5 then -1 elseif speed > wanted then 0 else math.clamp((wanted - speed) / 8, 0.3, 1))
end

function Driving.Step(bot: any, now: number)
	local seat = bot.Humanoid.SeatPart :: Seat
	local chassis = chassisOf(seat.Parent :: Instance)
	local input = Vector2.zero
	if seat.Name == "DriverSeat" and chassis and bot.BoardedAt and workspace:GetAttribute("RoundState") == "Combat" then
		input = control(bot, now, chassis, Vehicles.Types[(seat.Parent :: Instance):GetAttribute("VehicleType") :: string])
	end
	-- Dibulatkan, supaya attribute-nya tidak dikirim tiap langkah
	input = Vector2.new(math.round(input.X * 10) / 10, math.round(input.Y * 5) / 5)
	if bot.Character:GetAttribute("Drive") ~= input then
		bot.Character:SetAttribute("Drive", input)
	end
end

-- Setelah macet atau ada mobil diam di depan: jalur baru yang memutarinya. Dipanggil di luar simulasi
function Driving.Reroute(bot: any)
	if bot.Reroute and bot.Humanoid.SeatPart and bot.RoadGoal then
		bot.Reroute = false
		route(bot, chassisOf(bot.Humanoid.SeatPart.Parent), bot.RoadGoal)
	end
end

return Driving
