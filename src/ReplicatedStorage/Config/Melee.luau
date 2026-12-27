--!strict
-- Senjata jarak dekat (GDD: Pisau). Key sama dengan nama model di ReplicatedStorage.WeaponModels.
-- Semua angka adalah titik awal untuk playtest.

export type Attack = {
	Clip: string, -- key di Config.Animations
	Damage: number,
	HitAt: number, -- detik dari awal ayunan sampai kena; cocokkan dengan klip
	Interval: number, -- detik sampai serangan berikutnya
	Arc: number, -- derajat, lebar jangkauan di depan badan
}

export type Melee = {
	DisplayName: string,
	Range: number, -- studs, dari tengah badan ke tengah badan target
	Attacks: { Attack }, -- bergantian selama tombol serang ditekan
}

local Melee: { [string]: Melee } = {
	Fang = {
		DisplayName = "Fang",
		Range = 7,
		Attacks = {
			{ Clip = "MeleeSlash", Damage = 40, HitAt = 0.2, Interval = 0.5, Arc = 100 },
			{ Clip = "MeleeStab", Damage = 55, HitAt = 0.22, Interval = 0.6, Arc = 60 },
		},
	},
}

return Melee
