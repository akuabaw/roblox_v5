--!strict
-- Tanda otomatis untuk pemain mencurigakan (GDD: Admin menu), di Lobby dan Match. Hanya petunjuk siapa yang perlu ditonton: pemain
-- jago dan lag bisa ikut kena, jadi tidak ada hukuman otomatis dan pemainnya tidak diberi tahu.
-- Angkanya sengaja di sini, bukan di Config: isi Config terbaca client, jadi cheat bisa disetel tepat di bawah batasnya.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AdminData = require(ServerScriptService.AdminData)
local Combat = require(ReplicatedStorage.Simulation.Combat)
local Rules = require(ReplicatedStorage.Config.Rules)
local Vehicle = require(ReplicatedStorage.Simulation.Vehicle)

local HITS, HEAD_RATIO = 50, 0.7 -- serangan yang mengenai pemain asli per hitungan, dan bagian headshot yang ditandai
local SPEED = Rules.Player.SprintSpeed * 1.6 -- studs/detik mendatar saat berjalan kaki
local SECONDS = 3 -- detik berturut-turut di atas SPEED; satu lompatan bisa berasal dari lag, spawn, atau turun dari mobil

-- shortcut: hitungan yang belum sampai HITS hilang saat pemain pindah server; simpan di data pemain kalau tandanya terlalu jarang
local tallies: { [Player]: { Hits: number, Heads: number } } = {}
Combat.OnHit = function(attacker: any, headshot: boolean)
	if typeof(attacker) ~= "Instance" then
		return -- bot
	end
	local tally = tallies[attacker] or { Hits = 0, Heads = 0 }
	tallies[attacker] = tally
	tally.Hits += 1
	tally.Heads += if headshot then 1 else 0
	if tally.Hits >= HITS then
		tallies[attacker] = nil
		if tally.Heads / HITS >= HEAD_RATIO then
			task.defer(AdminData.Flag, attacker, "Headshots", `{tally.Heads * 100 // HITS}% of {HITS} hits`)
		end
	end
end

type Step = { Root: BasePart, At: Vector3, Fast: number }
local steps: { [Player]: Step } = {}
Players.PlayerRemoving:Connect(function(player)
	tallies[player], steps[player] = nil, nil
end)

-- Berdiri di atas mobil yang melaju bukan kecurangan
local function onCar(root: BasePart): boolean
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = CollectionService:GetTagged(Vehicle.Tag)
	params.FilterType = Enum.RaycastFilterType.Include
	return workspace:Raycast(root.Position, Vector3.yAxis * -8, params) ~= nil
end

while true do
	local elapsed = task.wait(1)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or not root or not humanoid or humanoid.SeatPart or (root:GetAttribute("Health") or 0) <= 0 then
			steps[player] = nil
			continue
		end
		local before = steps[player]
		local speed = if before and before.Root == root then ((root.Position - before.At) * Vector3.new(1, 0, 1)).Magnitude / elapsed else 0
		local fast = if speed > SPEED and not onCar(root) then before.Fast + 1 else 0
		if fast == SECONDS then
			task.spawn(AdminData.Flag, player, "Speed", `{speed // 1} studs a second on foot`)
		end
		steps[player] = { Root = root, At = root.Position, Fast = fast }
	end
end
