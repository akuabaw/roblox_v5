--!strict
-- Tahap zona (GDD: Zona). StartTime dihitung dari awal fase Combat.
-- Damage zona menembus vest.

export type Stage = {
	StartTime: number, -- detik
	RadiusScale: number, -- terhadap radius awal map
	DamagePerSecond: number,
}

local Stages: { Stage } = {
	{ StartTime = 0, RadiusScale = 1, DamagePerSecond = 2 },
	{ StartTime = 40, RadiusScale = 0.6, DamagePerSecond = 5 },
	{ StartTime = 70, RadiusScale = 0.3, DamagePerSecond = 10 },
	{ StartTime = 100, RadiusScale = 0.1, DamagePerSecond = 20 },
}

return {
	Stages = Stages,
}
