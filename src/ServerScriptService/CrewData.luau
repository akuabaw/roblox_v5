--!strict
-- Data crew (GDD: Crew), dipakai Lobby dan Match. Satu-satunya tempat data crew dibaca dan ditulis.
-- DataStore "Crews": satu data per crew; daftar anggotanya yang menjadi patokan. "CrewNames": nama -> id dan "#TAG" -> id,
-- supaya nama dan tag unik.
-- Data pemain hanya menyimpan id crew-nya (PlayerData, Crew.Id). Id itu dipasang sebelum daftar anggota ditulis dan dilepas
-- sesudahnya, jadi kalau pemain keluar atau server mati di tengah jalan, Verify membetulkannya saat ia masuk lagi.
-- Semua perubahan lewat UpdateAsync karena anggota satu crew bisa berada di banyak server.
-- "CrewRank": id -> poin, supaya daftar crew bisa dibaca tanpa mengetahui id-nya. Isinya hanya turunan dari "Crews".
-- Pemain yang diterima atau dikeluarkan orang lain mungkin offline atau di server lain; datanya menyusul lewat PlayerData.Send.
-- MemoryStore "CrewOnline": siapa yang online dan di mana, diperbarui tiap menit.
-- Data crew tidak ditandai UserId anggotanya karena Roblox membatasi 4 per key. Permintaan hapus data (GDPR) seorang pemain:
-- hapus juga Members[UserId] di crew yang tercatat di datanya, dan Requests[UserId] di crew mana pun.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local TextService = game:GetService("TextService")

local Config = require(ReplicatedStorage.Config.Crew)
local Rewards = require(ReplicatedStorage.Config.Rewards)
local PlayerData = require(ServerScriptService.PlayerData)

local SUFFIX = if RunService:IsStudio() then "_Studio" else "" -- tes di Studio tidak menyentuh crew asli
local ATTEMPTS = 3
local CACHE_TIME = 15 -- detik data crew dipakai ulang sebelum dibaca lagi
local LIST_TIME = 120 -- detik daftar crew dan posisi crew dipakai ulang; memperbarui daftarnya membaca sampai Config.ListSize crew
local READERS = 10 -- crew yang dibaca bersamaan saat memperbarui daftar
local BEAT, ONLINE_TIME = 60, 150 -- detik antar kabar online, dan umur kabar sebelum dianggap offline
local STALE_NAME = 600 -- detik; nama yang dipesan tetapi crew-nya tidak pernah jadi boleh diambil orang lain
local BUSY = "CREW DATA IS BUSY. TRY AGAIN"
local STAFF_ONLY = "ONLY THE LEADER AND OFFICERS CAN DO THIS"

export type Member = {
	Name: string,
	Role: string, -- kunci di Config.Rank
	JoinedAt: number,
	-- Ringkasan profil, supaya membuka menu tidak membaca data tiap anggota
	Level: number,
	Kills: number,
	Deaths: number,
	Wins: number,
	Rank: number?, -- rating Ranked; kosong selama belum punya rank
	Weapon: string?,
	WeaponKills: number,
}
export type Crew = {
	Id: string,
	Name: string,
	Tag: string?, -- kosong di crew yang dibuat sebelum ada tag
	Color: number, -- indeks Config.Colors
	Logo: number?, -- nomor logo; kosong di crew lama
	CreatedAt: number,
	Points: number,
	Open: boolean?, -- true = siapa pun bisa langsung masuk; selain itu harus diterima dulu
	Members: { [string]: Member }, -- kunci = UserId sebagai teks
	Requests: { [string]: any }?, -- kunci sama; isinya seperti Member tanpa jabatan, dengan waktu meminta (At)
	Closed: boolean?, -- anggota terakhir keluar; sebentar lagi dihapus
}
export type Online = { Place: string, Server: string, At: number }

local cache: { [string]: { Crew: Crew?, At: number } } = {}
local onlineCache: { [string]: { List: { [string]: Online }, At: number } } = {}
local pending: { [number]: number } = {} -- poin yang belum dikirim, per UserId
local written: { [Player]: string } = {} -- ringkasan yang terakhir tersimpan
local busy: { [Player]: boolean } = {}
local ranked: { [string]: number } = {} -- poin yang terakhir ditulis server ini ke CrewRank
local listed: { string } = {}
local listedAt, listing = -math.huge, false
local positions: { [string]: { Position: number, At: number } } = {}
local active = 0 -- pekerjaan yang belum selesai; server menunggunya sebelum tutup

