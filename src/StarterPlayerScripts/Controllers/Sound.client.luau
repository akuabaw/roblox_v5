--!strict
-- Suara semua pemain, dimainkan lokal di tiap client. Hanya membaca attribute simulasi.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local TAG = require(ReplicatedStorage.Simulation.Combat).Tag
local Rules = require(ReplicatedStorage.Config.Rules)
local SoundConfig = require(ReplicatedStorage.Config.Sounds)
local Weapons = require(ReplicatedStorage.Config.Weapons)

local player = Players.LocalPlayer

-- Matikan suara karakter bawaan Roblox (langkah, lompat, jatuh); script kosong bernama sama tidak menggantikannya
local defaultSounds = player:WaitForChild("PlayerScripts"):WaitForChild("RbxCharacterSounds", 10) :: LocalScript?
if defaultSounds then
	defaultSounds.Enabled = false
end

type Voices = { Players: { AudioPlayer }, Next: number }
type State = {
	Voices: { [string]: Voices },
	Shots: number,
	Toughness: number, -- HP + vest
	Reload: number, -- progress terakhir
	Position: Vector3,
	Travel: number,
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

local function onFloor(model: Instance, root: BasePart): boolean
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { model }
	params.RespectCanCollide = true
	return workspace:Raycast(root.Position, Vector3.new(0, -4, 0), params) ~= nil
end

local function footsteps(model: Instance, root: BasePart, state: State, deltaTime: number)
	local moved = (root.Position - state.Position) * Vector3.new(1, 0, 1)
	state.Position = root.Position
	local speed = moved.Magnitude / deltaTime
	if speed < 2 or speed > 100 or time() < (root:GetAttribute("RollEndsAt") or 0) then -- diam, teleport, atau roll
		state.Travel = SoundConfig.Stride / 2
		return
	end
	state.Travel += moved.Magnitude
	if state.Travel < SoundConfig.Stride then
		return
	end
	state.Travel %= SoundConfig.Stride
	local left, right = model:FindFirstChild("LeftFoot") :: BasePart?, model:FindFirstChild("RightFoot") :: BasePart?
	if left and right and onFloor(model, root) then
		local volume = math.clamp(speed / Rules.Player.SprintSpeed, 0.2, 1)
		if model == player.Character then
			volume *= SoundConfig.OwnFootstepVolume
		end
		play(state.Voices, "Footstep", if left.Position.Y < right.Position.Y then left else right, 1, volume)
	end
end

local function update(model: Instance, root: BasePart, deltaTime: number)
	local shots = root:GetAttribute("ShotCount") or 0
	local toughness = toughnessOf(root)
	local state = states[model]
	if not state then
		for _, child in root:GetChildren() do
			if child:IsA("Sound") then -- sempat dibuat sebelum script bawaan dimatikan
				child:Destroy()
			end
		end
		states[model] = {
			Voices = {},
			Shots = shots,
			Toughness = toughness,
			Reload = 0,
			Position = root.Position,
			Travel = 0,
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
			play(state.Voices, config.Echo or "ShotEcho", hand, config.Pitch)
		end
	end

	local endsAt = root:GetAttribute("ReloadEndsAt") or 0
	local progress = 0
	if weapon and endsAt > 0 then
		progress = 1 - (endsAt - time()) / (Weapons[weapon].Handling :: Weapons.Handling).ReloadTime
	end
	if state.Reload < SoundConfig.ReloadAt and progress >= SoundConfig.ReloadAt then
		play(state.Voices, "Reload", hand)
	end
	state.Reload = progress

	if toughness < state.Toughness then
		play(state.Voices, "BodyHit", model:FindFirstChild("UpperTorso"))
	end
	state.Toughness = toughness

	if toughness > 0 then
		footsteps(model, root, state, deltaTime)
	end
end

RunService.RenderStepped:Connect(function(deltaTime)
	for _, model in CollectionService:GetTagged(TAG) do
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			update(model, root, deltaTime)
		end
	end
end)

local ownVoices: { [string]: Voices } = {} -- 2D, tetap ada setelah respawn
player:GetAttributeChangedSignal("HitCount"):Connect(function()
	play(ownVoices, "HitConfirm", SoundService)
end)

CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(model)
	states[model] = nil
end)
