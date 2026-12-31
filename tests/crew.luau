-- Pemeriksaan crew: level, nama, pengganti leader, membuat, masuk, mengeluarkan, poin, dan keluar, sampai ke DataStore tes.
-- Cara menjalankan: pasang isi file ini sebagai Script sementara di ServerScriptService Test Fire, tekan Play, lihat Output, lalu
-- hapus. Jangan lewat execute_luau: di sana PlayerData termuat dua kali. Data pemain dikembalikan seperti semula di akhir.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local Config = require(game.ReplicatedStorage.Config.Crew)
local CrewData = require(game.ServerScriptService.CrewData)
local PlayerData = require(game.ServerScriptService.PlayerData)
local Rewards = require(game.ReplicatedStorage.Config.Rewards)

assert(game:GetService("RunService"):IsStudio(), "hanya untuk Studio")

-- Level: 100, lalu 200, 300, ...
local level, inside, needed = Config.LevelOf(100 + 200 + 5)
assert(level == 3 and inside == 5 and needed == 300, "level crew")
assert((Config.LevelOf(0)) == 1 and (Config.LevelOf(99)) == 1 and (Config.LevelOf(100)) == 2, "batas level crew")
assert(Config.CleanName("  night   Owls!! ") == "NIGHT OWLS", "nama dirapikan")
assert(Config.CleanTag(" n-o w1 ") == "NOW1", "tag dirapikan")

-- Pengganti leader: Officer terlama, lalu Member terlama
local function member(role: string, joined: number): any
	return { Name = "X", Role = role, JoinedAt = joined, Level = 1, Kills = 0, Deaths = 0, Wins = 0, WeaponKills = 0 }
end
assert(CrewData.Heir({ Members = { a = member("Member", 1), b = member("Officer", 9), c = member("Officer", 5) } } :: any) == "c", "officer terlama")
assert(CrewData.Heir({ Members = { a = member("Member", 7), b = member("Member", 3) } } :: any) == "b", "member terlama")
assert(CrewData.Heir({ Members = {} } :: any) == nil, "crew kosong")

-- Rata-rata K/D: yang belum pernah bertanding tidak dihitung
local good, unbeaten = member("Member", 1), member("Member", 1)
good.Kills, good.Deaths, unbeaten.Kills = 2, 2, 3
assert(CrewData.Ratio({ Members = { a = good, b = unbeaten, c = member("Member", 1) } } :: any) == 2 and CrewData.Ratio({ Members = {} } :: any) == 0, "rata-rata K/D")

local player = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
while not PlayerData.Get(player) or CrewData.IsBusy(player) do
	task.wait(0.5)
end
local data = PlayerData.Get(player) :: any
assert(data.Crew.Id == "", "keluar dari crew dulu")
local before = { XP = data.XP, Coins = data.Coins, LeftAt = data.Crew.LeftAt }
local function set(xp: number, coins: number, leftAt: number)
	PlayerData.Update(player, function(saved)
		saved.XP, saved.Coins, saved.Crew.LeftAt = xp, coins, leftAt
	end)
end

