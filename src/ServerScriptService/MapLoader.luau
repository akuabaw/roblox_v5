--!strict
-- Memasang satu map ke Workspace. Biasanya dipilih lewat ban map (MapBan); untuk tes, Attribute "MapAktif" di Workspace
-- diisi "Pantai", "PusatKota", "Bukit", atau "KotaV5" (kota utuh, kalau masih ada di Workspace) supaya ban dilewati. "Acak" = pakai ban.
-- Map disimpan di ServerStorage.Maps, atau ditaruh di mana saja di Workspace.
-- Yang aktif selalu bernama workspace.KotaV5 karena Simulation/Vehicle memakai nama itu.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Maps = require(ReplicatedStorage.Config.Maps)

local SEA_ORIGIN = Vector3.new(-3330, 33.5, 1700) -- posisi asli Laut pertama, untuk mengembalikan map yang digeser

local MapLoader = {}

-- Map yang dipaksa lewat MapAktif, atau nil
function MapLoader.Fixed(): string?
	local choice = workspace:GetAttribute("MapAktif")
	for _, map in Maps do
		if map.Name == choice then
			return choice
		end
	end
	return if choice == "KotaV5" and workspace:FindFirstChild("KotaV5") then "KotaV5" else nil
end

function MapLoader.Load(name: string): Instance
	local source = if name ~= "KotaV5" then ServerStorage.Maps:FindFirstChild(name) or workspace:FindFirstChild(name) else nil
	if source then
		local map = source:Clone() :: Model
		map:PivotTo(map:GetPivot() - ((map :: any).Laut:GetChildren()[1].Position - SEA_ORIGIN))
		local old = workspace:FindFirstChild("KotaV5")
		if old then
			old:Destroy()
		end
		map.Name = "KotaV5"
		map.Parent = workspace
	end
	-- Map lain yang ditaruh di Workspace tidak ikut dimuat
	for _, map in Maps do
		local extra = workspace:FindFirstChild(map.Name)
		if extra then
			extra:Destroy()
		end
	end
	workspace:SetAttribute("MapTerpilih", name)
	return workspace:FindFirstChild("KotaV5") :: Instance
end

return MapLoader
