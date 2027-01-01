--!strict
-- Isi menu Shop dan Skins di Lobby, dan warna skin senjata dan mobil (dipakai juga di Match). Pembelian: Services/Economy.
-- CONTOH: nama skin dan harga belum final. Id tersimpan di data pemain; jangan diganti atau dihapus setelah rilis.

export type Item = {
	Id: string,
	DisplayName: string,
	Weapon: string, -- nama senjata (Config/Weapons, Melee) atau mobil (Config/Vehicles)
	Color: Color3,
	Price: number, -- coins
}
export type Category = { DisplayName: string, Models: string, Items: { Item } } -- Models = folder modelnya di ReplicatedStorage

local GOLD, CRIMSON = Color3.fromRGB(245, 179, 53), Color3.fromRGB(240, 80, 60)
local ICE, TOXIC = Color3.fromRGB(91, 184, 232), Color3.fromRGB(140, 210, 80)

local function item(weapon: string, skin: string, color: Color3, price: number): Item
	return { Id = weapon .. skin, DisplayName = string.upper(skin), Weapon = weapon, Color = color, Price = price }
end

local Shop: { Category } = {
	{
		DisplayName = "RIFLES",
		Models = "WeaponModels",
		Items = {
			item("Bastion", "Gold", GOLD, 1500),
			item("Rifle", "Crimson", CRIMSON, 900),
			item("Warden", "Ice", ICE, 900),
			item("Wraith", "Toxic", TOXIC, 900),
			item("Bastion", "Ice", ICE, 900),
			item("Rifle", "Gold", GOLD, 1500),
			item("Warden", "Crimson", CRIMSON, 900),
			item("Wraith", "Gold", GOLD, 1500),
		},
	},
	{
		DisplayName = "PISTOLS",
		Models = "WeaponModels",
		Items = {
			item("Viper", "Gold", GOLD, 800),
			item("Talon", "Crimson", CRIMSON, 500),
			item("Raptor", "Ice", ICE, 500),
			item("Cobra", "Toxic", TOXIC, 500),
			item("Viper", "Ice", ICE, 500),
			item("Talon", "Gold", GOLD, 800),
			item("Raptor", "Crimson", CRIMSON, 500),
			item("Cobra", "Gold", GOLD, 800),
		},
	},
	{
		DisplayName = "KNIVES",
		Models = "WeaponModels",
		Items = {
			item("Fang", "Gold", GOLD, 1200),
			item("Fang", "Crimson", CRIMSON, 700),
			item("Fang", "Ice", ICE, 700),
			item("Fang", "Toxic", TOXIC, 700),
		},
	},
	{
		DisplayName = "CARS",
		Models = "VehicleModels", -- hanya ada di Lobby: salinan badan mobil dari ServerStorage.Vehicles di Match, tanpa script dan kursi
		Items = { -- tanpa biru dan merah, supaya tidak tertukar dengan warna tim
			item("Sport", "Gold", GOLD, 2000),
			item("Sport", "Toxic", TOXIC, 1200),
			item("Sedan", "Gold", GOLD, 2000),
			item("Sedan", "Toxic", TOXIC, 1200),
		},
	},
}

return Shop
