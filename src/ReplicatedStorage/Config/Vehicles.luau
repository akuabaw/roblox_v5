--!strict
-- Statistik mobil dan ban (GDD: Mobil, Ban mobil bisa pecah).
-- Kecepatan masih berupa tingkat; angka studs/detik ditentukan di Fase 2.

export type Vehicle = {
	DisplayName: string,
	Speed: "Low" | "Medium" | "High",
	MaxHealth: number,
}

local Types: { [string]: Vehicle } = {
	Sport = { DisplayName = "Sport", Speed = "High", MaxHealth = 600 },
	Sedan = { DisplayName = "Sedan", Speed = "Medium", MaxHealth = 900 },
	SUV = { DisplayName = "SUV", Speed = "Low", MaxHealth = 1300 },
}

return {
	Types = Types,
	SeatCount = 2,
	CountPerTypePerSpawn = 1,
	TireMaxHealth = 60,
	-- Indeks = jumlah ban pecah; nilai = pengali kecepatan maksimum.
	PoppedTireSpeedMultiplier = { 0.8, 0.55, 0.15, 0 },
}
