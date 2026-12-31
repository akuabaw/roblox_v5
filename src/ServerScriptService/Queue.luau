--!strict
-- Antrean Casual dan Ranked antar server (GDD: Matchmaking, Ranked). Satu kelompok (solo atau party) = satu entri di MemoryStore,
-- jadi party tidak pernah terpisah. Tiap lobby memperbarui entri miliknya; satu lobby bergiliran menyusun match dari semua entri,
-- menandai entri yang terambil, dan lobby asalnya yang memindahkan pemainnya. Ranked menunggu semua menekan ACCEPT dulu.
-- Susunan tim disimpan di "MatchRoster" dengan kunci id server privat; dibaca ServerScriptService/MatchRecord di Match.
-- shortcut: 100 kelompok terlama per giliran dan tanpa pilihan region; tambah saat antrean ramai

local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Modes = require(ReplicatedStorage.Config.Modes)
local PlayerData = require(ServerScriptService.PlayerData)
local Ranked = require(ReplicatedStorage.Config.Ranked)
local RankedAccept = require(ServerScriptService.RankedAccept)
local Rules = require(ReplicatedStorage.Config.Rules)

local POLL = 4 -- detik antar pembaruan
local EXPIRE = 30 -- detik; entri dari server yang mati hilang sendiri
local LEASE = 12 -- detik satu server memegang tugas menyusun
local ROSTER_EXPIRE = 900
local MAX_FAILS = 4 -- pembaruan gagal berturut-turut sebelum menyerah

export type Entry = {
	Key: string,
	Players: { number },
	At: number,
	-- Hanya Ranked, urutannya sama dengan Players
	Ratings: { number }?,
	Placement: { boolean }?,
}
export type Match = { A: { number }, B: { number }, Keys: { string } }
export type Group = {
	Mode: string,
	Players: { Player },
	At: number,
	Fails: number,
	OnMatch: (string, { Player }) -> (),
	Tell: (string?) -> (), -- pemberitahuan untuk kelompok ini; nil = antrean gagal
}

local server = HttpService:GenerateGUID(false)
local groups: { [string]: Group } = {} -- milik server ini
local lastCount: { [string]: number } = {} -- per mode

local Queue = {}

