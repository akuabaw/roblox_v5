--!strict
-- Tembak, recoil, reload, ganti senjata, HP, vest, dan heal.
-- Semua state ada di attribute HumanoidRootPart supaya ikut di-rollback. Hit dan damage hanya dihitung server.
-- Di dalam SimulatePlayer: jangan yield, jangan math.random/os.clock, jangan tulis Humanoid.Health.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Rules = require(ReplicatedStorage.Config.Rules)
local Weapons = require(ReplicatedStorage.Config.Weapons)

local TAG = "Damageable" -- semua model yang bisa kena tembak: karakter dan dummy
local EYE = Vector3.new(0, 1.5, 0)
local FULL_TURN = 2 * math.pi

type Sample = { Time: number, CFrame: CFrame }

local Combat = {}

Combat.Tag = TAG
Combat.Actions = {
	FireAction = { Enum.KeyCode.MouseLeftButton },
	AimAction = { Enum.KeyCode.MouseRightButton },
	SprintAction = { Enum.KeyCode.LeftShift },
	ReloadAction = { Enum.KeyCode.R },
	PrimaryAction = { Enum.KeyCode.One },
	SecondaryAction = { Enum.KeyCode.Two },
	VestAction = { Enum.KeyCode.Three },
	HealAction = { Enum.KeyCode.Four },
}

-- Riwayat posisi target untuk lag compensation; hanya diisi di server, yang tidak pernah di-rollback.
local history: { [Instance]: { Sample } } = {}

-- Vest menyerap dulu, sisanya ke HP.
function Combat.ApplyDamage(health: number, vest: number, damage: number): (number, number)
	local absorbed = math.min(vest, damage)
	return math.max(0, health - (damage - absorbed)), vest - absorbed
end

-- Jarak dari origin ke kotak berorientasi, atau nil jika meleset. direction harus unit.
function Combat.RayBox(origin: Vector3, direction: Vector3, cframe: CFrame, size: Vector3): number?
	local o: any = cframe:PointToObjectSpace(origin)
	local d: any = cframe:VectorToObjectSpace(direction)
	local half: any = size / 2
	local near, far = 0, math.huge
	for _, axis in { "X", "Y", "Z" } do
		if math.abs(d[axis]) < 1e-6 then
			if math.abs(o[axis]) > half[axis] then
				return nil
			end
		else
			local a, b = (-half[axis] - o[axis]) / d[axis], (half[axis] - o[axis]) / d[axis]
			near, far = math.max(near, math.min(a, b)), math.min(far, math.max(a, b))
		end
	end
	return if near <= far then near else nil
end

local function rootAt(model: Instance, root: BasePart, rewind: number): CFrame
	local samples = history[model]
	if rewind <= 0 or not samples then
		return root.CFrame
	end
	local target = time() - rewind
	for i = #samples, 1, -1 do
		if samples[i].Time <= target then
			return samples[i].CFrame
		end
	end
	return if samples[1] then samples[1].CFrame else root.CFrame
end

-- Mengembalikan titik kena, root target (jika ada), headshot, dan titik kena dunia tanpa menghitung target.
local function cast(shooter: Model, origin: Vector3, direction: Vector3, range: number, rewind: number): (Vector3, BasePart?, boolean, Vector3)
	local targets = CollectionService:GetTagged(TAG)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = targets
	params.RespectCanCollide = true
	local world = workspace:Raycast(origin, direction * range, params)
	local worldPosition = if world then world.Position else origin + direction * range

	local best = (worldPosition - origin).Magnitude
	local hitRoot: BasePart?, headshot = nil, false
	for _, model in targets do
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if model == shooter or not root or (root:GetAttribute("Health") or 0) <= 0 then
			continue
		end
		local rootCFrame = rootAt(model, root, rewind)
		if not Combat.RayBox(origin, direction, rootCFrame, Vector3.one * 12) then
			continue
		end
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") and part ~= root then
				local distance = Combat.RayBox(origin, direction, rootCFrame * root.CFrame:ToObjectSpace(part.CFrame), part.Size)
				if distance and distance < best then
					best, hitRoot, headshot = distance, root, part.Name == "Head"
				end
			end
		end
	end
	return origin + direction * best, hitRoot, headshot, worldPosition
end

