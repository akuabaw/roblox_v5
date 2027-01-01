# Changelog

## 2027-01-01: Menu SKINS menggantikan LOADOUT, dan skin mobil

- Menu LOADOUT di Lobby (tombol L) diganti menu SKINS: pilih senjata atau mobil di kiri, lihat modelnya dengan skin yang terpasang, lalu pasang salah satu skin yang dimiliki atau kembali ke warna bawaan. Yang belum dimiliki tidak tampil; tombol SHOP membuka menu Shop (`Controllers/LobbyPanels`)
- Skin mobil: kategori CARS di `Config/Shop` berisi 4 skin CONTOH (Sport dan Sedan, Gold 2000 dan Toxic 1200). Merah dan biru sengaja tidak dijual untuk mobil karena itu warna tim. Skin dipasang per jenis mobil. Ikut masuk hadiah daily hari ke-7, yang mengambil skin termurah yang belum dimiliki
- Match: `Services/Round` membaca skin mobil dari `Combat.SkinColor`, menggantikan attribute `CarSkin` yang belum pernah diisi. Pengecatannya pindah ke `Vehicle.Paint`
- `ReplicatedStorage.VehicleModels` (khusus Lobby): salinan badan Sport dan Sedan untuk gambar di menu, tanpa script, kursi, dan collider. Kalau model mobil di Match berubah, salinannya harus diperbarui
- `Interface.View`: model asli di dalam menu; `Interface.Silhouette` sekarang memakainya. Statistik senjata (DMG, RPM, MAG) yang dulu di menu LOADOUT sekarang hanya ada di menu pilih senjata shooting range

## 2027-01-01: Siaran langsung FFA di layar Lobby

- Layar `MatchTV` di Lobby menayangkan arena FFA selama ada pemain di dalamnya (`Controllers/ArenaScreen`, khusus Lobby). Kamera berganti tiap 6 detik antara kamera tetap dan kamera di belakang seorang pemain. Kamera pemain lepas saat ia keluar arena atau respawn. Arena kosong: kembali ke WAITING FOR MATCH
- 6 kamera tetap `CAMERA_FFA_n` di folder `Penanda` arena, 30 studs di atas lantai. Kamera yang sedang tayang menyorot pemain terdekat yang terlihat dan mendekat sendiri. Boleh digeser, ditambah, atau dihapus di Studio; juga ditambahkan ke `InstallContainerYard`
- Arena dan badan pemain disalin ke ViewportFrame di client masing-masing, 30 gambar per detik, hanya selama layarnya terlihat. Server tidak terlibat
- Jejak peluru dan api laras ditiru dengan Part, karena ViewportFrame tidak menggambar cahaya dan partikel. Dibaca dari `ShotCount` dan `ShotAt` yang sudah ada, satu pasang Part per pemain. Lubang dan debu peluru, dan senjata di punggung tidak ikut tampil

## 2027-01-01: Match History

- Profile di Lobby punya tombol MATCH HISTORY: 10 match terakhir Casual dan 10 Ranked di tab terpisah (hasil, map, skor, K/D/A, MVP, perubahan rating, waktu). Match yang diklik membuka papan skor lengkapnya. Riwayat pemain lain di server yang sama juga bisa dilihat (`Controllers/MatchHistory`, `Services/MatchHistory`, khusus Lobby)
- `PlayerData`: field baru `History`. Dicatat server Match di akhir match (`Services/Round`), juga untuk yang keluar lewat pesan yang sama dengan hukumannya. Riwayat yang gagal dibuat tidak menggagalkan hadiah dan rating
- Match Ranked yang dibatalkan admin bertanda CANCELLED. Selama penempatan, perubahan rating tidak disimpan di riwayat dan tertulis PLACEMENT
- Match sebelum fitur ini tidak ada di riwayat. Casual yang tidak dihitung (semua lawan keluar di awal) juga tidak dicatat

## 2027-01-01: Perbaikan garis rekan setim dan kartu perkenalan

- Garis tepi rekan setim hilang mulai ronde 2: Highlight ditaruh langsung di PlayerGui, yang dikosongkan Roblox tiap pemain respawn. Sekarang di ScreenGui dengan `ResetOnSpawn = false`. Highlight pemain di Lobby (`Controllers/Nametag`) diperbaiki dengan cara yang sama
- `Controllers/Cinematic`: kartu nama di perkenalan tim berurutan sesuai letak badan di layar, bukan sesuai nomor Id. Podium tidak berubah

## 2026-12-31: Garis tepi rekan setim di Match

- `Controllers/RoundHud`: badan rekan setim yang hidup, pemain maupun bot, diberi garis tepi sesuai warna tim (`Vehicles.TeamPaint`: Team A biru, Team B merah) dan terlihat menembus tembok. Lawan tidak pernah diberi garis. Tidak tampil pada rekan yang sedang ditonton, saat cinematic, dan setelah match selesai

## 2026-12-31: Highlight pemain dan Add Friend di Lobby

- `Controllers/Nametag`: pemain yang ditunjuk kursor menyala kuning. Yang diklik menyala lebih terang 0,25 detik, lalu profilnya terbuka; nyalanya bertahan sampai profil ditutup. Tidak menyala di arena FFA dan shooting range
- `Controllers/LobbyPanels`: tombol ADD FRIEND di profil pemain lain membuka jendela permintaan teman milik Roblox. Yang sudah berteman bertulisan FRIENDS. Tombol INVITE TO CREW bergeser ke sebelahnya

## 2026-12-31: Perbaikan "Attribute total payload exceeds 1024 bytes"

- Penyebab: tiap skin yang dimiliki menambah attribute di Player, padahal satu instance hanya muat 1024 byte (nama ikut dihitung). Hanya terjadi pada pemain dengan banyak skin
- `PlayerData`: skin pindah ke folder `Skins.<senjata>` di bawah Player, quest dan daily ke folder `Progress`. `Combat.SkinColor` membaca warna skin untuk `Combat` dan `Controllers/Holster`; `ShopMenu` dan `LobbyPanels` membaca folder itu. Data yang tersimpan tidak berubah

## 2026-12-31: Suara mesin mobil

- `Idlee`, `Sport`, dan `Sedan` dari `assets/sounds` diunggah ke grup dan dipasang di `Controllers/Sound`: idle saat mobil diam, suara jenisnya saat jalan, nada mengikuti kecepatan. Menyala di semua mobil, juga yang kosong, sampai hancur. Volume, jarak, dan nada di `Config/Sounds` (`Engine`)

## 2026-12-31: Admin menu tahap 2

- Halaman GAME: sakelar Ranked (Default, Open, Off) dan Casual, FFA, Shop, Crews (On, Off) tanpa publish, disimpan di DataStore dan dibaca semua server tiap 30 detik (`Switches`). Ditolak di server oleh `Queue`, `Services/Matchmaking`, `Services/Economy`, dan `Services/Crew`; alasannya tampil di menu Play, Shop, dan Crew
- Halaman GAME: pengumuman ke semua server (`Controllers/Announcement`)
- Halaman FLAGS: tanda otomatis untuk headshot, kecepatan, dan percobaan perintah admin (`Services/Flags`, MemoryStore `AdminFlags`, terhapus sendiri setelah 30 hari). `Combat.OnHit` ditambahkan untuk menghitungnya. Batas angkanya sengaja di script server, bukan di Config
- Kartu pemain: MODERATE (ganti nama crew dengan yang netral, sembunyikan dari leaderboard) dan MATCHES (10 match Ranked terakhir, batalkan hasilnya)
- `PlayerData`: `Ranked.Recent` dan `BoardHidden`; `AddRanked` dan `SendRankedLoss` sekarang menerima catatan match
- Keamanan: jabatan seorang pemain hanya diperiksa satu per satu, jadi perintah beruntun tidak bisa menghabiskan jatah pemeriksaan grup; percobaan tanpa izin hanya masuk log dan Discord sekali per 30 hari; admin yang mulai bermain otomatis berhenti menonton
- `tests/ranked.luau`: pemeriksaan pembatalan match
- **Terbitkan Test Fire dan Test Ingame bersamaan**. Allow HTTP Requests harus menyala di kedua place

## 2026-12-31: Admin menu tahap 1

- Admin menu di Lobby dan Match (tombol `;`, atau tombol ADMIN di layar sentuh): cari pemain dan lihat datanya, kick, ban, unban, coins, spectate, dan log. Jabatan dari role grup; izin dan limitnya di `Config/Admin`
- `AdminData`: pemeriksaan jabatan, limit per admin, log per hari, salinan log ke Discord, dan mencari pemain di semua server. `Services/Admin`: semua tindakan, diperiksa ulang di server. `ServerStorage/AdminMenu`: tampilannya, hanya disalin ke admin
- Match: admin yang menonton tidak punya tim dan tidak dihitung sebagai peserta (`Services/Round`, `MapBan`, `Controllers/MapBan`, `TestWeaponMenu`)
- `PlayerData.Send` mengembalikan apakah pesannya tersimpan
- Yang harus disiapkan pemilik grup: secret `AdminLogWebhook` (domain `discord.com`) di Creator Hub dan Allow HTTP Requests
- **Terbitkan Test Fire dan Test Ingame bersamaan**

## 2026-12-31: Leaderboard

- Papan LEADERBOARD di Lobby: win di kiri dan kill di kanan (Casual dan Ranked bergantian), Rank dengan logonya di tengah. Papan TOP PLAYERS: Level dan Rank bergantian. Isinya 8 teratas dari semua server (`Services/Leaderboard`, dipasang di kedua place; Match hanya menulis)
- Menu Crew: tombol LEADERBOARD berisi 50 crew teratas dengan level, rata-rata K/D anggota, dan posisi crew sendiri. Daftar crew untuk pemain tanpa crew juga menampilkan nomor urut dan rata-rata K/D
- `RankLogo` sekarang bisa dipakai server
- `tests/crew.luau`: pemeriksaan posisi crew dan rata-rata K/D

## 2026-12-31: Mode Ranked

