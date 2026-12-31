--!strict
-- Jumlah pemain online di semua server, Lobby dan Match (GDD: Ranked). Tiap server melaporkan jumlahnya ke MemoryStore; Lobby
-- menjumlahkannya ke attribute Workspace OnlineCount, dan RankedOpen = Ranked sedang dibuka. Diperiksa ServerScriptService/Queue.

local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ranked = require(ReplicatedStorage.Config.Ranked)

local BEAT = 15 -- detik antar laporan
local EXPIRE = 45 -- detik; laporan dari server yang mati hilang sendiri

local server = HttpService:GenerateGUID(false)
local inLobby = workspace:GetAttribute("WeaponZone") ~= nil

local function report()
	local count = #Players:GetPlayers()
	local servers = MemoryStoreService:GetSortedMap("OnlineServers")
	servers:SetAsync(server, count, EXPIRE, count)
	if not inLobby then
		return
	end
	-- Server teramai sebanyak syaratnya sudah cukup: tiap server berisi minimal satu pemain
	local total = 0
	for _, item in servers:GetRangeAsync(Enum.SortDirection.Descending, Ranked.OpenAt) do
		total += item.value
	end
	-- Terbuka atau tidaknya disimpan bersama, supaya di antara kedua batas itu semua Lobby tetap sama
	local open = false
	MemoryStoreService:GetHashMap("RankedOpen"):UpdateAsync("Open", function(old: any)
		open = total >= Ranked.OpenAt or (old == true and total >= Ranked.CloseBelow)
		return open
	end, EXPIRE * 2)
	workspace:SetAttribute("OnlineCount", total)
	workspace:SetAttribute("RankedOpen", open)
end

while true do
	local ok, message = pcall(report)
	if not ok then
		warn(`Online count failed: {message}`)
	end
	task.wait(BEAT)
end
