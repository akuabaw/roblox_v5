--!strict
-- Hadiah quest dan daily (GDD: Quest hadiah, Claim daily).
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
	DailyPlay = { DisplayName = "Play 3 matches", Period = "Daily", Stat = "MatchesPlayed", Target = 3, Coins = 100 },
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

return {
	Quests = Quests,
	Daily = Daily,
}
