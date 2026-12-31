--!strict
-- Admin menu (GDD: Admin menu), di Lobby dan Match. Client hanya mengirim nama tindakan dan angkanya; jabatan diperiksa ulang di setiap
-- permintaan. Tampilannya (ServerStorage.AdminMenu) hanya dikirim ke admin, tetapi itu bukan pengamannya.

local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local TeleportService = game:GetService("TeleportService")
local TextService = game:GetService("TextService")

local AdminData = require(ServerScriptService.AdminData)
local Config = require(ReplicatedStorage.Config.Admin)
local CrewData = require(ServerScriptService.CrewData)
local PlayerData = require(ServerScriptService.PlayerData)
local Switches = require(ServerScriptService.Switches)

local DAY = 86400
local VISIT_TIME = 120 -- detik untuk sampai di server yang ditonton
local FOCUS_TIME = 0.5 -- detik antar pembaruan map di sekitar yang ditonton
local inLobby = workspace:GetAttribute("WeaponZone") ~= nil

local remote = Instance.new("RemoteFunction")
remote.Name = "Admin" -- client: nama tindakan, lalu isinya; jawaban: berhasil atau tidak, lalu hasil atau alasannya
remote.Parent = ReplicatedStorage.Remotes
local watchRemote = Instance.new("RemoteEvent")
watchRemote.Name = "AdminWatch" -- ke client: pemain yang ditonton; nil = berhenti
watchRemote.Parent = ReplicatedStorage.Remotes

local busy: { [Player]: boolean } = {}
local denied: { [Player]: boolean } = {}
local watching: { [Player]: Player } = {}

type Target = { Id: number, Name: string }

local function visits(): MemoryStoreHashMap
	return MemoryStoreService:GetHashMap("AdminVisit" .. (if RunService:IsStudio() then "_Studio" else ""))
end

local function isId(value: any): boolean
	return typeof(value) == "number" and value % 1 == 0 and value > 0 and value < 2 ^ 53
end

local function targetOf(id: any): Target?
	if not isId(id) then
		return nil
	end
	local player = Players:GetPlayerByUserId(id)
	if player then
		return { Id = id, Name = player.Name }
	end
	local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, id)
	return if ok then { Id = id, Name = name } else nil
end

-- Catatan bebas dibaca admin lain, jadi tetap lewat filter teks. nil = gagal diperiksa
local function cleanNote(player: Player, note: any): string?
	if typeof(note) ~= "string" or note == "" then
		return ""
	end
	local length = utf8.len(note)
	if not length or length > Config.NoteLength then
		return nil
	end
	local ok, clean = pcall(function()
		return TextService:FilterStringAsync(note, player.UserId):GetNonChatStringForBroadcastAsync()
	end)
	return if ok then clean else nil
end

-- Alasan admin tidak boleh menindak orang ini, atau nil
local function protected(power: Config.Power, id: number): string?
	local role, known = AdminData.RoleOf(id)
	if not known then
		return "COULDN'T CHECK THIS PLAYER'S ROLE. TRY AGAIN"
	elseif role and Config.Powers[role].Level >= power.Level then
		return "YOU CAN'T DO THIS TO YOURSELF OR ANOTHER ADMIN OF YOUR LEVEL"
	end
	return nil
end

-- Ban yang sedang berlaku (nil = tidak ada), dan apakah riwayatnya bisa dibaca. Di Studio selalu gagal: Roblox hanya mengizinkannya di
-- server asli
local function banOf(id: number): ({ Reason: string, Until: number }?, boolean)
	local ok, page = pcall(function()
		return Players:GetBanHistoryAsync(id):GetCurrentPage()
	end)
	if not ok then
		return nil, false
	end
	local latest: any, latestAt = nil, -math.huge
	for _, item in page :: any do
		local date = DateTime.fromIsoDate(item.StartTime)
		if date and date.UnixTimestampMillis > latestAt then
			latest, latestAt = item, date.UnixTimestampMillis
		end
	end
	if not latest or not latest.Ban then
		return nil, true
	end
	local ends = if latest.Duration < 0 then math.huge else latestAt / 1000 + latest.Duration
	return if ends > os.time() then { Reason = latest.DisplayReason, Until = ends } else nil, true
end

----------------------------------------------------------------------
-- Menonton pemain
----------------------------------------------------------------------

