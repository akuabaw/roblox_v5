--!strict
-- Suara peluru musuh yang lewat dekat kepala. Hanya di client; membaca attribute yang sudah ada: ShotCount dan ShotAt (ujung garis peluru).
-- Sama persis di Test Fire dan Test Ingame. Peluru yang mengenai kita dan peluru rekan setim tidak berbunyi.

local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Combat = require(ReplicatedStorage.Simulation.Combat)

local ASSET = "rbxassetid://71781011660623"
local VOLUME = 1
local FULL, RANGE = 1.5, 12 -- studs dari kepala: sedekat ini paling keras, sejauh ini tidak terdengar
local MIN_TRAVEL = 8 -- studs dari penembak; lebih dekat dari ini hanya terdengar tembakannya
local PITCH = 0.12 -- acak +-, supaya berondongan tidak terdengar sama
local VOICES, GAP = 5, 0.06 -- paling banyak sekaligus, dan jeda terpendek antar bunyi (detik)
local WAIT = 0.05 -- detik menunggu kabar apakah peluru itu ternyata mengenai kita
local SKIP, PEAK = 0.04, 0.078 -- detik awal file yang dilewati, lalu waktu sampai bunyinya paling keras
local SPEED = 110 -- studs/detik sumber suara bergerak melewati kepala
local EYE = Vector3.new(0, 1.5, 0)

local player = Players.LocalPlayer
local clock = os.clock

type Voice = { Audio: AudioPlayer, Point: Attachment, Offset: Vector3, Direction: Vector3, At: number }
local voices: { Voice } = {}

local function wire(source: Instance, target: Instance)
	local new = Instance.new("Wire")
	new.SourceInstance = source
	new.TargetInstance = target
	new.Parent = source
end
local preload: { Instance } = {}
for index = 1, VOICES do
	local point = Instance.new("Attachment")
	point.Name = "BulletFlyby"
	point.Parent = workspace.Terrain
	local emitter = Instance.new("AudioEmitter")
	emitter:SetDistanceAttenuation({ [0] = 1, [1000] = 1 }) -- keras pelannya dihitung sendiri dari jarak ke kepala
	emitter.Parent = point
	local audio = Instance.new("AudioPlayer")
	audio.Asset = ASSET
	audio.Parent = point
	wire(audio, emitter)
	voices[index] = { Audio = audio, Point = point, Offset = Vector3.zero, Direction = Vector3.zero, At = -9 }
	preload[index] = audio
end
task.spawn(function()
	ContentProvider:PreloadAsync(preload)
end)

local nextVoice, lastAt, hurtAt = 1, -9, -9
local toughness = 0
local shots: { [Instance]: number } = {}
CollectionService:GetInstanceRemovedSignal(Combat.Tag):Connect(function(model)
	shots[model] = nil
end)

local function isEnemy(model: Instance): boolean
	local other = Players:GetPlayerFromCharacter(model :: Model)
	if workspace:GetAttribute("WeaponZone") and other then
		return player:GetAttribute("InArena") == true and other:GetAttribute("InArena") == true
	end
	return not (player.Team and Combat.TeamOf(model) == player.Team.Name)
end

local function pass(offset: Vector3, direction: Vector3, distance: number)
	local firedAt = clock()
	task.wait(WAIT)
	if hurtAt >= firedAt - WAIT or clock() - lastAt < GAP then
		return
	end
	lastAt = clock()
	local voice = voices[nextVoice]
	nextVoice = nextVoice % VOICES + 1
	voice.Offset, voice.Direction, voice.At = offset, direction, clock()
	voice.Audio.PlaybackSpeed = 1 + (math.random() * 2 - 1) * PITCH
	voice.Audio.Volume = VOLUME * math.clamp((RANGE - distance) / (RANGE - FULL), 0, 1) ^ 1.5
	voice.Audio.TimePosition = SKIP
	voice.Audio:Play()
end

RunService.PreRender:Connect(function()
	local now = clock()
	local character = player.Character
	local own = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local alive = own ~= nil and (own:GetAttribute("Health") or 0) > 0
	local left = if own then (own:GetAttribute("Health") or 0) + (own:GetAttribute("Vest") or 0) else 0
	if left < toughness then
		hurtAt = now
	end
	toughness = left

	for _, model in CollectionService:GetTagged(Combat.Tag) do
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or model == character then
			continue
		end
		local count, last = root:GetAttribute("ShotCount") or 0, shots[model]
		shots[model] = math.max(count, last or 0)
		if not last or count <= last or not alive or not own or not isEnemy(model) then
			continue
		end
		local head = own.Position + EYE
		local start, finish = root.Position + EYE, root:GetAttribute("ShotAt") :: Vector3
		local line = finish - start
		if line.Magnitude < MIN_TRAVEL then
			continue
		end
		local direction = line.Unit
		local along = (head - start):Dot(direction)
		if along < MIN_TRAVEL or along > line.Magnitude then
			continue -- belum sampai, atau sudah berhenti di tembok sebelum melewati kita
		end
		local offset = start + direction * along - head
		if offset.Magnitude < RANGE then
			task.spawn(pass, offset, direction, offset.Magnitude)
		end
	end

	-- Sumber suara bergerak melewati kamera searah peluru, paling dekat tepat saat bunyinya paling keras
	local camera = (workspace.CurrentCamera :: Camera).CFrame.Position
	for _, voice in voices do
		local age = now - voice.At
		if age < 0.5 then
			voice.Point.WorldPosition = camera + voice.Offset + voice.Direction * (age - PEAK) * SPEED
		end
	end
end)
