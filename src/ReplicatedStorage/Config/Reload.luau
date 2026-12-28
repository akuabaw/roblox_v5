--!strict
-- Urutan gerak reload. Hanya tampilan: lamanya tetap ReloadTime di Config.Weapons.
-- Semua waktu adalah tahap 0-1 dari reload lengkap (magazin kosong). Kalau masih ada peluru, mengokang dilewati
-- dan sisanya diperlambat supaya selesai di waktu yang sama.

local Weapons = require(script.Parent.Weapons)

export type Spec = {
	Pistol: boolean,
	Out: number, -- magazin mulai lepas
	Drop: number, -- magazin lama dilepas dari tangan (pistol: sama dengan Out)
	Take: number, -- magazin baru diambil dari pinggang
	Align: number, -- magazin baru sampai di bawah lubangnya
	Seat: number, -- terpasang
	RackFrom: number, -- tangan mulai menuju kokang; dari sini sampai RackTo dilewati kalau masih ada peluru
	Pull: number, -- kokang mulai ditarik (pistol: slide sudah terbuka dari awal)
	Release: number, -- kokang atau slide menutup
	RackTo: number,
}

local RIFLE: Spec = {
	Pistol = false,
	Out = 0.16, Drop = 0.27, Take = 0.4, Align = 0.55, Seat = 0.63,
	RackFrom = 0.68, Pull = 0.77, Release = 0.83, RackTo = 0.87,
}
local PISTOL: Spec = {
	Pistol = true,
	Out = 0.13, Drop = 0.13, Take = 0.3, Align = 0.5, Seat = 0.6,
	RackFrom = 0.65, Pull = 0.65, Release = 0.73, RackTo = 0.78,
}

local Reload = {}

function Reload.Spec(weapon: string): Spec
	return if Weapons[weapon].Slot == "Secondary" then PISTOL else RIFLE
end

function Reload.Stage(spec: Spec, progress: number, empty: boolean): number
	if empty then
		return progress
	end
	local skipped = spec.RackTo - spec.RackFrom
	local stage = progress * (1 - skipped)
	return if stage > spec.RackFrom then stage + skipped else stage
end

-- Tahap reload senjata yang sedang dipegang, atau nil kalau tidak sedang reload
function Reload.Of(root: Instance): (number?, Spec?, boolean)
	local endsAt = root:GetAttribute("ReloadEndsAt") or 0
	local slot = root:GetAttribute("Slot") or ""
	local weapon = slot ~= "" and root:GetAttribute(slot)
	local config = weapon and Weapons[weapon]
	if endsAt <= 0 or not config then
		return nil, nil, false
	end
	local empty = root:GetAttribute(slot .. "Ammo") == 0
	local spec = Reload.Spec(weapon)
	local progress = math.clamp(1 - (endsAt - time()) / (config.Handling :: Weapons.Handling).ReloadTime, 0, 1)
	return Reload.Stage(spec, progress, empty), spec, empty
end

return Reload
