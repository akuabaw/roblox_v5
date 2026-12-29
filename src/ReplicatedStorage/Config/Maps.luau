--!strict
-- Map yang bisa dimainkan, urut seperti kartu di layar ban map. Name = model di ServerStorage.Maps, Title = nama yang dilihat pemain.
-- Podium = tempat tim pemenang berjejer setelah match, menghadap ke kamera. DrawPodium = tempat Team B saat draw; Team A tetap di
-- Podium. Keduanya tidak boleh saling terlihat. Titik dunia setelah MapLoader memasang map.

export type Map = { Name: string, Title: string, Podium: CFrame, DrawPodium: CFrame }

local function facing(x: number, y: number, z: number, toX: number, toZ: number): CFrame
	return CFrame.lookAlong(Vector3.new(x, y, z), Vector3.new(toX, 0, toZ))
end

local maps: { Map } = {
	{ Name = "Pantai", Title = "BEACH", Podium = facing(-692, 38.3, 2436, 0, 1), DrawPodium = facing(-676, 37, 2872, 0, 1) },
	{ Name = "PusatKota", Title = "DOWNTOWN", Podium = facing(30, 60, 2711, -1, 0), DrawPodium = facing(110, 72.7, 2364, -1, 0) },
	{ Name = "Bukit", Title = "HILLS", Podium = facing(688, 106, 2368, 0, -1), DrawPodium = facing(532, 126.3, 2298, -1, -1.73) },
}

return maps
