--!strict
-- Statistik senjata (GDD: Senjata). Semua angka adalah titik awal untuk playtest.
-- Key sama dengan nama model di ReplicatedStorage.WeaponModels.

export type Handling = {
	ReloadTime: number, -- detik
	Range: number, -- studs
	RecoilVertical: number, -- derajat per peluru
}

export type Weapon = {
	DisplayName: string,
	Slot: "Primary" | "Secondary",
	BodyDamage: number,
	RoundsPerMinute: number,
	MagazineSize: number,
	Recoil: "Low" | "LowMedium" | "Medium" | "High",
	Handling: Handling,
	LongBarrel: boolean?, -- saat lari larasnya condong ke depan, karena kalau menggantung menembus lantai
}

local Weapons: { [string]: Weapon } = {
	Rifle = {
		DisplayName = "Rifle",
		LongBarrel = true,
		Slot = "Primary",
		BodyDamage = 32,
		RoundsPerMinute = 530,
		MagazineSize = 30,
		Recoil = "High",
		Handling = {
			ReloadTime = 2.4,
			Range = 600,
			RecoilVertical = 0.9,
		},
	},
	Wraith = {
		DisplayName = "Wraith",
		Slot = "Primary",
		BodyDamage = 21,
		RoundsPerMinute = 600,
		MagazineSize = 30,
		Recoil = "Low",
		Handling = {
			ReloadTime = 1.9,
			Range = 400,
			RecoilVertical = 0.35,
		},
	},
	Bastion = {
		DisplayName = "Bastion",
		Slot = "Primary",
		BodyDamage = 28,
		RoundsPerMinute = 600,
		MagazineSize = 30,
		Recoil = "Medium",
		Handling = {
			ReloadTime = 2.5,
			Range = 600,
			RecoilVertical = 0.55,
		},
	},
	Warden = {
		DisplayName = "Warden",
		LongBarrel = true,
		Slot = "Primary",
		BodyDamage = 36,
		RoundsPerMinute = 450,
		MagazineSize = 25,
		Recoil = "High",
		Handling = {
			ReloadTime = 2.5,
			Range = 700,
			RecoilVertical = 1,
		},
	},

	Viper = {
		DisplayName = "Viper",
		Slot = "Secondary",
		BodyDamage = 24,
		RoundsPerMinute = 350,
		MagazineSize = 15,
		Recoil = "Low",
		Handling = {
			ReloadTime = 1.5,
			Range = 300,
			RecoilVertical = 1.2,
		},
	},
	Talon = {
		DisplayName = "Talon",
		Slot = "Secondary",
		BodyDamage = 28,
		RoundsPerMinute = 300,
		MagazineSize = 12,
		Recoil = "Medium",
		Handling = {
			ReloadTime = 1.6,
			Range = 300,
			RecoilVertical = 1.6,
		},
	},
	Raptor = {
		DisplayName = "Raptor",
		Slot = "Secondary",
		BodyDamage = 45,
		RoundsPerMinute = 180,
		MagazineSize = 7,
		Recoil = "High",
		Handling = {
			ReloadTime = 1.9,
			Range = 350,
			RecoilVertical = 3,
		},
	},
	Cobra = {
		DisplayName = "Cobra",
		Slot = "Secondary",
		BodyDamage = 16,
		RoundsPerMinute = 900,
		MagazineSize = 20,
		Recoil = "High",
		Handling = {
			ReloadTime = 1.8,
			Range = 200,
			RecoilVertical = 0.7,
		},
	},
}

return Weapons
