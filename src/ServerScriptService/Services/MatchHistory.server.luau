--!strict
-- Riwayat match untuk Profile di Lobby (Controllers/MatchHistory). Client hanya bisa membaca, dan hanya milik pemain di server ini;
-- yang mencatat adalah Match (Services/Round). Dikirim saat diminta, karena terlalu besar untuk attribute.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local PlayerData = require(ServerScriptService.PlayerData)

local COOLDOWN = 0.5 -- detik antar permintaan tiap pemain; menahan spam

local remote = Instance.new("RemoteFunction")
remote.Name = "MatchHistory" -- client: pemilik riwayat; dijawab { Casual, Ranked }, atau nil kalau ditolak atau datanya belum dimuat
remote.Parent = ReplicatedStorage.Remotes

local asked: { [Player]: number } = {}

local function copy(list: { PlayerData.HistoryEntry }): { any }
	local result = {}
	for index, entry in list do
		local sent: any = table.clone(entry)
		sent.Id = nil -- id server privat match itu; hanya untuk admin
		result[index] = sent
	end
	return result
end

remote.OnServerInvoke = function(player: Player, owner: unknown): any
	if os.clock() - (asked[player] or -math.huge) < COOLDOWN then
		return nil
	end
	asked[player] = os.clock()
	local data = if typeof(owner) == "Instance" and owner:IsA("Player") then PlayerData.Get(owner) else nil
	return if data then { Casual = copy(data.History.Casual), Ranked = copy(data.History.Ranked) } else nil
end

Players.PlayerRemoving:Connect(function(player)
	asked[player] = nil
end)
