--!strict
-- Aturan admin menu (GDD: Admin menu). Client hanya memakainya untuk tampilan; izin dan limit diperiksa Services/Admin.

export type Power = {
	Level: number, -- hanya bisa menindak yang levelnya di bawahnya
	BanDays: number, -- ban terlama; math.huge = boleh permanen
	BansPerHour: number,
	Unban: boolean,
	CoinsPerDay: number, -- total semua pemain, reset 00.00 UTC
	CoinsPerPlayer: number, -- ke satu pemain per hari
	TakeCoins: boolean,
	Log: boolean, -- boleh membaca log
	Moderate: boolean, -- pengumuman, nama crew, leaderboard, dan menghapus tanda
	Manage: boolean, -- sakelar fitur dan membatalkan hasil match
}

return {
	GroupId = 204719402,
	-- Kuncinya id role, bukan nomor rank: rank berubah saat urutan role digeser. Pemilik grup selalu Owner
	Roles = {
		[895716068] = "Owner", -- Co Owner
		[894354094] = "Admin",
		[932666918] = "Moderator",
	} :: { [number]: string },
	Powers = {
		Owner = {
			Level = 3, BanDays = math.huge, BansPerHour = math.huge, Unban = true, CoinsPerDay = math.huge, CoinsPerPlayer = math.huge,
			TakeCoins = true, Log = true, Moderate = true, Manage = true,
		},
		Admin = {
			Level = 2, BanDays = math.huge, BansPerHour = 10, Unban = true, CoinsPerDay = 3000, CoinsPerPlayer = 1000,
			TakeCoins = false, Log = true, Moderate = true, Manage = false,
		},
		Moderator = {
			Level = 1, BanDays = 7, BansPerHour = 10, Unban = false, CoinsPerDay = 0, CoinsPerPlayer = 0,
			TakeCoins = false, Log = false, Moderate = false, Manage = false,
		},
	} :: { [string]: Power },
	-- Fitur yang bisa ditutup tanpa publish (ServerScriptService/Switches). Default = aturan biasa; Open = Ranked terbuka berapa pun
	-- pemain yang online
	Switches = {
		{ Id = "Ranked", States = { "Default", "Open", "Off" } },
		{ Id = "Casual", States = { "Default", "Off" } },
		{ Id = "FFA", States = { "Default", "Off" } },
		{ Id = "Shop", States = { "Default", "Off" } },
		{ Id = "Crews", States = { "Default", "Off" } },
	},
	BanDays = { 1, 7, 30, math.huge },
	-- Pemain membaca alasannya, jadi dipilih dari daftar; catatan bebas hanya untuk admin
	Reasons = { "Cheating or exploiting", "Harassment", "Inappropriate name", "Teaming with enemies", "Leaving matches on purpose", "Other rule violation" },
	CoinReasons = { "Bug compensation", "Lost progress", "Event prize", "Correction" },
	NoteLength = 100, -- juga untuk pengumuman
	AnnounceTime = 30, -- detik antar pengumuman tiap admin
	FlagDays = 30, -- tanda otomatis yang tidak bertambah terhapus sendiri
	FlagRows = 50, -- tanda terbanyak yang tampil
	ConfirmCoins = 10000, -- di atas ini jumlahnya harus diketik ulang
	MaxCoins = 1e9, -- batas angka yang masuk akal untuk satu kiriman
	LogDays = 30, -- log yang bisa dibuka dari menu
	LogRows = 100, -- log terbaru yang tampil per hari
}
