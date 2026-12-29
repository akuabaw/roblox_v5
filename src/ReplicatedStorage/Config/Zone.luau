--!strict
-- Tahap zona (GDD: Zona). Satuan studs dan detik, dihitung dari awal fase Combat. Damage zona menembus vest.

export type Stage = {
	Radius: number,
	Wait: number, -- lingkaran ini sudah tampil, tetapi zona belum bergerak
	Shrink: number, -- lama zona mengecil sampai ke lingkaran ini
	DamagePerSecond: number, -- di luar zona, mulai saat mengecil ke tahap ini sampai tahap berikutnya bergerak
}

local Stages: { Stage } = {
	{ Radius = 180, Wait = 25, Shrink = 15, DamagePerSecond = 2 }, -- besar, hampir selebar kota
	{ Radius = 90, Wait = 20, Shrink = 20, DamagePerSecond = 5 },
	{ Radius = 40, Wait = 20, Shrink = 20, DamagePerSecond = 10 },
	{ Radius = 0, Wait = 15, Shrink = 15, DamagePerSecond = 20 }, -- penutup: menghabiskan zona 3, supaya ronde pasti selesai
}

return {
	Stages = Stages,
	ClosedDamageGrowth = 5, -- tambahan damage per detik, tiap detik setelah zona habis; mengalahkan heal tanpa batas
	MaxSpawnGap = 200, -- selisih jarak terjauh dari pusat zona 1 ke spawn kedua tim, supaya adil
}