- **Terbitkan Test Fire dan Test Ingame bersamaan**: nama catatan match di MemoryStore berganti (`MatchRoster`), jadi versi lama dan baru tidak bisa saling membaca
- `Config/Ranked`: semua angka dan hitungan poin (tier, kekuatan lawan, partisipasi, party beda divisi, penempatan, hukuman keluar, season). `Ranked.Season.Start` masih 0; isi dengan tanggal rilis supaya season pertama berjalan
- Lobby: Ranked terbuka dari 20 pemain online dan tertutup di bawah 15 (`Services/Online`, dipasang di kedua place), level 20, antrean sendiri dengan jarak divisi yang melebar (`Queue`), layar ACCEPT 10 detik (`RankedAccept`), dan penolakan party berjarak 6 divisi atau lebih. Match yang batal mengembalikan pemain ke antrean depan
- Match: Ranked tanpa bot dan tanpa pengganti. Kalau dalam 60 detik belum lengkap, match batal tanpa mengubah rating. Rating dihitung `RankedResult` dari susunan yang dicatat Lobby, termasuk untuk yang keluar (tambahan -20 dan cooldown 10 menit, 1 jam, 24 jam)
- `PlayerData`: rating, season, penempatan, statistik Ranked (terpisah dari Casual), dan hukuman keluar
- Logo rank dengan efek bergerak (`RankLogo`): kartu pemain, profil, party, undangan, crew, layar ACCEPT, papan skor, perkenalan tim, podium, dan hasil match dengan perubahan rating. Pemain tanpa rank melihat logo abu-abu
- `assets/ranks/effects.png`: potongan gambar untuk efeknya. Lembar logo (`logos.png`, `logos1.png` sampai `logos3.png`) dan efeknya sudah diunggah ke grup; id-nya di `Ranked.Logos`
- Papan skor (Tab) tidak lagi membuat HUD berhenti saat tes beberapa pemain di Studio
- `tests/ranked.luau`: pemeriksaan tier, poin, season, hukuman keluar, hasil match, dan susunan tim

## 2026-12-31: Aturan Ranked ditambah dan logo divisi

- GDD: Ranked terbuka saat total pemain online di semua server mencapai 20 dan tertutup lagi di bawah 15 (menggantikan "setelah pemain cukup ramai"). Belum dibuat di game
- GDD: hitungan hukuman keluar Ranked kembali ke awal tiap minggu; season pertama mulai saat rilis
- Logo rank per divisi: angka 1-3 di pelat bawah, divisi 3 penuh, divisi 2 dan 1 kehilangan sebagian (`Iron1.png` sampai `Phantom3.png`, lembar `logos1.png` sampai `logos3.png`, contoh `preview_divisions.png`)

## 2026-12-31: Logo rank

- 8 logo rank di `assets/ranks/` (satu PNG 512 piksel per rank, `logos.png` berisi semuanya, `preview.png` untuk dilihat), digambar `tools/rank_logos.html` lewat `tools/make_rank_logos.ps1`
- Contoh efek semua rank di `assets/ranks/effects_preview.html`: Iron sampai Gold kilau tipis yang sama, lalu makin megah dari Platinum sampai Overlord
- Belum diunggah ke Roblox dan belum dipakai di game

## 2026-12-30: Aturan Ranked dicatat di GDD

- Tier: Iron, Bronze, Silver, Gold, Platinum, Diamond, Phantom, Overlord; tiap tier 3 divisi selebar 100 rating, kecuali Overlord; pemain baru mulai dari Bronze 1
- Syarat level 20, poin per tier (menggantikan ELO) ditambah kekuatan lawan dan partisipasi, penalti party berjarak lebih dari 3 divisi (menggantikan batas selisih 300), penempatan, hukuman keluar, dan season
- Disepakati sementara, belum dibuat di game

## 2026-12-30: Suara peluru kena badan untuk penembak

- `Controllers/Sound`: peluru yang kena badan memutar `BulletHit` di client penembak saja; pisau tetap `HitConfirm`. File `assets/sounds/BulletHit.wav` (hening di awal dan akhir dipotong)
- Suara `BodyHit` di badan korban, yang terdengar orang sekitar, tidak berubah
- Suara mati bawaan Roblox (`Died`, `uuhhh.mp3`) dimatikan untuk semua karakter

## 2026-12-30: Suara saat pemain mati

- Pemain yang mati tertembak mendengar suara `Death`; hanya dia yang mendengar, dan hanya untuk tembakan (bukan pisau, zona, ledakan, atau reset). `Simulation/Combat` di server menaikkan attribute `ShotDeaths` milik korban, `Controllers/Sound` memutarnya. File `assets/sounds/Death.wav` (dari `kill effect.mp3`, hening di awal dipotong)
- Suara kill untuk penembak tidak berubah

## 2026-12-30: Suara Wraith, Raptor, dan Warden diganti lagi

- Wraith memakai soundpack pertama nomor 15 (`Wraith3.wav`), Raptor nomor 24, Warden soundpack rifle nomor 16
- Wraith tidak lagi teredam; gema khususnya diganti `ShotEcho`

## 2026-12-30: Suara tembakan baru untuk tujuh senjata

- Dari soundpack pertama: Raptor 47, Viper 40, Talon 11, Cobra 13. Dari soundpack rifle: Rifle 12, Bastion 19 (jeda 23 ms di awal dipotong), Warden 13. Wraith tidak berubah
- `Config/Sounds`: satu suara per senjata, pitch 1, volume disamakan dengan suara lama. Gema khusus Warden dan Bastion diganti `ShotEcho` karena dibuat dari letusan lama
- `AKSound` dimatikan (Enabled = false) di kedua place karena menimpa suara Rifle
- Ketujuh suara diunggah ke grup. Lisensi soundpack belum dipastikan

## 2026-12-30: Logo crew, daftar crew, dan permintaan masuk

- Membuat crew sekarang memilih 1 dari 12 logo (`assets/crew/logos.png`, digambar `tools/make_crew_logos.ps1`). Logonya tampil di menu crew dan daftar crew
- Menu Crew untuk pemain tanpa crew berisi daftar crew dan tombol CREATE CREW. Daftarnya dari OrderedDataStore baru `CrewRank` (id crew dan poinnya)
- Crew punya pilihan Open atau Request, diubah Leader atau Officer. Open langsung masuk; Request mengirim permintaan yang tersimpan di data crew sampai Leader atau Officer menekan ACCEPT atau DECLINE
- `PlayerData`: `Peek`, `Send`, dan `Messages`. Pemain yang diterima atau dikeluarkan saat offline atau di server lain mendapat hasilnya lewat pesan ProfileStore
- Aturan berubah: pemain yang dikeluarkan sekarang juga terkena jeda 24 jam, dihitung dari saat dikeluarkan
- `Controllers/LobbyPanels`: tombol INVITE TO CREW di profil pemain lain yang belum punya crew, hanya untuk Leader dan Officer
- `tests/crew.luau` ditambah kasus logo, daftar, permintaan, Open, dan pesan. Lolos di Studio
- Lolos tes dengan 2 pemain: meminta dan diterima, dikeluarkan, diundang dari profil, crew Open, Member biasa ditolak server, dan diterima saat offline lalu masuk lagi. HP, server online, dan filter teks belum dites

## 2026-12-30: Nametag, tag crew di kill feed, dan profil pemain lain

- `Nametag` (baru, kedua place): nama di atas kepala dengan tag crew berwarna crew-nya. Di Lobby tampil di atas pemain lain dalam 60 studs dan tidak menembus tembok (`Controllers/Nametag`, baru); di Match menggantikan label rekan setim di `Controllers/RoundHud`. Lawan di Match dan di arena FFA tidak diberi nama
- Kill feed Match dan FFA menampilkan `[TAG]` di depan nama. `Fighters` ditambah `Player`
- Lobby: klik atau ketuk badan pemain lain di luar shooting range dan arena membuka profilnya. Menu Profile menampilkan crew, atau NONE
- `CrewData`: attribute pemain `CrewTag`, `CrewName`, `CrewColor`; pencocokan crew saat masuk (`Verify`) pindah dari `Services/Crew` ke sini, jadi berjalan di Match juga
- Lolos tes di Studio dengan 2 pemain di Lobby, termasuk undangan crew sampai masuk. Di Match dites dengan satu pemain dan bot. HP dan server online belum

## 2026-12-30: Tag crew

- Pembuat crew menentukan tag: 3-4 huruf atau angka, unik, dan lewat filter teks seperti nama. Tag tampil di lambang crew, menggantikan singkatan nama
- `Config/Crew` dan `CrewData` (kedua place): `Tag` disimpan di data crew, dan dipesan di `CrewNames` dengan key `#TAG`. Tag dilepas saat crew-nya dihapus
- Lobby: `Services/Crew` dan `Controllers/CrewMenu`, kolom TAG di formulir
- `tests/crew.luau` ditambah kasus tag. Lolos di Studio, termasuk membuat crew lewat menu. Filter teks tidak berjalan di Studio, jadi belum dites

## 2026-12-30: Crew dan databasenya

- `CrewData` (baru, kedua place): data crew di DataStore `Crews` dan `CrewNames` (nama unik), terpisah dari data pemain. Isinya membuat, masuk, keluar, mengeluarkan, jabatan, poin, ringkasan anggota, dan status online (MemoryStore, tiap menit). Tes di Studio memakai penyimpanan terpisah
- `PlayerData`: key baru `Crew` (id crew, waktu keluar, coins yang belum pasti)
- Lobby: `Services/Crew` dan `Controllers/CrewMenu` (baru) menggantikan contoh tampilan di `LobbyPanels`. Daftar anggota, profil anggota, undang, naik atau turun jabatan, keluarkan, dan keluar
- `Controllers/PartyMenu`: pop up undangan dipakai party dan crew; kalau datang bersamaan, tampil bergantian
- Match: `Services/Round` memberi poin crew (kill pemain asli 1, win yang dihitung 10), dikirim sekali setelah match atau saat pemain keluar
- `tests/crew.luau` (baru). Lolos di Studio, termasuk crew berisi 9 anggota, win di match, dan keluar di tengah match. Undangan antara dua pemain asli, server online, dan HP belum dites

## 2026-12-30: Bot berpenampilan dan bernama seperti pemain

- `Bots` dan `Config/Bots`: tiap bot mendapat wajah, rambut atau topi, baju, celana, warna kulit, dan kadang aksesori secara acak dari 94 item katalog buatan Roblox. Badan dan hitbox tetap sama dengan pemain
- Nama tanpa tanda [BOT], disusun acak dari potongan kata (FrostWolf27, itz_Luna, mia_204). Penampilan dan nama tetap selama satu match
- Kalau item gagal dimuat, bot memakai badan yang sama tanpa item
- `Controllers/RoundHud`: papan skor Tab menggambar kepala bot; sebelumnya kotak fotonya kosong
- Lolos tes di Studio: 94 item termuat, 9 bot berbeda, sama di ronde 2. Belum diukur di HP

## 2026-12-30: Nametag bawaan Roblox di podium

- Tim yang kalah menonton podium tanpa badan, dan nama bawaan pemain pemenang muncul lagi di atas kepalanya. Dugaan: `StarterPlayer.NameDisplayDistance` = 0 hanya berlaku lewat badan penonton
- `Simulation/Combat` (kedua place): nama dan bar HP bawaan dimatikan di badan setiap pemain dan bot saat muncul. Baris yang sama di `Bots` dihapus
- Dicek di Studio: pengaturannya terpasang di pemain dan semua bot. Tampilannya belum dites dengan dua pemain

