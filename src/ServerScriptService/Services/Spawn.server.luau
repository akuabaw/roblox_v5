--!strict
-- Memunculkan pemain saat masuk dan setelah mati. Cara dan tempat munculnya ada di Spawner.

local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local Spawner = require(ServerScriptService.Spawner)

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		humanoid.Died:Once(function()
			task.wait(Players.RespawnTime)
			if player.Character == character then
				Spawner.Spawn(player)
			end
		end)
	end)
	Spawner.Spawn(player)
end

-- Tunggu Services/PilihMap selesai memasang map
while not workspace:GetAttribute("MapSiap") do
	task.wait()
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end
