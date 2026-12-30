--!strict
-- Penanda tim: meneruskan titik yang ditandai pemain ke rekan setimnya saja. Tampilannya di Controllers/Mark.
-- Titik tidak mengikuti musuh yang bergerak, jadi tidak membocorkan posisinya di balik tembok.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config.Mark)

local remote = Instance.new("RemoteEvent")
remote.Name = "Mark"
remote.Parent = ReplicatedStorage.Remotes

local readyAt: { [Player]: number } = {}
Players.PlayerRemoving:Connect(function(player)
	readyAt[player] = nil
end)

remote.OnServerEvent:Connect(function(player: Player, position: unknown, enemy: unknown)
	local state = workspace:GetAttribute("RoundState")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if (state ~= "Prep" and state ~= "Combat") or not player.Team or not root or (root:GetAttribute("Health") or 0) <= 0 then
		return
	end
	-- Perbandingan dengan NaN selalu salah, jadi titik yang tidak wajar ikut ditolak
	if typeof(position) ~= "Vector3" or not ((position - root.Position).Magnitude <= Config.Range + 50) then
		return
	end
	local now = os.clock()
	if now < (readyAt[player] or 0) then
		return
	end
	readyAt[player] = now + Config.Cooldown
	for _, mate in player.Team:GetPlayers() do
		remote:FireClient(mate, player, position, enemy == true)
	end
end)
