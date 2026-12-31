--!strict
-- Hadiah harian, hadiah quest, dan skin senjata di Lobby. Client hanya mengirim apa yang ditekan; harga, syarat, dan jumlah hadiah
-- diperiksa di sini. Tiap permintaan selesai tanpa yield, jadi menekan berkali-kali tidak bisa menggandakan hadiah.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Rewards = require(ReplicatedStorage.Config.Rewards)
local Shop = require(ReplicatedStorage.Config.Shop)
local Combat = require(ReplicatedStorage.Simulation.Combat)
local PlayerData = require(ServerScriptService.PlayerData)

local COOLDOWN = 0.2 -- detik antar permintaan tiap pemain; menahan spam

local remote = Instance.new("RemoteEvent")
remote.Name = "Economy" -- client: "Daily"; "Quest", Id; atau "Skin", Id (beli, atau pasang dan lepas kalau sudah punya)
remote.Parent = ReplicatedStorage.Remotes

local items: { [string]: Shop.Item } = {}
for _, category in Shop do
	for _, item in category.Items do
		items[item.Id] = item
	end
end

-- Skin hadiah hari ke-7: yang paling murah dan belum dimiliki. Kalau semua sudah punya, hanya coins
local function giveSkin(data: PlayerData.Data)
	local best: Shop.Item? = nil
	for _, category in Shop do
		for _, item in category.Items do
			if not data.OwnedSkins[item.Id] and (not best or item.Price < best.Price) then
				best = item
			end
		end
	end
	if best then
		data.OwnedSkins[best.Id] = true
	end
end

local actions: { [string]: (Player, PlayerData.Data, string) -> () } = {}

function actions.Daily(_player, data)
	local day = PlayerData.ClaimDaily(data)
	if day then
		data.Coins += Rewards.Daily[day].Coins
		if Rewards.Daily[day].Skin then
			giveSkin(data)
		end
	end
end

function actions.Quest(_player, data, id)
	local config = Rewards.Quests[id]
	local quest = config and PlayerData.Quest(data, id)
	if quest and not quest.Claimed and quest.Progress >= config.Target then
		quest.Claimed = true
		data.Coins += config.Coins
	end
end

function actions.Skin(player, data, id)
	local item = items[id]
	if not item then
		return
	end
	if not data.OwnedSkins[id] then
		if data.Coins < item.Price or workspace:GetAttribute("Switch_Shop") == "Off" then
			return
		end
		data.Coins -= item.Price
		data.OwnedSkins[id] = true
		data.EquippedSkins[item.Weapon] = id
	else
		data.EquippedSkins[item.Weapon] = if data.EquippedSkins[item.Weapon] == id then nil :: any else id
	end
	-- Senjata yang sedang dibawa dipasang ulang dengan warna barunya. Di arena menunggu respawn, karena ini juga mengisi peluru
	task.defer(function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if character and root and not player:GetAttribute("InArena") then
			for _, slot in { "Primary", "Secondary", "Melee" } do
				if root:GetAttribute(slot) == item.Weapon then
					Combat.SetWeapon(character, slot :: any, item.Weapon)
				end
			end
		end
	end)
end

local lastAt: { [Player]: number } = {}
Players.PlayerRemoving:Connect(function(player)
	lastAt[player] = nil
end)

remote.OnServerEvent:Connect(function(player: Player, name: unknown, id: unknown)
	local action = if typeof(name) == "string" then actions[name] else nil
	if not action or not PlayerData.Get(player) or os.clock() - (lastAt[player] or 0) < COOLDOWN then
		return -- termasuk sebelum datanya selesai dimuat
	end
	lastAt[player] = os.clock()
	PlayerData.Update(player, function(data)
		action(player, data, if typeof(id) == "string" then id else "")
	end)
end)
