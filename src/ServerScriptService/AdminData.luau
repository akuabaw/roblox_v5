--!strict
-- Jabatan admin, limit, log, tanda otomatis, pengumuman, dan mencari pemain di semua server (GDD: Admin menu). Dipakai
-- Services/Admin dan Services/Flags.
-- DataStore "AdminLimits": pemakaian coins dan ban per admin. "AdminLog": satu key per hari (UTC); salinannya dikirim ke Discord.
-- Tanda otomatis ada di MemoryStore "AdminFlags", karena harus terhapus sendiri setelah Config.FlagDays.
-- Alamat webhook Discord hanya ada di Secrets milik game (AdminLogWebhook). Jangan pernah menulisnya di script.

local DataStoreService = game:GetService("DataStoreService")
local GroupService = game:GetService("GroupService")
local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config.Admin)
local CrewData = require(ServerScriptService.CrewData)
local PlayerData = require(ServerScriptService.PlayerData)

local SUFFIX = if RunService:IsStudio() then "_Studio" else ""
local TOPIC = "Admin" .. SUFFIX
local ROLE_TIME = 60 -- detik jabatan dipakai ulang; selama itu role yang dicabut masih berlaku
local FIND_TIME = 3 -- detik menunggu jawaban server lain
local ATTEMPTS = 3
local DAY, HOUR = 86400, 3600

export type Place = { Place: string, Server: string, PlaceId: number, Job: string, Private: string }
export type Entry = {
	At: number, Do: string, By: string, ById: number, To: string?, ToId: number?, Reason: string?, Note: string?, Server: string,
}
export type Flag = { Id: number, Name: string, Total: number, At: number, Server: string, Kinds: { [string]: { Count: number, Note: string } } }
type Record = { Day: number?, Coins: number?, To: { [string]: number }?, Hour: number?, Bans: number?, SaidAt: number? }

local AdminData = {}

local announcement = Instance.new("RemoteEvent")
announcement.Name = "Announcement" -- ke client: teks yang sudah difilter
announcement.Parent = ReplicatedStorage.Remotes

local active = 0 -- log yang belum tersimpan; server menunggunya sebelum tutup
local roles: { [number]: { Name: string?, At: number } } = {}
local ownerId: number? = nil

-- Hasil kedua false = gagal diperiksa. Pemanggil harus menganggapnya bukan admin, dan tidak boleh menindak orang itu
function AdminData.RoleOf(userId: number): (string?, boolean)
	local saved = roles[userId]
	if saved and os.clock() - saved.At < ROLE_TIME then
		return saved.Name, true
	end
	local ok, result = pcall(function(): string?
		ownerId = ownerId or GroupService:GetGroupInfoAsync(Config.GroupId).Owner.Id
		if userId == ownerId then
			return "Owner"
		end
		local best: string? = nil
		for _, role in GroupService:GetRolesInGroupAsync(userId, Config.GroupId).Roles do
			local name = Config.Roles[role.Id]
			if name and (not best or Config.Powers[name].Level > Config.Powers[best].Level) then
				best = name
			end
		end
		return best
	end)
	if not ok then
		warn(`Admin role check failed: {result}`)
		return nil, false
	end
	roles[userId] = { Name = result, At = os.clock() }
	return result, true
end

----------------------------------------------------------------------
-- Limit, dihitung di DataStore supaya pindah server tidak mengulangnya
----------------------------------------------------------------------

-- check memeriksa sekaligus mencatat pemakaiannya, atau mengembalikan alasan penolakan
local function spend(adminId: number, check: (Record) -> string?): string?
	local refused: string? = nil
	local ok, message = pcall(function()
		DataStoreService:GetDataStore("AdminLimits" .. SUFFIX):UpdateAsync(tostring(adminId), function(old: any)
			local record: Record = old or {}
			refused = check(record)
			return if refused then nil else record
		end)
	end)
	if not ok then
		warn(`Admin limit failed: {message}`)
		return "ADMIN DATA IS BUSY. TRY AGAIN"
	end
	return refused
end

function AdminData.CheckCoins(record: Record, power: Config.Power, targetId: number, amount: number, now: number): string?
	if record.Day ~= now // DAY then
		record.Day, record.Coins, record.To = now // DAY, 0, {}
	end
	local to, key = record.To :: { [string]: number }, tostring(targetId)
	local total, given = (record.Coins or 0) + amount, (to[key] or 0) + amount
	if given > power.CoinsPerPlayer then
		return `LIMIT: {power.CoinsPerPlayer} COINS PER PLAYER A DAY. {power.CoinsPerPlayer - given + amount} LEFT`
	elseif total > power.CoinsPerDay then
		return `LIMIT: {power.CoinsPerDay} COINS A DAY. {power.CoinsPerDay - total + amount} LEFT`
	end
	record.Coins, to[key] = total, given
	return nil
end

