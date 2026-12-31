--!strict
-- Leaderboard pemain dari semua server (GDD: Data pemain dan leaderboard). Lobby dan Match menulis nilai pemainnya ke OrderedDataStore,
-- hanya yang berubah; Lobby juga membacanya untuk mengisi papan LEADERBOARD dan TOP PLAYERS.
-- Key = UserId. Untuk permintaan hapus data (GDPR), hapus juga key itu di semua store yang namanya diawali Board_.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")

local Ranked = require(ReplicatedStorage.Config.Ranked)
local RankLogo = require(ReplicatedStorage.RankLogo)

local REFRESH = 120 -- detik antar penulisan dan pembacaan
local TURN = 10 -- detik sebelum panel dengan dua isi berganti
local ROWS = 8 -- baris di tiap panel
local SUFFIX = if RunService:IsStudio() then "_Studio" else "" -- tes di Studio tidak masuk leaderboard asli

type Board = { Title: string, Value: (Player) -> number?, Text: (number) -> string }
type Row = { Number: TextLabel, Name: TextLabel, Score: TextLabel, Logo: Frame, SetRank: (number?) -> (), X: number, Width: number }
type Panel = { Boards: { string }, Title: TextLabel, Rows: { Row } }

-- Attribute diisi PlayerData di server dan masih terbaca saat pemain keluar
local function attribute(name: string): (Player) -> number?
	return function(player)
		return player:GetAttribute(name) :: number?
	end
end

