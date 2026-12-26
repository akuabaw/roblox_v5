--!strict
-- Statistik senjata (GDD: Senjata). Semua angka adalah titik awal untuk playtest.
-- Handling baru diisi untuk senjata yang sudah dikerjakan; Recoil adalah acuan untuk mengisi sisanya.

export type Handling = {
	ReloadTime: number, -- detik
	Range: number, -- studs
	RecoilVertical: number, -- derajat per peluru
	RecoilRecovery: number, -- derajat per detik setelah berhenti menembak
}

export type Weapon = {
	DisplayName: string,
	Slot: "Primary" | "Secondary",
	BodyDamage: number,
	RoundsPerMinute: number,
	MagazineSize: number,
	Recoil: "Low" | "LowMedium" | "Medium" | "High",
	Handling: Handling?,
}

local Weapons: { [string]: Weapon } = {
	AssaultRifle = {
		DisplayName = "Assault Rifle",
		Slot = "Primary",
		BodyDamage = 28,
		RoundsPerMinute = 600,
		MagazineSize = 30,
		Recoil = "Medium",
		Handling = {
			ReloadTime = 2.2,
			Range = 600,
			RecoilVertical = 0.6,
			RecoilRecovery = 6,
		},
	},
	SMG = {
		DisplayName = "SMG",
		Slot = "Primary",
		BodyDamage = 21,
		RoundsPerMinute = 850,
		MagazineSize = 30,
		Recoil = "Low",
	},
	Carbine = {
		DisplayName = "Carbine",
		Slot = "Primary",
		BodyDamage = 25,
		RoundsPerMinute = 700,
		MagazineSize = 30,
		Recoil = "LowMedium",
	},
	HeavyRifle = {
		DisplayName = "Heavy Rifle",
		Slot = "Primary",
		BodyDamage = 36,
		RoundsPerMinute = 450,
		MagazineSize = 25,
		Recoil = "High",
	},
	StandardPistol = {
		DisplayName = "Standard Pistol",
		Slot = "Secondary",
		BodyDamage = 24,
		RoundsPerMinute = 350,
		MagazineSize = 15,
		Recoil = "Low",
		Handling = {
			ReloadTime = 1.5,
			Range = 300,
			RecoilVertical = 1.2,
			RecoilRecovery = 6,
		},
	},
	CombatPistol = {
		DisplayName = "Combat Pistol",
		Slot = "Secondary",
		BodyDamage = 28,
		RoundsPerMinute = 300,
		MagazineSize = 12,
		Recoil = "Medium",
	},
	HeavyPistol = {
		DisplayName = "Heavy Pistol",
		Slot = "Secondary",
		BodyDamage = 45,
		RoundsPerMinute = 180,
		MagazineSize = 7,
		Recoil = "High",
	},
	MachinePistol = {
		DisplayName = "Machine Pistol",
		Slot = "Secondary",
		BodyDamage = 16,
		RoundsPerMinute = 900,
		MagazineSize = 20,
		Recoil = "High",
	},
}

return Weapons
