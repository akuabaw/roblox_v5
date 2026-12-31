--!strict
-- Suara tempur semua pemain dan mesin mobil, dimainkan lokal di tiap client. Hanya membaca attribute simulasi.
-- Langkah, lompat, dan jatuh memakai suara bawaan Roblox (RbxCharacterSounds).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local TAG = require(ReplicatedStorage.Simulation.Combat).Tag
local CAR_TAG = require(ReplicatedStorage.Simulation.Vehicle).Tag
local SoundConfig = require(ReplicatedStorage.Config.Sounds)
local Reload = require(ReplicatedStorage.Config.Reload)
local Vehicles = require(ReplicatedStorage.Config.Vehicles)

local player = Players.LocalPlayer

type Voices = { Players: { AudioPlayer }, Next: number }
type State = {
	Voices: { [string]: Voices },
	Shots: number,
	Toughness: number, -- HP + vest
	Reload: number, -- progress terakhir
}
local states: { [Instance]: State } = {}

local function wire(source: Instance, target: Instance)
	local new = Instance.new("Wire")
	new.SourceInstance = source
	new.TargetInstance = target
	new.Parent = source
end

local output = Instance.new("AudioDeviceOutput")
output.Parent = SoundService

local function createVoices(sound: SoundConfig.Sound, parent: Instance): Voices
	local target: Instance = output
	if sound.Rolloff then
		local emitter = Instance.new("AudioEmitter")
		emitter:SetDistanceAttenuation(sound.Rolloff)
		emitter.Parent = parent
		target = emitter
	end
	if sound.LowPass then
		local filter = Instance.new("AudioFilter")
		filter.FilterType = Enum.AudioFilterType.Lowpass12dB
		filter.Frequency = sound.LowPass
		filter.Parent = parent
		wire(filter, target)
		target = filter
	end
	local voices: Voices = { Players = {}, Next = 1 }
	for _ = 1, sound.Voices do
		local audio = Instance.new("AudioPlayer")
		audio.Asset = sound.Asset
		audio.Parent = parent
		wire(audio, target)
		table.insert(voices.Players, audio)
	end
	return voices
end

local function play(owned: { [string]: Voices }, name: string, parent: Instance?, pitch: number?, volume: number?)
	local sound = SoundConfig.Sounds[name]
	if sound.Asset == "" or not parent then
		return
	end
	local key = parent.Name .. name
	local voices = owned[key]
	if not voices then
		voices = createVoices(sound, parent)
		owned[key] = voices
	end
	local audio = voices.Players[voices.Next]
	voices.Next = voices.Next % #voices.Players + 1
	audio.PlaybackSpeed = (pitch or 1) * (1 + (math.random() * 2 - 1) * sound.PitchVariation)
	audio.Volume = sound.Volume * (volume or 1)
	audio.TimePosition = 0
	audio:Play()
end

local function toughnessOf(root: BasePart): number
	return (root:GetAttribute("Health") or 0) + (root:GetAttribute("Vest") or 0)
end

local function update(model: Instance, root: BasePart)
	local shots = root:GetAttribute("ShotCount") or 0
	local toughness = toughnessOf(root)
	local state = states[model]
	if not state then
		states[model] = {
			Voices = {},
			Shots = shots,
			Toughness = toughness,
			Reload = 0,
		}
		return
	end

	local slot = root:GetAttribute("Slot") or ""
	local weapon = if slot ~= "" then root:GetAttribute(slot) else nil
	local hand = model:FindFirstChild("RightHand")

	if shots > state.Shots then -- setelah rollback count bisa turun sebentar; jangan ulangi suaranya
		state.Shots = shots
		local config = weapon and SoundConfig.Weapons[weapon]
		if config then
			play(state.Voices, config.Shot, hand, config.Pitch)
			if SoundConfig.EchoEnabled and config.Echo ~= false then
				play(state.Voices, config.Echo or "ShotEcho", hand, config.Pitch)
			end
		end
	end

	-- Bunyi saat magazin masuk, dan lebih tajam saat kokang atau slide menutup
	local stage, spec, empty = Reload.Of(root)
	if stage and spec then
		if state.Reload < spec.Seat - 0.02 and stage >= spec.Seat - 0.02 then
			play(state.Voices, "Reload", hand)
		elseif empty and state.Reload < spec.Release and stage >= spec.Release then
			play(state.Voices, "Reload", hand, 1.35, 0.8)
		end
	end
	state.Reload = stage or 0

	if toughness < state.Toughness then
		play(state.Voices, "BodyHit", model:FindFirstChild("UpperTorso"))
	end
	state.Toughness = toughness
