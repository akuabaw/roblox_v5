--!strict
-- Bot di Match. Badannya dijalankan simulasi yang sama dengan pemain (Simulation/Combat), jadi senjata, reload, energi, dan
-- animasinya sama; modul ini hanya menentukan tombol, arah gerak, dan arah bidiknya. Kapan bot muncul diatur Services/Round.
-- Naik dan menyetir mobil ada di ServerScriptService/BotDriving.
-- shortcut: bot tidak jongkok, roll, atau memakai pisau; tambah kalau playtest menunjukkan bot terlalu mudah

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Avatar = require(ReplicatedStorage.Config.Avatar)
local Config = require(ReplicatedStorage.Config.Bots)
local Weapons = require(ReplicatedStorage.Config.Weapons)
local Combat = require(ReplicatedStorage.Simulation.Combat)
local Zone = require(ReplicatedStorage.Simulation.Zone)
local Nav = require(ServerScriptService.Nav)
local Driving = require(ServerScriptService.BotDriving)

local THINK = 0.2 -- detik antar keputusan
local THINK_BUDGET = 0.004 -- detik per frame; bot yang belum kebagian berpikir di frame berikutnya
local SNAG_TIME = 10 -- detik tempat tersangkut dihindari
local EYE = Vector3.new(0, 1.5, 0)
local FLAT = Vector3.new(1, 0, 1)

local random = Random.new()

local Bots = {}

-- Bot memenuhi bagian Player yang dipakai Simulation/Combat
local Bot = {}
Bot.__index = Bot

function Bot.GetCameraState(self: any): any
	return self.Camera
end
function Bot.GetNetworkPing(): number
	return 0
end
function Bot.GetAttribute(): any
	return nil
end
function Bot.SetAttribute(self: any, name: string) -- hit marker; bot hanya perlu tahu kapan tembakannya kena
	if name == "HitCount" then
		self.HitAt = os.clock()
	end
end

-- "Tombol" yang dibaca simulasi, bentuknya sama dengan InputContext
local function newContext(buttons: { [string]: boolean }): any
	local actions: { [string]: any } = {}
	return {
		FindFirstChild = function(_, name: string)
			actions[name] = actions[name] or {
				GetState = function()
					return buttons[name] == true
				end,
			}
			return actions[name]
		end,
	}
end

-- Mengambil acak tanpa pengulangan sampai daftarnya habis
local decks: { [any]: { any } } = {}
local function draw(list: { any }): any
	local deck = decks[list]
	if not deck or #deck == 0 then
		deck = table.clone(list)
		random:Shuffle(deck)
		decks[list] = deck
	end
	return table.remove(deck)
end

local function newName(): string
	local names, style = Config.Names, random:NextInteger(1, 4)
	if style == 1 then
		return draw(names.First) .. draw(names.Second) .. random:NextInteger(1, 99)
	elseif style == 2 then
		return draw(names.First) .. draw(names.Second)
	elseif style == 3 then
		return draw(names.Prefix) .. draw(names.Nick)
	end
	return string.lower(draw(names.Nick)) .. "_" .. random:NextInteger(10, 2999)
end

local function newLook(): HumanoidDescription
	local looks = Config.Looks
	local look = Instance.new("HumanoidDescription")
	look.Face, look.Shirt, look.Pants = draw(looks.Face), draw(looks.Shirt), draw(looks.Pants)
	if random:NextNumber() < looks.Chance.Hat then
		look.HatAccessory = tostring(draw(looks.Hat))
	else
		look.HairAccessory = tostring(draw(looks.Hair))
	end
	if random:NextNumber() < looks.Chance.FaceAccessory then
		look.FaceAccessory = tostring(draw(looks.FaceAccessory))
	end
	if random:NextNumber() < looks.Chance.Back then
		look.BackAccessory = tostring(draw(looks.Back))
	end
	return look
end

function Bots.New(team: Team, index: number): any
	local buttons = {}
	return setmetatable({
		UserId = -1000 - index, -- tidak bentrok dengan pemain tes Studio (-1, -2, ...)
		DisplayName = newName(),
		Team = team,
		Buttons = buttons,
		Context = newContext(buttons),
		Camera = { CFrame = CFrame.identity },
	}, Bot)
end

