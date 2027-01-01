# Versus 5

Game PvP 5v5 berbasis ronde di Roblox.

## Aturan utama

1. **`docs/GDD.md` adalah patokan pengerjaan.** Baca bagian yang relevan sebelum mengerjakan fitur. Jika permintaan bertentangan dengan GDD, atau GDD belum mengatur suatu hal, tanyakan dulu. Jika keputusan berubah, perbarui GDD di perubahan yang sama.
2. **Game full bahasa Inggris**, walaupun diskusi dan dokumen proyek berbahasa Indonesia:
   - Semua teks yang dilihat pemain: UI, HUD, tombol, notifikasi, pesan error, nama senjata, mobil, map, tier, dan quest.
   - Semua nama di dalam game: instance, folder, script, variabel, fungsi, RemoteEvent, dan key DataStore.
   - Komentar kode tetap berbahasa Indonesia.
   - Istilah Indonesia di GDD diterjemahkan saat dipakai di game, misalnya map Kota, Pelabuhan, Gurun menjadi `City`, `Harbor`, `Desert`.

## Aturan dari GDD

- Kerjakan sesuai urutan fase. Pindah fase hanya jika gerbangnya lolos. Pakai placeholder (balok) sampai ukuran dan alur terbukti.
- Server satu-satunya penentu damage, skor, dan hadiah.
- Angka balancing disimpan di ModuleScript config (`ReplicatedStorage/Config/`), tidak ditulis langsung di logika.
- Kontrol PC dan mobile sama-sama dirancang sejak awal.
- Script memakai nama attachment tetap: `Muzzle`, `Grip`, `Seat1`, `Seat2`.
- Yang ditiru dari referensi hanya pola gameplay. Nama, logo, UI, model, dan map dibuat sendiri.

## Repo

- `.claude/skills/` berisi skill pihak ketiga. Jika sarannya bertentangan dengan file ini atau GDD, file ini dan GDD yang menang.
- `src/` disusun sesuai lokasi di Roblox Studio, untuk kedua place. Match (Test Ingame) memakai semuanya kecuali script khusus Lobby; Lobby (Test Fire) memakai script yang sama tanpa `MapLoader`, `MapBan`, `Config/Maps`, `Controllers/MapBan`, `Controllers/Cinematic`, `RoundRules`, `ZonePlan`, `Bots`, `BotDriving`, `Nav`, `Fighters`, `MatchRecord`, `RankedResult`, `ReturnToLobby`, `Controllers/LeaveMenu`, `Services/Round`, `Config/Bots`, `Config/MatchRewards`, `Config/Zone`, `Config/Minimap`, `Simulation/Zone`, `Controllers/RoundHud`, `Controllers/Zone`, `Seated`, `Controllers/Prediction`, `Controllers/Vehicle`, `Services/Mark`, `Controllers/Mark`, dan `Config/Mark`. Khusus Lobby: `Services/Spawn`, `Services/FFA`, `Controllers/FFA`, `Config/Modes`, `Config/CoinPacks`, `Config/FFARewards`, `Queue`, `RankedAccept`, `Services/Matchmaking`, `Services/Party`, `Services/Economy`, `Services/Crew`, `Controllers/CrewMenu`, `Controllers/Nametag`, `Controllers/PlayMenu`, `Controllers/QueueHud`, `Controllers/RejoinMenu`, `Controllers/PartyMenu`, `Controllers/LobbyPanels`, `Controllers/ShopMenu`, `Services/MatchHistory`, `Controllers/MatchHistory`, `Controllers/ArenaScreen`, `Controllers/FFAHud` (menggantikan `Controllers/FFA`, yang dimatikan).
- `src_lobby/` berisi versi Lobby dari script yang isinya berbeda dengan Match (`HUD`, `Camera`, `TestWeaponMenu`, `HitDirection`, `Spawner`). Jangan salin versi Match ke Lobby untuk kelimanya; ubah masing-masing.
- Perbedaan di Lobby diatur Attribute Workspace: `WeaponZone` (batas shooting range), `ArenaZone` (batas arena FFA), dan `MapSiap` (hanya dipakai di Lobby). Edit script di Match dulu, lalu salin ke Lobby.
- Data pemain hanya lewat `PlayerData` (`Get`, `Update`) dan data crew hanya lewat `CrewData`; jangan memanggil DataStore langsung dari script lain. `ProfileStore` adalah library pihak ketiga (lisensi di `docs/licenses/`), jangan diedit.
- Satu instance hanya muat 64 attribute dan 1024 byte, nama ikut dihitung; lebih dari itu error di server. Data yang jumlahnya bisa bertambah (skin, quest, item) tidak boleh jadi attribute di Player atau HumanoidRootPart; taruh di folder sendiri seperti `Skins` dan `Progress` di `PlayerData`.
- Admin menu: tampilannya di `ServerStorage/AdminMenu` dan hanya disalin ke admin; izin selalu diperiksa di `Services/Admin`. Sakelar fitur dibaca dari `Switches` dan ditolak di server; batas tanda otomatis sengaja di `Services/Flags`, bukan di Config, supaya tidak terbaca client. Alamat webhook Discord tidak boleh ditulis di repo, script, atau chat.
- `maps/` berisi catatan properti map, bukan file place.
- `ReplicatedStorage.VehicleModels` hanya ada di Lobby: salinan badan mobil dari `ServerStorage.Vehicles` di Match untuk gambar di Shop dan Skins. Perbarui kalau model mobil berubah.
- `assets/arenas/` berisi model arena FFA (Blender, kit FBX, tekstur, script pemasang). Kit diimpor sekali, lalu script yang menyusunnya.
- `assets/ranks/` berisi logo dan efek rank, dibuat `tools/make_rank_logos.ps1`. Urutan tier di lembarnya sama dengan `Config/Ranked`; lembar yang berubah harus diunggah ulang dan id-nya diganti di `Ranked.Logos`.
- `assets/crew/` berisi gambar logo crew. Tambah logo di akhir lewat `tools/make_crew_logos.ps1`; urutannya jangan diubah karena yang tersimpan nomornya.
- Catat setiap perubahan di `CHANGELOG.md`.
