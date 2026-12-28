--!strict
-- Gerak badan semua pemain di atas klip animasi: dada menyusul pinggul, kepala menyeimbangkan, badan condong saat
-- kecepatan berubah, dan senjata tertinggal sedikit saat badan berputar. Hanya tampilan; arah peluru tidak berubah.
-- Dada membawa kedua lengan dan senjata sebagai satu kesatuan, jadi tangan kiri tetap menempel di senjata.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Combat = require(game:GetService("ReplicatedStorage").Simulation.Combat)
local Reload = require(game:GetService("ReplicatedStorage").Config.Reload)

local FOLLOW = 18 -- laju dada menyusul; makin kecil makin lentur
local STEP_REST, STILL_REST = 2, 12 -- laju rata-rata posisi pinggul saat berjalan dan diam, supaya hanya ayunannya yang terbaca
local COUNTER_READY, COUNTER_AIM = 0, 0 -- 1 = dada lurus, lebih dari 1 = dada berlawanan arah dengan pinggul
local BOB = 0 -- derajat dada menunduk per stud pinggul naik
local LEAN, MAX_LEAN = 0.85, 8 -- derajat per stud/detik perubahan kecepatan
local TURN_LAG, MAX_TURN_LAG = 0.5, 11 -- bagian putaran badan yang tertinggal, dan batasnya dalam derajat
local BREATH, BREATH_TIME = 0.3, 3.8 -- derajat dan detik
-- Bobot badan: dada, lengan, dan senjata digerakkan pegas, jadi lewat sedikit lalu menetap, bukan berhenti seketika
local INERTIA_FREQUENCY, INERTIA_DAMPING = 9, 0.7
local AIM_INERTIA = 0.3 -- bagian bobot yang tersisa saat aim, supaya bidikan tetap tenang
local BODY_LEAN, MAX_BODY_LEAN = 0.75, 9 -- seluruh badan miring dari telapak kaki saat mulai, berhenti, dan menikung
local SPRINT_LEAN = 0 -- derajat condong ke depan pada lari penuh
local SPRINT_SPEED = 24
local LAND_KICK, MAX_LAND_KICK = 1.8, 90 -- dada terhentak ke depan: derajat/detik per stud/detik jatuh
local SHIFT = 0.5 -- derajat berat badan berpindah pelan saat diam
local UNEVEN = 0 -- tiap langkah sedikit berbeda, supaya kiri-kanan tidak seperti cermin
local ARM_DRAG, GUN_DRAG = 0.9, 0.4 -- bagian bobot dada yang diteruskan ke lengan kosong dan ke senjata
local LOOK_YAW, LOOK_PITCH, LOOK_WEIGHT = 50, 20, 0.6 -- kepala pemain sendiri melirik ke arah kamera
local RAISE_KICK = 25 -- derajat/detik; senjata sedikit melewati pose aim lalu menetap
local RAISE_FREQUENCY, RAISE_DAMPING = 13, 0.85
local HEAD_LEVEL = 0.75 -- bagian gerak dada yang diimbangi kepala
-- Di mobil: dada dan kepala berputar ke arah bidikan, sisanya dikerjakan lengan (Controllers/Seated)
-- Ke kiri lebih jauh, karena lengan kanan yang memegang pistol harus menyilang dada
local SEAT_TWIST_RIGHT, SEAT_TWIST_LEFT = 0.45, 0.7
local PASSENGER_TWIST_RIGHT = 0.05 -- penumpang ke arah pengemudi: dada hampir tetap, supaya bahu kiri tidak masuk ke jalur pistol
local MAX_SEAT_TWIST_RIGHT, MAX_SEAT_TWIST_LEFT = 50, 70
local SEAT_HEAD = 85 -- derajat putaran kepala terjauh dari depan mobil
local WALK_LIMIT = 15 -- studs/detik; di atas ini lari cepat, yang sudah punya ayunan sendiri

type State = {
	Waist: Attachment,
	Neck: Attachment,
	WaistRest: CFrame,
	NeckRest: CFrame,
	HipRest: Vector3, -- pitch, yaw, roll rata-rata pinggul
	HeightRest: number,
	Velocity: Vector3,
	Yaw: number,
	Offset: Vector3, -- derajat pitch, yaw, roll dada
	GunWeight: number,
	Aiming: boolean,
	Raise: number,
	RaiseSpeed: number,
	Root: Attachment,
	RootRest: CFrame,
	Shoulders: { { Attachment: Attachment, Rest: CFrame, Side: number } },
	Inertia: Vector3, -- derajat pitch, yaw, roll
	InertiaSpeed: Vector3,
	Lean: Vector3,
	FallSpeed: number,
	Look: Vector3,
	Reload: number, -- tahap reload terakhir
	Seed: number,
}
local states: { [Instance]: State } = setmetatable({}, { __mode = "k" }) :: any

