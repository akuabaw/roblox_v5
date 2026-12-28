--!strict
-- Memindahkan pemain dari Lobby ke Match, atau ke arena FFA di Lobby. Client hanya mengirim nama mode; tujuan dan servernya ditentukan di sini.
-- shortcut: belum ada antrean, party, dan bot; ganti dengan antrean MemoryStore di Fase 4 (GDD: Matchmaking).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TeleportService = game:GetService("TeleportService")

local Modes = require(ReplicatedStorage.Config.Modes)
local Rules = require(ReplicatedStorage.Config.Rules)
local Spawner = require(ServerScriptService.Spawner)

local MAX_ATTEMPTS = 4
local RETRY_DELAY, FLOOD_DELAY = 1, 15 -- detik
local JOIN_TIMEOUT = 60 -- detik; setelah ini pemain boleh mencoba lagi

type Join = { Mode: Modes.Mode, Attempts: number }
local joins: { [Player]: Join } = {}
-- Pemain dari lobby yang sama masuk ke server privat yang sama, sampai server itu penuh
local privateServers: { [string]: string } = {}

local remote = Instance.new("RemoteEvent")
remote.Name = "Play" -- client: nama mode; server: false = gagal masuk, dan alasannya kalau ada
remote.Parent = ReplicatedStorage.Remotes
local leaveArena = Instance.new("RemoteEvent")
leaveArena.Name = "LeaveArena"
leaveArena.Parent = ReplicatedStorage.Remotes

-- Dipakai Services.Party: StartParty(anggota, nama mode) memindahkan satu party; Failed(pemain) = tidak jadi pindah place
local startParty = Instance.new("BindableEvent")
startParty.Name = "StartParty"
startParty.Parent = script
local failed = Instance.new("BindableEvent")
failed.Name = "Failed"
failed.Parent = script

local function fail(player: Player, join: Join)
	if joins[player] == join then
		joins[player] = nil
		failed:Fire(player)
		remote:FireClient(player, false)
	end
end

local function makeOptions(mode: Modes.Mode): TeleportOptions
	local options = Instance.new("TeleportOptions")
	if mode.Private then
		local id = privateServers[mode.Id] or HttpService:GenerateGUID(false)
		privateServers[mode.Id] = id
		options.ReservedServerId = id
	end
	return options
end

local function teleport(player: Player, join: Join)
	while joins[player] == join do
		join.Attempts += 1
		if join.Attempts > MAX_ATTEMPTS then
			fail(player, join)
			return
		end
		local options = makeOptions(join.Mode)
		local ok, message = pcall(TeleportService.TeleportAsync, TeleportService, Modes.MatchPlaceId, { player }, options)
		if ok then
			return -- kegagalan setelah ini datang lewat TeleportInitFailed
		end
		warn(`Teleport to {join.Mode.Id} failed: {message}`)
		task.wait(RETRY_DELAY)
	end
end

TeleportService.TeleportInitFailed:Connect(function(player, result, message, _, options)
	local join = joins[player :: Player]
	if not join then
		return
	end
	warn(`Teleport to {join.Mode.Id} failed: {result.Name} {message}`)
	if result == Enum.TeleportResult.GameFull or result == Enum.TeleportResult.GameEnded then
		-- Hanya diganti kalau belum diganti pemain lain yang gagal bersamaan
		if options and privateServers[join.Mode.Id] == (options :: TeleportOptions).ReservedServerId then
			privateServers[join.Mode.Id] = nil
		end
	elseif result == Enum.TeleportResult.Flooded then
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

remote.OnServerEvent:Connect(function(player: Player, id: unknown)
	if joins[player] then
		return -- sedang dipindahkan
	end
	for _, mode in Modes.List do
		if mode.Id == id and not mode.Locked then
			if mode.Arena then
				enterArena({ player })
				return
			end
			local join: Join = { Mode = mode, Attempts = 0 }
			joins[player] = join
			task.delay(JOIN_TIMEOUT, fail, player, join)
			teleport(player, join)
			return
		end
	end
end)

startParty.Event:Connect(function(members: { Player }, id: string)
	for _, mode in Modes.List do
		if mode.Id == id and not mode.Locked then
			if mode.Arena then
				enterArena(members)
				return
			end
			local group: { Player } = {}
			for _, player in members do
				if not joins[player] then
					local join: Join = { Mode = mode, Attempts = 1 }
					joins[player] = join
					task.delay(JOIN_TIMEOUT, fail, player, join)
					table.insert(group, player)
				end
			end
			if #group == 0 then
				return
			end
			local ok, message = pcall(TeleportService.TeleportAsync, TeleportService, Modes.MatchPlaceId, group, makeOptions(mode))
			if not ok then
				-- Dicoba lagi satu per satu; servernya tetap sama
				warn(`Party teleport to {id} failed: {message}`)
				for _, player in group do
					task.delay(RETRY_DELAY, teleport, player, joins[player])
				end
			end
			return
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	joins[player] = nil
end)
