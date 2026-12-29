--!strict
-- Pilih senjata: di match hanya saat Waiting dan Prep, di Lobby bebas (SEMENTARA, sampai loadout dibuat). Pilihannya tersimpan di data pemain.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Combat = require(ReplicatedStorage.Simulation.Combat)
local Weapons = require(ReplicatedStorage.Config.Weapons)
local PlayerData = require(ServerScriptService.PlayerData)

local remote = Instance.new("RemoteEvent")
remote.Name = "TestSelectWeapon"
remote.Parent = ReplicatedStorage.Remotes

-- Di match senjata hanya bisa diganti sebelum tempur
local function allowed(): boolean
	local state = workspace:GetAttribute("RoundState")
	return not state or state == "Waiting" or state == "Prep"
end

remote.OnServerEvent:Connect(function(player: Player, name: unknown)
	local weapon = if typeof(name) == "string" then Weapons[name] else nil
	if not weapon or not allowed() then
		return
	end
	PlayerData.Update(player, function(data)
		data.Loadout[weapon.Slot] = name :: string
	end)
	local character = player.Character
	if character and character:HasTag(Combat.Tag) then
		Combat.SetWeapon(character, weapon.Slot, name :: string)
	end
end)

-- Pilihan yang tersimpan dipasang tiap spawn. Kalau datanya baru selesai dimuat setelah spawn, semua senjata dipasang ulang
-- supaya skin-nya ikut; di tengah tempur itu menunggu ronde berikutnya
CollectionService:GetInstanceAddedSignal(Combat.Tag):Connect(function(character)
	local player = Players:GetPlayerFromCharacter(character :: Model)
	if not player then
		return
	end
	local late = false
	PlayerData.Update(player, function(data)
		local root = character:FindFirstChild("HumanoidRootPart")
		if not root or (late and not allowed()) then
			return
		end
		for _, slot in { "Primary", "Secondary", "Melee" } do
			local current, saved = root:GetAttribute(slot), data.Loadout[slot]
			local name = if saved and Weapons[saved] then saved else current
			if late or name ~= current then
				task.defer(Combat.SetWeapon, character :: Model, slot :: any, name) -- setelah attribute skin terisi
			end
		end
	end)
	late = true
end)
