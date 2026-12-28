--!strict
-- Aturan match, ronde, dan pemain (GDD: Alur match dan ronde, Vest dan healing).

return {
	TeamSize = 5,
	Maps = { "City", "Harbor", "Desert" },

	-- Durasi tiap state dalam detik.
	Duration = {
		MapBan = 20,
		Prep = 15,
		Combat = 120,
		RoundEnd = 5,
	},

	Score = {
		RoundsToWin = 5,
		DeuceAt = 4, -- deuce mulai saat skor 4-4
		DeuceLead = 2, -- selisih ronde untuk menang saat deuce
		DrawAt = 5, -- 5-5 berakhir draw
	},

	FFA = {
		KillsToWin = 25,
		Duration = 600, -- detik
		ResultTime = 10, -- detik hasil tampil sebelum match berikutnya
		SpawnProtection = 2, -- detik kebal setelah spawn
		MinEnemyDistance = 150, -- studs dari musuh terdekat saat memilih titik spawn
		ArenaMinEnemyDistance = 60, -- sama, untuk arena kecil di Lobby
		ArenaMaxPlayers = 12,
	},

	PistolRound = 1,
	SwapSpawnAfterRound = 4, -- saat deuce, spawn ditukar tiap ronde

	Player = {
		MaxHealth = 100,
		MaxVest = 100,
		HeadshotMultiplier = 2.5,
		WalkSpeed = 12,
		SprintSpeed = 24,
		TiredSprintSpeed = 18, -- lari saat energi habis
		Energy = { DrainTime = 6, RefillTime = 5, RefillDelay = 1, JumpCost = 0.15, RecoverAt = 0.4 }, -- detik: penuh sampai habis, kosong sampai penuh, jeda setelah berhenti lari atau lompat; JumpCost = bagian bar per lompatan; RecoverAt = setelah habis, energi baru bisa dipakai lagi mulai isi ini
		ItemWalkSpeed = 8, -- saat memakai heal atau vest
		AimWalkSpeed = 8,
		CrouchWalkSpeed = 6, -- juga saat aim atau memakai item sambil jongkok
		StopDeceleration = { Sprint = 36, Walk = 20, Aim = 60 }, -- studs/detik² setelah tombol arah dilepas: dari lari ke jalan, dari jalan sampai diam, dan saat aim; makin kecil makin jauh
		Acceleration = 34, -- studs/detik²: mulai bergerak, dan berganti antara jalan, lari, dan aim
		JumpHeight = 4.5, -- studs; bawaan Roblox 7,2
		TiredJumpHeight = 1.95, -- lompat saat energi habis; tinggi terukur sekitar 2,25 (50%)
		AimSensitivity = 0.5, -- pengali sensitivitas kamera saat aim
		AimFieldOfView = 50, -- zoom; normal 70
		BlockedMarkRange = 10, -- studs; tanda X hanya muncul untuk tembok sedekat ini saat aim
		TurnSpeed = 9, -- radian/detik badan berputar ke arah gerak
		AimTurnSpeed = 14, -- radian/detik badan berputar ke arah bidikan saat aim atau menembak
		RecoilRecovery = { Delay = 0.15, Speed = 9 }, -- detik setelah peluru terakhir, lalu laju bidikan kembali ke titik awal
		Roll = { -- hanya bisa saat aim
			Duration = 0.7, -- sama dengan panjang klip animasi
			Speed = 26, -- puncak di tengah roll; awal dan akhir sama dengan AimWalkSpeed
			Cooldown = 0.5, -- detik setelah roll selesai
		},
	},

	DefaultLoadout = { Primary = "Bastion", Secondary = "Viper", Melee = "Fang" },
	MaxLagCompensation = 0.3, -- detik; batas mundur posisi target saat validasi tembakan

	-- Stok tanpa batas. Tidak batal saat ditembak.
	Items = {
		Heal = { UseTime = 4, RestoreTo = 100 },
		Vest = { UseTime = 5, RestoreTo = 100 },
	},
}
