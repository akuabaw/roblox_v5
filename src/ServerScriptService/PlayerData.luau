--!strict
-- Data pemain yang tersimpan (GDD: Data pemain dan leaderboard), lewat ProfileStore. Satu-satunya tempat data dimuat dan disimpan.
-- Semua perubahan hanya terjadi di memori. ProfileStore menyimpannya tiap 5 menit dan saat pemain pergi, jadi banyaknya kill,
-- klaim, atau pembelian tidak menambah permintaan ke DataStore.
-- Client membaca hasilnya dari attribute pemain (fungsi sync); mengubah attribute di client tidak berpengaruh apa-apa di sini.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local ProfileStore = require(ServerScriptService.ProfileStore) :: any
local Rewards = require(ReplicatedStorage.Config.Rewards)
local Shop = require(ReplicatedStorage.Config.Shop)

local DAY = 86400 -- detik

-- Field baru boleh ditambah: pemain lama otomatis mendapat nilai awalnya. Jangan mengganti nama atau arti field yang sudah ada.
-- Isi tabel hanya angka, string, boolean, dan tabel; Color3 atau Instance membuat penyimpanan gagal.
local TEMPLATE = {
	XP = 0, -- total; level dihitung dari sini
	Coins = 0,
	Casual = { Kills = 0, Deaths = 0, Matches = 0, Wins = 0, Losses = 0 }, -- hanya melawan pemain asli
	WeaponKills = {} :: { [string]: number },
	Loadout = {} :: { [string]: string }, -- slot -> nama senjata
	OwnedSkins = {} :: { [string]: boolean }, -- Id di Config/Shop
	EquippedSkins = {} :: { [string]: string }, -- nama senjata -> Id skin
	Daily = { Day = 0, ClaimedOn = 0 }, -- hari terakhir yang diklaim (1-7), dan tanggalnya (hari ke-n UTC)
	Quests = {} :: { [string]: Quest },
	-- Id "" = tidak punya crew. LeftAt = waktu terakhir keluar; Paid = coins yang dibayar selama crew-nya belum tersimpan.
	-- Hanya diubah ServerScriptService/CrewData
	Crew = { Id = "", LeftAt = 0, Paid = 0 },
}
export type Quest = { Period: number, Progress: number, Claimed: boolean }
export type Data = typeof(TEMPLATE)

-- Tes di Studio tidak pernah menyentuh data pemain asli
local store = ProfileStore.New(if RunService:IsStudio() then "PlayerData_Studio" else "PlayerData", TEMPLATE)

local profiles: { [Player]: any } = {}
local waiting: { [Player]: { (Data) -> () } } = {} -- perubahan yang datang sebelum datanya selesai dimuat

local PlayerData = {}

-- Penerima pesan dari server lain, menurut Type-nya; ditambah juga oleh CrewData. Mengembalikan true kalau sudah dikerjakan
PlayerData.Messages = {} :: { [string]: (Player, any) -> boolean }

local function keyOf(userId: number): string
	return `User_{userId}`
end

local function today(): number
	return os.time() // DAY
end

-- Progres quest di periode sekarang; yang lama dimulai dari nol, dan hadiahnya masuk otomatis kalau sudah selesai tetapi belum
-- diklaim. Mingguan berganti Senin 00.00 UTC
function PlayerData.Quest(data: Data, id: string): Quest
	local period = if Rewards.Quests[id].Period == "Daily" then today() else (today() + 3) // 7
	local quest = data.Quests[id]
	if not quest or quest.Period ~= period then
		if quest and not quest.Claimed and quest.Progress >= Rewards.Quests[id].Target then
			data.Coins += Rewards.Quests[id].Coins
		end
		quest = { Period = period, Progress = 0, Claimed = false }
		data.Quests[id] = quest
	end
	return quest
end

function PlayerData.AddProgress(data: Data, stat: string, amount: number)
	for id, config in Rewards.Quests do
		if config.Stat == stat then
			local quest = PlayerData.Quest(data, id)
			quest.Progress = math.min(quest.Progress + amount, config.Target)
		end
	end
end

-- Hari yang tampil di menu Daily, dan apakah hari ini sudah diklaim
function PlayerData.DailyDay(data: Data): (number, boolean)
	local daily = data.Daily
	if daily.ClaimedOn >= today() then
		return daily.Day, true
	end
	return if daily.ClaimedOn == today() - 1 then daily.Day % #Rewards.Daily + 1 else 1, false
end

function PlayerData.ClaimDaily(data: Data): number?
	local day, claimed = PlayerData.DailyDay(data)
	if claimed then
		return nil
	end
	data.Daily.Day, data.Daily.ClaimedOn = day, today()
	return day
end