-- Badan seragam seperti pemain
local function setBody(description: HumanoidDescription): HumanoidDescription
	local rules = Avatar.AvatarRules.AvatarBodyRules
	description.Torso = rules.TorsoOverride
	description.LeftArm, description.RightArm = rules.LeftArmOverride, rules.RightArmOverride
	description.LeftLeg, description.RightLeg = rules.LeftLegOverride, rules.RightLegOverride
	description.HeightScale = rules.CustomBuildHeight.Min
	description.WidthScale, description.DepthScale, description.HeadScale = 1, 1, 1
	description.BodyTypeScale, description.ProportionScale = 0, 0
	local skin = draw(Config.Looks.Skins)
	description.HeadColor, description.TorsoColor = skin, skin
	description.LeftArmColor, description.RightArmColor = skin, skin
	description.LeftLegColor, description.RightLegColor = skin, skin
	return description
end

-- Penampilan dimuat sekali per bot, lalu disalin tiap ronde
local function makeBody(bot: any): Model
	if not bot.Body then
		local model: Model? = nil
		-- Item katalog bisa gagal dimuat atau ditarik Roblox: coba lagi tanpa item, lalu badan polos
		for _, description in { setBody(newLook()), setBody(Instance.new("HumanoidDescription")) } do
			local ok, result = pcall(Players.CreateHumanoidModelFromDescriptionAsync, Players, description, Enum.HumanoidRigType.R15)
			if ok then
				model = result
				break
			end
			warn(`Bot body failed, using a plainer one: {result}`)
		end
		local body = model or Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		local animate = body:FindFirstChild("Animate")
		if animate then
			animate:Destroy()
		end
		body.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- rekan jauh tetap ada di minimap, seperti pemain
		bot.Body = body
	end
	return bot.Body:Clone()
end

