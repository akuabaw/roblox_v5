--!strict
-- Aturan Ranked (GDD: Ranked). Yang disimpan hanya satu angka, rating; tier dan divisi dibaca dari situ. Client memakainya untuk
-- tampilan; yang memeriksa dan menghitung hanya server (PlayerData, Queue, RankedResult). Semua angka awal untuk playtest.

export type Tier = { Name: string, From: number, Win: number, Loss: number, Color: Color3 }
export type Outcome = "Win" | "Loss" | "Draw"
export type Match = {
	Rating: number, -- sebelum match
	Outcome: Outcome,
	Own: number, -- rata-rata divisi tim sendiri
	Enemy: number,
	Share: number, -- poin partisipasi dibagi rata-rata tim sendiri; 1 = sama dengan rata-rata
	Gap: number, -- jarak divisi ke anggota party yang paling jauh
	Placement: boolean,
	Abandoned: boolean, -- ada rekan setim yang keluar dan tidak kembali
}

local DIVISION = 100 -- lebar satu divisi; batas tier tidak boleh diubah di tengah season
local STRENGTH, MAX_STRENGTH = 2, 6 -- poin per divisi selisih rata-rata kedua tim
local MAX_SHARE = 6

local Tiers: { Tier } = {
	{ Name = "IRON", From = 700, Win = 24, Loss = -14, Color = Color3.fromRGB(138, 145, 158) }, -- divisi 1 juga untuk semua di bawahnya
	{ Name = "BRONZE", From = 1000, Win = 24, Loss = -14, Color = Color3.fromRGB(208, 138, 85) },
	{ Name = "SILVER", From = 1300, Win = 22, Loss = -16, Color = Color3.fromRGB(200, 210, 226) },
	{ Name = "GOLD", From = 1600, Win = 22, Loss = -16, Color = Color3.fromRGB(255, 200, 61) },
	{ Name = "PLATINUM", From = 1900, Win = 20, Loss = -20, Color = Color3.fromRGB(79, 214, 200) },
	{ Name = "DIAMOND", From = 2200, Win = 20, Loss = -20, Color = Color3.fromRGB(90, 168, 255) },
	{ Name = "PHANTOM", From = 2500, Win = 18, Loss = -22, Color = Color3.fromRGB(168, 104, 255) },
	{ Name = "OVERLORD", From = 2800, Win = 18, Loss = -22, Color = Color3.fromRGB(255, 75, 75) }, -- tanpa divisi
}

-- Pengali rating untuk party beda divisi; jarak yang tidak ada di sini normal
local PARTY: { [number]: { Win: number, Loss: number } } = {
	[4] = { Win = 0.75, Loss = 1.25 },
	[5] = { Win = 0.5, Loss = 1.5 },
}

local Ranked = {
	Tiers = Tiers,
	Start = 1000, -- rating pemain baru
	MinLevel = 20,
	OpenAt = 20, -- total pemain online di semua server supaya Ranked terbuka
	CloseBelow = 15, -- dan tertutup lagi di bawah ini
	MaxGap = 5, -- divisi; party yang lebih jauh dari ini tidak bisa antre bersama
	Placement = 5, -- match pertama tiap season; rating berubah dua kali lipat dan tier belum tampil
	-- Mencari lawan dari 1 divisi, melebar 1 divisi tiap Every detik sampai Max. Party 4-5 orang melawan party 3-5 orang sampai AnyParty detik
	Search = { Every = 15, Max = 4, AnyParty = 120 },
	AcceptTime = 10, -- detik untuk menekan ACCEPT
	JoinTime = 60, -- detik menunggu semua pemain sampai di Match; kurang dari itu match batal
	KillScore = 50, -- poin partisipasi = damage + ini per kill + AssistScore per assist
	AssistScore = 25,
	LeavePenalty = 20, -- tambahan di atas rating kalah untuk yang keluar dan tidak kembali
	Cooldowns = { 600, 3600, 86400 }, -- detik; pelanggaran pertama, kedua, dan seterusnya dalam satu minggu
	-- Start = waktu rilis dalam detik Unix (os.time); 0 = belum rilis, selalu season 1
	Season = { Start = 0, Length = 61 * 86400 },
	-- Images: lembar 4 x 2 dengan urutan Tiers, kunci = divisi, 0 = logo penuh tanpa angka. Effects: effects.png
	-- (tools/make_rank_logos.ps1)
	Logos = {
		Images = {
			[0] = "rbxassetid://110978453501690",
			[1] = "rbxassetid://100127417117770",
			[2] = "rbxassetid://103854292174957",
			[3] = "rbxassetid://95472981176760",
		} :: { [number]: string },
		Effects = "rbxassetid://100227980313852",
	},
}

