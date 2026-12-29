--!strict
-- CATATAN (heal dan vest, 2026-12-30): gerakan tangan saat heal dan memakai vest, untuk semua pemain dan bot. Hanya tampilan di
-- client; mulai, batal, dan selesainya diputuskan Simulation.Combat lewat attribute Item dan ItemEndsAt di HumanoidRootPart.
-- Heal: tangan kanan membalut lengan kiri. Vest: rompi diangkat lewat kepala, tali kiri dan kanan ditarik, lalu ditepuk.
-- Isi script ini sama di Test Ingame dan Test Fire. Di mobil tidak tampil, karena lengan diatur Controllers.Seated.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Combat = require(ReplicatedStorage.Simulation.Combat)
local Rules = require(ReplicatedStorage.Config.Rules)

local BLEND_IN, BLEND_OUT = 6, 9 -- laju lengan masuk ke dan keluar dari gerakan, per detik
local WRAPS = 5 -- putaran perban
local WRAP_RADIUS = 0.62 -- studs tangan kanan dari tengah lengan kiri
local WRAP_FROM, WRAP_TO = 0.17, 0.86 -- bagian waktu heal untuk membalut
local LINGER = 1.4 -- detik perban dan rompi tetap terlihat setelah selesai
local FADE = 0.35
local ARM = { "UpperArm", "LowerArm", "Hand" }

local CLOTH = Color3.fromRGB(236, 232, 220)
local CLOTH_DARK = Color3.fromRGB(205, 200, 186)
local RED = Color3.fromRGB(196, 44, 38)
local OLIVE, OLIVE_DARK, STRAP = Color3.fromRGB(74, 78, 58), Color3.fromRGB(56, 60, 45), Color3.fromRGB(34, 36, 30)

type Prop = { Part: BasePart, Offset: CFrame, Shown: number } -- Shown = transparansi 0 sampai 1
type Side = { IK: IKControl, Target: Attachment, Pole: Attachment, Limits: { BallSocketConstraint }, Weight: number }
type Use = {
	Kind: string,
	Duration: number,
	Left: Side,
	Right: Side,
	Roll: { Prop },
	Strip: BasePart?,
	Rings: { Prop },
	Vest: { Prop },
	Sides: { Prop },
	Progress: number,
	EndedAt: number?,
	Done: boolean,
}
local uses: { [Instance]: Use } = {}

local folder = Instance.new("Folder")
folder.Name = "ItemUse"
folder.Parent = workspace

local function ease(value: number): number
	local t = math.clamp(value, 0, 1)
	return t * t * (3 - 2 * t)
end

local function between(value: number, from: number, to: number): number
	return math.clamp((value - from) / (to - from), 0, 1)
end

local function piece(size: Vector3, offset: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType?): Prop
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Massless = true
	part.CastShadow = false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.Color = color
	part.Material = material
	part.Transparency = 1
	part.Parent = folder
	return { Part = part, Offset = offset, Shown = 1 }
end

local function place(list: { Prop }, at: CFrame, hidden: number)
	for _, prop in list do
		local transparency = math.max(hidden, prop.Shown)
		if prop.Part.Transparency ~= transparency then
			prop.Part.Transparency = transparency
		end
		if transparency < 1 then
			prop.Part.CFrame = at * prop.Offset
		end
	end
end

local function show(list: { Prop }, transparency: number)
	for _, prop in list do
		prop.Shown = transparency
	end
end

local function newSide(character: Instance, humanoid: Humanoid, torso: BasePart, name: string, pole: Vector3): Side?
	local upper, hand = character:FindFirstChild(name .. "UpperArm"), character:FindFirstChild(name .. "Hand")
	if not (upper and hand) then
		return nil
	end
	local target, elbow = Instance.new("Attachment"), Instance.new("Attachment")
	target.Name, elbow.Name = "ItemTarget" .. name, "ItemElbow" .. name
	elbow.Position = pole
	target.Parent, elbow.Parent = torso, torso
	local ik = Instance.new("IKControl")
	ik.Name = "ItemIK" .. name
	ik.Type = Enum.IKControlType.Position
	ik.ChainRoot = upper
	ik.EndEffector = hand
	ik.Target = target
	ik.Pole = elbow
	ik.SmoothTime = 0
	ik.Weight = 0
	ik.Priority = 5
	ik.Parent = humanoid
	local limits: { BallSocketConstraint } = {}
	for _, limb in ARM do
		local part = character:FindFirstChild(name .. limb)
		local limit = part and part:FindFirstChildOfClass("BallSocketConstraint")
		if limit then
			table.insert(limits, limit)
		end
	end
	return { IK = ik, Target = target, Pole = elbow, Limits = limits, Weight = 0 }