local function orientation(cframe: CFrame): Vector3
	local x, y, z = cframe:ToOrientation()
	return Vector3.new(math.deg(x), math.deg(y), math.deg(z))
end

local function wrap(degrees: number): number
	return (degrees + 180) % 360 - 180
end

local function rotation(degrees: Vector3): CFrame
	return CFrame.fromOrientation(math.rad(degrees.X), math.rad(degrees.Y), math.rad(degrees.Z))
end

local function jointAttachment(part: Instance?, name: string): Attachment?
	local joint = part and part:FindFirstChild(name)
	return if joint and joint:IsA("AnimationConstraint") then joint.Attachment0 else nil
end

local function newState(model: Instance, upper: Instance, head: Instance, root: BasePart, hips: CFrame): State?
	local waist = upper:FindFirstChild("Waist")
	local neck = head:FindFirstChild("Neck")
	local waistAttachment = waist and waist:IsA("AnimationConstraint") and waist.Attachment0
	local neckAttachment = neck and neck:IsA("AnimationConstraint") and neck.Attachment0
	local rootAttachment = jointAttachment(model:FindFirstChild("LowerTorso"), "Root")
	local left = jointAttachment(model:FindFirstChild("LeftUpperArm"), "LeftShoulder")
	local right = jointAttachment(model:FindFirstChild("RightUpperArm"), "RightShoulder")
	if not (waistAttachment and neckAttachment and rootAttachment and left and right) then
		return nil
	end
	return {
		Waist = waistAttachment,
		Neck = neckAttachment,
		WaistRest = waistAttachment.CFrame,
		NeckRest = neckAttachment.CFrame,
		HipRest = orientation(hips),
		HeightRest = hips.Y,
		Velocity = Vector3.zero,
		Yaw = root.Orientation.Y,
		Offset = Vector3.zero,
		GunWeight = 0,
		Aiming = false,
		Raise = 0,
		RaiseSpeed = 0,
		Root = rootAttachment,
		RootRest = rootAttachment.CFrame,
		Shoulders = {
			{ Attachment = left, Rest = left.CFrame, Side = -1 },
			{ Attachment = right, Rest = right.CFrame, Side = 1 },
		},
		Inertia = Vector3.zero,
		InertiaSpeed = Vector3.zero,
		Lean = Vector3.zero,
		FallSpeed = 0,
		Look = Vector3.zero,
		Reload = 0,
		Seed = math.random() * 1000,
	}
end