local CrewData = {}
CrewData.Server = if game.JobId == "" then "TEST" else string.upper(string.sub(game.JobId, -4))
CrewData.Notify = (function() end) :: (Player, string) -> () -- diganti Services/Crew, yang hanya ada di Lobby

----------------------------------------------------------------------
-- DataStore
----------------------------------------------------------------------

local function crews(): DataStore
	return DataStoreService:GetDataStore("Crews" .. SUFFIX)
end
local function names(): DataStore
	return DataStoreService:GetDataStore("CrewNames" .. SUFFIX)
end
local function ranks(): OrderedDataStore
	return DataStoreService:GetOrderedDataStore("CrewRank" .. SUFFIX)
end
local function keyOf(id: string): string
	return `Crew_{id}`
end
local function memberId(player: Player): string
	return tostring(player.UserId)
end

-- Yang tampil di client: nametag, kill feed, dan profil. nil = tidak punya crew
local function show(player: Player, crew: Crew?)
	local member = crew and crew.Members[memberId(player)]
	player:SetAttribute("CrewTag", crew and crew.Tag)
	player:SetAttribute("CrewName", crew and crew.Name)
	player:SetAttribute("CrewColor", crew and crew.Color)
	player:SetAttribute("CrewRole", member and member.Role)
end

-- Semua data crew yang baru dibaca atau ditulis lewat sini, jadi yang tampil di anggotanya ikut diperbarui
local function remember(id: string, crew: Crew?)
	cache[id] = { Crew = crew, At = os.clock() }
	for _, player in Players:GetPlayers() do
		if crew and player:GetAttribute("CrewId") == id then
			show(player, crew)
		end
	end
end

local function request(action: () -> any): (boolean, any)
	active += 1
	local ok, result = false, nil :: any
	for attempt = 1, ATTEMPTS do
		ok, result = pcall(action)
		if ok then
			break
		end
		warn(`Crew data failed: {result}`)
		if attempt < ATTEMPTS then
			task.wait(2 ^ (attempt - 1))
		end
	end
	active -= 1
	return ok, result
end

local function rank(id: string, points: number)
	ranked[id] = points
	request(function()
		ranks():SetAsync(id, points)
	end)
end

-- edit mengubah data di tempat, atau mengembalikan alasan penolakan. Bisa dipanggil berulang, jadi tidak boleh yield atau
-- mengubah hal lain
-- shortcut: kalau DataStore menyimpan tetapi melaporkan gagal, percobaan ulangnya bisa menambah poin match itu dua kali
local function change(id: string, edit: (Crew) -> string?): (Crew?, string?)
	local refused: string? = nil
	local ok, crew = request(function()
		return crews():UpdateAsync(keyOf(id), function(old: any)
			refused = if not old or old.Closed then "THIS CREW NO LONGER EXISTS" else edit(old)
			if refused then
				return nil
			end
			return old
		end)
	end)
	if not ok then
		return nil, BUSY
	elseif refused then
		cache[id] = nil
		return nil, refused
	end
	remember(id, crew)
	if not crew.Closed and ranked[id] ~= crew.Points then
		task.spawn(rank, id, crew.Points)
	end
	return crew, nil
end

-- Hasil kedua true = gagal dibaca, bukan berarti crew-nya tidak ada
function CrewData.Read(id: string, fresh: boolean?): (Crew?, boolean)
	local saved = cache[id]
	if saved and not fresh and os.clock() - saved.At < CACHE_TIME then
		return saved.Crew, false
	end
	local ok, crew = request(function()
		local options = Instance.new("DataStoreGetOptions")
		options.UseCache = false
		return (crews():GetAsync(keyOf(id), options)) -- hanya nilainya
	end)
	if not ok then
		return nil, true
	end
	if crew and crew.Closed then
		crew = nil
	end
	remember(id, crew)
	return crew, false
end

