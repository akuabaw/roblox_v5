--!strict
-- Party di Lobby: undang, terima atau tolak, siap, lalu ketua memulai.
-- Client hanya mengirim permintaan; isi party ditentukan di sini. Pindah ke Match lewat Services.Matchmaking.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modes = require(ReplicatedStorage.Config.Modes)
local Queue = require(game:GetService("ServerScriptService").Queue)
local Rules = require(ReplicatedStorage.Config.Rules)

local INVITE_TIME = 15 -- detik untuk menjawab undangan
local DENY_COOLDOWN = 20 -- detik sebelum boleh mengundang orang yang sama lagi setelah ditolak

type Party = { Mode: Modes.Mode, Members: { Player }, Ready: { [Player]: boolean }, Starting: boolean } -- Members[1] = ketua
type Invite = { Party: Party, From: Player }
local partyOf: { [Player]: Party } = {}
local pending: { [Player]: Invite } = {}
local denied: { [Player]: { [Player]: number } } = {} -- denied[pengundang][yang diundang] = waktu boleh lagi

local remote = Instance.new("RemoteEvent")
remote.Name = "Party"
remote.Parent = ReplicatedStorage.Remotes

local matchmaking = script.Parent:WaitForChild("Matchmaking")
local startMatch = matchmaking:WaitForChild("StartParty") :: BindableEvent
local matchFailed = matchmaking:WaitForChild("Failed") :: BindableEvent

local function push(party: Party)
	local members = {}
	for index, member in party.Members do
		members[index] = {
			UserId = member.UserId,
			Name = member.DisplayName,
			Level = member:GetAttribute("Level") or 1,
			Ready = index == 1 or party.Ready[member] == true,
		}
	end
	for _, member in party.Members do
		remote:FireClient(member, "State", {
			Mode = party.Mode.DisplayName,
			ModeId = party.Mode.Id,
			Members = members,
			Starting = party.Starting,
			Gap = if party.Mode.Id == "Ranked" then Queue.Gap(party.Members) else 0, -- untuk peringatan penalti party
		})
	end
end

local function notice(player: Player, text: string)
	if player.Parent == Players then
		remote:FireClient(player, "Notice", text)
	end
end

local function leave(player: Player)
	local party = partyOf[player]
	if not party then
		return
	end
	if #party.Members > 1 then
		Queue.Remove(player) -- keluar dari party berarti keluar dari antreannya; sendirian tetap antre walau menunya ditutup
	end
	partyOf[player] = nil
	party.Ready[player] = nil
	local index = table.find(party.Members, player)
	if index then
		table.remove(party.Members, index)
	end
	if player.Parent == Players then
		remote:FireClient(player, "State", nil)
	end
	push(party)
end

local actions: { [string]: (Player, any) -> () } = {}

function actions.Create(player: Player, id: any)
	local party = partyOf[player]
	local refusal = if id == "Ranked" then Queue.Refusal(if party then party.Members else { player }, id) else nil
	if refusal and party then
		notice(player, refusal)
		return
	end
	local mode: Modes.Mode? = nil
	for _, item in Modes.List do
		if item.Id == (if refusal then "Casual" else id) then -- client mengirim mode terakhirnya, dan Ranked bisa sedang tertutup
			mode = item
		end
	end
	if not mode then
		return
	end
	if not party then
		party = { Mode = mode, Members = { player }, Ready = {}, Starting = false }
		partyOf[player] = party
	elseif party.Members[1] == player and not party.Starting then
		if party.Mode ~= mode then
			party.Mode = mode
			party.Ready = {} -- anggota menyetujui mode yang baru
		end
	end
	push(party)
	remote:FireClient(player, "Open")
end

