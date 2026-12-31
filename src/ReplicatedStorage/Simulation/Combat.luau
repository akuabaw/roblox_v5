--!strict
-- Tembak, recoil, reload, pisau, ganti senjata, HP, vest, dan heal.
-- Semua state ada di attribute HumanoidRootPart supaya ikut di-rollback. Hit dan damage hanya dihitung server.
-- Di dalam SimulatePlayer: jangan yield, jangan math.random/os.clock, jangan tulis Humanoid.Health.

local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Animations = require(ReplicatedStorage.Config.Animations)
local Avatar = require(ReplicatedStorage.Config.Avatar)
local Melee = require(ReplicatedStorage.Config.Melee)
local Rules = require(ReplicatedStorage.Config.Rules)
local Vehicles = require(ReplicatedStorage.Config.Vehicles)
local Weapons = require(ReplicatedStorage.Config.Weapons)
local Vehicle = require(script.Parent.Vehicle)

local TAG = "Damageable" -- semua model yang bisa kena tembak: karakter dan dummy
local EYE = Vector3.new(0, 1.5, 0)
local SHOULDER = Vector3.new(0.8, 1.5, 0) -- titik keluar peluru, sama untuk semua senjata dan avatar. Lebih ke kanan = bisa menembak dari sudut tanpa badan terlihat
local ROLL = Rules.Player.Roll

-- Sudut arah gulingan terhadap arah hadap untuk tiap klip
-- Badan tetap menghadap bidikan; tiap arah punya klip sendiri supaya tidak perlu menoleh ke kiri atau kanan
local ROLL_ANGLES = {
	RollForward = 0, RollForwardLeft = math.pi / 4, RollLeft = math.pi / 2, RollBackLeft = math.pi * 3 / 4,
	RollBack = math.pi, RollBackRight = -math.pi * 3 / 4, RollRight = -math.pi / 2, RollForwardRight = -math.pi / 4,
}
local HOLD_POSES = {
	"PrimaryReady", "PrimaryAim", "PrimaryReadyStand", "PrimaryAimStand",
	"SecondaryReady", "SecondaryAim", "SecondaryReadyStand", "SecondaryAimStand",
	"MeleeReady", "MeleeReadyStand", "PrimaryCarry", "SecondaryCarry", "SprintHold", "SprintHoldLong",
	"PrimaryWalk", "SecondaryWalk", "MeleeWalk", -- badan atas ikut melangkah; juga saat reload sambil lari
}
local STEPS = {
	"StepForward", "StepAim", "StepBack", "StepLeft", "StepRight",
	"CrouchForward", "CrouchBack", "CrouchLeft", "CrouchRight", "CrouchIdle",
	"StepTurn",
}
local STOPS = { "StopLeft", "StopRight", "StopGun" }
local STARTS = { "Start", "StartGun" } -- langkah pertama dari diam
local START_FADE = 0.22
local START_RATE = 0.8 -- laju klip langkah pertama
-- Gerak dasar seluruh badan, di atas script Animate bawaan (prioritas Core) yang memilih klip dari kecepatan mentah dan
-- bolak-balik saat badan menyentuh tembok, trotoar, atau tanjakan
local BASES = { "Idle", "Walk", "Jump", "JumpLeft", "JumpRight", "Fall" }
local LEAPS = { "Jump", "JumpLeft", "JumpRight" }
-- Lompat sambil bergerak melanjutkan langkah: fase siklus Walk saat kaki itu menapak di depan
local LEAP_CONTACT = { JumpLeft = 0.5, JumpRight = 0 }
local LEAP_AIR_TIME = 0.43 -- detik di udara untuk JumpHeight 4,5
local LANDS = { "Land", "LandLeft", "LandRight" }
local BASE_FADE = 0.2
local WALK_CLIP_SPEED = 12 -- studs/detik asli klip Walk
local TIRED_JUMP_LOCK = 0.3 -- detik, lama lompatan TiredJumpHeight; FloorMaterial masih terisi di udara, jadi tombol yang ditahan bisa memicu lompatan kedua
local GROUND_GRACE = 0.14 -- detik lepas dari lantai yang masih dianggap menapak, misalnya turun trotoar
local WALL_REACH = 1.9 -- studs dari tengah badan ke tembok yang menahan langkah
local KICKS = { "PrimaryKick", "PrimaryKickStand", "SecondaryKick", "SecondaryKickStand" }
local HOLD_FADE = 0.25 -- detik berganti pose pegang, misalnya mengangkat senjata untuk aim
local FIRE_FADE = 0.15 -- lebih cepat saat menembak, supaya laras sudah terangkat di peluru pertama
local AIM_FOLLOW = 30 -- laju senjata menyusul bidikan naik-turun; makin kecil makin lembut
local AIM_RESPONSIVENESS, TURN_RESPONSIVENESS = 45, 200 -- laju badan berputar: saat aim menyusul dengan lembut
local AIM_CLIP_PITCH = 80 -- klip aim berisi pose dari bidikan -80 sampai +80 derajat, jadi waktunya dipilih, bukan diputar
local CARRY_WEIGHT = 0.9 -- lari dua tangan: ayunan kiri-kanan ada di klipnya sendiri, sisanya ayunan lari
local SPRINT_HOLD_WEIGHT = 0.75 -- lari satu tangan: sisanya diisi animasi lari Roblox, jadi tangan kanan hanya terayun sedikit
local MOVE_HOLD_WEIGHT = 0.85 -- pisau dan di udara: sisanya ayunan langkah. Berjalan dengan senjata api memakai 1 supaya tidak goyang
local LEFT_GRIP_OFFSET = CFrame.new(0, -0.2, 0) -- telapak menyangga pistol dari bawah
-- Laras panjang: telapak menghadap ke atas menyangga laras, pergelangan ke kiri-belakang
local LEFT_BARREL_OFFSET = CFrame.fromOrientation(0, math.rad(35), 0) * CFrame.Angles(0, 0, math.rad(85)) * CFrame.new(-0.1, 0.12, 0)
local KICK_TIME = 0.14 -- detik lengan, bahu, dan badan kembali setelah tiap peluru
local KICK_PITCH = 2 -- pengali RecoilVertical untuk sentakan badan; tidak mengubah arah peluru
local CROUCH_DROP = 1.1 -- studs HipHeight turun saat jongkok; klip Crouch dibuat untuk angka ini. Kamera, hitbox, dan titik keluar peluru ikut turun
local CROUCH_TIME = 0.2 -- detik untuk turun atau berdiri
local STEP_SPEEDS = { StepForward = 12, StepAim = 8, StepBack = 8, StepLeft = 8, StepRight = 8 } -- studs/detik asli tiap klip langkah, supaya telapak tidak meluncur
local CROUCH_CLIP_SPEED = 6
local TURN_START, TURN_END = 1.6, 0.5 -- radian/detik badan berputar di tempat saat kaki mulai dan berhenti melangkah kecil
local START_PHASE = 0.85 -- fase siklus Walk yang kakinya sama dengan awal klip Start
local STAND_CLEARANCE = 3.5 -- studs dari root saat jongkok ke puncak kepala saat berdiri
local GLIDE_ACCELERATION = 2000 -- studs/detik²; dua kali rem Humanoid (terukur sekitar 1000), jadi dorongan ke tembok atau pemain lain setara jalan biasa
local COAST_END_SPEED = 2 -- studs/detik; di bawah ini langkah susulan selesai
local START_SPEED = 4 -- studs/detik saat mulai bergerak dari diam
local STOP_CLIP_SPEED = 8 -- studs/detik; klip mengerem mulai di sini. Di bawah setengahnya terlalu pelan untuk mengerem
local STOP_FADE = 0.2
local ONE_HANDED_YAW = 45 -- derajat dari depan mobil; penumpang membidik dengan satu tangan mulai dari sini
local LAND_AIR_TIME = 0.3 -- detik di udara sebelum pendaratan memakai animasi

local animations: { [string]: Animation } = {}
for name, id in Animations do
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	animations[name] = animation
end

type Sample = { Time: number, CFrame: CFrame }

local Combat = {}

Combat.Tag = TAG
Combat.Actions = {
	FireAction = { Enum.KeyCode.MouseLeftButton },
	AimAction = { Enum.KeyCode.MouseRightButton },
	SprintAction = { Enum.KeyCode.LeftShift },
	RollAction = { Enum.KeyCode.Space },
	CrouchAction = { Enum.KeyCode.LeftControl },
	ReloadAction = { Enum.KeyCode.R },
	PrimaryAction = { Enum.KeyCode.One },
	SecondaryAction = { Enum.KeyCode.Two },
	MeleeAction = { Enum.KeyCode.Three },
	VestAction = { Enum.KeyCode.Four },
	HealAction = { Enum.KeyCode.Five },
	-- Tanpa tombol; dinyalakan sendInputBlocks di bawah
	MenuAction = {},
	CursorAction = {},
}

-- Tombol yang sedang ditekan disimpan sebagai satu angka: total attribute per instance dibatasi 1024 byte,
-- dan script Animate bawaan Roblox ikut memakainya di HumanoidRootPart
local BUTTON_BITS: { [string]: number } = {
	RollAction = 1,
	ReloadAction = 2,
	PrimaryAction = 4,
	SecondaryAction = 8,
	MeleeAction = 16,
	VestAction = 32,
	HealAction = 64,
	CrouchAction = 128,
	SprintAction = 256,
	FireAction = 512,
	AimAction = 1024,
}

