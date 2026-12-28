--!strict
-- SEMENTARA, hanya untuk testing: ganti senjata bebas.
-- Hapus bersama Controllers/TestWeaponMenu saat fase persiapan ronde dibuat.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Combat = require(ReplicatedStorage.Simulation.Combat)
local Weapons = require(ReplicatedStorage.Config.Weapons)

local remote = Instance.new("RemoteEvent")
remote.Name = "TestSelectWeapon"
remote.Parent = ReplicatedStorage.Remotes

local picks: { [Player]: { [string]: string } } = {} -- senjata pilihan per slot

remote.OnServerEvent:Connect(function(player: Player, name: unknown)
	local weapon = if typeof(name) == "string" then Weapons[name] else nil
	if not weapon then
		return
	end
	picks[player] = picks[player] or {}
	picks[player][weapon.Slot] = name :: string
	local character = player.Character
	if character and character:HasTag(Combat.Tag) then
		Combat.SetWeapon(character, weapon.Slot, name :: string)
	end
end)

-- Pilihan tetap dipakai setelah respawn
CollectionService:GetInstanceAddedSignal(Combat.Tag):Connect(function(character)
	local player = Players:GetPlayerFromCharacter(character :: Model)
	for slot, name in player and picks[player] or {} do
		Combat.SetWeapon(character :: Model, slot :: any, name)
	end
end)
Players.PlayerRemoving:Connect(function(player)
	picks[player] = nil
end)
