--!strict
-- Layar ban map sebelum match: menunggu pemain, memilih map yang di-ban, lalu hasilnya sampai perkenalan tim dimulai.
-- Suara dan hasilnya dihitung server (ServerScriptService/MapBan); di sini hanya tampilan dan pilihan.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Interface = require(ReplicatedStorage:WaitForChild("Interface"))
local Maps = require(ReplicatedStorage.Config.Maps)
local Minimap = require(ReplicatedStorage.Config.Minimap)
local Rules = require(ReplicatedStorage.Config.Rules)

local COLORS, HEAVY, BOLD = Interface.Colors, Interface.Heavy, Interface.Bold
local LEFT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center
local CARD_WIDTH, CARD_HEIGHT, CARD_STEP, CARD_Y = 700, 600, 565, 226
local STRIP_HEIGHT = 170
local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three }
local BANNED_AT, CHOSEN_AT = { 0.3, 1 }, 1.8 -- detik setelah ban selesai: map dengan suara terbanyak, berikutnya, lalu map terpilih

local player = Players.LocalPlayer
local remote = ReplicatedStorage.Remotes:WaitForChild("BanMap") :: RemoteEvent

local gui = Instance.new("ScreenGui")
gui.Name = "MapBan"
gui.ResetOnSpawn = false
gui.DisplayOrder = 15
gui.ScreenInsets = Enum.ScreenInsets.None
local back = Instance.new("Frame")
back.Name = "Back"
back.Size = UDim2.fromScale(1, 1)
back.BackgroundColor3 = COLORS.Shade
back.BorderSizePixel = 0
back.Active = true
back.Parent = gui
local content = Instance.new("Frame")
content.Name = "Content"
content.AnchorPoint = Vector2.new(0.5, 0.5)
content.Position = UDim2.fromScale(0.5, 0.5)
content.Size = UDim2.fromOffset(1920, 1080)
content.BackgroundTransparency = 1
content.Parent = back
Interface.Fit(content, 1920, 1080, 0.3)

local small = Interface.Label("Small", "", 0, 66, 1920, 30, BOLD, COLORS.Bone, CENTER, content)
local title = Interface.Label("Title", "", 0, 100, 1920, 96, HEAVY, COLORS.Bone, CENTER, content)
local clock = Interface.Label("Time", "", 0, 868, 1920, 84, HEAVY, COLORS.Amber, CENTER, content)
local status = Interface.Label("Status", "", 0, 1000, 1920, 28, BOLD, COLORS.Bone, CENTER, content)
local bar: { Frame } = {}
for index = 1, 20 do
	bar[index] = Interface.Plate("Frame", "Bar", 610 + (index - 1) * 35, 960, 36, 22, COLORS.Amber, 0, content)
end

type Card = { Button: TextButton, Outline: Frame, Dim: Frame, Banned: TextLabel, Votes: TextLabel, Chips: { { Plate: Frame, Name: TextLabel } } }
local cards: { [string]: Card } = {}

local function vote(name: string)
	if workspace:GetAttribute("RoundState") == "MapBan" then
		remote:FireServer(name)
	end
end