-- at = titik di permukaan tanah dan arah hadapnya. Yield hanya saat badan bot ini pertama dimuat
function Bots.Spawn(bot: any, at: CFrame)
	bot.Spawning = true
	local model = makeBody(bot)
	bot.Spawning = nil
	if bot.Removed then
		model:Destroy()
		return
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	model.Name = bot.DisplayName
	model:SetAttribute("BotId", bot.UserId)
	model:SetAttribute("Team", bot.Team.Name)
	model:PivotTo(at + Vector3.yAxis * (humanoid.HipHeight + root.Size.Y / 2 + 0.2))
	model.Parent = workspace
	Combat.SetupCharacter(model)
	Combat.SetWeapon(model, "Primary", Config.Primaries[random:NextInteger(1, #Config.Primaries)])
	Combat.SetWeapon(model, "Secondary", Config.Secondaries[random:NextInteger(1, #Config.Secondaries)])
	model:AddTag("Bot")

	table.clear(bot.Buttons)
	bot.Humanoid, bot.Root = humanoid, root
	bot.Look = at.LookVector
	bot.Strafe, bot.Moving = Vector3.zero, false
	bot.ThinkAt = os.clock() + random:NextNumber(0, THINK)
	bot.Target, bot.Path, bot.Goal, bot.LastSeen = nil, nil, nil, nil
	bot.Ride, bot.Road, bot.RoadGoal, bot.Direct, bot.BoardedAt, bot.Ahead, bot.Snag = nil, nil, nil, nil, nil, nil, nil
	bot.NoRideUntil, bot.PressAt, bot.HitAt, bot.SnagUntil = 0, 0, 0, 0
	bot.SeenAt, bot.LostAt, bot.HoldUntil, bot.AlertUntil, bot.StrafeUntil, bot.ErrorUntil, bot.EscapeUntil = 0, 0, 0, 0, 0, 0, 0
	bot.Error = Vector3.zero
	bot.Side = 1 -- arah menyusuri dinding
	bot.Vitals = math.huge
	bot.StuckAt, bot.StuckFrom = os.clock(), root.Position
	bot.Character = model -- terakhir: mulai disimulasikan
end

function Bots.Despawn(bot: any)
	if bot.Character then
		bot.Character:Destroy()
		bot.Character = nil
	end
end

----------------------------------------------------------------------
-- Penglihatan
----------------------------------------------------------------------

local function visible(bot: any, target: BasePart): boolean
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = CollectionService:GetTagged(Combat.Tag)
	params.RespectCanCollide = true
	for _, model in { target.Parent :: Model, bot.Character } do
		local car = Combat.CarOf(model)
		if car then
			params:AddToFilter(car)
		end
	end
	local eye = bot.Root.Position + EYE
	return workspace:Raycast(eye, target.Position + EYE * 0.6 - eye, params) == nil
end

local function enemies(bot: any): { BasePart }
	local list = {}
	for _, model in CollectionService:GetTagged(Combat.Tag) do
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		local team = Combat.TeamOf(model)
		if root and team and team ~= bot.Team.Name and (root:GetAttribute("Health") or 0) > 0 then
			table.insert(list, root)
		end
	end
	return list
end

-- Titik acak mendatar sejauh paling banyak radius
local function scatter(radius: number): Vector3
	local angle, distance = random:NextNumber(0, 2 * math.pi), radius * math.sqrt(random:NextNumber())
	return Vector3.new(math.cos(angle), 0, math.sin(angle)) * distance
end

-- Musuh terlihat yang terdekat
local function findTarget(bot: any, now: number): BasePart?
	local best, nearest = nil, Config.SightRange
	local eye = bot.Root.Position + EYE
	for _, root in enemies(bot) do
		local offset = root.Position - eye
		local distance = offset.Magnitude
		local noticed = distance < Config.HearRange or now < bot.AlertUntil or bot.Target == root
			or bot.Look:Angle(offset) < math.rad(Config.SightAngle)
		if distance < nearest and noticed and visible(bot, root) then
			best, nearest = root, distance
		end
	end
	return best
end

-- Tembakan musuh yang terdengar: kira-kira dari mana asalnya
local function listen(bot: any, now: number)
	for _, root in enemies(bot) do
		if root:GetAttribute("NextShotAt") > time() - 0.4 and (root.Position - bot.Root.Position).Magnitude < Config.HearShots then
			bot.LastSeen, bot.LostAt = root.Position + scatter(Config.HearError), now
			return
		end
	end
end

----------------------------------------------------------------------
-- Tujuan dan jalur
----------------------------------------------------------------------

local function plan(bot: any, now: number, goal: Vector3)
	local avoid = Driving.Obstacles()
	if now < bot.SnagUntil then
		table.insert(avoid, bot.Snag)
	end
	bot.Path, bot.PathIndex, bot.Goal = Nav.Path(bot.Root.Position, goal, avoid), 1, goal
	bot.StuckAt, bot.StuckFrom = now, bot.Root.Position
	if not bot.Path then -- berdiri di luar peta jalan: bergeser dulu, lalu dicoba lagi
		bot.LastSeen = nil
		bot.Escape, bot.EscapeUntil = scatter(1).Unit, now + random:NextNumber(0.5, 1)
	end
end

local function within(circle: Vector3, position: Vector3): boolean
	return Vector2.new(position.X - circle.X, position.Z - circle.Z).Magnitude <= circle.Y
end

-- Lingkaran berikutnya, jadi bot tidak tertinggal di luar zona
local function circleOf(zone: Zone.State?): Vector3?
	return zone and (if zone.Next and zone.Next.Y > 0 then zone.Next else zone.Current)
end

-- Di dalam lingkaran, sedekat mungkin ke perkiraan letak musuh terdekat
local function hunt(bot: any, circle: Vector3): Vector3
	local center = Vector3.new(circle.X, bot.Root.Position.Y, circle.Z)
	local prey, nearest = nil, math.huge
	for _, root in enemies(bot) do
		local distance = (root.Position - bot.Root.Position).Magnitude
		if distance < nearest then
			prey, nearest = root, distance
		end
	end
	if prey then
		local at = prey.Position + scatter(Config.HuntSpread)
		local out = (at - center) * FLAT
		if out.Magnitude > circle.Y * 0.85 then
			at = Vector3.new(center.X, at.Y, center.Z) + out.Unit * circle.Y * 0.85
		end
		local index = Nav.Near(at, 24)
		if index then
			return Nav.Point(index)
		end
	end
	return Nav.Random(circle, random) or center
end

local function chooseGoal(bot: any, now: number, zone: Zone.State?)
	if bot.LastSeen and now < bot.LostAt + Config.ChaseTime then
		if bot.Goal ~= bot.LastSeen then
			plan(bot, now, bot.LastSeen)
		end
		return
	end
	bot.LastSeen = nil
	local circle = circleOf(zone)
	if not circle then
		return
	end
	if bot.Goal and (bot.Path or now < bot.HoldUntil) and within(circle, bot.Goal) then
		return
	end
	local goal = hunt(bot, circle)
	if (goal - bot.Root.Position).Magnitude > Config.RideDistance and Driving.Claim(bot, now) then
		return
	end
	plan(bot, now, goal)
end

-- Dinding atau mobil tepat di depan: menyusurinya
local function slide(bot: any, move: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = CollectionService:GetTagged(Combat.Tag)
	params.RespectCanCollide = true
	local wall = workspace:Raycast(bot.Root.Position, move * 3, params)
	if not wall or wall.Normal.Y > 0.6 then
		return move
	end
	local normal = (wall.Normal * FLAT).Unit
	local along = move - normal * move:Dot(normal)
	if along.Magnitude < 0.3 then
		along = Vector3.new(-normal.Z, 0, normal.X) * bot.Side
	end
	return (along.Unit + normal * 0.2).Unit
end

local function follow(bot: any, now: number): Vector3
	if now < bot.EscapeUntil then
		return slide(bot, bot.Escape)
	end
	local path = bot.Path
	if not path then
		return Vector3.zero
	end
	local position = bot.Root.Position
	while path[bot.PathIndex] and ((path[bot.PathIndex] - position) * FLAT).Magnitude < 2.5 do
		bot.PathIndex += 1
	end
	local waypoint = path[bot.PathIndex]
	if not waypoint then
		bot.Path, bot.LastSeen = nil, nil
		bot.HoldUntil = now + random:NextNumber(Config.HoldTime.Min, Config.HoldTime.Max)
		return Vector3.zero
	end
	local direction = ((waypoint - position) * FLAT).Unit
	if now > bot.StuckAt + 0.8 then
		if ((position - bot.StuckFrom) * FLAT).Magnitude < 3 then
			-- Tersangkut: mundur menyamping sebentar, lalu cari jalur lain yang menghindari tempat ini
			bot.Path, bot.Goal, bot.LastSeen = nil, nil, nil
			bot.Snag, bot.SnagUntil = position + direction * 3, now + SNAG_TIME
			bot.Humanoid.Jump = true
			bot.Side = -bot.Side
			bot.Escape = CFrame.Angles(0, bot.Side * random:NextNumber(1.6, 2.6), 0) * direction
			bot.EscapeUntil = now + random:NextNumber(0.3, 0.7)
		end
		bot.StuckAt, bot.StuckFrom = now, position
	end
	return slide(bot, direction)
end

----------------------------------------------------------------------
-- Keputusan
----------------------------------------------------------------------

local function tap(bot: any, name: string)
	bot.Buttons[name] = not bot.Buttons[name] -- simulasi hanya melihat saat tombol mulai ditekan
end

local function think(bot: any, now: number)
	local root, buttons = bot.Root, bot.Buttons
	local car = Combat.CarOf(bot.Character)
	if bot.BoardedAt and not car then
		Driving.Left(bot, now)
	end
	local slot = if car or workspace:GetAttribute("PistolRound") then "Secondary" else "Primary" -- di mobil hanya secondary
	-- CATATAN (heal dan vest, 2026-12-30): selama heal atau vest tangannya memang kosong; mengambil senjata akan membatalkannya
	if buttons[slot .. "Action"] or (root:GetAttribute("Slot") ~= slot and root:GetAttribute("Item") == "") then
		tap(bot, slot .. "Action")
	end
	local state = workspace:GetAttribute("RoundState")
	local fighting = state == "Combat"
	local boarding = state == "Prep" and workspace:GetAttribute("StateEndsAt") - workspace:GetServerTimeNow() < Config.BoardTime
	local vitals = root:GetAttribute("Health") + root:GetAttribute("Vest")
	bot.Moving = fighting or bot.Ride ~= nil
	if vitals < bot.Vitals then
		bot.AlertUntil = now + 2
	end
	bot.Vitals = vitals

	local target = if fighting then findTarget(bot, now) else nil
	if target ~= bot.Target then
		if target then
			bot.SeenAt = now
		else
			bot.LastSeen, bot.LostAt = bot.Target.Position, now
			bot.Path, bot.Goal = nil, nil
		end
		bot.Target = target
	end
	if fighting and not target and not bot.LastSeen and not car then
		listen(bot, now)
	end

	local zone = Zone.Get(workspace:GetServerTimeNow())
	local outside = zone ~= nil and Zone.Outside(zone, root.Position)
	local safe = not target and now > bot.LostAt + Config.SafeTime and now > bot.AlertUntil
	local weapon = Weapons[root:GetAttribute(slot)]
	local item = if safe and root:GetAttribute("Item") == "" and not outside
		then (if root:GetAttribute("Health") < Config.HealBelow then "HealAction" elseif root:GetAttribute("Vest") < Config.VestBelow then "VestAction" else nil)
		else nil
	if target and root:GetAttribute("Item") ~= "" then
		item = root:GetAttribute("Item") .. "Action" -- batal, supaya bisa menembak
	end
	for _, name in { "HealAction", "VestAction" } do
		if buttons[name] or name == item then
			tap(bot, name)
		end
	end
	buttons.ReloadAction = safe and not buttons.ReloadAction and root:GetAttribute(slot .. "Ammo") < weapon.MagazineSize * 0.5
	buttons.AimAction = target ~= nil and (target.Position - root.Position).Magnitude > Config.AimDistance

	if car then
		bot.Path, bot.Goal = nil, nil
		Driving.Think(bot, now, target, outside, function()
			local circle = circleOf(zone)
			return if circle then Nav.Random(circle, random, true) else nil
		end)
	elseif boarding and not bot.Ride then
		Driving.Claim(bot, now)
	elseif bot.Ride and not (fighting and target) then
		Driving.Approach(bot, now)
	elseif not fighting then
		bot.Path, bot.Strafe = nil, Vector3.zero
	elseif target and not outside then
		if bot.Ride then
			Driving.GiveUp(bot, now, 8)
		end
		if now > math.max(bot.SeenAt, bot.HitAt) + Config.PushAfter then
			if not bot.Path then
				plan(bot, now, target.Position) -- pelurunya tertahan sesuatu: maju sampai kena
			end
			return
		end
		bot.Path, bot.Goal = nil, nil
		if now > bot.StrafeUntil then
			bot.StrafeUntil = now + random:NextNumber(0.5, 1.3)
			bot.Strafe = Vector3.new(random:NextInteger(-1, 1), 0, if (target.Position - root.Position).Magnitude > 80 then -1 else random:NextInteger(-1, 0))
		end
	else
		chooseGoal(bot, now, zone)
	end
end

-- Dipanggil simulasi tiap langkah, tepat sebelum badan bot dijalankan
function Bot.Step(self: any, deltaTime: number)
	local bot, now = self, os.clock()
	local root, buttons = bot.Root, bot.Buttons
	if (root:GetAttribute("Health") or 0) <= 0 then
		return
	end

	local eye = root.Position + EYE
	local target = bot.Target
	if target and not target.Parent then
		target = nil
	end
	local move = Vector3.zero
	local seat = bot.Humanoid.SeatPart :: BasePart?
	if seat then
		Driving.Step(bot, now)
	elseif not bot.Moving then
		move = Vector3.zero
	elseif bot.Ride and bot.Direct and not bot.Path then
		local offset = (bot.Direct - root.Position) * FLAT
		move = if offset.Magnitude > 1 then slide(bot, offset.Unit) else Vector3.zero
	elseif target and not bot.Path then
		local forward = ((target.Position - eye) * FLAT).Unit
		move = CFrame.lookAlong(Vector3.zero, forward):VectorToWorldSpace(bot.Strafe)
		move = if move.Magnitude > 0.1 then slide(bot, move.Unit) else move
	else
		move = follow(bot, now)
	end
	bot.Humanoid:Move(if move.Magnitude > 0.1 then move.Unit else Vector3.zero)
	buttons.SprintAction = target == nil and move.Magnitude > 0.1

	local wanted = bot.Look
	if target then
		local offset = target.Position + EYE * 0.4 - eye
		if now > bot.ErrorUntil then
			local settled = math.clamp((now - bot.SeenAt) / Config.AimError.SettleTime, 0, 1)
			local spread = math.tan(math.rad(Config.AimError.Start + (Config.AimError.Settled - Config.AimError.Start) * settled))
			bot.ErrorUntil = now + random:NextNumber(0.2, 0.45)
			bot.Error = random:NextUnitVector() * spread * random:NextNumber() ^ 0.5
		end
		wanted = (offset.Unit + bot.Error).Unit
	elseif move.Magnitude > 0.1 then
		wanted = move.Unit
	elseif bot.LastSeen and now < bot.LostAt + Config.ChaseTime then
		wanted = (bot.LastSeen - eye).Unit
	elseif seat then
		wanted = seat.CFrame.LookVector
	end
	local angle = bot.Look:Angle(wanted)
	if angle > 0.001 then
		bot.Look = bot.Look:Lerp(wanted, math.min(1, Config.TurnSpeed * deltaTime / angle)).Unit
	end
	bot.Camera.CFrame = CFrame.lookAlong(eye, bot.Look)

	local since = now - bot.SeenAt - Config.Reaction
	buttons.FireAction = target ~= nil and since > 0 and angle < math.rad(6)
		and since % (Config.Burst.Fire + Config.Burst.Pause) < Config.Burst.Fire
end

-- Di luar simulasi, supaya mencari jalur tidak menambah beban langkah 60 Hz
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	for _, bot in Combat.Bots do
		if os.clock() - now > THINK_BUDGET then
			break
		end
		if bot.Character and now >= bot.ThinkAt and (bot.Root:GetAttribute("Health") or 0) > 0 then
			bot.ThinkAt = now + THINK
			think(bot, now)
			Driving.Reroute(bot)
		end
	end
end)

return Bots
