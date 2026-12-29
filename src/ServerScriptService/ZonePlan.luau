--!strict
-- Memilih letak zona secara acak untuk satu ronde. Tiap lingkaran utuh di dalam lingkaran sebelumnya,
-- dan zona 1 utuh di dalam pembatas kota (Part "BatasMap"), jadi semuanya tidak pernah keluar pembatas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config.Zone)
local Nav = require(ServerScriptService.Nav)

local SAMPLES = 20000 -- titik acak yang dicoba untuk zona 1; sekitar 1 dari 30 lolos
local PATH_TRIES = 30

local random = Random.new()

local ZonePlan = {}

-- Jarak mendatar dari titik ke dinding
local function wallDistance(wall: BasePart, point: Vector3): number
	local at = wall.CFrame:PointToObjectSpace(point)
	local half = wall.Size / 2
	return Vector2.new(math.max(0, math.abs(at.X) - half.X), math.max(0, math.abs(at.Z) - half.Z)).Magnitude
end

-- Garis dari a ke b menembus dinding (dinding memanjang di sumbu Z-nya)
local function crosses(wall: BasePart, a: Vector3, b: Vector3): boolean
	local from, to = wall.CFrame:PointToObjectSpace(a), wall.CFrame:PointToObjectSpace(b)
	if from.X * to.X > 0 then
		return false
	end
	local at = from:Lerp(to, from.X / (from.X - to.X))
	return math.abs(at.Z) <= wall.Size.Z / 2
end

-- Garis lurus tanpa menembus dinding mana pun
local function connected(walls: { BasePart }, a: Vector3, b: Vector3): boolean
	for _, wall in walls do
		if crosses(wall, a, b) then
			return false
		end
	end
	return true
end

-- Lingkaran utuh di dalam pembatas. inside = titik-titik yang pasti di dalam kota
function ZonePlan.Fits(walls: { BasePart }, inside: { Vector3 }, center: Vector3, radius: number): boolean
	for _, wall in walls do
		if wallDistance(wall, center) < radius then
			return false
		end
	end
	for _, point in inside do
		if connected(walls, point, center) then
			return true
		end
	end
	return false
end

-- Titik acak merata di dalam lingkaran
local function offset(radius: number): Vector3
	local angle, distance = random:NextNumber(0, 2 * math.pi), radius * math.sqrt(random:NextNumber())
	return Vector3.new(math.cos(angle), 0, math.sin(angle)) * distance
end

local function flat(a: Vector3, b: Vector3): number
	return ((a - b) * Vector3.new(1, 0, 1)).Magnitude
end

-- Hasil: Vector3(X, radius, Z) untuk Zone0 (seluruh map) sampai zona bernomor terakhir. Setelah Nav.Build.
function ZonePlan.Create(map: Instance, spawnA: Vector3, spawnB: Vector3): { [number]: Vector3 }
	local walls: { BasePart } = {}
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, part in map:GetDescendants() do
		if part.Name == "BatasMap" and part:IsA("BasePart") then
			table.insert(walls, part)
			low, high = low:Min(part.Position), high:Max(part.Position)
		end
	end
	assert(#walls > 0, "Map has no BatasMap walls")

	local stages = Config.Stages
	local plan: { [number]: Vector3 } = {}
	for try = 1, PATH_TRIES do
		local center: Vector3? = nil
		for _ = 1, SAMPLES do
			local point = Vector3.new(random:NextNumber(low.X, high.X), 0, random:NextNumber(low.Z, high.Z))
			if math.abs(flat(point, spawnA) - flat(point, spawnB)) <= Config.MaxSpawnGap
				and ZonePlan.Fits(walls, { spawnA, spawnB }, point, stages[1].Radius) then
				center = point
				break
			end
		end
		local at = assert(center, "Zone 1 does not fit inside the map border")
		plan = { [1] = Vector3.new(at.X, stages[1].Radius, at.Z) }
		for index = 2, #stages do
			if stages[index].Radius == 0 then
				break -- penutup memakai pusat zona sebelumnya
			end
			at += offset(stages[index - 1].Radius - stages[index].Radius)
			plan[index] = Vector3.new(at.X, stages[index].Radius, at.Z)
		end
		if Nav.Covers(at) then -- bisa didatangi jalan kaki, bukan di atap atau di dalam gedung tertutup
			break
		elseif try == PATH_TRIES then
			warn("No reachable final zone found; using the last one tried")
		end
	end

	local cover = 0
	for _, corner in { low, high, Vector3.new(low.X, 0, high.Z), Vector3.new(high.X, 0, low.Z) } do
		cover = math.max(cover, flat(corner, plan[1] * Vector3.new(1, 0, 1)))
	end
	plan[0] = Vector3.new(plan[1].X, cover, plan[1].Z)
	return plan
end

return ZonePlan