for index, map in Maps do
	local x = 45 + (index - 1) * CARD_STEP
	local outline = Interface.Plate("Frame", "Outline", x - 14, CARD_Y - 10, CARD_WIDTH + 28, CARD_HEIGHT + 20, COLORS.Amber, 0, content)
	local button = Interface.Plate("TextButton", map.Name, x, CARD_Y, CARD_WIDTH, CARD_HEIGHT, COLORS.Ink, 0, content) :: TextButton
	local image = Instance.new("ImageLabel")
	image.Name = "Picture"
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromOffset(CARD_WIDTH, CARD_HEIGHT)
	image.Image = if Minimap.Maps[map.Name] then Minimap.Maps[map.Name].Image else ""
	image.ScaleType = Enum.ScaleType.Crop
	Interface.Slant(image, CARD_WIDTH, CARD_HEIGHT)
	image.Parent = button
	Interface.Plate("Frame", "Strip", 0, CARD_HEIGHT - STRIP_HEIGHT, CARD_WIDTH - (CARD_HEIGHT - STRIP_HEIGHT) / 4, STRIP_HEIGHT, COLORS.Ink, 0.12, button)
	Interface.Label("Key", tostring(index), 66, 462, 80, 100, HEAVY, COLORS.Amber, LEFT, button)
	Interface.Label("MapName", map.Title, 136, 474, 440, 76, HEAVY, COLORS.Bone, LEFT, button)
	local dim = Interface.Plate("Frame", "Dim", 0, 0, CARD_WIDTH, CARD_HEIGHT, COLORS.Ink, 0.3, button)
	dim.ZIndex = 2
	local banned = Interface.Label("Banned", "BANNED", 0, 190, CARD_WIDTH, 100, HEAVY, COLORS.Enemy, CENTER, button)
	local votes = Interface.Label("Votes", "", 136, 550, 400, 30, BOLD, COLORS.Amber, LEFT, button)
	banned.ZIndex, votes.ZIndex = 3, 3
	-- Siapa saja yang memilih map ini, dua kolom; x mengikuti tepi kartu yang miring
	local chips = {}
	for chip = 1, Rules.TeamSize * 2 do
		local y = 28 + (chip - 1) % Rules.TeamSize * 46
		local plate = Interface.Plate("Frame", "Voter", 160 - y / 4 + (chip - 1) // Rules.TeamSize * 250, y, 240, 40, COLORS.Ally, 0, button)
		local name = Interface.Label("Name", "", 18, 8, 204, 24, BOLD, COLORS.Ink, CENTER, plate)
		name.TextTruncate = Enum.TextTruncate.AtEnd
		name.ZIndex = 2
		chips[chip] = { Plate = plate, Name = name }
	end
	;(button :: any).Shine.ZIndex = 4 -- sorotan mouse di atas gambar
	button.Activated:Connect(function()
		vote(map.Name)
	end)
	cards[map.Name] = { Button = button, Outline = outline, Dim = dim, Banned = banned, Votes = votes, Chips = chips }
end

UserInputService.InputBegan:Connect(function(input, processed)
	local index = table.find(KEYS, input.KeyCode)
	if index and Maps[index] and not processed then
		vote(Maps[index].Name)
	end
end)
gui.Parent = player:WaitForChild("PlayerGui")

-- Diri sendiri, teman setim, lalu lawan
local function rank(other: Player): number
	return if other == player then 0 elseif other.Team == player.Team then 1 else 2
end

local function votersOf(name: string): { Player }
	local list: { Player } = {}
	for _, other in Players:GetPlayers() do
		if other:GetAttribute("BanVote") == name then
			table.insert(list, other)
		end
	end
	table.sort(list, function(a, b)
		return if rank(a) ~= rank(b) then rank(a) < rank(b) else a.UserId < b.UserId
	end)
	return list
end

local function showVoters(card: Card, voters: { Player })
	for index, chip in card.Chips do
		local voter = voters[index]
		chip.Plate.Visible = voter ~= nil
		if voter then
			for _, piece in chip.Plate:GetChildren() do -- panel lebar tersusun dari beberapa potongan
				if piece:IsA("Frame") then
					piece.BackgroundColor3 = if voter == player then COLORS.Amber elseif rank(voter) == 1 then COLORS.Ally else COLORS.Enemy
				end
			end
			chip.Name.Text = string.upper(voter.DisplayName)
		end
	end
end

local loadingAt: number? = nil
local voted = false -- layar ini sempat menampilkan pemilihan; kalau tidak (map sudah ditentukan), langsung map terpilih

while true do
	local state = workspace:GetAttribute("RoundState")
	local chosen = workspace:GetAttribute("MapTerpilih")
	local waiting = (state == nil or state == "Waiting") and chosen == nil
	local voting = state == "MapBan"
	gui.Enabled = waiting or voting or state == "Loading"
	loadingAt = if state == "Loading" then loadingAt or os.clock() else nil
	voted = voting or (voted and state == "Loading")

	if gui.Enabled then
		local shown = if loadingAt then os.clock() - loadingAt else 0
		local pick = if shown >= CHOSEN_AT or (loadingAt and not voted) then chosen else nil
		-- Yang ter-ban: punya suara dan bukan map terpilih, suara terbanyak dulu
		local voters: { [string]: { Player } }, total = {}, 0
		local banned: { string } = {}
		for _, map in Maps do
			voters[map.Name] = votersOf(map.Name)
			total += #voters[map.Name]
			if voted and chosen and chosen ~= map.Name and #voters[map.Name] > 0 then
				table.insert(banned, map.Name)
			end
		end
		table.sort(banned, function(a, b)
			return if #voters[a] ~= #voters[b] then #voters[a] > #voters[b] else a < b
		end)

		local ranked, cancelled = workspace:GetAttribute("Ranked"), workspace:GetAttribute("MatchCancelled")
		small.Text = if cancelled then "NOT EVERYONE MADE IT. NO RATING LOST" elseif waiting then (if ranked then "RANKED MATCH" else "MATCH FOUND") elseif voting then "ONE VOTE EACH  /  THE MAP WITH THE FEWEST VOTES IS PLAYED" elseif pick then "NOW PLAYING" else "RESULT"
		title.Text = if cancelled then "MATCH CANCELLED" elseif waiting then "WAITING FOR PLAYERS" elseif voting then "BAN A MAP" else "BANNED MAPS"
		for _, map in Maps do
			local card = cards[map.Name]
			local count, place = #voters[map.Name], table.find(banned, map.Name)
			local out = place ~= nil and shown >= BANNED_AT[place]
			if pick == map.Name then
				title.Text = map.Title
			end
			card.Outline.Visible = pick == map.Name or (voting and player:GetAttribute("BanVote") == map.Name)
			card.Dim.Visible = out or (pick ~= nil and pick ~= map.Name)
			card.Banned.Visible, card.Votes.Visible = out, voted
			card.Votes.Text = if count == 1 then "1 BAN VOTE" else `{count} BAN VOTES`
			card.Button.Interactable = voting
			showVoters(card, if voting then voters[map.Name] else {})
		end

		local left = if voting then math.max(0, (workspace:GetAttribute("StateEndsAt") or 0) - workspace:GetServerTimeNow()) else 0
		clock.Visible = voting
		clock.Text = tostring(math.ceil(left))
		clock.TextColor3 = if left <= 5 then COLORS.Enemy else COLORS.Amber
		for index, part in bar do
			part.Visible = voting
			part.BackgroundColor3 = clock.TextColor3
			part.BackgroundTransparency = 0.85 - 0.85 * math.clamp(left / Rules.Duration.MapBan * #bar - index + 1, 0, 1)
		end
		local here = 0
		for _, other in Players:GetPlayers() do
			here += if other.Team then 1 else 0 -- admin yang menonton tidak punya tim
		end
		status.Text = if cancelled
			then "BACK TO THE QUEUE"
			elseif waiting and ranked then `{here} / {Rules.TeamSize * 2} PLAYERS HERE`
			elseif waiting then `{here} {if here == 1 then "PLAYER" else "PLAYERS"} HERE`
			elseif voting then `{total} / {here} VOTED`
			else "LOADING"
	end
	task.wait(0.05)
end