-- Daftar crew, dari poin terbanyak. nil = gagal dibaca. Yield
-- shortcut: hanya Config.ListSize teratas; tambah pencarian nama kalau crew-nya sudah lebih banyak dari itu
function CrewData.List(): { Crew }?
	while listing do
		task.wait()
	end
	if os.clock() - listedAt > LIST_TIME then
		listing = true
		local ok, page = request(function()
			return ranks():GetSortedAsync(false, Config.ListSize):GetCurrentPage()
		end)
		if ok then
			listed, listedAt = {}, os.clock()
			local reading = 0
			for _, entry in page do
				table.insert(listed, entry.key)
				while reading >= READERS do
					task.wait()
				end
				reading += 1
				task.spawn(function()
					local crew, failed = CrewData.Read(entry.key)
					if not crew and not failed then -- crew-nya sudah dihapus
						request(function()
							ranks():RemoveAsync(entry.key)
						end)
					end
					reading -= 1
				end)
			end
			while reading > 0 do
				task.wait()
			end
		end
		listing = false
		if not ok then
			return nil
		end
	end
	local result = {}
	for _, id in listed do
		local saved = cache[id]
		if saved and saved.Crew then
			table.insert(result, saved.Crew)
		end
	end
	table.sort(result, function(a, b) -- isi crew bisa lebih baru daripada urutannya
		return if a.Points == b.Points then a.Id < b.Id else a.Points > b.Points
	end)
	return result
end

-- Posisi crew di leaderboard; lebih dari Config.MaxPosition berarti tidak dihitung lagi. nil = gagal dibaca. Yield
function CrewData.PositionOf(crew: Crew): number?
	for index, other in CrewData.List() or {} do
		if other.Id == crew.Id then
			return index
		end
	end
	local saved = positions[crew.Id]
	if saved and os.clock() - saved.At < LIST_TIME then
		return saved.Position
	end
	local above = 0 -- crew dengan poin lebih banyak
	local ok = request(function()
		local pages = ranks():GetSortedAsync(false, 100, crew.Points + 1)
		above = #pages:GetCurrentPage()
		while not pages.IsFinished and above < Config.MaxPosition do
			pages:AdvanceToNextPageAsync()
			above += #pages:GetCurrentPage()
		end
		return nil
	end)
	if not ok then
		return nil
	end
	positions[crew.Id] = { Position = above + 1, At = os.clock() }
	return above + 1
end

-- Rata-rata K/D anggota; yang belum pernah bertanding tidak ikut dihitung
function CrewData.Ratio(crew: Crew): number
	local total, count = 0, 0
	for _, member in crew.Members do
		if member.Kills + member.Deaths > 0 then
			total += member.Kills / math.max(member.Deaths, 1)
			count += 1
		end
	end
	return total / math.max(count, 1)
end

----------------------------------------------------------------------
-- Anggota
----------------------------------------------------------------------

-- Attribute pemain diisi server (PlayerData) dan masih terbaca saat ia keluar
local function fill(member: any, player: Player): Member
	member.Name = player.DisplayName
	if player:GetAttribute("Level") then -- datanya sudah dimuat, jadi tanpa Rank berarti memang belum punya
		member.Rank = player:GetAttribute("Rank")
	end
	member.Level = player:GetAttribute("Level") or member.Level or 1
	member.Kills = player:GetAttribute("Kills") or member.Kills or 0
	member.Deaths = player:GetAttribute("Deaths") or member.Deaths or 0
	member.Wins = player:GetAttribute("Wins") or member.Wins or 0
	member.Weapon = player:GetAttribute("FavoriteWeapon") or member.Weapon
	member.WeaponKills = player:GetAttribute("FavoriteWeaponKills") or member.WeaponKills or 0
	return member
end
CrewData.Fill = fill

local function summaryKey(member: Member): string
	return `{member.Name}|{member.Level}|{member.Kills}|{member.Deaths}|{member.Wins}|{member.Rank}|{member.Weapon}|{member.WeaponKills}`
end

local function countOf(list: { [string]: any }): number
	local count = 0
	for _ in list do
		count += 1
	end
	return count
end
CrewData.Count = countOf

-- Pengganti leader: Officer terlama, lalu Member terlama
function CrewData.Heir(crew: Crew): string?
	local best: string? = nil
	for id, member in crew.Members do
		local other = best and crew.Members[best]
		local rank, otherRank = Config.Rank[member.Role], other and Config.Rank[other.Role]
		if not other or rank < otherRank or (rank == otherRank and (member.JoinedAt < other.JoinedAt or (member.JoinedAt == other.JoinedAt and id < best :: string))) then
			best = id
		end
	end
	return best