end

local function freeSide(side: Side)
	for _, limit in side.Limits do
		limit.LimitsEnabled = true
	end
	side.IK:Destroy()
	side.Target:Destroy()
	side.Pole:Destroy()
end

local function stop(character: Instance)
	local use = uses[character]
	if not use then
		return
	end
	uses[character] = nil
	freeSide(use.Left)
	freeSide(use.Right)
	for _, list in { use.Roll, use.Rings, use.Vest, use.Sides } do
		for _, prop in list do
			prop.Part:Destroy()
		end
	end
	if use.Strip then
		use.Strip:Destroy()
	end
end

local function start(character: Instance, humanoid: Humanoid, torso: BasePart, kind: string)
	stop(character)
	local left = newSide(character, humanoid, torso, "Left", if kind == "Heal" then Vector3.new(-2.4, -1.2, 0.2) else Vector3.new(-2.6, -0.4, 0.4))
	local right = newSide(character, humanoid, torso, "Right", if kind == "Heal" then Vector3.new(2.4, -1.4, 0) else Vector3.new(2.6, -0.4, 0.4))
	if not (left and right) then
		return
	end
	local use: Use = {
		Kind = kind, Duration = Rules.Items[kind].UseTime, Left = left, Right = right,
		Roll = {}, Strip = nil, Rings = {}, Vest = {}, Sides = {}, Progress = 0, EndedAt = nil, Done = false,
	}
	local fabric = Enum.Material.Fabric
	if kind == "Heal" then
		local arm = character:FindFirstChild("LeftLowerArm") :: BasePart?
		local width = if arm then math.max(arm.Size.X, arm.Size.Z) + 0.1 else 0.76
		local turn = CFrame.Angles(0, 0, math.rad(90)) -- silinder Roblox memanjang di sumbu X
		use.Roll = {
			piece(Vector3.new(0.3, 0.44, 0.44), CFrame.new(0, -0.42, 0), CLOTH, fabric, Enum.PartType.Cylinder),
			piece(Vector3.new(0.32, 0.16, 0.16), CFrame.new(0, -0.42, 0), CLOTH_DARK, fabric, Enum.PartType.Cylinder),
		}
		for index = 1, WRAPS do
			local y = -0.34 + (index - 1) * 0.15
			table.insert(use.Rings, piece(Vector3.new(0.17, width + index % 2 * 0.03, width + index % 2 * 0.03), CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad(if index % 2 == 0 then 5 else -5)) * turn, if index % 2 == 0 then CLOTH_DARK else CLOTH, fabric, Enum.PartType.Cylinder))
		end
		use.Strip = piece(Vector3.new(0.16, 0.02, 0.5), CFrame.identity, CLOTH, fabric).Part
	else
		local w, h, d = torso.Size.X, torso.Size.Y, torso.Size.Z
		local front, back = -(d / 2 + 0.06), d / 2 + 0.06
		local smooth = Enum.Material.SmoothPlastic
		local function add(list: { Prop }, x: number, y: number, z: number, sx: number, sy: number, sz: number, color: Color3, tilt: number?)
			table.insert(list, piece(Vector3.new(sx, sy, sz), CFrame.new(x, y, z) * CFrame.Angles(math.rad(tilt or 0), 0, 0), color, smooth))
		end
		for _, z in { front, back } do -- pelat depan dan belakang: dua lapis, sudut atasnya lebih sempit
			local out = math.sign(z)
			add(use.Vest, 0, -0.12 * h, z, w * 0.84, h * 0.6, 0.2, OLIVE)
			add(use.Vest, 0, 0.02 * h, z, w * 0.7, h * 0.56, 0.19, OLIVE)
			add(use.Vest, 0, 0.04 * h, z + out * 0.09, w * 0.6, h * 0.44, 0.08, OLIVE_DARK)
			for row = 0, 2 do -- anyaman
				add(use.Vest, 0, (0.19 - row * 0.085) * h, z + out * 0.135, w * 0.58, h * 0.035, 0.03, STRAP)
			end
		end
		for index = -1, 1 do -- kantong magazin
			local x = index * w * 0.245
			add(use.Vest, x, -0.25 * h, front - 0.17, w * 0.22, h * 0.27, 0.2, OLIVE_DARK)
			add(use.Vest, x, -0.15 * h, front - 0.19, w * 0.23, h * 0.1, 0.2, OLIVE)
			add(use.Vest, x, -0.2 * h, front - 0.295, w * 0.07, h * 0.05, 0.03, STRAP)
		end
		add(use.Vest, 0, 0.235 * h, front - 0.12, w * 0.2, h * 0.05, 0.04, RED) -- tanda medis kecil di dada
		for _, side in { -1, 1 } do
			local x = side * w * 0.27
			add(use.Vest, x, h * 0.38, front + 0.05, w * 0.15, h * 0.3, 0.13, OLIVE_DARK, 14)
			add(use.Vest, x, h * 0.38, back - 0.05, w * 0.15, h * 0.3, 0.13, OLIVE_DARK, -14)
			add(use.Vest, x, h / 2 + 0.03, 0, w * 0.17, 0.13, d + 0.1, OLIVE)
			add(use.Vest, x, h * 0.4, front - 0.04, w * 0.1, h * 0.05, 0.05, STRAP)
			add(use.Sides, side * (w / 2 - 0.07), -0.25 * h, 0, 0.14, h * 0.24, d + 0.2, OLIVE_DARK)
			add(use.Sides, side * (w / 2 + 0.01), -0.25 * h, 0, 0.05, h * 0.07, d + 0.1, STRAP)
		end
	end
	uses[character] = use
