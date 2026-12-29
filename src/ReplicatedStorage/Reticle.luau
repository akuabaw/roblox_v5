--!strict
-- Crosshair "Siku", hitmark, dan angka damage. Dipakai Controllers/HUD; sama persis di Test Fire dan Test Ingame.
-- Hanya tampilan: kena atau tidak ditentukan server (attribute HitCount, LastHitHead, LastHitCar di Player).
-- Warna hitmark: biru = vest, putih = badan, kuning = kepala, merah = kill.

local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local Rules = require(ReplicatedStorage.Config.Rules)
local Combat = require(ReplicatedStorage.Simulation.Combat)

-- Semua ukuran dalam piksel pada layar setinggi 1080
local ARM, THICKNESS, GAP, AIM_GAP = 8, 2, 6, 4 -- garis crosshair: panjang, tebal, dan jarak dari tengah
local KICK = 5 -- crosshair melebar tiap menembak; peluru tetap tepat di tengah
local NUMBER_SIZE = 22
local NUMBER_TIME = 0.8 -- detik; damage serapat ini dijumlahkan
local HIT_WINDOW = 0.25 -- detik mencari korban dari darah atau vest yang baru turun

type Style = { Life: number, Hold: number, Pop: number, From: number, Travel: number, Leave: number, Length: number, Width: number }
local STYLES: { [string]: Style } = {
	Body = { Life = 0.24, Hold = 0.07, Pop = 0.07, From = 7, Travel = 3, Leave = 2, Length = 9, Width = 4 },
	Head = { Life = 0.34, Hold = 0.14, Pop = 0.07, From = 8, Travel = 4, Leave = 2, Length = 12, Width = 5 },
	Kill = { Life = 0.55, Hold = 0.28, Pop = 0.13, From = 9, Travel = 8, Leave = 5, Length = 16, Width = 6 },
}

local IMAGE = "rbxassetid://120386270151373" -- 256x256: garis, percikan, cincin, dan segi enam
local COLORS = Interface.Colors
local player = Players.LocalPlayer
local clock = os.clock

type Spark = { Image: ImageLabel, At: number, Angle: number, Speed: number }
type Ring = { Image: ImageLabel, At: number, Radius: number }
type Seen = { Health: number, Vest: number, DropAt: number, Drop: number, BrokeAt: number, HadVest: boolean }

local Reticle = {}

local holder: Frame
local arms: { Frame } = {}
local dot: Frame
local ticks: { { Main: ImageLabel, Shadow: ImageLabel } } = {}
local sparks: { Spark } = {}
local rings: { Ring } = {}
local number: TextLabel
local numberZoom: UIScale

local kick, lastShots = 0, 0
local markAt, markStyle, markColor, markTilt, markSpread = -9, "Body", COLORS.Bone, 0, 0
local flip = 1
local total, totalAt, combo = 0, -9, 0
local lastKill = -9
local pending: { { At: number, Head: boolean, Car: boolean, Damage: number? } } = {}
local seen: { [Instance]: Seen } = {}
local lastHits = 0

local function makeImage(name: string, x: number, y: number, width: number, height: number, order: number): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = name
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.BackgroundTransparency = 1
	image.Image = IMAGE
	image.ImageRectOffset, image.ImageRectSize = Vector2.new(x, y), Vector2.new(width, height)
	image.ZIndex = order
	image.Visible = false
	image.Parent = holder
	return image
end

local function makeLine(name: string): Frame
	local line = Instance.new("Frame")
	line.Name = name
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.BorderSizePixel = 0
	line.BackgroundColor3 = COLORS.Bone
	line.ZIndex = 2
	local edge = Instance.new("UIStroke")
	edge.Color = COLORS.Ink
	edge.Transparency = 0.5
	edge.Parent = line
	line.Parent = holder
	return line
end