-- Riwayat posisi target untuk lag compensation; hanya diisi di server, yang tidak pernah di-rollback.
local history: { [Instance]: { Sample } } = {}

-- Vest menyerap dulu, sisanya ke HP.
function Combat.ApplyDamage(health: number, vest: number, damage: number): (number, number)
	local absorbed = math.min(vest, damage)
	return math.max(0, health - (damage - absorbed)), vest - absorbed
end

local FULL_ENERGY = Vector3.new(1, 0, 1)

-- Energi 0 sampai 1. Attribute Energy = (nilai, sejak waktu, laju per detik), jadi hanya dikirim saat mulai atau berhenti lari.
function Combat.Energy(humanoid: Humanoid): number
	local energy = (humanoid:GetAttribute("Energy") or FULL_ENERGY) :: Vector3 -- badan baru di client bisa belum menerimanya
	return math.clamp(energy.X + energy.Z * math.max(0, time() - energy.Y), 0, 1)
end

-- Jarak dari origin ke kotak berorientasi, atau nil jika meleset. direction harus unit.
function Combat.RayBox(origin: Vector3, direction: Vector3, cframe: CFrame, size: Vector3): number?
	local o: any = cframe:PointToObjectSpace(origin)
	local d: any = cframe:VectorToObjectSpace(direction)
	local half: any = size / 2
	local near, far = 0, math.huge
	for _, axis in { "X", "Y", "Z" } do
		if math.abs(d[axis]) < 1e-6 then
			if math.abs(o[axis]) > half[axis] then
				return nil
			end
		else
			local a, b = (-half[axis] - o[axis]) / d[axis], (half[axis] - o[axis]) / d[axis]
			near, far = math.max(near, math.min(a, b)), math.min(far, math.max(a, b))
		end
	end
	return if near <= far then near else nil
end

local function rootAt(model: Instance, root: BasePart, rewind: number): CFrame
	local samples = history[model]
	if rewind <= 0 or not samples then
		return root.CFrame
	end
	local target = time() - rewind
	for i = #samples, 1, -1 do
		if samples[i].Time <= target then
			return samples[i].CFrame
		end
	end
	return if samples[1] then samples[1].CFrame else root.CFrame
end

local function inside(zone: Rect, position: Vector3): boolean
	return position.X >= zone.Min.X and position.X <= zone.Max.X and position.Z >= zone.Min.Y and position.Z <= zone.Max.Y
end

-- Lobby: Attribute "WeaponZone" (shooting range) dan "ArenaZone" (arena FFA) di Workspace, Rect X dan Z, membatasi senjata.
-- Tanpa WeaponZone bebas di mana saja.
function Combat.WeaponsAllowed(position: Vector3): boolean
	local range, arena = workspace:GetAttribute("WeaponZone") :: Rect?, workspace:GetAttribute("ArenaZone") :: Rect?
	return range == nil or inside(range, position) or (arena ~= nil and inside(arena, position))
end

-- Mobil yang sedang dinaiki; peluru dari dalam tidak mengenai mobil sendiri
function Combat.CarOf(character: Model): Instance?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	return if seat then seat.Parent else nil
end

-- Mengembalikan titik kena, part yang kena (root karakter atau part mobil), headshot, dan titik kena dunia tanpa menghitung target.
local function cast(shooter: Model, origin: Vector3, direction: Vector3, range: number, rewind: number): (Vector3, BasePart?, boolean, Vector3)
	local targets = CollectionService:GetTagged(TAG)
	local cars = CollectionService:GetTagged(Vehicle.Tag)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = targets
	params:AddToFilter(cars)
	params.RespectCanCollide = true
	local world = workspace:Raycast(origin, direction * range, params)
	local worldPosition = if world then world.Position else origin + direction * range

	local ownCar = Combat.CarOf(shooter)
	local best = (worldPosition - origin).Magnitude
	local hitPart: BasePart?, headshot = nil, false
	for _, model in targets do
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if model == shooter or not root or (root:GetAttribute("Health") or 0) <= 0 then
			continue
		end
		if ownCar and Combat.CarOf(model) == ownCar then -- menembak melewati orang di kursi sebelah
			continue
		end
		local rootCFrame = rootAt(model, root, rewind)
		if not Combat.RayBox(origin, direction, rootCFrame, Vector3.one * 12) then
			continue
		end
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") and part ~= root then
				local distance = Combat.RayBox(origin, direction, rootCFrame * root.CFrame:ToObjectSpace(part.CFrame), part.Size)
				if distance and distance < best then
					best, hitPart, headshot = distance, root, part.Name == "Head"
				end
			end
		end
	end
	-- Mobil memakai kotak collider yang ikut dimundurkan, supaya mobil yang melaju bisa kena. Jendela tidak punya collider, jadi tembus.
	for _, car in cars do
		local chassis = car:FindFirstChild("Chassis") :: BasePart?
		if car == ownCar or not chassis or not chassis:GetAttribute("Health") then
			continue
		end
		local chassisCFrame = rootAt(car :: Model, chassis, rewind)
		if not Combat.RayBox(origin, direction, chassisCFrame, Vector3.one * 24) then
			continue
		end
		for _, part in car:GetChildren() do
			if part:IsA("BasePart") and part.CanCollide and chassis:GetAttribute(part.Name) ~= 0 then -- ban pecah dilewati
				local offset = chassis.CFrame:ToObjectSpace(part.CFrame)
				if chassis:GetAttribute(part.Name) then
					offset = CFrame.new(offset.Position) -- kotak roda tidak ikut berputar
				end
				local distance = Combat.RayBox(origin, direction, chassisCFrame * offset, part.Size)
				if distance and distance > 0 and distance < best then -- 0 = titik awal di dalam kotak
					best, hitPart, headshot = distance, part, false
				end
			end
		end
	end
	return origin + direction * best, hitPart, headshot, worldPosition
end

-- Untuk tampilan pemain di mobil: arah bidik (derajat dari depan mobil, positif ke kiri), naik-turun, dan apakah pistol terangkat
function Combat.SeatAim(humanoid: Humanoid, root: BasePart): (number, number, boolean)
	local yaw = humanoid:GetAttribute("AimYaw") or 0
	local raised = root:GetAttribute("Slot") == "Secondary" and root:GetAttribute("Item") == "" and root:GetAttribute("ReloadEndsAt") == 0
		and (root:GetAttribute("Aiming") == true or time() < root:GetAttribute("NextShotAt") + 0.4)
	return yaw, humanoid:GetAttribute("AimPitch") or 0, raised and Vehicle.CanAim(yaw)
end

export type Trace = {
	Origin: Vector3,
	AimPoint: Vector3, -- yang ditunjuk crosshair
	AimTarget: BasePart?, -- target di crosshair, walaupun peluru terhalang sebelum sampai
	HitPoint: Vector3, -- yang benar-benar kena
	WorldPosition: Vector3, -- titik kena tanpa menghitung target
	Target: BasePart?, -- HumanoidRootPart, atau part mobil
	Headshot: boolean,
}

-- Jalur satu peluru; dipakai simulasi untuk damage dan HUD untuk tanda terhalang.
function Combat.Trace(character: Model, root: BasePart, camera: CFrame, range: number, rewind: number): Trace
	-- Kamera hanya menentukan titik bidik; peluru selalu keluar dari posisi karakter yang diketahui server.
	local look = camera.LookVector
	local aimStart = camera.Position + look * math.max(0, (root.Position - camera.Position):Dot(look))
	local aimPoint, aimTarget = cast(character, aimStart, look, range, rewind)

	-- Bahu bisa masuk ke tembok saat pemain menempel di dinding; mundur ke tengah badan supaya tidak menembus
	local center = root.Position + EYE
	-- Memakai arah bidik, bukan arah badan: badan mungkin masih berputar saat peluru pertama keluar
	local flat = look * Vector3.new(1, 0, 1)
	local origin = (if flat.Magnitude > 0.01 then CFrame.lookAlong(root.Position, flat) else root.CFrame) * SHOULDER
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = CollectionService:GetTagged(TAG)
	local ownCar = Combat.CarOf(character)
	if ownCar then
		params:AddToFilter(ownCar)
	end
	params.RespectCanCollide = true
	if workspace:Raycast(center, (origin - center) * 1.1, params) then
		origin = center
	end

	local direction = if (aimPoint - origin).Magnitude > 1 then (aimPoint - origin).Unit else look
	local hitPoint, target, headshot, worldPosition = cast(character, origin, direction, range, rewind)
	return {
		Origin = origin,
		AimPoint = aimPoint,
		AimTarget = aimTarget,
		HitPoint = hitPoint,
		WorldPosition = worldPosition,
		Target = target,
		Headshot = headshot,
	}
end

-- Nama tim karakter ini, pemain maupun bot; nil untuk dummy
function Combat.TeamOf(character: Instance): string?
	local player = Players:GetPlayerFromCharacter(character :: Model)
	if player then
		return if player.Team then player.Team.Name else nil
	end
	return character:GetAttribute("Team")
end

Combat.Bots = {} :: { any } -- hanya server; diisi Services/Round, disimulasikan seperti pemain