## 2026-12-30: Mark, penanda untuk rekan setim (Z)

- Khusus Match: `Services/Mark`, `Controllers/Mark`, `Config/Mark` (baru). Z atau tombol MARK menandai titik di crosshair; rekan setim melihatnya di dunia (nama dan jarak) dan di minimap
- Merah kalau yang ditandai musuh; titiknya tidak mengikuti musuh. Satu penanda per pemain, 8 detik, jeda 1 detik
- Server hanya mengirim ke tim yang sama, dan menolak titik yang tidak wajar, terlalu jauh, terlalu sering, atau dari pemain mati
- `Simulation/Combat` (kedua place): hasil `Trace` ditambah `AimTarget`. Perhitungan peluru tidak berubah
- `Controllers/Zone` menggambar titik penanda; `Controllers/RoundHud` menambah petunjuk tombol Z
- Lolos tes di Studio dengan satu pemain. Belum dites dengan dua pemain asli dan di HP

## 2026-12-30: Tombol tidak tersangkut saat membuka menu

- Sebelumnya, membuka menu sambil menahan tembak membuat server terus menembak sampai magazen habis, dan Shift bisa tetap dianggap ditekan setelah menu ditutup
- `Simulation/Combat` dan `Simulation/Vehicle` (kedua place): selama menu terbuka, cinematic, atau kursor bebas, tombol main diabaikan di client dan server lewat `MenuAction` dan `CursorAction`
- Semua menu di Match dan Lobby cukup memasang attribute `MenuOpen`; tidak ada lagi yang mematikan `GameplayContext`
- Lolos tes di Studio: menu LEAVE di Match, menu senjata dan Alt di Lobby, klik STAY tidak menembak, F diabaikan saat menu terbuka. Belum dites di HP

## 2026-12-30: Pemain diam selama cinematic, dan error Energy

- `Simulation/Combat` (kedua place): tombol pemain diabaikan di client dan server selama loading, perkenalan tim, dan podium. Sebelumnya server tidak tahu W dilepas, jadi pemain lari di tempat
- `Simulation/Combat` (`Energy`): error "attempt to index nil with 'X'" di Output saat badan baru muncul sudah diperbaiki
- Lolos tes di Studio: W dan Shift ditahan sampai podium draw dan menang (podiumnya ditiru, bukan dari match penuh), dan W ditahan atau dilepas saat perkenalan. Belum dites di HP

## 2026-12-30: Badan roboh saat mati, dan warning Chassis hilang

- `Simulation/Combat` (`showRagdoll`, kedua place): badan pemain yang mati sekarang roboh di layar. Sebelumnya hanya roboh di server, sedangkan di layar berdiri kaku
- `Simulation/Vehicle` (`predictNearby`, kedua place): warning "Chassis is not predicted" tidak muncul lagi. Warning itu tidak merusak mobil
- Lolos tes di Studio: mati saat diam, berjalan, dan menyetir; mati dan muncul lagi 3 kali di Lobby; naik, menyetir, dan turun dari mobil. Belum dites online atau dengan dua pemain asli

## 2026-12-30: Mobil tidak berputar sekejap saat bot naik

- Penyebab (klip 13:31): `Turn` milik bot masih menyala 1-2 frame di layar pemain setelah bot duduk, jadi mobil ikut berputar 24-32 derajat ke arah hadap bot, lalu dikoreksi server 0,15 detik kemudian
- `Simulation/Vehicle` (`releaseRiders`, kedua place): client mematikan `Turn` dan `Glide` orang yang duduk sebelum tiap langkah fisika
- Lolos tes di Studio dengan ping 110 ms: bot naik lebih dari 300 kali di mobil utuh dan ban pecah, sebagai penumpang dan sopir, dan 4 ronde bot naik sendiri. Dari 113 kali yang dicatat per frame, sekali mobil bergeser 0,3 stud selama satu frame
- Belum dites: server online

## 2026-12-30: Tanda progres fase 95%

- `docs/GDD.md`: Fase 1 sampai 6 ditandai 95% (keputusan pemilik). Fase 0 tetap selesai, Fase 7 tidak diubah

## 2026-12-30: Mobil beku di layar sopir, dan badan tertinggal saat naik

- Mobil beku setelah bot naik (klip 02:32): perbaikan getar pukul 02:13 membuat badan bot tidak ditebak client, dan begitu bot duduk seluruh mobil ikut tidak ditebak. Sudah diganti di Studio pukul 02:48; di sini ditiru ulang dan diuji
- Bug kedua, jarang: kalau koreksi server tiba tepat setelah pemain duduk, Roblox mematikan `SeatWeld` di layar pemain itu saja, jadi badannya tertinggal di jalan. `Simulation/Vehicle` (`reattachRiders`) memasangnya lagi dalam 0,25 detik
- `Simulation/Vehicle` (`readDriver`): tidak error lagi kalau karakter sopir dihapus saat ganti ronde
- `tests/vehicle_seat.luau`: pemeriksaan sambungan kursi
- Lolos tes di Studio: 89 kali naik dengan ping 110 ms yang naik-turun (6 kali putus sendiri, semuanya pulih dalam 0,2 detik), dua client satu mobil, jadi penumpang bot, turun saat melaju, ban pecah, dan mobil terbalik
- Belum dites: server online lewat internet, dan tabrakan keras berdampingan

Disalin dari Studio ke repo:

- Mobil dan kamera: getaran, suspensi, dan belokan baru (`Simulation/Vehicle`, `Config/Vehicles`, `Controllers/Vehicle`, `Controllers/Camera`, `Controllers/Prediction` baru). `Simulation/Vehicle` dan `Config/Vehicles` juga disalin ke Test Fire
- Kill feed: `FeedMotion` (baru), `Controllers/RoundHud`, dan `Controllers/FFAHud`; papan skor FFA menempel ke tepi atas
- Heal dan vest dengan tangan kosong: `Controllers/ItemUse` (baru), `Simulation/Combat`, dan `Bots`
- `Simulation/Client` dan `Simulation/Server`: pemicu satu baris yang selama ini belum ada di repo

## 2026-12-30: Ban map satu pemain satu suara, dan podium saat draw

- Ban map: suara semua pemain digabung, bukan per tim. Map dengan suara ban paling sedikit dimainkan; seri diundi. Kartu menampilkan jumlah suara dan nama pemilih dari kedua tim
- Podium saat draw: tiap pemain melihat timnya sendiri. Team B punya tempat sendiri di tiap map (`DrawPodium` di `Config/Maps`), jadi kedua tim tidak bertumpuk dan tidak saling terlihat
- Sorotan mouse di kartu map hilang setelah pemilihan selesai

## 2026-12-30: Ban map, perkenalan tim, dan podium pemenang

- Ban map (`MapBan`, `Controllers/MapBan`): semua pemain memilih bersamaan lewat klik, ketukan, atau tombol 1/2/3; suara dihitung server. Map yang tersisa dipasang `MapLoader` (menggantikan `Services/PilihMap`)
- Perkenalan sekali di awal match, dan podium pemenang setelah match dengan nama, K / D / A, dan damage (`Services/Round`, `Controllers/Cinematic`). Letak podium tiap map ada di `Config/Maps`, durasinya di `Config/Rules`
- `MatchRecord` menyimpan map, jadi server yang dibuka lagi tidak mengulang ban
- `Simulation`: badan pemain sendiri yang di-anchor tetap memutar pose di client-nya. Disalin ke Lobby bersama `Config/Rules`
- Layar hadiah: tulisan pembuka VICTORY / DEFEAT dipindah ke podium, dan daftar tim yang kalah tetap terisi
- Di HP: hitung mundur layar hasil tidak lagi menimpa baris level, dan tombol LEAVE disembunyikan selama cinematic
- Untuk tes di Studio: attribute Workspace `MapAktif` = `Pantai`, `PusatKota`, atau `Bukit` melewati ban; `Acak` memakai ban
- Belum dites: suara dari beberapa pemain asli dan HP asli (layar HP hanya lewat simulator Studio)

## 2026-12-30: Simpan data lolos tes dengan DataStore asli

- Tes di Studio (`PlayerData_Studio`), tanpa perubahan kode: simpan di Lobby, buka di Match, dan kembali; data dibuka di dua server; lose untuk pemain yang sudah keluar
- Belum dites: teleport antar place yang sudah di-publish

## 2026-12-30: Quest main 3 match hanya untuk Casual

- `Services/FFA`: match FFA tidak lagi menambah progres quest main match. Kill dan menang (3 besar) di FFA tetap dihitung
- `Config/Rewards`: teks quest menjadi "Play 3 Casual matches"

## 2026-12-30: Kill bot dihitung untuk quest, dan klaim quest otomatis

- `Services/Round`: kill bot menambah progres quest 10 kill dan 20 kill dari mobil. Statistik Casual tetap hanya pemain asli
- `PlayerData`: quest yang selesai tetapi belum diklaim memberi koinnya otomatis saat reset, atau saat pemain main lagi
- GDD: skin daily hari ke-7 dicatat sementara, diatur ulang setelah skin asli ada

## 2026-12-30: Data pemain tersimpan dan tersambung di Lobby dan Match

- `ProfileStore` (library resmi, lisensi di `docs/licenses/ProfileStore.txt`) dan `PlayerData` di kedua place: XP, koin, statistik Casual, kill per senjata, pilihan senjata, skin, quest, dan daily
- `Earnings`: XP dan koin dihitung dan disimpan di server; layar hasil di Match dan FFA hanya menampilkan angka dari server. Pindahan rumus level ke `Config/Rewards`
- Match (`Services/Round`, `MatchRecord`): kill, death, win, dan lose Casual tersimpan. Bot tidak dihitung, match yang tidak dihitung tetap memberi XP dan koin, dan pemain yang tidak kembali dicatat lose
- Lobby (`Services/Economy`, `Services/FFA`): klaim daily dan quest, beli dan pasang skin senjata, dan hadiah FFA. Shop memakai dua kali tekan untuk membeli
- Skin senjata tampil di senjata yang dipegang dan yang di punggung (`Combat`, `Holster`), terlihat oleh semua pemain
- Pilihan senjata terakhir dipakai lagi saat masuk; menu senjata di Match menyorot senjata yang benar-benar dipegang (dulu selalu menyorot bawaan)
- Teks LEAVE dan ABANDON memberi tahu bahwa match dicatat lose
- Repo: `FFAHud` dan `HUD` Lobby disamakan dengan versi `Reticle` di Test Fire
- `tests/player_data.luau`: pemeriksaan level, daily, quest, dan perubahan sebelum data dimuat

## 2026-12-29: Assist, damage, dan pemberitahuan lawan keluar