function Reticle.Create(gui: ScreenGui)
	holder = Instance.new("Frame")
	holder.Name = "Reticle"
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.new()
	holder.BackgroundTransparency = 1
	holder.Parent = gui
	for index = 1, 4 do
		arms[index] = makeLine("Arm")
		ticks[index] = { Shadow = makeImage("TickShadow", 0, 0, 64, 128, 3), Main = makeImage("Tick", 0, 0, 64, 128, 4) }
		ticks[index].Shadow.ImageColor3 = COLORS.Ink
	end
	dot = makeLine("Dot")
	number = Interface.Label("Damage", "", 0, 0, 120, NUMBER_SIZE, Interface.Heavy, COLORS.Bone, Enum.TextXAlignment.Left, holder)
	number.AnchorPoint = Vector2.new(0, 0.5)
	number.TextStrokeColor3 = COLORS.Ink
	number.ZIndex = 5
	number.Visible = false
	numberZoom = Instance.new("UIScale")
	numberZoom.Parent = number
	lastHits = player:GetAttribute("HitCount") or 0
	task.spawn(function()
		ContentProvider:PreloadAsync({ IMAGE })
	end)
end

local function addSparks(count: number, from: number, spread: number, speed: number, colors: { Color3 })
	for index = 1, count do
		local image = makeImage("Spark", 64, 0, 64, 32, 3)
		image.ImageColor3 = colors[(index - 1) % #colors + 1]
		table.insert(sparks, { Image = image, At = clock(), Angle = from + (math.random() - 0.5) * spread, Speed = speed * (0.5 + math.random()) })
	end
end
local function addRing(hexagon: boolean, radius: number, color: Color3)
	local image = makeImage("Ring", if hexagon then 128 else 0, 128, 128, 128, 3)
	image.ImageColor3 = color
	table.insert(rings, { Image = image, At = clock(), Radius = radius })
end

local function setMark(style: string, color: Color3)
	flip = -flip
	markAt, markStyle, markColor = clock(), style, color
	markTilt = if style == "Kill" then 0 else 3.5 * flip
	markSpread = math.min(combo, 8) * 0.25
end

local function showKill()
	if clock() - lastKill < 0.4 then
		return -- kabar yang sama dari dua sumber
	end
	lastKill = clock()
	setMark("Kill", COLORS.Enemy)
	number.TextColor3 = COLORS.Enemy
	addRing(false, 46, COLORS.Enemy)
	addSparks(8, 0, math.pi * 2, 200, { COLORS.Bone, COLORS.Enemy, COLORS.Enemy })
end

-- Dipanggil notif kill (FFAHud dan RoundHud), untuk kill yang korbannya tidak terbaca dari darahnya
function Reticle.Kill()
	if holder then
		showKill()
	end
end

-- Musuh yang bisa dilukai; di Lobby hanya dummy, dan sesama peserta arena
local function isEnemy(character: Instance): boolean
	if character == player.Character then
		return false
	end
	local other = Players:GetPlayerFromCharacter(character :: Model)
	if workspace:GetAttribute("WeaponZone") and other then
		return player:GetAttribute("InArena") == true and other:GetAttribute("InArena") == true
	end
	return not (player.Team and Combat.TeamOf(character) == player.Team.Name)
end

local function watch(now: number)
	for _, character in CollectionService:GetTagged(Combat.Tag) do
		local root = character:FindFirstChild("HumanoidRootPart")
		local health = root and root:GetAttribute("Health")
		if not root or not health then
			continue
		end
		local vest, entry = root:GetAttribute("Vest") or 0, seen[character]
		if not entry then
			seen[character] = { Health = health, Vest = vest, DropAt = -9, Drop = 0, BrokeAt = -9, HadVest = false }
			continue
		end
		local drop = entry.Health + entry.Vest - health - vest
		if drop > 0 then
			entry.DropAt, entry.Drop, entry.HadVest = now, drop, entry.Vest > 0
			if entry.Vest > 0 and vest <= 0 then
				entry.BrokeAt = now
			end
		end
		entry.Health, entry.Vest = health, vest
	end
end
CollectionService:GetInstanceRemovedSignal(Combat.Tag):Connect(function(character)
	seen[character] = nil
end)

-- Korban = yang darah atau vest-nya baru turun; yang sedang dibidik didahulukan
local function findVictim(now: number, aimed: Instance?): Seen?
	if aimed and seen[aimed] and now - seen[aimed].DropAt < HIT_WINDOW then
		return seen[aimed]
	end
	local best: Seen? = nil
	for character, entry in seen do
		if now - entry.DropAt < HIT_WINDOW and isEnemy(character) and (not best or entry.DropAt > best.DropAt) then
			best = entry
		end
	end
	return best
end

local function showHit(head: boolean, car: boolean, damage: number?, victim: Seen?)
	local now = clock()
	local fresh = now - totalAt > NUMBER_TIME
	combo = if fresh then 1 else combo + 1
	local armored = victim ~= nil and victim.HadVest
	local color = if car then COLORS.Bone elseif head then COLORS.Amber elseif armored then COLORS.Ally else COLORS.Bone
	if clock() - lastKill > 0.25 then
		setMark(if head and not car then "Head" else "Body", color)
	end
	if head and not car then
		addSparks(4, -math.pi / 2, 2.4, 130, { COLORS.Amber })
	end
	if victim and now - victim.BrokeAt < HIT_WINDOW then
		victim.BrokeAt = -9
		addRing(true, 28, COLORS.Ally)
	end
	local amount = damage or (if victim then victim.Drop else nil)
	if amount and not car then
		total = if fresh then amount else total + amount
		totalAt = now
		number.Text = tostring(math.round(total))
		number.TextColor3 = if now - lastKill < 0.25 then COLORS.Enemy else color
	end
	if victim and victim.Health <= 0 then
		showKill()
	end
end

local function ease(value: number): number
	return 1 - (1 - math.clamp(value, 0, 1)) ^ 4
end

local function drawMark(now: number, scale: number)
	local style, age = STYLES[markStyle], now - markAt
	local shown = age < style.Life
	local pop = ease(age / style.Pop)
	local fade = math.clamp((age - style.Hold) / (style.Life - style.Hold), 0, 1)
	local near = (style.From + markSpread + style.Travel * pop + style.Leave * fade) * scale
	local length, width = style.Length * (1.5 - 0.5 * pop) * scale, style.Width * scale
	for index, tick in ticks do
		tick.Main.Visible, tick.Shadow.Visible = shown, shown
		if shown then
			local degrees = 45 + index * 90 + markTilt
			local angle, distance = math.rad(degrees), near + length / 2
			local x, y = math.sin(angle) * distance, -math.cos(angle) * distance
			for order, image in { tick.Main, tick.Shadow } do
				local offset = if order == 2 then math.max(1, scale) else 0
				image.Position = UDim2.fromOffset(x + offset, y + offset)
				image.Size = UDim2.fromOffset(width, length)
				image.Rotation = degrees
			end
			tick.Main.ImageColor3 = if age < 0.035 then Color3.new(1, 1, 1) else markColor
			tick.Main.ImageTransparency, tick.Shadow.ImageTransparency = fade, 0.5 + 0.5 * fade
		end
	end
end

local function drawEffects(now: number, scale: number)
	for index = #sparks, 1, -1 do
		local spark = sparks[index]
		local age = now - spark.At
		local left = 1 - age / 0.42
		if left <= 0 then
			spark.Image:Destroy()
			table.remove(sparks, index)
			continue
		end
		local distance = (15 + (1 - math.exp(-age * 7)) / 7 * spark.Speed) * scale
		spark.Image.Visible = true
		spark.Image.Position = UDim2.fromOffset(math.cos(spark.Angle) * distance, math.sin(spark.Angle) * distance)
		spark.Image.Size = UDim2.fromOffset(12 * left * scale, 6 * left * scale)
		spark.Image.Rotation = math.deg(spark.Angle)
		spark.Image.ImageTransparency = 1 - left
	end
	for index = #rings, 1, -1 do
		local ring = rings[index]
		local part = (now - ring.At) / 0.4
		if part >= 1 then
			ring.Image:Destroy()
			table.remove(rings, index)
			continue
		end
		local size = ring.Radius * 2 * ease(part) * scale
		ring.Image.Visible = true
		ring.Image.Size = UDim2.fromOffset(size, size)
		ring.Image.ImageTransparency = 0.1 + 0.9 * part
	end
end

-- Dipanggil tiap frame selama crosshair tampil. target = root karakter atau part mobil yang akan kena peluru
function Reticle.Update(deltaTime: number, root: Instance, weapon: any, target: Instance?, reachable: boolean)
	local now = clock()
	local scale = math.clamp((workspace.CurrentCamera :: Camera).ViewportSize.Y / 1080, 0.75, 1.6)
	watch(now)

	local shots = root:GetAttribute("ShotCount") or 0
	if shots > lastShots then
		kick = 1
	end
	lastShots = shots
	kick *= math.exp(-9 * deltaTime)

	local aimed = target and target.Name == "HumanoidRootPart" and target.Parent or nil
	if aimed and not (isEnemy(aimed) and ((target :: Instance):GetAttribute("Health") or 0) > 0) then
		aimed = nil
	end
	local color = if aimed then COLORS.Enemy else COLORS.Bone
	local thick = math.max(2, math.round(THICKNESS * scale))
	local long = math.round(ARM * scale)
	local gap = math.round(((if root:GetAttribute("Aiming") then AIM_GAP else GAP) + KICK * kick) * scale)
	for index, arm in arms do
		local x, y = if index == 1 then 1 elseif index == 2 then -1 else 0, if index == 3 then 1 elseif index == 4 then -1 else 0
		arm.Visible = weapon ~= nil -- tanpa senjata cukup titik
		arm.Position = UDim2.fromOffset(x * (gap + long / 2), y * (gap + long / 2))
		arm.Size = if x ~= 0 then UDim2.fromOffset(long, thick) else UDim2.fromOffset(thick, long)
		arm.BackgroundColor3 = color
		arm.BackgroundTransparency = if reachable then 0 else 0.75
	end
	dot.Size = UDim2.fromOffset(thick, thick)
	dot.BackgroundColor3 = color
	dot.BackgroundTransparency = if reachable then 0 else 0.75

	-- Tiap tembakan yang dilaporkan kena; menunggu sebentar sampai darah korbannya ikut terkirim
	local hits = player:GetAttribute("HitCount") or 0
	local head, car = player:GetAttribute("LastHitHead") == true, player:GetAttribute("LastHitCar") == true
	for _ = lastHits + 1, math.min(hits, lastHits + 5) do
		local damage = if weapon then weapon.BodyDamage * (if head then Rules.Player.HeadshotMultiplier else 1) else nil
		table.insert(pending, { At = now, Head = head, Car = car, Damage = damage })
	end
	lastHits = hits
	while pending[1] do
		local hit = pending[1]
		local victim = if hit.Car then nil else findVictim(now, aimed)
		if not victim and not hit.Car and now - hit.At < 0.08 then
			break
		end
		table.remove(pending, 1)
		showHit(hit.Head, hit.Car, hit.Damage, victim)
	end

	drawMark(now, scale)
	drawEffects(now, scale)
	local age = now - totalAt
	number.Visible = age < NUMBER_TIME
	if number.Visible then
		local fade = math.clamp((age - 0.5) / 0.3, 0, 1)
		number.Position = UDim2.fromOffset((26 + 2 * kick) * scale, (-20 - 10 * fade) * scale)
		numberZoom.Scale = scale * (1 + 0.35 * (1 - ease(age / 0.12)))
		number.TextTransparency, number.TextStrokeTransparency = fade, 0.5 + 0.5 * fade
	end
end

return Reticle
