# Changelog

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