-- Nomor divisi dari bawah, untuk mengukur jarak antar pemain
function Ranked.DivisionOf(rating: number): number
	return rating // DIVISION
end

-- Nomor tier, dan divisinya (1 sampai 3; nil di tier teratas)
function Ranked.TierOf(rating: number): (number, number?)
	local index = #Tiers
	while index > 1 and rating < Tiers[index].From do
		index -= 1
	end
	return index, if index == #Tiers then nil else math.clamp((rating - Tiers[index].From) // DIVISION + 1, 1, 3)
end

-- nil = belum menyelesaikan penempatan
function Ranked.TitleOf(rating: number?): string
	if not rating then
		return "UNRANKED"
	end
	local index, division = Ranked.TierOf(rating)
	return if division then `{Tiers[index].Name} {division}` else Tiers[index].Name
end

-- Bagian 0-1 menuju divisi berikutnya
function Ranked.Progress(rating: number): number
	if rating < Tiers[1].From + DIVISION then
		return rating / (Tiers[1].From + DIVISION) -- divisi terbawah selebar 800
	end
	return if rating >= Tiers[#Tiers].From then 1 else rating % DIVISION / DIVISION
end

-- Alasan Ranked belum bisa dimainkan pemain ini, atau nil. Dibaca dari attribute yang diisi server (PlayerData, Services/Online, dan
-- Switches: "Off" menutup untuk semua orang, "Open" mengabaikan jumlah pemain online)
function Ranked.LockOf(player: Player): string?
	local switch = workspace:GetAttribute("Switch_Ranked")
	if switch == "Off" then
		return "CLOSED FOR NOW"
	end
	local level = player:GetAttribute("Level") :: number?
	local wait = (player:GetAttribute("RankCooldown") or 0) - workspace:GetServerTimeNow()
	if not level then
		return "LOADING"
	elseif level < Ranked.MinLevel then
		return `LEVEL {Ranked.MinLevel} REQUIRED`
	elseif wait > 0 then
		return if wait > 3600 then `COOLDOWN {math.ceil(wait / 3600)} HOURS` else `COOLDOWN {math.ceil(wait / 60)} MIN`
	elseif switch ~= "Open" and not workspace:GetAttribute("RankedOpen") then
		return `{workspace:GetAttribute("OnlineCount") or 1}/{Ranked.OpenAt} PLAYERS ONLINE`
	end
	return nil
end

function Ranked.SeasonOf(now: number): number
	local season = Ranked.Season
	return if season.Start == 0 then 1 else math.max(1, (now - season.Start) // season.Length + 1)
end

-- Perubahan rating satu pemain. Menang selalu naik dan kalah selalu turun; draw hanya menghitung kekuatan lawan
function Ranked.Points(match: Match): number
	local strength = math.clamp(STRENGTH * (match.Enemy - match.Own), -MAX_STRENGTH, MAX_STRENGTH)
	local factor = if match.Placement then 2 else 1
	if match.Outcome == "Draw" then
		return math.round(strength * factor)
	end
	local won = match.Outcome == "Win"
	local tier, party = Tiers[(Ranked.TierOf(match.Rating))], PARTY[math.min(match.Gap, Ranked.MaxGap)]
	if party then
		factor *= if won then party.Win else party.Loss
	end
	if match.Abandoned and not won then
		factor *= 0.5
	end
	local share = math.clamp((match.Share - 1) * MAX_SHARE, -MAX_SHARE, MAX_SHARE)
	return math.round(((if won then tier.Win else tier.Loss) + strength + share) * factor)
end

return Ranked
