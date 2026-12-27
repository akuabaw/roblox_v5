--!strict
-- Badan semua pemain sama (bundle "Robloxian 2.0" milik Roblox); kepala, warna kulit, pakaian, dan aksesori tetap milik pemain.
-- Bentuk tabel mengikuti Player:LoadCharacterWithAvatarRulesAsync. Ganti ID di sini untuk memakai badan lain.

local ONE, ZERO = NumberRange.new(1), NumberRange.new(0)

return {
	-- Lengan bawah dan telapak bundle ini terlalu besar; panjang lengan bawah (Y) tetap supaya pose tidak berubah
	LowerArmScale = Vector3.new(0.82, 1, 0.82),
	HandScale = Vector3.new(0.8, 0.85, 0.8),
	AvatarRules = {
		AvatarBodyRules = {
			AvatarType = Enum.GameAvatarType.R15,
			TorsoOverride = 27112025,
			LeftArmOverride = 27112052,
			RightArmOverride = 27112039,
			LeftLegOverride = 27112056,
			RightLegOverride = 27112068,
			-- Skala dikunci supaya ukuran hitbox sama.
			-- shortcut: DepthScale tidak bisa dikunci di sini (selisih tebal sampai 15%); pakai HumanoidDescription jika mengganggu
			BuildMode = Enum.AvatarSettingsBuildMode.CustomBuild,
			CustomBuildHeight = NumberRange.new(1.2), -- badan sekitar 6 studs; 1 = 5,2 studs
			CustomBuildWidth = ONE,
			CustomBuildHead = ONE,
			CustomBuildBodyType = ZERO,
			CustomBuildProportions = ZERO,
		},
	},
}
