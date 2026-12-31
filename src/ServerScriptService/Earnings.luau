--!strict
-- XP dan coins dari kill dan akhir match, untuk FFA (Services/FFA) dan 5v5 (Services/Round). Hadiah kill langsung masuk ke data
-- pemain, jadi tetap didapat walaupun ia keluar sebelum match selesai. Client hanya menampilkan rincian yang dikirim dari sini.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Melee = require(ReplicatedStorage.Config.Melee)
local Rules = require(ReplicatedStorage.Config.Rules)
local Weapons = require(ReplicatedStorage.Config.Weapons)
local PlayerData = require(ServerScriptService.PlayerData)

local remote = Instance.new("RemoteEvent")
remote.Name = "Earnings" -- "Kill", baris hadiah; atau "Match", rincian seluruh match
remote.Parent = ReplicatedStorage.Remotes

type Line = { Name: string, Group: string, XP: number, Coins: number }
type Sum = { Count: number, XP: number, Coins: number }
type Tally = { Groups: { [string]: Sum }, XP: number, Coins: number, Streak: number, LastKillAt: number, KilledBy: number? }
local tallies: { [number]: Tally } = {} -- per UserId, supaya yang Rejoin melanjutkan hitungannya

local Earnings = {}

local function tallyOf(userId: number): Tally
	local tally = tallies[userId] or { Groups = {}, XP = 0, Coins = 0, Streak = 0, LastKillAt = -math.huge }
	tallies[userId] = tally
	return tally
end

local function pay(player: Player, tally: Tally, lines: { Line })
	local xp, coins = 0, 0
	for _, line in lines do
		xp += line.XP
		coins += line.Coins
	end
	tally.XP += xp
	tally.Coins += coins
	PlayerData.Update(player, function(data)
		data.XP += xp
		data.Coins += coins
	end)
end

function Earnings.Died(victim: Player, killerId: number)
	local tally = tallyOf(victim.UserId)
	tally.KilledBy = killerId
	tally.LastKillAt = -math.huge -- kill beruntun putus
end

-- formula = Config/FFARewards atau Config/MatchRewards. kill berisi hal yang hanya diketahui mode itu; sisanya dilengkapi di sini
function Earnings.Kill(player: Player, formula: any, victimId: number, weapon: string?, kill: { [string]: any })
	local tally = tallyOf(player.UserId)
	local now = os.clock()
	tally.Streak = if now - tally.LastKillAt <= Rules.StreakTime then tally.Streak + 1 else 1
	tally.LastKillAt = now
	kill.Streak = tally.Streak
	kill.Slot = if weapon and Weapons[weapon] then Weapons[weapon].Slot elseif weapon and Melee[weapon] then "Melee" else nil
	kill.Revenge = tally.KilledBy == victimId
	if kill.Revenge then
		tally.KilledBy = nil
	end
	local lines: { Line } = formula.ForKill(kill)
	for _, line in lines do
		local sum = tally.Groups[line.Group] or { Count = 0, XP = 0, Coins = 0 }
		tally.Groups[line.Group] = sum
		sum.Count += 1
		sum.XP += line.XP
		sum.Coins += line.Coins
	end
	pay(player, tally, lines)
	remote:FireClient(player, "Kill", lines)
end

-- rank = perubahan rating Ranked, hanya diteruskan ke layar hasil
function Earnings.Finish(player: Player, lines: { Line }, rank: any?)
	local tally = tallyOf(player.UserId)
	pay(player, tally, lines)
	local data = PlayerData.Get(player)
	remote:FireClient(player, "Match", {
		Groups = tally.Groups,
		Lines = lines,
		XP = tally.XP,
		Coins = tally.Coins,
		Total = data and data.XP, -- sudah termasuk match ini; nil = data belum selesai dimuat
		Rank = rank,
	})
	Earnings.Reset(player.UserId)
end

function Earnings.Reset(userId: number)
	tallies[userId] = nil
end

return Earnings
