-- Pemeriksaan aturan Ranked: tier, poin, season, hukuman keluar, hasil match, dan susunan tim dari antrean.
-- Cara menjalankan: pasang isi file ini sebagai Script sementara di ServerScriptService, tekan Play, lihat Output, lalu hapus.
-- Bagian antrean hanya jalan di Lobby dan bagian hasil match hanya di Match, karena modulnya hanya ada di sana.

local Modules = game.ServerScriptService
local PlayerData = require(Modules.PlayerData)
local Ranked = require(game.ReplicatedStorage.Config.Ranked)

-- Tier dan divisi
for rating, title in { [0] = "IRON 1", [799] = "IRON 1", [800] = "IRON 2", [999] = "IRON 3", [1000] = "BRONZE 1", [1299] = "BRONZE 3", [1300] = "SILVER 1", [1899] = "GOLD 3", [2799] = "PHANTOM 3", [2800] = "OVERLORD", [4000] = "OVERLORD" } do
	assert(Ranked.TitleOf(rating) == title, `{rating} = {Ranked.TitleOf(rating)}, seharusnya {title}`)
end
assert(Ranked.TitleOf(nil) == "UNRANKED")
assert(Ranked.Progress(400) == 0.5 and Ranked.Progress(1050) == 0.5 and Ranked.Progress(3000) == 1, "progres divisi")
assert(Ranked.DivisionOf(1599) - Ranked.DivisionOf(1300) == 2, "jarak Silver 1 ke Silver 3")

-- Poin
local function points(change: { [string]: any }): number
	local match: any = { Rating = 1000, Outcome = "Win", Own = 10, Enemy = 10, Share = 1, Gap = 0, Placement = false, Abandoned = false }
	for key, value in change do
		match[key] = value
	end
	return Ranked.Points(match)
end
assert(points({}) == 24 and points({ Outcome = "Loss" }) == -14 and points({ Outcome = "Draw" }) == 0, "poin dasar")
assert(points({ Enemy = 12 }) == 28 and points({ Enemy = 20 }) == 30 and points({ Outcome = "Draw", Enemy = 8 }) == -4, "kekuatan lawan")
assert(points({ Share = 2 }) == 30 and points({ Share = 9 }) == 30 and points({ Share = 0 }) == 18, "partisipasi")
assert(points({ Gap = 3 }) == 24 and points({ Gap = 4 }) == 18 and points({ Gap = 5 }) == 12 and points({ Gap = 5, Outcome = "Loss" }) == -21, "penalti party")
assert(points({ Placement = true }) == 48 and points({ Outcome = "Loss", Abandoned = true }) == -7 and points({ Abandoned = true }) == 24, "penempatan dan tim yang ditinggal")
for rating = 0, 3000, 100 do
	for _, enemy in { 0, 40 } do
		for _, share in { 0, 9 } do
			for gap = 0, 5 do
				for _, abandoned in { false, true } do
					local case = { Rating = rating, Own = 20, Enemy = enemy, Share = share, Gap = gap, Abandoned = abandoned }
					assert(points(case) > 0, "menang harus naik")
					case.Outcome = "Loss"
					assert(points(case) < 0, "kalah harus turun")
				end
			end
		end
	end
end

-- Season dan hukuman keluar
local function newData(change: { [string]: any }): any
	local ranked: any = { Rating = 1000, Season = 1, Played = 7, Kills = 0, Deaths = 0, Matches = 7, Wins = 0, Losses = 0, Leaves = 0, LeaveWeek = 0, LeftMatch = "", CooldownUntil = 0, Recent = {} }
	for key, value in change do
		ranked[key] = value
	end
	return { Ranked = ranked, History = { Casual = {}, Ranked = {} } }
