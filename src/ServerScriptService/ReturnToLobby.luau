--!strict
-- Memindahkan pemain dari Match ke Lobby: lewat tombol LEAVE (Controllers/LeaveMenu), atau semuanya setelah match selesai.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local LOBBY_PLACE_ID = 73327325398265 -- Test Fire
local MAX_ATTEMPTS = 4
local RETRY_DELAY, FLOOD_DELAY = 1, 15 -- detik
local TIMEOUT = 60 -- detik; setelah ini boleh dicoba lagi

type Trip = { Attempts: number }
local trips: { [Player]: Trip } = {}

local remote = Instance.new("RemoteEvent")
remote.Name = "LeaveMatch" -- client: minta keluar; server: gagal, tombolnya boleh dipakai lagi
remote.Parent = ReplicatedStorage.Remotes

local ReturnToLobby = {}

local function stop(player: Player, trip: Trip)
	if trips[player] == trip then
		trips[player] = nil
		remote:FireClient(player)
	end
end

local function retry(player: Player, trip: Trip)
	while trips[player] == trip do
		trip.Attempts += 1
		if trip.Attempts > MAX_ATTEMPTS then
			stop(player, trip)
			return
		end
		local ok, message = pcall(TeleportService.TeleportAsync, TeleportService, LOBBY_PLACE_ID, { player })
		if ok then
			return -- kegagalan setelah ini datang lewat TeleportInitFailed
		end
		warn(`Teleport to lobby failed: {message}`)
		task.wait(RETRY_DELAY)
	end
end

-- Dipindah bersama, jadi mereka sampai di server Lobby yang sama
function ReturnToLobby.Send(players: { Player })
	local group: { Player } = {}
	for _, player in players do
		if player.Parent == Players and not trips[player] then
			local trip: Trip = { Attempts = 1 }
			trips[player] = trip
			task.delay(TIMEOUT, stop, player, trip)
			table.insert(group, player)
		end
	end
	if #group == 0 then
		return
	end
	local ok, message = pcall(TeleportService.TeleportAsync, TeleportService, LOBBY_PLACE_ID, group)
	if not ok then
		warn(`Teleport to lobby failed: {message}`)
		for _, player in group do
			task.delay(RETRY_DELAY, retry, player, trips[player])
		end
	end
end

TeleportService.TeleportInitFailed:Connect(function(player, result, message)
	local trip = trips[player :: Player]
	if not trip then
		return
	end
	warn(`Teleport to lobby failed: {result.Name} {message}`)
	task.wait(if result == Enum.TeleportResult.Flooded then FLOOD_DELAY else RETRY_DELAY)
	retry(player :: Player, trip)
end)

remote.OnServerEvent:Connect(function(player: Player)
	ReturnToLobby.Send({ player })
end)
Players.PlayerRemoving:Connect(function(player)
	trips[player] = nil
end)

return ReturnToLobby
