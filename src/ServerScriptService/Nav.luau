--!strict
-- Peta jalan kaki dan jalan mobil untuk bot, dan pengecekan zona. PathfindingService tidak dipakai: ia mengabaikan dinding tipis di collider
-- kota (PreciseConvexDecomposition), jadi jalurnya menembus gedung. Kisi disebar dari titik spawn memakai collider asli,
-- jadi semua titiknya pasti bisa didatangi.
-- shortcut: satu lantai per petak, tanpa lompat; tambah lapisan kalau ada map bertingkat

local STEP = 6 -- studs antar titik
local RADIUS, HEIGHT = 1.6, 2.8 -- bola selebar badan pada tinggi ini harus lewat antar titik
local BUDGET = 0.03 -- detik kerja per frame saat membuat kisi; belum ada yang bermain saat itu
local LOOK_AHEAD = 8 -- titik yang dicoba diluruskan sekaligus
local SAMPLE, CLIMB = 1.5, 2.4 -- tanah diperiksa tiap SAMPLE studs; naik atau turun lebih dari CLIMB di antaranya = tebing
local ROAD_SLOPE = 2.5 -- beda tinggi terbesar antar titik yang masih dilewati mobil
local ROAD_AHEAD = 40 -- titik jalan mobil yang dicoba diluruskan sekaligus
local AVOID_RADIUS, ROAD_AVOID_RADIUS, AVOID_COST = 7, 10, 40 -- di sekitar halangan yang bergerak (mobil, tempat tersangkut) jalurnya memutar
local FLAT = Vector3.new(1, 0, 1)

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.RespectCanCollide = true

local points: { Vector3 } = {}
local links: { { number } } = {}
local room: { number } = {} -- 1 = cukup lebar untuk mobil, 2 = sekelilingnya juga
local cells: { [Vector3]: number } = {} -- bukan Vector2: sebagai kunci tabel, dua Vector2 yang sama dianggap berbeda

local Nav = {}

local function cellOf(position: Vector3): Vector3
	return Vector3.new(math.round(position.X / STEP), 0, math.round(position.Z / STEP))
end

local function clear(from: Vector3, to: Vector3): boolean
	return workspace:Spherecast(from + Vector3.yAxis * HEIGHT, RADIUS, to - from, params) == nil
end

-- Bisa dilewati kaki dalam garis lurus: tanpa dinding, dan tanahnya menyambung tanpa tebing atau lubang
local function walkable(from: Vector3, to: Vector3): boolean
	if not clear(from, to) then
		return false
	end
	local count, height = math.ceil(((to - from) * FLAT).Magnitude / SAMPLE), from.Y
	for i = 1, count do
		local at = from:Lerp(to, i / count)
		local hit = workspace:Raycast(Vector3.new(at.X, height + CLIMB, at.Z), Vector3.new(0, -2 * CLIMB, 0), params)
		if not hit then
			return false
		end
		height = hit.Position.Y
	end
	return math.abs(height - to.Y) < CLIMB
end

local function groundAt(cell: Vector3, near: number): Vector3?
	local hit = workspace:Raycast(Vector3.new(cell.X * STEP, near + 5, cell.Z * STEP), Vector3.new(0, -12, 0), params)
	return if hit and hit.Normal.Y > 0.65 then hit.Position else nil
end

-- Tanah tepat di bawah badan
local function floorOf(position: Vector3): Vector3?
	local hit = workspace:Raycast(position + Vector3.yAxis, Vector3.new(0, -12, 0), params)
	return if hit then hit.Position else nil
end

local function addPoint(cell: Vector3, position: Vector3): number
	table.insert(points, position)
	table.insert(links, {})
	cells[cell] = #points
	return #points
end

