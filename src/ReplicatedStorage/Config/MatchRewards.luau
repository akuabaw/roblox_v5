--!strict
-- Rumus XP dan coins match 5v5: tiap kill dan tiap match dihitung sendiri, jadi hasilnya tidak sama rata. Angka kill sama dengan Config/FFARewards di Test Fire.
-- Dihitung server (ServerScriptService/Earnings); client hanya menampilkan hasilnya.

export type Line = { Name: string, Group: string, XP: number, Coins: number }
export type Kill = { Headshot: boolean, Streak: number, Slot: string?, Distance: number, Health: number, LastAlive: boolean, Revenge: boolean }
export type Match = { Result: string, Rounds: number, MVP: boolean, Kills: number, Deaths: number }

local KILL = { XP = 100, Coins = 2 }
local HEADSHOT = { XP = 50, Coins = 1 }
local STREAKS = { -- kill beruntun; di atas 5 memakai yang terakhir
	[2] = { Name = "DOUBLE KILL", XP = 25, Coins = 1 },
	[3] = { Name = "TRIPLE KILL", XP = 50, Coins = 2 },
	[4] = { Name = "QUAD KILL", XP = 75, Coins = 3 },
	[5] = { Name = "PENTA KILL", XP = 100, Coins = 4 },
}
local PISTOL = { XP = 30, Coins = 1 }
local KNIFE = { XP = 75, Coins = 3 }
local LONG_SHOT = { From = 60, XP = 20, PerStud = 0.5, MaxExtra = 60, Coins = 1 } -- studs; makin jauh makin besar
local LAST_BREATH = { Health = 25, XP = 40, Coins = 2 } -- membunuh saat HP sendiri tinggal segini
local LAST_ALIVE = { XP = 60, Coins = 3 } -- tinggal sendirian di tim
local REVENGE = { XP = 25, Coins = 1 } -- korbannya yang terakhir membunuh kita

local RESULTS = { -- nama = hasil match untuk tim sendiri
	VICTORY = { XP = 400, Coins = 30 },
	DRAW = { XP = 250, Coins = 18 },
	DEFEAT = { XP = 150, Coins = 8 },
}
local ROUND = { XP = 60, Coins = 4 } -- tiap ronde yang dimenangkan tim
local MVP = { XP = 150, Coins = 10 } -- kill terbanyak di match
local RATIO = { MinKills = 5, XP = 50, Max = 5 } -- XP tiap 1,0 K/D, sampai 5,0

local Rewards = {}

function Rewards.ForKill(kill: Kill): { Line }
	local lines: { Line } = { { Name = "KILL", Group = "KILLS", XP = KILL.XP, Coins = KILL.Coins } }
	local function add(name: string, group: string, xp: number, coins: number)
		table.insert(lines, { Name = name, Group = group, XP = xp, Coins = coins })
	end
	if kill.Headshot then
		add("HEADSHOT", "HEADSHOTS", HEADSHOT.XP, HEADSHOT.Coins)
	end
	local streak = STREAKS[math.min(kill.Streak, 5)]
	if streak then
		add(streak.Name, "STREAKS", streak.XP, streak.Coins)
	end
	if kill.Slot == "Melee" then
		add("KNIFE KILL", "SKILL BONUS", KNIFE.XP, KNIFE.Coins)
	else
		if kill.Slot == "Secondary" then
			add("PISTOL KILL", "SKILL BONUS", PISTOL.XP, PISTOL.Coins)
		end
		if kill.Distance >= LONG_SHOT.From then
			local extra = math.min((kill.Distance - LONG_SHOT.From) * LONG_SHOT.PerStud, LONG_SHOT.MaxExtra)
			add("LONG SHOT", "SKILL BONUS", LONG_SHOT.XP + math.floor(extra), LONG_SHOT.Coins)
		end
	end
	if kill.Health > 0 and kill.Health <= LAST_BREATH.Health then
		add("LAST BREATH", "SKILL BONUS", LAST_BREATH.XP, LAST_BREATH.Coins)
	end
	if kill.LastAlive then
		add("LAST ALIVE", "SKILL BONUS", LAST_ALIVE.XP, LAST_ALIVE.Coins)
	end
	if kill.Revenge then
		add("REVENGE", "SKILL BONUS", REVENGE.XP, REVENGE.Coins)
	end
	return lines
end

function Rewards.ForMatch(match: Match): { Line }
	local lines: { Line } = {}
	if match.Kills >= RATIO.MinKills then
		local ratio = match.Kills / math.max(match.Deaths, 1)
		table.insert(lines, { Name = string.format("K/D %.1f", ratio), Group = "RATIO", XP = math.floor(math.min(ratio, RATIO.Max) * RATIO.XP), Coins = 0 })
	end
	table.insert(lines, { Name = `ROUNDS WON  x{match.Rounds}`, Group = "ROUNDS", XP = ROUND.XP * match.Rounds, Coins = ROUND.Coins * match.Rounds })
	local result, bonus = RESULTS[match.Result], if match.MVP then MVP else { XP = 0, Coins = 0 }
	table.insert(lines, { Name = if match.MVP then `{match.Result}  +  MATCH MVP` else match.Result, Group = "RESULT", XP = result.XP + bonus.XP, Coins = result.Coins + bonus.Coins })
	return lines
end

return Rewards
