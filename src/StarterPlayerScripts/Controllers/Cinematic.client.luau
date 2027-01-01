--!strict
-- Kamera cinematic: perkenalan Team A lalu Team B sebelum ronde 1, dan tim pemenang yang berjejer setelah match (draw: tim sendiri).
-- Selama berjalan (juga selama ban map) attribute "Cinematic" di Player menyala: kamera bahu, HUD, dan minimap mengalah.
-- Letak orangnya diatur server (Services/Round); di sini hanya kamera dan tulisannya.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Fighters = require(ReplicatedStorage.Fighters)
local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local Maps = require(ReplicatedStorage.Config.Maps)
local RankLogo = require(ReplicatedStorage:WaitForChild("RankLogo"))
local Rules = require(ReplicatedStorage.Config.Rules)

local COLORS, HEAVY, BOLD = Interface.Colors, Interface.Heavy, Interface.Bold
local CENTER = Enum.TextXAlignment.Center
local FLAT = Vector3.new(1, 0, 1)

-- Perkenalan: kamera mengitari tim dari depan
local INTRO_VIEW, INTRO_DISTANCE, INTRO_HEIGHT = 40, 34, 7
local INTRO_SWEEP = 16 -- derajat yang dilewati kamera selama satu tim
local INTRO_ANGLES = { 12, -12, 32, -32, 52, -52 } -- derajat dari depan tim; dipilih yang paling lapang
-- Podium: jaraknya dihitung supaya kartu tiap pemain pas di bawah badannya, di layar lebar maupun sempit
local PODIUM_VIEW, PODIUM_HEIGHT, PODIUM_AIM = 32, 3.6, 3.5
local PUSH_TIME, PUSH = 6, 0.12 -- detik kamera mendekat, dan bagian jaraknya
local READY_TIMEOUT = 3 -- detik layar hitam paling lama menunggu badan muncul
local FADE = 0.5

local CARD_WIDTH, CARD_STEP = 350, 374
local BAR = 0.085 -- bagian tinggi layar untuk pita hitam atas dan bawah

local player = Players.LocalPlayer

local function read(name: string): any
	return workspace:GetAttribute(name)
end

-- ===== Tampilan =====
local gui = Instance.new("ScreenGui")
gui.Name = "Cinematic"
gui.ResetOnSpawn = false
gui.DisplayOrder = 3 -- di bawah layar hadiah
gui.ScreenInsets = Enum.ScreenInsets.None
gui.Enabled = false

local function black(name: string, position: UDim2, size: UDim2): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = Color3.new()
	frame.Position, frame.Size = position, size
	frame.Parent = gui
	return frame
end
local bars = { black("Top", UDim2.new(), UDim2.fromScale(1, BAR)), black("Bottom", UDim2.fromScale(0, 1 - BAR), UDim2.fromScale(1, BAR)) }
local cover = black("Cover", UDim2.new(), UDim2.fromScale(1, 1))
cover.ZIndex = 5

local heading = Instance.new("Frame")
heading.Name = "Heading"
heading.AnchorPoint = Vector2.new(0.5, 0)
heading.Position = UDim2.fromScale(0.5, BAR + 0.015)
heading.Size = UDim2.fromOffset(1400, 140)
heading.BackgroundTransparency = 1
heading.Parent = gui
Interface.Fit(heading, 1920, 1080, 0.3)
local small = Interface.Label("Small", "", 0, 0, 1400, 34, BOLD, COLORS.Bone, CENTER, heading)
local big = Interface.Label("Big", "", 0, 34, 1400, 100, HEAVY, COLORS.Bone, CENTER, heading)
small.TextStrokeTransparency, big.TextStrokeTransparency = 0.6, 0.6
local bigZoom = Instance.new("UIScale")
bigZoom.Parent = big

