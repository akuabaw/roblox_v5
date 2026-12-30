--!strict
-- Daftar semua peserta match, pemain maupun bot, dalam bentuk yang sama. Untuk tampilan di client.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

export type Fighter = { Id: number, Name: string, Team: string?, Character: Model?, Player: Player? } -- Player kosong untuk bot

local Fighters = {}

function Fighters.All(): { Fighter }
	local list: { Fighter } = {}
	for _, player in Players:GetPlayers() do
		table.insert(list, { Id = player.UserId, Name = player.DisplayName, Team = if player.Team then player.Team.Name else nil, Character = player.Character, Player = player })
	end
	for _, model in CollectionService:GetTagged("Bot") do
		table.insert(list, { Id = model:GetAttribute("BotId"), Name = model.Name, Team = model:GetAttribute("Team"), Character = model :: Model })
	end
	return list
end

function Fighters.Find(id: number): Fighter?
	for _, fighter in Fighters.All() do
		if fighter.Id == id then
			return fighter
		end
	end
	return nil
end

function Fighters.LivingRoot(fighter: Fighter): BasePart?
	local root = fighter.Character and fighter.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if root and (root:GetAttribute("Health") or 0) > 0 then root else nil
end

return Fighters
