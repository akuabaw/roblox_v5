--!strict
-- Efek senjata semua pemain: jejak peluru dari Muzzle dan gerakan reload. Hanya membaca attribute simulasi.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Animations = require(ReplicatedStorage.Config.Animations)
local Combat = require(ReplicatedStorage.Simulation.Combat)
local TAG = Combat.Tag
local Weapons = require(ReplicatedStorage.Config.Weapons)

local KICK_TIME = 0.1 -- detik senjata kembali setelah tersentak
local KICK_BACK = 0.04 -- studs senjata mundur di dalam genggaman; sisanya dari hentakan lengan (Combat.PoseKick)
local KICK_ANGLE = math.rad(0.7) -- moncong naik tiap peluru
local FLASH_TIME = 0.04
local LEFT_HAND_TIME = 0.25 -- detik tangan kiri meraih senjata yang baru dikeluarkan

local shownShots: { [Instance]: number } = {}
local lastShotAt: { [Instance]: number } = {}
local kicks: { [Weld]: number } = {} -- sambungan senjata ke tangan -> waktu peluru terakhir

local function showTracer(from: Vector3, to: Vector3)
	local tracer = Instance.new("Part")
	tracer.Anchored = true
	tracer.CanCollide = false
	tracer.CanQuery = false
	tracer.CanTouch = false
	tracer.CastShadow = false
	tracer.Material = Enum.Material.Neon
	tracer.Color = Color3.fromRGB(255, 220, 120)
	tracer.Size = Vector3.new(0.08, 0.08, (to - from).Magnitude)
	tracer.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -tracer.Size.Z / 2)
	tracer.Parent = workspace
	Debris:AddItem(tracer, 0.05)
end

local function showFlash(muzzle: Attachment)
	local flash = Instance.new("Part")
	flash.Anchored = true
	flash.CanCollide = false
	flash.CanQuery = false
	flash.CanTouch = false
	flash.CastShadow = false
	flash.Material = Enum.Material.Neon
	flash.Color = Color3.fromRGB(255, 210, 90)
	flash.Size = Vector3.one * 0.35
	flash.CFrame = muzzle.WorldCFrame * CFrame.Angles(0, 0, math.random() * math.pi)
	local light = Instance.new("PointLight")
	light.Color = flash.Color
	light.Range = 12
	light.Brightness = 3
	light.Parent = flash
	flash.Parent = workspace
	Debris:AddItem(flash, FLASH_TIME)
end

-- Senjata mundur dan moncongnya naik, lalu kembali. Hanya tampilan; arah peluru tidak berubah.
RunService.RenderStepped:Connect(function()
	for weld, shotAt in kicks do
		local grip = weld.Part0 and weld.Part0:FindFirstChild("RightGripAttachment") :: Attachment?
		local left = math.clamp(1 - (os.clock() - shotAt) / KICK_TIME, 0, 1)
		if grip then
			weld.C0 = grip.CFrame * CFrame.new(0, 0, KICK_BACK * left * left) * CFrame.Angles(KICK_ANGLE * left * left, 0, 0)
		end
		if left == 0 or not grip then
			kicks[weld] = nil
		end
	end
end)

RunService.RenderStepped:Connect(function()
	for _, model in CollectionService:GetTagged(TAG) do
		local root = model:FindFirstChild("HumanoidRootPart")
		local count = root and root:GetAttribute("ShotCount")
		if not (root and count) then
			continue
		end
		local shown = shownShots[model]
		if shown == nil then
			shownShots[model] = count
		elseif count > shown then -- setelah rollback count bisa turun sebentar; jangan gambar ulang
			shownShots[model] = count
			lastShotAt[model] = os.clock()
			local weapons = model:FindFirstChild("Weapons")
			local body = weapons and weapons:FindFirstChild(root:GetAttribute(root:GetAttribute("Slot")))
			local muzzle = body and body:FindFirstChild("Muzzle", true) :: Attachment?
			if muzzle then
				showTracer(muzzle.WorldPosition, root:GetAttribute("ShotAt"))
				showFlash(muzzle)
			end
			local base = body and body:FindFirstChild("Root")
			local weld = base and base:FindFirstChildOfClass("Weld")
			if weld then
				kicks[weld] = os.clock()
			end
		end
	end
end)

