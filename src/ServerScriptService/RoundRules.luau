--!strict
-- Hitungan skor dan tukar spawn (GDD: Aturan skor). Tanpa state, dipakai Services/Round.

local Rules = require(game:GetService("ReplicatedStorage").Config.Rules)

local RoundRules = {}

-- Pemenang match: "A", "B", "Draw", atau nil kalau match masih lanjut
function RoundRules.MatchWinner(a: number, b: number): string?
	local score = Rules.Score
	if a >= score.DrawAt and b >= score.DrawAt then
		return "Draw"
	end
	local deuce = math.min(a, b) >= score.DeuceAt
	if math.max(a, b) < score.RoundsToWin or (deuce and math.abs(a - b) < score.DeuceLead) then
		return nil
	end
	return if a > b then "A" else "B"
end

-- true = kedua tim bertukar tempat spawn di ronde ini
function RoundRules.Swapped(round: number): boolean
	local lastBeforeDeuce = Rules.Score.DeuceAt * 2
	if round > lastBeforeDeuce then
		return (round - lastBeforeDeuce) % 2 == 0
	end
	return round > Rules.SwapSpawnAfterRound
end

-- Cek mandiri untuk angka di GDD; sesuaikan kalau Rules.Score berubah
assert(RoundRules.MatchWinner(4, 3) == nil and RoundRules.MatchWinner(5, 3) == "A" and RoundRules.MatchWinner(0, 5) == "B")
assert(RoundRules.MatchWinner(5, 4) == nil and RoundRules.MatchWinner(4, 6) == "B" and RoundRules.MatchWinner(5, 5) == "Draw")
assert(not RoundRules.Swapped(4) and RoundRules.Swapped(5) and RoundRules.Swapped(8))
assert(not RoundRules.Swapped(9) and RoundRules.Swapped(10))

return RoundRules
