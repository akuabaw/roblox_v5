--!strict
-- Memindahkan pemain dari Lobby ke Match, atau ke arena FFA di Lobby. Client hanya mengirim nama mode; tujuan dan servernya ditentukan di sini.
-- Mode yang memakai antrean lewat ServerScriptService/Queue; selama antre pemain bebas main FFA atau latihan di Lobby.

local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TeleportService = game:GetService("TeleportService")

local Modes = require(ReplicatedStorage.Config.Modes)
local PlayerData = require(ServerScriptService.PlayerData)
local Queue = require(ServerScriptService.Queue)
local Rules = require(ReplicatedStorage.Config.Rules)
local Spawner = require(ServerScriptService.Spawner)

local MAX_ATTEMPTS = 4
local RETRY_DELAY, FLOOD_DELAY = 1, 15 -- detik
local JOIN_TIMEOUT = 60 -- detik; setelah ini pemain boleh mencoba lagi
local ACTIVE_POLL = 15 -- detik antar pemeriksaan apakah match yang ditinggalkan masih berjalan
local RETURN_TIME = 10 -- detik menunggu anggota party lain setelah match Ranked batal

type Join = { ServerId: string, Attempts: number }
local joins: { [Player]: Join } = {} -- yang sedang dipindahkan ke Match

local remote = Instance.new("RemoteEvent")
remote.Name = "Play" -- client: nama mode; server: false = gagal masuk, dan alasannya kalau ada
remote.Parent = ReplicatedStorage.Remotes
local leaveArena = Instance.new("RemoteEvent")
leaveArena.Name = "LeaveArena"
leaveArena.Parent = ReplicatedStorage.Remotes
local leaveQueue = Instance.new("RemoteEvent")
leaveQueue.Name = "LeaveQueue"
leaveQueue.Parent = ReplicatedStorage.Remotes
local matchChoice = Instance.new("RemoteEvent")
matchChoice.Name = "MatchChoice" -- client: true = REJOIN, false = ABANDON
matchChoice.Parent = ReplicatedStorage.Remotes

-- Dipakai Services.Party: StartParty(anggota, nama mode) memindahkan satu party; Failed(pemain) = tidak jadi pindah place
local startParty = Instance.new("BindableEvent")
startParty.Name = "StartParty"
startParty.Parent = script
local failed = Instance.new("BindableEvent")
failed.Name = "Failed"
failed.Parent = script

-- Match yang ditinggalkan dan masih berjalan (dicatat Match, ServerScriptService/MatchRecord). Attribute ActiveMatch (nama
-- mode-nya) menampilkan pilihan REJOIN / ABANDON di client; selama belum memilih, pemain tidak bisa antre match baru.
local function readActive(player: Player): (boolean, string?)
	local ok, id = pcall(function()
		return MemoryStoreService:GetHashMap("ActiveMatch"):GetAsync(tostring(player.UserId))
	end)
	if not ok then
		warn(`Active match could not be read: {id}`)
		return false, nil
	end
	return true, if id ~= "" then id else nil
end

local watching: { [Player]: boolean } = {}
local function watchActive(player: Player)
	if watching[player] then
		return
	end
	watching[player] = true
	repeat
		local ok, id = readActive(player)
		if ok and id and not player:GetAttribute("ActiveMatch") then
			local read, roster = pcall(function()
				return MemoryStoreService:GetHashMap("MatchRoster"):GetAsync(id)
			end)
			if read then
				player:SetAttribute("ActiveMatch", if roster and roster.Mode then roster.Mode else "Casual")
			end
		elseif ok and not id then
			player:SetAttribute("ActiveMatch", nil)
		end
		task.wait(if ok and not id then 0 else ACTIVE_POLL)
	until player.Parent ~= Players or (ok and not id)
	watching[player] = nil
end

local function fail(player: Player, join: Join)
	if joins[player] == join then
		joins[player] = nil
		player:SetAttribute("QueuedAt", nil)
		player:SetAttribute("MatchFound", nil)
		remote:FireClient(player, false)
		watchActive(player) -- match-nya mungkin sudah mulai tanpa pemain ini
	end