-- Tangan kiri lepas saat lari satu tangan, dan pose bidik pemain lain mengikuti attribute karena TimePosition belum tentu direplikasi.
-- AimPitch datang bertahap per derajat, jadi dihaluskan.
local shownPitch: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
RunService.RenderStepped:Connect(function(deltaTime)
	for _, model in CollectionService:GetTagged(TAG) do
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local handIK = humanoid and humanoid:FindFirstChild("LeftHandIK") :: IKControl?
		if not (humanoid and handIK) then
			continue
		end
		handIK.Enabled = handIK.Target ~= nil and not humanoid:GetAttribute("OneHanded")
		handIK.Weight = if handIK.Enabled then math.min(1, handIK.Weight + deltaTime / LEFT_HAND_TIME) else 0
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if animator and model ~= Players.LocalPlayer.Character then
			local target = humanoid:GetAttribute("AimPitch") or 0
			local pitch = shownPitch[model] or target
			pitch += (target - pitch) * (1 - math.exp(-20 * deltaTime))
			shownPitch[model] = pitch
			for _, name in { "PrimaryAim", "PrimaryAimStand", "SecondaryAim", "SecondaryAimStand" } do
				Combat.PoseAim(animator, name, pitch)
			end
			local root = model:FindFirstChild("HumanoidRootPart")
			local slot = root and root:GetAttribute("Slot") or ""
			local gun = slot ~= "" and Weapons[root:GetAttribute(slot)]
			local since = os.clock() - (lastShotAt[model] or 0)
			if gun and since < 0.4 then
				local stand = animator:GetTrackByAnimationId(Animations[slot .. "AimStand"])
				local hold = slot .. (if stand and stand.IsPlaying then "AimStand" else "Aim")
				Combat.PoseKick(animator, hold, pitch, since, gun.Handling.RecoilVertical)
			end
		end
	end
end)

----------------------------------------------------------------------
-- Reload: senjata diangkat dan dimiringkan, tangan kiri memegang lalu mencabut magazin dan membuangnya,
-- mengambil yang baru dari pinggang, lalu memasangnya. Semua hanya tampilan di client.
-- Magazin yang bergerak adalah salinan; menggeser MagazineJoint asli bentrok dengan rollback Server Authority.
----------------------------------------------------------------------

-- Posisi grip senjata terhadap UpperTorso selama reload: laras naik, magazin menghadap ke kiri
local function gunPose(x: number, y: number, z: number, pitch: number, yaw: number, roll: number): CFrame
	return CFrame.new(x, y, z) * CFrame.fromOrientation(math.rad(pitch), math.rad(yaw), math.rad(roll))
end
-- Hand: geseran target tangan kiri dari magazin, hasil ukur supaya telapak di sisi kirinya
type Pose = { Gun: CFrame, Hand: Vector3 }
local DEFAULT_POSE: Pose = { Gun = gunPose(0.25, 0.15, -0.8, 15, 40, -35), Hand = Vector3.new(-0.1, 0.15, -0.25) }
local PISTOL_POSE: Pose = { Gun = gunPose(0.25, 0.6, -1, 20, 25, -25), Hand = Vector3.new(-0.1, -0.1, 0) }
local POSES: { [string]: Pose } = {
	-- Bullpup: magazin di belakang grip, jadi laras diangkat tinggi
	Bastion = { Gun = gunPose(-0.05, 0.35, -1.35, 45, 35, -45), Hand = Vector3.new(-0.45, 0, -0.25) },
	-- Pistol: magazin di dalam grip, jadi cukup dimiringkan di depan dada
	Viper = PISTOL_POSE,
	Talon = PISTOL_POSE,
	Raptor = PISTOL_POSE,
	Cobra = PISTOL_POSE,
}

local HIP = CFrame.new(-0.6, 0, -0.2) -- dari LowerTorso
local PULL = CFrame.new(0, -0.55, 0) -- jarak magazin dicabut sebelum dibuang
local GRAB, THROW, TAKE, SEAT = 0.17, 0.3, 0.47, 0.76 -- pegang, buang, ambil yang baru, terpasang
local THROW_VELOCITY = Vector3.new(-5, -3, -1) -- terhadap badan
local THROW_TIME = 0.5 -- detik sampai magazin yang dibuang hilang
local MAGAZINE_PARTS = { "Magazine", "MagRounds" }
local GUN_ARM = { "RightUpperArm", "RightLowerArm", "RightHand" }

