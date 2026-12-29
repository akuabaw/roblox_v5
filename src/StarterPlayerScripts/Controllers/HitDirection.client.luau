--!strict
-- Tanda arah tembakan (sama dengan Test Fire, selain syarat tampil dan rekan setim): sayatan merah di sekitar bidikan yang menunjuk ke arah asal tembakan. Hanya tampilan di client.
-- Server tidak mengirim siapa yang melukai; penembaknya dicari dari attribute yang sudah ada: ShotCount baru naik dan garis pelurunya lewat dekat badan.
-- Bentuk dan gerak sayatan ada di dua gambar (tiap petak satu frame). Memutar, melenting, denyut, dan percikan dikerjakan di sini.

local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Combat = require(ReplicatedStorage.Simulation.Combat)
local TAG = Combat.Tag

local SWEEP_IMAGE = "rbxassetid://100099008168101" -- 4x4 petak 256x256: 0,25 detik pertama, 60 fps
local FADE_IMAGE = "rbxassetid://95343276639546" -- 4x8 petak 256x128: sampai hilang; petak terakhir = percikan

-- Ukuran memakai satuan rancangan: tinggi layar = 690
local DESIGN_HEIGHT, BOX = 690, 400
local SWEEP = { X = -145, Y = -157, Width = 220, Height = 220 } -- letak gambar dari bidikan, saat menunjuk ke atas
local FADE = { X = -105, Y = -145, Width = 200, Height = 100 }
local SWEEP_TIME, HOLD, LENGTH = 0.25, 0.42, 1.1 -- detik: menyapu, bertahan, lalu hilang
local SWING = 46 -- derajat sayatan menyapu sebelum berhenti
local MAX_MARKS = 4

local NORMAL_DAMAGE, HEAVY_DAMAGE = 24, 60 -- damage yang memberi ukuran biasa dan ukuran terbesar
local HEAVY_SCALE = 0.32 -- tambahan ukuran untuk damage besar
local MERGE_TIME = 0.5 -- damage dalam waktu ini dihitung satu berondongan

local SHOT_WINDOW = 0.4 -- detik; tembakan setua ini masih mungkin penyebab luka
local SHOT_DISTANCE = 7 -- studs dari garis peluru ke badan
local MELEE_DISTANCE = 14
local SEARCH_TIME = 0.15 -- detik menunggu data penembak tiba sebelum menyerah

local EDGE_STRENGTH = 0.5 -- merah di sisi layar yang kena
local LOW_HEALTH = 25
local ROLL = 0.8 -- derajat; kamera hanya berputar pada sumbu pandang, jadi bidikan tidak bergeser

local RED, DARK_RED, SPARK = Color3.fromRGB(255, 62, 46), Color3.fromRGB(170, 12, 12), Color3.fromRGB(255, 196, 160)

local player = Players.LocalPlayer
local clock = os.clock

local function makeGui(name: string, order: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.None -- sama dengan crosshair, supaya pusatnya tepat
	gui.DisplayOrder = order
	gui.Parent = player:WaitForChild("PlayerGui")
	return gui
end
local markGui = makeGui("HitDirection", 1)
local edgeGui = makeGui("HitEdges", -1) -- di belakang HUD

-- ===== Tepi layar =====
local function makeEdge(name: string, points: { NumberSequenceKeypoint }, rotation: number): (Frame, UIGradient)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = UDim2.fromScale(1, 1)
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = DARK_RED
	frame.BackgroundTransparency = 1
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new(points)
	gradient.Rotation = rotation
	gradient.Parent = frame
	frame.Parent = edgeGui
	return frame, gradient
end
local BOTH_SIDES = {
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.08, 0.5),
	NumberSequenceKeypoint.new(0.22, 1),
	NumberSequenceKeypoint.new(0.78, 1),
	NumberSequenceKeypoint.new(0.92, 0.5),
	NumberSequenceKeypoint.new(1, 0),
}
local lowSides = makeEdge("LowSides", BOTH_SIDES, 0)
local lowEnds = makeEdge("LowEnds", BOTH_SIDES, 90)