local function fill(entries: { Entry }): Match
	local match: Match = { A = {}, B = {}, Keys = {} }
	for _, entry in entries do
		-- Tim yang lebih sepi dulu, supaya dua kelompok pertama selalu berada di tim berbeda
		local small, big = match.A, match.B
		if #match.B < #match.A then
			small, big = big, small
		end
		for _, side in { small, big } do
			if #side + #entry.Players <= Rules.TeamSize then
				table.move(entry.Players, 1, #entry.Players, #side + 1, side)
				table.insert(match.Keys, entry.Key)
				break
			end
		end
	end
	return match
end

-- Menyusun satu match dari entri yang terurut dari yang terlama, atau nil kalau belum waktunya.
-- Penuh 10 pemain langsung jalan; setelah FillAfter jalan dengan yang ada, sisanya diisi bot di Match.
-- Satu kelompok saja tidak pernah jalan: tim lawan harus punya pemain asli, jadi menunggu kelompok kedua.
function Queue.Pack(entries: { Entry }, now: number): Match?
	local oldest = entries[1]
	if not oldest then
		return nil
	end
	local match = fill(entries)
	if #match.A + #match.B == Rules.TeamSize * 2 then
		return match
	end
	local overdue = now - oldest.At >= Modes.Queue.FillAfter
	-- Party besar dulu lebih mudah pas menjadi 5 lawan 5; yang sudah terlalu lama menunggu tidak boleh dilewati
	local bySize = table.clone(entries)
	table.sort(bySize, function(a, b)
		return if #a.Players ~= #b.Players then #a.Players > #b.Players else a.At < b.At
	end)
	local other = fill(bySize)
	if #other.A + #other.B == Rules.TeamSize * 2 and (not overdue or table.find(other.Keys, oldest.Key)) then
		return other
	end
	return if overdue and #match.B > 0 then match else nil
end

local function ratingOf(entry: Entry): number
	local total = 0
	for _, rating in entry.Ratings or {} do
		total += rating
	end
	return total
end

-- Semua cara mengisi satu tim dengan kelompok, dari yang terbesar: {5}, {4, 1}, {3, 2}, dan seterusnya
local function teamShapes(left: number, biggest: number): { { number } }
	if left == 0 then
		return { {} }
	end
	local shapes = {}
	for size = math.min(left, biggest), 1, -1 do
		for _, rest in teamShapes(left - size, size) do
			table.insert(rest, 1, size)
			table.insert(shapes, rest)
		end
	end
	return shapes
end

-- Membagi kelompok ini menjadi dua tim penuh dengan rata-rata rating sedekat mungkin; nil kalau aturan party besar tidak terpenuhi
local function split(entries: { Entry }, now: number): (Match?, number)
	local best: Match?, bestGap = nil, math.huge
	for mask = 0, 2 ^ (#entries - 1) - 1 do -- kelompok terakhir selalu di B
		local sides, biggest, rating = { {}, {} } :: { { Entry } }, { 0, 0 }, { 0, 0 }
		local count, wantsParty = { 0, 0 }, { false, false }
		for index, entry in entries do
			local side = if bit32.btest(mask, bit32.lshift(1, index - 1)) then 1 else 2
			table.insert(sides[side], entry)
			local size = #entry.Players
			count[side] += size
			biggest[side] = math.max(biggest[side], size)
			rating[side] += ratingOf(entry)
			wantsParty[side] = wantsParty[side] or (size >= 4 and now - entry.At < Ranked.Search.AnyParty)
		end
		local fair = (not wantsParty[1] or biggest[2] >= 3) and (not wantsParty[2] or biggest[1] >= 3)
		if count[1] == count[2] and fair and math.abs(rating[1] - rating[2]) < bestGap then
			bestGap = math.abs(rating[1] - rating[2])
			local match: Match = { A = {}, B = {}, Keys = {} }
			for side, team in { match.A, match.B } do
				for _, entry in sides[side] do
					table.move(entry.Players, 1, #entry.Players, #team + 1, team)
					table.insert(match.Keys, entry.Key)
				end
			end
			best = match
		end
	end
	return best, bestGap
end

-- Ranked: tepat 5 lawan 5 dari kelompok yang ratingnya berdekatan dengan kelompok terlama, atau nil. entries terurut dari yang terlama
function Queue.PackRanked(entries: { Entry }, now: number): Match?
	local shapes = teamShapes(Rules.TeamSize, Rules.TeamSize)
	local function reach(entry: Entry): number
		return math.min(Ranked.Search.Max, 1 + (now - entry.At) // Ranked.Search.Every) * 100
	end
	for _, anchor in entries do
		local near = ratingOf(anchor) / #anchor.Players
		local bySize: { { Entry } } = {}
		for size = 1, Rules.TeamSize do
			bySize[size] = {}
		end
		table.insert(bySize[#anchor.Players], anchor)
		for _, entry in entries do
			local gap = math.abs(ratingOf(entry) / #entry.Players - near)
			if entry ~= anchor and gap <= math.min(reach(anchor), reach(entry)) then
				table.insert(bySize[#entry.Players], entry)
			end
		end
		local best: Match?, bestGap = nil, math.huge
		for first = 1, #shapes do
			for second = first, #shapes do
				local used, picked = table.create(Rules.TeamSize, 0), {}
				for _, shape in { shapes[first], shapes[second] } do
					for _, size in shape do
						used[size] += 1
						table.insert(picked, bySize[size][used[size]]) -- yang tidak ada dilewati, jadi jumlahnya kurang
					end
				end
				if #picked == #shapes[first] + #shapes[second] and used[#anchor.Players] > 0 then
					local match, gap = split(picked, now)
					if match and gap < bestGap then
						best, bestGap = match, gap
					end
				end
			end
		end
		if best then
			return best
		end
	end
	return nil
end

-- Jarak divisi terjauh di antara pemain ini (GDD: Ranked, penalti party)
function Queue.Gap(players: { Player }): number
	local low, high = math.huge, 0
	for _, player in players do
		local data = PlayerData.Get(player)
		if data then
			local division = Ranked.DivisionOf(data.Ranked.Rating)
			low, high = math.min(low, division), math.max(high, division)
		end
	end
	return math.max(0, high - low)
end

-- Alasan pemain ini belum boleh antre mode itu, atau nil
function Queue.Refusal(players: { Player }, mode: string): string?
	if workspace:GetAttribute("Switch_" .. mode) == "Off" then -- dari admin menu (ServerScriptService/Switches)
		return `{string.upper(mode)} IS CLOSED FOR NOW`
	elseif mode ~= "Ranked" then
		return nil
	end
	for _, player in players do
		local lock = if PlayerData.Get(player) then Ranked.LockOf(player) else "LOADING"
		if lock then
			return if #players > 1 then `{string.upper(player.DisplayName)}: {lock}` else `RANKED: {lock}`
		end
	end
	return if Queue.Gap(players) > Ranked.MaxGap then "RANKS ARE TOO FAR APART TO QUEUE TOGETHER" else nil
end

local function entryOf(group: Group): any
	local entry: any = { Players = {}, At = group.At }
	if group.Mode == "Ranked" then
		entry.Ratings, entry.Placement = {}, {}
	end
	for index, player in group.Players do
		entry.Players[index] = player.UserId
		if group.Mode == "Ranked" then
			local data = PlayerData.Get(player)
			local ranked = data and data.Ranked
			entry.Ratings[index] = if ranked then ranked.Rating else Ranked.Start
			entry.Placement[index] = ranked ~= nil and ranked.Played < Ranked.Placement
		end
	end
	return entry
end

local function clear(group: Group)
	for _, player in group.Players do
		player:SetAttribute("QueuedAt", nil)
	end
end

local function queueMap(mode: string): MemoryStoreSortedMap
	return MemoryStoreService:GetSortedMap(mode .. "Queue")
end

local function remove(mode: string, key: string)
	task.spawn(pcall, function()
		queueMap(mode):RemoveAsync(key)
	end)
end

-- Ranked: true kalau semua pemain di match ini menekan ACCEPT. Kalau tidak, kelompok yang sudah menerima kembali ke antrean
-- dengan urutan lamanya, dan yang tidak menerima keluar dari antrean
local function accepted(group: Group, match: string, deadline: number): boolean
	if RankedAccept(match, group.Players, deadline) then
		return true
	end
	local ready: { Player } = {}
	for _, player in group.Players do
		if player.Parent ~= Players then
			continue
		elseif not player:GetAttribute("Accepted") then
			clear(group)
			group.Tell(if #group.Players > 1 then `{string.upper(player.DisplayName)} DIDN'T ACCEPT THE MATCH` else "YOU DIDN'T ACCEPT THE MATCH")
			return false
		end
		table.insert(ready, player)
	end
	if #ready > 0 then
		group.Tell("SOMEONE DIDN'T ACCEPT. SEARCHING AGAIN")
		Queue.Join(ready, group.Mode, group.At, group.OnMatch, group.Tell)
	end
	return false
end

-- Memperpanjang entri sendiri, dan sekaligus melihat apakah sudah terambil sebuah match
local function beat(key: string, group: Group)
	local found: string?, deadline = nil, 0
	local ok, message = pcall(function()
		queueMap(group.Mode):UpdateAsync(key, function(old: any)
			found, deadline = old and old.Match, old and old.Until or 0
			if found or groups[key] ~= group then
				return nil
			end
			return entryOf(group), group.At
		end, EXPIRE)
	end)
	if groups[key] ~= group then
		remove(group.Mode, key) -- batal selama permintaan berjalan
	elseif found then
		groups[key] = nil
		remove(group.Mode, key)
		if group.Mode ~= "Ranked" or accepted(group, found, deadline) then
			group.OnMatch(found, group.Players) -- tanpa yang sudah keluar selama antre
		end
	elseif ok then
		group.Fails = 0
	else
		group.Fails += 1
		warn(`Queue update failed: {message}`)
		if group.Fails >= MAX_FAILS then
			groups[key] = nil
			remove(group.Mode, key)
			clear(group)
			group.Tell(nil)
		end
	end
end

local function claim(mode: string, entries: { Entry }, now: number)
	while true do
		local match = if mode == "Ranked" then Queue.PackRanked(entries, now) else Queue.Pack(entries, now)
		if not match then
			return
		end
		local id = HttpService:GenerateGUID(false)
		local roster: any = { Mode = mode, A = match.A, B = match.B }
		local left: { Entry } = {}
		if mode == "Ranked" then
			roster.Ratings, roster.Placement, roster.Groups = {}, {}, {}
		end
		for _, entry in entries do
			if not table.find(match.Keys, entry.Key) then
				table.insert(left, entry)
			elseif entry.Ratings and entry.Placement then
				for index, userId in entry.Players do
					roster.Ratings[tostring(userId)] = entry.Ratings[index]
					roster.Placement[tostring(userId)] = entry.Placement[index]
				end
				table.insert(roster.Groups, { Players = entry.Players, At = entry.At })
			end
		end
		MemoryStoreService:GetHashMap("MatchRoster"):SetAsync(id, roster, ROSTER_EXPIRE)
		for _, key in match.Keys do
			-- Yang batal tepat sebelum ini tidak ikut; di Casual slotnya diisi bot, di Ranked match-nya tidak jadi
			queueMap(mode):UpdateAsync(key, function(old: any, sortKey: any)
				if not old or old.Match then
					return nil
				end
				old.Match = id
				old.Until = os.time() + POLL + Ranked.AcceptTime -- POLL: lobby lain baru melihatnya di pembaruan berikutnya
				return old, sortKey
			end, EXPIRE * 2)
		end
		entries = left
	end
end

local function lead(mode: string)
	local now, leading = os.time(), false
	MemoryStoreService:GetHashMap(mode .. "Leader"):UpdateAsync("Leader", function(old: any)
		leading = not old or old.Server == server or now >= old.Until
		if not leading then
			lastCount[mode] = old.Count
			return nil
		end
		return { Server = server, Until = now + LEASE, Count = lastCount[mode] or 0 }
	end, LEASE)
	if not leading then
		return
	end
	local entries: { Entry } = {}
	local count = 0
	for _, item in queueMap(mode):GetRangeAsync(Enum.SortDirection.Ascending, 100) do
		local value = item.value
		if not value.Match then
			table.insert(entries, { Key = item.key, Players = value.Players, At = value.At, Ratings = value.Ratings, Placement = value.Placement })
			count += #value.Players
		end
	end
	lastCount[mode] = count
	claim(mode, entries, now)
end

-- Attribute Workspace CasualQueueCount dan RankedQueueCount, dibaca Controllers/QueueHud
local function showCount(mode: string)
	local mine = 0
	for _, group in groups do
		if group.Mode == mode then
			mine += #group.Players
		end
	end
	workspace:SetAttribute(mode .. "QueueCount", math.max(mine, lastCount[mode] or 0))
end

-- at = waktu mulai antre; yang lama dipakai lagi kalau match-nya batal, supaya tetap di depan
function Queue.Join(players: { Player }, mode: string, at: number, onMatch: (string, { Player }) -> (), tell: (string?) -> ())
	local key = HttpService:GenerateGUID(false)
	local group: Group = { Mode = mode, Players = table.clone(players), At = at, Fails = 0, OnMatch = onMatch, Tell = tell }
	groups[key] = group
	for _, player in players do
		player:SetAttribute("QueueMode", mode)
		player:SetAttribute("QueuedAt", at)
	end
	showCount(mode)
	task.spawn(beat, key, group)
end

local function find(player: Player): (string?, Group?)
	for key, group in groups do
		if table.find(group.Players, player) then
			return key, group
		end
	end
	return nil, nil
end

-- Membatalkan antrean seluruh kelompok pemain ini
function Queue.Cancel(player: Player)
	local key, group = find(player)
	if key and group then
		groups[key] = nil
		remove(group.Mode, key)
		clear(group)
		showCount(group.Mode)
	end
end

-- Hanya pemain ini yang keluar; sisa party tetap antre
function Queue.Remove(player: Player)
	local key, group = find(player)
	if not (key and group) then
		return
	end
	if #group.Players == 1 then
		Queue.Cancel(player)
		return
	end
	table.remove(group.Players, table.find(group.Players, player))
	player:SetAttribute("QueuedAt", nil)
	showCount(group.Mode)
	task.spawn(beat, key, group) -- langsung, supaya slotnya tidak dihitung lagi
end

task.spawn(function()
	while true do
		for _, group in table.clone(groups) do
			if workspace:GetAttribute("Switch_" .. group.Mode) == "Off" then -- ditutup saat mereka sedang antre
				Queue.Cancel(group.Players[1])
				group.Tell(`{string.upper(group.Mode)} IS CLOSED FOR NOW`)
			end
		end
		local active: { [string]: boolean } = {}
		for _, group in groups do
			active[group.Mode] = true
		end
		for mode in active do
			local ok, message = pcall(lead, mode)
			if not ok then
				warn(`Queue match-up failed: {message}`)
			end
		end
		for key, group in table.clone(groups) do
			task.spawn(beat, key, group)
		end
		for mode in active do
			showCount(mode)
		end
		task.wait(POLL)
	end
end)

return Queue