type Reload = {
	Grip: Attachment,
	HandIK: IKControl,
	HandTarget: Attachment,
	Limits: { BallSocketConstraint },
	GunTarget: Attachment,
	GunIK: IKControl,
	Copies: { [BasePart]: BasePart },
	InHand: CFrame?, -- letak magazin terhadap tangan sejak dipegang
	ThrownAt: number?,
	ThrownFrom: CFrame,
	ThrownVelocity: Vector3,
}
local reloads: { [Instance]: Reload } = {} -- key: model senjata yang sedang reload

local function ease(progress: number, from: number, to: number): number
	local t = math.clamp((progress - from) / (to - from), 0, 1)
	return t * t * t * (t * (6 * t - 15) + 10)
end

local function startReload(character: Instance, weapon: Instance): Reload?
	local grip = weapon:FindFirstChild("GripLeft", true) :: Attachment?
	local torso = character:FindFirstChild("UpperTorso")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local handIK = humanoid and humanoid:FindFirstChild("LeftHandIK") :: IKControl?
	if not (grip and torso and humanoid and handIK and weapon:FindFirstChild("Magazine")) then
		return nil
	end
	local copies: { [BasePart]: BasePart } = {}
	for _, name in MAGAZINE_PARTS do
		local part = weapon:FindFirstChild(name) :: BasePart?
		if part then
			local copy = part:Clone()
			for _, child in copy:GetChildren() do
				if not child:IsA("SurfaceAppearance") then
					child:Destroy()
				end
			end
			copy.Anchored = true
			copy.LocalTransparencyModifier = 1
			copy.Parent = workspace
			copies[part] = copy
		end
	end

	-- Batas sendi bawaan avatar menahan pergelangan kanan, jadi pose reload tidak tercapai.
	-- Lengan kiri tetap dibatasi; tanpa batas, sikunya melompat ke arah tekuk lain.
	local limits: { BallSocketConstraint } = {}
	for _, name in GUN_ARM do
		local part = character:FindFirstChild(name)
		local limit = part and part:FindFirstChildOfClass("BallSocketConstraint")
		if limit then
			limit.LimitsEnabled = false
			table.insert(limits, limit)
		end
	end

	-- Target tangan kiri di badan, bukan di senjata: IK membaca letak senjata sebelum senjata diangkat
	local handTarget = Instance.new("Attachment")
	handTarget.Parent = torso
	handIK.Target = handTarget
	Combat.SetLeftGrip(handIK, false)

	local target = Instance.new("Attachment")
	target.Parent = torso
	local ik = Instance.new("IKControl")
	ik.Type = Enum.IKControlType.Transform
	ik.ChainRoot = character:FindFirstChild("RightUpperArm")
	ik.EndEffector = character:FindFirstChild("RightHand")
	ik.Target = target
	ik.SmoothTime = 0
	ik.Weight = 0
	ik.Parent = humanoid

	local reload: Reload = {
		Grip = grip,
		HandIK = handIK,
		HandTarget = handTarget,
		Limits = limits,
		GunTarget = target,
		GunIK = ik,
		Copies = copies,
		ThrownFrom = CFrame.identity,
		ThrownVelocity = Vector3.zero,
	}
	reloads[weapon] = reload
	return reload
end

local function stopReload(weapon: Instance, reload: Reload)
	if reload.HandIK.Target == reload.HandTarget then -- server mungkin sudah mengganti ke senjata lain
		reload.HandIK.Target = reload.Grip
	end
	local character = reload.HandIK:FindFirstAncestorOfClass("Model")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	Combat.SetLeftGrip(reload.HandIK, root ~= nil and root:GetAttribute("Slot") == "Primary")
	reload.HandTarget:Destroy()
	for _, limit in reload.Limits do
		limit.LimitsEnabled = true
	end
	reload.GunIK:Destroy()
	reload.GunTarget:Destroy()
	for part, copy in reload.Copies do
		part.LocalTransparencyModifier = 0
		copy:Destroy()
	end
	reloads[weapon] = nil
end

