--!strict
-- Skor dan alur match FFA (GDD: Mode permainan, FFA). Angka ada di Config/Rules. Tampilan: Controllers/FFA.
-- Jalan di Match (mode FFA, semua pemain ikut) dan di arena Lobby (attribute ArenaZone, hanya pemain InArena).
-- Attribute Workspace: MatchEndsAt (jam server) dan MatchResult (teks hasil; selama ada, damage mati).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Combat = require(ReplicatedStorage.Simulation.Combat)
local Rules = require(ReplicatedStorage.Config.Rules)
local Spawner = require(ServerScriptService.Spawner)

while not workspace:GetAttribute("MapSiap") do
	task.wait()
end
if workspace:GetAttribute("Mode") ~= "FFA" and not workspace:GetAttribute("ArenaZone") then
	return
end

local function fighters(): { Player }
	local list: { Player } = {}
	for _, player in Players:GetPlayers() do
		if Spawner.InFFA(player) then
			table.insert(list, player)
		end
	end
	return list
end

local function stat(player: Player, name: string): IntValue?
	local stats = player:FindFirstChild("leaderstats") -- nama ini dibaca daftar pemain bawaan Roblox
	return stats and stats:FindFirstChild(name) :: IntValue?
end

local function value(player: Player, name: string): number
	local object = stat(player, name)
	return if object then object.Value else 0
end

local function add(player: Player, name: string)
	local object = stat(player, name)
	if object and Spawner.InFFA(player) and not workspace:GetAttribute("MatchResult") then
		object.Value += 1
	end
end

local function reset(player: Player)
	for _, name in { "Kills", "Deaths" } do
		local object = stat(player, name)
		if object then
			object.Value = 0
		end
	end
end

local function finish()
	local ranking = fighters()
	table.sort(ranking, function(a, b)
		local killsA, killsB = value(a, "Kills"), value(b, "Kills")
		return if killsA ~= killsB then killsA > killsB else value(a, "Deaths") < value(b, "Deaths")
	end)
	local winner = ranking[1]
	local lines = { if winner and value(winner, "Kills") > 0 then `{winner.DisplayName} WINS` else "NO WINNER" }
	for place = 1, math.min(3, #ranking) do
		table.insert(lines, `{place}. {ranking[place].DisplayName}  -  {value(ranking[place], "Kills")} kills`)
	end
	workspace:SetAttribute("MatchResult", table.concat(lines, "\n"))
end

Combat.OnKill = function(killer: Player, _victim: Model)
	add(killer, "Kills")
	if value(killer, "Kills") >= Rules.FFA.KillsToWin and not workspace:GetAttribute("MatchResult") then
		finish()
	end
end

local function onPlayerAdded(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in { "Kills", "Deaths" } do
		local object = Instance.new("IntValue")
		object.Name = name
		object.Parent = stats
	end
	stats.Parent = player
	-- Masuk dan keluar arena selalu mulai dari nol
	player:GetAttributeChangedSignal("InArena"):Connect(function()
		reset(player)
	end)

	local function onCharacter(character: Model)
		(character:WaitForChild("Humanoid") :: Humanoid).Died:Once(function()
			add(player, "Deaths")
		end)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

-- shortcut: map tetap sama selama server hidup; muat ulang map antar match kalau pemain bosan
while true do
	while #fighters() == 0 do
		task.wait(0.2) -- arena kosong: waktu baru jalan saat ada yang masuk
	end
	workspace:SetAttribute("MatchEndsAt", workspace:GetServerTimeNow() + Rules.FFA.Duration)
	repeat
		task.wait(0.2)
	until workspace:GetAttribute("MatchResult") or workspace:GetServerTimeNow() >= workspace:GetAttribute("MatchEndsAt") :: number or #fighters() == 0
	if #fighters() > 0 then
		if not workspace:GetAttribute("MatchResult") then
			finish()
		end
		task.wait(Rules.FFA.ResultTime)
		for _, player in fighters() do
			reset(player)
			task.spawn(Spawner.Spawn, player)
		end
	end
	workspace:SetAttribute("MatchResult", nil)
end
