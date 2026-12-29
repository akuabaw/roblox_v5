--!strict
-- Antrean Casual antar server (GDD: Matchmaking). Satu kelompok (solo atau party) = satu entri di MemoryStore, jadi party
-- tidak pernah terpisah. Tiap lobby memperbarui entri miliknya; satu lobby bergiliran menyusun match dari semua entri,
-- menandai entri yang terambil, dan lobby asalnya yang memindahkan pemainnya.
-- Susunan tim disimpan di "CasualRoster" dengan kunci id server privat; dibaca Services/Round di Match.
-- shortcut: 100 kelompok terlama per giliran dan tanpa pilihan region; tambah saat antrean ramai

local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modes = require(ReplicatedStorage.Config.Modes)
local Rules = require(ReplicatedStorage.Config.Rules)

local POLL = 4 -- detik antar pembaruan
local EXPIRE = 30 -- detik; entri dari server yang mati hilang sendiri
local LEASE = 12 -- detik satu server memegang tugas menyusun
local ROSTER_EXPIRE = 900
local MAX_FAILS = 4 -- pembaruan gagal berturut-turut sebelum menyerah

export type Entry = { Key: string, Players: { number }, At: number }
export type Match = { A: { number }, B: { number }, Keys: { string } }
export type Group = { Players: { Player }, At: number, Fails: number, OnMatch: (string, { Player }) -> (), OnFail: () -> () }

local server = HttpService:GenerateGUID(false)
local groups: { [string]: Group } = {} -- milik server ini
local lastCount = 0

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

local function userIds(group: Group): { number }
	local list = {}
	for index, player in group.Players do
		list[index] = player.UserId
	end
	return list
end

local function clear(group: Group)
	for _, player in group.Players do
		player:SetAttribute("QueuedAt", nil)
	end
end

local function remove(key: string)
	task.spawn(pcall, function()
		MemoryStoreService:GetSortedMap("CasualQueue"):RemoveAsync(key)
	end)
end

-- Memperpanjang entri sendiri, dan sekaligus melihat apakah sudah terambil sebuah match
local function beat(key: string, group: Group)
	local found: string? = nil
	local ok, message = pcall(function()
		MemoryStoreService:GetSortedMap("CasualQueue"):UpdateAsync(key, function(old: any)
			found = old and old.Match
			if found or groups[key] ~= group then
				return nil
			end
			return { Players = userIds(group), At = group.At }, group.At
		end, EXPIRE)
	end)
	if groups[key] ~= group then
		remove(key) -- batal selama permintaan berjalan
	elseif found then
		groups[key] = nil
		remove(key)
		group.OnMatch(found, group.Players) -- tanpa yang sudah keluar selama antre
	elseif ok then
		group.Fails = 0
	else
		group.Fails += 1
		warn(`Queue update failed: {message}`)
		if group.Fails >= MAX_FAILS then
			groups[key] = nil
			remove(key)
			clear(group)
			group.OnFail()
		end
	end
end

local function claim(entries: { Entry }, now: number)
	while true do
		local match = Queue.Pack(entries, now)
		if not match then
			return
		end
		local id = HttpService:GenerateGUID(false)
		MemoryStoreService:GetHashMap("CasualRoster"):SetAsync(id, { A = match.A, B = match.B }, ROSTER_EXPIRE)
		for _, key in match.Keys do
			-- Yang batal tepat sebelum ini tidak ikut; slotnya diisi bot
			MemoryStoreService:GetSortedMap("CasualQueue"):UpdateAsync(key, function(old: any, sortKey: any)
				if not old or old.Match then
					return nil
				end
				old.Match = id
				return old, sortKey
			end, EXPIRE * 2)
		end
		local left: { Entry } = {}
		for _, entry in entries do
			if not table.find(match.Keys, entry.Key) then
				table.insert(left, entry)
			end
		end
		entries = left
	end
end

local function lead()
	local now, leading = os.time(), false
	MemoryStoreService:GetHashMap("CasualLeader"):UpdateAsync("Leader", function(old: any)
		leading = not old or old.Server == server or now >= old.Until
		if not leading then
			lastCount = old.Count
			return nil
		end
		return { Server = server, Until = now + LEASE, Count = lastCount }
	end, LEASE)
	if not leading then
		return
	end
	local entries: { Entry } = {}
	local count = 0
	for _, item in MemoryStoreService:GetSortedMap("CasualQueue"):GetRangeAsync(Enum.SortDirection.Ascending, 100) do
		if not item.value.Match then
			table.insert(entries, { Key = item.key, Players = item.value.Players, At = item.value.At })
			count += #item.value.Players
		end
	end
	lastCount = count
	claim(entries, now)
end

local function showCount()
	local mine = 0
	for _, group in groups do
		mine += #group.Players
	end
	workspace:SetAttribute("QueueCount", math.max(mine, lastCount))
end

function Queue.Join(players: { Player }, onMatch: (string, { Player }) -> (), onFail: () -> ())
	local key = HttpService:GenerateGUID(false)
	local group: Group = { Players = table.clone(players), At = os.time(), Fails = 0, OnMatch = onMatch, OnFail = onFail }
	groups[key] = group
	for _, player in players do
		player:SetAttribute("QueuedAt", workspace:GetServerTimeNow())
	end
	showCount()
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
		remove(key)
		clear(group)
		showCount()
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
	showCount()
	task.spawn(beat, key, group) -- langsung, supaya slotnya tidak dihitung lagi
end

task.spawn(function()
	while true do
		if next(groups) then
			local ok, message = pcall(lead)
			if not ok then
				warn(`Queue match-up failed: {message}`)
			end
			for key, group in table.clone(groups) do
				task.spawn(beat, key, group)
			end
			showCount()
		end
		task.wait(POLL)
	end
end)

return Queue