local function poseReload(character: Instance, weapon: Instance, reload: Reload, progress: number)
	local base = reload.Grip.Parent :: BasePart
	local weld = base:FindFirstChildOfClass("Weld")
	local magazine = weapon:FindFirstChild("Magazine") :: BasePart?
	local upper = character:FindFirstChild("UpperTorso") :: BasePart?
	local lower = character:FindFirstChild("LowerTorso") :: BasePart?
	local hand = character:FindFirstChild("LeftHand") :: BasePart?
	if not (weld and magazine and upper and lower and hand) then
		return
	end

	-- Senjata: tangan kanan membawanya ke pose reload, dengan hentakan kecil saat magazin masuk
	local bump = ease(progress, SEAT - 0.02, SEAT + 0.01) - ease(progress, SEAT + 0.01, SEAT + 0.08)
	local pose = POSES[weapon.Name] or DEFAULT_POSE
	local gun = pose.Gun * CFrame.new(0, 0.08 * bump, 0) * CFrame.Angles(0.06 * bump, 0, 0)
	reload.GunTarget.CFrame = gun * weld.C1 * weld.C0:Inverse()
	reload.GunIK.Weight = ease(progress, 0, 0.18) - ease(progress, 0.8, 1)

	-- Tangan kiri
	local holding = ease(progress, 0, GRAB) - ease(progress, SEAT + 0.04, 1)
	local pulled = ease(progress, GRAB, 0.34) - ease(progress, 0.6, SEAT)
	local atHip = ease(progress, 0.27, 0.45) - ease(progress, 0.49, 0.69)
	local inserted = magazine.CFrame
	local grab = inserted * CFrame.new(0, -magazine.Size.Y * 0.35, 0)
	local point = grab:Lerp(grab * PULL, pulled):Lerp(lower.CFrame * HIP, atHip).Position
	local gripAt = upper.CFrame:PointToObjectSpace(reload.Grip.WorldPosition)
	reload.HandTarget.Position = gripAt:Lerp(upper.CFrame:PointToObjectSpace(point) + pose.Hand, holding)

	-- Magazin: terpasang, menempel di tangan, dibuang, lalu yang baru menempel di tangan sampai terpasang
	local loose: CFrame? = nil
	local fade = 0
	if progress >= GRAB and progress < SEAT then
		local inHand = reload.InHand
		if not inHand then
			inHand = hand.CFrame:ToObjectSpace(inserted)
			if inHand.Position.Magnitude > 0.9 then -- mulai melihat di tengah reload, tangan sudah menjauh
				inHand = CFrame.new(0, -0.5, 0)
			end
			reload.InHand = inHand
		end
		local held = hand.CFrame * inHand
		if progress < THROW then
			loose = held
		elseif progress < TAKE then
			if not reload.ThrownAt then
				reload.ThrownAt = os.clock()
				reload.ThrownFrom = held
				reload.ThrownVelocity = upper.AssemblyLinearVelocity + upper.CFrame:VectorToWorldSpace(THROW_VELOCITY)
			end
			local t = os.clock() - reload.ThrownAt :: number
			local drop = reload.ThrownVelocity * t + Vector3.new(0, -workspace.Gravity / 4 * t * t, 0)
			loose = reload.ThrownFrom.Rotation * CFrame.Angles(5 * t, 0, 4 * t) + reload.ThrownFrom.Position + drop
			fade = ease(t / THROW_TIME, 0.6, 1)
		else
			loose = held:Lerp(inserted, ease(progress, SEAT - 0.08, SEAT))
		end
	end
	for part, copy in reload.Copies do
		part.LocalTransparencyModifier = if loose then 1 else 0
		copy.LocalTransparencyModifier = if loose then fade else 1
		if loose then
			copy.CFrame = loose * inserted:ToObjectSpace(part.CFrame)
		end
	end
end

RunService.RenderStepped:Connect(function()
	local active: { [Instance]: boolean } = {}
	for _, model in CollectionService:GetTagged(TAG) do
		local root = model:FindFirstChild("HumanoidRootPart")
		local weapons = model:FindFirstChild("Weapons")
		local endsAt = root and root:GetAttribute("ReloadEndsAt") or 0
		local slot = root and root:GetAttribute("Slot") or ""
		local weapon = weapons and endsAt > 0 and slot ~= "" and weapons:FindFirstChild(root:GetAttribute(slot))
		local reload = weapon and (reloads[weapon] or startReload(model, weapon))
		if weapon and reload then
			active[weapon] = true
			local duration = (Weapons[weapon.Name].Handling :: Weapons.Handling).ReloadTime
			poseReload(model, weapon, reload, math.clamp(1 - (endsAt - time()) / duration, 0, 1))
		end
	end
	for weapon, reload in reloads do
		if not active[weapon] then -- selesai, dibatalkan, atau pemainnya pergi
			stopReload(weapon, reload)
		end
	end
end)

CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(model)
	shownShots[model] = nil
	lastShotAt[model] = nil
end)