local BOARDS: { [string]: Board } = {
	Rank = { Title = "RANK", Value = attribute("Rank"), Text = tostring }, -- kosong selama penempatan
	Level = {
		Title = "LEVEL",
		-- Level dan kemajuannya dalam satu angka, supaya yang levelnya sama tetap berurutan
		Value = function(player)
			return player:GetAttribute("Level") * 1000 + math.min(player:GetAttribute("XP") * 1000 // 1, 999)
		end,
		Text = function(value)
			return `LV {value // 1000}`
		end,
	},
	CasualWins = { Title = "CASUAL WINS", Value = attribute("Wins"), Text = tostring },
	CasualKills = { Title = "CASUAL KILLS", Value = attribute("Kills"), Text = tostring },
	RankedWins = { Title = "RANKED WINS", Value = attribute("RankWins"), Text = tostring },
	RankedKills = { Title = "RANKED KILLS", Value = attribute("RankKills"), Text = tostring },
}

local function storeOf(name: string): OrderedDataStore
	-- Rating dimulai lagi tiap season, jadi tiap season punya leaderboard sendiri
	local season = if name == "Rank" then `_S{Ranked.SeasonOf(os.time())}` else ""
	return DataStoreService:GetOrderedDataStore(`Board_{name}{season}{SUFFIX}`)
end

----------------------------------------------------------------------
-- Menulis
----------------------------------------------------------------------

local written: { [Player]: { [string]: number } } = {} -- nilai yang terakhir ditulis server ini
local active = 0 -- penulisan yang belum selesai; server menunggunya sebelum tutup

local function remove(userId: number)
	active += 1
	for name in BOARDS do
		for attempt = 1, 3 do
			local ok, message = pcall(function()
				storeOf(name):RemoveAsync(tostring(userId))
			end)
			if ok then
				break
			end
			warn(`Leaderboard remove failed: {message}`)
			task.wait(2 ^ attempt)
		end
	end
	active -= 1
end
-- Dari Services/Admin: UserId yang dihapus dari semua papan, juga yang sedang offline
local removeEvent = Instance.new("BindableEvent")
removeEvent.Name = "RemovePlayer"
removeEvent.Parent = script
removeEvent.Event:Connect(remove)

-- Yang gagal ditulis dicoba lagi di putaran berikutnya, atau di server berikutnya yang dimasuki pemain
local function save(player: Player)
	if not player:GetAttribute("Level") then
		return -- datanya belum dimuat
	elseif player:GetAttribute("BoardHidden") then
		if written[player] then -- server ini sempat menulisnya sebelum disembunyikan
			written[player] = nil
			remove(player.UserId)
		end
		return
	end
	local last = written[player] or {}
	written[player] = last
	active += 1
	for name, board in BOARDS do
		local value = board.Value(player)
		if value and value > 0 and value ~= last[name] then
			local ok, message = pcall(function()
				storeOf(name):SetAsync(tostring(player.UserId), value)
			end)
			if ok then
				last[name] = value
			else
				warn(`Leaderboard write failed: {message}`)
			end
		end
	end
	active -= 1
end

Players.PlayerRemoving:Connect(function(player)
	save(player)
	written[player] = nil
end)

game:BindToClose(function()
	local started = os.clock()
	task.wait() -- PlayerRemoving semua pemain berjalan dulu
	while active > 0 and os.clock() - started < 25 do
		task.wait(0.1)
	end
end)

----------------------------------------------------------------------
-- Papan di Lobby
----------------------------------------------------------------------

local entries: { [string]: { { key: string, value: number } } } = {}
local names: { [string]: string } = {} -- UserId -> nama tampilan
local panels: { Panel } = {}
local turn = 0

local function addPanel(frame: any, boards: { string })
	local panel: Panel = { Boards = boards, Title = frame.Header.Title, Rows = {} }
	for index = 1, ROWS do
		local row = frame["Row" .. index]
		local number = row.PlayerName:Clone()
		number.Name = "Number"
		number.Position, number.Size = UDim2.new(), UDim2.fromScale(1, 1)
		number.TextXAlignment = Enum.TextXAlignment.Center
		number.Text = tostring(index)
		if index <= 3 then
			number.TextColor3 = frame.BackgroundColor3 -- kotak juara berwarna terang
		end
		number.Parent = row.Rank
		for _, label in { number, row.PlayerName, row.Score } do
			label.TextScaled = false -- supaya nama pendek dan panjang sama besar
			label.TextSize = math.min(row.PlayerName.Size.Y.Offset * 0.85, 34)
			label.TextTruncate = Enum.TextTruncate.AtEnd
		end
		local height = row.Size.Y.Offset
		local size = height * 0.86 // 1
		local x = row.PlayerName.Position.X.Offset
		local logo, setRank = RankLogo.New(x, (height - size) / 2, size, row)
		logo.Visible = false
		panel.Rows[index] = {
			Number = number, Name = row.PlayerName, Score = row.Score, Logo = logo, SetRank = setRank, X = x, Width = row.PlayerName.Size.X.Offset,
		}
	end
	table.insert(panels, panel)
end

local function render()
	for _, panel in panels do
		local name = panel.Boards[turn % #panel.Boards + 1]
		local board, list = BOARDS[name], entries[name] or {}
		panel.Title.Text = board.Title
		for index, row in panel.Rows do
			local entry = list[index]
			local ranked = name == "Rank" and entry ~= nil
			local shift = if ranked then row.Logo.Size.X.Offset + 10 else 0
			row.Logo.Visible = ranked
			if ranked then
				row.SetRank(entry.value)
			end
			row.Name.Position = UDim2.fromOffset(row.X + shift, row.Name.Position.Y.Offset)
			row.Name.Size = UDim2.fromOffset(row.Width - shift, row.Name.Size.Y.Offset)
			row.Name.Text = if entry then names[entry.key] or "PLAYER" elseif index == 1 and entries[name] then "NO PLAYERS YET" else ""
			row.Score.Text = if entry then board.Text(entry.value) else ""
		end
	end
end

local function read()
	for name in BOARDS do
		local ok, page = pcall(function()
			return storeOf(name):GetSortedAsync(false, ROWS):GetCurrentPage()
		end)
		if ok then
			entries[name] = page :: any
		else
			warn(`Leaderboard read failed: {page}`) -- isi yang lama tetap tampil
		end
	end
	local missing, listed = {}, {}
	for _, list in entries do
		for _, entry in list do
			if not names[entry.key] and not listed[entry.key] then
				listed[entry.key] = true
				table.insert(missing, tonumber(entry.key))
			end
		end
	end
	if #missing > 0 then
		local ok, infos = pcall(function()
			return UserService:GetUserInfosByUserIdsAsync(missing)
		end)
		if ok then
			for _, info in infos do
				names[tostring(info.Id)] = string.upper(info.DisplayName)
			end
		else
			warn(`Leaderboard names failed: {infos}`)
		end
	end
	render()
end

local inLobby = workspace:GetAttribute("WeaponZone") ~= nil
if inLobby then
	local screens = (workspace :: any).Lobby.Screens
	local wall = screens.Leaderboard.SurfaceGui.Frame
	addPanel(wall.Board1, { "CasualWins", "RankedWins" })
	addPanel(wall.Board2, { "Rank" })
	addPanel(wall.Board3, { "CasualKills", "RankedKills" })
	addPanel(screens.TopPlayers.SurfaceGui.Frame.Board, { "Level", "Rank" })
	task.spawn(function()
		while true do
			render()
			task.wait(TURN)
			turn += 1
		end
	end)
end

while true do
	for _, player in Players:GetPlayers() do
		if player.Parent == Players then -- bisa keluar selama menunggu yang lain
			save(player)
		end
	end
	if inLobby then
		read()
	end
	task.wait(REFRESH)
end