-- Dipanggil sekali setelah map terpasang, dari satu titik spawn. Yield.
function Nav.Build(map: Instance, spawn: Vector3)
	params.FilterDescendantsInstances = { map }
	addPoint(cellOf(spawn), groundAt(cellOf(spawn), spawn.Y) or spawn)
	local index, started = 1, os.clock()
	while points[index] do -- points bertambah selama menyebar
		local point, cell = points[index], cellOf(points[index])
		for x = -1, 1 do
			for z = -1, 1 do
				local at = cell + Vector3.new(x, 0, z)
				local other = cells[at]
				if (x == 0 and z == 0) or (other and other < index) then
					continue -- sambungannya sudah diperiksa dari titik itu
				end
				local position = if other then points[other] else groundAt(at, point.Y)
				if position and math.abs(position.Y - point.Y) < STEP and walkable(point, position) then
					other = other or addPoint(at, position)
					table.insert(links[index], other)
					table.insert(links[other], index)
				end
			end
		end
		index += 1
		if os.clock() - started > BUDGET then
			task.wait()
			started = os.clock()
		end
	end
	-- Tersambung ke delapan tetangganya = lapang sampai STEP studs ke segala arah
	for at, list in links do
		room[at] = if #list == 8 then 1 else 0
		for _, other in list do
			if math.abs(points[other].Y - points[at].Y) > ROAD_SLOPE then
				room[at] = 0
			end
		end
	end
	local wide = {}
	for at, list in links do
		wide[at] = room[at] == 1
		for _, other in list do
			wide[at] = wide[at] and room[other] > 0
		end
	end
	for at in links do
		room[at] = if wide[at] then 2 else room[at]
	end
end

-- Ada titik jalan kaki di sekitar X dan Z ini, di ketinggian mana pun
function Nav.Covers(position: Vector3): boolean
	for x = -1, 1 do
		for z = -1, 1 do
			if cells[cellOf(position) + Vector3.new(x, 0, z)] then
				return true
			end
		end
	end
	return false
end

