-- Suara tembakan AK khusus senjata Rifle, tanpa mengubah Config.Sounds atau Controllers.Sound.
-- Dimatikan di kedua place (Enabled = false): Rifle sekarang memakai RifleShot di Config.Sounds.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("Sounds"))

SoundConfig.Sounds.AKShot = {
	Asset = "rbxassetid://101660864022557",
	Volume = 1,
	Voices = 4,
	PitchVariation = 0.03,
	Rolloff = { [0] = 1, [30] = 0.8, [100] = 0.4, [250] = 0.12, [500] = 0 },
}

-- Echo kosong = tetap memakai ShotEcho bawaan
SoundConfig.Weapons.Rifle = { Shot = "AKShot", Pitch = 0.94 }
