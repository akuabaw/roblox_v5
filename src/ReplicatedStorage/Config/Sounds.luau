--!strict
-- Suara game. Asset kosong = belum diunggah ke Roblox, jadi dilewati tanpa error.
-- Semua angka adalah titik awal untuk playtest.

export type Sound = {
	Asset: string,
	Volume: number,
	Voices: number, -- berapa yang boleh tumpang tindih per sumber
	PitchVariation: number, -- acak +-, supaya pengulangan tidak terdengar seperti mesin
	LowPass: number?, -- Hz; suara jauh kehilangan nada tinggi
	Rolloff: { [number]: number }?, -- jarak (studs) ke volume 0-1; kosong = 2D
}

local RIFLE_ROLLOFF = { [0] = 1, [30] = 0.8, [100] = 0.4, [250] = 0.12, [500] = 0 }
local PISTOL_ROLLOFF = { [0] = 1, [30] = 0.75, [100] = 0.3, [250] = 0.08, [400] = 0 }
local ENGINE_ROLLOFF = { [0] = 1, [20] = 0.9, [60] = 0.45, [150] = 0.12, [300] = 0 }
local function shot(asset: string, volume: number, rolloff: { [number]: number }): Sound
	return { Asset = asset, Volume = volume, Voices = 4, PitchVariation = 0.03, Rolloff = rolloff }
end

local function engine(asset: string, volume: number): Sound
	return { Asset = asset, Volume = volume, Voices = 1, PitchVariation = 0, Rolloff = ENGINE_ROLLOFF }
end

local Sounds: { [string]: Sound } = {
	-- Tembakan dua lapis: letusan tajam hanya di dekat, gema rendah terdengar hampir seluruh map
	-- Letusan dari dua soundpack, filenya di assets/sounds dengan nama senjatanya (Bastion: Bastion2.wav)
	RifleShot = shot("rbxassetid://130320421539287", 1.5, RIFLE_ROLLOFF),
	BastionShot = shot("rbxassetid://99834045462664", 1.5, RIFLE_ROLLOFF),
	WardenShot = shot("rbxassetid://122180885574311", 1.3, RIFLE_ROLLOFF),
	RaptorShot = shot("rbxassetid://135521661024696", 1.5, PISTOL_ROLLOFF),
	ViperShot = shot("rbxassetid://71492988556728", 0.55, PISTOL_ROLLOFF),
	TalonShot = shot("rbxassetid://101332800812254", 0.45, PISTOL_ROLLOFF),
	CobraShot = shot("rbxassetid://80365455662976", 0.45, PISTOL_ROLLOFF),
	WraithShot = shot("rbxassetid://122042362862558", 0.85, RIFLE_ROLLOFF), -- Wraith3.wav
	ShotEcho = {
		Asset = "rbxassetid://72849715559144",
		Volume = 0.6,
		Voices = 4,
		PitchVariation = 0.05,
		LowPass = 1800,
		Rolloff = { [0] = 0.5, [100] = 0.6, [300] = 0.4, [700] = 0.18, [1200] = 0.05, [1600] = 0 },
	},
	Reload = {
		Asset = "rbxassetid://114825766407568",
		Volume = 0.7,
		Voices = 1,
		PitchVariation = 0.03,
		Rolloff = { [0] = 1, [10] = 0.8, [30] = 0.3, [60] = 0 },
	},
	-- Di badan korban, terdengar oleh orang sekitar
	BodyHit = {
		Asset = "rbxassetid://80103948759866",
		Volume = 0.8,
		Voices = 3,
		PitchVariation = 0.08,
		Rolloff = { [0] = 1, [15] = 0.8, [50] = 0.3, [100] = 0 },
	},
	-- 2D, hanya untuk pemain yang mati tertembak
	Death = {
		Asset = "rbxassetid://110169813143307",
		Volume = 1,
		Voices = 1,
		PitchVariation = 0,
	},
	-- Peluru kena badan, hanya untuk penembak; 2D supaya tetap terdengar saat target jauh
	BulletHit = {
		Asset = "rbxassetid://108882657592540",
		Volume = 0.6,
		Voices = 4,
		PitchVariation = 0.04,
	},
	-- Mesin mobil, diputar berulang; file di assets/sounds. Rekaman Sedan lebih keras, jadi angkanya lebih kecil
	EngineIdle = engine("rbxassetid://126739446734611", 0.25), -- Idlee.wav
	EngineSport = engine("rbxassetid://73303401508282", 0.4),
	EngineSedan = engine("rbxassetid://96043327658948", 0.27),
	-- Pisau kena badan, hanya untuk penyerang
	HitConfirm = {
		Asset = "rbxassetid://133736092379633",
		Volume = 0.45,
		Voices = 3,
		PitchVariation = 0.04,
	},
}

return {
	Sounds = Sounds,
	-- Mesin mobil: suara diam berganti halus ke suara jalan sesuai jenisnya
	Engine = {
		Idle = "EngineIdle",
		Drive = { Sport = "EngineSport", Sedan = "EngineSedan" } :: { [string]: string }, -- jenis tanpa suara jalan hanya memakai Idle
		Fade = NumberRange.new(2, 14), -- studs/detik: di bawahnya diam, di atasnya suara jalan penuh
		Pitch = NumberRange.new(0.75, 1.3), -- dari pelan sampai MaxSpeed
		Follow = 6, -- per detik; makin kecil makin lambat mengikuti kecepatan
	},
	EchoEnabled = true, -- false = matikan echo semua senjata; satu senjata saja: Echo = false di bawah
	-- Pitch rendah = kaliber terasa lebih besar
	Weapons = {
		Rifle = { Shot = "RifleShot", Pitch = 1 },
		Wraith = { Shot = "WraithShot", Pitch = 1 },
		Bastion = { Shot = "BastionShot", Pitch = 1 },
		Warden = { Shot = "WardenShot", Pitch = 1 },
		Viper = { Shot = "ViperShot", Pitch = 1 },
		Talon = { Shot = "TalonShot", Pitch = 1 },
		Raptor = { Shot = "RaptorShot", Pitch = 1 },
		Cobra = { Shot = "CobraShot", Pitch = 1 },
	} :: { [string]: { Shot: string, Echo: (string | false)?, Pitch: number } }, -- Echo kosong = ShotEcho, false = tanpa echo
}