- Papan Tab: kolom ASSISTS dan DAMAGE, dihitung server (`Services/Round`, `Combat.OnDamage`, `Rules.Assist`). Tidak masuk database
- "ALL ENEMIES LEFT" muncul saat semua lawan asli keluar sebelum 4 ronde selesai (attribute `Unscored`, `Rules.Score.ScoredAfter`); papan Tab menampilkan NOT SCORED. Hilang kalau ada lawan yang kembali
- Daftar pemain bawaan Roblox dimatikan di Match, dan `leaderstats` di Match dihapus. Di layar sentuh, papan lengkap dibuka dengan mengetuk papan skor
- Repo: `RoundHud`, `HUD`, `Reticle`, `BulletFlyby`, dan `BulletImpact` disamakan dengan versi terbaru di Test Ingame

## 2026-12-29: Casual tidak lagi mulai tanpa lawan pemain asli

- `Queue` (Test Fire): setelah 2 menit, match hanya mulai kalau kedua tim punya pemain asli. Satu orang atau satu party terus menunggu kelompok lain
- Match yang sudah berjalan tetap lanjut melawan bot kalau semua lawan keluar

## 2026-12-29: Rencana data pemain dan leaderboard

- GDD: daftar data yang disimpan, leaderboard Level, Kill, Win, Rank, dan kill bot tidak masuk statistik tetapi tetap memberi XP dan koin. Win dihitung kalau tim lawan punya minimal 1 pemain asli. Kurva level tetap. Belum ada kode
- GDD: aturan crew, level crew, dan urutan daftar anggota; level, K/D, dan profil anggota bisa dilihat saat offline. Belum ada kode
- GDD: match yang ditinggal semua lawan sebelum 4 ronde selesai tidak dihitung win/lose, tetapi tetap memberi XP dan koin. Belum ada kode
- GDD: pemain yang keluar dari Casual dan tidak kembali dicatat lose; draw bukan win maupun lose. Belum ada kode
- GDD: aturan assist (40 damage dalam 10 detik); yang disimpan K/D dulu, assist belum. Belum ada kode

## 2026-12-29: Papan spawn bawaan Studio dihapus dari Match

- `Workspace.SpawnLocation` di Test Ingame dihapus; dulu ikut dipindah ke tiap map dan terlihat di jalan. Pemain muncul lewat `Spawner`
- `Services/PilihMap`: kode yang memindahkan papan itu dihapus

## 2026-12-29: Pemain tidak lagi meluncur di badan mobil kosong

- `Simulation/Vehicle`: badan mobil licin hanya saat disetir. Mobil kosong kembali ke permukaan aslinya, jadi pemain yang berjalan ke mobil tidak terlempar (laju sampai 38, padahal lari maksimal 24)

## 2026-12-29: Turun mobil di sisi kursi, dan tidak lagi amblas ke badan mobil

- `Simulation/Vehicle`: turun di sisi kursinya, lalu sisi satunya, lalu atap. Sebelumnya kotak pembatas jalan yang miring dianggap penghalang, jadi pemain selalu muncul di atap
- Mobil langsung padat saat sopir turun, dan orang di atap tidak lagi dihitung sebagai orang di dalam mobil
- Orang yang berdiri di samping mobil tidak menghalangi tempat turun

## 2026-12-29: Mobil yang disetir menembus pemain, dan gesekan antar mobil lebih halus

- `Simulation/Vehicle`: collision group untuk mobil, roda, pemain, dan orang di kursi. Mobil padat lagi setelah berhenti tanpa sopir dan tidak ada orang di dalam badannya
- Roda tidak lagi menabrak mobil lain (roda menonjol dari badan dan saling menggigit), dan badan mobil tanpa gesekan
- Mobil dalam 100 studs ikut diprediksi selama pemain di mobil. Server menyalin input sopir ke attribute `Input` di Chassis
- `Controllers/Smooth` menghaluskan semua mobil yang diprediksi, bukan hanya mobil sendiri
- Tes di Studio dengan latency tiruan 80 ms: mobil berdampingan tanpa sentakan; saat bergesekan 3-12 dari 300 frame

## 2026-12-29: Ban lebih mudah pecah, dan repo disamakan dengan Studio

- HP ban 60 menjadi 25. Damage senjata turun saat disamakan dengan Lobby, jadi ban butuh 5-8 peluru; sekarang kembali 2-4 peluru. Ban mobil tim sendiri tetap kebal
- Disalin dari Test Ingame: HUD 5v5 baru (`HUD`, `RoundHud` dan `Rewards`, `Zone`, `LeaveMenu`, `TestWeaponMenu`), kill feed dan statistik di `Services/Round`, `Config/MatchRewards`, `Holster`, `ButtonSound`, `HitDirection`, `Camera`, `Interface`
- Disalin dari Test Fire: `FFAHud` dan `Rewards`, `Config/FFARewards`, `LobbyPanels`, `PartyMenu`, `PlayMenu`, serta `Camera`, `TestWeaponMenu`, dan `HitDirection` versi Lobby
- Hasil match tampil 15 detik (dulu 10)

## 2026-12-29: Bot menyetir mobil, mencari musuh, dan tidak lagi tersangkut

- Script baru `ServerScriptService/BotDriving`: memilih kursi, naik, menyetir, memutari halangan, mundur kalau macet, dan turun. Bot memakai tombol naik dan simulasi mobil yang sama dengan pemain
- `Simulation/Vehicle` membaca attribute `Drive` di karakter bot sebagai setir dan gas (disalin juga ke Lobby)
- `Nav`: sambungan dan jalan pintas sekarang mengikuti tanah. Sebelumnya rute bisa naik langsung ke teras yang tidak bisa dipanjat; itu penyebab bot tersangkut di PusatKota. Tambah rute khusus mobil, dan rute yang memutari mobil parkir
- `Bots`: mendatangi suara tembakan, mencari di sekitar musuh terdekat, maju kalau tembakannya tidak kena, dan mencari rute lain setelah tersangkut
- Angka baru di `Config/Bots`. Membuat peta rute sekarang sekitar 2 detik di awal server (dulu 0,6)
- Tes di Studio: sebelum perubahan 13 kali tersangkut dalam satu ronde di PusatKota; sesudahnya 0 di dua ronde terakhir

## 2026-12-29: Model Carbine dihapus

- `Carbine_A` dan `Carbine_B` dihapus dari `ReplicatedStorage.WeaponModels` di Match karena tidak dipakai script mana pun

## 2026-12-29: Angka senjata sama di Lobby dan Match

- `Config/Weapons` milik Lobby disalin ke Match: damage badan menjadi 8-14 (sebelumnya 16-45). Laju tembak, magazine, dan recoil Rifle, Wraith, dan Warden ikut berubah. Versi terpisah di `src_lobby/` dihapus
- Damage ke mobil dan ban memakai angka yang sama, jadi mobil sekarang lebih tahan. HP mobil tidak diubah

## 2026-12-29: Mobil tidak lagi muncul di pembatas beton

- PusatKota: `CAR_B2` menindih pembatas beton dan `SPAWN_B5` ada di belakangnya; keduanya dipindah ke jalan di depan pembatas, (92, 48,5, -1467) dan (88, 47,9, -1452)
- Bukit: `CAR_B2` menindih pembatas beton; dipindah ke (5643, 68,5, 3074)
- Dicek: ke-6 titik mobil dan 10 titik pemain di Pantai, PusatKota, dan Bukit terhadap penghalang; hanya tiga titik itu yang bermasalah. Di PusatKota dan Bukit semua mobil muncul rata

## 2026-12-29: Angka senjata FFA dipisah dari Match

- `Config/Weapons` di Lobby sengaja berbeda untuk FFA (damage badan 8-14, di Match 16-45). Versi Lobby disimpan di `src_lobby/`; Match tidak diubah

## 2026-12-29: Pemain yang rejoin tidak lagi muncul di atas bot

- `Services/Round`: bot yang diganti dibuang dulu, baru pemain dicarikan titik spawn. Sebelumnya kelima titik masih terisi, jadi pemain ditaruh di atas bot
- Lolos tes di Studio: masuk saat persiapan langsung menggantikan bot dan berdiri 14 studs dari rekan terdekat; masuk saat tempur menonton rekan, lalu main di ronde berikutnya. Tim tetap 5 lawan 5
- GDD: FFA selesai di 50 kill dan hasilnya tampil 15 detik, sesuai `Config/Rules` di Lobby

## 2026-12-29: Keluar dari match, rejoin, dan abandon

- Match: tombol LEAVE (P) dengan konfirmasi (`Controllers/LeaveMenu`, `ReturnToLobby`). Setelah match selesai semua pemain dipindah bersama ke Lobby
- Lobby: pemain yang keluar atau terputus dari match yang masih berjalan mendapat pilihan REJOIN MATCH atau ABANDON MATCH (`Controllers/RejoinMenu`, `Services/Matchmaking`). Selama belum memilih, ia dan party-nya tidak bisa antre
- `MatchRecord`: match yang sedang berjalan dan skornya dicatat di MemoryStore. Kalau semua pemain keluar dan servernya tutup, REJOIN dalam sekitar 5 menit membuka lagi match dengan map, tim, dan skor yang sama; ronde yang terpotong diulang
- Jumlah kill di papan skor kembali saat pemain masuk lagi ke server yang sama
- `Services/Round`: error kecil saat mobil dihapus di pergantian ronde diperbaiki
- Lolos tes di Studio: LEAVE dan akhir match memindahkan ke Lobby; pilihan muncul saat masuk Lobby; rejoin memindahkan ke Match; abandon tidak dibuat lagi oleh server match; match yang sudah selesai ditolak; skor dan tim dilanjutkan
- Belum dites: masuk lagi ke server privat yang sama setelah publish, termasuk map dan jumlah kill

## 2026-12-29: Antrean Casual antar server dan bot

- Lobby, `Queue`: pemain di server Lobby mana pun masuk satu antrean Casual (MemoryStore) dan tetap di servernya sampai match ketemu. Match dimulai saat ada 10 pemain, atau setelah kelompok terlama menunggu 2 menit (`Config/Modes.Queue`)
- Party antre sebagai satu kelompok dan selalu satu tim. Pemain yang keluar dari game atau dari party langsung terhapus dari antrean. Selama ketua antre, party tidak bisa menambah anggota
- Lobby, `Controllers/QueueHud`: lama menunggu, jumlah pemain di antrean, tombol CANCEL (Backspace), dan MATCH FOUND. Antre tetap jalan sambil main FFA
- Match, `Services/Round`: susunan tim dibaca dari antrean. Slot kosong diisi bot sampai 5 lawan 5; pemain yang datang menggantikan bot di awal ronde berikutnya
- Match, `Bots`: bot memakai simulasi senjata, damage, heal, dan vest yang sama dengan pemain. Angkanya di `Config/Bots`; Attribute Workspace `Bots` = false mematikannya
- Match, `Nav`: peta jalan kaki dibuat sendiri saat server mulai, karena navmesh Roblox menembus dinding tipis di map ini. `ZonePlan` memakai peta yang sama
- Nama rekan, minimap, spectate, dan MVP mengenal bot lewat `Fighters`
- `Combat` dan `Simulation` sama di kedua place
- Lolos tes di Studio: pembagian tim 6000 kasus acak; antrean dan party dengan 3 client; susunan tim dari antrean dengan 3 client; pemain keluar dan pindah tim digantikan bot; rekan setim tidak saling melukai; ronde berisi bot selesai di Bukit dan Pantai
- Belum dites: dua server Lobby sungguhan yang antre bersama, dan pindah place setelah publish. Quest nanti harus mengabaikan kill terhadap bot (tag `Bot`)

