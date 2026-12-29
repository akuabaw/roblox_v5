--!strict
-- Senjata yang tidak dipegang: rifle di punggung, pistol di paha kanan. Hanya tampilan di client masing-masing.
-- Salinan model ada di luar karakter dan mengikuti badan tiap frame, jadi berat, animasi, dan simulasi tidak terpengaruh.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Combat = require(ReplicatedStorage.Simulation.Combat)
local TAG = Combat.Tag

type Spot = { Slot: string, Limb: string, Axis: Vector3, Barrel: Vector3, Offset: Vector3, Gap: number, ByGrip: boolean? }
local SPOTS: { Spot } = {
	-- Axis = arah keluar dari badan, Barrel = arah laras, Offset = geseran dari tengah (bagian dari ukuran badan), Gap = studs dari badan,
	-- ByGrip = yang diletakkan di Offset adalah gagangnya, bukan tengah senjata. Rifle: gagang di atas bahu kanan, laras ke bawah kiri
	{ Slot = "Primary", Limb = "UpperTorso", Axis = Vector3.zAxis, Barrel = Vector3.new(-0.36, -1, 0), Offset = Vector3.new(0.2, 0.2, 0), Gap = 0.06, ByGrip = true },
	{ Slot = "Secondary", Limb = "RightUpperLeg", Axis = Vector3.xAxis, Barrel = Vector3.new(0, -1, -0.12), Offset = Vector3.new(0, 0.1, 0), Gap = 0.03 },
}

-- Mengambil: rifle ditarik lewat atas bahu kanan, pistol langsung dari paha, lalu masuk ke pose memegang.
-- Hanya tampilan: senjata sudah bisa dipakai sejak tombolnya ditekan, dan animasi langsung selesai begitu menembak.
type Timing = { Reach: number, Pull: number, Settle: number }
local DRAW: { [string]: Timing } = {
	-- detik meraih, mengangkat lewat atas bahu, dan masuk ke pose
	Primary = { Reach = 0.24, Pull = 0.15, Settle = 0.2 },
	Secondary = { Reach = 0.13, Pull = 0, Settle = 0.19 },
}
-- Titik lewat di atas bahu kanan, dari UpperTorso: letak gagang, dengan laras ke atas sedikit ke belakang. Siku diarahkan ke ELBOW
local OVER = CFrame.new(1.2, 1.35, -0.1) * CFrame.Angles(math.rad(115), 0, 0)
local ELBOW = Vector3.new(2.2, 2.4, -1.2)
local LEFT_TIME = 0.14 -- detik tangan kiri menyusul memegang
local STOW_TIME = 0.32 -- detik senjata kembali ke tempatnya
local STOW_ARC = 0.7 -- studs senjata memutar keluar supaya tidak menembus badan
local GUN_ARM = { "RightUpperArm", "RightLowerArm", "RightHand" }

type Item = {
	Name: string,
	Color: Color3?, -- skin
	Model: Model,
	Root: BasePart,
	Parts: { BasePart },
	Offset: CFrame,
	Over: CFrame?, -- letak senjata saat melewati bahu
	Hidden: number,
	Last: CFrame?, -- letak senjata di tangan pada frame terakhir, dilihat dari bagian badan tempatnya disimpan
	StowAt: number?,
	StowFrom: CFrame?,
}
type Hand = {
	Slot: string,
	At: number,
	Timing: Timing,
	Taking: boolean, -- false = menyimpan: tangan mengantar senjata lalu kembali
	IK: IKControl,
	Target: Attachment,
	Grab: CFrame,
	Over: CFrame?,
	Limits: { BallSocketConstraint },
	LeftHand: IKControl?,
	Weapon: Instance?,
	Taken: boolean,
	Shots: number,
}
local holsters: { [Instance]: { [string]: Item } } = {}
local hands: { [Instance]: Hand } = {}
local lastSlots: { [Instance]: string } = {}

