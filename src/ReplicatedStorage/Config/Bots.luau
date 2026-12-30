--!strict
-- Bot pengisi slot kosong di Match (GDD: Casual). Attribute Workspace "Bots" = false mematikannya, misalnya untuk tes sendirian.

return {
	-- Nama diacak dari potongan ini, misalnya FrostWolf27, itz_Luna, atau mia_204. Paling panjang 16 huruf supaya tidak terpotong di HUD.
	-- Tiap daftar minimal 10 isi, supaya bot dalam satu match tidak berbagi potongan
	Names = {
		First = { "Frost", "Shadow", "Neon", "Turbo", "Silent", "Pixel", "Lunar", "Cosmic", "Toxic", "Rapid", "Crispy", "Sleepy", "Hyper", "Icy", "Epic", "Lucky" },
		Second = { "Wolf", "Ninja", "Panda", "Tiger", "Gamer", "Noodle", "Rider", "Waffle", "Ghost", "Blaze", "Fox", "Taco", "Viking", "Sniper", "Potato", "Dragon" },
		Nick = { "Luna", "Kai", "Mia", "Leo", "Zoe", "Max", "Ruby", "Finn", "Nova", "Jay", "Lily", "Axel", "Skye", "Theo", "Ivy", "Milo" },
		Prefix = { "itz_", "ii", "not_", "its", "real_", "xX_", "im_", "lil_", "just_", "oof_" },
	},
	-- Penampilan: item katalog buatan Roblox, diacak per bot. Badannya tetap Config/Avatar supaya hitbox sama dengan pemain
	Looks = {
		Skins = {
			Color3.fromRGB(255, 220, 190), Color3.fromRGB(234, 192, 158), Color3.fromRGB(204, 142, 105), Color3.fromRGB(160, 110, 78),
			Color3.fromRGB(124, 84, 60), Color3.fromRGB(86, 58, 44), Color3.fromRGB(245, 205, 48), Color3.fromRGB(248, 248, 248),
		},
		Face = { 7074764, 7074786, 8329679, 144075659, 86487700, 15432080, 12145366, 7074729, 31117267, 616381207, 26424808, 398675764 },
		Hair = {
			1103003368, 2956239660, 451221329, 63690008, 451220849, 9243992729, 9174355709, 376524487, 3814474927, 9244021842,
			7193442167, 376526888, 7193448258, 9244111257, 9244095135, 6993754725, 3814476174, 9174354743, 7193386173, 7193445686,
			7193450455, 9244089488, 7193448988, 9244114211, 7193401217, 9174353649, 7193444640, 9243987340, 9244057408, 7193405096,
			376548738, 376527350, 7193454569, 9244067444, 9244029916, 9244148336, 9244125859, 9244145658, 9244064248, 7193455510,
		},
		Hat = { 417457461, 607702162, 2646473721, 607700713, 48474313, 617605556, 4819740796, 3403874988, 3662265036, 3409612660, 4324158403 },
		FaceAccessory = { 376527500, 376526673, 17682484184, 3798251754, 110673146052704 },
		Back = { 15184919050, 14475021971, 17266515535, 10998685236, 15121267846 },
		Shirt = {
			607785314, 3670737444, 398633584, 144076358, 382538059, 398635081, 398634295, 4047886060, 4047884939, 4047884046, 144076436,
			382537702, 382537085,
		},
		Pants = { 398633812, 398635338, 398634487, 144076760, 382538503, 382537950, 382537569, 382537806 },
		-- Peluang memakai: Hat menggantikan rambut
		Chance = { Hat = 0.25, FaceAccessory = 0.3, Back = 0.2 },
	},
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