local function sendHome(player: Player)
	if not inLobby then
		(require :: any)(ServerScriptService.ReturnToLobby).Send({ player }) -- hanya ada di Match
	end
end

local function stopWatching(player: Player)
	if watching[player] then
		watching[player] = nil
		player.ReplicationFocus = nil
		watchRemote:FireClient(player, nil)
	end
	if not player.Team then
		sendHome(player) -- di Match ia hanya penonton
	end
end

local function watch(player: Player, target: Player)
	watching[player] = target
	watchRemote:FireClient(player, target)
end

task.spawn(function()
	while true do
		for player, target in watching do
			if player.Team or player:GetAttribute("InArena") then
				stopWatching(player) -- mulai bermain sambil masih menonton
				continue
			end
			local root = target.Character and target.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				player.ReplicationFocus = root
			end
		end
		task.wait(FOCUS_TIME)
	end
end)

-- Datang untuk menonton dari server lain. TeleportData bisa dipalsukan client, jadi yang dipercaya hanya catatan di MemoryStore
local function arrive(player: Player, role: string?)
	local data = player:GetJoinData().TeleportData
	if typeof(data) ~= "table" or not (data :: any).Observe or player.Team then
		return
	end
	local ok, targetId = pcall(function()
		return visits():GetAsync(tostring(player.UserId))
	end)
	local target = if role and ok and targetId then Players:GetPlayerByUserId(targetId) else nil
	if target then
		watch(player, target)
	else
		sendHome(player)
	end
end

----------------------------------------------------------------------
-- Tindakan. Mengembalikan berhasil atau tidak, lalu hasil atau alasannya
----------------------------------------------------------------------

-- Mengubah data pemain di server mana pun ia berada, atau saat ia login lagi. false = belum tentu tersimpan. Yield
local function deliver(id: number, message: { Type: string, [string]: any }): boolean
	local here = Players:GetPlayerByUserId(id)
	if here and PlayerData.Get(here) then
		return PlayerData.Messages[message.Type](here, message)
	end
	local ok, sent = pcall(PlayerData.Send, id, message)
	return ok and sent
end

local actions: { [string]: (Player, Config.Power, any, any, any, any) -> (boolean, any) } = {}

function actions.Find(player, _, text)
	if typeof(text) ~= "string" or #text < 1 or #text > 40 then
		return false, "TYPE A USERNAME OR USER ID"
	end
	local id = tonumber(text)
	if not isId(id) then
		local ok, found = pcall(Players.GetUserIdFromNameAsync, Players, text)
		id = if ok then found else nil
	end
	local target = targetOf(id)
	if not target then
		return false, "PLAYER NOT FOUND"
	end
	local data = PlayerData.Peek(target.Id)
	local place = AdminData.Locate(target.Id)
	local ban, known = banOf(target.Id)
	local crew = if data and data.Crew.Id ~= "" then CrewData.Read(data.Crew.Id) else nil
	AdminData.Log("VIEW", player, target)
	return true, {
		Id = target.Id,
		Name = target.Name,
		Role = (AdminData.RoleOf(target.Id)),
		Place = place and `{place.Place} {place.Server}`,
		Crew = crew and crew.Name,
		Ban = ban and { Reason = ban.Reason, Until = if ban.Until == math.huge then -1 else ban.Until },
		BanKnown = known,
		Data = data and { XP = data.XP, Coins = data.Coins, Casual = data.Casual, Ranked = data.Ranked, Hidden = data.BoardHidden },
	}
end

function actions.Kick(player, power, id, reasonIndex, noteText)
	local target, reason, note = targetOf(id), Config.Reasons[reasonIndex], cleanNote(player, noteText)
	if not target or not reason or not note then
		return false, "CHECK THE PLAYER, REASON, AND NOTE"
	end
	local refused = protected(power, target.Id)
	if refused then
		return false, refused
	end
	if not AdminData.Locate(target.Id, `You were removed by a moderator. Reason: {reason}`) then
		return false, "THIS PLAYER IS NOT ONLINE"
	end
	AdminData.Log("KICK", player, target, reason, note)
	return true, `{target.Name} WAS KICKED`
end