local function sync(player: Player, data: Data)
	for id in Rewards.Quests do
		PlayerData.Quest(data, id) -- lebih dulu, karena pergantian periode bisa menambah Coins
	end
	local level, inside = Rewards.LevelOf(data.XP)
	local day, claimed = PlayerData.DailyDay(data)
	local favorite: string?, most = nil, 0
	for name, count in data.WeaponKills do
		if count > most or (count == most and favorite and name < favorite) then
			favorite, most = name, count
		end
	end
	local values: { [string]: any } = {
		Level = level,
		XP = inside / Rewards.Needed(level), -- bagian 0-1 dari level ini
		Coins = data.Coins,
		Kills = data.Casual.Kills,
		Deaths = data.Casual.Deaths,
		Wins = data.Casual.Wins,
		FavoriteWeapon = favorite,
		FavoriteWeaponKills = most,
		DailyDay = day,
		DailyClaimed = claimed,
		CrewId = data.Crew.Id,
	}
	for id in Rewards.Quests do
		local quest = PlayerData.Quest(data, id)
		values["Quest_" .. id] = quest.Progress
		values["QuestClaimed_" .. id] = quest.Claimed
	end
	for name, value in values do
		player:SetAttribute(name, value)
	end
	-- Skin_<senjata> = warna yang dipasang Combat; Owned_<Id> = "Owned" atau "Equipped" untuk menu Shop
	local colors: { [string]: Color3 | false } = {}
	for _, category in Shop do
		for _, item in category.Items do
			local equipped = data.EquippedSkins[item.Weapon] == item.Id
			colors[item.Weapon] = if equipped then item.Color else colors[item.Weapon] or false
			player:SetAttribute("Owned_" .. item.Id, if equipped then "Equipped" elseif data.OwnedSkins[item.Id] then "Owned" else nil)
		end
	end
	for weapon, color in colors do
		player:SetAttribute("Skin_" .. weapon, color or nil)
	end
end

-- Mengubah data sekarang juga, atau begitu datanya selesai dimuat. change tidak boleh yield
function PlayerData.Update(player: Player, change: (Data) -> ())
	local profile = profiles[player]
	if profile then
		change(profile.Data)
		sync(player, profile.Data)
	elseif player.Parent == Players then
		waiting[player] = waiting[player] or {}
		table.insert(waiting[player], change)
	end
end

-- nil = belum selesai dimuat
function PlayerData.Get(player: Player): Data?
	local profile = profiles[player]
	return if profile then profile.Data else nil
end

-- Data pemain yang mungkin offline atau di server lain; hanya untuk dibaca, dan bisa tertinggal sampai 5 menit. Yield
function PlayerData.Peek(userId: number): Data?
	local player = Players:GetPlayerByUserId(userId)
	local data = if player then PlayerData.Get(player) else nil
	if data then
		return data
	end
	local profile = store:GetAsync(keyOf(userId))
	if not profile then
		return nil
	end
	profile:Reconcile()
	return profile.Data
end

-- Untuk data yang mungkin sedang dipegang server lain atau tidak dimuat sama sekali: pesannya diproses saat datanya dibuka. Yield
function PlayerData.Send(userId: number, message: { Type: string, [string]: any })
	store:MessageAsync(keyOf(userId), message)
end

function PlayerData.Messages.CasualLoss(player: Player): boolean
	PlayerData.Update(player, function(data)
		data.Casual.Matches += 1
		data.Casual.Losses += 1
	end)
	return true
end

-- Pemain yang keluar dari match dan tidak kembali
function PlayerData.SendLoss(userId: number)
	task.spawn(PlayerData.Send, userId, { Type = "CasualLoss" })
end

local function onPlayerAdded(player: Player)
	-- Kalau DataStore sedang gangguan, dicoba terus selama pemain masih di sini; ia tetap bisa bermain sementara itu
	local profile = store:StartSessionAsync(keyOf(player.UserId), {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if not profile then
		if player.Parent == Players and not ProfileStore.IsClosing then
			player:Kick("Your data was opened on another server. Please rejoin.")
		end
		return
	end
	if player.Parent ~= Players then
		profile:EndSession()
		return
	end
	profile:AddUserId(player.UserId) -- untuk permintaan hapus data (GDPR)
	profile:Reconcile()
	profiles[player] = profile
	-- Server lain mengambil datanya. Lebih baik keluar daripada bermain tanpa tersimpan
	profile.OnSessionEnd:Connect(function()
		if profiles[player] == profile and not ProfileStore.IsClosing then
			profiles[player] = nil
			player:Kick("Your data was opened on another server. Please rejoin.")
		end
	end)
	for _, change in waiting[player] or {} do
		change(profile.Data)
	end
	waiting[player] = nil
	profile:MessageHandler(function(message: any, processed: () -> ())
		local handle = PlayerData.Messages[message.Type]
		if handle and handle(player, message) then
			processed()
		end
	end)
	sync(player, profile.Data)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end
Players.PlayerRemoving:Connect(function(player)
	local profile = profiles[player]
	profiles[player], waiting[player] = nil, nil
	if profile then
		profile:EndSession() -- menyimpan, lalu melepas kunci untuk server berikutnya
	end
end)

-- Hari berganti saat pemain sedang bermain: daily terbuka dan quest mulai dari nol
task.spawn(function()
	local shown = today()
	while true do
		task.wait(30)
		if today() ~= shown then
			shown = today()
			for player, profile in profiles do
				sync(player, profile.Data)
			end
		end
	end
end)

return PlayerData
