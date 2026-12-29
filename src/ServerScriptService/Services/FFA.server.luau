--!strict
-- Skor dan alur match FFA (GDD: Mode permainan, FFA). Angka ada di Config/Rules. Tampilan: Controllers/FFA.
-- Jalan di Match (mode FFA, semua pemain ikut) dan di arena Lobby (attribute ArenaZone, hanya pemain InArena).
-- Attribute Workspace: MatchEndsAt (jam server) dan MatchResult (ada = match selesai; damage mati).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Combat = require(ReplicatedStorage.Simulation.Combat)
local FFARewards = require(ReplicatedStorage.Config.FFARewards)
local Rules = require(ReplicatedStorage.Config.Rules)
local Earnings = require(ServerScriptService.Earnings)
local PlayerData = require(ServerScriptService.PlayerData)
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

local joinedAt: { [Player]: number } = {} -- mulai ikut match ini, untuk hadiah waktu bermain
Players.PlayerRemoving:Connect(function(player)
	joinedAt[player] = nil
	Earnings.Reset(player.UserId)
end)

local function reset(player: Player)
	joinedAt[player] = os.clock()
	Earnings.Reset(player.UserId)
	for _, name in { "Kills", "Deaths" } do
		local object = stat(player, name)
		if object then
			object.Value = 0
		end
	end
end

-- Hadiah akhir match. Tidak masuk statistik Casual dan quest main match; tiga besar dengan minimal 1 kill dihitung menang (GDD)
local function payout()
	local ranking = fighters()
	table.sort(ranking, function(a, b) -- sama dengan urutan di Controllers/FFAHud
		if value(a, "Kills") ~= value(b, "Kills") then
			return value(a, "Kills") > value(b, "Kills")
		elseif value(a, "Deaths") ~= value(b, "Deaths") then
			return value(a, "Deaths") < value(b, "Deaths")
		end
		return a.UserId < b.UserId
	end)
	for place, player in ranking do
		local kills = value(player, "Kills")
		Earnings.Finish(player, FFARewards.ForMatch({
			Place = place,
			Players = #ranking,
			Kills = kills,
			Deaths = value(player, "Deaths"),
			Seconds = math.min(os.clock() - (joinedAt[player] or os.clock()), Rules.FFA.Duration),
		}))
		if kills > 0 and place <= 3 then
			PlayerData.Update(player, function(data)
				PlayerData.AddProgress(data, "Wins", 1)
			end)
		end
	end
end

-- Hanya penanda selesai; peringkat di layar dihitung Controllers/FFAHud dari leaderstats.
-- Jangan simpan daftar nama di sini: Attribute string maksimal 50 byte, lebih dari itu error dan match tidak pernah berakhir.
local function finish()
	workspace:SetAttribute("MatchResult", "OVER")
	task.defer(payout) -- setelah hadiah kill terakhir, yang juga ditunda
end

-- Dipanggil sebelum skor pembunuh bertambah dan darahnya diisi
local function saveKill(killer: Player, victim: Player, root: BasePart?, health: number)
	local best = 0
	for _, other in fighters() do
		best = if other == killer then best else math.max(best, value(other, "Kills"))
	end
	local theirs = value(victim, "Kills")
	local body = victim.Character and victim.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local slot = if root then root:GetAttribute("Slot") else ""
	local weapon = if root and slot ~= "" then root:GetAttribute(slot) else nil
	local kill: { [string]: any } = {
		Distance = if root and body then (root.Position - body.Position).Magnitude else 0,
		Health = health,
		Leader = theirs > 0 and theirs == best and theirs > value(killer, "Kills"),
	}
	Earnings.Died(victim, killer.UserId)
	task.defer(function() -- ditunda supaya attribute LastHitHead milik penembak sudah terisi
		kill.Headshot = killer:GetAttribute("LastHitHead") == true
		Earnings.Kill(killer, FFARewards, victim.UserId, weapon, kill)
		PlayerData.Update(killer, function(data)
			PlayerData.AddProgress(data, "Kills", 1)
		end)
	end)
end

Combat.OnKill = function(killer: Player, victim: Model)
	local root = killer.Character and killer.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local health = root and root:GetAttribute("Health") or 0
	local other = Players:GetPlayerFromCharacter(victim)
	if other and Spawner.InFFA(killer) and not workspace:GetAttribute("MatchResult") then
		saveKill(killer, other, root, health)
	end
	add(killer, "Kills")
	if root and Spawner.InFFA(killer) and health > 0 then
		root:SetAttribute("Health", math.min(Rules.Player.MaxHealth, health + Rules.FFA.HealOnKill))
	end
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
