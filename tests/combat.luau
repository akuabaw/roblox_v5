-- Jalankan di Studio (Edit), misalnya lewat execute_luau atau Command Bar.
local Combat = require(game.ReplicatedStorage.Simulation.Combat)

local function same(name, a, b, x, y)
	assert(math.abs(a - x) < 1e-3 and math.abs(b - y) < 1e-3, `{name}: dapat {a}, {b}`)
end
local health, vest = Combat.ApplyDamage(100, 100, 28)
same("vest menyerap semua", health, vest, 100, 72)
health, vest = Combat.ApplyDamage(100, 10, 28)
same("sisa ke HP", health, vest, 82, 0)
health, vest = Combat.ApplyDamage(20, 0, 70)
same("tidak di bawah nol", health, vest, 0, 0)

local box = CFrame.new(0, 0, -10) * CFrame.Angles(0, math.rad(90), 0)
local size = Vector3.new(4, 2, 2)
local forward = -Vector3.zAxis
assert(math.abs(Combat.RayBox(Vector3.zero, forward, box, size) - 8) < 1e-3, "kotak yang diputar")
assert(Combat.RayBox(Vector3.new(3, 0, 0), forward, box, size) == nil, "meleset ke samping")
assert(Combat.RayBox(Vector3.zero, -forward, box, size) == nil, "kotak di belakang")
return "combat OK"
