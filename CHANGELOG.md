# Changelog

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
