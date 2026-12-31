--!strict
-- Menu crew di Lobby: daftar crew, isi crew, undangan, dan tombolnya (GDD: Crew). Client hanya mengirim permintaan; syarat dan jabatan
-- diperiksa di ServerScriptService/CrewData.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Config.Crew)
local CrewData = require(ServerScriptService.CrewData)
local PlayerData = require(ServerScriptService.PlayerData)

local COOLDOWN = 0.5 -- detik antar tombol tiap pemain
local DENY_COOLDOWN = 60 -- detik sebelum crew yang sama boleh mengundang orang yang menolak

local remote = Instance.new("RemoteEvent")
remote.Name = "Crew" -- ke client: "State", isi menu; "Board", leaderboard; "Notice", teks; "Invite", undangan
remote.Parent = ReplicatedStorage.Remotes

type Invite = { Id: string, Name: string, From: Player }
local invites: { [Player]: Invite } = {}
local denied: { [Player]: { [string]: number } } = {} -- denied[yang diundang][id crew] = waktu boleh lagi
local lastAt: { [Player]: number } = {}
local viewing: { [Player]: boolean } = {}

-- Isi daftar crew dan leaderboard crew. nil = gagal dibaca
local function describeList(player: Player): { any }?
	local list = CrewData.List()
	if not list then
		return nil
	end
	local key = tostring(player.UserId)
	local crews = {}
	for _, crew in list do
		table.insert(crews, {
			Id = crew.Id, Name = crew.Name, Tag = crew.Tag, Color = crew.Color, Logo = crew.Logo, Points = crew.Points, Ratio = CrewData.Ratio(crew),
			Count = CrewData.Count(crew.Members), Open = crew.Open == true, Asked = crew.Requests ~= nil and crew.Requests[key] ~= nil,
		})
	end
	return crews
end

local function describe(player: Player): any
	local data = PlayerData.Get(player)
	if not data or CrewData.IsBusy(player) then
		return { Status = "Loading" }
	end
	local key = tostring(player.UserId)
	if data.Crew.Id == "" then
		local crews = describeList(player)
		return if crews then { Status = "None", Wait = CrewData.WaitOf(data), Crews = crews } else { Status = "Error" }
	end
	local crew, failed = CrewData.Read(data.Crew.Id)
	if failed then
		return { Status = "Error" }
	end
	local own = crew and crew.Members[key]
	if not crew or not own then
		CrewData.Verify(player) -- dikeluarkan dari server lain
		return if data.Crew.Id == "" then describe(player) else { Status = "Loading" }
	end
	local requests = {}
	if own.Role ~= "Member" then -- anggota biasa tidak boleh melihatnya
		for id, asked in crew.Requests or {} do
			table.insert(requests, { UserId = tonumber(id), Name = asked.Name, Level = asked.Level, Kills = asked.Kills, Deaths = asked.Deaths, At = asked.At })
		end
		table.sort(requests, function(a, b)
			return a.At < b.At
		end)
	end
	local online = CrewData.Online(crew.Id)
	local members = {}
	for id, saved in crew.Members do
		local userId = tonumber(id) :: number
		local here = Players:GetPlayerByUserId(userId)
		local member = table.clone(saved) :: any
		if here then
			CrewData.Fill(member, here)
		end
		member.UserId = userId
		member.Place = if here then CrewData.PlaceOf(here) else online[id] and online[id].Place
		member.Server = if here then CrewData.Server else online[id] and online[id].Server
		table.insert(members, member)
	end
	table.sort(members, function(a, b)
		if (a.Place ~= nil) ~= (b.Place ~= nil) then
			return a.Place ~= nil
		elseif a.Role ~= b.Role then
			return Config.Rank[a.Role] < Config.Rank[b.Role]
		elseif a.Level ~= b.Level then
			return a.Level > b.Level
		end
		return a.UserId < b.UserId
	end)
	return {
		Status = "Crew", Name = crew.Name, Tag = crew.Tag, Color = crew.Color, Logo = crew.Logo, Points = crew.Points,
		Open = crew.Open == true, Role = own.Role, Members = members, Requests = requests,
	}
end

local function push(player: Player)
	if viewing[player] or player.Parent ~= Players then
		return
	end
	viewing[player] = true
	local ok, state = pcall(describe, player)
	viewing[player] = nil
	remote:FireClient(player, "State", if ok then state else { Status = "Error" })
end

local function pushCrew(id: string)
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("CrewId") == id then
			task.spawn(push, player)
		end
	end
end

local function notice(player: Player, text: string?)
	if text and player.Parent == Players then
		remote:FireClient(player, "Notice", text)
	end
end

CrewData.Notify = function(player: Player, text: string)
	notice(player, text)
	task.spawn(push, player)
end

local actions: { [string]: (Player, any, any, any, any) -> () } = {}

function actions.Create(player, name, tag, color, logo)
	if typeof(name) == "string" and #name <= 100 and typeof(tag) == "string" and #tag <= 100 and typeof(color) == "number" and typeof(logo) == "number" then
		notice(player, CrewData.Create(player, name, tag, color, logo))
	end
	push(player)
end