end

-- Letak rompi terhadap UpperTorso, dan letak kedua tangan, menurut bagian waktu yang sudah lewat
local function vestPose(progress: number, size: Vector3): (CFrame, Vector3, Vector3)
	local low = CFrame.new(0, -0.75, -1.25) * CFrame.Angles(math.rad(-25), 0, 0)
	local high = CFrame.new(0, 2.05, -0.55) * CFrame.Angles(math.rad(18), 0, 0)
	local at: CFrame
	if progress < 0.3 then
		local t = ease(between(progress, 0.08, 0.3))
		at = low:Lerp(high, t) + Vector3.new(0, 0, -0.35 * math.sin(math.pi * t))
	else
		at = high:Lerp(CFrame.identity, ease(between(progress, 0.32, 0.5)))
	end
	local grip = size.X / 2 + 0.12
	local left, right = at * Vector3.new(-grip, -0.5, -0.45), at * Vector3.new(grip, -0.5, -0.45)
	local front = -(size.Z / 2 + 0.55)
	-- Tali kiri ditarik tangan kanan, tali kanan ditarik tangan kiri, lalu dua tepukan di dada
	local restLeft, restRight = Vector3.new(-0.95, -0.75, front - 0.1), Vector3.new(0.95, -0.75, front - 0.1)
	local a, b, c = ease(between(progress, 0.5, 0.56)), ease(between(progress, 0.66, 0.72)), ease(between(progress, 0.82, 0.88))
	local pullA = math.max(0, math.sin(between(progress, 0.56, 0.66) * math.pi * 2)) * 0.4
	local pullB = math.max(0, math.sin(between(progress, 0.72, 0.82) * math.pi * 2)) * 0.4
	local strapLeft = Vector3.new(-size.X / 2 - 0.05 + pullA, -0.45, front + 0.05 - pullA * 0.6)
	local strapRight = Vector3.new(size.X / 2 + 0.05 - pullB, -0.45, front + 0.05 - pullB * 0.6)
	local pat = math.abs(math.sin(between(progress, 0.88, 1) * math.pi * 2)) * 0.35
	right = right:Lerp(strapLeft, a):Lerp(restRight, b):Lerp(Vector3.new(0.45, 0.05, front - pat), c)
	left = left:Lerp(restLeft, a):Lerp(strapRight, b):Lerp(Vector3.new(-0.45, 0.05, front - pat), c)
	return at, left, right
end

local lastFrame = os.clock()
-- Tepat sebelum animasi dihitung, sama seperti Controllers.Holster
RunService.PreAnimation:Connect(function()
	local now = os.clock()
	local deltaTime = math.min(now - lastFrame, 0.1)
	lastFrame = now
	for character, use in uses do
		local torso = character:FindFirstChild("UpperTorso") :: BasePart?
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not (torso and humanoid) then
			continue
		end
		local active = use.EndedAt == nil
		-- Tangan kanan menunggu Controllers.Holster selesai menyimpan senjata
		local busy = humanoid:FindFirstChild("HolsterIK") ~= nil
		for _, side in { use.Left, use.Right } do
			local goal = if active and not (busy and side == use.Right) then 1 else 0
			local rate = if goal == 1 then BLEND_IN else BLEND_OUT
			side.Weight = math.clamp(side.Weight + math.clamp(goal - side.Weight, -rate * deltaTime, rate * deltaTime), 0, 1)
			side.IK.Weight = ease(side.Weight)
			for _, limit in side.Limits do
				if side.Weight > 0 then
					limit.LimitsEnabled = false
				elseif not active and not busy and not limit.LimitsEnabled then
					limit.LimitsEnabled = true
				end
			end
		end
		if not active then
			continue
		end
		if use.Kind == "Heal" then
			local arm = character:FindFirstChild("LeftLowerArm") :: BasePart?
			local done = between(use.Progress, WRAP_FROM, WRAP_TO)
			use.Left.Target.Position = Vector3.new(0.05, -0.25 + 0.05 * math.sin(done * WRAPS * 2 * math.pi), -1.35)
			if arm then
				local angle = done * WRAPS * 2 * math.pi
				local pull = ease(between(use.Progress, WRAP_TO, 0.95)) -- ditarik kencang di akhir
				local radius = WRAP_RADIUS + pull * 0.45
				local around = arm.CFrame * Vector3.new(math.cos(angle) * radius, -0.3 + done * 0.55, math.sin(angle) * radius)
				local goal = torso.CFrame:PointToObjectSpace(around)
				local ready = Vector3.new(0.75, -0.55, -1.35)
				use.Right.Target.Position = ready:Lerp(goal, ease(between(use.Progress, 0.08, WRAP_FROM)))
			end
		else
			local _, left, right = vestPose(use.Progress, torso.Size)
			use.Left.Target.Position, use.Right.Target.Position = left, right
		end
	end
end)