local folder = Instance.new("Folder")
folder.Name = "Holsters"
folder.Parent = workspace

local function make(name: string, spot: Spot, limb: BasePart, color: Color3?): Item?
	local source = ReplicatedStorage.WeaponModels:FindFirstChild(name)
	if not source then
		return nil
	end
	local model = source:Clone() :: Model
	Combat.PaintWeapon(model, color)
	local root = model:FindFirstChild("Root") :: BasePart
	local parts: { BasePart } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.CanCollide, item.CanQuery, item.CanTouch = false, false, false
			item.Massless = true
			item.Anchored = item == root
			table.insert(parts, item)
		end
	end
	-- Sisi senjata menempel ke badan: sumbu X model searah Axis, laras (-Z model) searah Barrel
	local back = -spot.Barrel.Unit
	local rotation = CFrame.fromMatrix(Vector3.zero, spot.Axis, back:Cross(spot.Axis), back)
	local box, size = model:GetBoundingBox()
	local depth = limb.Size:Dot(spot.Axis) / 2 + size.X / 2 + spot.Gap
	local center = CFrame.new(limb.Size * spot.Offset + spot.Axis * depth) * rotation
	local offset = center * box:ToObjectSpace(root.CFrame)
	local over: CFrame? = nil
	local grip = root:FindFirstChild("GripRight")
	if spot.ByGrip and grip and grip:IsA("Attachment") then
		offset = center * grip.CFrame:Inverse()
		over = OVER * grip.CFrame:Inverse()
	end
	model.Parent = folder
	return { Name = name, Color = color, Model = model, Root = root, Parts = parts, Offset = offset, Over = over, Hidden = 0 }
end

local function ease(value: number): number
	local t = math.clamp(value, 0, 1)
	return t * t * (3 - 2 * t)
end

local function fade(weapon: Instance?, transparency: number)
	for _, part in weapon and weapon:GetDescendants() or {} do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = transparency
		end
	end
end

local function finish(character: Instance)
	local hand = hands[character]
	if not hand then
		return
	end
	hands[character] = nil
	if hand.Taking and not hand.Taken then
		fade(hand.Weapon, 0)
	end
	if hand.IK.Pole then
		hand.IK.Pole:Destroy()
	end
	hand.IK:Destroy()
	hand.Target:Destroy()
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or (root:GetAttribute("ReloadEndsAt") or 0) == 0 then -- saat reload, Controllers/Weapon yang mengatur batas sendi
		for _, limit in hand.Limits do
			limit.LimitsEnabled = true
		end
	end
end

local function start(character: Instance, humanoid: Humanoid, spot: Spot, item: Item, limb: BasePart, taking: boolean, shots: number)
	finish(character)
	local arm, palm = character:FindFirstChild("RightUpperArm"), character:FindFirstChild("RightHand")
	local palmGrip = palm and palm:FindFirstChild("RightGripAttachment")
	local gunGrip = item.Root:FindFirstChild("GripRight")
	if not (arm and palmGrip and palmGrip:IsA("Attachment") and gunGrip and gunGrip:IsA("Attachment")) then
		return
	end
	local palmFromGun = gunGrip.CFrame * palmGrip.CFrame:Inverse()
	local grab = item.Offset * palmFromGun
	local over = item.Over and item.Over * palmFromGun
	local target = Instance.new("Attachment")
	target.Name = "HolsterTarget"
	target.CFrame = over or grab
	target.Parent = limb
	local ik = Instance.new("IKControl")
	ik.Name = "HolsterIK"
	ik.Type = Enum.IKControlType.Transform
	ik.ChainRoot = arm
	ik.EndEffector = palm
	ik.Target = target
	ik.SmoothTime = 0
	ik.Weight = 0
	if over then
		local elbow = Instance.new("Attachment") -- siku tetap di atas luar bahu, tidak menembus dada
		elbow.Name = "HolsterElbow"
		elbow.Position = ELBOW
		elbow.Parent = limb
		ik.Pole = elbow
	end
	ik.Parent = humanoid
	local limits: { BallSocketConstraint } = {}
	for _, name in GUN_ARM do
		local part = character:FindFirstChild(name)
		local limit = part and part:FindFirstChildOfClass("BallSocketConstraint")
		if limit then
			table.insert(limits, limit)
		end
	end
	local weapons = character:FindFirstChild("Weapons")
	hands[character] = {
		Slot = spot.Slot,
		At = os.clock(),
		Timing = DRAW[spot.Slot],
		Taking = taking,
		IK = ik,
		Target = target,
		Grab = grab,
		Over = over,
		Limits = limits,
		LeftHand = humanoid:FindFirstChild("LeftHandIK") :: IKControl?,
		Weapon = weapons and weapons:FindFirstChild(item.Name),
		Taken = false,
		Shots = shots,
	}