end
local data = newData({ Rating = 1600 })
PlayerData.StartSeason(data, 1)
assert(data.Ranked.Rating == 1600 and data.Ranked.Played == 7, "season yang sama tidak mengubah apa pun")
PlayerData.StartSeason(data, 2)
assert(data.Ranked.Rating == 1300 and data.Ranked.Played == 0 and data.Ranked.Season == 2, "season baru menarik setengah jalan")
PlayerData.StartSeason(data, 4)
assert(data.Ranked.Rating == 1075 and data.Ranked.Season == 4, "tiap season yang terlewat dihitung")
data = newData({ Season = 0, Played = 0 })
PlayerData.StartSeason(data, 9)
assert(data.Ranked.Rating == 1000 and data.Ranked.Season == 9, "pemain baru mulai di season berjalan")
data = newData({ Rating = 10 })
PlayerData.AddRanked(data, "Loss", -34, { Id = "a", At = 1, Players = {} })
assert(data.Ranked.Rating == 0 and data.Ranked.Losses == 1 and data.Ranked.Matches == 8, "rating tidak di bawah nol")

-- Hasil match dibatalkan dari admin menu
PlayerData.CancelRanked(data, "a")
PlayerData.CancelRanked(data, "a")
assert(data.Ranked.Rating == 10 and data.Ranked.Losses == 0 and data.Ranked.Matches == 7 and data.Ranked.Played == 7, "kembali persis, sekali saja")
PlayerData.AddRanked(data, "Win", 24, { Id = "b", At = 2, Players = {} })
data.Ranked.Season, data.Ranked.Rating, data.Ranked.Played = 2, 500, 0
PlayerData.CancelRanked(data, "b")
assert(data.Ranked.Rating == 500 and data.Ranked.Wins == 0 and data.Ranked.Played == 0, "rating season baru tidak ikut berubah")

-- Match History: paling banyak 10 per mode, rating disembunyikan selama penempatan, dan yang dibatalkan bertanda
data = newData({ Played = 0 })
local report: any = { At = 1, Map = "HILLS", A = 5, B = 3, Board = { A = {}, B = {} } }
for index = 1, 12 do
	PlayerData.AddRanked(data, "Win", 24, { Id = "h" .. index, At = index, Players = {}, Report = report })
	assert((data.History.Ranked[1].Change == nil) == (index <= Ranked.Placement), "rating bocor selama penempatan")