end

-- Mesin semua mobil menyala, juga yang kosong, sampai mobilnya hancur
type Engine = { Idle: AudioPlayer, Drive: AudioPlayer?, Power: number, Speed: number }
local engines: { [Instance]: Engine } = {} -- bukan tabel lemah: catatannya bisa dibuang selagi mobilnya ada, lalu suaranya bertumpuk

local function updateEngine(car: Instance, chassis: BasePart, deltaTime: number)
	local settings = SoundConfig.Engine
	local on = (chassis:GetAttribute("Health") or 0) > 0
	local kind = car:GetAttribute("VehicleType") :: string
	local engine = engines[car]
	if not engine or engine.Idle.Parent ~= chassis then -- chassis bisa diganti streaming, dan suaranya ikut hilang
		if not on then
			return
		end
		local drive = settings.Drive[kind]
		engine = {
			Idle = createVoices(SoundConfig.Sounds[settings.Idle], chassis).Players[1],
			Drive = if drive then createVoices(SoundConfig.Sounds[drive], chassis).Players[1] else nil,
			Power = 0,
			Speed = 0,
		}
		engines[car] = engine
	end
	local follow = 1 - math.exp(-settings.Follow * deltaTime)
	engine.Power += ((if on then 1 else 0) - engine.Power) * follow
	engine.Speed += (chassis.AssemblyLinearVelocity.Magnitude - engine.Speed) * follow
	local moving = if engine.Drive then math.clamp((engine.Speed - settings.Fade.Min) / (settings.Fade.Max - settings.Fade.Min), 0, 1) else 0
	local function set(audio: AudioPlayer, name: string, share: number, pitch: number)
		audio.Volume = SoundConfig.Sounds[name].Volume * share * engine.Power
		audio.PlaybackSpeed = pitch
		audio.Looping = true
		local audible = engine.Power > 0.01
		if audible ~= audio.IsPlaying then
			if audible then
				audio:Play()
			else
				audio:Stop()
			end
		end
	end
	-- cos dan sin: jumlah kerasnya tetap sama selama berganti
	set(engine.Idle, settings.Idle, math.cos(moving * math.pi / 2), 1)
	if engine.Drive then
		local pace = math.min(1, engine.Speed / Vehicles.Types[kind].MaxSpeed)
		set(engine.Drive, settings.Drive[kind], math.sin(moving * math.pi / 2), settings.Pitch.Min + (settings.Pitch.Max - settings.Pitch.Min) * pace)
	end
end

RunService.RenderStepped:Connect(function(deltaTime)
	for _, car in CollectionService:GetTagged(CAR_TAG) do
		local chassis = car:FindFirstChild("Chassis") :: BasePart?
		if chassis then
			updateEngine(car, chassis, deltaTime)
		end
	end
	for _, model in CollectionService:GetTagged(TAG) do
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			update(model, root)
			local died = root:FindFirstChild("Died")
			if died and died:IsA("Sound") then
				died.Volume = 0 -- suara mati bawaan Roblox
			end
		end
	end
end)

local ownVoices: { [string]: Voices } = { -- 2D, tetap ada setelah respawn
	-- Dimuat dari awal supaya yang pertama tidak telat bunyi
	[SoundService.Name .. "Death"] = createVoices(SoundConfig.Sounds.Death, SoundService),
	[SoundService.Name .. "BulletHit"] = createVoices(SoundConfig.Sounds.BulletHit, SoundService),
}
player:GetAttributeChangedSignal("ShotDeaths"):Connect(function()
	play(ownVoices, "Death", SoundService)
end)
player:GetAttributeChangedSignal("HitCount"):Connect(function()
	if not player:GetAttribute("LastHitCar") then -- suara kena badan tidak cocok untuk mobil
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		play(ownVoices, if root and root:GetAttribute("Slot") == "Melee" then "HitConfirm" else "BulletHit", SoundService)
	end
end)

CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(model)
	states[model] = nil
end)
CollectionService:GetInstanceRemovedSignal(CAR_TAG):Connect(function(car)
	engines[car] = nil
end)
