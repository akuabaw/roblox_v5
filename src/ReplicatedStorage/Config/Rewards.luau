--!strict
-- Hadiah quest dan daily, dan XP tiap level (GDD: Quest hadiah, Claim daily, Data pemain dan leaderboard).
-- Client hanya memakai ini untuk tampilan; server yang memverifikasi dan memberi hadiah.

export type Quest = {
	DisplayName: string,
	Period: "Daily" | "Weekly",
	Stat: "MatchesPlayed" | "Kills" | "Wins" | "VehicleKills",
	Target: number,
	Coins: number,
}

export type DailyReward = {
	Coins: number,
	Skin: boolean?,
}

-- Key dipakai untuk menyimpan progres; jangan diganti setelah rilis.
local Quests: { [string]: Quest } = {
	DailyPlay = { DisplayName = "Play 3 Casual matches", Period = "Daily", Stat = "MatchesPlayed", Target = 3, Coins = 100 },
	DailyKills = { DisplayName = "Get 10 kills", Period = "Daily", Stat = "Kills", Target = 10, Coins = 120 },
	DailyWin = { DisplayName = "Win 1 match", Period = "Daily", Stat = "Wins", Target = 1, Coins = 150 },
	WeeklyWins = { DisplayName = "Win 10 matches", Period = "Weekly", Stat = "Wins", Target = 10, Coins = 800 },
	WeeklyVehicleKills = {
		DisplayName = "Get 20 kills from a vehicle",
		Period = "Weekly",
		Stat = "VehicleKills",
		Target = 20,
		Coins = 600,
	},
}

-- Indeks = hari ke-n. Reset 00.00 UTC; bolong satu hari mengulang dari hari 1.
local Daily: { DailyReward } = {
	{ Coins = 50 },
	{ Coins = 75 },
	{ Coins = 100 },
	{ Coins = 125 },
	{ Coins = 150 },
	{ Coins = 200 },
	{ Coins = 400, Skin = true },
}

local LEVEL = { First = 1000, Step = 250 } -- XP level 1 ke 2, lalu bertambah tiap level

-- XP yang dibutuhkan untuk naik dari level ini
local function Needed(level: number): number
	return LEVEL.First + LEVEL.Step * (level - 1)
end

-- Level dari total XP, dan XP yang sudah terkumpul di level itu
local function LevelOf(total: number): (number, number)
	local level = 1
	while total >= Needed(level) do
		total -= Needed(level)
		level += 1
	end
	return level, total
end

return {
	Quests = Quests,
	Daily = Daily,
	Needed = Needed,
	LevelOf = LevelOf,
}