end

-- Tepat sebelum animasi dihitung, supaya menimpa bobot tangan kiri dari Controllers/Weapon
RunService.PreAnimation:Connect(function()
	for character, hand in hands do
		local timing = hand.Timing
		local age = os.clock() - hand.At
		for _, limit in hand.Limits do
			limit.LimitsEnabled = false
		end
		if not hand.Taking then
			-- Menyimpan: tangan ikut sampai senjata di tempatnya, lalu turun
			hand.IK.Weight = ease(age / STOW_TIME * 2) * (1 - ease((age - STOW_TIME) / 0.2))
			if hand.Over then -- naik ke atas bahu, turun ke punggung, lalu keluar lewat jalan yang sama
				hand.Target.CFrame = if age < STOW_TIME then hand.Over:Lerp(hand.Grab, ease(age / STOW_TIME * 2 - 1)) else hand.Grab:Lerp(hand.Over, ease((age - STOW_TIME) / 0.14))
			end
			if age > STOW_TIME + 0.2 then
				finish(character)
			end
			continue
		end
		local pulled = ease((age - timing.Reach) / math.max(timing.Pull, 0.001))
		local settled = ease((age - timing.Reach - timing.Pull) / timing.Settle)
		local reach = age / timing.Reach
		if hand.Over then
			-- Naik ke atas bahu dulu, baru turun ke gagang; keluarnya lewat jalan yang sama
			hand.Target.CFrame = if reach < 1 then hand.Over:Lerp(hand.Grab, ease((reach - 0.4) / 0.6)) else hand.Grab:Lerp(hand.Over, pulled)
			reach *= 2
		end
		hand.IK.Weight = ease(reach) * (1 - settled)
		-- Tangan kiri menunggu senjata sampai di depan dada, supaya tidak naik mengejar laras lewat depan muka
		local arrived = age - timing.Reach - timing.Pull - timing.Settle
		if hand.LeftHand then
			hand.LeftHand.Weight = math.min(hand.LeftHand.Weight, ease((arrived + 0.04) / LEFT_TIME))
		end
		if arrived >= LEFT_TIME then
			finish(character)
		end
	end
end)

local function clear(character: Instance)
	finish(character)
	lastSlots[character] = nil
	for _, item in holsters[character] or {} do
		item.Model:Destroy()
	end
	holsters[character] = nil
end
CollectionService:GetInstanceRemovedSignal(TAG):Connect(clear)

