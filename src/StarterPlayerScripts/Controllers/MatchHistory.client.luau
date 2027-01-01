--!strict
-- Match History di Profile Lobby: 10 match terakhir Casual dan Ranked, lalu papan skor lengkap match yang diklik. Halamannya
-- menggantikan isi ProfileMenu milik Controllers.LobbyPanels (attribute Owner = UserId pemilik profil). Data dari Services/MatchHistory.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local UserService = game:GetService("UserService")

if workspace:GetAttribute("WeaponZone") == nil then
	return -- bukan Lobby
end

local Interface = require(ReplicatedStorage:WaitForChild("Interface"))

local COLORS, HEAVY, BOLD = Interface.Colors, Interface.Heavy, Interface.Bold
local LEFT, CENTER, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local COUNT = 10 -- baris; sama dengan jumlah yang disimpan PlayerData
local HEIGHT = if UserInputService.TouchEnabled then 92 else 54 -- di HP lebih tinggi supaya mudah diketuk, jadi daftarnya digulir
local STEP = HEIGHT + 6
local RESULTS: { [string]: { Text: string, Color: Color3 } } = {
	Win = { Text = "VICTORY", Color = COLORS.Amber },
	Loss = { Text = "DEFEAT", Color = COLORS.Enemy },
	Draw = { Text = "DRAW", Color = COLORS.Bone },
}

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("MatchHistory") :: RemoteFunction
local panel = player:WaitForChild("PlayerGui"):WaitForChild("LobbyMenus"):WaitForChild("ProfileMenu") :: Frame
local profile = panel:WaitForChild("Content") :: Frame

local function makeFrame(class: string, name: string, x: number, y: number, width: number, height: number, parent: Instance): any
	local frame = Instance.new(class) :: any
	frame.Name = name
	frame.Position = UDim2.fromOffset(x, y)
	frame.Size = UDim2.fromOffset(width, height)
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Parent = parent
	return frame
end

local page = makeFrame("Frame", "History", 0, 0, 1490, 860, panel) :: Frame
page.AnchorPoint = Vector2.new(0.5, 0.5)
page.Position = UDim2.fromScale(0.5, 0.5)
page.Visible = false
Interface.Fit(page, 1600, 940, 0.3)
Interface.Plate("Frame", "Accent1", 40, 16, 40, 88, COLORS.Amber, 0, page)
Interface.Plate("Frame", "Accent2", 64, 16, 56, 88, COLORS.Amber, 0, page)
local title = Interface.Label("Title", "", 136, 8, 800, 104, HEAVY, COLORS.Bone, LEFT, page)
local info = Interface.Label("Info", "", 870, 48, 590, 30, BOLD, COLORS.Bone, RIGHT, page)
local footer = Interface.Label("Footer", "", 40, 796, 1000, 28, BOLD, COLORS.Bone, LEFT, page)
local message = Interface.Label("Message", "", 0, 400, 1490, 40, HEAVY, COLORS.Bone, CENTER, page)
local back = Interface.Plate("TextButton", "Back", 1200, 776, 270, 68, COLORS.Ink, 0.1, page) :: TextButton
Interface.Label("Title", "BACK", 0, 15, 270, 38, HEAVY, COLORS.Bone, CENTER, back)
local open = Interface.Plate("TextButton", "MatchHistory", 812, 776, 392, 68, COLORS.Amber, 0, profile) :: TextButton
Interface.Label("Title", "MATCH HISTORY", 0, 15, 392, 38, HEAVY, COLORS.Ink, CENTER, open)

local owner = 0 -- UserId pemilik riwayat yang tampil
local history: any = nil -- jawaban server; nil = belum ada
local mode = "Casual"
local selected: any = nil -- match yang papan skornya terbuka
local request = 0 -- jawaban untuk permintaan lama diabaikan

local function since(at: number): string
	local seconds = math.max(0, workspace:GetServerTimeNow() - at)
	return if seconds < 3600 then `{seconds // 60} MIN AGO` elseif seconds < 86400 then `{seconds // 3600} H AGO` else `{seconds // 86400} D AGO`
end

-- Tim pemilik riwayat, tim lawannya, dan barisnya sendiri
local function sidesOf(entry: any): (string, string, any)
	for side, rows in entry.Board do
		for _, row in rows do
			if row.Id == owner then
				return side, if side == "A" then "B" else "A", row
			end
		end
	end
	return "A", "B", nil
end

local function ratingOf(entry: any): string
	return if entry.Change then string.format("%+d", entry.Change) else "PLACEMENT"
end

----------------------------------------------------------------------
-- Daftar match
----------------------------------------------------------------------

local list = makeFrame("Frame", "List", 0, 0, 1490, 760, page) :: Frame
local tabs: { [string]: { Button: TextButton, Title: TextLabel } } = {}
for index, name in { "Casual", "Ranked" } do
	local button = Interface.Plate("TextButton", name, 950 + (index - 1) * 252, 30, 264, 68, COLORS.Ink, 0.1, list) :: TextButton
	tabs[name] = { Button = button, Title = Interface.Label("Title", string.upper(name), 0, 15, 264, 38, HEAVY, COLORS.Bone, CENTER, button) }