-- Titik terdekat dalam jarak ini, atau nil. road = hanya titik jalan mobil. Yang bisa langsung didatangi didahulukan,
-- supaya jalurnya tidak dimulai dari balik dinding
function Nav.Near(position: Vector3, range: number, road: boolean?): number?
	local center, found = cellOf(position), {}
	local cellRange = math.ceil(range / STEP)
	for x = -cellRange, cellRange do
		for z = -cellRange, cellRange do
			local index = cells[center + Vector3.new(x, 0, z)]
			local distance = if index then ((points[index] - position) * Vector3.new(1, 0.5, 1)).Magnitude else math.huge
			if distance < range and (not road or room[index] > 0) then
				table.insert(found, { Index = index, Distance = distance })
			end
		end
	end
	table.sort(found, function(a, b)
		return a.Distance < b.Distance
	end)
	local ground = if road then nil else floorOf(position)
	if ground then
		for i = 1, math.min(#found, 8) do
			if walkable(ground, points[found[i].Index]) then
				return found[i].Index
			end
		end
	end
	return if found[1] then found[1].Index else nil
end

function Nav.Point(index: number): Vector3
	return points[index]
end

-- Titik acak di dalam lingkaran Vector3(X, radius, Z)
function Nav.Random(circle: Vector3, random: Random, road: boolean?): Vector3?
	for _ = 1, 30 do
		local angle, distance = random:NextNumber(0, 2 * math.pi), circle.Y * 0.8 * math.sqrt(random:NextNumber())
		local index = cells[cellOf(Vector3.new(circle.X + math.cos(angle) * distance, 0, circle.Z + math.sin(angle) * distance))]
		if index and (not road or room[index] == 2) then
			return points[index]
		end
	end
	return nil
end

-- Garis lurus lewat titik yang lapang saja
local function openRoad(from: Vector3, to: Vector3): boolean
	local count = math.ceil(((to - from) * FLAT).Magnitude / 3)
	for i = 0, count do
		if room[cells[cellOf(from:Lerp(to, i / count))] or 0] ~= 2 then
			return false
		end
	end
	return true
end

-- Jalur mobil: diluruskan, dipotong sama panjang, lalu tikungannya dibulatkan
local function roadPath(route: { Vector3 }, passes: (Vector3, Vector3) -> boolean): { Vector3 }
	local path, index = { route[1] }, 1
	while index < #route do
		local next = index + 1
		for ahead = math.min(#route, index + ROAD_AHEAD), index + 2, -1 do
			if passes(route[index], route[ahead]) and openRoad(route[index], route[ahead]) then
				next = ahead
				break
			end
		end
		local count = math.max(1, math.round(((route[next] - route[index]) * FLAT).Magnitude / STEP))
		for i = 1, count do
			table.insert(path, route[index]:Lerp(route[next], i / count))
		end
		index = next
	end
	for _ = 1, 4 do
		local smooth = table.clone(path)
		for i = 2, #path - 1 do
			smooth[i] = (path[i - 1] + path[i] * 2 + path[i + 1]) / 4
		end
		path = smooth
	end
	return path
end

-- A* dengan binary heap, lalu titik yang segaris dibuang. avoid = letak halangan yang tidak ada di map;
-- road = jalur mobil, titiknya berjarak sekitar STEP
function Nav.Path(from: Vector3, to: Vector3, avoid: { Vector3 }?, road: boolean?): { Vector3 }?
	local start, goal = Nav.Near(from, STEP * 4, road), Nav.Near(to, STEP * 4, road)
	if not start or not goal then
		return nil
	end
	local radius = if road then ROAD_AVOID_RADIUS else AVOID_RADIUS
	local blocked: { [number]: boolean } = {}
	for _, position in avoid or {} do
		local center = cellOf(position)
		for x = -2, 2 do
			for z = -2, 2 do
				local index = cells[center + Vector3.new(x, 0, z)]
				if index and ((points[index] - position) * FLAT).Magnitude < radius then
					blocked[index] = true
				end
			end
		end
	end
	local function passes(a: Vector3, b: Vector3): boolean -- garis a ke b tidak menyerempet halangan
		local along = (b - a) * FLAT
		for _, position in avoid or {} do
			local offset = (position - a) * FLAT
			local at = math.clamp(offset:Dot(along) / math.max(along:Dot(along), 0.01), 0, 1)
			if (offset - along * at).Magnitude < radius then
				return false
			end
		end
		return true
	end
	local target = points[goal]
	local cost: { [number]: number }, came: { [number]: number }, done: { [number]: boolean } = { [start] = 0 }, {}, {}
	local heap: { number }, score: { [number]: number } = { start }, { [start] = 0 }
	while #heap > 0 do
		local current = heap[1]
		local last = table.remove(heap) :: number
		if #heap > 0 then
			local at = 1
			while true do
				local child = at * 2
				if child < #heap and score[heap[child + 1]] < score[heap[child]] then
					child += 1
				end
				if child > #heap or score[heap[child]] >= score[last] then
					break
				end
				heap[at] = heap[child]
				at = child
			end
			heap[at] = last
		end
		if current == goal then
			break
		end
		if done[current] then
			continue
		end
		done[current] = true
		for _, other in links[current] do
			if road and room[other] == 0 then
				continue
			end
			local new = cost[current] + (points[other] - points[current]).Magnitude * (if road and room[other] == 1 then 2 else 1)
				+ (if blocked[other] then AVOID_COST else 0)
			if not done[other] and new < (cost[other] or math.huge) then
				cost[other], came[other] = new, current
				score[other] = new + (target - points[other]).Magnitude
				table.insert(heap, other)
				local at = #heap
				while at > 1 and score[heap[at // 2]] > score[other] do
					heap[at] = heap[at // 2]
					at //= 2
				end
				heap[at] = other
			end
		end
	end
	if start ~= goal and not came[goal] then
		return nil
	end
	local route: { Vector3 } = { target }
	local at = goal
	while came[at] do
		at = came[at]
		table.insert(route, 1, points[at])
	end
	if road then
		return roadPath(route, passes)
	end
	local path, index = { route[1] }, 1
	while index < #route do
		local next = index + 1
		for ahead = math.min(#route, index + LOOK_AHEAD), index + 2, -1 do
			if passes(route[index], route[ahead]) and walkable(route[index], route[ahead]) then
				next = ahead
				break
			end
		end
		table.insert(path, route[next])
		index = next
	end
	local ground = floorOf(from)
	if path[2] and ground and passes(ground, path[2]) and walkable(ground, path[2]) then
		table.remove(path, 1) -- tidak perlu mundur ke titik awal
	end
	return path
end

return Nav