end

-- Detik sampai pemain boleh masuk atau membuat crew lagi
function CrewData.WaitOf(data: PlayerData.Data): number
	return math.max(0, data.Crew.LeftAt + Config.JoinDelay - os.time())
end

local function forget(player: Player, id: string)
	PlayerData.Update(player, function(data)
		if data.Crew.Id == id then
			data.Crew.Id = ""
			show(player, nil)
		end
	end)
end

-- Satu pekerjaan crew per pemain, supaya menekan dua kali tidak membayar atau masuk dua kali
local function exclusive(player: Player, action: () -> string?): string?
	if busy[player] then
		return "PLEASE WAIT"
	end
	busy[player] = true
	active += 1
	local ok, result = pcall(action)
	active -= 1
	busy[player] = nil
	if not ok then
		warn(`Crew action failed: {result}`)
		return BUSY
	end
	return result
end

function CrewData.IsBusy(player: Player): boolean
	return busy[player] == true
end

-- Mencocokkan id crew di data pemain dengan daftar anggota: dikeluarkan saat offline, atau terputus di tengah membuat crew
function CrewData.Verify(player: Player)
	exclusive(player, function()
		local data = PlayerData.Get(player)
		local id = if data then data.Crew.Id else ""
		if id == "" then
			return nil
		end
		local crew, failed = CrewData.Read(id, true)
		if failed then
			return nil
		end
		local member = crew and crew.Members[memberId(player)]
		if member then
			written[player] = summaryKey(member)
		end
		PlayerData.Update(player, function(saved)
			if not crew then
				saved.Coins += saved.Crew.Paid -- crew yang sudah dibayar tidak pernah tersimpan
			end
			saved.Crew.Paid = 0
			if not member then
				saved.Crew.Id = ""
			end
		end)
		if not member then
			show(player, nil)
		end
		return nil
	end)
end

-- Keputusan orang lain tentang pemain ini: langsung kalau ia di server ini, selain itu lewat pesan yang menunggu sampai ia masuk
local function tell(userId: number, message: { Type: string, [string]: any })
	active += 1
	local player = Players:GetPlayerByUserId(userId)
	if not (player and PlayerData.Get(player) and PlayerData.Messages[message.Type](player, message)) then
		PlayerData.Send(userId, message)
	end
	active -= 1
end

-- Namanya sudah ada di daftar anggota crew itu. Kalau sementara itu ia masuk crew lain, namanya dihapus lagi
function PlayerData.Messages.CrewAccepted(player: Player, message: any): boolean
	while busy[player] do
		task.wait()
	end
	local data = PlayerData.Get(player)
	if not data then
		return false
	end
	if data.Crew.Id == "" and CrewData.WaitOf(data) == 0 then
		PlayerData.Update(player, function(saved)
			saved.Crew.Id = message.Id
		end)
		CrewData.Verify(player)
		if data.Crew.Id == message.Id then
			CrewData.Notify(player, `WELCOME TO {player:GetAttribute("CrewName") or "THE CREW"}`)
		end
	elseif data.Crew.Id ~= message.Id then
		change(message.Id, function(crew)
			crew.Members[memberId(player)] = nil
			return nil
		end)
	end
	return true
end

-- Dikeluarkan juga terkena jeda, dihitung dari saat dikeluarkan
function PlayerData.Messages.CrewKicked(player: Player, message: any): boolean
	local data = PlayerData.Get(player)
	if not data then
		return false
	end
	if data.Crew.Id == message.Id or data.Crew.Id == "" then
		PlayerData.Update(player, function(saved)
			saved.Crew.LeftAt = math.max(saved.Crew.LeftAt, message.At)
		end)
		forget(player, message.Id)
		CrewData.Notify(player, "YOU WERE REMOVED FROM THE CREW")
	end
	return true
end

----------------------------------------------------------------------
-- Membuat, masuk, keluar, dan jabatan. Semuanya yield dan mengembalikan alasan kalau ditolak
----------------------------------------------------------------------

