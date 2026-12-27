-- Mobil Taktis: naik lewat prompt, W/S gas dan rem, A/D belok, Spasi turun.
-- Atur KecepatanMaks, KecepatanMundur, dan SudutBelok lewat atribut di model mobil.
local RunService = game:GetService("RunService")

local car = script.Parent
local chassis = car.Chassis
local seat = car.DriverSeat
local RADIUS = 1.2
local RODA = { "FL", "FR", "RL", "RR" }

local wheels, front = {}, {}
for _, id in RODA do
	wheels[id] = chassis["Roda" .. id]
end
for _, id in { "FL", "FR" } do
	local a = chassis["Susp" .. id]
	front[id] = { att = a, base = a.CFrame }
end

for _, s in { car.DriverSeat, car.PassengerSeat } do
	local prompt = s.Pintu.ProximityPrompt
	local rider
	prompt.Triggered:Connect(function(player)
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 and not s.Occupant then
			-- tempatkan dulu di kursi, supaya mobil tidak tertarik ke arah pemain
			player.Character:PivotTo(s.CFrame * CFrame.new(0, 1.6, 0))
			s:Sit(hum)
		end
	end)
	s:GetPropertyChangedSignal("Occupant"):Connect(function()
		prompt.Enabled = s.Occupant == nil
		if s.Occupant then
			rider = s.Occupant.Parent
		elseif rider then
			-- turun di samping pintu, bukan di dalam bodi
			local char = rider
			rider = nil
			task.wait()
			if char.Parent then
				local side = s.Position:Dot(chassis.CFrame.RightVector) > chassis.Position:Dot(chassis.CFrame.RightVector) and 1 or -1
				char:PivotTo(chassis.CFrame * CFrame.new(side * 5, 2, 0))
			end
		end
	end)
end

local steer = 0
RunService.Heartbeat:Connect(function(dt)
	local gas = seat.Occupant and seat.ThrottleFloat or 0
	local belok = seat.Occupant and seat.SteerFloat or 0
	local maju = chassis.AssemblyLinearVelocity:Dot(chassis.CFrame.LookVector)

	local target, torque = 0, 300 -- lepas gas: melambat pelan
	if not seat.Occupant then
		torque = 5000 -- parkir
	elseif gas > 0 then
		target, torque = car:GetAttribute("KecepatanMaks") * gas, 2900
	elseif gas < 0 then
		target = if maju > 3 then 0 else car:GetAttribute("KecepatanMundur") * gas
		torque = 4500
	end
	for _, c in wheels do
		c.MotorMaxTorque = torque
		c.AngularVelocity = -target / RADIUS
	end

	-- makin kencang makin kecil sudut beloknya
	local maks = math.rad(car:GetAttribute("SudutBelok")) / (1 + math.abs(maju) / 30)
	steer += (belok * maks - steer) * math.min(1, dt * 8)
	for _, f in front do
		f.att.CFrame = f.base * CFrame.Angles(-steer, 0, 0)
	end
end)
