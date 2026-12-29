--!strict
-- Rumus XP dan coins FFA: tiap kill dan tiap match dihitung sendiri, jadi hasilnya tidak sama rata.
-- Dihitung server (ServerScriptService/Earnings); client hanya menampilkan hasilnya.

export type Line = { Name: string, Group: string, XP: number, Coins: number }
export type Kill = { Headshot: boolean, Streak: number, Slot: string?, Distance: number, Health: number, Leader: boolean, Revenge: boolean }
export type Match = { Place: number, Players: number, Kills: number, Deaths: number, Seconds: number }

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
local LEADER = { XP = 50, Coins = 2 } -- korbannya sedang di peringkat 1
local REVENGE = { XP = 25, Coins = 1 } -- korbannya yang terakhir membunuh kita

local PLACES = { { XP = 500, Coins = 40 }, { XP = 300, Coins = 25 }, { XP = 200, Coins = 15 } }
local OTHER_PLACE = { XP = 100, Coins = 5 }
local FULL_PLACE_AFTER = 180 -- detik; masuk di akhir match hanya dapat sebagian hadiah peringkat
local RATIO = { MinKills = 5, XP = 50, Max = 5 } -- XP tiap 1,0 K/D, sampai 5,0
local MINUTE = { XP = 20, Coins = 0.5 }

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
	if kill.Leader then
		add("LEADER DOWN", "SKILL BONUS", LEADER.XP, LEADER.Coins)
	end
	if kill.Revenge then
		add("REVENGE", "SKILL BONUS", REVENGE.XP, REVENGE.Coins)
	end
	return lines
end

-- Tanpa kill tidak ada hadiah match, jadi diam di arena tidak menghasilkan apa-apa
function Rewards.ForMatch(match: Match): { Line }
	local lines: { Line } = {}
	if match.Kills == 0 then
		return lines
	end
	local ratio = match.Kills / math.max(match.Deaths, 1)
	if match.Kills >= RATIO.MinKills then
		table.insert(lines, { Name = string.format("K/D %.1f", ratio), Group = "RATIO", XP = math.floor(math.min(ratio, RATIO.Max) * RATIO.XP), Coins = 0 })
	end
	local minutes = match.Seconds / 60
	table.insert(lines, { Name = `TIME {math.floor(minutes)}:{string.format("%02d", math.floor(match.Seconds % 60))}`, Group = "TIME", XP = math.floor(minutes * MINUTE.XP), Coins = math.floor(minutes * MINUTE.Coins) })
	if match.Players >= 2 then -- sendirian di arena tidak dapat hadiah peringkat
		local place, share = PLACES[match.Place] or OTHER_PLACE, math.min(match.Seconds / FULL_PLACE_AFTER, 1)
		table.insert(lines, { Name = "PLACE", Group = "PLACE", XP = math.floor(place.XP * share), Coins = math.floor(place.Coins * share) })
	end
	return lines
end

return Rewards