local function freeToJoin(player: Player): string?
	local data = PlayerData.Get(player)
	if not data then
		return "YOUR DATA IS STILL LOADING"
	elseif data.Crew.Id ~= "" then
		return "YOU ARE ALREADY IN A CREW"
	elseif CrewData.WaitOf(data) > 0 then
		return "YOU WERE IN A CREW IN THE LAST 24 HOURS"
	end
	return nil
end

local function canCreate(player: Player): string?
	local refused = freeToJoin(player)
	if refused then
		return refused
	end
	local data = PlayerData.Get(player) :: PlayerData.Data
	if (Rewards.LevelOf(data.XP)) < Config.MinLevel then
		return `REACH LEVEL {Config.MinLevel} FIRST`
	elseif data.Coins < Config.Cost then
		return "NOT ENOUGH COINS"
	end
	return nil
end

local function tagKey(tag: string): string
	return "#" .. tag -- nama tidak bisa berisi #, jadi tidak bertabrakan
end

local function release(key: string)
	request(function()
		names():RemoveAsync(key)
	end)
end

-- key = nama, atau tagKey. false = sudah dipakai; nil = gagal dibaca
local function claim(key: string, id: string): boolean?
	local replace: string? = nil
	for _ = 1, 2 do
		local holder: any = nil
		local ok = request(function()
			names():UpdateAsync(key, function(old: any)
				holder = if old and old.Id ~= id and old.Id ~= replace then old else nil
				return if holder then nil else { Id = id, At = os.time() }
			end)
		end)
		if not ok then
			return nil
		elseif not holder then
			return true
		end
		if os.time() - holder.At < STALE_NAME then
			break
		end
		local crew, failed = CrewData.Read(holder.Id, true)
		if crew or failed then
			break
		end
		replace = holder.Id
	end
	return false
end

function CrewData.Create(player: Player, nameText: string, tagText: string, color: number, logo: number): string?
	return exclusive(player, function()
		local name, tag = Config.CleanName(nameText), Config.CleanTag(tagText)
		if #name < Config.MinName or #name > Config.MaxName then
			return `USE {Config.MinName} TO {Config.MaxName} LETTERS FOR THE NAME`
		elseif #tag < Config.MinTag or #tag > Config.MaxTag then
			return `USE {Config.MinTag} TO {Config.MaxTag} LETTERS FOR THE TAG`
		elseif not Config.Colors[color] then
			return "PICK A COLOR"
		elseif logo % 1 ~= 0 or logo < 1 or logo > Config.Logos.Count then
			return "PICK A LOGO"
		end
		local refused = canCreate(player)
		if refused then
			return refused
		end
		for what, text in { NAME = name, TAG = tag } do
			local ok, clean = pcall(function()
				return TextService:FilterStringAsync(text, player.UserId):GetNonChatStringForBroadcastAsync()
			end)
			if not ok then
				return `COULDN'T CHECK THE {what}. TRY AGAIN`
			elseif clean ~= text then
				return `THAT {what} IS NOT ALLOWED`
			end
		end
		local id = string.gsub(HttpService:GenerateGUID(false), "-", "")
		local free = claim(name, id)
		if not free then
			return if free == nil then BUSY else "THAT NAME IS TAKEN"
		end
		free = claim(tagKey(tag), id)
		if not free then
			release(name)
			return if free == nil then BUSY else "THAT TAG IS TAKEN"
		end
		refused = canCreate(player) -- coins bisa sudah dipakai selama menunggu
		if refused then
			release(name)
			release(tagKey(tag))
			return refused
		end
		PlayerData.Update(player, function(data)
			data.Coins -= Config.Cost
			data.Crew.Id, data.Crew.Paid = id, Config.Cost
		end)
		local crew: Crew = {
			Id = id,
			Name = name,
			Tag = tag,
			Color = color,
			Logo = logo,
			CreatedAt = os.time(),
			Points = 0,
			Members = { [memberId(player)] = fill({ Role = "Leader", JoinedAt = os.time() }, player) },
		}
		local saved = request(function()
			crews():SetAsync(keyOf(id), crew)
		end)
		PlayerData.Update(player, function(data)
			if not saved then
				data.Coins += data.Crew.Paid
				data.Crew.Id = ""
			end
			data.Crew.Paid = 0
		end)
		if not saved then
			release(name)
			release(tagKey(tag))
			return BUSY
		end
		remember(id, crew)
		written[player] = summaryKey(crew.Members[memberId(player)])
		rank(id, 0)
		listedAt = -math.huge
		return nil
	end)