## 2026-12-29: Lari saat heal, jeda lompat, dan darah per kill di FFA

- Heal dan vest: pemain tetap bisa lari dan jalan dengan kecepatan biasa. `ItemWalkSpeed` dihapus
- Lompat tidak lagi memakai energi; gantinya jeda 1 detik antar lompatan (`JumpCooldown`). Lompat rendah saat energi habis tetap ada. `JumpCost` dihapus
- FFA: tiap kill mengembalikan 50 HP, maksimal 100 (`FFA.HealOnKill`)
- `Rules`, `Combat`, dan `Vehicle` sama di kedua place
- Lolos tes di Studio: menahan Spasi melompat tiap 1,08 detik setinggi 4,76 studs tanpa memakai energi, 2,35 studs saat energi habis; heal dan vest selesai sambil lari 24; kill di FFA (2 client) 30 menjadi 80 HP dan 80 menjadi 100

## 2026-12-29: Match FFA tidak pernah berakhir

- Penyebab: `Services/FFA` menyimpan teks peringkat top 3 di attribute `MatchResult`, padahal Attribute string maksimal 50 byte. Dengan beberapa pemain teksnya lebih panjang, `finish` error, dan loop match mati
- `MatchResult` sekarang hanya penanda selesai. Peringkat dihitung `Controllers/FFAHud` seperti sebelumnya
- Match 5v5 punya risiko yang sama untuk nama tampilan berhuruf non-Latin: `RoundMVP` sekarang berisi UserId dan jumlah kill, dan namanya dicari `Controllers/RoundHud`
- Lolos tes FFA 3 client: kill ke-25 lewat tembakan, waktu habis, dan match berikutnya mulai dari nol. MVP dites dengan nilai contoh

## 2026-12-29: Warna mobil sesuai tim

- `Services/Round`: bodi mobil biru untuk Team A dan merah untuk Team B (warna di `Config/Vehicles.TeamPaint`)
- Aturan skin: mobil berubah ke skin pengemudinya dan tetap memakainya setelah ia turun, sampai pemilik skin lain menyetir. Ronde baru mulai lagi dari warna tim. Dibaca dari attribute `CarSkin` (Color3) di Player, yang belum diisi siapa pun karena toko dan penyimpanan skin mobil belum ada
- Lolos tes di Studio dengan skin contoh: penumpang tidak mengubah warna, pengemudi mengubah, skin tetap setelah turun, pengemudi tanpa skin tidak mengubah, skin lain menggantikan, bangkai tetap gosong
- `Config/Vehicles` disalin ke Lobby

## 2026-12-29: Titik spawn tidak bisa bentrok

- `Services/Round`: nomor titik spawn dihitung ulang tiap spawn dari nomor yang belum dipakai rekan setim. Sebelumnya dibagikan saat masuk tim, jadi bisa bentrok kalau pemain dipindah tim di luar `Round` (terjadi saat tes)
- Dicek: 5 titik per tim di Pantai, PusatKota, dan Bukit berjarak minimal 13,4 studs satu sama lain dan dari mobil
- Lolos tes 3 client di Bukit: pembagian normal, dan ketiganya dipaksa ke satu tim. Lima pemain dalam satu tim belum dites

## 2026-12-29: Tes deuce, draw, dan spectate

- Minimap dinaikkan sedikit
- Lolos tes dengan 1 server dan 3 client di Studio: 5-4 saat deuce belum mengakhiri match, 5-5 berakhir draw, 4-6 dimenangkan tim yang unggul 2, spawn bertukar setelah ronde 4 dan tiap ronde saat deuce, match baru mulai dari 0-0 dengan pistol round
- Lolos tes spectate: klik kiri dan kanan mengganti rekan yang ditonton, dan kamera pindah sendiri kalau rekan itu mati. Tombol sentuh di HP belum dites

## 2026-12-29: Tes dua pemain dan perbaikan simulasi

- Minimap: panah pemain mengikuti arah badan, dan titik putih arah zona dihapus
- Diperbaiki di kedua place: `Simulation` di client sekarang hanya mensimulasikan pemainnya sendiri. Sebelumnya, saat pemain lain ikut diprediksi Roblox, `GetCameraState` error tiap frame dan simulasi mobil di frame itu ikut berhenti
- Lolos tes dengan 1 server dan 2 client di Studio: pembagian tim, rekan tampil di minimap dan musuh tidak, label nama hanya untuk rekan, tembakan ke rekan 0 damage, tembakan ke musuh kena, spectate, ronde selesai karena tim habis, skor dan MVP, mobil lawan menolak F, dan satu pemain keluar di tengah ronde
- Belum dites: HP, lebih dari dua pemain, FFA dengan dua pemain, dan server sungguhan (ping)

## 2026-12-29: Minimap, nametag, dan backpack

- Radar polos di Test Ingame diganti minimap: jalan, atap bangunan, rumput, dan air di sekitar pemain, berputar mengikuti kamera. Yang tampil hanya posisi sendiri dan rekan setim; rekan yang jauh ditempel di tepi
- Gambar tiap map difoto dari atas dari mesh map aslinya dan diunggah ke Roblox; ID dan titik tengahnya di `Config/Minimap`. Kalau jalan atau bangunan map berubah, gambarnya harus dibuat ulang
- Nametag bawaan (`StarterPlayer.NameDisplayDistance` dan `HealthDisplayDistance` = 0) dan backpack bawaan (`Controllers/CoreUi`) dimatikan di kedua place
- Lolos tes sendirian di Studio: posisi dan arah minimap di Pantai, PusatKota, dan Bukit, lingkaran zona, naik mobil; backpack mati di kedua place
- Belum dites: titik rekan setim (butuh dua pemain) dan HP

## 2026-12-29: Zona 3 tahap dan mobil per tim

- Zona seperti PUBG di Test Ingame: besar, sedang, kecil, lalu menutup. Letaknya acak tiap ronde, selalu di dalam zona sebelumnya dan di dalam pembatas kota. Baru: `Simulation/Zone`, `ZonePlan`, dan `Controllers/Zone` (dinding zona, radar, peringatan); `Config/Zone` diisi ulang
- Ronde tidak lagi punya batas waktu 120 detik; jam di layar menghitung pergerakan zona, dan ronde selesai saat satu tim habis. Aturan sementara saat waktu habis dihapus
- Tiap tim mendapat 2 Sport dan 1 Sedan (`Rules.TeamCars`). Mobil hanya bisa dinaiki tim pemiliknya
- `Vehicle` dan `Rules` sudah disamakan di kedua place. Barrier spawn dibuat lebih terlihat
- Lolos tes: 40 zona acak di tiap map (Pantai, PusatKota, Bukit) tidak ada yang keluar pembatas atau keluar dari zona sebelumnya; satu ronde penuh sampai zona menutup; mobil bertanda tim musuh menolak F, mobil sendiri bisa dinaiki
- Belum dites: dua pemain atau lebih, dan HP

## 2026-12-29: Alur ronde Casual 5v5 di Test Ingame

- Meja dan pajangan senjata dihapus dari Workspace; `PilihMap` sekarang hanya menggeser `SpawnLocation`
- Baru: `Services/Round` (Waiting, Prep, Combat, RoundEnd, MatchEnd), `RoundRules` (skor, deuce, draw, tukar spawn; dengan cek mandiri), dan `Controllers/RoundHud` (skor, waktu, hasil, nama rekan setim, spectate)
- Tiap ronde: dua tim di titik `SPAWN_A/B`, 3 mobil baru per tim, barrier sampai fase tempur, satu nyawa. Ronde 1 hanya secondary
- `Spawner` Match memakai titik dari `Round`. `Services/Spawn` dihapus dari Match dan sekarang khusus Lobby
- `Combat`: rekan setim tidak saling melukai, dan damage mati di luar fase tempur. `Combat`, `Rules`, dan `TestRange` sudah disamakan di kedua place
- Menu senjata terbuka sendiri di fase persiapan dan terkunci saat tempur
- Zona diabaikan dulu: saat waktu habis, pemenangnya tim dengan pemain hidup terbanyak, lalu total HP dan vest
- Lolos tes sendirian di Studio (PusatKota, Bukit, Pantai): match penuh 5-0, tukar spawn di ronde 5, match baru, barrier, pistol round, damage per fase, kill, MVP, dan mobil
- Belum dites: dua pemain atau lebih (rekan setim, spectate, ronde yang selesai karena tim habis), dan HP
- Belum dibuat: bot, ban map, zona, minimap, kill feed, dan kembali ke Lobby

## 2026-12-29: Test Ingame dibersihkan

- Dihapus dari Workspace: 3 mobil, `ScaleReference` (6 karakter pembanding tinggi), dan `Rig`. Dihapus dari `ServerStorage.Maps`: 113 titik `SPAWN_FFA_n`
- Satu Sedan dan satu Sport disimpan di `ServerStorage.Vehicles` tanpa tag `Vehicle`; pasang tag itu setelah mobil ditaruh di Workspace
- Titik 5v5 di tiap map tetap ada: `SPAWN_A1-5`, `SPAWN_B1-5`, `CAR_A1-3`, `CAR_B1-3`, dan `ZONE_1-3`
- Lolos tes: spawn di PusatKota, Pantai, dan Bukit; mobil dari `ServerStorage.Vehicles` bisa dipasang, dan Sport bisa dikendarai

## 2026-12-29: Script FFA dihapus dari Test Ingame

- Dihapus di Test Ingame: `Services/FFA` dan `Controllers/FFA`. `Spawner` dan `PilihMap` tetap ada, hanya bagian FFA-nya dibuang (attribute `Mode` tidak dipakai lagi)
- Tidak diubah: `Combat` dan `Rules` (dipakai bersama Lobby)
- `Spawner` sekarang berbeda di dua place: versi Lobby pindah ke `src_lobby/ServerScriptService/`
- Lolos tes di PusatKota: spawn, tembak, respawn, naik dan jalankan mobil. Spawn juga dicek di Pantai dan Bukit

## 2026-12-29: Progres fase