local ok, message = xpcall(function()
	local crews = DataStoreService:GetDataStore("Crews_Studio")
	local names = DataStoreService:GetDataStore("CrewNames_Studio")
	local ranks = DataStoreService:GetOrderedDataStore("CrewRank_Studio")
	local players = DataStoreService:GetDataStore("PlayerData_Studio")
	local me = tostring(player.UserId)
	local name = `TEST {os.time() % 1000000}`
	local tag = string.format("T%03d", os.time() % 1000)

	-- Membuat: syarat, bayar sekali, nama unik
	set(0, 5000, 0)
	assert(CrewData.Create(player, name, tag, 1, 1) == `REACH LEVEL {Config.MinLevel} FIRST`, "level kurang")
	local xp = 0
	for number = 1, Config.MinLevel - 1 do
		xp += Rewards.Needed(number)
	end
	set(xp, Config.Cost - 1, 0)
	assert(CrewData.Create(player, name, tag, 1, 1) == "NOT ENOUGH COINS", "coins kurang")
	set(xp, Config.Cost + 7, os.time())
	assert(CrewData.Create(player, name, tag, 1, 1), "jeda 24 jam")
	set(xp, Config.Cost + 7, 0)
	assert(CrewData.Create(player, "AB", tag, 1, 1) and CrewData.Create(player, name, tag, 99, 1) and CrewData.Create(player, name, tag, 0 / 0, 1) and CrewData.Create(player, name, "A!B", 1, 1) and CrewData.Create(player, name, "ABCDE", 1, 1), "nama atau warna salah")
	for _, logo in { 0, 1.5, 0 / 0, Config.Logos.Count + 1 } do
		assert(CrewData.Create(player, name, tag, 1, logo) == "PICK A LOGO", "logo salah")
	end
	names:SetAsync(name, { Id = "other", At = os.time() })
	assert(CrewData.Create(player, name, tag, 1, 1) == "THAT NAME IS TAKEN", "nama sudah dipakai")
	assert(data.Coins == Config.Cost + 7, "coins berkurang padahal ditolak")
	names:SetAsync(name, { Id = "other", At = os.time() - 3600 }) -- dipesan, tetapi crew-nya tidak pernah jadi
	names:SetAsync("#" .. tag, { Id = "other", At = os.time() })
	assert(CrewData.Create(player, name, tag, 1, 1) == "THAT TAG IS TAKEN" and names:GetAsync(name) == nil, "tag sudah dipakai, nama dilepas lagi")
	names:SetAsync("#" .. tag, { Id = "other", At = os.time() - 3600 })
	local first: string?, second: string? = "belum", "belum"
	task.spawn(function()
		first = CrewData.Create(player, name, tag, 2, 1)
	end)
	second = CrewData.Create(player, name, tag, 2, 1) -- ditekan dua kali
	while first == "belum" do
		task.wait()
	end
	assert(first == nil and second == "PLEASE WAIT", `membuat: {first}, {second}`)
	assert(data.Coins == 7 and data.Crew.Paid == 0, "dibayar sekali")
	local id = data.Crew.Id
	local saved = crews:GetAsync("Crew_" .. id)
	assert(saved.Name == name and saved.Tag == tag and names:GetAsync("#" .. tag).Id == id and saved.Members[me].Role == "Leader" and names:GetAsync(name).Id == id and saved.Logo == 1 and ranks:GetAsync(id) == 0, "tersimpan")
	local found = false
	for _, crew in CrewData.List() or {} do
		found = found or crew.Id == id
	end
	assert(found, "crew baru ada di daftar")
	-- Crew yang tidak ada di daftar dihitung dari poinnya; dengan poin tertinggi berarti nomor 1
	assert(CrewData.PositionOf({ Id = "outside", Points = 1e9 } :: any) == 1, "posisi crew di luar daftar")

	-- Anggota lain, lalu jabatan dan mengeluarkan
	crews:UpdateAsync("Crew_" .. id, function(old)
		-- Lebih dari 4 anggota, karena Roblox menolak data yang ditandai lebih dari 4 UserId
		for number = 21, 25 do
			old.Members[tostring(number)] = member("Member", number)
		end
		old.Members["11"], old.Members["12"] = member("Member", 5), member("Member", 3)
		return old
	end)
	assert(CrewData.SetRole(player, id, 11, "Officer") == nil, "naik jabatan")
	assert(CrewData.SetRole(player, id, player.UserId, "Member"), "leader menurunkan diri sendiri")
	local function lastMessage(userId: number): any
		local list = players:GetAsync(`User_{userId}`).GlobalUpdates[2]
		return list[#list][2]
	end
	assert(CrewData.Kick(player, id, 12) == nil and CrewData.Kick(player, id, 12) == "THAT PLAYER ALREADY LEFT", "mengeluarkan")
	assert(lastMessage(12).Type == "CrewKicked" and lastMessage(12).Id == id and os.time() - lastMessage(12).At < 60, "pesan dikeluarkan")
	assert(CrewData.Kick(player, id, player.UserId), "mengeluarkan diri sendiri")

	-- Permintaan masuk dari pemain offline: diterima, sudah di crew lain, ditolak
	local function offline(userId: number, crewId: string)
		players:SetAsync(`User_{userId}`, { Data = { Crew = { Id = crewId, LeftAt = 0, Paid = 0 } }, MetaData = { ProfileCreateTime = 0, SessionLoadCount = 1, MetaTags = {} }, GlobalUpdates = { 0, {} } })
	end
	offline(31, "")
	offline(32, "other")
	crews:UpdateAsync("Crew_" .. id, function(old)
		old.Requests = {}
		for number = 31, 33 do
			old.Requests[tostring(number)] = member("Member", 1)
			old.Requests[tostring(number)].At = number
		end
		old.Members[me].Role = "Member"
		return old
	end)
	CrewData.Read(id, true)
	assert(CrewData.Answer(player, id, 33, false) == "ONLY THE LEADER AND OFFICERS CAN DO THIS" and CrewData.SetOpen(player, id, true) == "ONLY THE LEADER AND OFFICERS CAN DO THIS", "member biasa tidak boleh")
	crews:UpdateAsync("Crew_" .. id, function(old)
		old.Members[me].Role = "Leader"
		return old
	end)
	assert(CrewData.Answer(player, id, 31, true) == nil and CrewData.Answer(player, id, 32, true) == "THAT PLAYER JOINED ANOTHER CREW" and CrewData.Answer(player, id, 33, false) == nil, "menjawab permintaan")
	assert(CrewData.Answer(player, id, 33, true) == "THAT REQUEST IS GONE", "sudah dijawab")
	saved = crews:GetAsync("Crew_" .. id)
	assert(saved.Members["31"].Role == "Member" and not saved.Members["31"].At and not saved.Members["32"] and not saved.Members["33"] and next(saved.Requests) == nil, "hasil permintaan")
	assert(lastMessage(31).Type == "CrewAccepted" and lastMessage(31).Id == id, "pesan diterima")
	for _, number in { 12, 31, 32 } do
		players:RemoveAsync(`User_{number}`)
	end

	-- Poin: dikirim sekali
	CrewData.AddPoints(player, 13)
	CrewData.Flush()
	CrewData.Flush()
	task.wait(3)
	assert(crews:GetAsync("Crew_" .. id).Points == 13 and ranks:GetAsync(id) == 13, "poin")

	-- Leader keluar: Officer menggantikan, poin tetap, jeda 24 jam
	assert(CrewData.Leave(player) == nil and data.Crew.Id == "", "keluar")
	saved = crews:GetAsync("Crew_" .. id)
	assert(saved.Members["11"].Role == "Leader" and not saved.Members[me] and saved.Points == 13, "pengganti leader")
	assert(CrewData.Join(player, id, 11) == "YOU WERE IN A CREW IN THE LAST 24 HOURS" and CrewData.Request(player, id) == "YOU WERE IN A CREW IN THE LAST 24 HOURS", "jeda masuk")

	-- Masuk lagi: undangan dari Member ditolak, crew penuh ditolak
	set(xp, 7, 0)
	assert(CrewData.Join(player, id, 12) == "THIS INVITE IS NO LONGER VALID" and data.Crew.Id == "", "pengundang sudah tidak ada")
	crews:UpdateAsync("Crew_" .. id, function(old)
		for number = 1, Config.MaxMembers - 1 do
			old.Members[tostring(100 + number)] = member("Member", number)
		end
		return old
	end)
	assert(CrewData.Join(player, id, 11) == "THE CREW IS FULL" and data.Crew.Id == "", "crew penuh")
	crews:UpdateAsync("Crew_" .. id, function(old)
		old.Members = { ["11"] = old.Members["11"] }
		return old
	end)
	assert(CrewData.Join(player, id) == "THIS CREW TAKES REQUESTS ONLY" and data.Crew.Id == "", "masuk sendiri ke crew Request")
	assert(CrewData.Request(player, id) == nil and CrewData.Request(player, id) == "YOU ALREADY SENT A REQUEST", "meminta masuk")
	assert(crews:GetAsync("Crew_" .. id).Requests[me].At and data.Crew.Id == "", "permintaan tersimpan")
	assert(CrewData.Join(player, id, 11) == nil and data.Crew.Id == id, "masuk")
	assert(next(crews:GetAsync("Crew_" .. id).Requests) == nil and player:GetAttribute("CrewRole") == "Member", "permintaan dihapus setelah masuk")

	-- Dikeluarkan dari server lain: pesannya memberi jeda sejak saat itu
	local function listMe(old)
		old.Members[me] = member("Member", 1)
		return old
	end
	local kickedAt = os.time() - 100
	PlayerData.Messages.CrewKicked(player, { Id = id, At = kickedAt })
	assert(data.Crew.Id == "" and data.Crew.LeftAt == kickedAt and not player:GetAttribute("CrewName"), "dikeluarkan lewat pesan")
	-- Diterima di server lain: ditolak selama jeda atau sudah di crew lain, selain itu masuk
	for _, case in { { "", kickedAt, "" }, { "other", 0, "other" }, { "", 0, id } } do
		crews:UpdateAsync("Crew_" .. id, listMe)
		PlayerData.Update(player, function(old)
			old.Crew.Id, old.Crew.LeftAt = case[1], case[2]
		end)
		PlayerData.Messages.CrewAccepted(player, { Id = id })
		assert(data.Crew.Id == case[3] and (crews:GetAsync("Crew_" .. id).Members[me] ~= nil) == (case[3] == id), "diterima lewat pesan")
	end

	-- Dikeluarkan dari server lain: diketahui saat masuk lagi
	crews:UpdateAsync("Crew_" .. id, function(old)
		old.Members[me] = nil
		return old
	end)
	CrewData.Verify(player)
	assert(data.Crew.Id == "", "dikeluarkan saat offline")

	-- Crew Open: masuk tanpa undangan. Anggota terakhir keluar: crew dan namanya dihapus
	crews:UpdateAsync("Crew_" .. id, function(old)
		old.Open = true
		return old
	end)
	assert(CrewData.Request(player, id) == "THIS CREW IS OPEN NOW. TRY AGAIN" and CrewData.Join(player, id) == nil, "masuk ke crew Open")
	crews:UpdateAsync("Crew_" .. id, function(old)
		old.Members["11"] = nil
		return old
	end)
	assert(CrewData.Leave(player) == nil, "anggota terakhir")
	assert(crews:GetAsync("Crew_" .. id) == nil and names:GetAsync(name) == nil and names:GetAsync("#" .. tag) == nil and ranks:GetAsync(id) == nil, "crew kosong dihapus")

	-- Server mati setelah membayar, sebelum crew tersimpan: coins kembali
	PlayerData.Update(player, function(old)
		old.Coins, old.Crew.Id, old.Crew.Paid = 0, "missing", Config.Cost
	end)
	CrewData.Verify(player)
	assert(data.Coins == Config.Cost and data.Crew.Id == "" and data.Crew.Paid == 0, "coins kembali")
end, debug.traceback)

set(before.XP, before.Coins, before.LeftAt)
if ok then
	print("Crew: semua lolos")
else
	warn("Crew GAGAL: " .. message)
end
