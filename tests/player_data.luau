-- Pemeriksaan data pemain: level, daily, quest, dan antrean sebelum data selesai dimuat.
-- Cara menjalankan: pasang isi file ini sebagai Script sementara di ServerScriptService, tekan Play, lihat Output, lalu hapus.
-- Jangan lewat execute_luau: di sana PlayerData termuat dua kali dan sesinya berebut dengan yang asli.

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local PlayerData = require(game.ServerScriptService.PlayerData)
local Rewards = require(game.ReplicatedStorage.Config.Rewards)

local today = os.time() // 86400
local function sample(day: number, claimedOn: number): any
	return { Coins = 0, Daily = { Day = day, ClaimedOn = claimedOn }, Quests = {} }
end

-- Level: 1000 XP, lalu bertambah 250 tiap level
assert((Rewards.LevelOf(0)) == 1 and (Rewards.LevelOf(999)) == 1 and (Rewards.LevelOf(1000)) == 2, "level")
local level, inside = Rewards.LevelOf(1000 + 1250 + 7)
assert(level == 3 and inside == 7, "sisa XP di dalam level")

-- Daily: sekali sehari, berurutan, kembali ke hari 1 setelah hari 7 atau kalau bolong
local first = sample(0, 0)
assert(PlayerData.ClaimDaily(first) == 1 and PlayerData.ClaimDaily(first) == nil, "daily diklaim dua kali")
for day = 1, 7 do
	assert(PlayerData.ClaimDaily(sample(day, today - 1)) == day % 7 + 1, "urutan daily")
end
assert(PlayerData.ClaimDaily(sample(4, today - 2)) == 1, "daily bolong sehari")

-- Quest: berhenti di target, dan mulai dari nol di periode baru
local data = sample(0, 0)
PlayerData.AddProgress(data, "Kills", 999)
local quest = PlayerData.Quest(data, "DailyKills")
assert(quest.Progress == Rewards.Quests.DailyKills.Target, "progres melewati target")
quest.Claimed = true
quest.Period -= 1
quest = PlayerData.Quest(data, "DailyKills")
assert(quest.Progress == 0 and not quest.Claimed, "quest tidak diulang di hari baru")
assert(data.Coins == 0, "hadiah yang sudah diklaim diberikan lagi")

-- Selesai tetapi belum diklaim: hadiahnya masuk sekali saat periode berganti; yang belum selesai tidak dapat apa-apa
PlayerData.AddProgress(data, "Kills", 999)
PlayerData.AddProgress(data, "MatchesPlayed", 1)
data.Quests.DailyKills.Period -= 1
data.Quests.DailyPlay.Period -= 1
for _ = 1, 2 do
	PlayerData.Quest(data, "DailyKills")
	PlayerData.Quest(data, "DailyPlay")
end
assert(data.Coins == Rewards.Quests.DailyKills.Coins, "klaim otomatis saat reset")

-- Perubahan sebelum data dimuat tidak hilang, dan semua isinya bisa disimpan
local player = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
local loaded = PlayerData.Get(player) ~= nil
local coins = 0
PlayerData.Update(player, function(saved)
	coins = saved.Coins
	saved.Coins += 5
end)
while not PlayerData.Get(player) do
	task.wait()
end
task.wait()
local saved = PlayerData.Get(player) :: any
assert(saved.Coins == coins + 5 and player:GetAttribute("Coins") == saved.Coins, "antrean sebelum dimuat")
assert(#HttpService:JSONEncode(saved) < 100000, "ukuran data")
print("PlayerData OK", if loaded then "(data sudah dimuat saat diuji)" else "(antrean sebelum dimuat ikut diuji)")
