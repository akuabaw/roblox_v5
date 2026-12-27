--!strict
-- Tombol di layar (buka pintu, naik mobil) disembunyikan selama pemain duduk di mobil.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer

local function onCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local function update()
		ProximityPromptService.Enabled = humanoid.SeatPart == nil
	end
	humanoid:GetPropertyChangedSignal("SeatPart"):Connect(update)
	update()
end

player.CharacterAdded:Connect(onCharacter)
if player.Character then
	onCharacter(player.Character)
end
