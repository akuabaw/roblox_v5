-- Pemeriksaan kursi mobil: sambungan yang diputus Roblox di layar pemain harus terpasang lagi sendiri.
-- Cara menjalankan: tekan Play di Test Ingame, naik mobil, lalu jalankan isi file ini di Client (misalnya lewat execute_luau).

local humanoid = game:GetService("Players").LocalPlayer.Character.Humanoid
local seat = humanoid.SeatPart
assert(seat, "naik mobil dulu")

humanoid.Sit = false -- meniru koreksi server yang terlambat; di server pemain tetap duduk
task.wait(0.6)
assert(humanoid.SeatPart == seat, "sambungan kursi tidak pulih")
assert(humanoid.RootPart.AssemblyRootPart == seat.AssemblyRootPart, "badan tidak menyatu dengan mobil")
print("vehicle_seat: lolos")
