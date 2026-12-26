# Changelog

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
