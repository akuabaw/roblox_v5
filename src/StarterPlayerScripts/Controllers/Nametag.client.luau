--!strict
-- Lobby: nama dan tag crew di atas pemain lain, dan klik badannya untuk membuka profilnya (menu di Controllers/LobbyPanels).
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

local function view(target: Player?)
	if target and canView() then
		player:SetAttribute("ViewProfile", target.UserId)
	end
end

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
