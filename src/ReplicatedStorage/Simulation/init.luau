--!strict
-- Satu-satunya pintu masuk gameplay Server Authority. Dijalankan oleh script Client dan Server di bawahnya.
-- Mekanik ditulis di modul grup (GROUPS), bukan di sini.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local CONTEXT_NAME = "GameplayContext"

local GROUPS: { any } = {
	require(script.Combat),
	require(script.Vehicle),
}

local Simulation = {}

local function addInputContext(player: Player)
	local context = Instance.new("InputContext")
	context.Name = CONTEXT_NAME
	for _, group in GROUPS do
		for name, keys in group.Actions do
			local action = Instance.new("InputAction")
			action.Name = name
			action.Type = Enum.InputActionType.Bool
			for _, key in keys do
				local binding = Instance.new("InputBinding")
				binding.KeyCode = key
				binding.Parent = action
			end
			action.Parent = context
		end
	end
	context.Parent = player
end

-- Berjalan di client dan server, dan diulang saat resimulasi.
local function simulate(deltaTime: number)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local context = player:FindFirstChild(CONTEXT_NAME)
		if not (character and root and humanoid and context) then
			continue
		end
		if RunService:GetPredictionStatus(root) == Enum.PredictionStatus.None then
			continue
		end
		for _, group in GROUPS do
			group.SimulatePlayer(player, character, humanoid, root, context, deltaTime)
		end
	end
	for _, group in GROUPS do
		if group.Simulate then -- yang tidak terikat ke satu pemain, misalnya mobil
			group.Simulate(deltaTime)
		end
	end
end

function Simulation.Start()
	for _, group in GROUPS do
		group.Start()
	end
	if RunService:IsServer() then
		Players.PlayerAdded:Connect(addInputContext)
		for _, player in Players:GetPlayers() do
			addInputContext(player)
		end
	end
	-- 60 Hz karena senjata tercepat menembak tiap 0,067 detik
	RunService:BindToSimulation(simulate, Enum.StepFrequency.Hz60)
end

return Simulation
