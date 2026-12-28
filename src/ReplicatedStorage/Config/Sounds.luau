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

local Sounds: { [string]: Sound } = {
	-- Tembakan dua lapis: letusan tajam hanya di dekat, gema rendah terdengar hampir seluruh map
	RifleShot = {
		Asset = "rbxassetid://132715506060068",
		Volume = 1,
		Voices = 4,
		PitchVariation = 0.03,
		Rolloff = { [0] = 1, [30] = 0.8, [100] = 0.4, [250] = 0.12, [500] = 0 },
	},
	PistolShot = {
		Asset = "rbxassetid://113819245110179",
		Volume = 0.8,
		Voices = 3,
		PitchVariation = 0.03,
		Rolloff = { [0] = 1, [30] = 0.75, [100] = 0.3, [250] = 0.08, [400] = 0 },
	},
	-- Letusan teredam: assets/sounds/Wraith2.wav dan gemanya Silenced_Echo.wav
	WraithShot = {
		Asset = "rbxassetid://106615862498004",
		Volume = 1.2,
		Voices = 4,
		PitchVariation = 0.03,
		Rolloff = { [0] = 1, [30] = 0.8, [100] = 0.4, [250] = 0.12, [500] = 0 },
	},
	WraithEcho = {
		Asset = "rbxassetid://135863735086359",
		Volume = 0.8,
		Voices = 4,
		PitchVariation = 0.05,
		LowPass = 1800,
		Rolloff = { [0] = 0.5, [100] = 0.6, [300] = 0.4, [700] = 0.18, [1200] = 0.05, [1600] = 0 },
	},
	-- Dari rekaman assets/sounds/wraith.mp3 (tools/make_wraith_sounds.ps1)
	WardenShot = {
		Asset = "rbxassetid://116480763757101",
		Volume = 1.5,
		Voices = 4,
		PitchVariation = 0.03,
		Rolloff = { [0] = 1, [30] = 0.8, [100] = 0.4, [250] = 0.12, [500] = 0 },
	},
	WardenEcho = {
		Asset = "rbxassetid://127640241071780",
		Volume = 0.8,
		Voices = 4,
		PitchVariation = 0.05,
		LowPass = 1800,
		Rolloff = { [0] = 0.5, [100] = 0.6, [300] = 0.4, [700] = 0.18, [1200] = 0.05, [1600] = 0 },
	},
	-- assets/sounds/Bastion.wav dan gemanya Bastion_Echo.wav
	BastionShot = {
		Asset = "rbxassetid://133766567635464",
		Volume = 0.7,
		Voices = 4,
		PitchVariation = 0.03,
		Rolloff = { [0] = 1, [30] = 0.8, [100] = 0.4, [250] = 0.12, [500] = 0 },
	},
	BastionEcho = {
		Asset = "rbxassetid://79908519490072",
		Volume = 1,
		Voices = 4,
		PitchVariation = 0.05,
		LowPass = 1800,
		Rolloff = { [0] = 0.5, [100] = 0.6, [300] = 0.4, [700] = 0.18, [1200] = 0.05, [1600] = 0 },
	},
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
	-- Suara yang sama untuk penembak, 2D supaya tetap terdengar saat target jauh
	HitConfirm = {
		Asset = "rbxassetid://133736092379633",
		Volume = 0.45,
		Voices = 3,
		PitchVariation = 0.04,
	},
}

return {
	Sounds = Sounds,
	EchoEnabled = true, -- false = matikan echo semua senjata; satu senjata saja: Echo = false di bawah
	-- Pitch rendah = kaliber terasa lebih besar
	Weapons = {
		Rifle = { Shot = "RifleShot", Pitch = 0.94 },
		Wraith = { Shot = "WraithShot", Echo = "WraithEcho", Pitch = 1 },
		Bastion = { Shot = "BastionShot", Echo = "BastionEcho", Pitch = 1 },
		Warden = { Shot = "WardenShot", Echo = "WardenEcho", Pitch = 1 },
		Viper = { Shot = "PistolShot", Pitch = 1 },
		Talon = { Shot = "PistolShot", Pitch = 0.95 },
		Raptor = { Shot = "PistolShot", Pitch = 0.8 },
		Cobra = { Shot = "PistolShot", Pitch = 1.12 },
	} :: { [string]: { Shot: string, Echo: (string | false)?, Pitch: number } }, -- Echo kosong = ShotEcho, false = tanpa echo
}
