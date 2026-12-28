--!strict
-- Memuat satu map saat server mulai. Ganti lewat Attribute "MapAktif" di Workspace:
-- "Acak", "Pantai", "PusatKota", "Bukit", atau "KotaV5" (kota utuh, kalau masih ada di Workspace).
-- Map disimpan di ServerStorage.Maps, atau ditaruh di mana saja di Workspace.
-- Yang aktif selalu bernama workspace.KotaV5 karena Simulation/Vehicle memakai nama itu.

local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local MAPS = { "Pantai", "PusatKota", "Bukit" }
local RANGE = { "SpawnLocation", "Rig", "MobilSedan", "MobilSport", "Metal Table", "PajanganSenjata", "ScaleReference" }
local SEA_ORIGIN = Vector3.new(-3330, 33.5, 1700) -- posisi asli Laut pertama, untuk mengembalikan map yang digeser

-- Server publik = FFA, server privat = Casual (dibuat Services/Matchmaking di Lobby).
-- PrivateServerId selalu kosong di Studio, jadi mode lain dites dengan Attribute "Mode" di Workspace.
local mode = RunService:IsStudio() and workspace:GetAttribute("Mode") or (if game.PrivateServerId == "" then "FFA" else "Casual")
workspace:SetAttribute("Mode", mode)
if mode == "FFA" then
	for _, child in workspace:GetChildren() do
		if table.find(RANGE, child.Name) then
			child:Destroy() -- tanpa mobil dan pajangan; titik spawn diatur Spawner
		end
	end
end

local old = workspace:FindFirstChild("KotaV5")
local choice = workspace:GetAttribute("MapAktif")
if choice == "Acak" or (not old and not table.find(MAPS, choice :: any)) then
	choice = MAPS[Random.new():NextInteger(1, #MAPS)]
end
workspace:SetAttribute("MapTerpilih", choice or "KotaV5")

local source = if table.find(MAPS, choice :: any)
	then ServerStorage.Maps:FindFirstChild(choice :: any) or workspace:FindFirstChild(choice :: any)
	else nil
if source then
	local map = source:Clone() :: Model
	map:PivotTo(map:GetPivot() - ((map :: any).Laut:GetChildren()[1].Position - SEA_ORIGIN))
	if old then
		old:Destroy()
	end
	map.Name = "KotaV5"
	map.Parent = workspace

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { (map :: any).Tabrakan }
	local shift = source:GetAttribute("GeserRange") :: Vector3
	for _, child in workspace:GetChildren() do
		if table.find(RANGE, child.Name) then
			-- Folder pajangan: geser tiap isinya
			for _, item in if child:IsA("Folder") then child:GetChildren() else { child } do
				if item:IsA("PVInstance") then
					local position = item:GetPivot().Position + shift
					local hit = workspace:Raycast(Vector3.new(position.X, 400, position.Z), Vector3.new(0, -500, 0), params)
					local ground = item:GetAttribute("TanahAsal") :: number? -- tinggi tanah di posisi aslinya
					local rise = if hit and ground then hit.Position.Y - ground else 0
					item:PivotTo(item:GetPivot() + shift + Vector3.new(0, rise, 0))
				end
			end
		end
	end
end

-- Map lain yang ditaruh di Workspace tidak ikut dimuat
for _, name in MAPS do
	local extra = workspace:FindFirstChild(name)
	if extra then
		extra:Destroy()
	end
end

workspace:SetAttribute("MapSiap", true) -- ditunggu oleh Spawn dan FFA
