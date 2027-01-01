--!strict
-- Mesin status match 5v5: Waiting -> MapBan -> Loading -> Intro -> Prep -> Combat -> RoundEnd -> Prep -> ... -> Podium -> MatchEnd.
-- MapBan dilewati kalau map-nya sudah ditentukan, dan Intro hanya sebelum ronde 1.
-- Satu-satunya yang mengubah state ini; sistem lain hanya membaca attribute Workspace:
-- RoundState, StateEndsAt (jam server), Round, PistolRound, ScoreA/B, AliveA/B, RoundWinner, RoundMVP, MatchWinner, MatchMVP (UserId),
-- MapTerpilih (dari MapLoader; belum ada = map belum dipasang),
-- Unscored (sisi tim yang semua lawan aslinya keluar terlalu awal; win/lose match ini tidak dihitung),
-- Ranked (match ini Ranked) dan MatchCancelled (Ranked batal karena ada yang tidak sampai),
-- serta zona: ZoneStartsAt dan Zone0..Zone3 (lihat Simulation/Zone).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Teams = game:GetService("Teams")

local Crew = require(ReplicatedStorage.Config.Crew)
local Maps = require(ReplicatedStorage.Config.Maps)
local MatchRewards = require(ReplicatedStorage.Config.MatchRewards)
local Ranked = require(ReplicatedStorage.Config.Ranked)
local Rules = require(ReplicatedStorage.Config.Rules)
local Vehicles = require(ReplicatedStorage.Config.Vehicles)
local Combat = require(ReplicatedStorage.Simulation.Combat)
local Vehicle = require(ReplicatedStorage.Simulation.Vehicle)
local Zone = require(ReplicatedStorage.Simulation.Zone)
local ZonePlan = require(ServerScriptService.ZonePlan)
local Nav = require(ServerScriptService.Nav)
local Bots = require(ServerScriptService.Bots)
local CrewData = require(ServerScriptService.CrewData)
local Earnings = require(ServerScriptService.Earnings)
local MapBan = require(ServerScriptService.MapBan)
local MapLoader = require(ServerScriptService.MapLoader)
local MatchRecord = require(ServerScriptService.MatchRecord)
local PlayerData = require(ServerScriptService.PlayerData)
local RankedResult = require(ServerScriptService.RankedResult)
local ReturnToLobby = require(ServerScriptService.ReturnToLobby)
local RoundRules = require(ServerScriptService.RoundRules)
local Spawner = require(ServerScriptService.Spawner)

local TICK = 0.1

-- Untuk HUD (Controllers/RoundHud): siapa membunuh siapa, dan jumlah kill, assist, mati, serta damage tiap peserta selama match (nama = UserId)
local killFeed = Instance.new("RemoteEvent")
killFeed.Name = "KillFeed"
killFeed.Parent = ReplicatedStorage.Remotes
local matchStats = Instance.new("Folder")
matchStats.Name = "MatchStats"
matchStats.Parent = ReplicatedStorage
local STACK_HEIGHT = 7 -- studs; pemain keenam dan seterusnya muncul di atas titik yang sama

local map: any, markers: any = nil, nil -- diisi loadMap; nil selama ban map

local teams: { [string]: Team } = {}
for side, color in { A = "Bright blue", B = "Bright red" } do
	local team = Instance.new("Team")
	team.Name = "Team " .. side
	team.TeamColor = BrickColor.new(color :: any)
	team.AutoAssignable = false
	team.Parent = Teams
	teams[side] = team
end

local arena = Instance.new("Folder") -- mobil dan barrier ronde ini
arena.Name = "RoundArena"
arena.Parent = workspace

local swapped = false
local slots: { [string]: { [any]: number } } = { A = {}, B = {} } -- nomor titik spawn tiap pemain dan bot di dalam tim
local spawning: { [Player]: boolean } = {}
local kills: { [any]: number } = {} -- pemain dan bot, ronde ini saja
local bots: { [string]: { any } } = { A = {}, B = {} }
local hits: { [Model]: { [number]: { { At: number, Amount: number } } } } = {} -- damage ke tiap korban per UserId penyerang, ronde ini saja
local met = { A = false, B = false } -- tim yang pernah punya pemain asli di match ini

----------------------------------------------------------------------
-- Pemain dan tim
----------------------------------------------------------------------

-- Bot punya Character, Team, dan UserId seperti pemain, jadi fungsi di bawah berlaku untuk keduanya
local function rootOf(player: any): BasePart?
	local character = player.Character
	return if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end

local function isAlive(player: any): boolean
	local root = rootOf(player)
	return root ~= nil and (root:GetAttribute("Health") or 0) > 0
end

