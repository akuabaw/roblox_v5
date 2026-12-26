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

	PistolRound = 1,
	SwapSpawnAfterRound = 4, -- saat deuce, spawn ditukar tiap ronde

	Player = {
		MaxHealth = 100,
		MaxVest = 100,
		HeadshotMultiplier = 2.5,
		WalkSpeed = 16,
		SprintSpeed = 24,
		ItemWalkSpeed = 8, -- saat memakai heal atau vest
		AimWalkSpeed = 10,
		AimSensitivity = 0.5, -- pengali sensitivitas kamera saat aim
		AimFieldOfView = 50, -- zoom; normal 70
		Roll = { -- hanya bisa saat aim
			Duration = 1, -- sama dengan panjang klip animasi
			Speed = 18, -- puncak di tengah roll; awal dan akhir sama dengan AimWalkSpeed
			Cooldown = 0.5, -- detik setelah roll selesai
		},
	},

	DefaultLoadout = { Primary = "AssaultRifle", Secondary = "StandardPistol" },
	MaxLagCompensation = 0.3, -- detik; batas mundur posisi target saat validasi tembakan

	-- Stok tanpa batas. Tidak batal saat ditembak.
	Items = {
		Heal = { UseTime = 4, RestoreTo = 100 },
		Vest = { UseTime = 5, RestoreTo = 100 },
	},
}