-- Paling akhir, setelah Controllers.Body dan Smooth selesai mengatur badan
RunService:BindToRenderStep("ItemUse", Enum.RenderPriority.Last.Value, function()
	local now = os.clock()
	for _, character in CollectionService:GetTagged(Combat.Tag) do
		local root = character:FindFirstChild("HumanoidRootPart")
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local torso = character:FindFirstChild("UpperTorso") :: BasePart?
		local item = root and root:GetAttribute("Item")
		if not (root and humanoid and torso and item) then
			continue
		end
		local alive = (root:GetAttribute("Health") or 0) > 0
		local wanted = if alive and humanoid.SeatPart == nil and Rules.Items[item] then item else ""
		local use = uses[character]
		if wanted ~= "" and (not use or use.Kind ~= wanted or use.EndedAt) then
			start(character, humanoid, torso, wanted)
			use = uses[character]
		end
		if not use then
			continue
		end
		if wanted == "" and not use.EndedAt then
			use.EndedAt = now
			use.Done = alive and humanoid.SeatPart == nil and use.Progress > 0.97 -- selesai, bukan batal
		end
		if not use.EndedAt then
			use.Progress = math.clamp(1 - ((root:GetAttribute("ItemEndsAt") or 0) - time()) / use.Duration, 0, 1)
		end
		local gone = 0 -- 0 = terlihat, 1 = sudah memudar
		if use.EndedAt then
			gone = between(now - use.EndedAt, if use.Done then LINGER else 0, (if use.Done then LINGER else 0) + FADE)
			if gone >= 1 and now - use.EndedAt > 0.4 then
				stop(character)
				continue
			end
		end
		local hidden = math.max(gone, torso.LocalTransparencyModifier)
		if use.Kind == "Heal" then
			local arm, hand = character:FindFirstChild("LeftLowerArm") :: BasePart?, character:FindFirstChild("RightHand") :: BasePart?
			local strip = use.Strip
			if arm and hand and strip then
				local wrapping = not use.EndedAt and use.Right.Weight > 0.5
				show(use.Roll, if wrapping then 0 else 1)
				local done = between(use.Progress, WRAP_FROM, WRAP_TO) * WRAPS
				for index, ring in use.Rings do
					ring.Shown = 1 - between(done, index - 1, index - 0.4)
				end
				place(use.Rings, arm.CFrame, hidden)
				place(use.Roll, hand.CFrame, hidden)
				local from, to = arm.CFrame * Vector3.new(0, -0.34 + math.min(done, WRAPS - 1) * 0.15, 0), hand.CFrame * Vector3.new(0, -0.42, 0)
				local length = (to - from).Magnitude
				local visible = wrapping and done > 0.05 and length > 0.3 and length < 1.8
				strip.Transparency = if visible then hidden else 1
				if visible then
					strip.Size = Vector3.new(0.16, 0.02, length)
					strip.CFrame = CFrame.lookAt((from + to) / 2, to, arm.CFrame.UpVector) * CFrame.Angles(0, 0, math.rad(90))
				end
			end
		else
			local at = vestPose(use.Progress, torso.Size)
			show(use.Vest, 1 - between(use.Left.Weight, 0.3, 0.8))
			if use.EndedAt and use.Done then
				show(use.Vest, 0)
			end
			show(use.Sides, 1 - between(use.Progress, 0.5, 0.58))
			place(use.Vest, torso.CFrame * at, hidden)
			place(use.Sides, torso.CFrame * at, hidden)
		end
	end
	for character in uses do
		if not character:IsDescendantOf(workspace) then
			stop(character)
		end
	end
end)