type Card = {
	Frame: Frame, Name: TextLabel, Own: Frame, Other: Frame, Stats: Frame, KDA: TextLabel, Damage: TextLabel, MVP: Frame,
	Rank: Frame, SetRank: (number?) -> (),
}
local cards: { Card } = {}
for index = 1, Rules.TeamSize do
	local frame = Instance.new("Frame")
	frame.Name = "Card"
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Size = UDim2.fromOffset(CARD_WIDTH, 190)
	frame.BackgroundTransparency = 1
	frame.Parent = gui
	Interface.Fit(frame, 1920, 1080, 0.3)
	local mvp = Interface.Plate("Frame", "MVP", 128, 0, 120, 38, COLORS.Amber, 0, frame)
	Interface.Label("Title", "MVP", 0, 6, 120, 26, HEAVY, COLORS.Ink, CENTER, mvp)
	local own = Interface.Plate("Frame", "Own", 22, 42, CARD_WIDTH - 22, 48, COLORS.Amber, 0, frame)
	local other = Interface.Plate("Frame", "Other", 22, 42, CARD_WIDTH - 22, 48, COLORS.Ink, 0.1, frame)
	local name = Interface.Label("Name", "", 44, 51, CARD_WIDTH - 66, 30, HEAVY, COLORS.Bone, CENTER, frame)
	name.TextTruncate, name.ZIndex = Enum.TextTruncate.AtEnd, 2
	local stats = Interface.Plate("Frame", "Stats", 0, 92, CARD_WIDTH - 2, 88, COLORS.Ink, 0.1, frame)
	Interface.Label("Title", "K / D / A", 20, 12, 180, 18, BOLD, COLORS.Bone, CENTER, stats)
	Interface.Label("Title", "DAMAGE", 196, 12, 130, 18, BOLD, COLORS.Bone, CENTER, stats)
	local rank, setRank = RankLogo.New(0, 14, 84, frame, true)
	cards[index] = {
		Frame = frame, Name = name, Own = own, Other = other, Stats = stats, MVP = mvp, Rank = rank, SetRank = setRank,
		KDA = Interface.Label("KDA", "", 14, 36, 180, 36, HEAVY, COLORS.Bone, CENTER, stats),
		Damage = Interface.Label("Damage", "", 190, 36, 130, 36, HEAVY, COLORS.Amber, CENTER, stats),
	}
end
gui.Parent = player:WaitForChild("PlayerGui")

-- ===== Data =====
local function teamOf(side: string): { Fighters.Fighter }
	local list: { Fighters.Fighter } = {}
	for _, fighter in Fighters.All() do
		if fighter.Team == "Team " .. side then
			table.insert(list, fighter)
		end
	end
	table.sort(list, function(a, b)
		return a.Id > b.Id -- pemain dulu, lalu bot
	end)
	return list
end

-- Tim yang tampil di podium, dan tempatnya. Saat draw tiap pemain melihat timnya sendiri
local function podiumSide(winner: string?): string
	return if winner ~= "Draw" and winner then winner elseif player.Team and player.Team.Name == "Team B" then "B" else "A"
end

local function podiumPlace(winner: string?): CFrame?
	for _, map in Maps do
		if map.Name == read("MapTerpilih") then
			return if winner == "Draw" and podiumSide(winner) == "B" then map.DrawPodium else map.Podium
		end
	end
	return nil
end

local function stat(id: number, name: string): number
	local entry = ReplicatedStorage.MatchStats:FindFirstChild(tostring(id))
	return entry and math.floor(entry:GetAttribute(name) or 0) or 0
end

-- ===== Sorotan kamera =====
-- Order = letak tiap orang di layar perkenalan dari kiri ke kanan, per Id
type Shot = { Name: string, Side: string, At: number, ReadyAt: number?, Center: Vector3, Look: Vector3, Distance: number, Order: { [number]: number } }
local shot: Shot? = nil

local function startShot(name: string, side: string)
	local ours = player.Team ~= nil and player.Team.Name == "Team " .. side
	if name == "Podium" then
		local other = if side == "A" then "B" else "A"
		local draw = read("MatchWinner") == "Draw"
		small.Text = `{if draw then "YOUR TEAM" else `TEAM {side} WINS`}  {read("Score" .. side)} - {read("Score" .. other)}`
		big.Text = if draw then "DRAW" elseif ours then "VICTORY" else "DEFEAT"
		big.TextColor3 = if draw then COLORS.Bone elseif ours then COLORS.Amber else COLORS.Enemy
	else
		small.Text = if ours then "YOUR TEAM" else "ENEMY TEAM"
		big.Text = "TEAM " .. side
		big.TextColor3 = if ours then COLORS.Ally else COLORS.Enemy
	end
	shot = { Name = name, Side = side, At = os.clock(), ReadyAt = nil, Center = Vector3.zero, Look = Vector3.zAxis, Distance = 0, Order = {} }