-- Tombol di daftar crew: langsung masuk kalau Open, selain itu mengirim permintaan
function actions.Join(player, id)
	if typeof(id) ~= "string" or #id ~= 32 or not string.match(id, "^%x+$") then
		return
	end
	local crew = CrewData.Read(id)
	if not crew then
		notice(player, "THIS CREW NO LONGER EXISTS")
	elseif crew.Open then
		notice(player, CrewData.Join(player, id) or `WELCOME TO {crew.Name}`)
	else
		notice(player, CrewData.Request(player, id) or `REQUEST SENT TO {crew.Name}`)
	end
	push(player)
	pushCrew(id)
end

-- Leaderboard crew untuk pemain yang sudah punya crew, dengan posisi crew-nya
function actions.Board(player)
	local crews = describeList(player)
	local crew = CrewData.Read(player:GetAttribute("CrewId"))
	if player.Parent == Players then
		remote:FireClient(player, "Board", { Crews = crews, Position = crew and CrewData.PositionOf(crew) })
	end
end

function actions.Answer(player, userId, accept)
	local id = player:GetAttribute("CrewId")
	if typeof(userId) ~= "number" or typeof(accept) ~= "boolean" or id == "" then
		return
	end
	notice(player, CrewData.Answer(player, id, userId, accept))
	pushCrew(id)
end

function actions.SetOpen(player, open)
	local id = player:GetAttribute("CrewId")
	if typeof(open) ~= "boolean" or id == "" then
		return
	end
	notice(player, CrewData.SetOpen(player, id, open))
	pushCrew(id)
end

function actions.Leave(player)
	local id = player:GetAttribute("CrewId")
	notice(player, CrewData.Leave(player))
	push(player)
	pushCrew(id)
end

function actions.Kick(player, userId)
	local id = player:GetAttribute("CrewId")
	if typeof(userId) ~= "number" or id == "" then
		return
	end
	notice(player, CrewData.Kick(player, id, userId))
	pushCrew(id)
end

function actions.SetRole(player, userId, role)
	local id = player:GetAttribute("CrewId")
	if typeof(userId) ~= "number" or (role ~= "Officer" and role ~= "Member") or id == "" then
		return
	end
	notice(player, CrewData.SetRole(player, id, userId, role))
	pushCrew(id)
end

function actions.Invite(player, target)
	if typeof(target) ~= "Instance" or not target:IsA("Player") or target.Parent ~= Players or target == player then
		return
	end
	local id = player:GetAttribute("CrewId")
	local crew = if id ~= "" then CrewData.Read(id) else nil
	local own = crew and crew.Members[tostring(player.UserId)]
	local data = PlayerData.Get(target)
	local name = string.upper(target.DisplayName)
	if not crew or not own or own.Role == "Member" then
		notice(player, "ONLY THE LEADER AND OFFICERS CAN INVITE")
	elseif CrewData.Count(crew.Members) >= Config.MaxMembers then
		notice(player, "THE CREW IS FULL")
	elseif not data then
		notice(player, `{name} IS STILL LOADING`)
	elseif data.Crew.Id ~= "" then
		notice(player, `{name} IS ALREADY IN A CREW`)
	elseif CrewData.WaitOf(data) > 0 then
		notice(player, `{name} WAS IN A CREW IN THE LAST 24 HOURS`)
	elseif invites[target] then
		notice(player, `{name} HAS ANOTHER INVITE`)
	elseif denied[target] and os.clock() < (denied[target][id] or 0) then
		notice(player, `{name} DECLINED. TRY AGAIN LATER`)
	elseif target.Parent == Players then
		local invite: Invite = { Id = id, Name = crew.Name, From = player }
		invites[target] = invite
		remote:FireClient(target, "Invite", { From = player.DisplayName, UserId = player.UserId, Crew = crew.Name, Time = Config.InviteTime })
		task.delay(Config.InviteTime + 1, function() -- 1 detik kelonggaran untuk jawaban yang masih di jalan
			if invites[target] == invite then
				invites[target] = nil
				notice(player, `{name} DIDN'T ANSWER`)
			end
		end)
	end
end

function actions.Respond(player, accept)
	local invite = invites[player]
	if not invite then
		return
	end
	invites[player] = nil
	if accept ~= true then
		denied[player] = denied[player] or {}
		denied[player][invite.Id] = os.clock() + DENY_COOLDOWN
		notice(invite.From, `{string.upper(player.DisplayName)} DECLINED`)
		return
	end
	local refused = CrewData.Join(player, invite.Id, invite.From.UserId)
	notice(player, refused or `WELCOME TO {invite.Name}`)
	push(player)
	if not refused then
		notice(invite.From, `{string.upper(player.DisplayName)} JOINED THE CREW`)
		pushCrew(invite.Id)
	end
end

remote.OnServerEvent:Connect(function(player: Player, name: unknown, first: unknown, second: unknown, third: unknown, fourth: unknown)
	if name == "View" then
		push(player)
		return
	end
	local action = if typeof(name) == "string" then actions[name] else nil
	if not action or not PlayerData.Get(player) or os.clock() - (lastAt[player] or 0) < COOLDOWN then
		return
	end
	lastAt[player] = os.clock()
	if workspace:GetAttribute("Switch_Crews") == "Off" and name ~= "Board" and name ~= "Leave" then -- ditutup dari admin menu
		notice(player, "CREWS ARE CLOSED FOR NOW")
		return
	end
	action(player, first, second, third, fourth)
end)

Players.PlayerRemoving:Connect(function(player)
	invites[player], denied[player], lastAt[player] = nil, nil, nil
end)
