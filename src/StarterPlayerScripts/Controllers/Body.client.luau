--!strict
-- Gerak badan semua pemain di atas klip animasi: dada menyusul pinggul, kepala menyeimbangkan, badan condong saat
-- kecepatan berubah, dan senjata tertinggal sedikit saat badan berputar. Hanya tampilan; arah peluru tidak berubah.
-- Dada membawa kedua lengan dan senjata sebagai satu kesatuan, jadi tangan kiri tetap menempel di senjata.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Combat = require(game:GetService("ReplicatedStorage").Simulation.Combat)

local FOLLOW = 18 -- laju dada menyusul; makin kecil makin lentur
local STEP_REST, STILL_REST = 2, 12 -- laju rata-rata posisi pinggul saat berjalan dan diam, supaya hanya ayunannya yang terbaca
local COUNTER_READY, COUNTER_AIM = 1.6, 1.35 -- 1 = dada lurus, lebih dari 1 = dada berlawanan arah dengan pinggul
local BOB = 14 -- derajat dada menunduk per stud pinggul naik
local LEAN, MAX_LEAN = 0.7, 5 -- derajat per stud/detik perubahan kecepatan
local TURN_LAG, MAX_TURN_LAG = 0.35, 6 -- bagian putaran badan yang tertinggal, dan batasnya dalam derajat
local BREATH, BREATH_TIME = 1.2, 3.5 -- derajat dan detik
local RAISE_KICK = 45 -- derajat/detik; senjata sedikit melewati pose aim lalu menetap
local RAISE_FREQUENCY, RAISE_DAMPING = 13, 0.5
local HEAD_LEVEL = 0.75 -- bagian gerak dada yang diimbangi kepala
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

local function newState(upper: Instance, head: Instance, root: BasePart, hips: CFrame): State?
	local waist = upper:FindFirstChild("Waist")
	local neck = head:FindFirstChild("Neck")
	local waistAttachment = waist and waist:IsA("AnimationConstraint") and waist.Attachment0
	local neckAttachment = neck and neck:IsA("AnimationConstraint") and neck.Attachment0
	if not (waistAttachment and neckAttachment) then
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
		local state = states[model] or newState(upper, head, root, hips)
		if not state then
			continue
		end
		states[model] = state

		local velocity = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
		local free = humanoid.SeatPart ~= nil or time() < (root:GetAttribute("RollEndsAt") or 0) or (root:GetAttribute("Health") or 0) <= 0
		local gun = slot == "Primary" or slot == "Secondary"
		local aiming = root:GetAttribute("Aiming") == true

		-- Ayunan pinggul dari klip langkah. Tanpa senjata dan saat lari cepat, klipnya sendiri sudah menggerakkan dada.
		local hipAngles = orientation(hips)
		local walking = velocity.Magnitude > 1
		local rest = blend(if walking then STEP_REST else STILL_REST)
		local swing = Vector3.new(0, wrap(hipAngles.Y - state.HipRest.Y), wrap(hipAngles.Z - state.HipRest.Z))
		state.HipRest += swing * rest
		local bob = hips.Y - state.HeightRest
		state.HeightRest += bob * rest
		swing = Vector3.new(0, math.clamp(swing.Y, -8, 8), math.clamp(swing.Z, -4, 4))
		state.GunWeight += ((if gun and walking and velocity.Magnitude < WALK_LIMIT then 1 else 0) - state.GunWeight) * blend(6)
		local target = (swing * -(if aiming then COUNTER_AIM else COUNTER_READY) - Vector3.new(math.clamp(bob, -0.2, 0.2) * BOB, 0, 0)) * state.GunWeight

		-- Condong ke arah kecepatan berubah: maju saat mulai jalan, ke samping saat ganti arah
		local change = root.CFrame:VectorToObjectSpace(velocity - state.Velocity) * LEAN
		state.Velocity = state.Velocity:Lerp(velocity, blend(7))
		target += Vector3.new(math.clamp(change.Z, -MAX_LEAN, MAX_LEAN), 0, math.clamp(-change.X, -MAX_LEAN, MAX_LEAN))

		-- Dada dan senjata tertinggal saat badan berputar
		local turned = wrap(root.Orientation.Y - state.Yaw)
		state.Yaw += turned * blend(10)
		target += Vector3.new(0, math.clamp(-turned * TURN_LAG, -MAX_TURN_LAG, MAX_TURN_LAG), 0)

		-- Napas; paling terlihat saat diam memegang senjata, karena posenya sendiri tidak bergerak
		target += Vector3.new(math.sin(time() / BREATH_TIME * 2 * math.pi) * BREATH * (if aiming then 0.5 else 1), 0, 0)

		if aiming ~= state.Aiming then
			state.Aiming = aiming
			state.RaiseSpeed += if aiming then RAISE_KICK else -RAISE_KICK
		end
		state.RaiseSpeed -= (state.Raise * RAISE_FREQUENCY * RAISE_FREQUENCY + state.RaiseSpeed * 2 * RAISE_DAMPING * RAISE_FREQUENCY) * deltaTime
		state.Raise += state.RaiseSpeed * deltaTime

		state.Offset = state.Offset:Lerp(if free then Vector3.zero else target, blend(FOLLOW))
		local offset = state.Offset + (if free then Vector3.zero else Vector3.new(state.Raise, 0, 0))
		local chest = rotation(offset)
		-- Dengan senjata, ayunan pinggul juga diimbangi supaya pandangan tetap lurus
		local level = rotation((offset + swing * state.GunWeight) * -HEAD_LEVEL)
		-- Sudut dihitung terhadap arah hadap badan, lalu diubah ke arah part tempat attachment menempel
		local hipRotation = hips.Rotation
		local chestRotation = root.CFrame:ToObjectSpace(upper.CFrame).Rotation
		state.Waist.CFrame = CFrame.new(state.WaistRest.Position) * hipRotation:Inverse() * chest * hipRotation * state.WaistRest.Rotation
		state.Neck.CFrame = CFrame.new(state.NeckRest.Position)
			* chestRotation:Inverse() * level * chestRotation * state.NeckRest.Rotation
	end
end)
