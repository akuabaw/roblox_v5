--!strict
-- Menghaluskan gerak pemain sendiri dan semua mobil yang diprediksi di layar.
-- Simulasi berjalan tepat 60 langkah per detik, tetapi frame layar tidak selalu seirama: kadang satu frame berisi nol atau
-- dua langkah, jadi karakter dan kamera berhenti lalu meloncat. Di sini posisi yang digambar digeser sejauh selisih waktu itu.
-- Digeser tepat sebelum menggambar dan dikembalikan sebelum fisika, jadi simulasi dan server tidak pernah melihatnya.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local FOLLOW = 4 -- laju jam layar mengikuti jam simulasi, per detik; makin kecil makin halus
local MAX_SHIFT = 1 / 40 -- detik
local RESYNC = 0.1 -- detik; selisih sebesar ini berarti game sempat berhenti, jadi mulai dari awal
local MIN_DISTANCE = 0.002 -- studs

local player = Players.LocalPlayer
local clock = 0 -- waktu simulasi seandainya mengalir mulus

local parts: { BasePart } = {}
local original: { CFrame } = {}
local shifted = false

-- Daftar part disimpan, dan disusun ulang hanya saat isi modelnya berubah
local listed: { [Instance]: { BasePart } } = {}
local watching: { [Instance]: { RBXScriptConnection } } = {}

local function partsOf(model: Instance): { BasePart }
	local list = listed[model]
	if list then
		return list
	end
	list = {}
	for _, object in model:GetDescendants() do
		if object:IsA("BasePart") then
			table.insert(list, object)
		end
	end
	listed[model] = list
	if not watching[model] then
		local function changed(object: Instance)
			if object:IsA("BasePart") then
				listed[model] = nil
			end
		end
		watching[model] = {
			model.DescendantAdded:Connect(changed),
			model.DescendantRemoving:Connect(changed),
			model.Destroying:Connect(function()
				listed[model] = nil
				watching[model] = nil
			end),
		}
	end
	return list
end

-- Paling awal di frame, supaya kamera, senjata, dan efek memakai posisi yang sudah digeser
RunService:BindToRenderStep("SmoothMotion", Enum.RenderPriority.First.Value, function(deltaTime: number)
	local now = time()
	clock += deltaTime
	if math.abs(clock - now) > RESYNC then
		clock = now
	end
	clock += (now - clock) * (1 - math.exp(-FOLLOW * deltaTime))

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (character and humanoid and root) or shifted then
		return
	end
	local seat = humanoid.SeatPart
	local velocity = root.AssemblyLinearVelocity
	if not seat and humanoid.FloorMaterial ~= Enum.Material.Air then
		velocity *= Vector3.new(1, 0, 1) -- getaran kecil naik-turun di lantai tidak ikut dibesarkan
	end
	local ahead = math.clamp(clock - now, -MAX_SHIFT, MAX_SHIFT)

	table.clear(parts)
	table.clear(original)
	local target: { CFrame } = {}
	local function shiftModel(model: Instance, shift: Vector3)
		if shift.Magnitude < MIN_DISTANCE then
			return
		end
		for _, part in partsOf(model) do
			table.insert(parts, part)
			table.insert(original, part.CFrame)
			table.insert(target, part.CFrame + shift)
		end
	end
	if not seat then
		shiftModel(character, velocity * ahead)
	end
	-- Mobil lain juga, supaya mobil yang berdampingan tidak terlihat bergetar; beserta orang di dalamnya
	for _, car in CollectionService:GetTagged("Vehicle") do
		local chassis = car:FindFirstChild("Chassis") :: BasePart?
		if not chassis or RunService:GetPredictionStatus(chassis) == Enum.PredictionStatus.None then
			continue
		end
		local shift = chassis.AssemblyLinearVelocity * ahead
		shiftModel(car, shift)
		for _, name in { "DriverSeat", "PassengerSeat" } do
			local place = car:FindFirstChild(name) :: Seat?
			local occupant = place and place.Occupant
			if occupant and occupant.Parent then
				shiftModel(occupant.Parent, shift)
			end
		end
	end
	if #parts == 0 then
		return
	end
	workspace:BulkMoveTo(parts, target, Enum.BulkMoveMode.FireCFrameChanged)
	shifted = true
end)

-- Peristiwa pertama setelah frame digambar, sebelum animasi dan fisika
RunService.PreAnimation:Connect(function()
	if shifted then
		shifted = false
		workspace:BulkMoveTo(parts, original, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)
