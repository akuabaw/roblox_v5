--!strict
-- Memunculkan pemain dengan badan yang sama untuk semua (Config/Avatar). Players.CharacterAutoLoads harus mati.
-- FFA: titik acak dari Part "SPAWN_FFA_n" di folder Penanda map, jauh dari musuh. Titik boleh digeser, ditambah, atau dihapus di Studio.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Avatar = require(ReplicatedStorage.Config.Avatar)
local Rules = require(ReplicatedStorage.Config.Rules)

local REUSE_DELAY = 5 -- detik sebelum titik yang sama boleh dipakai lagi

local random = Random.new()
local usedAt: { [BasePart]: number } = {}

local Spawner = {}

-- Peserta FFA: semua pemain di Match mode FFA; di Lobby hanya yang ditandai server dengan attribute "InArena"
function Spawner.InFFA(player: Player): boolean
	return workspace:GetAttribute("Mode") == "FFA" or player:GetAttribute("InArena") == true
end

local function choosePoint(player: Player): BasePart?
	local enemies: { Vector3 } = {}
	for _, other in Players:GetPlayers() do
		local root = other ~= player and Spawner.InFFA(other) and other.Character and other.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and (root:GetAttribute("Health") or 0) > 0 then
			table.insert(enemies, root.Position)
		end
	end

	local arena = workspace:FindFirstChild("ContainerYard")
	local map = arena or workspace:FindFirstChild("KotaV5")
	local distance = if arena then Rules.FFA.ArenaMinEnemyDistance else Rules.FFA.MinEnemyDistance
	local markers = map and map:FindFirstChild("Penanda")
	local safe: { BasePart } = {}
	local farthest: BasePart?, best = nil, -1
	for _, point in markers and markers:GetChildren() or {} do
		if not point.Name:match("^SPAWN_FFA") or os.clock() - (usedAt[point] or -REUSE_DELAY) < REUSE_DELAY then
			continue
		end
		local nearest = math.huge
		for _, enemy in enemies do
			nearest = math.min(nearest, (enemy - point.Position).Magnitude)
		end
		if nearest >= distance then
			table.insert(safe, point)
		end
		if nearest > best then
			farthest, best = point, nearest
		end
	end
	return if #safe > 0 then safe[random:NextInteger(1, #safe)] else farthest
end

local function placeSpawn(player: Player)
	local point = choosePoint(player)
	if not point then
		return -- map tanpa titik FFA: pakai SpawnLocation biasa
	end
	usedAt[point] = os.clock()
	local spot = player.RespawnLocation
	if not spot or spot.Name ~= "FFASpawn" then
		spot = Instance.new("SpawnLocation")
		spot.Name = "FFASpawn"
		spot.Size = Vector3.one
		spot.Transparency = 1
		spot.Anchored = true
		spot.CanCollide, spot.CanQuery, spot.CanTouch = false, false, false
		spot.Duration = Rules.FFA.SpawnProtection -- ForceField; Combat menolak damage selama itu ada
		spot.Parent = workspace
		player.RespawnLocation = spot
	end
	(spot :: SpawnLocation).CFrame = CFrame.new(point.Position) * CFrame.Angles(0, random:NextNumber(0, 2 * math.pi), 0)
	pcall(player.RequestStreamAroundAsync, player, point.Position, 3)
end

function Spawner.Spawn(player: Player)
	if Spawner.InFFA(player) then
		placeSpawn(player)
	elseif workspace:GetAttribute("ArenaZone") then
		-- Ditentukan langsung; kalau kosong, Roblox bisa memilih FFASpawn milik peserta arena
		local old = player.RespawnLocation
		player.RespawnLocation = workspace:FindFirstChild("SpawnLocation", true) :: SpawnLocation?
		if old and old.Name == "FFASpawn" then
			old:Destroy()
		end
	end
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
	if spot and spot.Name == "FFASpawn" then
		spot:Destroy()
	end
end)

return Spawner