function AdminData.SpendCoins(adminId: number, power: Config.Power, targetId: number, amount: number): string?
	if power.CoinsPerDay == math.huge then
		return nil
	end
	return spend(adminId, function(record)
		return AdminData.CheckCoins(record, power, targetId, amount, os.time())
	end)
end

function AdminData.SpendBan(adminId: number, power: Config.Power): string?
	if power.BansPerHour == math.huge then
		return nil
	end
	return spend(adminId, function(record)
		if record.Hour ~= os.time() // HOUR then
			record.Hour, record.Bans = os.time() // HOUR, 0
		end
		record.Bans = (record.Bans or 0) + 1
		return if record.Bans :: number > power.BansPerHour then `LIMIT: {power.BansPerHour} BANS AN HOUR` else nil
	end)
end

function AdminData.SpendAnnouncement(adminId: number): string?
	return spend(adminId, function(record)
		local wait = (record.SaidAt or 0) + Config.AnnounceTime - os.time()
		if wait > 0 then
			return `WAIT {wait} SECONDS`
		end
		record.SaidAt = os.time()
		return nil
	end)
end

----------------------------------------------------------------------
-- Tanda otomatis
----------------------------------------------------------------------

local function flags(): MemoryStoreSortedMap
	return MemoryStoreService:GetSortedMap("AdminFlags" .. SUFFIX)
end

-- Mengembalikan berapa kali tanda ini sudah didapat pemain itu; nil = gagal disimpan. Yield
function AdminData.Flag(player: Player, kind: string, note: string): number?
	local count: number? = nil
	active += 1
	local ok, message = pcall(function()
		flags():UpdateAsync(tostring(player.UserId), function(old: any)
			local flag = old or { Kinds = {}, Total = 0 }
			local last = flag.Kinds[kind]
			count = (if last then last.Count else 0) + 1
			flag.Kinds[kind] = { Count = count, Note = note }
			flag.Name, flag.At, flag.Total = player.Name, os.time(), flag.Total + 1
			flag.Server = `{CrewData.PlaceOf(player)} {CrewData.Server}`
			return flag, flag.Total
		end, Config.FlagDays * DAY)
	end)
	active -= 1
	if not ok then
		warn(`Flag failed: {message}`)
		return nil
	end
	return count
end

-- Yang paling sering ditandai di depan; nil = gagal dibaca. Yield
function AdminData.ReadFlags(): { Flag }?
	local ok, items = pcall(function()
		return flags():GetRangeAsync(Enum.SortDirection.Descending, Config.FlagRows)
	end)
	if not ok then
		return nil
	end
	local list = {}
	for _, item in items :: any do
		item.value.Id = tonumber(item.key)
		table.insert(list, item.value)
	end
	return list
end

function AdminData.ClearFlags(userId: number): boolean
	return (pcall(function()
		flags():RemoveAsync(tostring(userId))
	end))
end

----------------------------------------------------------------------
-- Log
----------------------------------------------------------------------

local QUIET = { VIEW = true, SPECTATE = true } -- hanya di database, supaya channel Discord tidak penuh
local COLORS: { [string]: number } = { BAN = 0xF0503C, KICK = 0xF5B335, DENIED = 0xF0503C }
local webhookWarned = false

local function sendToDiscord(entry: Entry)
	local fields = { { name = "Admin", value = `{entry.By} ({entry.ById})`, inline = true } }
	if entry.ToId then
		table.insert(fields, { name = "Player", value = `{entry.To} ({entry.ToId})`, inline = true })
	end
	for _, name in { "Reason", "Note", "Server" } do
		local value = (entry :: any)[name]
		if value and value ~= "" then
			table.insert(fields, { name = name, value = value, inline = false })
		end
	end
	local ok, message = pcall(function()
		local response = HttpService:RequestAsync({
			Url = HttpService:GetSecret("AdminLogWebhook") :: any,
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json" },
			Body = HttpService:JSONEncode({
				allowed_mentions = { parse = {} }, -- catatan berisi @everyone tidak memanggil siapa pun
				embeds = { { title = entry.Do, color = COLORS[string.match(entry.Do, "^%a+") or ""] or 0x5BB8E8, fields = fields, timestamp = DateTime.fromUnixTimestamp(entry.At):ToIsoDate() } },
			}),
		})
		if not response.Success then
			error(`HTTP {response.StatusCode}`)
		end
	end)
	if not ok and not webhookWarned then
		webhookWarned = true -- sekali per server; log di database tetap lengkap
		warn(`Admin log to Discord failed: {message}`)
	end
end