-- Hanya di server
Combat.OnKill = function(_killer: Player, _victim: Model) end -- hanya server; diisi Services/FFA atau Services/Round. Jangan yield di dalamnya
Combat.OnDamage = function(_attacker: Player, _victim: Model, _amount: number) end -- sama; hanya HP dan vest yang benar-benar berkurang, tanpa mobil
Combat.OnHit = function(_attacker: Player, _headshot: boolean) end -- sama; hanya kalau yang kena pemain asli. Diisi Services/Flags

-- Match 5v5: damage hanya berlaku di fase tempur. Lobby tidak punya RoundState.
local function outsideCombat(): boolean
	local state = workspace:GetAttribute("RoundState")
	return state ~= nil and state ~= "Combat"
end

local function damageTarget(player: Player, target: BasePart, damage: number, headshot: boolean)
	local lobby = workspace:GetAttribute("WeaponZone") ~= nil
	local victim = Players:GetPlayerFromCharacter(target.Parent)
	if outsideCombat() or (player.Team and Combat.TeamOf(target.Parent :: Instance) == player.Team.Name) then
		return -- rekan setim tidak bisa saling melukai
	end
	if lobby and victim and not (player:GetAttribute("InArena") and victim:GetAttribute("InArena")) then
		return -- di lobby hanya sesama peserta arena yang bisa saling melukai
	end
	local matchOver = workspace:GetAttribute("MatchResult") and (victim or not lobby) -- dummy shooting range tidak ikut mati
	if matchOver or (target.Parent :: Instance):FindFirstChildOfClass("ForceField") then
		return -- match sudah selesai, atau target baru spawn
	end
	local isCar = target.Name ~= "HumanoidRootPart"
	if isCar then
		if not Vehicle.Damage(target.Parent :: Instance, target.Name, damage) then
			return
		end
	else
		local oldHealth, oldVest = target:GetAttribute("Health") :: number, target:GetAttribute("Vest") :: number
		local health, vest = Combat.ApplyDamage(oldHealth, oldVest, damage)
		target:SetAttribute("Health", health)
		target:SetAttribute("Vest", vest)
		Combat.OnDamage(player, target.Parent :: Model, oldHealth - health + oldVest - vest)
		if victim then
			Combat.OnHit(player, headshot)
		end
		if health <= 0 then
			Combat.OnKill(player, target.Parent :: Model)
		end
	end
	-- Hanya pemberitahuan untuk hit marker, bukan state simulasi, jadi boleh di Player.
	player:SetAttribute("LastHitHead", headshot)
	player:SetAttribute("LastHitCar", isCar)
	player:SetAttribute("HitCount", (player:GetAttribute("HitCount") or 0) + 1)
end

local function fire(player: Player, character: Model, root: BasePart, weapon: Weapons.Weapon, handling: Weapons.Handling)
	local isServer = RunService:IsServer()
	-- Client melihat musuh di masa lalu, jadi server memundurkan target sebesar ping penembak.
	local rewind = if isServer then math.min(player:GetNetworkPing(), Rules.MaxLagCompensation) else 0
	local trace = Combat.Trace(character, root, player:GetCameraState().CFrame, handling.Range, rewind)
	local target, headshot = trace.Target, trace.Headshot

	root:SetAttribute("ShotAt", trace.WorldPosition)
	root:SetAttribute("ShotCount", root:GetAttribute("ShotCount") + 1)
	root:SetAttribute("RecoilPitch", root:GetAttribute("RecoilPitch") + handling.RecoilVertical)

	if isServer and target then
		damageTarget(player, target, weapon.BodyDamage * (if headshot then Rules.Player.HeadshotMultiplier else 1), headshot)
		local victim = Players:GetPlayerFromCharacter(target.Parent)
		if victim and (target:GetAttribute("Health") or 0) <= 0 then -- suara mati, hanya untuk korban tembakan
			victim:SetAttribute("ShotDeaths", (victim:GetAttribute("ShotDeaths") or 0) + 1)
		end
	end
end

-- Track dicari ulang tiap langkah karena rollback bisa menggantinya
local function setPlaying(animator: Animator, name: string, playing: boolean, fade: number, weight: number?)
	local track = animator:GetTrackByAnimationId(Animations[name])
	if playing and not (track and track.IsPlaying) then
		-- Klip berulang yang belum selesai memudar dilanjutkan dari posisi yang sama; mulai dari nol membuat kaki menyentak
		local resumeAt = if track and track.Looped and track.WeightCurrent > 0.02 then track.TimePosition else nil
		local started = track or animator:LoadAnimation(animations[name])
		started:Play(fade, weight)
		if resumeAt then
			started.TimePosition = resumeAt
		end
	elseif not playing and track and track.IsPlaying then
		track:Stop(fade)
	elseif playing and track and weight and math.abs(track.WeightTarget - weight) > 0.01 then
		track:AdjustWeight(weight, fade)
	end
end

-- Laras panjang mengatur letak dan arah telapak kiri; pistol dan reload cukup letaknya
function Combat.SetLeftGrip(handIK: IKControl, barrel: boolean)
	handIK.Type = if barrel then Enum.IKControlType.Transform else Enum.IKControlType.Position
	handIK.Offset = if barrel then LEFT_BARREL_OFFSET else LEFT_GRIP_OFFSET
	-- Batas sendi bawaan avatar hanya mengizinkan pergelangan berputar 10 derajat, tidak cukup untuk menyangga laras
	local limit = handIK.EndEffector and handIK.EndEffector:FindFirstChildOfClass("BallSocketConstraint")
	if limit then
		limit.LimitsEnabled = not barrel
	end
end

-- Memilih pose klip aim yang sesuai dengan arah naik-turun bidikan. deltaTime = menyusul dengan lembut; kosong = langsung
function Combat.PoseAim(animator: Animator, name: string, pitch: number, deltaTime: number?)
	local track = animator:GetTrackByAnimationId(Animations[name])
	if track then
		local target = (pitch / AIM_CLIP_PITCH + 1) / 2 * track.Length
		if track.Speed ~= 0 then -- baru diputar, belum punya pose sebelumnya
			track:AdjustSpeed(0)
		elseif deltaTime then
			target = track.TimePosition + (target - track.TimePosition) * (1 - math.exp(-AIM_FOLLOW * deltaTime))
		end
		track.TimePosition = target
	end
end

-- Bahu dan lengan terdorong setelah tiap peluru. hold = pose aim yang dipakai; kosong = tidak sedang membidik
function Combat.PoseKick(animator: Animator, hold: string, pitch: number, sinceShot: number, recoil: number)
	local left = math.clamp(1 - sinceShot / KICK_TIME, 0, 1)
	local active = hold:gsub("Aim", "Kick")
	-- Mengikuti pose aim yang masih naik, supaya peluru pertama dari pose siaga tidak menyentak lengan
	local holdTrack = hold ~= "" and animator:GetTrackByAnimationId(Animations[hold])
	local shown = if holdTrack then holdTrack.WeightCurrent else 0
	for _, clip in KICKS do
		setPlaying(animator, clip, clip == active, 0)
		if clip == active then
			Combat.PoseAim(animator, clip, pitch)
			local track = animator:GetTrackByAnimationId(Animations[clip])
			if track then
				track:AdjustWeight(math.max(0.001, shown * left * left * (3 - 2 * left) * math.min(1, 0.55 + recoil / 2)), 0)
			end
		end
	end
end

-- Kena target terdekat di depan badan. Kerucut, bukan garis bidik, supaya adil juga di layar sentuh. Hanya di server.
local function strike(player: Player, character: Model, root: BasePart, range: number, attack: Melee.Attack)
	local rewind = math.min(player:GetNetworkPing(), Rules.MaxLagCompensation)
	local targets = CollectionService:GetTagged(TAG)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = targets
	params.RespectCanCollide = true
	local best, bestRoot: BasePart? = range, nil
	for _, model in targets do
		local targetRoot = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if model == character or not targetRoot or (targetRoot:GetAttribute("Health") or 0) <= 0 then
			continue
		end
		local offset = rootAt(model, targetRoot, rewind).Position - root.Position
		local flat = offset * Vector3.new(1, 0, 1)
		local inFront = flat.Magnitude < 1 or flat.Unit:Dot(root.CFrame.LookVector) >= math.cos(math.rad(attack.Arc / 2))
		if offset.Magnitude <= best and inFront and not workspace:Raycast(root.Position, offset, params) then
			best, bestRoot = offset.Magnitude, targetRoot
		end
	end
	if bestRoot then
		damageTarget(player, bestRoot, attack.Damage, false)
	end
end

