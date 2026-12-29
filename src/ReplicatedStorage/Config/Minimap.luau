--!strict
-- Gambar minimap tiap map: foto tegak lurus dari atas, utara (-Z) di atas.
-- shortcut: gambarnya foto tetap, jadi kalau jalan atau bangunan map berubah gambarnya harus difoto dan diunggah ulang.

return {
	Range = 150, -- studs dari tengah ke tepi minimap
	ImageStuds = 1024, -- lebar kota yang tercakup satu gambar
	-- Center = titik dunia di tengah gambar, setelah MapLoader memindahkan map ke posisi mainnya
	Maps = {
		Pantai = { Image = "rbxassetid://105631859615999", Center = Vector3.new(-502, 0, 2572) },
		PusatKota = { Image = "rbxassetid://96818904008830", Center = Vector3.new(44, 0, 2612) },
		Bukit = { Image = "rbxassetid://120458497230617", Center = Vector3.new(504, 0, 2641) },
	} :: { [string]: { Image: string, Center: Vector3 } },
}