-- Paling akhir, setelah Controllers/Body dan Smooth selesai mengatur badan
RunService:BindToRenderStep("Holster", Enum.RenderPriority.Last.Value, function()
	local now = os.clock()
	for _, character in CollectionService:GetTagged(TAG) do
		local root = character:FindFirstChild("HumanoidRootPart")
		local held = root and root:GetAttribute("Slot")
		if not root or held == nil then
			continue -- boneka latihan tidak membawa senjata
		end
		local items = holsters[character]
		if not items then
			items = {}
			holsters[character] = items
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local seated = humanoid ~= nil and humanoid.SeatPart ~= nil
		local shots = root:GetAttribute("ShotCount") or 0
		local owner = Players:GetPlayerFromCharacter(character)
		local before = lastSlots[character] or held
		local changed = before ~= held
		lastSlots[character] = held

		-- Batal kalau pemain sudah menembak, reload, roll, mati, atau naik mobil
		local hand = hands[character]
		local busy = seated or (root:GetAttribute("Health") or 0) <= 0 or time() < (root:GetAttribute("RollEndsAt") or 0)
		if hand and (busy or shots ~= hand.Shots or (root:GetAttribute("ReloadEndsAt") or 0) > 0) then
			finish(character)
			hand = nil
		end
		local unfinished = if hand and hand.Taking and not hand.Taken then hand.Slot else nil

		for _, spot in SPOTS do
			local limb = character:FindFirstChild(spot.Limb) :: BasePart?
			local banned = spot.Slot == "Primary" and workspace:GetAttribute("PistolRound") == true -- ronde pistol: rifle belum bisa dipakai
			local name = if banned then nil else root:GetAttribute(spot.Slot)
			local item: Item? = items[spot.Slot]
			local color = if owner and name then owner:GetAttribute("Skin_" .. name) else nil
			if item and (item.Name ~= name or item.Color ~= color or not limb) then
				item.Model:Destroy()
				items[spot.Slot] = nil :: any
				item = nil
			end
			if not (limb and name) then
				continue
			end
			if not item then
				item = make(name, spot, limb, color)
				if not item then
					continue
				end
				items[spot.Slot] = item
			end

			if changed and not busy and humanoid then
				if held == spot.Slot then
					item.StowAt = nil
					start(character, humanoid, spot, item, limb, true, shots)
				elseif before == spot.Slot and item.Last and unfinished ~= spot.Slot then
					item.StowAt, item.StowFrom = now, item.Last
					if held == "" then
						start(character, humanoid, spot, item, limb, false, shots)
					end
				end
			end

			local taking = hands[character]
			local waiting = false -- senjata masih di tempatnya, tangan sedang meraih
			if taking and taking.Taking and taking.Slot == spot.Slot then
				local age = now - taking.At
				if not taking.Taken and age >= taking.Timing.Reach then
					taking.Taken = true
					fade(taking.Weapon, 0)
				end
				waiting = not taking.Taken
				if waiting then
					fade(taking.Weapon, 1)
				end
			end

			-- Ikut memudar bersama badan saat kamera terlalu dekat; di mobil disembunyikan karena menembus kursi
			local hidden = if (held == spot.Slot and not waiting) or seated then 1 else limb.LocalTransparencyModifier
			if hidden ~= item.Hidden then
				item.Hidden = hidden
				for _, part in item.Parts do
					part.LocalTransparencyModifier = hidden
				end
			end
			if held == spot.Slot then
				local weapons = character:FindFirstChild("Weapons")
				local gun = weapons and weapons:FindFirstChild(name)
				local base = gun and gun:FindFirstChild("Root") :: BasePart?
				item.Last = if base then limb.CFrame:ToObjectSpace(base.CFrame) else nil
			end
			if hidden < 1 then
				local offset = item.Offset
				if item.StowAt and item.StowFrom then
					local progress = (now - item.StowAt) / STOW_TIME
					if progress >= 1 then
						item.StowAt = nil
					else
						if item.Over then
							offset = if progress < 0.5 then item.StowFrom:Lerp(item.Over, ease(progress * 2)) else item.Over:Lerp(offset, ease(progress * 2 - 1))
						else
							offset = item.StowFrom:Lerp(offset, ease(progress)) + Vector3.xAxis * STOW_ARC * math.sin(math.pi * ease(progress))
						end
					end
				end
				item.Root.CFrame = limb.CFrame * offset
			end
		end
	end
end)