end

local function makeOptions(serverId: string): TeleportOptions
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = serverId
	return options
end

local function teleport(player: Player, join: Join)
	while joins[player] == join do
		join.Attempts += 1
		if join.Attempts > MAX_ATTEMPTS then
			fail(player, join)
			return
		end
		local ok, message = pcall(TeleportService.TeleportAsync, TeleportService, Modes.MatchPlaceId, { player }, makeOptions(join.ServerId))
		if ok then
			return -- kegagalan setelah ini datang lewat TeleportInitFailed
		end
		warn(`Teleport to match failed: {message}`)
		task.wait(RETRY_DELAY)
	end
end

TeleportService.TeleportInitFailed:Connect(function(player, result, message)
	local join = joins[player :: Player]
	if not join then
		return
	end
	warn(`Teleport to match failed: {result.Name} {message}`)
	if result == Enum.TeleportResult.Flooded then
		task.wait(FLOOD_DELAY)
	elseif result == Enum.TeleportResult.Failure then
		task.wait(RETRY_DELAY)
	else
		fail(player :: Player, join)
		return
	end
	teleport(player :: Player, join)
end)

local moving: { [Player]: boolean } = {} -- sedang dimunculkan di arena atau Lobby

local function setInArena(player: Player, value: boolean)
	moving[player] = true
	player:SetAttribute("InArena", value)
	pcall(Spawner.Spawn, player)
	moving[player] = nil
end

-- shortcut: arena penuh berarti ditolak dengan pesan; ganti dengan antrean kalau 12 pemain sering tercapai
local function enterArena(players: { Player })
	local count = 0
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("InArena") then
			count += 1
		end
	end
	local group: { Player } = {}
	for _, player in players do
		failed:Fire(player) -- party tetap di server ini dan bisa memulai lagi
		if player.Parent == Players and not joins[player] and not moving[player] and not player:GetAttribute("InArena") then
			table.insert(group, player)
		end
	end
	local full = count + #group > Rules.FFA.ArenaMaxPlayers -- satu party masuk bersama atau tidak sama sekali
	for _, player in group do
		if full then
			remote:FireClient(player, false, "ARENA IS FULL. TRY AGAIN SOON.")
		else
			task.spawn(setInArena, player, true)
		end
	end
end

leaveArena.OnServerEvent:Connect(function(player: Player)
	if player:GetAttribute("InArena") and not moving[player] then
		setInArena(player, false)
	end
end)

-- Satu kelompok dari lobby ini pindah bersama; yang gagal dicoba lagi satu per satu ke server yang sama
local function sendToMatch(serverId: string, members: { Player })
	local group: { Player } = {}
	for _, player in members do
		if player.Parent == Players and not joins[player] then
			local join: Join = { ServerId = serverId, Attempts = 1 }
			joins[player] = join
			player:SetAttribute("MatchFound", true)
			task.delay(JOIN_TIMEOUT, fail, player, join)
			table.insert(group, player)
		end
	end
	task.wait(Modes.Queue.FoundTime)
	for index = #group, 1, -1 do
		if group[index].Parent ~= Players then
			table.remove(group, index)
		end
	end
	if #group == 0 then
		return
	end
	local ok, message = pcall(TeleportService.TeleportAsync, TeleportService, Modes.MatchPlaceId, group, makeOptions(serverId))
	if not ok then
		warn(`Teleport to match failed: {message}`)
		for _, player in group do
			local join = joins[player]
			if join then
				task.delay(RETRY_DELAY, teleport, player, join)
			end
		end
	end
end

