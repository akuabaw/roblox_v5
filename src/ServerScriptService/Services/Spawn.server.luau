--!strict
-- Memunculkan pemain dengan badan yang sama untuk semua (Config/Avatar). Players.CharacterAutoLoads harus mati.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Avatar = require(ReplicatedStorage.Config.Avatar)

local function spawnCharacter(player: Player)
	if not player.Parent then
		return
	end
	local ok, message = pcall(player.LoadCharacterWithAvatarRulesAsync, player, { AvatarRules = Avatar.AvatarRules })
	if not ok and player.Parent then
		warn(`Uniform body failed for {player.UserId}: {message}`)
		player:LoadCharacterAsync() -- lebih baik badan sendiri daripada tidak spawn
	end
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		humanoid.Died:Once(function()
			task.wait(Players.RespawnTime)
			if player.Character == character then
				spawnCharacter(player)
			end
		end)
	end)
	spawnCharacter(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end