function actions.Ban(player, power, id, dayIndex, reasonIndex, noteText)
	local target, days, reason, note = targetOf(id), Config.BanDays[dayIndex], Config.Reasons[reasonIndex], cleanNote(player, noteText)
	if not target or not days or not reason or not note then
		return false, "CHECK THE PLAYER, REASON, AND NOTE"
	elseif days > power.BanDays then
		return false, `YOU CAN BAN FOR UP TO {power.BanDays} DAYS`
	end
	local refused = protected(power, target.Id)
	if not refused and not power.Unban then
		-- Ban baru menggantikan yang lama, jadi tanpa ini ban permanen bisa dipendekkan
		local ban, known = banOf(target.Id)
		refused = if ban then "ALREADY BANNED" elseif not known then "COULDN'T CHECK CURRENT BANS. TRY AGAIN" else nil
	end
	refused = refused or AdminData.SpendBan(player.UserId, power)
	if refused then
		return false, refused
	end
	local ok, message = pcall(function()
		Players:BanAsync({
			UserIds = { target.Id },
			ApplyToUniverse = true,
			ExcludeAltAccounts = false,
			Duration = if days == math.huge then -1 else days * DAY,
			DisplayReason = reason,
			PrivateReason = `By {player.Name} ({player.UserId}). {note}`,
		})
	end)
	if not ok then
		warn(`Ban failed: {message}`)
		return false, "BAN FAILED. TRY AGAIN"
	end
	local length = if days == math.huge then "PERMANENT" elseif days == 1 then "1 DAY" else `{days} DAYS`
	AdminData.Log(`BAN {length}`, player, target, reason, note)
	return true, `{target.Name} BANNED: {length}`
end

function actions.Unban(player, power, id, noteText)
	local target, note = targetOf(id), cleanNote(player, noteText)
	if not target or not note then
		return false, "CHECK THE PLAYER AND NOTE"
	elseif not power.Unban then
		return false, "NOT ALLOWED"
	end
	local ok, message = pcall(function()
		Players:UnbanAsync({ UserIds = { target.Id }, ApplyToUniverse = true })
	end)
	if not ok then
		warn(`Unban failed: {message}`)
		return false, "UNBAN FAILED. TRY AGAIN"
	end
	AdminData.Log("UNBAN", player, target, nil, note)
	return true, `{target.Name} UNBANNED`
end

function actions.Coins(player, power, id, amount, reasonIndex, noteText)
	local target, reason, note = targetOf(id), Config.CoinReasons[reasonIndex], cleanNote(player, noteText)
	if not target or not reason or not note then
		return false, "CHECK THE PLAYER, REASON, AND NOTE"
	elseif typeof(amount) ~= "number" or amount % 1 ~= 0 or amount == 0 or math.abs(amount) > Config.MaxCoins then
		return false, "TYPE A VALID AMOUNT"
	elseif power.CoinsPerDay <= 0 or (amount < 0 and not power.TakeCoins) then
		return false, "NOT ALLOWED"
	end
	if power.CoinsPerDay < math.huge then -- yang berlimit tidak boleh memberi ke diri sendiri atau admin lain
		local role, known = AdminData.RoleOf(target.Id)
		if role or not known then
			return false, "YOU CAN'T SEND COINS TO AN ADMIN"
		end
	end
	if not PlayerData.Peek(target.Id) then
		return false, "NO SAVED DATA FOR THIS PLAYER"
	end
	local refused = AdminData.SpendCoins(player.UserId, power, target.Id, amount)
	if refused then
		return false, refused
	end
	local sent = deliver(target.Id, { Type = "AdminCoins", Amount = amount })
	local what = if amount > 0 then `COINS +{amount}` else `COINS {amount}`
	-- Yang gagal juga dicatat: pesannya mungkin sempat tersimpan
	AdminData.Log(if sent then what else `{what} (NOT CONFIRMED)`, player, target, reason, note)
	return sent, if sent then `{target.Name}: {what}` else "NOT CONFIRMED. CHECK THE BALANCE BEFORE SENDING AGAIN"
end