end

-- Tengah tim dan arah kamera yang tidak tertutup bangunan
local function frameTeam(current: Shot, list: { Fighters.Fighter })
	local center, look, count = Vector3.zero, Vector3.zero, 0
	for _, fighter in list do
		local root = Fighters.LivingRoot(fighter)
		if root then
			center += root.Position
			look += root.CFrame.LookVector * FLAT
			count += 1
		end
	end
	if count == 0 then
		return
	end
	center /= count
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace:FindFirstChild("KotaV5") :: any }
	params.RespectCanCollide = true
	current.Center = center
	for _, angle in INTRO_ANGLES do
		local direction = CFrame.Angles(0, math.rad(angle), 0) * look.Unit
		local offset = direction * INTRO_DISTANCE + Vector3.yAxis * INTRO_HEIGHT
		local hit = workspace:Spherecast(center + Vector3.yAxis * 2, 1, offset, params)
		local distance = if hit then hit.Distance else INTRO_DISTANCE
		if distance > current.Distance + 1 then
			current.Look, current.Distance = direction, distance
		end
	end
end

-- Kartu perkenalan mengikuti urutan badan di layar, dilihat dari tengah gerakan kamera. Ditentukan sekali supaya kartu tidak bertukar
local function orderTeam(current: Shot, list: { Fighters.Fighter })
	local view = CFrame.lookAt(current.Center + current.Look * current.Distance + Vector3.yAxis * INTRO_HEIGHT, current.Center)
	for _, fighter in list do
		local root = Fighters.LivingRoot(fighter)
		if root then
			local seen = view:PointToObjectSpace(root.Position)
			current.Order[fighter.Id] = seen.X / math.max(-seen.Z, 1)
		end
	end
end

local function fitScale(): number
	local viewport = (workspace.CurrentCamera :: Camera).ViewportSize
	return math.clamp(math.min(viewport.X / 1920, viewport.Y / 1080), 0.3, 2)
end

local function fillCard(card: Card, fighter: Fighters.Fighter, podium: boolean)
	local own = fighter.Id == player.UserId
	card.Own.Visible, card.Other.Visible = own, not own
	card.Name.Text = string.upper(fighter.Name)
	card.Name.TextColor3 = if own then COLORS.Ink else COLORS.Bone
	card.Stats.Visible = podium
	card.MVP.Visible = podium and fighter.Id == read("MatchMVP")
	local ranked = read("Ranked") == true and fighter.Player ~= nil
	card.Rank.Visible = ranked
	card.Name.Position = UDim2.fromOffset(if ranked then 84 else 44, 51)
	card.Name.Size = UDim2.fromOffset(CARD_WIDTH - (if ranked then 106 else 66), 30)
	if ranked and fighter.Player then
		card.SetRank(fighter.Player:GetAttribute("Rank"))
	end
	if podium then
		card.KDA.Text = `{stat(fighter.Id, "Kills")} / {stat(fighter.Id, "Deaths")} / {stat(fighter.Id, "Assists")}`
		card.Damage.Text = tostring(stat(fighter.Id, "Damage"))
	end
end

local function aimIntro(current: Shot, camera: Camera)
	local progress = (os.clock() - current.At) / (Rules.Duration.Intro / 2)
	local turn = math.rad((progress - 0.5) * INTRO_SWEEP) * (if current.Side == "A" then 1 else -1)
	local direction = CFrame.Angles(0, turn, 0) * current.Look
	local from = current.Center + direction * current.Distance + Vector3.yAxis * (INTRO_HEIGHT - progress * 2)
	camera.CFrame = CFrame.lookAt(from, current.Center - Vector3.yAxis)
	camera.FieldOfView = INTRO_VIEW
end