end

-- inviterId = pengundangnya, yang harus masih Leader atau Officer; nil = masuk sendiri, hanya kalau crew-nya Open
function CrewData.Join(player: Player, id: string, inviterId: number?): string?
	return exclusive(player, function()
		local refused = freeToJoin(player)
		if refused then
			return refused
		end
		PlayerData.Update(player, function(data)
			data.Crew.Id = id
		end)
		local crew, failed = change(id, function(crew)
			local inviter = if inviterId then crew.Members[tostring(inviterId)] else nil
			if inviterId and (not inviter or inviter.Role == "Member") then
				return "THIS INVITE IS NO LONGER VALID"
			elseif not inviterId and not crew.Open then
				return "THIS CREW TAKES REQUESTS ONLY"
			elseif not crew.Members[memberId(player)] and countOf(crew.Members) >= Config.MaxMembers then
				return "THE CREW IS FULL"
			end
			crew.Members[memberId(player)] = fill({ Role = "Member", JoinedAt = os.time() }, player)
			if crew.Requests then
				crew.Requests[memberId(player)] = nil
			end
			return nil
		end)
		if not crew then
			forget(player, id)
			return failed
		end
		written[player] = summaryKey(crew.Members[memberId(player)])
		return nil
	end)
end

-- Meminta masuk. Permintaannya menunggu di data crew sampai Leader atau Officer menjawab
function CrewData.Request(player: Player, id: string): string?
	return exclusive(player, function()
		local refused = freeToJoin(player)
		if refused then
			return refused
		end
		local _, failed = change(id, function(crew)
			local requests = crew.Requests or {}
			if crew.Open then
				return "THIS CREW IS OPEN NOW. TRY AGAIN"
			elseif requests[memberId(player)] then
				return "YOU ALREADY SENT A REQUEST"
			elseif countOf(requests) >= Config.MaxRequests then
				return "THIS CREW HAS TOO MANY REQUESTS"
			end
			requests[memberId(player)] = fill({ At = os.time() }, player)
			crew.Requests = requests
			return nil
		end)
		return failed
	end)
end

-- Menjawab permintaan masuk; pemintanya boleh sedang offline
-- shortcut: kalau server mati tepat sebelum pesannya terkirim, namanya ada di daftar tetapi ia belum masuk; cukup minta lagi
function CrewData.Answer(player: Player, id: string, targetId: number, accept: boolean): string?
	local key = tostring(targetId)
	local known = CrewData.Read(id)
	if not known or not known.Requests or not known.Requests[key] then
		return "THAT REQUEST IS GONE"
	end
	local gone: string? = nil -- permintaannya dihapus karena tidak berlaku lagi
	if accept then
		local data = PlayerData.Peek(targetId)
		if not data then
			return BUSY
		elseif data.Crew.Id ~= "" then
			gone = "THAT PLAYER JOINED ANOTHER CREW"
		elseif CrewData.WaitOf(data) > 0 then
			gone = "THAT PLAYER WAS IN A CREW IN THE LAST 24 HOURS"
		end
	end
	local _, failed = change(id, function(crew)
		local actor = crew.Members[memberId(player)]
		local asked = crew.Requests and crew.Requests[key]
		if not actor or actor.Role == "Member" then
			return STAFF_ONLY
		elseif not asked then
			return "THAT REQUEST IS GONE"
		elseif accept and not gone then
			if countOf(crew.Members) >= Config.MaxMembers then
				return "THE CREW IS FULL"
			end
			local member = table.clone(asked)
			member.At, member.Role, member.JoinedAt = nil, "Member", os.time()
			crew.Members[key] = member
		end
		(crew.Requests :: any)[key] = nil
		return nil
	end)
	if accept and not gone and not failed then
		tell(targetId, { Type = "CrewAccepted", Id = id })
	end
	return failed or gone
end

