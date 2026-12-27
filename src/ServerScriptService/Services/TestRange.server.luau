--!strict
-- SEMENTARA, hanya untuk testing: NPC di dekat spawn dan ganti senjata bebas.
-- Hapus bersama Controllers/TestWeaponMenu saat fase persiapan ronde dibuat.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Combat = require(ReplicatedStorage.Simulation.Combat)
local Weapons = require(ReplicatedStorage.Config.Weapons)

local RESPAWN_DELAY = 3
local NPCS = { -- jarak dari spawn (studs), sudut dari arah pusat map (derajat)
	{ 15, -25 },
	{ 30, -10 },
	{ 60, 10 },
	{ 100, 0 },
}

local remote = Instance.new("RemoteEvent")
remote.Name = "TestSelectWeapon"
remote.Parent = ReplicatedStorage.Remotes

local picks: { [Player]: { [string]: string } } = {} -- senjata pilihan per slot

remote.OnServerEvent:Connect(function(player: Player, name: unknown)
	local weapon = if typeof(name) == "string" then Weapons[name] else nil
	if not weapon then
		return
	end
	picks[player] = picks[player] or {}
	picks[player][weapon.Slot] = name :: string
	local character = player.Character
	if character and character:HasTag(Combat.Tag) then
		Combat.SetWeapon(character, weapon.Slot, name :: string)
	end
end)

-- Pilihan tetap dipakai setelah respawn
CollectionService:GetInstanceAddedSignal(Combat.Tag):Connect(function(character)
	local player = Players:GetPlayerFromCharacter(character :: Model)
	for slot, name in player and picks[player] or {} do
		Combat.SetWeapon(character :: Model, slot :: any, name)
	end
end)
Players.PlayerRemoving:Connect(function(player)
	picks[player] = nil
end)

local description = Instance.new("HumanoidDescription")
for _, part in { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" } do
	(description :: any)[part .. "Color"] = Color3.fromRGB(235, 120, 50)
end
local template = Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
template.Name = "TestNPC";
(template:FindFirstChild("HumanoidRootPart") :: BasePart).Anchored = true

local spawnPosition = (workspace:FindFirstChildOfClass("SpawnLocation") :: SpawnLocation).Position
local toCenter = CFrame.lookAt(spawnPosition, Vector3.new(0, spawnPosition.Y, 0))

local function spawnNPC(distance: number, angle: number)
	local npc = template:Clone()
	local humanoid = npc:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = npc:FindFirstChild("HumanoidRootPart") :: BasePart
	local position = (toCenter * CFrame.Angles(0, math.rad(angle), 0) * CFrame.new(0, 0, -distance)).Position
	local ground = workspace:Raycast(position + Vector3.new(0, 5, 0), Vector3.new(0, -30, 0))
	local y = (if ground then ground.Position.Y else position.Y) + humanoid.HipHeight + root.Size.Y / 2
	npc:PivotTo(CFrame.lookAt(Vector3.new(position.X, y, position.Z), Vector3.new(spawnPosition.X, y, spawnPosition.Z)))
	npc.Parent = workspace

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(160, 24)
	billboard.StudsOffset = Vector3.new(0, 2, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = npc:FindFirstChild("Head")
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Parent = billboard
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local function showStats()
		label.Text = `HP {math.ceil(root:GetAttribute("Health") :: number)} | VEST {math.ceil((root:GetAttribute("Vest") or 0) :: number)}`
	end
	root:GetAttributeChangedSignal("Health"):Connect(showStats)
	root:GetAttributeChangedSignal("Vest"):Connect(showStats)
	humanoid.Died:Once(function()
		task.wait(RESPAWN_DELAY)
		npc:Destroy()
		spawnNPC(distance, angle)
	end)
	npc:AddTag(Combat.Tag)
end

for _, npc in NPCS do
	spawnNPC(npc[1], npc[2])
end
