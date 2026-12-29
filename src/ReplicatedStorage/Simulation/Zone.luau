--!strict
-- Keadaan zona pada satu saat, sama di server dan client. Dibaca dari attribute Workspace yang diisi Services/Round:
-- ZoneStartsAt (jam server) dan Zone0..Zone3 = Vector3(X, radius, Z). Zone0 = seluruh map.
-- Lingkaran berikutnya baru diisi saat gilirannya tampil, jadi client tidak bisa mengintip zona terakhir.

local Config = require(game:GetService("ReplicatedStorage").Config.Zone)

export type State = {
	Current: Vector3, -- X, radius, Z
	Next: Vector3?,
	Stage: number, -- tahap yang sedang ditunggu atau dituju; setelah zona habis = jumlah tahap
	Shrinking: boolean,
	Remaining: number, -- detik sampai Shrinking berganti; 0 setelah zona habis
	DamagePerSecond: number,
}

local Zone = {}

function Zone.Get(now: number): State?
	local from = workspace:GetAttribute("Zone0") :: Vector3?
	if not from then
		return nil
	end
	local elapsed = now - (workspace:GetAttribute("ZoneStartsAt") :: number? or now)
	local damage = 0
	for index, stage in Config.Stages do
		local to = if stage.Radius == 0 then Vector3.new(from.X, 0, from.Z) else workspace:GetAttribute("Zone" .. index) :: Vector3?
		if elapsed < stage.Wait or not to then
			return { Current = from, Next = to, Stage = index, Shrinking = false, Remaining = math.max(0, stage.Wait - elapsed), DamagePerSecond = damage }
		end
		elapsed -= stage.Wait
		damage = stage.DamagePerSecond
		if elapsed < stage.Shrink then
			return { Current = from:Lerp(to, elapsed / stage.Shrink), Next = to, Stage = index, Shrinking = true, Remaining = stage.Shrink - elapsed, DamagePerSecond = damage }
		end
		elapsed -= stage.Shrink
		from = to
	end
	return { Current = from, Stage = #Config.Stages, Shrinking = false, Remaining = 0, DamagePerSecond = damage + elapsed * Config.ClosedDamageGrowth }
end

function Zone.Outside(state: State, position: Vector3): boolean
	return Vector2.new(position.X - state.Current.X, position.Z - state.Current.Z).Magnitude > state.Current.Y
end

return Zone