local function fire(player: Player, character: Model, humanoid: Humanoid, root: BasePart, weapon: Weapons.Weapon, handling: Weapons.Handling)
	local isServer = RunService:IsServer()
	-- Client melihat musuh di masa lalu, jadi server memundurkan target sebesar ping penembak.
	local rewind = if isServer then math.min(player:GetNetworkPing(), Rules.MaxLagCompensation) else 0
	local rng = Random.new(math.floor(time() * 60 + 0.5) * 1000003 + player.UserId)

	-- Kamera hanya menentukan titik bidik; peluru selalu keluar dari posisi karakter yang diketahui server.
	local camera = player:GetCameraState().CFrame
	local look = camera.LookVector
	local aimStart = camera.Position + look * math.max(0, (root.Position - camera.Position):Dot(look))
	local aimPoint = cast(character, aimStart, look, handling.Range, rewind)
	local origin = root.Position + EYE
	local direction = if (aimPoint - origin).Magnitude > 1 then (aimPoint - origin).Unit else look

	local spread = handling.Spread
	if humanoid.FloorMaterial == Enum.Material.Air then
		spread += handling.SpreadAir
	elseif (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude > 2 then
		spread += handling.SpreadMoving
	end
	if root:GetAttribute("Aiming") then
		spread *= Rules.Player.AimSpread
	end
	direction = (
		CFrame.lookAlong(Vector3.zero, direction)
		* CFrame.Angles(0, 0, rng:NextNumber() * FULL_TURN)
		* CFrame.Angles(math.rad(spread) * math.sqrt(rng:NextNumber()), 0, 0)
	).LookVector

	local _, targetRoot, headshot, worldPosition = cast(character, origin, direction, handling.Range, rewind)
	root:SetAttribute("ShotAt", worldPosition)
	root:SetAttribute("ShotCount", root:GetAttribute("ShotCount") + 1)
	root:SetAttribute("RecoilPitch", root:GetAttribute("RecoilPitch") + handling.RecoilVertical)
	root:SetAttribute("RecoilYaw", root:GetAttribute("RecoilYaw") + rng:NextNumber(-1, 1) * handling.RecoilHorizontal)

	if isServer and targetRoot then
		local damage = weapon.BodyDamage * (if headshot then Rules.Player.HeadshotMultiplier else 1)
		local health, vest = Combat.ApplyDamage(targetRoot:GetAttribute("Health") :: number, targetRoot:GetAttribute("Vest") :: number, damage)
		targetRoot:SetAttribute("Health", health)
		targetRoot:SetAttribute("Vest", vest)
		-- Hanya pemberitahuan untuk hit marker, bukan state simulasi, jadi boleh di Player.
		player:SetAttribute("LastHitHead", headshot)
		player:SetAttribute("HitCount", (player:GetAttribute("HitCount") or 0) + 1)
	end
end

local function recoverRecoil(root: BasePart, amount: number)
	for _, name in { "RecoilPitch", "RecoilYaw" } do
		local value = root:GetAttribute(name) :: number
		root:SetAttribute(name, math.sign(value) * math.max(0, math.abs(value) - amount))
	end
end

function Combat.SimulatePlayer(player: Player, character: Model, humanoid: Humanoid, root: BasePart, context: Instance, deltaTime: number)
	if (root:GetAttribute("Health") or 0) <= 0 then
		return
	end

	local function held(name: string): boolean
		local action = context:FindFirstChild(name) :: InputAction?
		return action ~= nil and action:GetState() == true
	end
	local function pressed(name: string): boolean
		local now, before = held(name), root:GetAttribute(name) == true
		root:SetAttribute(name, now)
		return now and not before
	end

	local now = time()
	local slot = root:GetAttribute("Slot") :: string -- "" = tangan kosong
	local item = root:GetAttribute("Item") :: string
	local reloadEndsAt = root:GetAttribute("ReloadEndsAt") :: number -- 0 = tidak reload

	-- Karakter selalu menghadap arah kamera
	local look = player:GetCameraState().CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude > 0.01 then
		root.CFrame = CFrame.lookAlong(root.Position, look.Unit)
	end

	-- Heal dan vest: tekan untuk mulai, tekan lagi untuk batal
	for name, action in { Heal = "HealAction", Vest = "VestAction" } do
		if pressed(action) then
			if item == name then
				item = ""
			elseif item == "" then
				item = name
				reloadEndsAt = 0
				root:SetAttribute("ItemEndsAt", now + Rules.Items[name].UseTime)
			end
		end
	end
	if item ~= "" and now >= root:GetAttribute("ItemEndsAt") then
		root:SetAttribute(if item == "Heal" then "Health" else "Vest", Rules.Items[item].RestoreTo)
		item = ""
	end

	-- Tekan tombol senjata yang sedang dipegang untuk menyimpannya
	for name, action in { Primary = "PrimaryAction", Secondary = "SecondaryAction" } do
		if pressed(action) and item == "" then
			slot = if slot == name then "" else name
			reloadEndsAt = 0
		end
	end

	local aiming = slot ~= "" and item == "" and held("AimAction")
	humanoid.WalkSpeed = if item ~= ""
		then Rules.Player.ItemWalkSpeed
		elseif aiming then Rules.Player.AimWalkSpeed
		elseif held("SprintAction") then Rules.Player.SprintSpeed
		else Rules.Player.WalkSpeed
	root:SetAttribute("Aiming", aiming)
	root:SetAttribute("Slot", slot)
	root:SetAttribute("Item", item)
	if slot == "" then
		root:SetAttribute("ReloadEndsAt", reloadEndsAt)
		local primary = Weapons[root:GetAttribute("Primary") :: string].Handling :: Weapons.Handling
		recoverRecoil(root, primary.RecoilRecovery * deltaTime)
		return
	end

	local weapon = Weapons[root:GetAttribute(slot) :: string]
	local handling = weapon.Handling :: Weapons.Handling
	local ammo = root:GetAttribute(slot .. "Ammo") :: number
	local nextShotAt = root:GetAttribute("NextShotAt") :: number

	if reloadEndsAt > 0 and now >= reloadEndsAt then
		ammo = weapon.MagazineSize
		reloadEndsAt = 0
	end
	local wantsReload = pressed("ReloadAction") or ammo == 0
	if wantsReload and item == "" and reloadEndsAt == 0 and ammo < weapon.MagazineSize then
		reloadEndsAt = now + handling.ReloadTime
	end

	if held("FireAction") and item == "" and reloadEndsAt == 0 and now >= nextShotAt then
		ammo -= 1
		-- Sisa waktu antar langkah dibawa, supaya rata-rata peluru/menit tepat
		nextShotAt = math.max(nextShotAt, now - deltaTime) + 60 / weapon.RoundsPerMinute
		fire(player, character, humanoid, root, weapon, handling)
	elseif now >= nextShotAt then
		recoverRecoil(root, handling.RecoilRecovery * deltaTime)
	end

	root:SetAttribute("ReloadEndsAt", reloadEndsAt)
	root:SetAttribute("NextShotAt", nextShotAt)
	root:SetAttribute(slot .. "Ammo", ammo)
end

----------------------------------------------------------------------
-- Persiapan di server, di luar simulasi
----------------------------------------------------------------------

-- shortcut: balok placeholder yang ditempel ke root, ganti saat model dan animasi pegang senjata jadi
local function addWeaponModel(character: Model, root: BasePart, name: string, length: number)
	local body = Instance.new("Part")
	body.Name = name
	body.Size = Vector3.new(0.35, 0.5, length)
	body.Color = Color3.fromRGB(40, 40, 45)
	body.CanCollide = false
	body.CanQuery = false
	body.CanTouch = false
	body.Massless = true
	for attachmentName, z in { Muzzle = -length / 2, Grip = length / 2 - 0.3 } do
		local attachment = Instance.new("Attachment")
		attachment.Name = attachmentName
		attachment.Position = Vector3.new(0, 0, z)
		attachment.Parent = body
	end
	local weld = Instance.new("Weld")
	weld.Part0 = root
	weld.Part1 = body
	weld.C0 = CFrame.new(1.2, 0.6, -0.8 - length / 2)
	weld.Parent = body
	local folder = character:FindFirstChild("Weapons") or Instance.new("Folder")
	folder.Name = "Weapons"
	body.Parent = folder
	folder.Parent = character
end

local function onTargetAdded(model: Instance)
	local root = model:FindFirstChild("HumanoidRootPart")
	if root then
		history[model] = {}
		root:SetAttribute("Health", Rules.Player.MaxHealth)
		root:SetAttribute("Vest", Rules.Player.MaxVest)
	end
end

local function onCharacterAdded(character: Model)
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.AutoRotate = false

	local loadout = Rules.DefaultLoadout
	local attributes: { [string]: any } = {
		Primary = loadout.Primary,
		Secondary = loadout.Secondary,
		PrimaryAmmo = Weapons[loadout.Primary].MagazineSize,
		SecondaryAmmo = Weapons[loadout.Secondary].MagazineSize,
		Slot = "",
		Aiming = false,
		Item = "",
		ItemEndsAt = 0,
		ReloadEndsAt = 0,
		NextShotAt = 0,
		RecoilPitch = 0,
		RecoilYaw = 0,
		ShotCount = 0,
		ShotAt = Vector3.zero,
	}
	for name, value in attributes do
		root:SetAttribute(name, value)
	end
	addWeaponModel(character, root, loadout.Primary, 3)
	addWeaponModel(character, root, loadout.Secondary, 1)
	character:AddTag(TAG) -- terakhir: Health dipasang di sini dan menandai karakter siap
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end
end

local function afterStep()
	local now = time()
	for _, model in CollectionService:GetTagged(TAG) do
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local samples = history[model]
		if not (root and humanoid and samples) then
			continue
		end

		table.insert(samples, { Time = now, CFrame = root.CFrame })
		while samples[1].Time < now - Rules.MaxLagCompensation - 0.1 do
			table.remove(samples, 1)
		end

		if humanoid.Health <= 0 then
			root:SetAttribute("Health", 0) -- mati di luar combat, misalnya reset karakter
		else
			humanoid.Health = root:GetAttribute("Health") :: number
		end

		local weapons = model:FindFirstChild("Weapons")
		if weapons then
			local slot = root:GetAttribute("Slot") :: string
			local equipped = slot ~= "" and root:GetAttribute(slot)
			for _, body in weapons:GetChildren() do
				(body :: BasePart).Transparency = if body.Name == equipped then 0 else 1
			end
		end
	end
end

function Combat.Start()
	if not RunService:IsServer() then
		return
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(onTargetAdded)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(model)
		history[model] = nil
	end)
	for _, model in CollectionService:GetTagged(TAG) do
		onTargetAdded(model)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	RunService.PostSimulation:Connect(afterStep)
end

return Combat