- Fase 2 (mobil) ditandai 80%, Fase 3 (FFA lalu ronde) 20%. Gerbang keduanya belum lolos
- Repo disamakan lagi dengan Test Fire: `FFAHud` baru, serta `HUD` Lobby, `LobbyPanels`, dan `PartyMenu` versi terbaru

## 2026-12-29: FFA dimainkan di arena Lobby (Test Fire)

- PLAY > FFA > START memindahkan party ke Container yard tanpa pindah place; tombol LOBBY (P) untuk kembali
- Senjata aktif di shooting range dan di arena (Attribute Workspace `ArenaZone`); antar pemain hanya sesama peserta arena yang bisa saling melukai
- Maksimal 12 pemain (`Rules.FFA.ArenaMaxPlayers`), jarak spawn 60 studs (`ArenaMinEnemyDistance`). Arena penuh ditolak dengan pesan, belum ada antrean
- `Services/FFA`, `Controllers/FFA`, dan `Spawner` sekarang bisa jalan di Match dan Lobby. Baru dipasang di Test Fire; Test Ingame masih memakai versi lama `Combat`, `Rules`, `Spawner`, dan kedua script FFA
- Repo disamakan dengan Test Fire: sistem party (`Party`, `PartyMenu`), `Vignette`, `CoinPacks`, dan versi baru `Interface`, `PlayMenu`, `LobbyPanels`, `ShopMenu`, dan HUD Lobby
- Keputusan: Match (Test Ingame) khusus Casual dan Ranked, jadi script FFA baru tidak disalin ke sana
- Lolos tes satu pemain: masuk, tembak, respawn, menang di 25 kill, reset, kembali, arena penuh. Belum dites dengan dua pemain dan di HP

## 2026-12-29: Container yard dipasang di Test Fire

- `Workspace.ContainerYard` di Test Fire, pusat (800, 0, 0): 114 mesh, 72 part tabrakan, 18 titik spawn, 6 lampu sorot tanpa bayangan
- Mesh diputar 180 derajat karena 3D Importer membaliknya; `RenderFidelity` Precise supaya garis lantai tidak hilang dari jauh
- Lolos tes: semua spawn, keempat batas, undakan, dan tiga kontainer terbuka. Belum terhubung ke mode FFA

## 2026-12-29: Model arena Container yard

- Tambah `assets/arenas/container_yard/`: file Blender, kit FBX (13 mesh), 6 tekstur, dan script pemasang untuk Command Bar
- Total 9.081 triangle, 114 MeshPart, 72 part tabrakan, 18 titik `SPAWN_FFA_n`

## 2026-12-29: Gambaran arena FFA

- Tambah 8 foto render konsep Container yard dan Warehouse di `docs/images/arena_ffa/` sebagai acuan modeling. Tidak ada perubahan di Test Ingame atau Test Fire.

## 2026-12-29: Rencana FFA dipindah ke Lobby (GDD saja)

- FFA akan dimainkan di arena kecil di Lobby supaya anggota party tetap satu server
- Belum ada script atau place yang diubah; tema arena masih dipilih

## 2026-12-29: Energi habis harus terisi 40% dulu

- Setelah energi habis, lari cepat dan lompat penuh baru kembali saat energi terisi 40% (`Energy.RecoverAt`)
- Bar ENERGY berwarna merah selama belum bisa dipakai

## 2026-12-29: Lompat memakai energi

- Tiap lompatan memotong 15% energi (`Energy.JumpCost`) dan menunda pengisian 1 detik
- Saat energi habis tinggi lompat turun 50%, dari sekitar 4,5 jadi 2,25 studs (`TiredJumpHeight`)

## 2026-12-29: Script Lobby dari Test Fire disalin ke repo

- Baru di `src/`: `Interface`, `Config/Shop`, `Controllers/LobbyPanels`, `Controllers/ShopMenu`; `Controllers/PlayMenu` diperbarui
- Baru `src_lobby/`: versi Lobby dari `HUD`, `Camera`, dan `TestWeaponMenu`, karena isinya berbeda dengan versi Match

## 2026-12-29: Tanda X dan tombol jongkok

- Tanda X (peluru terhalang) hanya muncul saat aim dan temboknya dalam jarak 10 studs (`BlockedMarkRange` di Config/Rules)
- Jongkok pindah dari C ke Ctrl kiri; tombol sentuh tetap

## 2026-12-29: Pembatas keliling di ketiga map

- Dinding `BatasMap` sekarang mengelilingi kota: Pantai 7 part, PusatKota 11, Bukit 8 (sebelumnya 79 part termasuk `PembatasJalan`, dan hanya di sebagian sisi)
- Titik spawn FFA di luar batas baru dipindah atau dihapus: Pantai 40, PusatKota 36, Bukit 37

## 2026-12-29: Titik spawn FFA di luar batas map diperbaiki

- Titik di luar dinding `BatasMap` dan yang terjebak undakan dipindah atau dihapus; sekarang Pantai 40, Bukit 40, PusatKota 37
- Tiap titik diuji dengan karakter yang berjalan sampai `ZONE_1`

## 2026-12-28: Mode FFA di Match

- Server publik Test Ingame menjalankan FFA: map acak (Bukit, Pantai, PusatKota), spawn acak minimal 150 studs dari musuh, kebal 2 detik, tanpa mobil dan pajangan
- Skor kill dan death dihitung server; selesai di 25 kill atau 10 menit, hasil tampil 10 detik, lalu match baru
- 40 titik `SPAWN_FFA_n` ditambahkan di `Penanda` ketiga map
- NPC tes dihapus; menu pilih senjata tetap ada
- Mode lain dites di Studio dengan Attribute `Mode` = `Casual` di Workspace

## 2026-12-28: Menu Play dan teleport ke Match

- Test Fire punya menu Play (tombol atau P): FFA, Casual, dan Ranked yang masih terkunci
- Teleport ke Test Ingame hanya dari server: FFA ke server publik, Casual ke server privat; gagal dicoba ulang sampai 4 kali, lalu pemain diberi tahu
- Belum ada antrean, party, bot, aturan mode di Match, dan jalan kembali ke Lobby
- Menu senjata dan menu Play tidak bisa terbuka bersamaan

## 2026-12-28: Senjata dan animasi kembali di Lobby, khusus shooting range

- Test Fire kembali punya gerak, semua animasi, kamera, HUD, suara, dan 9 senjata yang sama dengan Test Ingame; mobil tidak ikut
- Senjata hanya bisa dipakai di shooting range (Attribute `WeaponZone` di Workspace, diperiksa server); keluar dari sana senjata otomatis disimpan
- Pemain di Lobby tidak bisa saling melukai; menu pilih senjata (M) hanya muncul di dalam range
- Kedua place memakai script yang sama, jadi `src_lobby/` dihapus dari repo

## 2026-12-28: Bidikan dari mobil sama ke kiri dan kanan

- Batas arah tembak 120 derajat ke kiri dan ke kanan untuk kedua kursi (`AimArc` jadi satu angka); sebelumnya 60 derajat ke arah kursi sebelah
- Pose baru saat membidik ke arah kursi sebelah: siku naik dan pistol setinggi mata; tangan kiri pengemudi turun ke bagian bawah setir, jadi kedua lengan tidak bersentuhan
- Penumpang membidik ke samping dengan satu tangan di kedua sisi
- Peluru tidak lagi mengenai orang yang semobil

## 2026-12-28: Pose menyetir dan menembak dari mobil

- Pengemudi memegang setir dengan dua tangan, dan tangannya bergeser saat berbelok; saat memegang pistol, tangan kiri tetap di setir
- Dada, kepala, dan lengan mengikuti arah bidikan di kedua kursi (script baru `Controllers/Seated`); kaca pintu di samping penembak disembunyikan selama pistol dipegang
- Arah tembak dari mobil dibatasi server: 120 derajat ke arah jendela sendiri, 60 derajat ke arah kursi sebelah (`AimArc` di `Config/Vehicles`); di luar itu crosshair memudar
- Attachment baru `SteeringWheel` di `DriverSeat` semua mobil di map

## 2026-12-28: Test Fire dibersihkan menjadi Lobby

- Map, mobil, senjata, animasi, dan script pertarungan dihapus dari Test Fire; semuanya tetap ada di Test Ingame
- Tersisa: Baseplate, SpawnLocation, Lighting, `Spawn`, dan Config `Avatar`, `Rules`, `Rewards`; gerak dan kamera memakai bawaan Roblox
- `Spawn` di lobby tidak lagi menunggu map
- Repo: `src/` untuk Match (Test Ingame), `src_lobby/` hanya script lobby yang berbeda dari `src/`

## 2026-12-28: Rancangan mode dan matchmaking di GDD

- Tiga mode: FFA (tanpa antre), Casual 5v5 yang kekurangannya diisi bot, Ranked 5v5 khusus pemain asli
- Dua place: Lobby (Test Fire) dan Match (Test Ingame); antre bisa sambil main FFA
- Urutan: FFA masuk Fase 3 sebelum ronde 5v5; bot masuk Fase 4; opsi casual 3v3 dihapus
- Laju lari saat energi habis di GDD disamakan dengan game: 18
- Kill dan match FFA dihitung untuk quest, dan 3 besar dihitung menang; selisih rating dalam satu party Ranked maksimal 300 (angka awal)

## 2026-12-28: Script terbaru dari Studio disalin ke repo

- Baru: `PilihMap` (memuat satu map saat server mulai) dan `Smooth` (menghaluskan gerak pemain sendiri di layar); `Spawn` dan `TestRange` menunggu map siap
- Menembak menghentikan lari; laju lari saat energi habis 20 menjadi 18
- Mobil yang diam tidak lagi diberi gaya kecil, supaya gerak pemain lain tidak patah-patah

## 2026-12-28: Crosshair sejajar mata

- Kamera turun 0,7 studs (`OFFSET` Y dari 1 ke 0,3), jadi crosshair sejajar mata pemain, bukan di atas kepala; peluru juga lebih jarang terhalang tembok rendah

## 2026-12-28: Suara Bastion dan pengaturan echo

- Bastion memakai `Bastion.wav` dan gemanya `Bastion_Echo.wav` (dibuat dari letusan yang sama), menggantikan `RifleShot`
- Echo bisa dimatikan di `Config/Sounds`: `EchoEnabled = false` untuk semua senjata, atau `Echo = false` pada satu senjata

## 2026-12-28: Suara baru Wraith dan Warden

- Letusan Wraith memakai `Wraith2.wav` dan gemanya `Silenced_Echo.wav` (dibuat dari letusan yang sama), menggantikan rekaman `wraith.mp3`; volume letusan 1,5 menjadi 1,2 karena rekaman barunya lebih keras
- Warden memakai letusan dan gema Wraith yang lama (`WardenShot`, `WardenEcho`); pitch 0,86 menjadi 1 supaya terdengar sama seperti aslinya