function actions.Spectate(player, _, id)
	local target = targetOf(id)
	if not target or target.Id == player.UserId then
		return false, "PLAYER NOT FOUND"
	elseif player.Team or player:GetAttribute("InArena") then
		return false, "LEAVE YOUR MATCH FIRST" -- menonton sambil bermain berarti curang
	end
	local here = Players:GetPlayerByUserId(target.Id)
	if here then
		AdminData.Log("SPECTATE", player, target)
		watch(player, here)
		return true, `WATCHING {target.Name}`
	end
	local place = AdminData.Locate(target.Id)
	if not place then
		return false, "THIS PLAYER IS NOT ONLINE"
	end
	local ok, message = pcall(function()
		visits():SetAsync(tostring(player.UserId), target.Id, VISIT_TIME)
		local options = Instance.new("TeleportOptions")
		if place.Private ~= "" then
			options.ReservedServerId = place.Private
		else
			options.ServerInstanceId = place.Job
		end
		options:SetTeleportData({ Observe = true })
		TeleportService:TeleportAsync(place.PlaceId, { player }, options)
	end)
	if not ok then
		warn(`Admin teleport failed: {message}`)
		return false, "COULDN'T JOIN THAT SERVER"
	end
	AdminData.Log("SPECTATE", player, target)
	return true, "JOINING SERVER"
end

function actions.Flags()
	local list = AdminData.ReadFlags()
	return list ~= nil, list or "FLAGS ARE BUSY. TRY AGAIN"
end

function actions.ClearFlags(player, power, id)
	local target = targetOf(id)
	if not power.Moderate then
		return false, "NOT ALLOWED"
	elseif not target then
		return false, "PLAYER NOT FOUND"
	end
	local refused = protected(power, target.Id)
	if refused then
		return false, refused
	elseif not AdminData.ClearFlags(target.Id) then
		return false, "FLAGS ARE BUSY. TRY AGAIN"
	end
	AdminData.Log("CLEAR FLAGS", player, target)
	return true, `{target.Name}: FLAGS CLEARED`
end

function actions.Announce(player, power, text)
	if not power.Moderate then
		return false, "NOT ALLOWED"
	end
	local clean = cleanNote(player, text)
	if not clean or not string.find(clean, "%S") then
		return false, `TYPE 1 TO {Config.NoteLength} LETTERS`
	elseif clean ~= text then
		return false, "THE TEXT FILTER BLOCKED THIS. CHANGE THE WORDS"
	end
	local refused = AdminData.SpendAnnouncement(player.UserId)
	if refused then
		return false, refused
	elseif not AdminData.Announce(clean) then
		return false, "ANNOUNCEMENT FAILED. TRY AGAIN"
	end
	AdminData.Log("ANNOUNCEMENT", player, nil, nil, clean)
	return true, "ANNOUNCEMENT SENT"
end

function actions.Switch(player, power, index, state)
	local feature = Config.Switches[index]
	if not power.Manage then
		return false, "NOT ALLOWED"
	elseif not feature or not table.find(feature.States, state) then
		return false, "UNKNOWN SWITCH"
	elseif not Switches.Set(feature.Id, state) then
		return false, "NOT SAVED. TRY AGAIN"
	end
	local what = `SWITCH {string.upper(feature.Id)}: {string.upper(state)}`
	AdminData.Log(what, player)
	return true, what
end

function actions.ResetCrew(player, power, id)
	local target = targetOf(id)
	if not power.Moderate then
		return false, "NOT ALLOWED"
	elseif not target then
		return false, "PLAYER NOT FOUND"
	end
	local refused = protected(power, target.Id)
	if refused then
		return false, refused
	end
	local data = PlayerData.Peek(target.Id)
	local crew = if data and data.Crew.Id ~= "" then CrewData.Read(data.Crew.Id, true) else nil
	if not crew then
		return false, "NO CREW FOUND FOR THIS PLAYER"
	end
	local before = `{crew.Name} [{crew.Tag or ""}]`
	refused = CrewData.ResetName(crew.Id)
	if refused then
		return false, refused
	end
	AdminData.Log("RESET CREW NAME", player, target, nil, `Was {before}`)
	return true, `{before} WAS RENAMED`
end

function actions.HideBoard(player, power, id, hidden)
	local target = targetOf(id)
	if not power.Moderate then
		return false, "NOT ALLOWED"
	elseif not target or typeof(hidden) ~= "boolean" then
		return false, "PLAYER NOT FOUND"
	end
	local refused = protected(power, target.Id)
	if refused then
		return false, refused
	elseif not PlayerData.Peek(target.Id) then
		return false, "NO SAVED DATA FOR THIS PLAYER"
	elseif not deliver(target.Id, { Type = "BoardHidden", Hidden = hidden }) then
		return false, "NOT CONFIRMED. TRY AGAIN"
	end
	if hidden then
		(script.Parent :: any).Leaderboard.RemovePlayer:Fire(target.Id)
	end
	AdminData.Log(if hidden then "HIDE FROM LEADERBOARDS" else "SHOW ON LEADERBOARDS", player, target)
	return true, `{target.Name}: {if hidden then "HIDDEN FROM" else "BACK ON"} LEADERBOARDS`