local function fighters(side: string): { any }
	local list: { any } = teams[side]:GetPlayers()
	return table.move(bots[side], 1, #bots[side], #list + 1, list)
end

local function countAlive(side: string): number
	local alive = 0
	for _, player in fighters(side) do
		alive += if isAlive(player) then 1 else 0
	end
	return alive
end

-- Peserta match. Admin yang menonton (Services/Admin) ada di server tetapi tidak punya tim, jadi tidak pernah dihitung
local function participants(): { Player }
	local list = {}
	for _, player in Players:GetPlayers() do
		if player.Team then
			table.insert(list, player)
		end
	end
	return list
end

local function assignTeam(player: Player)
	local side = MatchRecord.Side[player.UserId]
	if side then
		player.Team = teams[side]
		MatchRecord.Arrive(player.UserId)
		return
	end
	local data = player:GetJoinData().TeleportData :: any
	if typeof(data) == "table" and data.Observe then
		return -- Services/Admin memeriksanya, dan memulangkan yang bukan admin
	end
	if MatchRecord.Ranked then
		ReturnToLobby.Send({ player }) -- Ranked tidak punya pengganti
		return
	end
	player.Team = if #teams.B:GetPlayers() < #teams.A:GetPlayers() then teams.B else teams.A
end

-- Nomor terkecil yang tidak dipakai rekan setim. Dihitung ulang tiap spawn, jadi tidak pernah bentrok
-- walaupun ada yang keluar, masuk, atau pindah tim
local function claimSlot(player: any, side: string): number
	local used = {}
	for _, mate in fighters(side) do
		local taken = if mate ~= player then slots[side][mate] else nil
		if taken then
			used[taken] = true
		end
	end
	local slot = 1
	while used[slot] do
		slot += 1
	end
	slots[side][player] = slot
	return slot
end


local function useBots(): boolean
	return not MatchRecord.Ranked and workspace:GetAttribute("Bots") ~= false
end

-- Dengan bot, atau di Studio, satu pemain cukup; Ranked selalu butuh kedua tim
local function ready(): boolean
	if useBots() or (RunService:IsStudio() and not MatchRecord.Ranked) then
		return #participants() > 0
	end
	return #teams.A:GetPlayers() > 0 and #teams.B:GetPlayers() > 0
end

local function addStat(id: number, name: string, amount: number)
	local entry = matchStats:FindFirstChild(tostring(id))
	if not entry then
		entry = Instance.new("Configuration")
		entry.Name = tostring(id)
		entry.Parent = matchStats
	end
	entry:SetAttribute(name, (entry:GetAttribute(name) or 0) + amount)
end

local function statOf(id: number, name: string): number
	local entry = matchStats:FindFirstChild(tostring(id))
	return entry and entry:GetAttribute(name) or 0
end

-- Hadiah untuk pembunuh. K/D, senjata favorit, dan quest hanya dihitung kalau keduanya pemain asli (GDD)
local function saveKill(killer: any, victim: Player?, data: any, kill: any, seated: boolean)
	if victim then
		Earnings.Died(victim, data.Killer)
	end
	if typeof(killer) ~= "Instance" then
		return
	end
	kill.Headshot = killer:GetAttribute("LastHitHead") == true
	Earnings.Kill(killer, MatchRewards, data.Victim, data.Weapon, kill)
	PlayerData.Update(killer, function(saved)
		PlayerData.AddProgress(saved, "Kills", 1) -- quest menghitung bot juga; statistik di bawah tidak
		if seated then
			PlayerData.AddProgress(saved, "VehicleKills", 1)
		end
		if not victim then
			return
		end
		local stats: any = if MatchRecord.Ranked then saved.Ranked else saved.Casual
		stats.Kills += 1
		if data.Weapon then
			saved.WeaponKills[data.Weapon] = (saved.WeaponKills[data.Weapon] or 0) + 1
		end
	end)
	if victim then
		CrewData.AddPoints(killer, Crew.KillPoints)
		PlayerData.Update(victim, function(saved)
			local stats: any = if MatchRecord.Ranked then saved.Ranked else saved.Casual
			stats.Deaths += 1
		end)
	end
end

local function reportKill(killer: any, victim: Model)
	local root, body = rootOf(killer), victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	local slot = if root then root:GetAttribute("Slot") else ""
	local other = Players:GetPlayerFromCharacter(victim)
	local data = {
		Killer = killer.UserId,
		Victim = if other then other.UserId else victim:GetAttribute("BotId"),
		Weapon = if root and slot ~= "" then root:GetAttribute(slot) else nil,
		Distance = if root and body then (root.Position - body.Position).Magnitude else 0,
	}
	local kill = {
		Distance = data.Distance,
		Health = root and root:GetAttribute("Health") or 0,
		LastAlive = countAlive(if killer.Team == teams.A then "A" else "B") == 1,
	}
	local humanoid = if root then (root.Parent :: Instance):FindFirstChildOfClass("Humanoid") else nil
	local seated = humanoid ~= nil and humanoid.SeatPart ~= nil
	task.defer(function() -- ditunda supaya attribute LastHitHead milik penembak sudah terisi
		killFeed:FireAllClients(data)
		saveKill(killer, other, data, kill, seated)
	end)
end

-- Termasuk mati karena zona dan ledakan, yang tidak lewat OnKill
local living: { [any]: boolean } = {}
local function countDeaths(counted: boolean)
	for side in teams do
		for _, player in fighters(side) do
			local alive = isAlive(player)
			if counted and living[player] and not alive then
				addStat(player.UserId, "Deaths", 1)
			end
			living[player] = alive
		end
	end
end

Combat.OnDamage = function(attacker: any, victim: Model, amount: number)
	addStat(attacker.UserId, "Damage", amount)
	local byAttacker = hits[victim] or {}
	hits[victim] = byAttacker
	byAttacker[attacker.UserId] = byAttacker[attacker.UserId] or {}
	table.insert(byAttacker[attacker.UserId], { At = os.clock(), Amount = amount })
end

local function addAssists(killer: any, victim: Model)
	for id, list in hits[victim] or {} do
		local total = 0
		for _, hit in list do
			total += if os.clock() - hit.At <= Rules.Assist.Time then hit.Amount else 0
		end
		if id ~= killer.UserId and total >= Rules.Assist.Damage then
			addStat(id, "Assists", 1)
		end
	end
	hits[victim] = nil
end

Combat.OnKill = function(killer: any, victim: Model)
	kills[killer] = (kills[killer] or 0) + 1
	addStat(killer.UserId, "Kills", 1)
	addAssists(killer, victim)
	reportKill(killer, victim)
end

----------------------------------------------------------------------
-- Tempat spawn, mobil, dan barrier
----------------------------------------------------------------------

-- Ujung map yang dipakai tim ini sekarang
local function areaOf(side: string): string
	return if swapped then (if side == "A" then "B" else "A") else side
end

local function areaPoints(area: string): { BasePart }
	local points = {}
	for _, marker in markers:GetChildren() do
		if marker.Name:match(`^SPAWN_{area}%d`) or marker.Name:match(`^CAR_{area}%d`) then
			table.insert(points, marker)
		end
	end
	return points
end

local function bounds(area: string): (Vector3, Vector3)
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, point in areaPoints(area) do
		low, high = low:Min(point.Position), high:Max(point.Position)
	end
	return low, high
end

-- Di titik itu, menghadap ke seberang map
local function facingEnemy(area: string, position: Vector3): CFrame
	local low, high = bounds(if area == "A" then "B" else "A")
	local enemy = (low + high) / 2
	return CFrame.lookAt(position, Vector3.new(enemy.X, position.Y, enemy.Z))
end

local function marker(name: string): BasePart
	return markers:FindFirstChild(name) :: BasePart
end

local function spawnPoint(player: any, side: string): CFrame
	local area = areaOf(side)
	local index = claimSlot(player, side) - 1
	local point = marker(`SPAWN_{area}{index % Rules.TeamSize + 1}`)
	return facingEnemy(area, point.Position + Vector3.yAxis * STACK_HEIGHT * (index // Rules.TeamSize))
end

-- at dan focus hanya untuk podium
local function spawnPlayer(player: Player, at: CFrame?, focus: BasePart?)
	spawning[player] = true
	local side = if player.Team == teams.A then "A" else "B"
	local place = at or spawnPoint(player, side)
	player.ReplicationFocus = focus or marker(`SPAWN_{areaOf(side)}1`)
	Spawner.Spawn(player, place)
	player.ReplicationFocus = nil
	spawning[player] = nil
end

local function spawnMissing()
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		if player.Team and not spawning[player] and (not root or root:GetAttribute("Health") == 0) then
			task.spawn(spawnPlayer, player)
		end
	end
end

local function removeBot(side: string, bot: any)
	bot.Removed = true
	Bots.Despawn(bot)
	table.remove(bots[side], table.find(bots[side], bot))
	table.remove(Combat.Bots, table.find(Combat.Bots, bot))
	slots[side][bot], kills[bot], living[bot] = nil, nil, nil
end

-- Bot mengisi tiap tim sampai TeamSize. Hanya dipanggil sebelum tempur, jadi pemain yang baru masuk menggantikan bot di awal ronde
local function fillBots()
	for side, team in teams do
		local wanted = if useBots() then math.max(0, Rules.TeamSize - #team:GetPlayers()) else 0
		while #bots[side] > wanted do
			removeBot(side, bots[side][#bots[side]])
		end
		while #bots[side] < wanted do
			local index = #bots[side] + 1 + (if side == "B" then Rules.TeamSize else 0)
			local bot = Bots.New(team, index)
			table.insert(bots[side], bot)
			table.insert(Combat.Bots, bot)
		end
		for _, bot in bots[side] do
			if not bot.Character and not bot.Spawning then
				task.spawn(Bots.Spawn, bot, spawnPoint(bot, side))
			end
		end
	end
end

-- Mobil mulai dengan warna tim. Pengemudi yang memasang skin untuk jenis mobil ini mengganti warnanya,
-- dan skin itu menempel sampai ada pemilik skin lain yang menyetir. Penumpang tidak berpengaruh.
local function paintCar(car: Model, initial: Color3?)
	local chassis = car:FindFirstChild("Chassis")
	if not chassis or chassis:GetAttribute("Exploded") then
		return -- sedang dihapus, atau bangkai yang tetap gosong
	end
	local driver = (car:FindFirstChild("DriverSeat") :: VehicleSeat).Occupant
	local player = if driver then Players:GetPlayerFromCharacter(driver.Parent) else nil
	local color = if driver then player and Combat.SkinColor(player, car.Name) else initial
	if color then
		Vehicle.Paint(car, color)
	end
end

local function placeCars(side: string)
	local area = areaOf(side)
	for index, name in Rules.TeamCars do
		local car = ServerStorage.Vehicles[name]:Clone() :: Model
		car:SetAttribute("Team", teams[side].Name)
		paintCar(car, Vehicles.TeamPaint[teams[side].Name])
		;(car :: any).DriverSeat:GetPropertyChangedSignal("Occupant"):Connect(function()
			paintCar(car)
		end)
		local point = marker(`CAR_{area}{index}`)
		car:PivotTo(facingEnemy(area, point.Position))
		local box, size = car:GetBoundingBox()
		car:PivotTo(car:GetPivot() + Vector3.yAxis * (point.Position.Y + size.Y / 2 + 1 - box.Y))
		car.Parent = arena
		car:AddTag(Vehicle.Tag)
	end
end

local function placeBarrier(side: string)
	local low, high = bounds(areaOf(side))
	local margin, height = Rules.SpawnBarrier.Margin, Rules.SpawnBarrier.Height
	local center, size = (low + high) / 2, high - low + Vector3.new(margin * 2, height, margin * 2)
	for _, wall in {
		{ Vector3.xAxis * size.X / 2, Vector3.new(1, size.Y, size.Z) },
		{ -Vector3.xAxis * size.X / 2, Vector3.new(1, size.Y, size.Z) },
		{ Vector3.zAxis * size.Z / 2, Vector3.new(size.X, size.Y, 1) },
		{ -Vector3.zAxis * size.Z / 2, Vector3.new(size.X, size.Y, 1) },
	} do
		local part = Instance.new("Part")
		part.Name = "Barrier"
		part.Anchored = true
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = teams[side].TeamColor.Color
		part.Transparency = 0.75
		part.Size = wall[2]
		part.Position = center + wall[1]
		part.Parent = arena
	end
end

local function openBarriers()
	for _, object in arena:GetChildren() do
		if object.Name == "Barrier" then
			object:Destroy()
		end
	end
end

-- Karakter dibuang dulu, supaya tidak ada yang masih duduk saat mobil lama dihapus
local function clearArena()
	for _, player in Players:GetPlayers() do
		if player.Character then
			player.Character:Destroy()
		end
	end
	for _, bot in Combat.Bots do
		Bots.Despawn(bot)
	end
	arena:ClearAllChildren()
end

local function resetArena(round: number)
	swapped = RoundRules.Swapped(round)
	clearArena()
	for side in teams do
		placeCars(side)
		placeBarrier(side)
	end
end

----------------------------------------------------------------------
-- Zona
----------------------------------------------------------------------

local zones: { [number]: Vector3 } = {} -- rencana ronde ini; client hanya diberi yang sudah gilirannya

local function clearZone()
	zones = {}
	workspace:SetAttribute("ZoneStartsAt", nil)
	for index = 0, 3 do
		workspace:SetAttribute("Zone" .. index, nil)
	end
end

local function planZone()
	local target = zones -- diganti clearZone; hasil yang terlambat untuk ronde lama dibuang
	local plan = ZonePlan.Create(map, marker("SPAWN_A1").Position, marker("SPAWN_B1").Position)
	if zones == target then
		zones = plan
		workspace:SetAttribute("Zone1", plan[1])
		workspace:SetAttribute("Zone0", plan[0]) -- terakhir: menandai zona siap ditampilkan
	end
end

-- Dipanggil tiap TICK di fase Combat. Damage dikumpulkan per detik.
local lastZoneHit = 0
local function updateZone()
	local now = workspace:GetServerTimeNow()
	local zone = Zone.Get(now)
	if not zone then
		return
	end
	if not zone.Next and zones[zone.Stage] then
		workspace:SetAttribute("Zone" .. zone.Stage, zones[zone.Stage])
	end
	if now - lastZoneHit < 1 then
		return
	end
	lastZoneHit = now
	for side in teams do
		for _, player in fighters(side) do
			local root = rootOf(player)
			if root and isAlive(player) and Zone.Outside(zone, root.Position) then
				root:SetAttribute("Health", math.max(0, root:GetAttribute("Health") :: number - zone.DamagePerSecond))
			end
		end
	end
end

----------------------------------------------------------------------
-- Alur match
----------------------------------------------------------------------

local function setScores(a: number, b: number)
	workspace:SetAttribute("ScoreA", a)
	workspace:SetAttribute("ScoreB", b)
end

-- Lawan yang ada di susunan antrean tetapi tidak pernah sampai diperlakukan sama seperti yang keluar
local function expected(side: string): boolean
	for _, other in MatchRecord.Side do
		if other == side then
			return true
		end
	end
	return false
end

local function updateUnscored(state: string)
	if not (state == "Prep" or state == "Combat" or state == "RoundEnd") or not useBots() then
		return
	end
	local rounds = workspace:GetAttribute("ScoreA") + workspace:GetAttribute("ScoreB")
	for side, other in { A = "B", B = "A" } do
		local current = workspace:GetAttribute("Unscored")
		if #teams[other]:GetPlayers() > 0 then
			met[other] = true
			if current == side then
				workspace:SetAttribute("Unscored", nil) -- ada lawan yang kembali
			end
		elseif not current and rounds < Rules.Score.ScoredAfter and #teams[side]:GetPlayers() > 0 and (met[other] or (state == "Combat" and expected(other))) then
			workspace:SetAttribute("Unscored", side)
		end
	end
end

-- Yang sudah mati atau baru masuk menonton rekan setim, jadi map di sekitar rekan itu yang dikirim ke mereka
local function followTeammates()
	for _, player in Players:GetPlayers() do
		if isAlive(player) or not player.Team then
			continue
		end
		for _, mate in fighters(if player.Team == teams.A then "A" else "B") do
			if isAlive(mate) then
				player.ReplicationFocus = rootOf(mate)
				break
			end
		end
	end
end

-- Cinematic: begitu menapak, semua diam di tempat sambil memegang senjata. Bot mengambil senjatanya sendiri
local function holdStill()
	for side in teams do
		for _, fighter in fighters(side) do
			local root = rootOf(fighter)
			local humanoid = if root then (root.Parent :: Instance):FindFirstChildOfClass("Humanoid") else nil
			if root and humanoid and not root.Anchored and root:GetAttribute("Slot") and humanoid.FloorMaterial ~= Enum.Material.Air then
				root.Anchored = true
				if typeof(fighter) == "Instance" then
					root:SetAttribute("Slot", if workspace:GetAttribute("PistolRound") then "Secondary" else "Primary")
				end
			end
		end
	end
end

local function allStanding(): boolean
	for side in teams do
		for _, fighter in fighters(side) do
			local root = rootOf(fighter)
			if not root or not root.Anchored then
				return false
			end
		end
	end
	return true
end

local function release()
	for side in teams do
		for _, fighter in fighters(side) do
			local root = rootOf(fighter)
			if root then
				root.Anchored = false
				if typeof(fighter) == "Instance" then
					root:SetAttribute("Slot", "") -- ronde dimulai dengan tangan kosong
				end
			end
		end
	end
end

-- Map di sekitar yang disorot kamera cinematic dikirim ke semua pemain. partB = sorotan untuk Team B kalau berbeda (podium draw)
local function watch(part: BasePart?, partB: BasePart?)
	for _, player in Players:GetPlayers() do
		if not spawning[player] then
			player.ReplicationFocus = if partB and player.Team == teams.B then partB else part
		end
	end
end

local SPAWNS = { Waiting = true, Loading = true, Intro = true, Prep = true } -- state yang memunculkan pemain tanpa badan

local function run(state: string, duration: number, stop: (() -> boolean)?)
	workspace:SetAttribute("StateEndsAt", workspace:GetServerTimeNow() + duration)
	workspace:SetAttribute("RoundState", state)
	local endsAt = os.clock() + duration
	repeat
		local podium = arena:FindFirstChild("Podium") :: BasePart?
		if podium then
			watch(podium, arena:FindFirstChild("DrawPodium") :: BasePart?)
		elseif map and SPAWNS[state] then
			if state ~= "Waiting" then
				fillBots() -- dulu: bot yang diganti melepas titik spawnnya untuk pemain yang masuk
			end
			spawnMissing()
		else
			followTeammates()
		end
		if podium or state == "Loading" or state == "Intro" then
			holdStill()
		end
		if state == "Intro" then
			watch(marker(`SPAWN_{areaOf(if endsAt - os.clock() > duration / 2 then "A" else "B")}1`))
		end
		if state == "Combat" then
			updateZone()
		end
		for side in teams do
			workspace:SetAttribute("Alive" .. side, countAlive(side))
		end
		countDeaths(state == "Combat" or state == "RoundEnd")
		updateUnscored(state)
		task.wait(TICK)
	until os.clock() >= endsAt or (stop ~= nil and stop())
end

-- UserId dan jumlah kill, bukan nama: Attribute string maksimal 50 byte, lebih dari itu error dan ronde berhenti
local function bestPlayer(): string
	local best: any, most = nil, 0
	for player, count in kills do
		if count > most and (typeof(player) ~= "Instance" or player.Parent) then
			best, most = player, count
		end
	end
	return if best then `{best.UserId} {most}` else ""
end

-- Perkenalan kedua tim di tempat spawn-nya. Barrier dipasang lagi sesudahnya, supaya tidak ikut tampil
local function playIntro()
	openBarriers()
	for _, player in Players:GetPlayers() do
		for area in teams do
			task.spawn(pcall, player.RequestStreamAroundAsync, player, marker(`SPAWN_{area}1`).Position)
		end
	end
	run("Loading", Rules.Duration.Loading, allStanding)
	run("Intro", Rules.Duration.Intro)
	watch(nil)
	release()
	for side in teams do
		placeBarrier(side)
	end
end

local function playRound(round: number, intro: boolean): string?
	workspace:SetAttribute("RoundWinner", nil)
	workspace:SetAttribute("RoundMVP", nil)
	workspace:SetAttribute("Round", round)
	workspace:SetAttribute("PistolRound", round == Rules.PistolRound)
	table.clear(kills)
	table.clear(hits)
	clearZone()
	resetArena(round)
	task.spawn(planZone)
	if intro then
		playIntro()
	end
	run("Prep", Rules.Duration.Prep)

	openBarriers()
	-- Tim yang memang kosong (tes sendirian di Studio) tidak dianggap habis
	local fielded = { A = countAlive("A") > 0, B = countAlive("B") > 0 }
	local function wiped(side: string): boolean
		return fielded[side] and countAlive(side) == 0
	end
	workspace:SetAttribute("ZoneStartsAt", workspace:GetServerTimeNow())
	run("Combat", math.huge, function()
		return wiped("A") or wiped("B")
	end)
	if wiped("A") and wiped("B") then
		return nil
	end
	return if wiped("A") then "B" else "A"
end

-- nil = semua pemain keluar; ronde itu tidak dihitung dan match menunggu ada yang kembali
local function playMatch(): string?
	local a, b, round = MatchRecord.ScoreA, MatchRecord.ScoreB, MatchRecord.Round
	setScores(a, b)
	local intro = round == 1
	while ready() do
		local winner = playRound(round, intro)
		intro = false
		if #participants() == 0 then
			return nil
		end
		if winner then -- ronde seri diulang
			a += if winner == "A" then 1 else 0
			b += if winner == "B" then 1 else 0
			round += 1
		end
		setScores(a, b)
		MatchRecord.Save(a, b, round)
		workspace:SetAttribute("RoundMVP", bestPlayer())
		workspace:SetAttribute("RoundWinner", winner or "Draw")
		run("RoundEnd", Rules.Duration.RoundEnd)
		local matchWinner = RoundRules.MatchWinner(a, b)
		if matchWinner then
			return matchWinner
		end
	end
	-- Satu tim keluar semua: yang tersisa menang
	local leftA, leftB = #teams.A:GetPlayers(), #teams.B:GetPlayers()
	if leftA + leftB == 0 then
		return nil
	end
	return if leftA == leftB then "Draw" elseif leftA > leftB then "A" else "B"
end

local function participation(id: number): number
	return statOf(id, "Damage") + statOf(id, "Kills") * Ranked.KillScore + statOf(id, "Assists") * Ranked.AssistScore
end

-- Isi Match History. Tiap tim: semua pemain, juga yang keluar, lalu bot sampai TeamSize baris; yang keluar mendahului bot penggantinya
local function makeReport(best: any): PlayerData.Report
	local board: { [string]: { PlayerData.Row } } = {}
	for side, team in teams do
		local rows: { PlayerData.Row } = {}
		local function add(id: number, bot: string?, left: boolean?)
			table.insert(rows, {
				Id = id, Bot = bot, Left = left,
				Kills = statOf(id, "Kills"), Deaths = statOf(id, "Deaths"), Assists = statOf(id, "Assists"), Damage = math.round(statOf(id, "Damage")),
			})
		end
		for _, player in team:GetPlayers() do
			add(player.UserId)
		end
		for userId in MatchRecord.Arrived do
			if MatchRecord.Side[userId] == side and not Players:GetPlayerByUserId(userId) then
				add(userId, nil, true)
			end
		end
		for _, bot in bots[side] do
			if #rows < Rules.TeamSize then
				add(bot.UserId, bot.DisplayName)
			end
		end
		board[side] = rows
	end
	local title = ""
	for _, info in Maps do
		if info.Name == workspace:GetAttribute("MapTerpilih") then
			title = info.Title
		end
	end
	return {
		At = os.time(), Map = title, MVP = if best then best.UserId else nil, Board = board,
		A = workspace:GetAttribute("ScoreA") :: number, B = workspace:GetAttribute("ScoreB") :: number,
	}
end

-- MVP, hadiah akhir match, dan statistik yang tersimpan
-- shortcut: kalau semua pemain keluar dan tidak ada yang kembali, match itu tidak dicatat untuk siapa pun
local function saveMatch(winner: string)
	local best: any, most, fewest = nil, 0, 0 -- kill terbanyak, lalu mati paling sedikit
	for side in teams do
		for _, player in fighters(side) do
			local count, lost = statOf(player.UserId, "Kills"), statOf(player.UserId, "Deaths")
			if count > most or (best and count == most and lost < fewest) then
				best, most, fewest = player, count, lost
			end
		end
	end
	workspace:SetAttribute("MatchMVP", if best then best.UserId else nil)
	local here: { [number]: boolean } = {}
	for _, player in participants() do
		here[player.UserId] = true
	end
	local results = if MatchRecord.Ranked then RankedResult(MatchRecord.Roster, winner, here, participation) else nil
	local ok, made = pcall(makeReport, best) -- riwayat yang gagal dibuat tidak boleh menggagalkan hadiah dan rating di bawah
	local report: PlayerData.Report? = if ok then made else nil
	if not ok then
		warn(`Match history failed: {made}`)
	end
	local match: PlayerData.Match = { Id = MatchRecord.Id, At = os.time(), Players = {}, Report = report } -- supaya hasilnya bisa dibatalkan admin
	for userId in results or {} do
		table.insert(match.Players, userId)
	end
	for _, player in participants() do
		local side = if player.Team == teams.A then "A" else "B"
		local result = results and results[player.UserId]
		local rank: any = nil
		if workspace:GetAttribute("Unscored") ~= side then
			PlayerData.Update(player, function(data)
				if winner == side then
					PlayerData.AddProgress(data, "Wins", 1)
				end
				if result then
					rank = { Before = data.Ranked.Rating }
					PlayerData.AddRanked(data, result.Outcome, result.Points, match)
					rank.After, rank.Played = data.Ranked.Rating, data.Ranked.Played
					return
				end
				data.Casual.Matches += 1
				PlayerData.AddProgress(data, "MatchesPlayed", 1) -- quest ini hanya untuk Casual
				if winner == side then
					data.Casual.Wins += 1
				elseif winner ~= "Draw" then
					data.Casual.Losses += 1
				end
				PlayerData.AddHistory(data, "Casual", if winner == "Draw" then "Draw" elseif winner == side then "Win" else "Loss", report)
			end)
			if winner == side then
				CrewData.AddPoints(player, Crew.WinPoints)
			end
		end
		Earnings.Finish(player, MatchRewards.ForMatch({
			Result = if winner == "Draw" then "DRAW" elseif winner == side then "VICTORY" else "DEFEAT",
			Rounds = workspace:GetAttribute("Score" .. side) :: number,
			MVP = player == best,
			Kills = statOf(player.UserId, "Kills"),
			Deaths = statOf(player.UserId, "Deaths"),
		}), rank)
	end
	CrewData.Flush()
	for userId in MatchRecord.Arrived do
		if here[userId] then
			continue
		elseif results then
			PlayerData.SendRankedLoss(userId, match, results[userId].Points)
		else
			PlayerData.SendLoss(userId, report)
		end
	end
end

-- Satu tim berjejer, kill terbanyak di tengah
local function lineUp(side: string, name: string, place: CFrame)
	local focus = Instance.new("Part")
	focus.Name = name
	focus.Anchored = true
	focus.CanCollide, focus.CanQuery, focus.CanTouch = false, false, false
	focus.Transparency = 1
	focus.CFrame = place
	focus.Parent = arena
	local line = fighters(side)
	table.sort(line, function(a, b)
		local killsA, killsB = statOf(a.UserId, "Kills"), statOf(b.UserId, "Kills")
		local diedA, diedB = statOf(a.UserId, "Deaths"), statOf(b.UserId, "Deaths")
		return if killsA ~= killsB then killsA > killsB elseif diedA ~= diedB then diedA < diedB else a.UserId > b.UserId
	end)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { map }
	params.RespectCanCollide = true
	for index, fighter in line do
		local step = index // 2 * (if index % 2 == 0 then -1 else 1)
		local spot = place * CFrame.new(step * Rules.Podium.Spacing, 0, math.abs(step) * Rules.Podium.Depth)
		local ground = workspace:Raycast(spot.Position + Vector3.yAxis * 5, Vector3.yAxis * -15, params)
		local at = if ground then spot.Rotation + ground.Position else spot
		if typeof(fighter) == "Instance" then
			task.spawn(spawnPlayer, fighter, at, focus)
		else
			task.spawn(Bots.Spawn, fighter, at)
		end
	end
end

-- Tim pemenang tampil di tempat podium map ini; yang kalah menonton tanpa badan. Saat draw kedua tim tampil di tempat berbeda,
-- dan tiap pemain melihat timnya sendiri. Badannya tetap di sana selama MatchEnd, jadi latar layar hadiah
local function showPodium(winner: string)
	for _, info in Maps do
		if info.Name == workspace:GetAttribute("MapTerpilih") then
			clearArena()
			lineUp(if winner == "Draw" then "A" else winner, "Podium", info.Podium)
			if winner == "Draw" then
				lineUp("B", "DrawPodium", info.DrawPodium)
			end
			run("Podium", Rules.Duration.Podium)
		end
	end
end

local function loadMap(name: string)
	map = MapLoader.Load(name)
	markers = map:FindFirstChild("Penanda", true)
	MatchRecord.SaveMap(name)
	Nav.Build(map, marker("SPAWN_A1").Position)
	if not Nav.Covers(marker("SPAWN_B1").Position) then
		warn("Bots cannot walk between the two spawns")
	end
end

local function chooseMap()
	run("MapBan", Rules.Duration.MapBan, MapBan.AllVoted)
	local name = MapBan.Decide()
	workspace:SetAttribute("RoundState", "Loading")
	local shown = os.clock()
	loadMap(name)
	task.wait(Rules.Duration.MapReveal - (os.clock() - shown))
end

-- Match dari antrean: selesai sekali, lalu semua kembali ke Lobby. Termasuk yang baru sampai setelah match berakhir.
local function sendEveryoneHome()
	while true do
		ReturnToLobby.Send(Players:GetPlayers())
		task.wait(5)
	end
end

-- Ranked: semua harus sampai; kalau tidak, match batal tanpa hukuman. Match yang sudah pernah mulai (semua sempat keluar) cukup
-- menunggu kedua tim terisi lagi, dan tim yang tidak kembali kalah
local function waitRanked()
	local here: { [number]: boolean } = {}
	local function complete(): boolean
		table.clear(here)
		local missing = false
		for userId in MatchRecord.Side do
			here[userId] = Players:GetPlayerByUserId(userId) ~= nil
			missing = missing or not here[userId]
		end
		return not missing
	end
	run("Waiting", math.huge, function()
		return #participants() > 0
	end)
	run("Waiting", Ranked.JoinTime, if MatchRecord.Started then ready else complete)
	if not MatchRecord.Started and not complete() then
		workspace:SetAttribute("MatchCancelled", true)
		MatchRecord.Cancel(here)
		sendEveryoneHome()
	end
	MatchRecord.Start()
end

local function waitForPlayers()
	setScores(MatchRecord.ScoreA, MatchRecord.ScoreB)
	clearZone()
	workspace:SetAttribute("Round", 0)
	workspace:SetAttribute("PistolRound", nil)
	for side in teams do
		while bots[side][1] do
			removeBot(side, bots[side][1])
		end
	end
	if map then
		resetArena(0)
	end
	if MatchRecord.Ranked then
		waitRanked()
		return
	end
	repeat
		run("Waiting", math.huge, ready)
		if not RunService:IsStudio() then
			run("Waiting", Rules.Duration.Waiting, function()
				return not ready() or #participants() >= (if MatchRecord.Size > 0 then MatchRecord.Size else Rules.TeamSize * 2)
			end)
		end
	until ready()
end

MatchRecord.Load()
workspace:SetAttribute("Ranked", MatchRecord.Ranked)
Players.PlayerAdded:Connect(assignTeam)
Players.PlayerRemoving:Connect(function(player)
	slots.A[player], slots.B[player], spawning[player], kills[player], living[player] = nil, nil, nil, nil, nil
end)
for _, player in Players:GetPlayers() do
	assignTeam(player)
end

if MatchRecord.Ended then
	sendEveryoneHome()
end
local fixed = MatchRecord.Map or MapLoader.Fixed()
if fixed then
	loadMap(fixed)
end
-- shortcut: match kedua dan seterusnya di server yang sama (hanya di Studio) memakai map yang sama tanpa ban; Nav.Build baru bisa sekali per server
while true do
	waitForPlayers()
	if not map then
		chooseMap()
	end
	local winner = playMatch()
	if not winner then
		continue
	end
	saveMatch(winner)
	workspace:SetAttribute("MatchWinner", winner)
	task.spawn(MatchRecord.Finish)
	showPodium(winner)
	run("MatchEnd", Rules.Duration.MatchEnd)
	if MatchRecord.Id ~= "" then
		sendEveryoneHome()
	end
	-- Tanpa antrean (tes di Studio): match baru di server yang sama, dan tim dibagi ulang karena bisa timpang
	workspace:SetAttribute("MatchWinner", nil)
	workspace:SetAttribute("MatchMVP", nil)
	workspace:SetAttribute("Unscored", nil)
	met.A, met.B = false, false
	table.clear(slots.A)
	table.clear(slots.B)
	matchStats:ClearAllChildren()
	for _, player in Players:GetPlayers() do
		player.Team = nil
	end
	for _, player in Players:GetPlayers() do
		assignTeam(player)
	end
end