-- ===== Sayatan =====
type Spark = { Image: ImageLabel, X: number, Y: number, VelocityX: number, VelocityY: number, Length: number, Width: number }
type Mark = {
	Holder: Frame,
	Sweep: ImageLabel,
	Fade: ImageLabel,
	Sparks: { Spark },
	SparkHolder: Frame,
	Edge: Frame,
	EdgeGradient: UIGradient,
	Source: Vector3,
	Attacker: Instance?,
	First: number,
	Last: number,
	Damage: number,
}
local marks: { Mark } = {}

local function makeHolder(name: string): Frame
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(BOX / DESIGN_HEIGHT, BOX / DESIGN_HEIGHT)
	holder.SizeConstraint = Enum.SizeConstraint.RelativeYY
	holder.BackgroundTransparency = 1
	holder.Visible = false -- tampil setelah arahnya dihitung
	holder.Parent = markGui
	return holder
end
local function makeImage(image: string, parent: Instance): ImageLabel
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.Image = image
	label.Parent = parent
	return label
end
local function makeSprite(image: string, box: typeof(SWEEP), cell: Vector2, parent: Instance): ImageLabel
	local label = makeImage(image, parent)
	label.Position = UDim2.fromScale(0.5 + box.X / BOX, 0.5 + box.Y / BOX)
	label.Size = UDim2.fromScale(box.Width / BOX, box.Height / BOX)
	label.ImageRectSize = cell
	return label
end

local random = Random.new()
local function makeSparks(count: number, power: number, parent: Instance): { Spark }
	local sparks: { Spark } = {}
	for _ = 1, count do
		local from, toward = math.rad(random:NextNumber(4, 26)), random:NextNumber(8, 40)
		local radius, speed = 104 + random:NextNumber(-4, 12), random:NextNumber(60, 190) * power
		toward = from + math.rad(toward)
		local label = makeImage(FADE_IMAGE, parent)
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.ImageRectOffset, label.ImageRectSize = Vector2.new(768, 896), Vector2.new(256, 128)
		label.ImageColor3 = SPARK
		label.ImageTransparency = 1
		table.insert(sparks, {
			Image = label,
			X = math.sin(from) * radius,
			Y = -math.cos(from) * radius,
			VelocityX = (math.cos(toward) * 0.55 + math.sin(from) * 0.35) * speed,
			VelocityY = (math.sin(toward) * 0.55 - math.cos(from) * 0.35) * speed,
			Length = random:NextNumber(12, 28),
			Width = random:NextNumber(3, 5),
		})
	end
	return sparks
end

local function remove(index: number)
	local mark = table.remove(marks, index) :: Mark
	mark.Holder:Destroy()
	mark.SparkHolder:Destroy()
	mark.Edge:Destroy()
end

local rollAt, rollSide = -1, 0

-- Sudut searah jarum jam dari arah pandang kamera ke asal tembakan
local function angleTo(source: Vector3): number
	local camera, character = workspace.CurrentCamera, player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local offset = source - (if root then root.Position else camera.CFrame.Position)
	local look, right = camera.CFrame.LookVector, camera.CFrame.RightVector
	local flat = Vector3.new(look.X, 0, look.Z)
	return math.atan2(offset:Dot(right), offset:Dot(if flat.Magnitude > 0.01 then flat.Unit else camera.CFrame.UpVector))
end