## 2026-12-28: Animasi, reload, dan suara dari Studio disalin ke repo

- Dikerjakan langsung di Studio: semua klip animasi diganti; tambahan diam, langkah pertama, lompat dan mendarat per kaki, roll serong, berputar di tempat, dan pisau seluruh badan
- Gerak dasar dipilih `Combat`, bukan lagi script Animate bawaan; badan diam saat didorong lurus ke tembok
- Reload bertahap: magazin lama jatuh, yang baru dipasang, dikokang hanya kalau peluru habis; waktunya di `Config/Reload` (baru), menggantikan `ReloadAt`
- Angka: percepatan 60 ke 34, putaran badan 12 ke 9, roll 1 ke 0,7 detik dengan laju 18 ke 26
- `AKSound`: suara tembakan khusus Rifle

## 2026-12-28: Mobil terbakar, meledak, dan efek kerusakan

- HP mobil habis: mesin mati, terbakar 4,5 detik, lalu meledak; damage 200 di dalam mobil dan mengecil sampai nol di 22 studs, ditahan tembok, vest menyerap dulu
- Efek: ban pecah menyemburkan debu dan serpihan karet, asap hitam di bawah 40% HP, api, dan ledakan; digambar di tiap client dari attribute mobil
- HUD menampilkan `GET OUT!` selama mobil terbakar
- Menggantikan aturan sementara penumpang turun tanpa luka

## 2026-12-28: HP mobil dan ban pecah

- Mobil dan tiap ban punya HP sendiri dan bisa ditembak; damage dihitung server dan posisi mobil ikut dimundurkan sebesar ping penembak
- Ban pecah: roda mengecil sampai pelek, mobil oleng, tertarik ke sisi yang pecah, dan kecepatan turun; angkanya di `Config/Vehicles`
- Mobil hancur: penumpang turun tanpa luka, mobil menghitam dan berasap, tidak bisa dinaiki, tetap jadi cover
- HUD di mobil menampilkan HP mobil dan status empat ban
- Peluru dari dalam mobil tidak lagi mengenai mobil sendiri

## 2026-12-28: Mobil diam tidak bisa didorong pemain

- Perbaikan: roll atau lari ke mobil bisa mendorongnya sampai 25 studs; mobil yang diam tanpa gas kini dikunci di dua titik (`HoldFront`, `HoldRear`), dan baru lepas kalau ditabrak mobil atau digas

## 2026-12-28: Suara langkah bawaan dan topi di mobil

- Suara langkah, lompat, dan jatuh kembali memakai bawaan Roblox; langkah buatan sendiri dihapus dari `Sound.client` dan `Config/Sounds`
- Aksesoris kepala selain rambut disembunyikan selama di mobil dan kembali saat turun

## 2026-12-28: Mobil tidak licin dan spasi aman

- Perbaikan: spasi di dalam mobil menurunkan pemain di layarnya sendiri saja, lalu badannya macet di tempat naik; larangan lompat kini berlaku di client dan server
- Belokan lebih tajam dan setir lebih cepat (`Grip`, `SteerAngle`, `SteerSpeed` di `Config/Vehicles`); belok 90 derajat dari laju 70 butuh sekitar 1,4 detik
- Gas di tikungan ditahan otomatis (`CornerSpeed`), supaya mobil tidak makin cepat lalu melebar
- Arah laju ikut badan mobil di tikungan, jadi mobil tidak melebar lagi

## 2026-12-28: Fase 2 dimulai, mobil dari awal

- Semua pengatur mobil lama dihapus: enam script `Kemudi`, `VehiclePrompt`, prompt pintu, dan attribute kecepatannya; model mobil tetap
- `Simulation/Vehicle` baru: naik dan turun dengan F, atau tombol di pintu dan EXIT di layar sentuh; pintu membuka sendiri
- Handling baru: gas dan setir bertahap, belokan mengecil saat cepat, tidak merayap saat parkir atau di tanjakan, dan mobil terbalik menegakkan diri
- Angka mobil di `Config/Vehicles`: kecepatan 90 (Sport), 75 (Sedan), 60 (SUV)

## 2026-12-28: Fase 1 ditandai 90%

- Gerbang Fase 1 belum lolos, jadi belum dicentang di GDD

## 2026-12-28: Titik bidik lebih dekat ke bahu

- Kamera digeser dari 2,5 ke 1,8 studs di kanan badan (`OFFSET` di `Camera.client`), supaya peluru lebih jarang terhalang tepi dinding
- Titik keluar peluru digeser ke dalam, dari 1,2 ke 0,8 studs (`SHOULDER` di `Combat`): dari balik sudut kanan pemain tidak bisa lagi menembak dengan badan hampir tidak terlihat (dulu 0 sampai 2%, sekarang sekitar 11 sampai 15%)

## 2026-12-28: Badan lebih hidup saat jalan dan aim

- `Body.client` baru: dada menyusul pinggul, kepala tetap lurus, badan condong saat kecepatan berubah, senjata tertinggal sedikit saat berputar, dan napas saat diam
- Klip `StepForward`, `StepBack`, `StepLeft`, `StepRight` dibuat ulang dengan pinggul yang ikut bergerak
- Perbaikan: ayunan jalan tangan kosong hanya tampil sekitar 60%; `Run` dikembalikan sebagai salinan `Walk` dengan ID sendiri
- Perbaikan: tangan kiri tidak lagi meloncat saat senjata dikeluarkan

## 2026-12-28: Aim lebih halus, jalan lebih luwes, dan animasi mengerem

- Aim: senjata naik dan turun lebih lembut, badan dan laras menyusul bidikan, zoom lebih pelan, dan kecepatan berubah bertahap (`Acceleration` dan `StopDeceleration.Aim` di `Config/Rules`)
- Animasi jalan baru (`Walk`) dengan ayunan lengan dan bahu yang lebih lebar; menggantikan `Run` yang dulu ikut tercampur
- Langkah memegang senjata (`Step...`) dibuat ulang dari jalan baru; badan dan senjata tetap tenang
- Animasi mengerem saat berhenti (`StopLeft`, `StopRight`, `StopGun`)
- Perbaikan: lengan tidak lagi tersentak pada peluru pertama dari pose siaga

## 2026-12-28: Langkah susulan saat berhenti

- Setelah berjalan atau lari, pemain melambat sambil melangkah sebelum diam (`StopDeceleration` di `Config/Rules`); tidak berlaku saat aim, jongkok, dan di udara
- Perbaikan: roll tanpa menekan tombol arah hanya sejauh 5 studs, kini 14 studs seperti roll dengan tombol arah (constraint `Glide`)

## 2026-12-28: Jongkok dan lompatan lebih rendah

- Jongkok dengan C atau tombol CROUCH: badan, hitbox, kamera, dan titik keluar peluru turun; kecepatan 6 (`CrouchWalkSpeed`)
- Animasi jongkok diam, maju, mundur, kiri, dan kanan (klip `Crouch...`)
- Tinggi lompat 7,2 menjadi 4,5 studs; angkanya pindah ke `JumpHeight` di `Config/Rules`

## 2026-12-28: Ayunan lari dua tangan, jalan dan aim lebih pelan

- Lari dua tangan: badan dan senjata terayun sedikit ke kiri dan kanan mengikuti langkah (klip `PrimaryCarry`, `SecondaryCarry`)
- Jalan biasa 16 menjadi 12 studs/detik, jalan saat aim 10 menjadi 8 (`Config/Rules`)
- Jarak roll ikut turun, dari sekitar 15 menjadi 14 studs, karena awal dan akhirnya memakai kecepatan aim

## 2026-12-28: Lari dua tangan dan energi

- Lari dengan primary atau secondary kini memegang senjata dua tangan di depan dada (klip `PrimaryCarry`, `SecondaryCarry`)
- Energi lari: habis 6 detik, isi 5 detik, jeda 1 detik (`Energy` di `Config/Rules`); berlaku untuk semua lari
- Energi habis: kecepatan lari 24 menjadi 20 (`TiredSprintSpeed`) dan senjata turun ke satu tangan (`SprintHold`)
- Bar ENERGY di HUD
- Attribute `Sprinting` menjadi `OneHanded`

## 2026-12-27: Badan tenang saat berjalan, hentakan senjata lebih ringan

- Badan dan senjata tidak lagi bergoyang saat berjalan memegang senjata; pinggul diam di klip `Step...`, kaki tetap melangkah sama
- Hentakan senjata tiap peluru dikurangi (klip `...Kick` dan sambungan senjata); gerakan badan dan bahu tetap

## 2026-12-27: Langkah memegang senjata lebih natural

- Langkah `Step...` dibuat ulang dari gerakan jalan sungguhan: kaki saling melewati, badan hanya sedikit menyamping
- Pinggul pada pose diam memegang senjata lebih lurus (20 derajat); kaki kiri tetap di depan
- Badan dan senjata kembali terayun sedikit saat berjalan

## 2026-12-27: Kuda-kuda saat berjalan

- Berjalan sambil memegang primary atau secondary memakai langkah kuda-kuda, kaki kiri selalu di depan (`StepForward`, `StepBack`, `StepLeft`, `StepRight`)
- Mundur dan menyamping saat aim punya langkah sendiri, tidak lagi memakai lari maju
- Pose diam memegang senjata memakai kuda-kuda selebar pose menembak, sama untuk primary dan secondary

## 2026-12-27: Gerak pemain lain mulus

- Badan diputar lewat `AlignOrientation` (`Turn`), bukan menulis `root.CFrame` tiap langkah yang membuat pemain lain patah-patah
- Arah bidik naik-turun pemain lain dihaluskan

## 2026-12-27: Lari luwes, kuda-kuda menyamping, dan genggaman laras

- Animasi jalan, lari, dan lari cepat baru (`Walk`, `Run`, `Sprint`); badan dan senjata ikut terayun saat bergerak
- Berdiri memegang senjata: pinggul dan kaki ikut menyamping, kaki kiri di depan (klip `...Stand`, menggantikan `...Stance`)
- Telapak kiri diputar supaya menyangga laras primary dari bawah; batas putar pergelangan bawaan avatar dilepas untuk itu
- Siku kanan saat lari lebih ditekuk supaya laras tidak menyentuh lantai

## 2026-12-27: Recoil kembali, hentakan bahu, kuda-kuda, dan lompat

- Recoil kembali ke titik awal setelah berhenti menembak dan tidak turun melewatinya; laju di `RecoilRecovery` (`Config/Rules`)
- Hentakan tiap peluru kini menggerakkan lengan dan bahu (klip `PrimaryKick`, `SecondaryKick`)
- Kuda-kuda kaki saat aim atau menembak sambil diam (`PrimaryStance`, `SecondaryStance`)
- Animasi lompat, jatuh, dan mendarat (`Jump`, `Fall`, `Land`)
- Lengan bawah dan telapak dikecilkan; pose pegang dihitung ulang, pistol digeser ke kanan
- Wraith 850 menjadi 600 peluru/menit (perubahan dari Studio)

