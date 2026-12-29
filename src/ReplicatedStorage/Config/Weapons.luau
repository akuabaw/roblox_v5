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
		BodyDamage = 14,
		RoundsPerMinute = 580,
		MagazineSize = 30,
		Recoil = "Medium",
		Handling = {
			ReloadTime = 2.4,
			Range = 600,
			RecoilVertical = 0.65,
		},
	},
	Wraith = {
		DisplayName = "Wraith",
		Slot = "Primary",
		BodyDamage = 12,
		RoundsPerMinute = 600,
		MagazineSize = 30,
		Recoil = "Low",
		Handling = {
			ReloadTime = 1.9,
			Range = 400,
			RecoilVertical = 0.45,
		},
	},
	Bastion = {
		DisplayName = "Bastion",
		Slot = "Primary",
		BodyDamage = 12,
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
		BodyDamage = 14,
		RoundsPerMinute = 550,
		MagazineSize = 30,
		Recoil = "Medium",
		Handling = {
			ReloadTime = 2.5,
			Range = 700,
			RecoilVertical = 0.7,
		},
	},

	Viper = {
		DisplayName = "Viper",
		Slot = "Secondary",
		BodyDamage = 9,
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
		BodyDamage = 9,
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
		BodyDamage = 12,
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
		BodyDamage = 8,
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
