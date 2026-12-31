--!strict
-- Perubahan rating semua pemain di akhir match Ranked (GDD: Ranked). Rating sebelum match, penempatan, dan party dibaca dari susunan
-- yang dicatat Lobby (ServerScriptService/Queue), jadi yang sudah keluar pun ikut dihitung.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ranked = require(ReplicatedStorage.Config.Ranked)

export type Result = { Outcome: Ranked.Outcome, Points: number, Left: boolean }

local function average(ids: { number }, value: (number) -> number): number
	local total = 0
	for _, id in ids do
		total += value(id)
	end
	return total / math.max(#ids, 1)
end

-- winner = "A", "B", atau "Draw"; here = yang masih di server; scoreOf = poin partisipasi. Yang keluar selalu dihitung kalah
return function(roster: any, winner: string, here: { [number]: boolean }, scoreOf: (number) -> number): { [number]: Result }
	local function division(id: number): number
		return Ranked.DivisionOf(roster.Ratings[tostring(id)])
	end
	local results: { [number]: Result } = {}
	for side, other in { A = "B", B = "A" } do
		local ids: { number } = roster[side]
		local own, enemy, score = average(ids, division), average(roster[other], division), average(ids, scoreOf)
		local abandoned = false
		for _, id in ids do
			abandoned = abandoned or not here[id]
		end
		for _, id in ids do
			local left, gap = not here[id], 0
			for _, group in roster.Groups do
				if table.find(group.Players, id) then
					for _, mate in group.Players do
						gap = math.max(gap, math.abs(division(mate) - division(id)))
					end
				end
			end
			local outcome: Ranked.Outcome = if left then "Loss" elseif winner == "Draw" then "Draw" elseif winner == side then "Win" else "Loss"
			local points = Ranked.Points({
				Rating = roster.Ratings[tostring(id)],
				Outcome = outcome,
				Own = own,
				Enemy = enemy,
				Share = if score > 0 then scoreOf(id) / score else 1,
				Gap = gap,
				Placement = roster.Placement[tostring(id)] == true,
				Abandoned = abandoned and not left,
			})
			results[id] = { Outcome = outcome, Points = if left then points - Ranked.LeavePenalty else points, Left = left }
		end
	end
	return results
end