## 2026-12-27: Suara Wraith dan pose lari lebih lurus

- Wraith punya letusan dan gema sendiri dari rekaman `wraith.mp3`; senjata lain bisa diberi gema sendiri lewat `Echo` di `Config/Sounds`
- Lari: senjata menggantung lebih lurus, tidak serong ke kanan; Rifle dan Warden (`LongBarrel`) memakai klip `SprintHoldLong` dengan laras condong ke depan

## 2026-12-27: Pose untuk senjata yang diperbesar dan kamera dekat tembok

- Pose siaga dan aim primary, posisi reload, dan pose lari disesuaikan dengan ukuran senjata baru; pose pistol tetap
- Saat lari, senjata miring ke luar supaya laras panjang tidak menembus lantai
- Badan sendiri memudar di layar pemain itu saat kamera terdorong tembok

## 2026-12-27: Kamera bebas dan hentakan senjata

- Badan menghadap arah gerak dan berputar ke bidikan hanya saat aim atau menyerang; kecepatan putar di `Config/Rules`
- Titik keluar peluru memakai arah bidik, bukan arah badan
- Hentakan senjata, sentakan badan, dan kilat laras tiap peluru
- Lari: tangan kanan turun dan terayun sedikit (klip `SprintHold` baru)
- `AimPitch` dan `Sprinting` disimpan di Humanoid supaya jatah attribute HumanoidRootPart lebih longgar

## 2026-12-27: Badan ikut bidikan dan animasi lari

- Saat aim atau menembak, badan, kepala, dan senjata miring ke atas/bawah mengikuti kamera; klip `PrimaryAim` dan `SecondaryAim` kini berisi semua sudut dan simulasi memilih posisinya
- Lari dengan senjata: laras turun di tangan kanan, kedua tangan berayun (klip `SprintHold`)
- Status tombol di simulasi digabung menjadi satu attribute `Buttons`, karena attribute di HumanoidRootPart hampir melewati batas 1024 byte Roblox

## 2026-12-27: Badan pemain seragam

- Semua pemain memakai badan Robloxian 2.0, tinggi skala 1,2 (sekitar 6 studs), dengan kepala, pakaian, dan aksesori masing-masing; ID di `Config/Avatar`
- `Services/Spawn` memunculkan pemain dan respawn setelah `RespawnTime`; `Players.CharacterAutoLoads` dimatikan di place
- Pose siaga primary, siaga dan aim secondary, roll empat arah, dan reload disesuaikan dengan badan ini supaya tangan kiri sampai ke senjata dan kepala tidak menembus lantai; pose di mobil belum dicek di tinggi ini
- SEMENTARA: `workspace.ScaleReference` di depan bengkel City, enam patung tinggi 1,00 sampai 1,25 untuk membandingkan skala

## 2026-12-27: Pisau

- Fang di tombol 3 dengan dua gerakan bergantian (tebasan dan tusukan); angka awal di `Config/Melee`
- Vest pindah ke tombol 4 dan heal ke 5; tombol sentuh 3 ditambahkan
- Di mobil hanya secondary, heal, dan vest yang bisa dipakai; tombol sentuh 1 dan 3 disembunyikan
- Tiga klip animasi baru: `MeleeReady`, `MeleeSlash`, `MeleeStab`

## 2026-12-27: Empat pistol

- Viper, Talon, Raptor, dan Cobra menggantikan pistol placeholder; key sama dengan nama model
- Reload pistol punya pose sendiri; menu testing bisa memilih secondary
- Disalin dari Studio: kamera dan arah badan saat duduk di mobil

## 2026-12-27: Sistem suara

- Tembakan dua lapis (letusan dekat dan gema jauh), reload, kena hit, dan langkah kaki 3D per kaki; angka di `Config/Sounds`
- Suara karakter bawaan Roblox dimatikan
- Semua suara dibuat sendiri dengan `tools/make_sounds.ps1`, hasilnya di `assets/sounds/` dan sudah diunggah ke grup

## 2026-12-27: Animasi reload

- Senjata diangkat dan dimiringkan, tangan kiri mencabut magazin lalu membuangnya (jatuh dan hilang), mengambil yang baru di pinggang, lalu memasangnya; lamanya mengikuti `ReloadTime` tiap senjata
- Bastion (bullpup) punya pose sendiri meniru reload AUG: laras diangkat tinggi supaya magazin belakang terjangkau
- Berlaku untuk semua model yang punya part `Magazine` dan attachment `GripLeft`; pistol menunggu modelnya

## 2026-12-27: Recoil tidak turun sendiri, Carbine batal

- Bidikan tetap di posisi terakhir setelah berhenti menembak; pemulihan recoil otomatis (`RecoilRecovery`) dihapus
- Config `Carbine_A` dan `Carbine_B` dihapus karena tidak jadi dipakai; primary sekarang Rifle, Wraith, Bastion, Warden. Modelnya masih ada di `WeaponModels`

## 2026-12-27: Enam rifle bisa dipakai, NPC dan menu testing

- Config untuk `Carbine_A`, `Carbine_B`, `Rifle`, `Wraith`, `Bastion`, `Warden`; angka awal, belum disetujui
- Enam rifle ini menggantikan Assault Rifle, SMG, Carbine, dan Heavy Rifle sebagai daftar primary; primary bawaan sekarang `Bastion`
- Model di `WeaponModels` dipasang di tangan kanan lewat `GripRight`; senjata tanpa model tetap balok
- Tangan kiri otomatis menempel di `GripLeft` senjata yang dipegang (`IKControl`), juga untuk model baru yang punya `GripLeft`
- SEMENTARA: `Services/TestRange` (4 NPC di 15, 30, 60, 100 studs dari spawn, hidup lagi setelah 3 detik) dan `Controllers/TestWeaponMenu` (pilih primary saat mulai, buka lagi dengan M); hapus keduanya saat fase persiapan ronde dibuat
- Kamera melepas kursor selama attribute pemain `MenuOpen` aktif

## 2026-12-26: Peluru dari bahu kanan

- Titik keluar peluru pindah dari tengah kepala ke bahu kanan supaya lebih dekat ke crosshair di sudut tembok
- Tanda X merah di titik kena saat tembok menghalangi tembakan

## 2026-12-26: Sebaran peluru dihapus

- Peluru selalu tepat ke crosshair; recoil hanya naik, tanpa gerakan ke samping

## 2026-12-26: Combat roll

- Pose pegang senjata dua tangan (siaga dan membidik) untuk primary dan secondary; senjata menempel di tangan kanan
- Roll empat arah dengan badan tetap menghadap bidikan; ID klip di `Config/Animations`, sumbernya di `ServerStorage/Animations`
- Perbaikan: badan tidak lagi berputar ke arah jalan saat bergerak menyamping atau mundur (`AutoRotate`)
- Roll saat aim: Spasi di PC, tombol ROLL di mobile (hanya muncul saat aim); Spasi tidak melompat selama aim
- Kamera mundur dan zoom lepas selama roll

## 2026-12-26: Simpan senjata dan lari

- Tekan 1 atau 2 lagi untuk menyimpan senjata yang dipegang
- Tahan Shift kiri (ketuk RUN di mobile) untuk lari 24 studs/detik; tidak berlaku saat aim atau memakai item
- Efek kamera saat lari: kamera mundur 4 studs
- Shift Lock bawaan Roblox dimatikan (`StarterPlayer.EnableMouseLockOption`)

## 2026-12-26: Perbaikan sensitivitas mouse

- Sensitivitas dari menu Roblox tidak lagi dikalikan dua kali di kamera

## 2026-12-26: Revisi kontrol dan aim

- Pemain spawn dengan tangan kosong; 1 primary, 2 secondary, 3 vest, 4 heal
- Aim dengan klik kanan (ketuk AIM di mobile): zoom ringan tanpa scope, sebaran 75%, sensitivitas 50%, jalan 10 studs/detik

## 2026-12-26: Map City diganti

- `Map1_Kota` menjadi `City`: jalan sekitar 48 studs, jarak spawn 1.114 studs
- Greybox lama diarsipkan di `ServerStorage/CityGreybox`; script pembuatnya dihapus karena akan menimpa `City` yang baru
- Kamera menghadap pusat map saat spawn

## 2026-12-26: Fase 1, combat dasar

- Server Authority diaktifkan di place Test Fire
- `Simulation/Combat`: tembak dengan hit di server dan lag compensation, recoil, sebaran, reload, ganti senjata, HP, vest, heal
- Controllers `Camera`, `Weapon`, dan `HUD` placeholder, termasuk tombol sentuh
- Assault Rifle dan Standard Pistol diisi angka handling; 6 senjata lain menunggu gerbang Fase 1
- Tes logika di `tests/combat.luau`
- Belum diuji: 2 pemain, ping tinggi, dan layar sentuh

## 2026-12-26: Fase 0, greybox map City

- Model `City` dibangun di Workspace dari `maps/City/greybox.luau`: 5 x 5 blok, jalan 36 studs, gang 12 studs, jarak spawn 808 studs
- `SpawnLocation` bawaan dipindah ke spawn A
- Ukuran jalan dan jarak spawn disetujui; gerbang Fase 0 lolos

## 2026-12-26: Fase 0, struktur folder dan Config

- Folder `Services`, `Remotes`, `Controllers`, dan `Maps` (`City`, `Harbor`, `Desert`) dibuat di Studio dan `src/`
- Modul `Weapons`, `Vehicles`, `Zone`, `Rules`, dan `Rewards` ditambahkan di `ReplicatedStorage/Config/`, angkanya dari GDD
- Belum ada angka di GDD, jadi belum diisi: pola recoil, sebaran, jarak, dan waktu reload senjata; kecepatan mobil; kenaikan damage zona setelah waktu habis

## 2026-12-26: Skill Claude Code

- Skill Roblox dan ponytail ditambahkan di `.claude/skills/` (sumber dan versi ada di `.claude/skills/README.md`)

## 2026-12-26: GDD dan aturan proyek

- GDD & PRD Versus 5 ditambahkan di `docs/GDD.md` sebagai patokan pengerjaan
- `CLAUDE.md` berisi aturan proyek, termasuk game full bahasa Inggris

## 2026-12-26: Versi awal map "Test Fire"

- Titik awal: Baseplate 2048 x 2048 studs dan satu SpawnLocation di tengah
- Lighting bawaan template (jam 14.30, Sky, Atmosphere, Bloom, SunRays)
- Setelan pemain bawaan: kecepatan jalan 16, tinggi lompat 7.2
- Belum ada script, model, atau UI
