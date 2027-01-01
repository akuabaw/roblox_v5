--!strict
-- Lobby: nama dan tag crew di atas pemain lain, dan klik badannya untuk membuka profilnya (menu di Controllers/LobbyPanels).
-- Yang ditunjuk kursor atau dipilih menyala.
-- Tidak tampil di arena FFA, supaya nama tidak membocorkan posisi lawan. Di Match nama rekan setim digambar Controllers/RoundHud.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

if workspace:GetAttribute("WeaponZone") == nil then
	return -- bukan Lobby
end

local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local Nametag = require(ReplicatedStorage:WaitForChild("Nametag"))

local REACH = 100 -- studs dari kamera
local PICK_TIME = 0.25 -- detik; nyala pilihan terlihat dulu sebelum tertutup menu profil

local player = Players.LocalPlayer

-- Di shooting range dan arena klik dipakai menembak
local function canView(): boolean
	return not player:GetAttribute("MenuOpen") and not player:GetAttribute("InRange") and not player:GetAttribute("InArena")
end

local function playerAt(ray: Ray): Player?
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { player.Character :: any }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * REACH, params)
	local model = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	while model do
		local owner = Players:GetPlayerFromCharacter(model)
		if owner then
			return owner
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

-- Yang ditunjuk kursor, atau tengah layar selama kursornya terkunci
local function pointed(): Player?
	local camera = workspace.CurrentCamera
	local locked = UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
	local point = if locked then camera.ViewportSize / 2 else UserInputService:GetMouseLocation()
	return playerAt(camera:ViewportPointToRay(point.X, point.Y))
end

local glowGui = Instance.new("ScreenGui") -- yang ditaruh langsung di PlayerGui dihapus Roblox tiap respawn
glowGui.Name = "PlayerGlow"
glowGui.ResetOnSpawn = false
glowGui.Parent = player:WaitForChild("PlayerGui")
local glow = Instance.new("Highlight")
glow.Name = "PlayerGlow"
glow.FillColor, glow.OutlineColor = Interface.Colors.Amber, Interface.Colors.Amber
glow.DepthMode = Enum.HighlightDepthMode.Occluded
glow.Enabled = false
glow.Parent = glowGui

local selected: Player? = nil -- yang diklik, sampai profilnya ditutup
local function light(target: Player?)
	local owner = selected or target
	local character = owner and not owner:GetAttribute("InArena") and owner.Character or nil
	glow.Adornee = character
	glow.Enabled = character ~= nil
	glow.FillTransparency = if selected then 0.45 else 0.8
end

local function view(target: Player?)
	if target and not selected and canView() then
		selected = target
		light()
		task.wait(PICK_TIME)
		if canView() then
			player:SetAttribute("ViewProfile", target.UserId)
			task.wait() -- LobbyPanels baru membuka menunya setelah thread ini berhenti
		end
		if not player:GetAttribute("MenuOpen") then
			selected = nil -- profilnya batal terbuka
		end
	end
end
player:GetAttributeChangedSignal("MenuOpen"):Connect(function()
	if not player:GetAttribute("MenuOpen") then
		selected = nil
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if input.UserInputType == Enum.UserInputType.MouseButton1 and not processed then
		view(pointed())
	end
end)
UserInputService.TouchTap:Connect(function(positions, processed)
	if not processed then
		view(playerAt(workspace.CurrentCamera:ScreenPointToRay(positions[1].X, positions[1].Y)))
	end
end)

while true do
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local target = if canView() and not touch then pointed() else nil
	light(target)
	for _, other in Players:GetPlayers() do
		local head = other ~= player and other.Character and other.Character:FindFirstChild("Head")
		if not head then
			continue
		elseif player:GetAttribute("InArena") or other:GetAttribute("InArena") then
			Nametag.Hide(head)
		else
			-- Kuning = bisa diklik
			Nametag.Show(head, string.upper(other.DisplayName), other, if other == target then Interface.Colors.Amber else Interface.Colors.Bone, false)
		end
	end
	task.wait(0.1)
end