function CrewData.SetOpen(player: Player, id: string, open: boolean): string?
	local _, failed = change(id, function(crew)
		local actor = crew.Members[memberId(player)]
		if not actor or actor.Role == "Member" then
			return STAFF_ONLY
		end
		crew.Open = open
		return nil
	end)
	return failed
end

function CrewData.Leave(player: Player): string?
	return exclusive(player, function()
		local data = PlayerData.Get(player)
		if not data or data.Crew.Id == "" then
			return nil
		end
		local id, before = data.Crew.Id, data.Crew.LeftAt
		PlayerData.Update(player, function(saved)
			saved.Crew.LeftAt = os.time()
		end)
		local crew, failed = change(id, function(crew)
			local member = crew.Members[memberId(player)]
			crew.Members[memberId(player)] = nil
			local heir = CrewData.Heir(crew)
			if not heir then
				crew.Closed = true
			elseif member and member.Role == "Leader" then
				crew.Members[heir].Role = "Leader"
			end
			return nil
		end)
		if failed == BUSY then
			PlayerData.Update(player, function(saved)
				saved.Crew.LeftAt = before
			end)
			return failed
		end
		forget(player, id)
		if crew and crew.Closed then
			cache[id], ranked[id] = nil, nil
			release(crew.Name)
			if crew.Tag then
				release(tagKey(crew.Tag))
			end
			request(function()
				crews():RemoveAsync(keyOf(id))
			end)
			request(function()
				ranks():RemoveAsync(id)
			end)
		end
		return nil
	end)
end

function CrewData.Kick(player: Player, id: string, targetId: number): string?
	local _, failed = change(id, function(crew)
		local actor, target = crew.Members[memberId(player)], crew.Members[tostring(targetId)]
		if not target then
			return "THAT PLAYER ALREADY LEFT"
		elseif not actor or actor.Role == "Member" or Config.Rank[actor.Role] >= Config.Rank[target.Role] then
			return "YOU CAN'T REMOVE THIS PLAYER"
		end
		crew.Members[tostring(targetId)] = nil
		return nil
	end)
	if not failed then
		tell(targetId, { Type = "CrewKicked", Id = id, At = os.time() })
	end
	return failed
end

-- role = "Officer" atau "Member"; hanya leader
function CrewData.SetRole(player: Player, id: string, targetId: number, role: string): string?
	local _, failed = change(id, function(crew)
		local actor, target = crew.Members[memberId(player)], crew.Members[tostring(targetId)]
		if not target then
			return "THAT PLAYER ALREADY LEFT"
		elseif not actor or actor.Role ~= "Leader" or target == actor then
			return "ONLY THE LEADER CAN DO THIS"
		end
		target.Role = role
		return nil
	end)
	return failed
end

-- Dari admin menu: nama dan tag diganti yang netral. Yang lama tetap terkunci selama crew-nya ada, jadi tidak bisa dipakai lagi
function CrewData.ResetName(id: string): string?
	for _ = 1, 3 do
		local tag = string.sub(string.upper(HttpService:GenerateGUID(false)), 1, Config.MaxTag)
		local name = "CREW " .. tag
		if claim(name, id) and claim(tagKey(tag), id) then
			local _, failed = change(id, function(crew)
				crew.Name, crew.Tag = name, tag
				return nil
			end)
			listedAt = -math.huge
			return failed
		end
	end
	return BUSY
end

----------------------------------------------------------------------
-- Poin dan ringkasan anggota. Poin dikumpulkan di memori, lalu dikirim sekali per crew setelah match dan saat pemain keluar
----------------------------------------------------------------------

function CrewData.AddPoints(player: Player, amount: number)
	pending[player.UserId] = (pending[player.UserId] or 0) + amount
end

local function save(id: string, list: { Player })
	local points: { [Player]: number } = {}
	local total = 0
	for _, player in list do
		points[player] = pending[player.UserId] or 0
		pending[player.UserId] = nil
	end
	local crew, failed = change(id, function(crew)
		total = 0
		for _, player in list do
			local member = crew.Members[memberId(player)]
			if member then -- yang sudah dikeluarkan tidak lagi menyumbang poin
				fill(member, player)
				total += points[player]
			end
		end
		crew.Points += total
		return nil
	end)
	for _, player in list do
		if player.Parent ~= Players then
			continue
		elseif failed == BUSY then
			CrewData.AddPoints(player, points[player]) -- dicoba lagi setelah match berikutnya atau saat keluar
		elseif crew and crew.Members[memberId(player)] then
			written[player] = summaryKey(crew.Members[memberId(player)])
		elseif not busy[player] then
			forget(player, id)
		end
	end