function actions.Invite(player: Player, target: any)
	local party = partyOf[player]
	if not party or party.Starting then
		return
	end
	if typeof(target) ~= "Instance" or not target:IsA("Player") or target.Parent ~= Players or target == player then
		return
	end
	local again = denied[player] and denied[player][target]
	if party.Members[1]:GetAttribute("QueuedAt") then
		notice(player, "LEAVE THE QUEUE FIRST") -- anggota baru tidak ada di kelompok yang sedang antre
	elseif #party.Members >= Rules.TeamSize then
		notice(player, "PARTY IS FULL")
	elseif partyOf[target] == party then
		notice(player, "ALREADY IN YOUR PARTY")
	elseif pending[target] then
		notice(player, `{string.upper(target.DisplayName)} HAS ANOTHER INVITE`)
	elseif again and os.clock() < again then
		notice(player, `{string.upper(target.DisplayName)} DECLINED. TRY AGAIN LATER`)
	else
		local invite: Invite = { Party = party, From = player }
		pending[target] = invite
		remote:FireClient(target, "Invite", { Name = player.DisplayName, UserId = player.UserId, Mode = party.Mode.DisplayName, Time = INVITE_TIME })
		task.delay(INVITE_TIME + 1, function() -- 1 detik kelonggaran untuk jawaban yang masih di jalan
			if pending[target] == invite then
				pending[target] = nil
				notice(player, `{string.upper(target.DisplayName)} DIDN'T ANSWER`)
			end
		end)
	end
end

function actions.Respond(player: Player, accept: any)
	local invite = pending[player]
	if not invite then
		return
	end
	pending[player] = nil
	local party, name = invite.Party, string.upper(player.DisplayName)
	if accept ~= true then
		if invite.From.Parent == Players then
			denied[invite.From] = denied[invite.From] or {}
			denied[invite.From][player] = os.clock() + DENY_COOLDOWN
		end
		notice(invite.From, `{name} DECLINED`)
		return
	end
	local current = partyOf[player]
	if #party.Members == 0 or #party.Members >= Rules.TeamSize or party.Starting or party.Members[1]:GetAttribute("QueuedAt") or (current and current.Starting) then
		notice(player, "PARTY IS NO LONGER AVAILABLE")
		return
	end
	leave(player)
	Queue.Remove(player)
	table.insert(party.Members, player)
	partyOf[player] = party
	push(party)
	remote:FireClient(player, "Open")
end

function actions.Ready(player: Player)
	local party = partyOf[player]
	if party and not party.Starting and party.Members[1] ~= player then
		party.Ready[player] = not party.Ready[player]
		push(party)
	end
end

function actions.Leave(player: Player)
	local party = partyOf[player]
	if party and not party.Starting then
		leave(player)
	end
end

function actions.Kick(player: Player, userId: any)
	local party = partyOf[player]
	if not party or party.Starting or party.Members[1] ~= player then
		return
	end
	for _, member in party.Members do
		if member.UserId == userId and member ~= player then
			leave(member)
			notice(member, "YOU WERE REMOVED FROM THE PARTY")
			return
		end
	end
end

function actions.Start(player: Player)
	local party = partyOf[player]
	if not party or party.Starting or party.Members[1] ~= player then
		return
	end
	for index, member in party.Members do
		if index > 1 and not party.Ready[member] then
			notice(player, "NOT EVERYONE IS READY")
			return
		end
	end
	if party.Mode.Queued and player:GetAttribute("QueuedAt") then
		notice(player, "ALREADY IN THE QUEUE")
		return
	end
	party.Starting = true
	push(party)
	startMatch:Fire(table.clone(party.Members), party.Mode.Id)
end

remote.OnServerEvent:Connect(function(player: Player, action: any, value: any)
	local handler = if type(action) == "string" then actions[action] else nil
	if handler then
		handler(player, value)
	end
end)

matchFailed.Event:Connect(function(player: Player)
	local party = partyOf[player]
	if party and party.Starting then
		party.Starting = false
		push(party)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	leave(player)
	pending[player] = nil
	denied[player] = nil
	for _, list in denied do
		list[player] = nil
	end
end)