end

-- Membatalkan satu match Ranked untuk semua pesertanya. Aman diulang: tiap pemain hanya membatalkan match yang masih tercatat
function actions.CancelMatch(player, power, id, matchId)
	local target = targetOf(id)
	if not power.Manage then
		return false, "NOT ALLOWED"
	elseif not target or typeof(matchId) ~= "string" then
		return false, "PLAYER NOT FOUND"
	end
	local data = PlayerData.Peek(target.Id)
	local found: PlayerData.RankedMatch? = nil
	for _, match in if data then data.Ranked.Recent else {} do
		if match.Id == matchId then
			found = match
		end
	end
	if not found then
		return false, "THAT MATCH IS NO LONGER LISTED"
	end
	local message, failed = { Type = "RankedCancel", Match = matchId }, 0
	for _, userId in table.clone(found.Players) do
		if userId ~= target.Id and not deliver(userId, message) then
			failed += 1
		end
	end
	-- Yang dilihat admin terakhir, supaya match-nya masih tercatat kalau perlu diulang
	if failed == 0 and not deliver(target.Id, message) then
		failed = 1
	end
	AdminData.Log(if failed == 0 then "CANCEL MATCH" else "CANCEL MATCH (NOT CONFIRMED)", player, target, nil, matchId)
	return failed == 0, if failed == 0 then `MATCH CANCELLED FOR {#found.Players} PLAYERS` else `{failed} PLAYERS NOT CONFIRMED. TRY AGAIN`
end

function actions.Stop(player)
	stopWatching(player)
	return true, "STOPPED WATCHING"
end

function actions.Log(_, power, ago)
	if not power.Log then
		return false, "NOT ALLOWED"
	elseif typeof(ago) ~= "number" or ago % 1 ~= 0 or ago < 0 or ago >= Config.LogDays then
		return false, "NO LOG FOR THAT DAY"
	end
	local list = AdminData.ReadLog(ago)
	return list ~= nil, list or "LOG IS BUSY. TRY AGAIN"
end

remote.OnServerInvoke = function(player: Player, name: unknown, a: unknown, b: unknown, c: unknown, d: unknown): (boolean, any)
	local action = if typeof(name) == "string" then actions[name] else nil
	if not action or denied[player] then
		return false, "NOT ALLOWED"
	elseif busy[player] then
		return false, "PLEASE WAIT"
	end
	busy[player] = true -- satu per satu: menekan dua kali tidak mengirim dua kali, dan jabatannya tidak bisa ditanyakan beruntun
	local role, known = AdminData.RoleOf(player.UserId)
	if not role then
		busy[player] = nil
		if known then
			denied[player] = true
			-- Pemain biasa tidak punya menunya, jadi ini pasti cheat. Setelah yang pertama cukup menambah tandanya, supaya keluar-masuk
			-- server tidak bisa membanjiri log dan Discord
			local count = AdminData.Flag(player, "Admin commands", `Tried {name}`)
			if not count or count == 1 then
				AdminData.Log("DENIED", player, nil, `Tried {name} without a role`)
			end
		end
		return false, "NOT ALLOWED"
	end
	local ok, done, result = pcall(action, player, Config.Powers[role], a, b, c, d)
	busy[player] = nil
	if not ok then
		warn(`Admin action {name} failed: {done}`)
		return false, "SOMETHING WENT WRONG. CHECK THE LOG"
	end
	return done, result
end

local function onPlayerAdded(player: Player)
	local role = AdminData.RoleOf(player.UserId)
	if player.Parent ~= Players then
		return
	end
	if role then
		local gui = Instance.new("ScreenGui") -- pembungkus, supaya script-nya tidak hilang saat respawn
		gui.Name = "AdminMenu"
		gui.ResetOnSpawn = false
		gui:SetAttribute("Role", role)
		ServerStorage.AdminMenu:Clone().Parent = gui
		gui.Parent = player:WaitForChild("PlayerGui")
	end
	arrive(player, role)
end
Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end
Players.PlayerRemoving:Connect(function(player)
	busy[player], denied[player], watching[player] = nil, nil, nil
	for admin, target in watching do
		if target == player then
			stopWatching(admin)
		end
	end
end)