-- Tidak yield
function AdminData.Log(what: string, admin: Player, target: { Id: number, Name: string }?, reason: string?, note: string?)
	local entry: Entry = {
		At = os.time(), Do = what, By = admin.Name, ById = admin.UserId, To = target and target.Name, ToId = target and target.Id,
		Reason = reason, Note = note, Server = `{CrewData.PlaceOf(admin)} {CrewData.Server}`,
	}
	active += 1
	task.spawn(function()
		for attempt = 1, ATTEMPTS do
			local ok, message = pcall(function()
				DataStoreService:GetDataStore("AdminLog" .. SUFFIX):UpdateAsync(`Day_{entry.At // DAY}`, function(old: any)
					local list = old or {}
					table.insert(list, entry)
					table.sort(list, function(a, b) -- yang sempat gagal tersimpan belakangan
						return a.At < b.At
					end)
					return list
				end)
			end)
			if ok then
				break
			end
			warn(`Admin log failed: {message}`)
			task.wait(2 ^ attempt)
		end
		if not QUIET[what] then
			sendToDiscord(entry)
		end
		active -= 1
	end)
end

-- ago = berapa hari yang lalu. Yang terbaru di depan; nil = gagal dibaca. Yield
function AdminData.ReadLog(ago: number): { Entry }?
	local ok, list = pcall(function()
		local options = Instance.new("DataStoreGetOptions")
		options.UseCache = false
		return (DataStoreService:GetDataStore("AdminLog" .. SUFFIX):GetAsync(`Day_{os.time() // DAY - ago}`, options))
	end)
	if not ok then
		return nil
	end
	local result = {}
	for index = #(list or {}), math.max(1, #(list or {}) - Config.LogRows + 1), -1 do
		table.insert(result, (list :: any)[index])
	end
	return result
end

game:BindToClose(function()
	local started = os.clock()
	while active > 0 and os.clock() - started < 25 do
		task.wait(0.1)
	end
end)

----------------------------------------------------------------------
-- Pemain di semua server
----------------------------------------------------------------------

local waiting: { [string]: (Place) -> () } = {}

local function placeOf(player: Player): Place
	return { Place = CrewData.PlaceOf(player), Server = CrewData.Server, PlaceId = game.PlaceId, Job = game.JobId, Private = game.PrivateServerId }
end

-- Bertanya ke semua server; yang ada pemainnya menjawab. kick = sekalian mengeluarkannya dengan tulisan itu. nil = tidak online. Yield
function AdminData.Locate(userId: number, kick: string?): Place?
	local player = Players:GetPlayerByUserId(userId)
	if player then
		local place = placeOf(player)
		if kick then
			player:Kick(kick)
		end
		return place
	end
	local id, found = HttpService:GenerateGUID(false), nil :: Place?
	waiting[id] = function(place)
		found = place
	end
	local ok, message = pcall(function()
		MessagingService:PublishAsync(TOPIC, { Id = id, UserId = userId, Kick = kick })
	end)
	if not ok then
		warn(`Admin find failed: {message}`)
	end
	local started = os.clock()
	while ok and not found and os.clock() - started < FIND_TIME do
		task.wait(0.1)
	end
	waiting[id] = nil
	return found
end

-- Pengumuman ke semua pemain di semua server. false = gagal dikirim. Yield
function AdminData.Announce(text: string): boolean
	local ok, message = pcall(function()
		MessagingService:PublishAsync(TOPIC, { Announce = text })
	end)
	if not ok then
		warn(`Announcement failed: {message}`)
	end
	return ok
end

task.spawn(function()
	while true do
		local ok, message = pcall(function()
			MessagingService:SubscribeAsync(TOPIC, function(packet)
				local data = packet.Data :: any
				if data.Announce then
					announcement:FireAllClients(data.Announce)
					return
				elseif data.Found then
					local answer = waiting[data.Id]
					if answer then
						answer(data.Found)
					end
					return
				end
				local player = Players:GetPlayerByUserId(data.UserId)
				if player then
					local place = placeOf(player)
					if data.Kick then
						player:Kick(data.Kick)
					end
					MessagingService:PublishAsync(TOPIC, { Id = data.Id, Found = place })
				end
			end)
		end)
		if ok then
			return
		end
		warn(`Admin subscribe failed: {message}`)
		task.wait(30)
	end
end)

-- Coins dari admin; negatif = ditarik, berhenti di 0
function PlayerData.Messages.AdminCoins(player: Player, message: any): boolean
	PlayerData.Update(player, function(data)
		data.Coins = math.max(0, data.Coins + message.Amount)
	end)
	return true
end

-- Cek mandiri aturan di GDD
do
	local power, record = Config.Powers.Admin, {}
	assert(not AdminData.CheckCoins(record, power, 1, 1000, 0) and AdminData.CheckCoins(record, power, 1, 1, 0)) -- per pemain
	assert(not AdminData.CheckCoins(record, power, 2, 1000, 0) and not AdminData.CheckCoins(record, power, 3, 1000, 0))
	assert(AdminData.CheckCoins(record, power, 4, 1, DAY - 1) and not AdminData.CheckCoins(record, power, 4, 1, DAY)) -- total, lalu hari baru
	assert(AdminData.CheckCoins({}, Config.Powers.Moderator, 1, 1, 0))
end

return AdminData