end
PlayerData.AddRanked(data, "Win", 24, { Id = "lama", At = 13, Players = {} })
assert(#data.History.Ranked == 10 and data.History.Ranked[1].Id == "h12" and #data.History.Casual == 0, "10 terakhir, tanpa laporan tidak dicatat")
PlayerData.CancelRanked(data, "h11")
assert(data.History.Ranked[2].Cancelled and not data.History.Ranked[1].Cancelled and report.Cancelled == nil, "hanya match itu yang bertanda")

local MONDAY = 1767571200 -- Senin 5 Januari 2026 00.00 UTC
data = newData({})
for index, at in { MONDAY, MONDAY + 3600, MONDAY + 86400, MONDAY + 2 * 86400 } do
	PlayerData.LeaveRanked(data, "match" .. index, at)
	assert(data.Ranked.CooldownUntil == at + Ranked.Cooldowns[math.min(index, 3)], "cooldown ke-" .. index)
	local before = data.Ranked.CooldownUntil
	PlayerData.LeaveRanked(data, "match" .. index, at + 500)
	assert(data.Ranked.Leaves == index and data.Ranked.CooldownUntil == before, "match yang sama dihitung sekali")
end
PlayerData.LeaveRanked(data, "next", MONDAY + 7 * 86400)
assert(data.Ranked.Leaves == 1 and data.Ranked.CooldownUntil == MONDAY + 7 * 86400 + 600, "hitungan kembali ke awal hari Senin")

-- Hasil match
if Modules:FindFirstChild("RankedResult") then
	local roster: any = { A = { 1, 2 }, B = { 3, 4 }, Ratings = { ["1"] = 1000, ["2"] = 1450, ["3"] = 1200, ["4"] = 1200 }, Placement = { ["1"] = true }, Groups = { { Players = { 1, 2 } }, { Players = { 3 } }, { Players = { 4 } } } }
	local function same(): number
		return 100
	end
	local result = require(Modules.RankedResult)(roster, "A", { [1] = true, [2] = true, [3] = true }, same)
	assert(result[1].Points == 36 and result[2].Points == 17, "party berjarak 4 divisi: menang 75%, penempatan dua kali")
	assert(result[3].Outcome == "Loss" and result[3].Points == -7 and result[4].Left and result[4].Points == -34, "tim yang ditinggal kalah setengah")
	result = require(Modules.RankedResult)(roster, "B", { [1] = true, [2] = true, [3] = true }, same)
	assert(result[3].Outcome == "Win" and result[4].Outcome == "Loss", "yang keluar kalah walau timnya menang")
	print("Hasil match OK")
end

-- Antrean
if Modules:FindFirstChild("Queue") then
	local Queue = require(Modules.Queue)
	local id = 0
	local function group(size: number, rating: number, waited: number): any
		local entry = { Key = "", Players = {}, Ratings = {}, Placement = {}, At = 1000 - waited }
		for _ = 1, size do
			id += 1
			table.insert(entry.Players, id)
			table.insert(entry.Ratings, rating)
			table.insert(entry.Placement, false)
		end
		entry.Key = tostring(id)
		return entry
	end
	local function pack(list: { any }): any
		table.sort(list, function(a, b)
			return a.At < b.At
		end)
		local match = Queue.PackRanked(list, 1000)
		assert(not match or (#match.A == 5 and #match.B == 5), "tim harus 5 lawan 5")
		return match
	end
	local function solos(count: number, rating: number, waited: number): { any }
		local list = {}
		for _ = 1, count do
			table.insert(list, group(1, rating, waited))
		end
		return list
	end
	local function with(list: { any }, ...: any): { any }
		for _, entry in { ... } do
			table.insert(list, entry)
		end
		return list
	end
	assert(pack(solos(10, 1000, 0)) and not pack(solos(9, 1000, 999)), "harus tepat 10 pemain")
	assert(not pack(with(solos(9, 1000, 0), group(1, 1200, 0))), "2 divisi belum boleh di awal")
	assert(pack(with(solos(9, 1000, 15), group(1, 1200, 15))), "2 divisi boleh setelah 15 detik")
	assert(not pack(with(solos(9, 1000, 999), group(1, 1200, 0))), "yang baru datang belum melebar")
	assert(not pack(with(solos(9, 1000, 999), group(1, 1500, 999))), "paling jauh 4 divisi")
	assert(not pack(with(solos(5, 1000, 60), group(5, 1000, 60))), "party 5 tidak melawan 5 solo sebelum 2 menit")
	assert(pack(with(solos(5, 1000, 120), group(5, 1000, 120))), "setelah 2 menit boleh")
	assert(pack(with(solos(2, 1000, 0), group(5, 1000, 0), group(3, 1000, 0))), "party 5 melawan party 3")
	assert(pack(with(solos(6, 1000, 30), group(5, 1000, 0), group(4, 1000, 0))), "yang tidak pas dilewati")
	assert(not pack({ group(3, 1000, 0), group(3, 1000, 0), group(4, 1000, 0) }), "party tidak dipecah")
	-- Pembagian yang rata-ratanya paling dekat
	local match = pack(with(solos(8, 1000, 60), group(1, 1200, 60), group(1, 1200, 60)))
	assert((table.find(match.A, id) ~= nil) ~= (table.find(match.A, id - 1) ~= nil), "dua pemain terkuat harus berlawanan")
	for _, size in { 2, 1 } do
		local crowd = {}
		for index = 1, 100 do
			-- 2 dan 4 tidak pernah menjadi 5; yang solo semuanya terlalu jauh
			table.insert(crowd, group(if size == 2 then 2 + index % 2 * 2 else 1, if size == 2 then 1000 else index * 1000, 0))
		end
		local started = os.clock()
		assert(not pack(crowd))
		print(`Antrean 100 kelompok tanpa hasil: {math.round((os.clock() - started) * 1000)} ms`)
	end
	local started = os.clock()
	pack(solos(10, 1000, 0))
	print(`Menyusun 10 solo: {math.round((os.clock() - started) * 1000)} ms`)
end
print("Ranked OK")
