-- Mobil Sedan (empat pintu, empat kursi): naik lewat prompt, W/S gas dan rem, A/D belok, Spasi turun.
-- F di dekat pintu: buka atau tutup. Pintu juga membuka sendiri saat naik dan turun.
-- Atur KecepatanMaks, KecepatanMundur, dan SudutBelok lewat atribut di model mobil.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local car = script.Parent
local chassis = car.Chassis
local seat = car.DriverSeat
local SKALA = car:GetScale() -- mobil boleh diperbesar dengan ScaleTo, script ini ikut menyesuaikan
local RADIUS = 1.2 * SKALA
local RODA = { "FL", "FR", "RL", "RR" }

local wheels, front = {}, {}
for _, id in RODA do
	wheels[id] = chassis["Roda" .. id]
end
for _, id in { "FL", "FR" } do
	local a = chassis["Susp" .. id]
	front[id] = { att = a, base = a.CFrame }
end

local BUKA = math.rad(62)
local GERAK = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local pintu = {}
for sisi, arah in { FR = 1, FL = -1, RR = 1, RL = -1 } do
	local engsel = car["Engsel" .. sisi]
	local motor = engsel.Pintu
	local tombol = engsel.Gagang.BukaTutup
	local tertutup = motor.C0
	local d = { terbuka = false }
	function d.set(buka: boolean)
		if d.terbuka == buka then
			return
		end
		d.terbuka = buka
		tombol.ActionText = if buka then "Tutup pintu" else "Buka pintu"
		TweenService:Create(motor, GERAK, { C0 = tertutup * CFrame.Angles(0, if buka then arah * BUKA else 0, 0) }):Play()
	end
	tombol.Triggered:Connect(function()
		d.set(not d.terbuka)
	end)
	pintu[sisi] = d
end

-- Selama duduk telapak kaki ditahan di lantai mobil; tanpa ini kaki menembus kolong
-- Batas sendi avatar menahan paha, jadi dilepas selama duduk. Hasilnya fungsi untuk mengembalikan semuanya.
local function tahanKaki(s: Instance, char: Model): () -> ()
	local daftar: { IKControl } = {}
	local batas: { any } = {}
	local hum = char:FindFirstChildOfClass("Humanoid")
	for sisi, nama in { L = "Left", R = "Right" } do
		local paha, telapak = char:FindFirstChild(nama .. "UpperLeg"), char:FindFirstChild(nama .. "Foot")
		if hum and paha and telapak then
			local ik = Instance.new("IKControl")
			ik.Name = "KakiMobil" .. sisi
			ik.Type = Enum.IKControlType.Position
			ik.ChainRoot = paha
			ik.EndEffector = telapak
			ik.Target = s["Kaki" .. sisi]
			ik.Pole = s["Lutut" .. sisi] -- lutut menekuk ke atas
			ik.SmoothTime = 0
			ik.Parent = hum
			table.insert(daftar, ik)
			for _, bagian in { "UpperLeg", "LowerLeg", "Foot" } do
				local part = char:FindFirstChild(nama .. bagian)
				for _, c in if part then part:GetChildren() else {} do
					if (c:IsA("BallSocketConstraint") or c:IsA("HingeConstraint")) and c.LimitsEnabled then
						c.LimitsEnabled = false
						table.insert(batas, c)
					end
				end
			end
		end
	end
	return function()
		for _, ik in daftar do
			ik:Destroy()
		end
		for _, c in batas do
			c.LimitsEnabled = true
		end
	end
end

for s, d in {
	[car.DriverSeat] = pintu.FR,
	[car.PassengerSeat] = pintu.FL,
	[car.RearSeatR] = pintu.RR,
	[car.RearSeatL] = pintu.RL,
} do
	local prompt = s.Pintu.ProximityPrompt
	local rider
	local lepasKaki: (() -> ())?
	local sibuk = false
	prompt.Triggered:Connect(function(player)
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 and not s.Occupant and not sibuk then
			sibuk = true
			if not d.terbuka then
				d.set(true)
				task.wait(0.4)
			end
			sibuk = false
			if s.Occupant or not hum.Parent or hum.Health <= 0 then
				return
			end
			-- tempatkan dulu di kursi, supaya mobil tidak tertarik ke arah pemain
			player.Character:PivotTo(s.CFrame * CFrame.new(0, 1.6, 0))
			s:Sit(hum)
			task.delay(0.35, d.set, false)
		end
	end)
	s:GetPropertyChangedSignal("Occupant"):Connect(function()
		prompt.Enabled = s.Occupant == nil
		if lepasKaki then
			lepasKaki()
			lepasKaki = nil
		end
		if s.Occupant then
			rider = s.Occupant.Parent
			lepasKaki = tahanKaki(s, rider)
		elseif rider then
			-- turun di samping pintu, bukan di dalam bodi
			local char = rider
			rider = nil
			d.set(true)
			task.delay(1.2, d.set, false)
			task.wait()
			if char.Parent then
				local side = s.Position:Dot(chassis.CFrame.RightVector) > chassis.Position:Dot(chassis.CFrame.RightVector) and 1 or -1
				char:PivotTo(chassis.CFrame * CFrame.new(side * 4.4 * SKALA, 2, s:GetAttribute("TurunZ") * SKALA))
			end
		end
	end)
end

-- Gas dan belok dibaca dari tombol gerak sopir; VehicleSeat tidak selalu mengisi ThrottleFloat dan SteerFloat
local function bacaSopir(): (number, number)
	local hum = seat.Occupant
	if not hum then
		return 0, 0
	end
	local player = Players:GetPlayerFromCharacter(hum.Parent)
	local contexts = player and player:FindFirstChild("InputContexts")
	local aksi = contexts and contexts:FindFirstChild("MoveAction", true)
	local arah = if aksi then aksi:GetState() else Vector2.zero
	local besar = math.max(math.abs(arah.X), math.abs(arah.Y))
	if besar < 0.1 then
		return seat.ThrottleFloat, seat.SteerFloat
	end
	arah *= math.min(1, arah.Magnitude) / besar -- W+D tetap gas penuh
	return arah.Y, arah.X
end

local steer = 0
RunService.Heartbeat:Connect(function(dt)
	local gas, belok = bacaSopir()
	local maju = chassis.AssemblyLinearVelocity:Dot(chassis.CFrame.LookVector)

	if math.abs(maju) > 8 then -- pintu tidak dibiarkan terbuka saat jalan
		for _, d in pintu do
			d.set(false)
		end
	end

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
		c.MotorMaxTorque = torque * SKALA
		c.AngularVelocity = -target / RADIUS
	end

	-- makin kencang makin kecil sudut beloknya
	local maks = math.rad(car:GetAttribute("SudutBelok")) / (1 + math.abs(maju) / 30)
	steer += (belok * maks - steer) * math.min(1, dt * 8)
	for _, f in front do
		f.att.CFrame = f.base * CFrame.Angles(-steer, 0, 0)
	end
end)