local function show(source: Vector3, attacker: Instance?, damage: number)
	local now = clock()
	local side = math.sin(angleTo(source))
	for _, mark in marks do
		if mark.Attacker == attacker and now - mark.Last < LENGTH then
			mark.Damage = if now - mark.Last < MERGE_TIME then mark.Damage + damage else damage
			if now - mark.Last > HOLD then
				mark.First = now -- sudah mulai hilang: menyapu lagi dari awal
				rollAt, rollSide = now, side
			end
			mark.Last, mark.Source = now, source
			return
		end
	end
	rollAt, rollSide = now, side -- hanya peluru pertama; berondongan tidak menggoyang layar terus
	if #marks >= MAX_MARKS then
		remove(1)
	end
	local holder, sparkHolder = makeHolder("Slash"), makeHolder("Sparks")
	local edge, gradient = makeEdge("Edge", { NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(0.85, 0.55), NumberSequenceKeypoint.new(1, 0) }, 0)
	local heavy = damage >= (NORMAL_DAMAGE + HEAVY_DAMAGE) / 2
	table.insert(marks, {
		Holder = holder,
		Sweep = makeSprite(SWEEP_IMAGE, SWEEP, Vector2.new(256, 256), holder),
		Fade = makeSprite(FADE_IMAGE, FADE, Vector2.new(256, 128), holder),
		SparkHolder = sparkHolder,
		Sparks = makeSparks(if heavy then 9 else 5, if heavy then 1.25 else 1, sparkHolder),
		Edge = edge,
		EdgeGradient = gradient,
		Source = source,
		Attacker = attacker,
		First = now,
		Last = now,
		Damage = damage,
	})
end

