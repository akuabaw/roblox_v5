--!strict
-- Ban map sebelum match (GDD: Alur match dan ronde). Selama state MapBan tiap pemain, dari tim mana pun, punya satu suara ban;
-- map dengan suara paling sedikit dimainkan. Dipakai Services/Round.
-- Suara = attribute BanVote di Player, ditampilkan Controllers/MapBan.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maps = require(ReplicatedStorage.Config.Maps)

local MapBan = {}

local remote = Instance.new("RemoteEvent")
remote.Name = "BanMap"
remote.Parent = ReplicatedStorage.Remotes
remote.OnServerEvent:Connect(function(player: Player, name: unknown)
	if workspace:GetAttribute("RoundState") ~= "MapBan" or not player.Team then -- tanpa tim = admin yang menonton
		return
	end
	for _, map in Maps do
		if map.Name == name then
			player:SetAttribute("BanVote", map.Name)
		end
	end
end)

-- Map dengan suara ban paling sedikit. Seri, atau tidak ada yang memilih, diundi
function MapBan.Fewest(votes: { string }, random: Random): string
	local count: { [string]: number }, fewest = {}, #votes
	for _, name in votes do
		count[name] = (count[name] or 0) + 1
	end
	for _, map in Maps do
		fewest = math.min(fewest, count[map.Name] or 0)
	end
	local left: { string } = {}
	for _, map in Maps do
		if (count[map.Name] or 0) == fewest then
			table.insert(left, map.Name)
		end
	end
	return left[random:NextInteger(1, #left)]
end

-- Juga true kalau tidak ada pemain
function MapBan.AllVoted(): boolean
	for _, player in Players:GetPlayers() do
		if player.Team and not player:GetAttribute("BanVote") then
			return false
		end
	end
	return true
end

-- Menghitung suara dan mengembalikan nama map yang dimainkan
function MapBan.Decide(): string
	local votes: { string } = {}
	for _, player in Players:GetPlayers() do
		local vote = player:GetAttribute("BanVote") :: string?
		if vote then
			table.insert(votes, vote)
		end
	end
	return MapBan.Fewest(votes, Random.new())
end

-- Cek mandiri aturan di GDD
do
	local random, a, b, c = Random.new(1), Maps[1].Name, Maps[2].Name, Maps[3].Name
	assert(MapBan.Fewest({ a, b, b }, random) == c and MapBan.Fewest({ a, a, b, b, c }, random) == c)
	for _ = 1, 20 do
		assert(MapBan.Fewest({ c }, random) ~= c and MapBan.Fewest({ a, b, b, c }, random) ~= b and MapBan.Fewest({}, random))
	end
end

return MapBan
