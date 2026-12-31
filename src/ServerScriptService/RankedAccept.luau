--!strict
-- Ranked: semua pemain harus menekan ACCEPT sebelum match dimulai (GDD: Matchmaking). Pemainnya bisa tersebar di beberapa server
-- Lobby, jadi tiap server menulis jumlah yang menerima ke MemoryStore dan menunggu sampai lengkap.
-- Attribute pemain: AcceptUntil (batas waktu menekan), AcceptCount (yang sudah menerima di semua server), Accepted.

local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Config.Rules)

local POLL = 1.5 -- detik
local GRACE = 5 -- detik setelah batas waktu, supaya jawaban terakhir dari server lain sempat terbaca oleh semua server

local remote = Instance.new("RemoteEvent")
remote.Name = "AcceptMatch"
remote.Parent = ReplicatedStorage.Remotes
remote.OnServerEvent:Connect(function(player: Player)
	local deadline = player:GetAttribute("AcceptUntil")
	if deadline and os.time() <= deadline then
		player:SetAttribute("Accepted", true)
	end
end)

-- true = semua pemain di semua server menerima. Attribute Accepted dibiarkan, untuk melihat siapa yang tidak menerima
return function(id: string, players: { Player }, deadline: number): boolean
	local map = MemoryStoreService:GetHashMap("RankedAccept")
	local key, needed = tostring(players[1].UserId), Rules.TeamSize * 2
	for _, player in players do
		player:SetAttribute("Accepted", nil)
		player:SetAttribute("AcceptUntil", deadline)
	end
	local sent, total = 0, 0
	while total < needed and os.time() < deadline + GRACE do
		local mine = 0
		for _, player in players do
			if player.Parent == Players and player:GetAttribute("Accepted") then
				mine += 1
			end
		end
		local ok, message = pcall(function()
			local counts: any
			if mine > sent then
				counts = map:UpdateAsync(id, function(old: any)
					old = old or {}
					old[key] = mine
					return old
				end, 60)
				sent = mine
			else
				counts = map:GetAsync(id)
			end
			total = 0
			for _, count in counts or {} do
				total += count
			end
		end)
		if not ok then
			warn(`Accept check failed: {message}`)
		end
		for _, player in players do
			player:SetAttribute("AcceptCount", total)
		end
		if total < needed then
			task.wait(POLL)
		end
	end
	for _, player in players do
		player:SetAttribute("AcceptUntil", nil)
		player:SetAttribute("AcceptCount", nil)
	end
	return total >= needed
end
