--!strict
-- Memunculkan pemain dengan badan yang sama untuk semua (Config/Avatar). Players.CharacterAutoLoads harus mati.
-- Khusus Match; tempatnya ditentukan Services/Round. Lobby memakai versinya sendiri.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Avatar = require(ReplicatedStorage.Config.Avatar)

local Spawner = {}

-- at = titik di permukaan tanah dan arah hadapnya
function Spawner.Spawn(player: Player, at: CFrame)
	local spot = player.RespawnLocation
	if not spot then
		spot = Instance.new("SpawnLocation")
		spot.Name = "TeamSpawn"
		spot.Size = Vector3.one
		spot.Transparency = 1
		spot.Anchored = true
		spot.CanCollide, spot.CanQuery, spot.CanTouch = false, false, false
		spot.Duration = 0 -- tanpa ForceField; damage sudah mati di luar fase Combat
		spot.Parent = workspace
		player.RespawnLocation = spot
	end
	(spot :: SpawnLocation).CFrame = at
	pcall(player.RequestStreamAroundAsync, player, at.Position, 3)
	if not player.Parent then
		return
	end
	local ok, message = pcall(player.LoadCharacterWithAvatarRulesAsync, player, { AvatarRules = Avatar.AvatarRules })
	if not ok and player.Parent then
		warn(`Uniform body failed for {player.UserId}: {message}`)
		player:LoadCharacterAsync() -- lebih baik badan sendiri daripada tidak spawn
	end
end

Players.PlayerRemoving:Connect(function(player)
	local spot = player.RespawnLocation
	if spot then
		spot:Destroy()
	end
end)

return Spawner
