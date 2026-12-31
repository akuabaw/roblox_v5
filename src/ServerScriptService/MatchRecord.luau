--!strict
-- Catatan match dari antrean di MemoryStore, supaya pemain yang keluar atau terputus bisa kembali (GDD: Matchmaking).
-- "MatchRoster", kunci id server privat: susunan tim dari Lobby (ServerScriptService/Queue) ditambah skor. Kalau semua pemain
-- keluar dan servernya tutup, server yang dibuka lagi dengan id yang sama melanjutkan dari skor ini, di map yang sama.
-- "ActiveMatch", kunci UserId: id server match yang masih berjalan. Dibaca Lobby untuk menawarkan REJOIN; ABANDON menghapusnya.
-- "RankedReturn", kunci UserId: kelompok yang kembali ke antrean depan karena match Ranked-nya batal. Dibaca Lobby.
-- Kosong saat dites di Studio; attribute Workspace "RosterId" menggantikan id server privat untuk mengetesnya.

local MemoryStoreService = game:GetService("MemoryStoreService")

local REFRESH = 60 -- detik antar pembaruan
local EXPIRE = 360 -- detik; setelah server tutup, REJOIN masih bisa 5 sampai 6 menit
local ATTEMPTS, RETRY_DELAY = 4, 1

local MatchRecord = {
	Id = "",
	Side = {} :: { [number]: string },
	Arrived = {} :: { [number]: boolean }, -- yang pernah masuk; kalau tidak ada saat match selesai, dicatat lose
	Size = 0,
	ScoreA = 0,
	ScoreB = 0,
	Round = 1,
	Ended = false,
	Map = nil :: string?, -- nil = ban map belum selesai
	Ranked = false,
	Started = false, -- Ranked: semua pemain sudah sampai, jadi yang tidak ada sejak ini dihitung keluar
	Roster = {} :: any, -- Ranked: juga Ratings, Placement, dan Groups (ServerScriptService/RankedResult)
}
local data: any = {}

local function request(action: () -> ()): boolean
	for _ = 1, ATTEMPTS do
		local ok, message = pcall(action)
		if ok then
			return true
		end
		warn(`Match record failed: {message}`)
		task.wait(RETRY_DELAY)
	end
	return false
end

local function save()
	request(function()
		MemoryStoreService:GetHashMap("MatchRoster"):SetAsync(MatchRecord.Id, data, EXPIRE)
	end)
end

local function forEachPlayer(action: (map: MemoryStoreHashMap, key: string) -> ())
	local map = MemoryStoreService:GetHashMap("ActiveMatch")
	for userId in MatchRecord.Side do
		task.spawn(request, function()
			action(map, tostring(userId))
		end)
	end
end

-- Hanya memperpanjang; catatan yang sudah dihapus lewat ABANDON tidak dibuat lagi
local function refresh()
	save()
	forEachPlayer(function(map, key)
		map:UpdateAsync(key, function(old: any)
			return if old == MatchRecord.Id and not MatchRecord.Ended then old else nil
		end, EXPIRE)
	end)
end

function MatchRecord.Load()
	MatchRecord.Id = workspace:GetAttribute("RosterId") or game.PrivateServerId
	if MatchRecord.Id == "" then
		return
	end
	request(function()
		data = MemoryStoreService:GetHashMap("MatchRoster"):GetAsync(MatchRecord.Id) or {}
	end)
	MatchRecord.Roster, MatchRecord.Ranked, MatchRecord.Started = data, data.Mode == "Ranked", data.Started == true
	for _, side in { "A", "B" } do
		for _, userId in data[side] or {} do
			MatchRecord.Side[userId] = side
			MatchRecord.Size += 1
		end
	end
	for _, userId in data.Arrived or {} do
		MatchRecord.Arrived[userId] = true
	end
	MatchRecord.Ended = data.Ended == true
	if MatchRecord.Ended then
		task.spawn(MatchRecord.Finish)
		return
	end
	if data.Round then -- server ini dibuka lagi
		MatchRecord.ScoreA, MatchRecord.ScoreB, MatchRecord.Round = data.ScoreA, data.ScoreB, data.Round
		MatchRecord.Map = data.Map
	else
		data.ScoreA, data.ScoreB, data.Round = 0, 0, 1
		forEachPlayer(function(map, key)
			map:SetAsync(key, MatchRecord.Id, EXPIRE)
		end)
	end
	task.spawn(function()
		while not MatchRecord.Ended do
			refresh()
			task.wait(REFRESH)
		end
	end)
end

-- Ikut tersimpan di penyimpanan berikutnya
function MatchRecord.Arrive(userId: number)
	if not MatchRecord.Arrived[userId] then
		MatchRecord.Arrived[userId] = true
		data.Arrived = data.Arrived or {}
		table.insert(data.Arrived, userId)
	end
end

function MatchRecord.Start()
	MatchRecord.Started, data.Started = true, true
	task.spawn(save)
end

-- Ranked: ada yang tidak sampai. Yang sudah di sini (here) kembali ke antrean bersama kelompoknya, dengan urutan lamanya
function MatchRecord.Cancel(here: { [number]: boolean })
	for _, group in data.Groups do
		local back = {}
		for _, userId in group.Players do
			if here[userId] then
				table.insert(back, userId)
			end
		end
		for _, userId in back do
			request(function()
				MemoryStoreService:GetHashMap("RankedReturn"):SetAsync(tostring(userId), { Players = back, At = group.At }, 120)
			end)
		end
	end
	MatchRecord.Finish()
end

function MatchRecord.SaveMap(name: string)
	MatchRecord.Map, data.Map = name, name
	if MatchRecord.Id ~= "" then
		task.spawn(save)
	end
end

function MatchRecord.Save(a: number, b: number, round: number)
	if MatchRecord.Id == "" then
		return
	end
	MatchRecord.ScoreA, MatchRecord.ScoreB, MatchRecord.Round = a, b, round
	data.ScoreA, data.ScoreB, data.Round = a, b, round
	task.spawn(save)
end

function MatchRecord.Finish()
	if MatchRecord.Id == "" then
		return
	end
	MatchRecord.Ended, data.Ended = true, true
	save()
	forEachPlayer(function(map, key)
		map:UpdateAsync(key, function(old: any)
			return if old == MatchRecord.Id then "" else nil -- "" = tidak ada; pemain bisa saja sudah di match lain
		end, 1)
	end)
end

return MatchRecord
