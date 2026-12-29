--!strict
-- Bot pengisi slot kosong di Match (GDD: Casual). Attribute Workspace "Bots" = false mematikannya, misalnya untuk tes sendirian.

return {
	Names = { "Ash", "Bishop", "Cutter", "Dash", "Echo", "Falcon", "Grit", "Hex", "Jinx", "Knox" },
	Primaries = { "Rifle", "Wraith", "Bastion" },
	Secondaries = { "Viper", "Talon", "Cobra" },

	SightRange = 200, -- studs
	SightAngle = 65, -- derajat ke kiri dan kanan dari arah pandang
	HearRange = 30, -- studs; sedekat ini musuh disadari walau di belakang
	HearShots = 160, -- studs; tembakan musuh sejauh ini didatangi
	HearError = 15, -- studs; letak tembakan yang didengar meleset sampai sejauh ini
	Reaction = 0.55, -- detik dari melihat sampai mulai menembak
	TurnSpeed = 5, -- radian/detik arah bidikan
	AimError = { Start = 4, Settled = 1.4, SettleTime = 2.5 }, -- derajat; makin lama melihat target makin tepat
	Burst = { Fire = 0.5, Pause = 0.55 }, -- detik menembak dan jeda
	AimDistance = 35, -- studs; lebih jauh dari ini bot membidik, lebih dekat menembak sambil jalan
	PushAfter = 4, -- detik menembak tanpa kena sebelum maju mendekat
	ChaseTime = 7, -- detik mengejar ke tempat musuh terakhir terlihat
	HuntSpread = 60, -- studs; tanpa petunjuk, bot mencari di sekitar musuh terdekat, meleset sampai sejauh ini
	HoldTime = NumberRange.new(1, 3), -- detik berjaga setelah sampai
	HealBelow = 60, -- HP
	VestBelow = 40,
	SafeTime = 3, -- detik tanpa musuh sebelum heal, vest, atau reload

	-- Mobil
	BoardTime = 6, -- detik terakhir Prep saat bot naik; sebelum itu pemain bebas memilih mobil
	RideDistance = 120, -- studs; tujuan yang lebih dekat dari ini didatangi jalan kaki
	CarRange = 60, -- studs; mobil yang lebih jauh dari ini tidak didatangi
	WaitForPassenger = 4, -- detik
	DriveSpeed = 60, -- studs/detik di jalan lurus
	CornerGrip = 0.45, -- bagian Grip mobil yang dipakai di tikungan; makin kecil makin pelan
	DismountRange = 80, -- studs; musuh terlihat sedekat ini membuat bot berhenti dan turun
	LeaveBelow = 0.35, -- bagian HP mobil; di bawah ini bot turun
}