end

function CrewData.Flush()
	local groups: { [string]: { Player } } = {}
	for _, player in Players:GetPlayers() do
		local id = player:GetAttribute("CrewId")
		if id and id ~= "" then
			groups[id] = groups[id] or {}
			table.insert(groups[id], player)
		else
			pending[player.UserId] = nil
		end
	end
	for id, list in groups do
		task.spawn(save, id, list)
	end
end

----------------------------------------------------------------------
-- Online
----------------------------------------------------------------------

function CrewData.PlaceOf(player: Player): string
	return if player:GetAttribute("InArena") then "FFA" elseif workspace:GetAttribute("WeaponZone") then "Lobby" else "Match"
end

local function onlineMap(): MemoryStoreHashMap
	return MemoryStoreService:GetHashMap("CrewOnline" .. SUFFIX)
end

-- Mengabarkan anggota crew ini yang ada di server ini; gone = yang baru keluar
local function beat(id: string, gone: Player?)
	local ok, message = pcall(function()
		onlineMap():UpdateAsync(id, function(old: any)
			local list: { [string]: Online } = old or {}
			for key, entry in list do
				if os.time() - entry.At > ONLINE_TIME then
					list[key] = nil
				end
			end
			-- Server tujuannya mungkin sudah lebih dulu mengabarkan; yang dihapus hanya kabar dari sini
			local last = gone and list[memberId(gone)]
			if gone and last and last.Server == CrewData.Server then
				list[memberId(gone)] = nil
			end
			for _, player in Players:GetPlayers() do
				if player ~= gone and player:GetAttribute("CrewId") == id then
					list[memberId(player)] = { Place = CrewData.PlaceOf(player), Server = CrewData.Server, At = os.time() }
				end
			end
			return list
		end, ONLINE_TIME)
	end)
	if not ok then
		warn(`Crew online failed: {message}`) -- dicoba lagi semenit kemudian
	end
end

function CrewData.Online(id: string): { [string]: Online }
	local saved = onlineCache[id]
	if saved and os.clock() - saved.At < CACHE_TIME then
		return saved.List
	end
	local list: { [string]: Online } = {}
	pcall(function()
		for key, entry in onlineMap():GetAsync(id) or {} do
			if os.time() - entry.At <= ONLINE_TIME then
				list[key] = entry
			end
		end
	end)
	onlineCache[id] = { List = list, At = os.clock() }
	return list
end

task.spawn(function()
	while true do
		task.wait(BEAT)
		local ids: { [string]: boolean } = {}
		for _, player in Players:GetPlayers() do
			local id = player:GetAttribute("CrewId")
			if id and id ~= "" then
				ids[id] = true
			end
		end
		for id in ids do
			task.spawn(beat, id)
		end
		for id, saved in cache do -- crew yang anggotanya sudah tidak di sini
			if os.clock() - saved.At > BEAT * 5 then
				cache[id], onlineCache[id], ranked[id], positions[id] = nil, nil, nil, nil
			end
		end
	end
end)

local function onPlayerAdded(player: Player)
	local function announce()
		local id = player:GetAttribute("CrewId")
		if id and id ~= "" then
			beat(id)
		end
	end
	player:GetAttributeChangedSignal("CrewId"):Connect(announce)
	announce()
	while player.Parent == Players and not PlayerData.Get(player) do
		task.wait(0.5)
	end
	if player.Parent == Players then
		CrewData.Verify(player)
	end
end
Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	local id = player:GetAttribute("CrewId")
	local last = written[player]
	if id and id ~= "" then
		task.spawn(beat, id, player)
		if (pending[player.UserId] or 0) > 0 or summaryKey(fill({}, player)) ~= last then
			save(id, { player })
		end
	end
	pending[player.UserId], written[player] = nil, nil
end)

game:BindToClose(function()
	local started = os.clock()
	task.wait() -- PlayerRemoving semua pemain berjalan dulu
	while active > 0 and os.clock() - started < 25 do
		task.wait(0.1)
	end
end)

return CrewData