RunService.PreRender:Connect(function(deltaTime: number)
	deltaTime = math.min(deltaTime, 1 / 20) -- pegas tidak stabil pada langkah yang panjang
	local function blend(rate: number): number
		return 1 - math.exp(-rate * deltaTime)
	end
	for _, model in CollectionService:GetTagged(Combat.Tag) do
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		local lower = model:FindFirstChild("LowerTorso") :: BasePart?
		local upper = model:FindFirstChild("UpperTorso") :: BasePart?
		local head = model:FindFirstChild("Head")
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local slot = root and root:GetAttribute("Slot")
		if not (root and lower and upper and head and humanoid and slot) then
			continue
		end
		local hips = root.CFrame:ToObjectSpace(lower.CFrame)
		local state = states[model] or newState(model, upper, head, root, hips)
		if not state then
			continue
		end
		states[model] = state

		local velocity = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
		local seat = humanoid.SeatPart :: BasePart?
		local free = seat ~= nil or time() < (root:GetAttribute("RollEndsAt") or 0) or (root:GetAttribute("Health") or 0) <= 0
		local gun = slot == "Primary" or slot == "Secondary"
		local aiming = root:GetAttribute("Aiming") == true

		-- Ayunan pinggul dari klip langkah. Tanpa senjata dan saat lari cepat, klipnya sendiri sudah menggerakkan dada.
		-- Miring seluruh badan dilepas dulu, supaya hanya ayunan dari klipnya yang terbaca
		local hipAngles = orientation(rotation(state.Lean):Inverse() * hips)
		local walking = velocity.Magnitude > 1
		local rest = blend(if walking then STEP_REST else STILL_REST)
		local swing = Vector3.new(0, wrap(hipAngles.Y - state.HipRest.Y), wrap(hipAngles.Z - state.HipRest.Z))
		state.HipRest += swing * rest
		local bob = hips.Y - state.HeightRest
		state.HeightRest += bob * rest
		local uneven = 1 + math.noise(time() * 1.3, state.Seed) * 2 * UNEVEN
		swing = Vector3.new(0, math.clamp(swing.Y, -8, 8), math.clamp(swing.Z, -4, 4)) * uneven
		state.GunWeight += ((if gun and walking and velocity.Magnitude < WALK_LIMIT then 1 else 0) - state.GunWeight) * blend(6)
		local target = (swing * -(if aiming then COUNTER_AIM else COUNTER_READY) - Vector3.new(math.clamp(bob, -0.2, 0.2) * BOB, 0, 0)) * state.GunWeight

		-- Condong ke arah kecepatan berubah: maju saat mulai jalan, ke samping saat ganti arah
		local change = root.CFrame:VectorToObjectSpace(velocity - state.Velocity) * LEAN
		state.Velocity = state.Velocity:Lerp(velocity, blend(7))
		local push = Vector3.new(math.clamp(change.Z, -MAX_LEAN, MAX_LEAN), 0, math.clamp(-change.X, -MAX_LEAN, MAX_LEAN))
		local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
		local still = 1 - math.clamp(velocity.Magnitude / 4, 0, 1)
		local drift = Vector3.new(
			math.noise(time() * 0.23, state.Seed, 1),
			math.noise(time() * 0.19, state.Seed, 2) * 1.5,
			math.noise(time() * 0.27, state.Seed, 3)) * 2 * SHIFT * still * (if aiming then 0.3 else 1)

		-- Seluruh badan miring dari telapak kaki
		local bodyChange = change / LEAN * BODY_LEAN
		local leanTarget = Vector3.new(
			math.clamp(bodyChange.Z, -MAX_BODY_LEAN, MAX_BODY_LEAN)
				- SPRINT_LEAN * math.clamp((velocity.Magnitude - WALK_LIMIT) / (SPRINT_SPEED - WALK_LIMIT), 0, 1),
			0,
			math.clamp(-bodyChange.X, -MAX_BODY_LEAN, MAX_BODY_LEAN) + drift.Z * 0.5)
		if free or not grounded or humanoid:GetAttribute("Crouching") then
			leanTarget = Vector3.zero
		elseif aiming then
			leanTarget *= 0.5
		end
		state.Lean = state.Lean:Lerp(leanTarget, blend(9))

		-- Dada dan senjata tertinggal saat badan berputar
		local turned = wrap(root.Orientation.Y - state.Yaw)
		state.Yaw += turned * blend(10)
		push += Vector3.new(0, math.clamp(-turned * TURN_LAG, -MAX_TURN_LAG, MAX_TURN_LAG), 0)
		if aiming then
			push *= AIM_INERTIA
		end
		-- Mendarat: makin cepat jatuhnya, makin dalam dada terhentak
		if grounded then
			if state.FallSpeed > 12 then
				state.InertiaSpeed -= Vector3.new(math.min(state.FallSpeed * LAND_KICK, MAX_LAND_KICK), 0, 0)
			end
			state.FallSpeed = 0
		else
			state.FallSpeed = math.max(state.FallSpeed, -root.AssemblyLinearVelocity.Y)
		end
		state.InertiaSpeed += ((push - state.Inertia) * INERTIA_FREQUENCY * INERTIA_FREQUENCY
			- state.InertiaSpeed * 2 * INERTIA_DAMPING * INERTIA_FREQUENCY) * deltaTime
		state.Inertia += state.InertiaSpeed * deltaTime
		if free then
			state.Inertia, state.InertiaSpeed = Vector3.zero, Vector3.zero
		end
		target += drift

		-- Napas; paling terlihat saat diam memegang senjata, karena posenya sendiri tidak bergerak
		target += Vector3.new(math.sin(time() / BREATH_TIME * 2 * math.pi) * BREATH * (if aiming then 0.5 else 1), 0, 0)

		-- Reload: dada ikut menunduk dan condong ke kiri saat mengambil magazin, terhentak saat magazin masuk dan saat mengokang
		local stage, spec, empty = Reload.Of(root)
		local watching = 0 -- kepala melihat ke magazin
		if stage and spec and not free then
			local function window(from: number, to: number, fade: number): number
				return math.clamp((stage - from) / fade, 0, 1) * math.clamp((to - stage) / fade, 0, 1)
			end
			watching = window(0.04, if empty and not spec.Pistol then spec.RackTo + 0.04 else spec.Seat + 0.1, 0.1)
			local taking = window(spec.Drop, spec.Align, (spec.Take - spec.Drop))
			target += Vector3.new(-3 * watching - 2 * taking, 4 * watching, 4 * taking)
			if state.Reload < spec.Seat and stage >= spec.Seat then
				state.InertiaSpeed += Vector3.new(28, 0, -12)
			elseif empty and state.Reload < spec.Release and stage >= spec.Release then
				state.InertiaSpeed += Vector3.new(-14, if spec.Pistol then 0 else 26, 0)
			end
		end
		state.Reload = stage or 0

		if aiming ~= state.Aiming then
			state.Aiming = aiming
			state.RaiseSpeed += if aiming then RAISE_KICK else -RAISE_KICK
		end
		state.RaiseSpeed -= (state.Raise * RAISE_FREQUENCY * RAISE_FREQUENCY + state.RaiseSpeed * 2 * RAISE_DAMPING * RAISE_FREQUENCY) * deltaTime
		state.Raise += state.RaiseSpeed * deltaTime

		local seatLook: Vector3? = nil
		if seat then
			local yaw, pitch, raised = Combat.SeatAim(humanoid, root)
			local twist = if yaw > 0 then SEAT_TWIST_LEFT elseif seat.Name == "DriverSeat" then SEAT_TWIST_RIGHT else PASSENGER_TWIST_RIGHT
			target = if raised then Vector3.new(pitch * 0.2, math.clamp(yaw * twist, -MAX_SEAT_TWIST_RIGHT, MAX_SEAT_TWIST_LEFT), 0) else Vector3.zero
			-- Melihat ke belakang tidak mungkin; kepala kembali lurus, bukan tertahan di batas putaran
			local share = if raised then 1 else LOOK_WEIGHT * (1 - math.clamp((math.abs(yaw) - 90) / 40, 0, 1))
			seatLook = Vector3.new(math.clamp(pitch, -30, 30), math.clamp(yaw, -SEAT_HEAD, SEAT_HEAD), 0) * share - target * (1 - HEAD_LEVEL)
		end
		state.Offset = state.Offset:Lerp(if seat then target elseif free then Vector3.zero else target, blend(if seat then 9 else FOLLOW))
		local offset = state.Offset + (if free then Vector3.zero else Vector3.new(state.Raise, 0, 0) + state.Inertia)
		local chest = rotation(offset)
		-- Dengan senjata, ayunan pinggul juga diimbangi supaya pandangan tetap lurus
		local level = rotation((offset + swing * state.GunWeight + state.Lean) * -HEAD_LEVEL)
		-- Hanya pemain sendiri: arah kamera pemain lain tidak dikirim ke client ini
		local lookTarget = Vector3.zero
		if model == (Players.LocalPlayer :: Player).Character and not (free or aiming) then
			local view = orientation(root.CFrame:ToObjectSpace(workspace.CurrentCamera.CFrame))
			-- Kamera di depan wajah: kepala kembali lurus, bukan tertahan di batas putaran
			local fade = 1 - math.clamp((math.abs(view.Y) - 90) / 40, 0, 1)
			lookTarget = Vector3.new(
				math.clamp(view.X, -LOOK_PITCH, LOOK_PITCH),
				math.clamp(view.Y, -LOOK_YAW, LOOK_YAW), 0) * LOOK_WEIGHT * fade * (if gun then 0.4 else 1)
		end
		lookTarget = seatLook or lookTarget:Lerp(Vector3.new(-24, 14, 5), watching * 0.85)
		state.Look = state.Look:Lerp(lookTarget, blend(if watching > 0 then 9 else 6))
		level = rotation(state.Look) * level
		-- Sudut dihitung terhadap arah hadap badan, lalu diubah ke arah part tempat attachment menempel
		local hipRotation = hips.Rotation
		local chestRotation = root.CFrame:ToObjectSpace(upper.CFrame).Rotation
		state.Waist.CFrame = CFrame.new(state.WaistRest.Position) * hipRotation:Inverse() * chest * hipRotation * state.WaistRest.Rotation
		state.Neck.CFrame = CFrame.new(state.NeckRest.Position)
			* chestRotation:Inverse() * level * chestRotation * state.NeckRest.Rotation

		-- Titik putar di telapak kaki, supaya kaki tidak bergeser
		local feet = CFrame.new(0, -(humanoid.HipHeight + root.Size.Y / 2), 0)
		state.Root.CFrame = feet * rotation(state.Lean) * feet:Inverse() * state.RootRest

		-- Lengan tertinggal dari dada. Dengan senjata cukup lengan kanan: tangan kiri mengikuti lewat IK
		local twoHanded = gun and not humanoid:GetAttribute("OneHanded")
		for _, shoulder in state.Shoulders do
			local drag = Vector3.zero
			if free or aiming then
				drag = Vector3.zero
			elseif twoHanded then
				if shoulder.Side == 1 then
					drag = -state.Inertia * GUN_DRAG + Vector3.new(drift.Y, drift.X, 0) * 0.5
				end
			else
				drag = -state.Inertia * ARM_DRAG + Vector3.new(drift.X * shoulder.Side, 0, 0)
			end
			shoulder.Attachment.CFrame = CFrame.new(shoulder.Rest.Position) * rotation(drag) * shoulder.Rest.Rotation
		end
	end
end)
