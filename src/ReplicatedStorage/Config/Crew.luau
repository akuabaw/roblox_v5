--!strict
-- Aturan crew (GDD: Crew). Client memakainya untuk tampilan; server yang memeriksa. Angka awal untuk playtest.

local LEVEL_STEP = 100 -- naik dari level n butuh 100 x n poin

return {
	MinLevel = 5,
	Cost = 1000, -- coins
	MinName = 3,
	MaxName = 14,
	MinTag = 3,
	MaxTag = 4,
	MaxMembers = 20,
	MaxRequests = 50, -- permintaan masuk yang menunggu jawaban di satu crew
	ListSize = 50, -- crew teratas di daftar crew dan leaderboard crew
	MaxPosition = 1000, -- posisi crew sendiri dihitung sampai sini; di bawahnya tampil "1000+"
	JoinDelay = 24 * 3600, -- detik setelah keluar atau dikeluarkan sebelum boleh masuk atau membuat crew lain
	InviteTime = 20, -- detik untuk menjawab undangan

	KillPoints = 1, -- hanya kill pemain asli di Casual
	WinPoints = 10, -- hanya win yang dihitung

	Rank = { Leader = 1, Officer = 2, Member = 3 } :: { [string]: number },
	-- Yang disimpan nomor urutnya: jangan mengubah urutan, tambahkan di akhir
	Colors = {
		Color3.fromRGB(245, 179, 53),
		Color3.fromRGB(240, 80, 60),
		Color3.fromRGB(91, 184, 232),
		Color3.fromRGB(140, 210, 80),
		Color3.fromRGB(226, 92, 190),
	},
	-- Satu gambar berisi semua logo, 4 per baris (tools/make_crew_logos.ps1). Yang disimpan nomornya, aturannya sama dengan Colors
	Logos = { Image = "rbxassetid://137065189795650", Count = 12, Size = 256 },

	-- Level, poin yang sudah terkumpul di level itu, dan poin yang dibutuhkan untuk naik
	LevelOf = function(points: number): (number, number, number)
		local level = 1
		while points >= LEVEL_STEP * level do
			points -= LEVEL_STEP * level
			level += 1
		end
		return level, points, LEVEL_STEP * level
	end,

	-- Huruf besar, angka, dan spasi tunggal, supaya nama yang tampak sama tidak bisa dipakai dua crew
	CleanName = function(text: string): string
		local name = string.gsub(string.gsub(string.upper(text), "[^%w ]", ""), "%s+", " ")
		return (string.match(name, "^%s*(.-)%s*$")) :: string
	end,
	-- Huruf besar dan angka, tanpa spasi
	CleanTag = function(text: string): string
		return (string.gsub(string.upper(text), "[^%w]", ""))
	end,
}