end
local COLUMNS: { { any } } = { -- nama, x, lebar, ukuran huruf, huruf, sisi
	{ "RESULT", 46, 210, 34, HEAVY, LEFT },
	{ "MAP", 256, 260, 28, BOLD, LEFT },
	{ "SCORE", 516, 170, 34, HEAVY, CENTER },
	{ "K / D / A", 700, 220, 30, HEAVY, CENTER },
	{ "", 920, 90, 26, HEAVY, CENTER }, -- MVP
	{ "RATING", 1010, 180, 30, HEAVY, CENTER },
	{ "PLAYED", 1180, 180, 26, BOLD, RIGHT },
}
local headers: { TextLabel } = {}
for index, column in COLUMNS do
	headers[index] = Interface.Label("Column", column[1], 24 + column[2], 124, column[3], 20, BOLD, COLORS.Bone, column[6], list)
	headers[index].TextTransparency = 0.35
end
local scroll = makeFrame("ScrollingFrame", "Rows", 0, 150, 1490, 612, list) :: ScrollingFrame
scroll.ScrollingDirection = Enum.ScrollingDirection.Y
scroll.ScrollBarThickness = 8
scroll.ScrollBarImageColor3 = COLORS.Bone
-- Dibuat sekali lalu diisi ulang, karena Interface.Plate menyambung event ke induk tombol
local rows: { { Button: TextButton, Texts: { TextLabel } } } = {}
for index = 1, COUNT do
	local button = Interface.Plate("TextButton", "Match", 24, 4 + (index - 1) * STEP, 1410, HEIGHT, COLORS.Ink, 0.15, scroll) :: TextButton
	local texts = {}
	for column, config in COLUMNS do
		texts[column] = Interface.Label("Text", "", config[2], (HEIGHT - config[4]) // 2, config[3], config[4], config[5], COLORS.Bone, config[6], button)
	end
	rows[index] = { Button = button, Texts = texts }
end

local board = makeFrame("Frame", "Board", 0, 126, 1490, 640, page) :: Frame

local function showList()
	selected = nil
	title.Text, info.Text = "MATCH HISTORY", ""
	list.Visible, board.Visible = true, false
	for name, tab in tabs do
		tab.Button.BackgroundColor3 = if name == mode then COLORS.Amber else COLORS.Ink
		tab.Title.TextColor3 = if name == mode then COLORS.Ink else COLORS.Bone
	end
	local entries = if history then history[mode] else {}
	message.Text = if history and #entries == 0 then `NO {string.upper(mode)} MATCHES YET` else ""
	scroll.CanvasSize = UDim2.fromOffset(0, #entries * STEP + 8)
	for _, header in headers do
		header.Visible = #entries > 0
	end
	headers[6].Visible = #entries > 0 and mode == "Ranked"
	for index, row in rows do
		local entry = entries[index]
		row.Button.Visible = entry ~= nil
		if not entry then
			continue
		end
		local own, enemy, line = sidesOf(entry)
		local result = RESULTS[entry.Outcome]
		local values = {
			if entry.Cancelled then "CANCELLED" else result.Text,
			entry.Map,
			`{entry[own]} - {entry[enemy]}`,
			if line then `{line.Kills} / {line.Deaths} / {line.Assists}` else "-",
			if entry.MVP == owner then "MVP" else "",
			if mode == "Casual" then "" elseif entry.Cancelled then "-" else ratingOf(entry),
			since(entry.At),
		}
		for column, label in row.Texts do
			label.Text = values[column]
			label.TextTransparency = if entry.Cancelled then 0.5 else 0
		end
		row.Texts[1].TextColor3 = if entry.Cancelled then COLORS.Bone else result.Color
		row.Texts[5].TextColor3 = COLORS.Amber
		row.Texts[6].TextColor3 = if (entry.Change or 0) > 0 then COLORS.Amber elseif (entry.Change or 0) < 0 then COLORS.Enemy else COLORS.Bone
	end
end

----------------------------------------------------------------------
-- Papan skor satu match
----------------------------------------------------------------------

local names: { [number]: string } = {} -- yang tersimpan hanya UserId, karena nama bisa berganti

-- unknown = tulisan untuk nama yang belum ada
local function drawBoard(entry: any, unknown: string)
	board:ClearAllChildren()
	local own, enemy = sidesOf(entry)
	for index, side in { own, enemy } do
		local y = (index - 1) * 324
		local color = if index == 1 then COLORS.Ally else COLORS.Enemy
		local head = Interface.Plate("Frame", "Team", 24, y, 400, 46, color, 0, board)
		Interface.Label("Title", if index == 2 then "ENEMY TEAM" elseif owner == player.UserId then "YOUR TEAM" else "ALLY TEAM", 34, 8, 260, 30, HEAVY, COLORS.Ink, LEFT, head)
		Interface.Label("Score", tostring(entry[side]), 290, 5, 76, 36, HEAVY, COLORS.Ink, RIGHT, head)
		for _, column in { { "KILLS", 760 }, { "DEATHS", 880 }, { "ASSISTS", 1000 }, { "K/D", 1120 }, { "DAMAGE", 1250 } } :: { { any } } do
			Interface.Label("Column", column[1], column[2], y + 20, 130, 20, BOLD, COLORS.Bone, CENTER, board).TextTransparency = 0.35
		end
		local lines = table.clone(entry.Board[side])
		table.sort(lines, function(a: any, b: any)
			return if a.Kills ~= b.Kills then a.Kills > b.Kills elseif a.Deaths ~= b.Deaths then a.Deaths < b.Deaths else a.Id > b.Id
		end)
		for position = 1, math.min(#lines, 5) do
			local line: any = lines[position]
			local mine = line.Id == owner
			local ink = if mine then COLORS.Ink else COLORS.Bone
			local plate = Interface.Plate("Frame", "Row", 24, y + 52 + (position - 1) * 52, 1410, 48, if mine then COLORS.Amber else COLORS.Ink, if mine then 0 else 0.15, board)
			if line.Id > 0 then
				local face = makeFrame("ImageLabel", "Headshot", 30, 2, 44, 44, plate) :: ImageLabel
				face.Image = `rbxthumb://type=AvatarHeadShot&id={line.Id}&w=150&h=150`
			end
			local name = Interface.Label("Name", string.upper(line.Bot or names[line.Id] or unknown), 92, 9, 440, 30, BOLD, ink, LEFT, plate)
			name.TextTruncate = Enum.TextTruncate.AtEnd
			local status = if line.Left then "LEFT" elseif entry.MVP == line.Id then "MVP" else ""
			Interface.Label("Status", status, 560, 10, 110, 28, HEAVY, if mine then COLORS.Ink elseif line.Left then COLORS.Enemy else COLORS.Amber, CENTER, plate)
			for column, value in { line.Kills, line.Deaths, line.Assists, string.format("%.2f", line.Kills / math.max(line.Deaths, 1)), line.Damage } :: { any } do
				Interface.Label("Value", tostring(value), ({ 736, 856, 976, 1096, 1226 })[column], 7, 130, 34, HEAVY, ink, CENTER, plate)
			end
		end
	end
end

local function showBoard(entry: any)
	selected = entry
	local own, enemy = sidesOf(entry)
	title.Text = entry.Map
	info.Text = `{string.upper(mode)}  /  {if entry.Cancelled then "CANCELLED" else RESULTS[entry.Outcome].Text} {entry[own]} - {entry[enemy]}  /  {since(entry.At)}`
	list.Visible, board.Visible = false, true
	drawBoard(entry, "...")
	local missing = {}
	for _, lines in entry.Board do
		for _, line in lines do
			local here = Players:GetPlayerByUserId(line.Id)
			if here then
				names[line.Id] = here.DisplayName
			elseif line.Id > 0 and not names[line.Id] then
				table.insert(missing, line.Id)
			end
		end
	end
	local ok, found = true, {} :: { any }
	if #missing > 0 then
		ok, found = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, missing)
	end
	for _, user in if ok then found else {} do
		names[user.Id] = user.DisplayName
	end
	if selected == entry then
		drawBoard(entry, "UNKNOWN PLAYER") -- akun yang dihapus, atau Roblox tidak menjawab
	end
end

----------------------------------------------------------------------
-- Buka dan tutup
----------------------------------------------------------------------

local function close()
	request += 1
	selected, history = nil, nil
	page.Visible, profile.Visible = false, true
end

open.Activated:Connect(function()
	owner = panel:GetAttribute("Owner") or 0
	local target = Players:GetPlayerByUserId(owner)
	request += 1
	local current = request
	history = nil
	page.Visible, profile.Visible = true, false
	footer.Text = `{string.upper(if target then target.DisplayName else "")}  /  LAST {COUNT} MATCHES`
	showList()
	message.Text = "LOADING"
	local ok, result = pcall(remote.InvokeServer, remote, target)
	if request ~= current then
		return -- sudah ditutup
	end
	history = if ok then result else nil
	showList()
	if not history then
		message.Text = "COULDN'T LOAD. TRY AGAIN"
	end
end)
back.Activated:Connect(function()
	if selected then
		showList()
	else
		close()
	end
end)
for name, tab in tabs do
	tab.Button.Activated:Connect(function()
		if history then
			mode = name
			showList()
		end
	end)
end
for index, row in rows do
	row.Button.Activated:Connect(function()
		if history and history[mode][index] then
			showBoard(history[mode][index])
		end
	end)
end
panel:GetPropertyChangedSignal("Visible"):Connect(function()
	if not panel.Visible then
		close() -- profil berikutnya selalu mulai dari halaman utamanya
	end
end)
