--!strict
-- Statistik mobil dan ban (GDD: Mobil, Ban mobil bisa pecah). Satuan studs dan detik.

export type Vehicle = {
	DisplayName: string,
	MaxSpeed: number,
	Acceleration: number, -- dari diam; mengecil sampai nol di MaxSpeed
	Brake: number,
	Grip: number, -- percepatan ke samping saat belok; makin besar makin tajam di kecepatan tinggi
	MaxHealth: number,
}

local Types: { [string]: Vehicle } = {
	Sport = { DisplayName = "Sport", MaxSpeed = 90, Acceleration = 45, Brake = 90, Grip = 80, MaxHealth = 600 },
	Sedan = { DisplayName = "Sedan", MaxSpeed = 75, Acceleration = 36, Brake = 80, Grip = 72, MaxHealth = 900 },
	SUV = { DisplayName = "SUV", MaxSpeed = 60, Acceleration = 28, Brake = 70, Grip = 62, MaxHealth = 1300 },
}

return {
	Types = Types,
	TeamPaint = { ["Team A"] = Color3.fromRGB(30, 90, 215), ["Team B"] = Color3.fromRGB(200, 30, 30) }, -- cat mobil di Match
	ReverseSpeed = 22,
	SteerAngle = 38, -- derajat roda depan saat pelan
	SteerSpeed = 4.5, -- per detik, dari lurus ke belok penuh; makin kecil makin lembut
	SteerReturnSpeed = 6,
	CornerSpeed = 0.6, -- pengali MaxSpeed saat belok penuh dengan gas ditahan
	PedalSpeed = 4, -- per detik, dari lepas gas ke gas penuh
	EnterDistance = 7, -- dari pintu
	EnterMaxSpeed = 12, -- mobil yang lebih cepat dari ini tidak bisa dinaiki
	SeatCount = 2,
	AimArc = 120, -- batas arah tembak dari kursi ke kiri dan ke kanan, derajat dari depan mobil
	CountPerTypePerSpawn = 1,
	SmokeBelow = 0.4, -- bagian HP; di bawah ini mobil berasap hitam
	BurnTime = 4.5, -- detik terbakar setelah HP habis, sebelum meledak
	Explosion = { Damage = 200, Radius = 22 }, -- penuh untuk yang di dalam, mengecil sampai nol di tepi radius (studs)
	TireMaxHealth = 25, -- pecah oleh 2 sampai 4 peluru
	-- Indeks = jumlah ban pecah; nilai = pengali kecepatan maksimum.
	PoppedTireSpeedMultiplier = { 0.8, 0.55, 0.15, 0 },
	PoppedTireGripMultiplier = { 0.8, 0.55, 0.4, 0.4 }, -- pengali cengkeram; makin kecil makin melebar dan meluncur
	PoppedTirePull = 0.12, -- setir tertarik ke sisi yang pecah, per ban (1 = belok penuh)
	PoppedTireWobble = 0.08, -- oleng kiri-kanan, per ban
}