local function updateMark(mark: Mark, now: number): boolean
	local since, age = now - mark.Last, now - mark.First
	local progress = if since < HOLD then math.min(age, HOLD) else since -- bertahan selama masih ditembaki
	if progress >= LENGTH then
		return false
	end
	local angle = math.deg(angleTo(mark.Source))
	local swing = SWING * math.exp(-11 * age) * math.cos(2 * math.pi * 2.6 * age) -- melewati sedikit lalu kembali
	local pulse = if mark.Last > mark.First then math.exp(-since / 0.09) else 0
	local size = 1 + HEAVY_SCALE * math.clamp((mark.Damage - NORMAL_DAMAGE) / (HEAVY_DAMAGE - NORMAL_DAMAGE), 0, 1) + 0.09 * pulse
	local scale = BOX / DESIGN_HEIGHT * size
	mark.Holder.Rotation, mark.SparkHolder.Rotation = angle - swing, angle
	mark.Holder.Size, mark.SparkHolder.Size = UDim2.fromScale(scale, scale), UDim2.fromScale(scale, scale)

	local sweeping = progress < SWEEP_TIME
	mark.Sweep.Visible, mark.Fade.Visible = sweeping, not sweeping
	if sweeping then
		local index = math.min(math.floor(progress * 60), 15)
		mark.Sweep.ImageRectOffset = Vector2.new(index % 4 * 256, index // 4 * 256)
	else
		local index = if progress < HOLD
			then math.round((progress - SWEEP_TIME) / (HOLD - SWEEP_TIME) * 5)
			else 5 + math.round((progress - HOLD) / (LENGTH - HOLD) * 25)
		mark.Fade.ImageRectOffset = Vector2.new(index % 4 * 256, index // 4 * 128)
	end

	local flight = age - 0.075 -- terlempar saat sayatan berhenti
	for _, spark in mark.Sparks do
		local label = spark.Image
		label.Visible = flight >= 0 and flight < 0.42
		if label.Visible then
			local moved, left = 1 - math.exp(-flight * 7), 1 - flight / 0.42
			label.Position = UDim2.fromScale(0.5 + (spark.X + spark.VelocityX * moved) / BOX, 0.5 + (spark.Y + spark.VelocityY * moved) / BOX)
			label.Size = UDim2.fromScale(spark.Length * math.exp(-flight * 4) / BOX, spark.Width * left / BOX)
			label.Rotation = math.deg(math.atan2(spark.VelocityY, spark.VelocityX))
			label.ImageTransparency = 1 - left
		end
	end
	mark.EdgeGradient.Rotation = angle - 90
	mark.Edge.BackgroundTransparency = 1 - EDGE_STRENGTH * math.min(1, size) * math.exp(-since / 0.32) * math.min(1, age / 0.04)
	mark.Holder.Visible, mark.SparkHolder.Visible = true, true
	return true
end

-- ===== Mencari penembak =====
type Attack = { Shots: number, Hits: number, ShotAt: number, HitAt: number }
local attacks: { [Instance]: Attack } = {}
local pending: { { Damage: number, At: number } } = {}
local toughness: number? = nil
local hurtBody: Instance? = nil

local function watchAttacks(now: number)
	for _, character in CollectionService:GetTagged(TAG) do
		local root = character:FindFirstChild("HumanoidRootPart")
		if not root or character == player.Character or (player.Team and Combat.TeamOf(character) == player.Team.Name) then
			continue -- rekan setim tidak bisa melukai
		end
		local shots, hits = root:GetAttribute("ShotCount") or 0, root:GetAttribute("MeleeCount") or 0
		local attack = attacks[character]
		if not attack then
			attacks[character] = { Shots = shots, Hits = hits, ShotAt = -math.huge, HitAt = -math.huge }
			continue
		end
		if shots ~= attack.Shots then
			attack.ShotAt = if shots > attack.Shots then now else attack.ShotAt
			attack.Shots = shots
		end
		if hits ~= attack.Hits then
			attack.HitAt = if hits > attack.Hits then now else attack.HitAt
			attack.Hits = hits
		end
	end
end
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(character)
	attacks[character] = nil
end)

local function findAttacker(body: Vector3, now: number): (Instance?, Vector3?)
	local best, from, nearest = nil, nil, math.huge
	for character, attack in attacks do
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			continue
		end
		local distance = math.huge
		if now - attack.ShotAt < SHOT_WINDOW then
			local start, finish = root.Position, root:GetAttribute("ShotAt") :: Vector3
			local line = finish - start
			local along = if line.Magnitude > 0.1 then math.clamp((body - start):Dot(line) / line:Dot(line), 0, 1) else 0
			local gap = (body - start - line * along).Magnitude
			distance = if gap <= SHOT_DISTANCE then gap else distance
		elseif now - attack.HitAt < SHOT_WINDOW + 0.3 then -- luka tebasan datang setelah ayunannya mulai
			local gap = (body - root.Position).Magnitude
			distance = if gap <= MELEE_DISTANCE then gap else distance
		end
		if distance < nearest then
			best, from, nearest = character, root.Position, distance
		end
	end
	return best, from
end

local function clear()
	for index = #marks, 1, -1 do
		remove(index)
	end
	table.clear(pending)
	toughness = nil
end

RunService:BindToRenderStep("HitDirection", Enum.RenderPriority.Camera.Value + 3, function()
	local now = clock()
	watchAttacks(now)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local health = root and root:GetAttribute("Health") or 0
	local active = root ~= nil and health > 0 and workspace:GetAttribute("RoundState") ~= nil
	markGui.Enabled = active and not player:GetAttribute("MenuOpen")
	edgeGui.Enabled = markGui.Enabled
	if not active or not root or root ~= hurtBody then
		hurtBody = root
		clear()
		if not active or not root then
			return
		end
	end

	local total = health + (root:GetAttribute("Vest") or 0)
	if toughness and total < toughness then
		table.insert(pending, { Damage = toughness - total, At = now })
	end
	toughness = total
	for index = #pending, 1, -1 do
		local wound = pending[index]
		local attacker, source = findAttacker(root.Position, now)
		if source then
			show(source, attacker, wound.Damage)
			table.remove(pending, index)
		elseif now - wound.At > SEARCH_TIME then
			table.remove(pending, index) -- asalnya tidak diketahui: lebih baik tidak menunjuk ke mana pun
		end
	end

	for index = #marks, 1, -1 do
		if not updateMark(marks[index], now) then
			remove(index)
		end
	end

	local glow = if health <= LOW_HEALTH then 0.3 + 0.14 * math.sin(now * 5.5) else 0
	lowSides.BackgroundTransparency, lowEnds.BackgroundTransparency = 1 - glow, 1 - glow

	local shaken = now - rollAt
	if shaken < 0.4 then
		workspace.CurrentCamera.CFrame *= CFrame.Angles(0, 0, math.rad(ROLL * rollSide * math.exp(-shaken * 10) * math.cos(shaken * 26)))
	end
end)

task.spawn(function()
	local first, second = makeImage(SWEEP_IMAGE, markGui), makeImage(FADE_IMAGE, markGui)
	first.Size, second.Size = UDim2.new(), UDim2.new()
	ContentProvider:PreloadAsync({ first, second }) -- supaya tanda pertama tidak kosong
end)