-- at = waktu mulai antre yang lama, untuk yang kembali dari match Ranked yang batal
local function start(members: { Player }, id: unknown, at: number?)
	for _, mode in Modes.List do
		if mode.Id ~= id then
			continue
		end
		local refusal = Queue.Refusal(members, mode.Id)
		if mode.Arena and not refusal then
			enterArena(members)
			return
		end
		for _, player in members do
			if player:GetAttribute("ActiveMatch") then
				refusal = "SOMEONE STILL HAS AN UNFINISHED MATCH."
			end
		end
		local group: { Player } = {}
		for _, player in members do
			failed:Fire(player) -- party tidak terkunci selama antre
			if refusal then
				remote:FireClient(player, false, refusal)
				continue
			end
			if player.Parent == Players and not joins[player] and not player:GetAttribute("QueuedAt") then
				table.insert(group, player)
			end
		end
		if #group > 0 then
			Queue.Join(group, mode.Id, at or os.time(), sendToMatch, function(reason)
				for _, player in group do
					if player.Parent == Players then
						remote:FireClient(player, false, reason or "QUEUE UNAVAILABLE. TRY AGAIN SOON.")
					end
				end
			end)
		end
		return
	end
end

remote.OnServerEvent:Connect(function(player: Player, id: unknown)
	start({ player }, id)
end)
startParty.Event:Connect(function(members: { Player }, id: string)
	start(members, id)
end)

-- Match Ranked yang batal karena ada yang tidak sampai (dicatat MatchRecord.Cancel di Match): kelompoknya langsung antre lagi
-- dengan urutan lamanya, setelah semua yang tersisa sampai di sini
local function resumeQueue(player: Player)
	local key = tostring(player.UserId)
	local ok, back = pcall(function()
		local map = MemoryStoreService:GetHashMap("RankedReturn")
		local value = map:GetAsync(key)
		if value then
			map:RemoveAsync(key)
		end
		return value
	end)
	if not ok or not back then
		return
	end
	local members: { Player } = {}
	local deadline = os.clock() + RETURN_TIME
	repeat
		task.wait(0.5)
		members = {}
		for _, userId in back.Players do
			local mate = Players:GetPlayerByUserId(userId)
			if mate and PlayerData.Get(mate) then
				table.insert(members, mate)
			end
		end
		-- RankedOpen masih kosong di server Lobby yang baru dibuka
	until (#members == #back.Players and workspace:GetAttribute("RankedOpen") ~= nil) or os.clock() >= deadline
	if members[1] == player then -- satu orang mewakili kelompoknya
		start(members, "Ranked", back.At)
	end
end

leaveQueue.OnServerEvent:Connect(Queue.Cancel)

local choosing: { [Player]: boolean } = {}
local function choose(player: Player, rejoin: boolean)
	local ok, id = readActive(player) -- dibaca lagi: match bisa selesai selama pilihannya tampil
	if not ok then
		remote:FireClient(player, false)
	elseif not id then
		player:SetAttribute("ActiveMatch", nil)
		remote:FireClient(player, false, "THAT MATCH HAS ENDED.")
	elseif rejoin then
		Queue.Cancel(player)
		local join: Join = { ServerId = id, Attempts = 0 }
		joins[player] = join
		player:SetAttribute("MatchFound", true)
		task.delay(JOIN_TIMEOUT, fail, player, join)
		teleport(player, join)
	else
		local removed, message = pcall(function()
			MemoryStoreService:GetHashMap("ActiveMatch"):RemoveAsync(tostring(player.UserId))
		end)
		if removed then
			if player:GetAttribute("ActiveMatch") == "Ranked" then
				PlayerData.Update(player, function(data)
					PlayerData.LeaveRanked(data, id, os.time()) -- ratingnya berkurang saat match-nya selesai
				end)
			end
			player:SetAttribute("ActiveMatch", nil) -- slotnya di Match Casual tetap diisi bot
		else
			warn(`Match could not be abandoned: {message}`)
			remote:FireClient(player, false)
		end
	end
end
matchChoice.OnServerEvent:Connect(function(player: Player, rejoin: unknown)
	if player:GetAttribute("ActiveMatch") and not joins[player] and not choosing[player] then
		choosing[player] = true
		choose(player, rejoin == true)
		choosing[player] = nil
	end
end)

Players.PlayerAdded:Connect(function(player)
	task.spawn(resumeQueue, player)
	watchActive(player)
end)
for _, player in Players:GetPlayers() do
	task.spawn(resumeQueue, player)
	task.spawn(watchActive, player)
end

Players.PlayerRemoving:Connect(function(player)
	Queue.Remove(player)
	joins[player] = nil
end)