local function aimPodium(current: Shot, camera: Camera, place: CFrame)
	local studsPerPixel = Rules.Podium.Spacing / (CARD_STEP * fitScale())
	local distance = camera.ViewportSize.Y * studsPerPixel / (2 * math.tan(math.rad(PODIUM_VIEW / 2)))
	local progress = math.clamp((os.clock() - (current.ReadyAt or os.clock())) / PUSH_TIME, 0, 1)
	distance *= 1 + PUSH * (1 - progress) ^ 2
	camera.CFrame = CFrame.lookAt((place * CFrame.new(0, PODIUM_HEIGHT, -distance)).Position, place.Position + Vector3.yAxis * PODIUM_AIM)
	camera.FieldOfView = PODIUM_VIEW
end

local function isOn(state: string?, winner: string?): boolean
	if state == nil or state == "Waiting" then
		return read("MapTerpilih") == nil
	elseif state == "MatchEnd" then
		return winner ~= nil and podiumPlace(winner) ~= nil
	end
	return state == "MapBan" or state == "Loading" or state == "Intro" or state == "Podium"
end

RunService:BindToRenderStep("Cinematic", Enum.RenderPriority.Camera.Value + 2, function()
	local state, winner = read("RoundState"), read("MatchWinner")
	local on = isOn(state, winner)
	if on ~= (player:GetAttribute("Cinematic") == true) then
		player:SetAttribute("Cinematic", on)
		GuiService.TouchControlsEnabled = not on
	end
	if on then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = (state ~= "Intro" and state ~= "Podium") or player:GetAttribute("MenuOpen") == true
	end

	local place = podiumPlace(winner)
	local podium = on and place ~= nil and winner ~= nil and (state == "Podium" or state == "MatchEnd")
	gui.Enabled = podium or state == "Intro"
	if not gui.Enabled then
		shot = nil
		return
	end
	local left = (read("StateEndsAt") or 0) - workspace:GetServerTimeNow()
	local side = if podium then podiumSide(winner) elseif left > Rules.Duration.Intro / 2 then "A" else "B"
	local name = if podium then "Podium" else "Intro"
	if not shot or shot.Name ~= name or shot.Side ~= side then
		startShot(name, side)
	end
	local current = shot :: Shot
	local list = teamOf(side)

	-- Layar hitam sampai semua badan di tempatnya
	if not current.ReadyAt then
		local ready = #list > 0
		for _, fighter in list do
			local root = Fighters.LivingRoot(fighter)
			ready = ready and root ~= nil and (not podium or (root.Position - (place :: CFrame).Position).Magnitude < 40)
		end
		if ready or os.clock() - current.At > READY_TIMEOUT then
			current.ReadyAt = os.clock()
			bigZoom.Scale = 1.4
			TweenService:Create(bigZoom, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			if not podium then
				frameTeam(current, list)
				orderTeam(current, list)
			end
		end
	end
	if not podium then
		table.sort(list, function(a, b)
			local first, second = current.Order[a.Id] or math.huge, current.Order[b.Id] or math.huge -- tanpa badan: paling kanan
			return if first ~= second then first < second else a.Id > b.Id
		end)
	end
	cover.BackgroundTransparency = if current.ReadyAt then math.clamp((os.clock() - current.ReadyAt) / FADE, 0, 1) else 0

	local camera = workspace.CurrentCamera :: Camera
	camera.CameraType = Enum.CameraType.Scriptable
	if podium then
		aimPodium(current, camera, place :: CFrame)
	elseif current.Distance > 0 then
		aimIntro(current, camera)
	end

	-- Di layar hadiah hanya podiumnya yang tetap tampil
	local titles = state ~= "MatchEnd"
	heading.Visible, bars[1].Visible, bars[2].Visible = titles, titles, titles
	local scale = fitScale()
	for index, card in cards do
		local fighter = list[index]
		local root = if fighter and podium then Fighters.LivingRoot(fighter) else nil
		card.Frame.Visible = titles and fighter ~= nil and (root ~= nil or not podium)
		if not card.Frame.Visible then
			continue
		end
		fillCard(card, fighter, podium)
		if root then
			local feet = camera:WorldToViewportPoint(root.Position - Vector3.yAxis * 3.2)
			card.Frame.Position = UDim2.fromOffset(feet.X, feet.Y - 30 * scale)
		else
			card.Frame.Position = UDim2.new(0.5, (index - (math.min(#list, #cards) + 1) / 2) * CARD_STEP * scale, 1 - BAR, -110 * scale)
		end
	end
end)
