--!strict
-- Paket coins di menu Get Coins. CONTOH: jumlah dan harga belum final.
-- Sebelum dijual: buat Developer Product untuk tiap paket di Creator Hub, lalu server memberi coins lewat
-- MarketplaceService.ProcessReceipt SETELAH tersimpan di DataStore. Tanpa itu Robux pemain terpotong tanpa menerima coins.

export type Pack = { Coins: number, Robux: number }

local Packs: { Pack } = {
	{ Coins = 500, Robux = 49 },
	{ Coins = 1100, Robux = 99 },
	{ Coins = 2400, Robux = 199 },
	{ Coins = 6500, Robux = 499 },
	{ Coins = 14000, Robux = 999 },
	{ Coins = 30000, Robux = 1999 },
}

return Packs