-- active = pisau sedang dipegang dan bebas dipakai; kalau tidak, ayunan yang berjalan dibatalkan
local function simulateMelee(player: Player, character: Model, root: BasePart, animator: Animator, active: boolean, attacking: boolean, planted: boolean)
	-- Serangan punya dua klip: "...Stand" seluruh badan saat berdiri (kaki melangkah, pinggul berputar), dan badan atas saja
	-- saat bergerak, supaya langkahnya tetap jalan. Mulai atau berhenti bergerak di tengah ayunan berganti klip di waktu yang sama.
	local suffix, other = if planted then "Stand" else "", if planted then "" else "Stand"
	local now = time()
	local melee = Melee[root:GetAttribute("Melee") :: string]
	local count = root:GetAttribute("MeleeCount") :: number
	local hitAt = root:GetAttribute("MeleeHitAt") :: number -- 0 = tidak ada ayunan yang menunggu kena
	if not active then
		hitAt = 0
		for _, attack in melee.Attacks do
			setPlaying(animator, attack.Clip, false, 0.1)
			setPlaying(animator, attack.Clip .. "Stand", false, 0.1)
		end
	elseif hitAt > 0 then
		if now >= hitAt then
			hitAt = 0
			if RunService:IsServer() then
				strike(player, character, root, melee.Range, melee.Attacks[(count - 1) % #melee.Attacks + 1])
			end
		end
	elseif attacking and now >= root:GetAttribute("NextShotAt") then
		local attack = melee.Attacks[count % #melee.Attacks + 1]
		count += 1
		hitAt = now + attack.HitAt
		root:SetAttribute("NextShotAt", now + attack.Interval)
		setPlaying(animator, attack.Clip .. suffix, true, 0.07)
	end
	if active then
		for _, attack in melee.Attacks do
			local track = animator:GetTrackByAnimationId(Animations[attack.Clip .. other])
			if track and track.IsPlaying then
				local at = track.TimePosition
				track:Stop(0.12)
				setPlaying(animator, attack.Clip .. suffix, true, 0.12)
				local new = animator:GetTrackByAnimationId(Animations[attack.Clip .. suffix])
				if new then
					new.TimePosition = at
				end
			end
		end
	end
	root:SetAttribute("MeleeCount", count)
	root:SetAttribute("MeleeHitAt", hitAt)
end

-- Ada tempat untuk kepala saat berdiri dari jongkok
local function canStand(root: BasePart): boolean
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = CollectionService:GetTagged(TAG)
	params.RespectCanCollide = true
	return workspace:Raycast(root.Position, Vector3.new(0, STAND_CLEARANCE, 0), params) == nil
end

local function rotateY(vector: Vector3, angle: number): Vector3
	return CFrame.Angles(0, angle, 0) * vector
end

-- Klip roll yang paling dekat dengan arah gerak, dilihat dari arah hadap
local function rollClip(facing: Vector3, direction: Vector3): string
	local offset = CFrame.lookAlong(Vector3.zero, facing):VectorToObjectSpace(direction)
	local side = if offset.X > 0.383 then "Right" elseif offset.X < -0.383 then "Left" else "" -- 0,383 = sin 22,5 derajat
	local ahead = if offset.Z > 0.383 then "Back" elseif offset.Z < -0.383 then "Forward" else ""
	return "Roll" .. ahead .. side
end

local CINEMATIC_STATES = { Loading = true, Intro = true, Podium = true }

function Combat.SimulatePlayer(player: Player, character: Model, humanoid: Humanoid, root: BasePart, context: Instance, deltaTime: number)
	-- Diputar lewat constraint, bukan menulis root.CFrame: itu dianggap teleport, jadi pemain lain terlihat patah-patah
	local turn = root:FindFirstChild("Turn") :: AlignOrientation?
	if not turn then
		return
	end
	local glide = root:FindFirstChild("Glide") :: LinearVelocity
	if (root:GetAttribute("Health") or 0) <= 0 then
		turn.Enabled = false
		glide.Enabled = false
		return
	end

	-- CATATAN (lari di tempat saat cinematic, 2026-12-30): semua tombol pemain diabaikan di sini. Jangan mematikan CharacterContext di
	-- client: server tidak diberi tahu tombolnya lepas, jadi terus menganggap W ditekan, juga setelah cinematic selesai.
	-- Bot tidak termasuk: ia memakai tombolnya sendiri untuk mengeluarkan senjata.
	local posing = typeof(player) == "Instance" and (root.Anchored or CINEMATIC_STATES[workspace:GetAttribute("RoundState")] == true)
	if posing then
		humanoid:Move(Vector3.zero)
		humanoid.Jump = false
	end

	local menuOpen, cursorFree = Vehicle.Held(context, "MenuAction"), Vehicle.Held(context, "CursorAction")
	local function held(name: string): boolean
		if posing or menuOpen or (cursorFree and (name == "FireAction" or name == "AimAction")) then
			return false
		end
		return Vehicle.Held(context, name)
	end
	local function pressed(name: string): boolean
		local buttons, bit = root:GetAttribute("Buttons") :: number, BUTTON_BITS[name]
		local now, before = held(name), bit32.btest(buttons, bit)
		if now ~= before then
			root:SetAttribute("Buttons", bit32.bxor(buttons, bit))
		end
		return now and not before
	end

	local now = time()
	local slot = root:GetAttribute("Slot") :: string -- "" = tangan kosong
	local item = root:GetAttribute("Item") :: string
	local reloadEndsAt = root:GetAttribute("ReloadEndsAt") :: number -- 0 = tidak reload
	local rollEndsAt = root:GetAttribute("RollEndsAt") :: number
	local rolling = now < rollEndsAt

	-- CATATAN (heal dan vest, 2026-12-30): tangan harus kosong. Mulai = senjata disimpan dan slotnya diingat di attribute
	-- ItemSlot (Humanoid). Selesai atau batal = senjata itu dipegang lagi. Tombol 1-3, tembak, dan bidik membatalkan.
	-- Gerakan tangan, perban, dan rompi yang terlihat ada di Controllers.ItemUse.
	-- Tekan untuk mulai, tekan lagi untuk batal
	local itemBefore = item
	local triggered = pressed("FireAction")
	triggered = pressed("AimAction") or triggered
	if triggered and item ~= "" and (humanoid:GetAttribute("ItemSlot") or "") ~= "" then
		item = ""
	end
	for name, action in { Heal = "HealAction", Vest = "VestAction" } do
		if pressed(action) then
			if item == name then
				item = ""
			elseif item == "" and not rolling then
				item = name
				reloadEndsAt = 0
				humanoid:SetAttribute("ItemSlot", slot)
				slot = ""
				root:SetAttribute("ItemEndsAt", now + Rules.Items[name].UseTime)
			end
		end
	end
	if item ~= "" and now >= root:GetAttribute("ItemEndsAt") then
		root:SetAttribute(if item == "Heal" then "Health" else "Vest", Rules.Items[item].RestoreTo)
		item = ""
	end
	if itemBefore ~= "" and item == "" then
		slot = humanoid:GetAttribute("ItemSlot") or ""
	end

	-- Di mobil hanya secondary yang bisa dipakai; primary dan pisau otomatis disimpan
	local seated = humanoid.SeatPart ~= nil
	if seated and slot ~= "" and slot ~= "Secondary" then
		slot = ""
		reloadEndsAt = 0
	end

	local armed = Combat.WeaponsAllowed(root.Position)
	if not armed and slot ~= "" then
		slot = ""
		reloadEndsAt = 0
	end

	-- Tekan tombol senjata yang sedang dipegang untuk menyimpannya
	for name, action in { Primary = "PrimaryAction", Secondary = "SecondaryAction", Melee = "MeleeAction" } do
		local banned = name == "Primary" and workspace:GetAttribute("PistolRound") == true
		if pressed(action) and armed and not banned and not rolling and (name == "Secondary" or not seated) then
			slot = if slot == name and itemBefore == "" then "" else name
			item = ""
			reloadEndsAt = 0
		end
	end

	local aiming = slot ~= "" and slot ~= "Melee" and item == "" and held("AimAction")

	-- Kamera bebas: badan menghadap arah gerak, dan berputar ke bidikan hanya saat aim atau menyerang.
	-- Saat roll badan menyesuaikan sisa sudut ke klip terdekat.
	local animator = humanoid:FindFirstChildOfClass("Animator") :: Animator
	local cameraLook = player:GetCameraState().CFrame.LookVector
	local look = cameraLook * Vector3.new(1, 0, 1)
	local facing = if look.Magnitude > 0.01 then look.Unit else root.CFrame.LookVector
	local onFloor = humanoid.FloorMaterial ~= Enum.Material.Air and now >= (humanoid:GetAttribute("JumpLockUntil") or 0)
	local grounded = onFloor or ((humanoid:GetAttribute("AirTime") or 0) < GROUND_GRACE and root.AssemblyLinearVelocity.Y < 6)
	-- Jongkok: tekan untuk turun, tekan lagi untuk berdiri. Lari, lompat, dan roll juga membuat pemain berdiri.
	local crouching = humanoid:GetAttribute("Crouching") == true
	local crouchPressed, sprintPressed, spacePressed = pressed("CrouchAction"), pressed("SprintAction"), pressed("RollAction")
	if crouching then
		if seated or ((crouchPressed or sprintPressed or spacePressed or humanoid.Jump) and canStand(root)) then
			crouching = false
		end
	elseif crouchPressed and grounded and not (rolling or seated) then
		crouching = true
	end
	humanoid:SetAttribute("Crouching", crouching)
	if spacePressed and aiming and grounded and not crouching and now >= rollEndsAt + ROLL.Cooldown then
		rolling = true
		rollEndsAt = now + ROLL.Duration
		local move = humanoid.MoveDirection * Vector3.new(1, 0, 1)
		local direction = if move.Magnitude > 0.1 then move.Unit else facing
		local clip = rollClip(facing, direction)
		root:SetAttribute("RollEndsAt", rollEndsAt)
		root:SetAttribute("RollDirection", direction)
		root:SetAttribute("RollClip", clip)
		setPlaying(animator, clip, true, 0.12)
	end
	local rollSpeed = 0
	if rolling then
		local progress = 1 - (rollEndsAt - now) / ROLL.Duration
		local direction = root:GetAttribute("RollDirection") :: Vector3
		local clip = root:GetAttribute("RollClip") :: string
		rollSpeed = Rules.Player.AimWalkSpeed + (ROLL.Speed - Rules.Player.AimWalkSpeed) * math.sin(math.pi * progress)
		humanoid:Move(direction)
		glide.PlaneVelocity = Vector2.new(direction.X, direction.Z) * rollSpeed
		local target = rotateY(direction, -ROLL_ANGLES[clip])
		local blend = math.clamp(math.min(progress / 0.2, (1 - progress) / 0.3), 0, 1)
		blend = blend * blend * (3 - 2 * blend)
		facing = rotateY(facing, math.atan2(facing:Cross(target).Y, facing:Dot(target)) * blend)
		if progress > 0.85 then
			setPlaying(animator, clip, false, 0.2)
		end
	end
	-- Langkah susulan: setelah tombol arah dilepas, pemain melambat dulu sebelum berhenti.
	-- Saat aim jauh lebih singkat; saat jongkok dan di udara berhenti seketika supaya posisi berlindung tepat.
	local move = if posing then Vector3.zero else humanoid.MoveDirection * Vector3.new(1, 0, 1)
	local coast = humanoid:GetAttribute("Coast") :: Vector3 -- arah * kecepatan jalan terakhir
	local canCoast = grounded and not (crouching or rolling or seated)
	local coastSpeed = 0
	if canCoast and move.Magnitude <= 0.1 and coast.Magnitude > 0 then
		local deceleration = Rules.Player.StopDeceleration
		local speed = coast.Magnitude
		speed -= (if aiming then deceleration.Aim elseif speed > Rules.Player.WalkSpeed then deceleration.Sprint else deceleration.Walk) * deltaTime
		if speed > COAST_END_SPEED then
			coastSpeed = speed
			move = coast.Unit
			glide.PlaneVelocity = Vector2.new(move.X, move.Z) * speed
		end
	end
	glide.Enabled = rolling or coastSpeed > 0
	humanoid.AutoRotate = false -- di sini karena nilainya kembali true setelah spawn
	local nextAttackAt = root:GetAttribute("NextShotAt") :: number
	local canAim = true
	if seated then
		local seat = humanoid.SeatPart :: BasePart
		local relative = seat.CFrame:VectorToObjectSpace(cameraLook)
		local yaw = math.deg(math.atan2(-relative.X, -relative.Z))
		canAim = Vehicle.CanAim(yaw)
		humanoid:SetAttribute("AimYaw", math.round(yaw))
	end
	local attacking = slot ~= "" and item == "" and reloadEndsAt == 0 and canAim and held("FireAction")
	local raised = canAim and (aiming or attacking or now < nextAttackAt + 0.4)
	turn.Enabled = not seated -- saat duduk di mobil, memutar badan ikut memutar mobilnya
	if not seated then
		local current = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		current = if current.Magnitude > 0.01 then current.Unit else facing
		local target = if raised or rolling then facing elseif move.Magnitude > 0.1 then move.Unit else current
		turn.MaxAngularVelocity = if raised or rolling then Rules.Player.AimTurnSpeed else Rules.Player.TurnSpeed
		turn.Responsiveness = if raised and not rolling then AIM_RESPONSIVENESS else TURN_RESPONSIVENESS
		turn.CFrame = CFrame.lookAlong(Vector3.zero, target)
	end

	local gunConfig = slot ~= "" and Weapons[root:GetAttribute(slot) :: string] -- pisau tidak ada di Weapons
	local moving = move.Magnitude > 0.1
	-- Didorong lurus ke tembok: berdiri diam, bukan jalan di tempat
	if moving and coastSpeed == 0 and grounded and not (rolling or seated) then
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = CollectionService:GetTagged(TAG)
		params.RespectCanCollide = true
		local wall = workspace:Raycast(root.Position, move.Unit * WALL_REACH, params)
		if wall and wall.Normal:Dot(move.Unit) < -0.85 then
			moving = false
			humanoid:Move(Vector3.zero)
		end
	end
	local landing = false
	for _, name in LANDS do
		local track = animator:GetTrackByAnimationId(Animations[name])
		if track and track.IsPlaying and track.Length > 0 and track.TimePosition > track.Length - 0.17 then
			track:Stop(0.15) -- memudar sebelum klip habis, supaya kaki tidak tertahan di pose terakhir
		end
		landing = landing or (track ~= nil and track.IsPlaying)
	end
	local wantsRun = if coastSpeed > 0 then coastSpeed > Rules.Player.WalkSpeed + 1 else held("SprintAction") and moving
	-- Menembak menghentikan lari: badan menghadap bidikan, jadi kaki melangkah ke arah gerak seperti saat jalan
	local shooting = gunConfig and raised
	local running = wantsRun and not (aiming or shooting or rolling or seated or crouching)
	local fast = running and grounded
	-- Energi habis: tetap bisa lari dan lompat, tapi lebih pelan dan rendah, sampai terisi lagi ke RecoverAt. Selama itu energi tidak terpakai.
	local energy = Combat.Energy(humanoid)
	local exhausted = energy <= 0 or (humanoid:GetAttribute("Exhausted") == true and energy < Rules.Player.Energy.RecoverAt)
	humanoid:SetAttribute("Exhausted", exhausted)
	local jumpHeight = if exhausted then Rules.Player.TiredJumpHeight else Rules.Player.JumpHeight
	-- Pada lompatan lambat, state Jumping terus mendorong naik sampai lantai jauh, sehingga tingginya kembali penuh
	local tiredJump = exhausted and humanoid:GetState() == Enum.HumanoidStateType.Jumping
	if tiredJump then
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		humanoid:SetAttribute("JumpLockUntil", now + TIRED_JUMP_LOCK) -- dibaca Vehicle, yang mengatur state Jumping
	end
	-- Baru lepas dari lantai dengan laju lompat; lari menanjak atau jatuh dari tepi tidak secepat itu
	local jumped = tiredJump or not (onFloor or seated or rolling) and (humanoid:GetAttribute("AirTime") or 0) < GROUND_GRACE
		and root.AssemblyLinearVelocity.Y > 0.6 * math.sqrt(2 * workspace.Gravity * jumpHeight)
	if jumped then
		humanoid:SetAttribute("JumpReadyAt", now + Rules.Player.JumpCooldown) -- dibaca Vehicle
	end
	local direction = if not running then 1 elseif exhausted then 0 else -1 -- mengisi, diam, atau terpakai
	if math.sign(((humanoid:GetAttribute("Energy") or FULL_ENERGY) :: Vector3).Z) ~= direction then
		local config = Rules.Player.Energy
		humanoid:SetAttribute("Energy", if running
			then Vector3.new(energy, now, direction / config.DrainTime)
			else Vector3.new(energy, now + config.RefillDelay, 1 / config.RefillTime))
	end
	local tired = running and exhausted
	-- Pose pegang: siaga, membidik saat aim dan sebentar setelah menembak, atau pose lari (dua tangan di depan dada, satu tangan saat lelah)
	local sprinting = slot ~= "" and running and not raised and reloadEndsAt == 0
	local carrying = sprinting and slot == "Primary" and gunConfig and not tired -- pistol dibawa lari satu tangan
	-- Badan menyamping, diam maupun berjalan. Klip Land meluruskan pinggul, jadi menunggu sampai selesai.
	local stance = gunConfig and grounded and not (fast or seated or rolling or crouching) and not landing
	-- Pisau: kuda-kuda saat berdiri; saat menyerang sambil bergerak kaki melangkah ke arah gerak, bukan selalu maju
	local free = slot == "Melee" and grounded and not (crouching or rolling or seated or landing)
	local planted = free and not moving
	local lunging = free and moving and raised and not fast
	local hold = if slot == "" then "" elseif carrying then slot .. "Carry"
		elseif sprinting then (if gunConfig and gunConfig.LongBarrel then "SprintHoldLong" else "SprintHold")
		elseif planted then "MeleeReadyStand"
		elseif moving and not ((raised and slot ~= "Melee") or crouching or rolling or seated) then slot .. "Walk"
		else slot .. (if raised and slot ~= "Melee" then "Aim" else "Ready") .. (if stance then "Stand" else "")
	local holdWeight = if carrying then CARRY_WEIGHT elseif sprinting then SPRINT_HOLD_WEIGHT elseif moving and not (raised or stance or crouching or grounded) then MOVE_HOLD_WEIGHT else 1
	for _, name in HOLD_POSES do
		setPlaying(animator, name, name == hold, if attacking then FIRE_FADE else HOLD_FADE, holdWeight)
	end
	-- Gerak dasar: dipilih dari tombol dan keadaan badan, bukan dari kecepatan
	local base = ""
	local leap, leapTime = "", 0 -- lompatan yang sedang tampil
	for _, name in LEAPS do
		local track = animator:GetTrackByAnimationId(Animations[name])
		if track and track.IsPlaying then
			leap, leapTime = name, track.TimePosition
			if track.Length > 0 and leapTime > track.Length - 0.08 then
				leap = ""
			end
		end
	end
	if not seated then
		if grounded or rolling then
			base = if moving then "Walk" else "Idle"
		else
			if leap ~= "" then
				base = leap
			elseif root.AssemblyLinearVelocity.Y <= 6 then
				base = "Fall"
			elseif moving then
				-- Kaki yang berikutnya menapak menjadi kaki depan
				local sprintTrack = animator:GetTrackByAnimationId(Animations.Sprint)
				local walkTrack = animator:GetTrackByAnimationId(Animations.Walk)
				local legs = if sprintTrack and sprintTrack.IsPlaying then sprintTrack else walkTrack
				local phase = if legs and legs.Length > 0 then legs.TimePosition / legs.Length else 0
				base = if phase < 0.45 or phase > 0.95 then "JumpLeft" else "JumpRight"
			else
				base = "Jump"
			end
		end
	end
	for _, name in BASES do
		setPlaying(animator, name, name == base, if name:sub(1, 4) == "Jump" then 0.14 else BASE_FADE)
		local track = animator:GetTrackByAnimationId(Animations[name])
		if track and track.Priority ~= Enum.AnimationPriority.Idle then
			track.Priority = Enum.AnimationPriority.Idle
		end
		if track and name == "Walk" and name == base then
			local rate = math.clamp(humanoid.WalkSpeed / WALK_CLIP_SPEED, 0.6, 1.3)
			if math.abs(track.Speed - rate) > 0.02 then
				track:AdjustSpeed(rate)
			end
		end
	end
	local baseTrack = animator:GetTrackByAnimationId(Animations.Walk)
	if base == "Walk" and LEAP_CONTACT[leap] and baseTrack and baseTrack.Length > 0 then
		baseTrack.TimePosition = LEAP_CONTACT[leap] * baseTrack.Length -- langkah berlanjut dari kaki yang mendarat
	end

	-- Mengerem di akhir langkah susulan; berjalan sampai habis kecuali pemain bergerak lagi atau membidik
	local stop = ""
	if canCoast and not raised and (coastSpeed > 0 or not moving) then
		for _, name in STOPS do
			local track = animator:GetTrackByAnimationId(Animations[name])
			if track and track.IsPlaying and (track.Length == 0 or track.TimePosition < track.Length - STOP_FADE) then
				stop = name
			end
		end
		if stop == "" and coastSpeed > STOP_CLIP_SPEED / 2 and coastSpeed <= STOP_CLIP_SPEED then
			local progress = if baseTrack and baseTrack.Length > 0 then baseTrack.TimePosition / baseTrack.Length else 0
			stop = if gunConfig then "StopGun" elseif progress > 0.4 and progress < 0.9 then "StopLeft" else "StopRight"
		elseif stop ~= "" and (stop == "StopGun") ~= (gunConfig and true or false) then
			stop = "" -- senjata dikeluarkan atau disimpan di tengah mengerem
		end
	end
	for _, name in STOPS do
		setPlaying(animator, name, name == stop, STOP_FADE)
	end

	-- Langkah pertama: badan condong dan mendorong sebelum masuk siklus lari
	local startName = if gunConfig then "StartGun" else "Start"
	local pushing = false
	for _, name in STARTS do
		local track = animator:GetTrackByAnimationId(Animations[name])
		local active = track ~= nil and track.IsPlaying
		-- Hanya saat badan sudah menghadap arah gerak; sambil berbalik, langkah biasa lebih halus
		local allowed = name == startName and canCoast and moving and coastSpeed == 0 and not raised
			and (active or root.CFrame.LookVector:Dot(move.Unit) > 0.7)
		if allowed and not active and humanoid.WalkSpeed <= START_SPEED + 0.01 then
			setPlaying(animator, name, true, START_FADE)
			track = animator:GetTrackByAnimationId(Animations[name])
			if track then
				track:AdjustSpeed(START_RATE)
			end
			if baseTrack and baseTrack.Length > 0 then
				baseTrack.TimePosition = START_PHASE * baseTrack.Length
			end
			active = true
		elseif active and (not allowed or (track and track.Length > 0 and track.TimePosition > track.Length - START_FADE)) then
			setPlaying(animator, name, false, START_FADE)
			active = false
		end
		pushing = pushing or active
	end

	-- Langkah dengan badan menyamping: menimpa kaki dari pose berdiri. Hanya saat membidik badan bisa bergerak ke samping atau mundur.
	local step = ""
	if (stance or crouching or lunging) and moving and stop == "" and not (pushing and stance) then
		local direction = root.CFrame:VectorToObjectSpace(move)
		step = (if crouching then "Crouch" else "Step") .. (if not raised then "Forward"
			elseif math.abs(direction.X) > math.abs(direction.Z) * 1.2 then (if direction.X > 0 then "Right" else "Left")
			elseif direction.Z > 0 then "Back" else "Forward")
		if step == "StepForward" and raised and not lunging then
			step = "StepAim"
		end
	elseif crouching then
		step = "CrouchIdle"
	elseif stance and raised and stop == "" then
		-- Berputar di tempat: kaki melangkah kecil, bukan badan yang meluncur berputar
		local turnTrack = animator:GetTrackByAnimationId(Animations.StepTurn)
		local limit = if turnTrack and turnTrack.IsPlaying then TURN_END else TURN_START
		if math.abs(root.AssemblyAngularVelocity.Y) > limit then
			step = "StepTurn"
		end
	end
	-- Mulai dari kaki yang sama dengan jalan biasa supaya ayunan badan serasi; ganti arah melanjutkan langkah yang sama
	local stepPhase = if baseTrack and baseTrack.IsPlaying and baseTrack.Length > 0 then baseTrack.TimePosition / baseTrack.Length else 0
	for _, name in STEPS do
		local track = animator:GetTrackByAnimationId(Animations[name])
		if track and name ~= "CrouchIdle" and name ~= "StepTurn" and track.Length > 0 and (track.IsPlaying or track.WeightCurrent > 0.2) then -- juga yang masih memudar, supaya kaki tidak meloncat
			stepPhase = track.TimePosition / track.Length
		end
	end
	for _, name in STEPS do
		local track = animator:GetTrackByAnimationId(Animations[name])
		local starting = name == step and not (track and track.IsPlaying)
		setPlaying(animator, name, name == step, 0.2)
		if name == step then
			track = animator:GetTrackByAnimationId(Animations[name])
			if track and starting then
				track.TimePosition = stepPhase * track.Length
			end
			local speed = if name == "CrouchIdle" or name == "StepTurn" then 1 elseif crouching then humanoid.WalkSpeed / CROUCH_CLIP_SPEED else math.max(0.5, humanoid.WalkSpeed / STEP_SPEEDS[name])
			if track and math.abs(track.Speed - speed) > 0.01 then
				track:AdjustSpeed(speed)
			end
		end
	end

	-- Lari cepat punya langkah sendiri, dimulai dari kaki yang sama dengan jalan biasa
	local sprintTrack = animator:GetTrackByAnimationId(Animations.Sprint)
	local starting = fast and not (sprintTrack and sprintTrack.IsPlaying)
	setPlaying(animator, "Sprint", fast, 0.25)
	if starting then
		sprintTrack = animator:GetTrackByAnimationId(Animations.Sprint)
		if baseTrack and sprintTrack and baseTrack.Length > 0 then
			sprintTrack.TimePosition = baseTrack.TimePosition / baseTrack.Length * sprintTrack.Length
		end
	end
	local sprintRate = if coastSpeed > 0 then coastSpeed / Rules.Player.SprintSpeed elseif tired then Rules.Player.TiredSprintSpeed / Rules.Player.SprintSpeed else 1
	if fast and sprintTrack and math.abs(sprintTrack.Speed - sprintRate) > 0.01 then
		sprintTrack:AdjustSpeed(sprintRate)
	end
	-- Ayunan badan dan senjata mengikuti langkah; klip Carry sama panjang dengan Sprint
	local carryTrack = if sprinting and fast then animator:GetTrackByAnimationId(Animations[hold]) else nil
	if carryTrack and sprintTrack then
		local offset = math.abs(carryTrack.TimePosition - sprintTrack.TimePosition)
		if math.min(offset, sprintTrack.Length - offset) > 0.05 then
			carryTrack.TimePosition = sprintTrack.TimePosition
		end
	end

	-- Badan atas "...Walk" selalu sefase dengan kaki yang sedang tampil: sprint, langkah menyamping, atau jalan
	if hold:sub(-4) == "Walk" and not grounded then
		-- Di udara ayunan melambat dan tiba di fase mendarat bersamaan dengan kaki
		local track = animator:GetTrackByAnimationId(Animations[hold])
		if track and track.Length > 0 then
			local left = ((LEAP_CONTACT[base] or 0) - track.TimePosition / track.Length) % 1
			local rate = if left > 0.75 or not LEAP_CONTACT[base] then 0.05 else left * track.Length / math.max(0.05, LEAP_AIR_TIME - leapTime)
			if math.abs(track.Speed - rate) > 0.05 then
				track:AdjustSpeed(rate)
			end
		end
	elseif hold:sub(-4) == "Walk" then
		local legs = if fast then sprintTrack elseif step ~= "" then animator:GetTrackByAnimationId(Animations[step]) else baseTrack
		local track = animator:GetTrackByAnimationId(Animations[hold])
		if legs and track and legs.Length > 0 and track.Length > 0 then
			local wanted = legs.TimePosition / legs.Length
			local offset = math.abs(track.TimePosition / track.Length - wanted)
			if math.min(offset, 1 - offset) > 0.06 then
				track.TimePosition = wanted * track.Length
			end
			local rate = legs.Speed * track.Length / legs.Length
			if math.abs(track.Speed - rate) > 0.02 then
				track:AdjustSpeed(rate)
			end
		end
	end

	local aimPitch = math.clamp(math.deg(math.asin(math.clamp(cameraLook.Y, -1, 1))), 1 - AIM_CLIP_PITCH, AIM_CLIP_PITCH - 1)
	local gunRaised = raised and gunConfig and not rolling
	if raised and gunConfig then
		local recoil = gunConfig.Handling.RecoilVertical
		local sinceShot = now - (nextAttackAt - 60 / gunConfig.RoundsPerMinute)
		local kick = math.clamp(1 - sinceShot / KICK_TIME, 0, 1)
		aimPitch = math.min(aimPitch + kick * KICK_PITCH * recoil, AIM_CLIP_PITCH - 1)
		Combat.PoseAim(animator, hold, aimPitch, deltaTime)
		Combat.PoseKick(animator, if gunRaised then hold else "", aimPitch, sinceShot, recoil)
	else
		Combat.PoseKick(animator, "", 0, KICK_TIME, 0)
	end

	-- Mendarat: lutut menekuk, lebih ringan saat sambil bergerak supaya langkah tidak terputus
	local airTime = humanoid:GetAttribute("AirTime") or 0
	if onFloor or seated or rolling then
		if airTime > LAND_AIR_TIME and grounded and not (rolling or crouching) then
			local clip = if moving and leap == "JumpLeft" then "LandLeft" elseif moving and leap == "JumpRight" then "LandRight" else "Land"
			setPlaying(animator, clip, true, 0.1, if clip ~= "Land" then (if fast then 0.6 else 1) elseif moving then 0.4 else 1)
			local track = animator:GetTrackByAnimationId(Animations[clip])
			if track and clip ~= "Land" then
				track:AdjustSpeed(if fast then 1.29 else math.clamp(humanoid.WalkSpeed / WALK_CLIP_SPEED, 0.6, 1.3)) -- seirama dengan siklus kaki
			end
		end
		airTime = 0
	else
		airTime += deltaTime
		-- Melompat bukan tersandung: di puncak lompatan jangan dianggap menapak lagi
		if root.AssemblyLinearVelocity.Y > 6 then
			airTime = math.max(airTime, GROUND_GRACE)
		end
	end
	humanoid:SetAttribute("AirTime", airTime)

	-- Hanya untuk tampilan, jadi di Humanoid supaya tidak memakai jatah attribute HumanoidRootPart; dibulatkan supaya jarang dikirim
	humanoid:SetAttribute("AimPitch", math.round(aimPitch))
	-- Di mobil tangan kiri lepas dari pistol: pengemudi memegang setir, dan penumpang tidak muat berdua tangan saat membidik ke samping
	local oneHandedSeat = seated and reloadEndsAt == 0
		and ((humanoid.SeatPart :: BasePart).Name == "DriverSeat" or (raised and math.abs(humanoid:GetAttribute("AimYaw")) > ONE_HANDED_YAW))
	humanoid:SetAttribute("OneHanded", (sprinting and not carrying) or oneHandedSeat)

	-- Tombol lompat dipakai untuk roll selama aim
	humanoid.JumpHeight = if aiming or rolling or crouching then 0 else jumpHeight

	local hipHeight = humanoid:GetAttribute("StandHipHeight") - (if crouching then CROUCH_DROP else 0)
	local hipStep = CROUCH_DROP / CROUCH_TIME * deltaTime
	humanoid.HipHeight += math.clamp(hipHeight - humanoid.HipHeight, -hipStep, hipStep)

	local walkSpeed = if rolling
		then rollSpeed
		elseif coastSpeed > 0 then coastSpeed
		elseif crouching then Rules.Player.CrouchWalkSpeed
		elseif aiming then Rules.Player.AimWalkSpeed
		elseif tired then Rules.Player.TiredSprintSpeed
		elseif held("SprintAction") and not shooting then Rules.Player.SprintSpeed
		else Rules.Player.WalkSpeed
	local speedStep = Rules.Player.Acceleration * deltaTime
	humanoid.WalkSpeed = if rolling or coastSpeed > 0 then walkSpeed
		elseif not moving then START_SPEED
		else humanoid.WalkSpeed + math.clamp(walkSpeed - humanoid.WalkSpeed, -speedStep, speedStep)
	-- Kecepatan sebenarnya, bukan WalkSpeed: ketukan singkat atau menabrak tembok tidak membuat pemain meluncur. Dibulatkan supaya jarang dikirim.
	local actualSpeed = math.round((root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude)
	humanoid:SetAttribute("Coast", if coastSpeed > 0 then move * coastSpeed
		-- Pada laju normal memakai WalkSpeed: pembulatan laju sebenarnya bisa berbeda satu angka di client dan server, dan itu memicu koreksi
		elseif canCoast and moving then move.Unit * (if actualSpeed >= humanoid.WalkSpeed * 0.6 then humanoid.WalkSpeed else math.min(humanoid.WalkSpeed, actualSpeed))
		else Vector3.zero)
	root:SetAttribute("Aiming", aiming)
	root:SetAttribute("Slot", slot)
	root:SetAttribute("Item", item)
	simulateMelee(player, character, root, animator, slot == "Melee" and item == "", held("FireAction"), planted)
	if slot == "" or slot == "Melee" then
		root:SetAttribute("ReloadEndsAt", reloadEndsAt)
		return
	end

	local weapon = Weapons[root:GetAttribute(slot) :: string]
	local handling = weapon.Handling :: Weapons.Handling
	local ammo = root:GetAttribute(slot .. "Ammo") :: number
	local nextShotAt = root:GetAttribute("NextShotAt") :: number

	if reloadEndsAt > 0 and now >= reloadEndsAt then
		ammo = weapon.MagazineSize
		reloadEndsAt = 0
	end
	local wantsReload = pressed("ReloadAction") or ammo == 0
	if wantsReload and item == "" and reloadEndsAt == 0 and ammo < weapon.MagazineSize then
		reloadEndsAt = now + handling.ReloadTime
	end

	if held("FireAction") and canAim and not rolling and item == "" and reloadEndsAt == 0 and now >= nextShotAt then
		ammo -= 1
		-- Sisa waktu antar langkah dibawa, supaya rata-rata peluru/menit tepat
		nextShotAt = math.max(nextShotAt, now - deltaTime) + 60 / weapon.RoundsPerMinute
		fire(player, character, root, weapon, handling)
	end

	root:SetAttribute("ReloadEndsAt", reloadEndsAt)
	root:SetAttribute("NextShotAt", nextShotAt)
	root:SetAttribute(slot .. "Ammo", ammo)
end

----------------------------------------------------------------------
-- Persiapan di server, di luar simulasi
----------------------------------------------------------------------

local function setShown(model: Instance, shown: boolean)
	if model:GetAttribute("Shown") == shown then
		return
	end
	model:SetAttribute("Shown", shown)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			-- Sebagian part memang transparan (Root, kaca scope), jadi nilai aslinya disimpan
			local original = part:GetAttribute("Transparency") or part.Transparency
			part:SetAttribute("Transparency", original)
			part.Transparency = if shown then original else 1
		end
	end
end

-- Warna skin yang dipasang pemain di senjata itu (diisi ServerScriptService/PlayerData); nil = warna asli
function Combat.SkinColor(owner: Player, weapon: string): Color3?
	local skins = owner:FindFirstChild("Skins")
	local folder = skins and skins:FindFirstChild(weapon)
	return if folder then folder:GetAttribute("Color") :: Color3? else nil
end

function Combat.PaintWeapon(model: Model, color: Color3?)
	for _, item in model:GetDescendants() do
		if color and item:IsA("SurfaceAppearance") and (item.Parent :: Instance).Name ~= "MagRounds" then
			item.Color = color
		end
	end
end

-- Mengganti senjata di satu slot; hanya di server. name harus sudah divalidasi pemanggil.
function Combat.SetWeapon(character: Model, slot: "Primary" | "Secondary" | "Melee", name: string)
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	local folder = character:FindFirstChild("Weapons") or Instance.new("Folder")
	folder.Name = "Weapons"
	local old = root:GetAttribute(slot)
	local oldModel = old and folder:FindFirstChild(old)
	if oldModel then
		oldModel:Destroy()
	end

	local model = ReplicatedStorage.WeaponModels[name]:Clone()
	local owner = Players:GetPlayerFromCharacter(character)
	Combat.PaintWeapon(model, if owner then Combat.SkinColor(owner, name) else nil)
	setShown(model, false)
	local body = model:FindFirstChild("Root") :: BasePart
	local hand = character:WaitForChild("RightHand") :: BasePart
	local weld = Instance.new("Weld")
	weld.Part0 = hand
	weld.Part1 = body
	weld.C0 = (hand:WaitForChild("RightGripAttachment") :: Attachment).CFrame
	weld.C1 = (body:FindFirstChild("GripRight") :: Attachment).CFrame
	-- Model harus sudah di tangan dan di workspace sebelum disambung; kalau tidak, part dengan WeldConstraint tertinggal
	model:PivotTo(hand.CFrame * weld.C0 * weld.C1:Inverse() * body.CFrame:ToObjectSpace(model:GetPivot()))
	folder.Parent = character
	model.Parent = folder
	weld.Parent = body

	root:SetAttribute(slot, name)
	if slot ~= "Melee" then
		root:SetAttribute(slot .. "Ammo", Weapons[name].MagazineSize)
	end
	root:SetAttribute("ReloadEndsAt", 0)
end

local function onTargetAdded(model: Instance)
	local root = model:FindFirstChild("HumanoidRootPart")
	if root then
		history[model] = {}
		root:SetAttribute("Health", Rules.Player.MaxHealth)
		root:SetAttribute("Vest", Rules.Player.MaxVest)
	end
end

local function resizeLimb(limb: BasePart, scale: Vector3)
	limb.Size *= scale
	for _, child in limb:GetChildren() do
		if child:IsA("Attachment") then
			child.Position *= scale
		end
	end
end

local function onCharacterAdded(character: Model)
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	-- StarterPlayer.NameDisplayDistance = 0 tidak berlaku bagi penonton tanpa badan (podium, menunggu respawn)
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	-- Sebelum senjata dipasang, karena sambungannya memakai letak RightGripAttachment
	for _, side in { "Left", "Right" } do
		resizeLimb(character:WaitForChild(side .. "LowerArm") :: BasePart, Avatar.LowerArmScale)
		resizeLimb(character:WaitForChild(side .. "Hand") :: BasePart, Avatar.HandScale)
	end
	-- Dimuat dari awal supaya animasi pertama tidak terlambat
	local animator = humanoid:WaitForChild("Animator") :: Animator
	for _, animation in animations do
		animator:LoadAnimation(animation)
	end

	humanoid:SetAttribute("StandHipHeight", humanoid.HipHeight)
	humanoid:SetAttribute("Coast", Vector3.zero)
	-- Mendorong badan saat roll dan langkah susulan. Tanpa tombol arah Humanoid mengerem sampai diam tiap langkah
	-- fisika, dan itu tidak bisa dibatalkan dengan Humanoid:Move atau menulis kecepatan.
	local glide = Instance.new("LinearVelocity")
	glide.Name = "Glide"
	glide.Attachment0 = root:WaitForChild("RootAttachment") :: Attachment
	glide.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	glide.PrimaryTangentAxis, glide.SecondaryTangentAxis = Vector3.xAxis, Vector3.zAxis
	glide.MaxForce = root.AssemblyMass * GLIDE_ACCELERATION
	glide.Enabled = false
	glide.Parent = root
	humanoid:SetAttribute("Energy", FULL_ENERGY) -- sebelum Turn, karena simulasi mulai setelah Turn ada
	local turn = Instance.new("AlignOrientation")
	turn.Name = "Turn"
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = root:WaitForChild("RootAttachment") :: Attachment
	turn.MaxTorque = math.huge
	turn.Responsiveness = 200
	turn.CFrame = root.CFrame.Rotation
	turn.Parent = root

	-- Tangan kiri mengikuti GripLeft senjata yang dipegang, jadi satu pose cukup untuk semua primary
	local leftHandIK = Instance.new("IKControl")
	leftHandIK.Name = "LeftHandIK"
	leftHandIK.ChainRoot = character:WaitForChild("LeftUpperArm")
	leftHandIK.EndEffector = character:WaitForChild("LeftHand")
	Combat.SetLeftGrip(leftHandIK, false)
	leftHandIK.SmoothTime = 0
	leftHandIK.Enabled = false
	leftHandIK.Parent = humanoid

	local attributes: { [string]: any } = {
		Slot = "",
		Buttons = 0,
		Aiming = false,
		Item = "",
		ItemEndsAt = 0,
		ReloadEndsAt = 0,
		NextShotAt = 0,
		MeleeCount = 0,
		MeleeHitAt = 0,
		RollEndsAt = 0,
		RollDirection = Vector3.zAxis,
		RollClip = "RollForward",
		RecoilPitch = 0,
		ShotCount = 0,
		ShotAt = Vector3.zero,
	}
	for name, value in attributes do
		root:SetAttribute(name, value)
	end
	Combat.SetWeapon(character, "Primary", Rules.DefaultLoadout.Primary)
	Combat.SetWeapon(character, "Secondary", Rules.DefaultLoadout.Secondary)
	Combat.SetWeapon(character, "Melee", Rules.DefaultLoadout.Melee)
	character:AddTag(TAG) -- terakhir: Health dipasang di sini dan menandai karakter siap
end

Combat.SetupCharacter = onCharacterAdded -- untuk bot, yang bukan Player

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end
end

-- Ledakan mobil: tembok menahan, vest menyerap dulu
local function onCarExploded(car: Instance, chassis: BasePart)
	if outsideCombat() then
		return
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = CollectionService:GetTagged(TAG)
	params:AddToFilter(car)
	params.RespectCanCollide = true
	local center = chassis.Position + Vector3.yAxis
	for _, model in CollectionService:GetTagged(TAG) do
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or (root:GetAttribute("Health") or 0) <= 0 then
			continue
		end
		local offset = root.Position - center
		local share = if Combat.CarOf(model :: Model) == car then 1 else 1 - offset.Magnitude / Vehicles.Explosion.Radius
		if share > 0 and (share == 1 or not workspace:Raycast(center, offset, params)) then
			local health, vest = Combat.ApplyDamage(root:GetAttribute("Health") :: number, root:GetAttribute("Vest") :: number, Vehicles.Explosion.Damage * share)
			root:SetAttribute("Health", health)
			root:SetAttribute("Vest", vest)
		end
	end
end

local function record(model: Instance, cframe: CFrame)
	local now = time()
	local samples = history[model]
	table.insert(samples, { Time = now, CFrame = cframe })
	while samples[1].Time < now - Rules.MaxLagCompensation - 0.1 do
		table.remove(samples, 1)
	end
end

local function afterStep()
	for _, car in CollectionService:GetTagged(Vehicle.Tag) do
		local chassis = car:FindFirstChild("Chassis") :: BasePart?
		if chassis then
			history[car] = history[car] or {}
			record(car, chassis.CFrame)
		end
	end
	for _, model in CollectionService:GetTagged(TAG) do
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if not (root and humanoid and history[model]) then
			continue
		end
		record(model, root.CFrame)

		if humanoid.Health <= 0 then
			root:SetAttribute("Health", 0) -- mati di luar combat, misalnya reset karakter
		else
			humanoid.Health = root:GetAttribute("Health") :: number
		end

		local weapons = model:FindFirstChild("Weapons")
		if weapons then
			local slot = root:GetAttribute("Slot") :: string
			local equipped = slot ~= "" and root:GetAttribute(slot)
			local leftGrip: Instance? = nil
			for _, weapon in weapons:GetChildren() do
				setShown(weapon, weapon.Name == equipped)
				if weapon.Name == equipped then
					leftGrip = weapon:FindFirstChild("GripLeft", true)
				end
			end
			local leftHandIK = humanoid:FindFirstChild("LeftHandIK") :: IKControl?
			if leftHandIK then
				leftHandIK.Target = leftGrip
				Combat.SetLeftGrip(leftHandIK, slot == "Primary")
				leftHandIK.Enabled = leftGrip ~= nil and not humanoid:GetAttribute("OneHanded")
			end
		end
	end
end

-- CATATAN (badan beku saat mati, 2026-12-30): begitu sendinya lepas, bagian badan berhenti ditebak client dan tidak ikut digerakkan server,
-- jadi mayat berdiri kaku di layar padahal di server sudah roboh. Ditebak lagi = ragdoll di layar sama dengan di server.
local function showRagdoll(character: Instance)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root then
		return
	end
	root:GetAttributeChangedSignal("Health"):Connect(function()
		if (root:GetAttribute("Health") or 0) > 0 then
			return
		end
		for _, part in character:GetChildren() do
			if part:IsA("BasePart") then
				RunService:SetPredictionMode(part, Enum.PredictionMode.On)
			end
		end
	end)
end

-- CATATAN (tombol tersangkut saat buka menu, 2026-12-30): menu cukup memasang attribute MenuOpen. Jangan mematikan GameplayContext atau
-- InputAction di client: server tidak diberi tahu tombolnya lepas, jadi terus menembak sampai magazen habis.
local function sendInputBlocks()
	local player = Players.LocalPlayer :: Player
	local context = player:WaitForChild("GameplayContext")
	local menu, cursor = context:WaitForChild("MenuAction") :: InputAction, context:WaitForChild("CursorAction") :: InputAction
	local function send()
		menu:Fire(player:GetAttribute("MenuOpen") == true or player:GetAttribute("Cinematic") == true)
		cursor:Fire(player:GetAttribute("CursorFree") == true)
	end
	for _, name in { "MenuOpen", "Cinematic", "CursorFree" } do
		player:GetAttributeChangedSignal(name):Connect(send)
	end
	send()
end

function Combat.Start()
	if not RunService:IsServer() then
		task.spawn(sendInputBlocks)
		local list: { Instance } = {}
		for _, animation in animations do
			table.insert(list, animation)
		end
		task.spawn(ContentProvider.PreloadAsync, ContentProvider, list)
		CollectionService:GetInstanceAddedSignal(TAG):Connect(showRagdoll)
		for _, character in CollectionService:GetTagged(TAG) do
			task.spawn(showRagdoll, character)
		end
		return
	end
	Vehicle.OnExplode = onCarExploded
	CollectionService:GetInstanceAddedSignal(TAG):Connect(onTargetAdded)
	for _, tag in { TAG, Vehicle.Tag } do
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(model)
			history[model] = nil
		end)
	end
	for _, model in CollectionService:GetTagged(TAG) do
		onTargetAdded(model)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	RunService.PostSimulation:Connect(afterStep)
end

return Combat
