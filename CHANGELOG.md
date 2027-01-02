# Changelog

## 2027-01-03: Loading screen graffiti (Test Fire dan Test Ingame)

- `ReplicatedFirst.LoadingScreen` (baru, isinya SAMA di kedua tempat; yang beda hanya Attribute `Place`: `Lobby` atau `Match`). Kata di tembok bata disemprot dari kiri ke kanan mengikuti aset yang benar-benar sudah dimuat
- Test Fire: VERSUS 5 saat masuk lobby, tombol SKIP setelah 4 detik, paling lama 12 detik. Aset yang belum selesai lanjut dimuat di belakang
- Test Ingame: VERSUS 5 saat pemain sampai (tertutup begitu ban map mulai), lalu nama map (BEACH, DOWNTOWN, HILLS) setelah ban map
- Saat pindah place, layar tembok yang sama dipakai lewat `TeleportService:SetTeleportGui`
- Skin baru ikut dimuat sendiri selama ditaruh di `ReplicatedStorage.WeaponSkins`. Map baru perlu gambar sendiri di tabel `WORDS`; tanpa itu yang tampil VERSUS 5
- Test Ingame: `Config.Rules` `MapReveal` 4 jadi 6.5 detik, dan `Services.Round` `chooseMap` mengirim area spawn ke pemain lebih awal. Cadangan keduanya: `ServerStorage.Cadangan_SebelumLoadingScreen`
- Dites di Studio: lobby di 1080p dan iPhone 14, tombol SKIP, dan 5v5 sampai ronde mulai. Belum dites: teleport antar place (tidak bisa di Studio), layar VERSUS 5 saat sampai di match, dan HP asli

## 2027-01-02: Suara XP dan koin di hasil match (Test Fire dan Test Ingame)

- Tema gangster "Bos": tiap baris hadiah berbunyi ketukan rendah untuk XP lalu koin yang dijentik, nadanya naik tiap baris. Bar level berdetik pelan sampai selesai, dan naik level memakai bunyi korek zippo
- `ReplicatedStorage.RewardSound` (baru, SAMA di kedua tempat): keras pelannya di `SOUNDS`, nada tiap baris di `STEPS`
- Dipanggil dari `RoundHud.Rewards` (Test Ingame) dan `FFAHud.Rewards` (Test Fire). Kalau layar hasilnya tertutup menu, suaranya tidak bunyi
- File audio milik grup, nama depannya "V5 Reward". Cadangan: `ServerStorage.Cadangan_SebelumSuaraHadiah` di kedua tempat
- Dites di Studio dengan data hadiah buatan: urutan suaranya cocok dengan layar hasil 5v5 (termasuk naik level) dan FFA. Belum dites: HP asli, akhir match sungguhan, dan game yang sudah di-publish (audionya masih ditinjau Roblox)

## 2027-01-02: Suara awal ronde 5v5 (Test Ingame)

- Hitungan 3 2 1 diiringi detak jantung yang makin tegang, hening sekejap, lalu hantaman saat FIGHT. Suaranya dibuat sendiri, tanpa suara orang dan tanpa musik
- `Controllers.RoundHud`, bagian "Suara awal ronde": kerasnya di `COUNT_VOLUME` (0.5) dan `FIGHT_VOLUME` (0.4). `start.PlayCount` dipanggil bersama `ShowCount`; kalau hitungan baru terlihat di tengah jalan, suaranya mulai dari titik yang sama
- File audio milik grup: "V5 Countdown 321" (`84428590080840`, tepat 3 detik) dan "V5 Fight" (`109706899278619`). Kalau `COUNT_FROM` diubah, file hitungannya harus dibuat ulang
- Cadangan: `ServerStorage.Cadangan_SebelumSuaraRonde`
- Dites di Studio: suara dan angka selisih 0,02 detik, FIGHT bunyi bersama tulisannya. Belum dites: HP asli, dan game yang sudah di-publish (audionya masih ditinjau Roblox)

## 2027-01-02: Tracer bertema untuk skin Epic dan Legendary, aura tipis Legendary (Test Fire dan Test Ingame)

- ATURAN LEVEL: Common dan Rare = gambar saja. Epic = + tracer sesuai tema. Legendary = + tracer dengan jejak kecil + aura sedikit, saat dipegang dan saat di punggung atau paha. Collector = + aura penuh (juga di punggung), kilatan tembak, reload khusus, efek kill, dan kill feed. Legendary tidak punya reload khusus
- `ReplicatedStorage.SkinTracer` (baru, SAMA di kedua tempat): satu tabel per tema di `THEMES`. Tebal dan lamanya sengaja mendekati tracer biasa, supaya posisi pemakai skin tidak lebih mudah ketahuan
- `Controllers.Weapon`: memanggil `SkinTracer.Play` sebelum tracer biasa. Kilatan moncong Epic dan Legendary tetap yang biasa
- `SkinAura.Add` punya parameter `light` (aura tipis: `LIGHT_GLOW` saat dipegang, `LIGHT_WORN` saat di punggung atau paha, `LIGHT_DUST` titik cahayanya), dinyalakan oleh `SkinFx`
- `Simulation.Combat` `NewWeapon`: attribute `Skin` sekarang ditulis juga untuk skin yang hanya mengganti tekstur (Common sampai Epic), dibaca `SkinTracer`
- Cadangan: `ServerStorage.Cadangan_SebelumTracerSkin` di kedua tempat
- Dites di Test Ingame: kedelapan tracer di panggung tes, tembakan asli SOULBURN, SERPENT KING, dan BLOODCLAW (pistol), aura Legendary (dipegang, di punggung, di paha), dan tembakan Collector APEX. Di Test Fire baru dicek jalan tanpa error. Belum dites: HP, dan pemain asli

## 2027-01-02: Aura untuk skin Collector (Test Fire dan Test Ingame)

- Semua skin REBIRTH, GRIMLIGHT, APEX, dan LAST JUDGMENT punya aura halus: cahaya redup di belakang senjata yang naik turun pelan, titik cahaya, dan satu detail kecil per tema (api dan bulu, arwah tengkorak dari lentera, napas dingin, kilau salib)
- Auranya tetap menyala saat senjata di punggung atau di paha
- `ReplicatedStorage.SkinAura` (baru, SAMA di kedua tempat): bentuk auranya. Terangnya di `GLOW_HELD` dan `GLOW_WORN`, ukuran tengkorak di `SKULL_SIZE`, detail tiap tema satu fungsi di `DETAILS`
- `ReplicatedStorage.SkinFx`: mengatur kapan aura menyala. Senjata di punggung dibaca dari `Workspace.Holsters` (dibuat `Controllers.Holster`), jadi `Holster` tidak diubah. Bara lama (`SkinEmber`) tidak memancar lagi, tapi jangan dihapus: dipakai efek kill GRIMLIGHT
- Mati saat pemain sendiri membidik, supaya musuh tidak tertutup, dan untuk senjata yang lebih dari 55 studs. Di layar sentuh titik cahaya, api, kabut, dan napas dikurangi setengah
- Napas, api, kabut, dan tengkorak memakai `LockedToPart`. Jangan dimatikan: saat lari partikelnya tertinggal jadi gumpalan di lantai
- Cadangan: `ServerStorage.Cadangan_SebelumAura` di kedua tempat
- Dites di Studio: di punggung, dipegang, ganti senjata, membidik, lari, simulator Galaxy A16, dan efek kill GRIMLIGHT. Belum dites: HP asli, dan lobby ramai dengan banyak pemain memakai skin Collector

## 2027-01-02: Kill feed bertema untuk skin Collector (Test Fire dan Test Ingame)

- Kill memakai REBIRTH, GRIMLIGHT, APEX, atau LAST JUDGMENT tampil dengan bar, hiasan, dan animasi sesuai temanya, dan gambar skin aslinya. Semua pemain melihatnya. Kill lain tetap bar biasa
- `ReplicatedStorage.SkinFeed` (baru, SAMA di kedua tempat): warna dan gambar bar di `THEMES`, hiasan dan animasinya satu fungsi per tema di `DECOR`
- `Controllers.FFAHud` (Test Fire) dan `Controllers.RoundHud` (Test Ingame): `addFeed` memanggil `SkinFeed.Build`. Kalau hasilnya false, bar biasa yang dibuat
- Di 5v5, nama di kill orang lain tetap memakai warna timnya
- `FeedMotion.Hide` menulis attribute `Hidden` supaya animasi bar berhenti saat memudar, dan garis tepi teks ikut memudar
- Jangan memakai `ScaleType.Slice` untuk bar-nya: tepi miringnya jadi patah
- Gambar di akun grup: nama depannya "V5 Feed". Cadangan: `ServerStorage.Cadangan_SebelumKillFeedSkin` di kedua tempat
- Dites di Studio: semua bar di Test Fire, FFA dua pemain (simulator iPhone 17 Pro, Galaxy A16, iPad 10), dan Test Ingame 5v5: kill beneran LAST JUDGMENT ke bot di layar PC, empat tema lewat remote KillFeed di simulator Galaxy A16 dan iPhone 17 Pro. Belum dites: HP asli, kill dengan jari di HP, 5v5 dengan pemain asli. Catatan: nama korban GRIMLIGHT agak redup di HP (TextTransparency di SkinFeed)

## 2027-01-02: Admin menu bisa memberi dan menghapus skin; harga Collector disiapkan (Test Fire dan Test Ingame)

- Admin menu (tombol `;`) punya tab SKINS di halaman PLAYERS. Pilih pemain, pilih rarity, lalu GIVE atau REMOVE satu per satu, atau GIVE ALL / REMOVE ALL. Menghapus dan "ALL" harus ditekan dua kali
- Bisa untuk pemain yang offline: skinnya masuk saat ia login. Semua tindakan tercatat di LOG
- Hanya jabatan Owner (pemilik grup dan Co Owner), karena termasuk skin yang dijual Robux. Diatur di `Config/Admin`, `Skins`
- Skin yang dihapus ikut dilepas dari senjata. Senjata yang sedang dipegang baru berubah setelah respawn atau ganti senjata
- Script: `Services/Admin` (`actions.Skins`), `AdminData` (`Messages.AdminSkins`), `ServerStorage.AdminMenu`, `Config/Admin`. Cadangan: `ServerStorage.Cadangan_SebelumAdminSkin` di kedua tempat
- `Config/Shop`: harga Collector di `PRICES` (rifle 499, pistol 299 Robux) dan id Developer Product di `PRODUCTS`. BELUM bisa dibeli: produknya belum dibuat, jadi id-nya masih 0 dan tombolnya COMING SOON
- Studio memakai data terpisah dari game asli. Skin yang diberikan saat Play di Studio tidak masuk ke akun di game asli

## 2027-01-02: Suara tembak dan reload Collector kembali ke bawaan (Test Fire dan Test Ingame)

- `ReplicatedStorage.SkinFx`: suara khusus tembak dan reload dihapus untuk keempat skin Collector. Yang terdengar sekarang hanya suara bawaan senjatanya. Suara efek kill tetap
- `Controllers.Weapon`: `SkinFx.Reload` tidak lagi menerima waktu mengunci, karena hanya dipakai untuk suara itu

## 2027-01-02: Efek semua skin Collector (Test Fire dan Test Ingame)

- Efek REBIRTH disalin ke Test Ingame, dan tiga Collector lain sekarang punya efek sendiri:
  - GRIMLIGHT (Wraith, Viper): kilatan api arwah. Kill: arwah korban tercabut lalu tersedot ke lentera senjata pembunuh, badannya jatuh gelap
  - APEX (Bastion, Raptor): kilatan cakar dan taring. Kill: kepala predator menerobos tanah, menutup sekali gigit, lalu tenggelam
  - LAST JUDGMENT (Warden, Talon): kilatan salib cahaya. Kill: pilar cahaya jatuh, korban terangkat jadi emas, lalu pecah
  - Reload ketiganya tanpa mengganti magazen dengan tangan, sama seperti REBIRTH. Lama reload dan damage tidak berubah
- `ReplicatedStorage.SkinFx` ditulis ulang dan SAMA di kedua tempat: tampilan per skin di `STYLES`, efek kill satu fungsi per tema di `KILLS`. Model `Jaw` di dalamnya = rahang APEX
- Attribute `KilledWith` sekarang berisi `<Id skin>|<UserId pembunuh>|<waktu>`
- `Combat`, `Controllers.Weapon`, `Holster`, dan `SkinFx` sudah SAMA lagi di kedua tempat. Catatan "sementara berbeda" di entri di bawah sudah tidak berlaku
- PENTING: di Test Ingame, `Combat` dan `Holster` sempat kembali ke versi sebelum skin baru (isinya persis sama dengan cadangan lama), sehingga skin tidak tampil. Sudah dipasang lagi. Jangan Undo atau menyimpan tab script lama dari sebelum 2 Januari. Tanda versi benar: di `Combat` ada `NewWeapon`, bukan `PaintWeapon`
- Dites di Studio memakai boneka. Belum dites: HP, lawan pemain sungguhan
- Cadangan: `ServerStorage.Cadangan_SebelumEfekSkin` di kedua tempat

## 2027-01-02: Efek skin REBIRTH (efek: Test Fire saja; nyala baru: Test Fire dan Test Ingame)

- Nyala REBIRTH dikurangi: hanya bagian api yang menyala, bukan seluruh senjata. Tekstur baru di `WeaponSkins.RifleRebirth` dan `CobraRebirth` (aset grup "V5 Skin T5"), di kedua tempat
- `ReplicatedStorage.SkinFx` (baru, client saja, hanya tampilan): kilatan bulu api, jejak peluru berbara, nyala yang makin terang selama menembak, reload tanpa magazen (terbakar lalu terbentuk lagi di tempat), dan efek kill (korban terbakar dari kaki ke kepala, lalu phoenix terbang). Damage dan lama reload tidak berubah
- Skin Collector lain: tambah satu tabel di `STYLES` dalam `SkinFx`. Key-nya akhiran Id skin, misalnya `Rebirth`. Waktu efek kill di `KILL`. Di layar sentuh partikelnya setengah (`TOUCH_AMOUNT`)
- `Simulation.Combat`: `NewWeapon` menulis attribute `Skin` di model senjata Collector/Legendary. `damageTarget` menulis attribute `KilledWith` (Id skin pembunuh) di HumanoidRootPart korban sebelum darahnya jadi 0
- `Controllers.Weapon`: tembakan dan reload bertanya dulu ke `SkinFx`. Senjata tanpa efek memakai kilatan, jejak, dan reload yang lama
- SEMENTARA `Combat` dan `Controllers.Weapon` BERBEDA antara Test Fire dan Test Ingame, karena efeknya baru di Test Fire. Jangan menyalin versi Test Ingame ke Test Fire. Kalau efeknya dipasang di Test Ingame, salin `SkinFx` dan perubahan kedua script ini
- Dites di Studio: tembak (Rifle, Cobra), reload Rifle, reload dibatalkan dengan ganti senjata, kill boneka. Belum dites: HP, lawan pemain sungguhan
- Cadangan: `ServerStorage.Cadangan_SebelumEfekSkin` di kedua tempat

## 2027-01-02: Epic digambar ulang dan nyalanya berdenyut (Test Fire dan Test Ingame)

- Tekstur baru untuk VENOMLINE (racun hijau menetes), RAZORWING (sayap ungu bertepi pink), dan BLOODCLAW (robekan cakar membara). GHOST INK tidak berubah. Id, rarity, dan kepemilikan tetap
- `Controllers.SkinGlow` (baru): nyala semua Epic naik turun pelan. Yang ikut adalah `SurfaceAppearance` bertag `SkinPulse` di `ReplicatedStorage.WeaponSkins`. Kecepatan dan terangnya di `PERIOD`, `LOW`, `HIGH`. Yang jauh dari kamera dilewati supaya ringan
- Aset di akun grup: "V5 Skin T4 Epic". Tekstur lama: `ServerStorage.Cadangan_SebelumSkinBaru.EpicLama` di kedua tempat

## 2027-01-02: Skin senjata baru, 40 skin (Test Fire dan Test Ingame)

- Skin contoh (Gold, Crimson, Ice, Toxic) dibuang, termasuk untuk pisau dan mobil. Pisau dan mobil belum punya skin pengganti.
- Diganti 20 bundel buatan sendiri (tiap bundel = satu rifle dan satu pistol, didapat satuan): Common DUSTBITE, CELLBLOCK, OVERGROWN, HIGH TIDE; Rare KOI POND, VECTOR, HOT ROD, MOONBLOOM; Epic VENOMLINE, RAZORWING, BLOODCLAW, GHOST INK; Legendary SERPENT KING, IRON VERDICT, SIEGEBREAKER, SOULBURN; Collector REBIRTH, LAST JUDGMENT, APEX, GRIMLIGHT.
- Common sampai Legendary dari box coins. Collector hanya Robux, tombolnya COMING SOON sampai `Robux` dan `ProductId` diisi di `Config/Shop`.
- Cara kerja baru: dulu skin hanya mengecat senjata satu warna. Sekarang tampilannya ada di `ReplicatedStorage.WeaponSkins`, namanya sama dengan Id di `Config/Shop`. Isinya `SurfaceAppearance` (ganti tekstur) atau `Model` (bentuk berubah).
- Membuat model senjata selalu lewat `Combat.NewWeapon(nama, skin)`; skin pemain dibaca lewat `Combat.WeaponSkin`. `Combat.PaintWeapon` dihapus.
- `WeaponSkins`, `Config/Shop`, `Combat`, dan `Holster` harus sama di kedua tempat. Jangan mengganti nama part di dalam Model skin, karena dipakai animasi reload.
- Belum ada: animasi reload, kilatan, dan suara khusus Legendary; efek kill Collector.
- Aset ada di akun grup, nama depannya "V5 Skin". Cadangan: `ServerStorage.Cadangan_SebelumSkinBaru` di kedua tempat.

## 2027-01-02: Bar darah bawaan Roblox dimatikan (Test Fire dan Test Ingame)

- `Controllers.CoreUi`: "Health" ditambahkan ke daftar tampilan bawaan yang dimatikan. Bar hijau di kanan atas tidak muncul lagi; darah tetap ada di HUD sendiri

## 2027-01-02: Cek responsif semua menu dan HUD (Test Fire dan Test Ingame)

- `ReplicatedStorage.Interface.Fit` (kedua place): di layar sentuh, batas ukuran minimum ikut ukuran layar. Dulu batasnya tetap, jadi skor, layar mati, banner, undangan, dan notif berbeda perbandingannya di tiap HP dan kekecilan di iPad. PC tidak berubah
- FFA: ketuk papan skor di atas untuk membuka LEADERBOARD (di PC tetap TAB), ketuk di mana saja untuk menutup
- Papan skor lengkap FFA dan match dikecilkan di HP supaya muat
- Layar akhir FFA di HP: hitung mundur pindah ke bawah, tidak lagi menimpa baris level
- Tulisan kill (ELIMINATED) di HP naik sedikit, tidak menempel ke kartu senjata
- Tombol JUMP disembunyikan saat mati dan di layar akhir
- `TouchHud.Text` (baru): tulisan kecil diperbesar di layar sentuh. Dipakai di DROP RATES (shop) dan tulisan level di tab RANKED
- Cadangan: `ServerStorage.Cadangan_SebelumCekResponsif` di kedua place
- Dites di simulator: Samsung A16 (semua menu dan HUD), iPhone 7 dan iPad Pro (lobby, match, sebagian FFA), PC 1080p (lobby). Belum dites: HP asli, match Ranked sungguhan, undangan party dari pemain lain, crew yang sudah ada anggotanya

## 2027-01-02: Ukuran kotak koin di HP dan tablet (Test Fire)

- Masalah: kotak koin di Lobby mentok di skala minimum, jadi ukurannya tetap di semua HP. Di layar kecil kelihatan besar, di iPad kekecilan
- `Controllers.LobbyPanels`: `TouchHud.Resize(wallet, 0.4, ...)`. Sekarang selalu 87% dari tinggi kartu pemain. Tampilan PC tidak berubah
- `ReplicatedStorage.TouchHud` (Test Fire dan Test Ingame): `Resize` diperbaiki, ukuran PC tidak lagi nyangkut kecil saat berpindah dari layar sentuh
- Dites di simulator: iPhone 7, iPhone 16 Pro Max, Galaxy S25 Ultra, Galaxy A16, iPad Pro, dan PC 1080p. HUD match di Test Ingame dicek lagi di Galaxy A16. Belum dites: HP asli

## 2027-01-02: Menu lobby HP pindah ke bawah (Test Fire)

Hanya untuk layar sentuh; tampilan PC tidak berubah.

- SKINS, CREW, INVITE, dan REPORT jadi satu strip di bawah layar, menempel ke PLAY dan tidak masuk ke bawah analog. SHOP, DAILY, dan QUESTS tetap di kiri
- PLAY di HP lebih besar dan sampai ke pojok layar. Penanda antre dan CANCEL tetap ada di tombol itu. Di shooting range dan FFA tombolnya masih yang lama
- `Controllers.LobbyPanels`: pilihan menu yang ada di strip diatur di tabel `DOCK`. Tombolnya tetap yang sama dengan PC, hanya dipindah
- `Controllers.PlayMenu`: gui `LobbyPlay` (baru) untuk PLAY di HP. `DOCK_RIGHT` harus sama dengan yang di `LobbyPanels`
- `Controllers.PartyMenu` dan `ReplicatedStorage.TouchHud`: party, CROUCH, dan JUMP dihitung dari tepi bawah layar (`TouchHud.BottomInset`, baru). `TouchHud` juga disalin ke Test Ingame
- Jumlah pemain di INVITE tidak tampil di HP
- Cadangan: `ServerStorage.Cadangan_SebelumMenuBawahHP`. Preview yang disetujui: `hp/lobby-bawah-preview.html`
- Dites di simulator Samsung A16 (semua tombol ditekan), iPhone 7, iPad Pro, dan PC. Belum dites: HP asli, dan `TouchHud` baru di Test Ingame

## 2027-01-02: Bar progres reload, heal, dan vest dikecilkan di HP (Test Fire dan Test Ingame)

- `Controllers.HUD` di kedua place: `TouchHud.Resize(progress, 0.28)`, skalanya sama dengan bar darah. Lebarnya turun sekitar 40%. Mau diubah lagi: ganti angka 0.28 di kedua place
- Tampilan PC tidak berubah. Cadangan: `HUD_SebelumBarProgres` di `ServerStorage.Cadangan_SebelumHudHP`
- Dites di simulator Samsung A16 di FFA (bar vest). Test Ingame memakai kode yang sama, belum dilihat di sana

## 2027-01-02: Kill feed tampil di HP (Test Fire dan Test Ingame)

Hanya untuk layar sentuh; tampilan PC tidak berubah.

- Kill feed di kanan atas sekarang muncul di HP. Casual dan Ranked: `Controllers.RoundHud` (Test Ingame). FFA: `Controllers.FFAHud` (Test Fire). Ukurannya pas di atas tombol AIM dan MARK
- `Controllers.QueueHud` (Test Fire): penanda antre saat main FFA pindah ke kiri di HP, supaya tidak menimpa kill feed. Layar ACCEPT Ranked dikecilkan di HP
- Cadangan: `ServerStorage.Cadangan_SebelumHudHP` di kedua place
- Dites di simulator Samsung A16: match lawan bot, FFA sendirian, dan layar ACCEPT tiruan. Belum dites: HP asli dan match Ranked sungguhan

## 2027-01-02: Tombol WEAPONS di HP jadi kotak bergambar senjata (Test Fire dan Test Ingame)

- `TouchHud.WeaponsTab` (baru): bentuknya sama dengan LEAVE, isinya hanya gambar senjata. Dipakai `Controllers.TestWeaponMenu`
- Test Ingame: menempel di peta, di bawah LEAVE, hanya tampil di fase persiapan. Test Fire: di bawah kartu pemain atau tombol LOBBY
- Tombol WEAPONS versi PC tidak berubah

## 2027-01-02: HUD HP dan tablet baru (Test Fire dan Test Ingame)

Hanya untuk layar sentuh; tampilan PC tidak berubah. Layar sekarang dikunci ke posisi tidur (`StarterGui.ScreenOrientation`).

- `ReplicatedStorage.TouchHud` (baru, kodenya sama di kedua place): letak dan gambar semua tombol sentuh. **Mengubah posisi atau ukuran tombol cukup di tabel `ROUND`**, lalu salin ke place satunya. Salinan di repo: `hp/TouchHud.lua`
- Perang: tombol bulat dengan ikon dan tulisan, FIRE kedua di kiri, kartu secondary dan primary di atas bar darah, KNIFE, VEST, dan HEAL di sampingnya. Panel senjata PC disembunyikan di HP
- FIRE mengikuti jari sampai diangkat, jadi tetap menembak saat jari bergeser membidik
- JUMP memakai tombol bawaan Roblox yang dipindah dan digambar ulang
- Test Ingame: `Controllers.HUD`, `Zone` (peta lebih kecil), `LeaveMenu` (menempel di peta), `Mark`, `TestWeaponMenu` (WEAPONS pindah ke samping peta)
- Test Fire: `Controllers.HUD`, `LobbyPanels` (menu satu kolom seperti PC), `PlayMenu`, `PartyMenu` (party sekarang tampil di HP), `TestWeaponMenu`
- `TouchHud.Resize(object, skala, posisi)`: mengecilkan HUD lain khusus di layar sentuh
- Ikon: asset 110158169228964, dibuat `hp/icons.js`. Preview yang disetujui: `hp/hp-preview.html`
- Cadangan: `ServerStorage.Cadangan_SebelumHudHP` di kedua place
- Dites di simulator Samsung A16 (lobby, shooting range, FFA, match, mobil) dan iPad Pro. Belum dites: HP asli, tombol ACCEPT Ranked, dan menu lain (Skins, Shop, Crew) di HP

## 2027-01-02: Report pemain dan report lainnya (Test Fire)

- Match History: di papan skor match milik sendiri, tiap baris selain diri sendiri punya bendera merah. Tekan barisnya untuk report. Bot juga punya bendera
- Lobby: tombol REPORT (R) di bawah INVITE, isinya BUG, PURCHASE, IDEA, dan PLAYER (pemain di server itu)
- Menu admin: halaman REPORTS untuk semua jabatan admin. Report pemain yang sama digabung; bisa buka pemainnya, buka form ban, atau tandai selesai
- Report tidak pernah menghukum otomatis

Skrip:

- `ReplicatedStorage.Config.Report` (baru): alasan, batas 5 report per hari, panjang tulisan
- `ServerScriptService.Services.Report` (baru): memeriksa dan menerima report. Orang yang sama hanya bisa di-report sekali per match, atau sekali per hari dari Lobby
- `ServerScriptService.ReportData` (baru): penyimpanan di DataStore "Reports" dan kiriman ke Discord. Report untuk bot digabung jadi satu baris BOTS dan tidak dikirim ke Discord
- `Controllers.ReportMenu` dan modul `PlayerForm` di dalamnya (baru); `LobbyPanels`, `MatchHistory`, `Services.Admin`, `AdminData`, `PlayerData` (`Reports`), dan `ServerStorage.AdminMenu` diubah
- Discord: pakai secret `ReportWebhook`; kalau tidak ada, pakai `AdminLogWebhook`. Jangan menulis alamat webhook di script atau di repo ini
- Test Ingame belum diubah: menu admin di sana belum punya halaman REPORTS. Jangan menyalin `AdminMenu`, `Services.Admin`, `AdminData`, atau `PlayerData` dari sana ke sini
- Cadangan: `ServerStorage.Cadangan_SebelumReport`. Preview: `report/report-preview.html`
- Dites di Studio sendirian dengan match tiruan, juga 11 kiriman palsu (semua ditolak). Belum dites: kiriman ke Discord, report antar pemain di Lobby, dan layar HP

## 2027-01-02: Isi semua menu Lobby memakai shadow (Test Fire)

Hanya tampilan; isi dan fungsi menu tidak berubah.

- Kartu, baris, panel, dan tombol utama memakai `Interface.Raised` (garis tepi dan shadow) dan tidak lagi tembus pandang, di:
  - `Controllers.LobbyPanels`: Skins, Daily, Quests, Get Coins, Profile
  - `Controllers.CrewMenu`: semua halaman. Baris daftar sedikit lebih tinggi supaya shadow-nya muat
  - `Controllers.MatchHistory`: daftar match dan papan skor
  - `Controllers.TestWeaponMenu`: pilihan senjata di shooting range
- Sengaja tetap datar: pilihan warna dan logo crew, lambang crew, dan bar progres
- `Interface.Raised` membuat dua objek: tombolnya dan `<Nama>Edge` di sebelahnya. Edge ikut `Visible` dan `Position`, tapi tidak ikut `Size`, `Transparency`, atau `Destroy`
- Cadangan: `ServerStorage.Cadangan_SebelumShadowMenu`
- Dites di Studio; isi Crew dan Match History dites dengan data tiruan. Belum dites: layar HP, halaman profil anggota crew, daftar INVITE dan REQUESTS

## 2027-01-02: Tulisan kecil di bawah detik antre (Test Fire)

- `ReplicatedStorage.Config.QueueLines` (baru): daftar tulisan bertema gengster yang berganti tiap 4 detik. Tambah atau ganti tulisan cukup di `LINES`, paling panjang sekitar 24 huruf
- Dipakai `PlayMenu.QueueFace` (tombol PLAY dan START) dan `QueueHud` (kanan atas)

## 2027-01-02: START jadi detik, dan penanda antre hanya detik (Test Fire)

- `Controllers.PartyMenu`: selama antre tombol START menjadi detik dan CANCEL, dengan transisi yang sama seperti PLAY (`PlayMenu.QueueFace`). Layar party tidak lagi tertutup sendiri saat antre; BACK menutupnya dan antrean tetap jalan
- Mode tidak bisa diganti selama antre ("LEAVE THE QUEUE FIRST")
- Penanda antre di START, PLAY, dan kanan atas (`QueueHud`) hanya menampilkan detik dan CANCEL. Tulisan SEARCHING, mode, dan jumlah pemain di antrean dihapus
- START, BACK, LEAVE PARTY, ROBLOX FRIENDS, dan tab mode memakai shadow (`Interface.Raised`)
- Cadangan: `ServerStorage.Cadangan_SebelumDetikDiStart`
- Dites sendirian di Studio. Belum dites: party beberapa pemain, Ranked, match sungguhan, dan layar HP

## 2027-01-02: Antrean pindah ke tombol PLAY di Lobby (Test Fire)

- `Controllers.PlayMenu.QueueFace` (modul baru): selama antre tombol PLAY disapu warna gelap, lalu menampilkan SEARCHING, detik, jumlah pemain, dan CANCEL. Match ketemu: kuning, MATCH FOUND. Dibatalkan: menyapu balik ke PLAY. Lama transisi: `TIME`
- `Controllers.PlayMenu`: memakai modul itu, dan dua garis kuning berkedip bergantian selama mencari
- `Controllers.QueueHud`: penanda di kanan atas hanya tampil di shooting range, arena FFA, dan saat menu terbuka. Layar ACCEPT untuk Ranked tidak berubah
- Klik bagian detik membuka layar party; yang membatalkan hanya CANCEL dan Backspace
- Cadangan: `ServerStorage.Cadangan_SebelumAntreanDiPlay`
- Dites di Studio sendirian; MATCH FOUND dan arena FFA dites dengan attribute buatan. Belum dites: match sungguhan, party beberapa pemain, Ranked, dan layar HP

## 2027-01-02: Percikan tembakan realistis (Test Fire dan Test Ingame)

- `ReplicatedStorage.MuzzleFlash` (baru, sama persis di kedua place): kilatan, lidah api, percikan kecil, asap, dan cahaya di moncong. Menggantikan kotak neon di `Controllers.Weapon`
- Besar api tiap senjata di `SIZES`: rifle 1, pistol sekitar 0,7, Wraith 0,35 karena peredam. Jumlah percikan, asap, dan cahaya di `STYLE`
- Gambarnya di `senjata/percikan/`, dibuat `tex.py`
- Jangan pakai tabel weak dengan kunci Instance untuk menyimpan efeknya: efek jadi dibuat ulang tiap peluru dan menumpuk
- Entri "Hentakan senjata ke belakang, jongkok diam" di bawah sekarang juga sudah ada di Test Ingame
- Ide untuk skin nanti (petir, cat graffiti, hujan duit, tengkorak api, energi): `senjata/percikan/percikan-*.html`
- Cadangan: `ServerStorage.Cadangan_SebelumPercikan` (Test Fire), `Cadangan_SebelumHentakanDanPercikan` (Test Ingame)
- Dites di match dengan bot: 331 tembakan, satu efek per moncong. Belum dites: HP, dan jongkok di Test Ingame

## 2027-01-02: Hentakan senjata ke belakang, jongkok diam (Test Fire, lalu Test Ingame)

Hanya tampilan. Recoil yang menaikkan bidikan (`RecoilVertical`), damage, dan arah peluru tidak berubah.

- `Simulation.Combat`: `KICK_PITCH` 2 -> 0 (badan tidak mendongak tiap peluru) dan `KICK_LEVEL` baru (klip Kick diturunkan supaya moncong tetap datar; rifle 2, pistol 6,5 derajat). Moncong naik per peluru: rifle 3,3 -> 0,4 derajat, pistol -> 0,4
- `Controllers.Weapon`: `KICK_ANGLE` 0,7 -> 0, `KICK_BACK` 0,04 -> 0,1 studs. Hentakan kurang terasa: naikkan `KICK_BACK`
- `Simulation.Combat`: saat jongkok, klip `CrouchIdle` dan pose `...Ready` berhenti di awal klip. Ayunan laras saat jongkok: 22 -> 0 derajat
- `Controllers.Body`: saat jongkok tidak ada goyangan badan dan napas (`crouched`)
- Cadangan: `ServerStorage.Cadangan_SebelumHentakan`
- Sudah disalin ke Test Ingame bersama percikan tembakan
- Dites di shooting range dengan Rifle dan Cobra. Belum dites: senjata lain, menembak sambil jongkok, pisau sambil jongkok, dan tampilan pemain lain

## 2027-01-02: Kartu party jadi panji gantung (Test Fire)

Menggantikan kartu miring di layar party, termasuk entri "Kartu pemain di layar party" di bawah.

- `Controllers.PartyMenu`: lima panji menggantung dari pipa, ujung bawahnya lancip. Ketua di tengah, lebih besar, bingkai kuning. Urutan isi: status, avatar, sabuk nama, logo rank, lalu level di ujung lancip
- Sabuk kuning = diri sendiri, putih = pemain lain
- Ukuran dan warnanya di atas script: `CARD_STEP`, `CARD_WIDTH`, `CARD_HEIGHT`, `CARD_TIP`, `MEMBER_SCALE`, `CLOTH`. Bentuknya dibuat `makePennant`
- Cadangan kartu miring: `ServerStorage.Cadangan_SebelumPanjiParty`
- Sudah dites dengan data palsu (1 dan 3 anggota). Belum dites: party sungguhan berisi beberapa pemain, tombol REMOVE, dan layar HP

## 2027-01-02: Kartu pemain di layar party (Test Fire)

- `Controllers.PartyMenu`: nama pemain di atas sabuk kuning dengan shadow (`Belt`) dan letaknya lebih atas; logo rank pindah ke tengah di bawah nama, lalu level. Avatar sedikit lebih kecil
- Nama semua anggota sekarang hitam di atas kuning. Sebelumnya nama sendiri kuning dan nama orang lain putih
- Belum dites: party berisi lebih dari satu orang

## 2027-01-02: Tab "ROBUX SKINS" di Shop jadi "COLLECTOR" (Test Fire)

- `Controllers.ShopMenu`: hanya nama tab yang tampil. Isinya tetap skin yang dijual Robux dari `Config.Shop`

## 2027-01-02: Shadow di HUD Lobby, gaya menu Shop (Test Fire)

- `ReplicatedStorage.Interface`: fungsi baru `Interface.Raised` = `Interface.Plate` dengan garis tepi dan shadow gelap di bawahnya, serta warna `Colors.Edge`. Tebalnya diatur lewat `EDGE` dan `DROP` di atas fungsi itu
- Dipakai di `Controllers.PlayMenu` (kartu pemain, PLAY, ALT), `LobbyPanels` (coins, daftar menu, kartu Shop dan quest), `PartyMenu` (slot party, pop up undangan), `QueueHud`, `TestWeaponMenu` (tombol WEAPONS), dan `ShopMenu`
- Panel di HUD itu sekarang tidak tembus pandang. Jarak baris menu kiri 64 -> 76, dan kotak coins lebih lebar supaya angka panjang muat
- Cadangan: `ServerStorage.Cadangan_SebelumShadowLobby`
- Belum diubah: isi menu Skins, Crew, Daily, Profile, dan Party, serta HUD FFA dan Test Ingame
- Belum dites: layar HP, HUD antrean, dan tombol WEAPONS di shooting range

## 2027-01-02: Shop jadi box gacha dan skin Robux (Test Fire)

Beli skin langsung pakai coins dihapus. Skin sekarang dari box (coins) atau tab Robux. Memasang skin tetap di menu Skins.

- `ReplicatedStorage.Config.Boxes` (baru): harga, rate, dan isi box, serta coins pengganti duplikat. Jumlah rate tiap box harus 100; kalau tidak, box itu tertutup dan ada peringatan di Output
- `ReplicatedStorage.Config.Shop`: `Price` diganti `Rarity`. Skin yang dijual Robux memakai `{ Robux = harga, ProductId = id }`; `RobuxOnly = true` = tidak keluar dari box. Cara mengganti skin ada di atas file
- `Services.Economy`: aksi `Box` mengundi di server dan `Robux` membuka jendela beli; aksi `Skin` hanya memasang atau melepas. Box tertutup di wilayah yang melarang paid random item (`PolicyService`)
- `Services.Purchases` (baru): satu-satunya `ProcessReceipt` di game. Paket coins nanti ditambahkan di sini juga
- `ServerScriptService.PlayerData`: field `Purchases` dan fungsi `SavePurchase`
- `Controllers.ShopMenu` ditulis ulang; box 3D dan gerakannya di modul `ShopMenu.BoxStage`
- `Controllers.LobbyPanels`: kartu sorotan menampilkan rarity, bukan harga
- `ReplicatedStorage.GachaModels` (baru): mesh box dari asset 129532192249582, filenya `shop/GachaBoxes2.glb`. Asset 82345802317315 warnanya salah dan tidak dipakai
- Cadangan script lama: `ServerStorage.Cadangan_SebelumGacha`
- Belum dites: pembelian Robux sungguhan (belum ada Developer Product, `ProductId` masih 0), wilayah yang melarang box, dan layar HP
- Test Ingame tidak diubah. Kalau skin diganti, salin `Config.Shop` ke sana juga, karena warna skin di match dibaca dari file itu

## 2026-12-30: Heal dan vest dengan tangan kosong

- Aturan: selama heal atau vest tidak bisa memegang senjata. Tombol 1-3, tembak, atau bidik membatalkannya dan mengeluarkan senjata. Selesai atau batal lewat tombol 4/5: senjata sebelumnya dipegang lagi
- `Simulation.Combat` (Test Fire dan Test Ingame): senjata sebelumnya diingat di attribute `ItemSlot` pada Humanoid; `BUTTON_BITS` bertambah `FireAction` dan `AimAction`
- `Controllers.ItemUse` (baru, sama di kedua place): tangan kanan membalut lengan kiri saat heal; rompi dipakai lewat kepala, talinya ditarik, lalu ditepuk. Tampil untuk semua pemain dan bot, kecuali di mobil
- `ServerScriptService.Bots` (Test Ingame): bot tidak mengambil senjata selama heal atau vest

## 2026-12-30: Animasi kill feed "Hentak"

- `ReplicatedStorage.FeedMotion` (baru, sama persis di Test Fire dan Test Ingame): baris baru muncul besar lalu menghantam ke ukuran asli dengan kilat putih dan senjata tersentak; baris lama bergeser halus; baris yang habis waktunya mengecil dan memudar
- `Controllers.RoundHud` (Test Ingame) dan `Controllers.FFAHud` (Test Fire) memakai modul itu di `layoutFeed`, `addFeed`, dan `clearFeed`
- Setelan ada di bagian atas modul (`START_SCALE`, `HIT_TIME`, `FLASH_OWN`, `FLASH_OTHER`, `KICK_PIXELS`). Kalau diubah di satu place, salin ke place satunya

## 2026-12-30: Mobil ngadet, tenggelam, dan terbang saat naik bersama bot (sudah diperbaiki)

Penyebab: badan bot dibuat tidak ditebak client (perbaikan getar sebelumnya). Begitu bot duduk, seluruh mobil ikut tidak ditebak: beku di layar, lalu meloncat sampai 69 studs.

- `Controllers.Prediction`: hanya `Turn` dan `Glide` yang tidak ditebak. Selama kita di mobil, badan orang lain tidak bertabrakan dengan mobil di client
- `Simulation.Vehicle`: mobil dalam `BOARD_RANGE` (35 studs) selalu ditebak, termasuk yang disetir bot
- Aturan: jangan memakai `PredictionMode.Off` pada part yang bisa menyatu dengan mobil
- Sisa salah tebak di dekat mobil bot sekitar 5 per detik, karena setir bot baru diketahui client setelah server

## 2026-12-30: Suspensi dan belokan mobil di Test Ingame

Penyebab goyang: roda fisik di atas `SpringConstraint` bergetar halus 17 kali per detik walau jalannya rata. Goyang badan di laju penuh 0,087 -> 0,000 rad/detik; salah tebak saat menyetir di kota 1-3 -> 0 per detik.

- `Simulation.Vehicle`: suspensi dihitung di kode (`SUSPENSION`, `Spherecast` per roda), badan dan roda satu benda padat, gaya tetap `Lift` menahan berat mobil
- `Simulation.Vehicle`: belok dihitung per gandar depan dan belakang; ada selip kecil, badan miring, dan melebar kalau terlalu kencang (`SIDE_GRIP`, `FRONT_GRIP`, `REAR_GRIP`, `PEDAL_GRIP`, `WEIGHT_SHIFT`, `HEAVY_STEER`, `FORCE_HEIGHT`)
- `Controllers.Vehicle`: `DrawWheels` menggambar roda naik-turun, berbelok, dan berputar; roda fisiknya diam
- `ServerStorage.Vehicles` Sport dan Sedan: `Pegas*` dan `Roda*` dihapus, ban dan pelek memakai Weld `Putar` dengan attribute `Rest`
- `Config.Vehicles`: `SteerReturnSpeed` 7 -> 6
- Cara menyetel dan membuat mobil baru: `ServerStorage.CATATAN_PERUBAHAN_BACA_DULU`. Cadangan: `ServerStorage.Cadangan_SebelumBanDanBelok`
- Belum dites: main online dengan ping sebenarnya, dan ban pecah dengan suspensi baru

## 2026-12-30: Getaran layar dan mobil di Test Ingame

Penyebab: client salah menebak simulasi server (Server Authority), lalu mengulang seluruh simulasi. Salah tebak per detik di Studio: diam di dekat bot 9 -> 0, jalan kaki 3 -> 2, menyetir 19 -> 1-3.

- `Controllers.Prediction` (baru): bot dan pemain lain tidak ditebak client, karena keputusan geraknya hanya ada di server
- `Simulation.Vehicle`: tenaga mobil memakai `ApplyImpulseAtPosition` dan `ApplyAngularImpulse`; `DriveForce` dan `DriveTorque` dihapus. Penanda mobil siap disimulasikan sekarang attachment `DrivePoint`
- `Simulation.Vehicle`: attribute `Input` ditulis client juga, putaran roda dibulatkan, dan mobil yang disetir orang lain tidak ditebak saat kita jalan kaki
- `Controllers.Camera`: `steadyPosition` meredam loncatan (`SETTLE_WALK`, `SETTLE_CAR`, `MAX_LAG_WALK`, `MAX_LAG_CAR`)
- `ServerStorage.Vehicles` Sport dan Sedan: pegas 21000 -> 14000, redaman 1200 -> 1100, `FreeLength` +0,22, jarak main roda 0,32 -> 0,5 studs; tinggi mobil tetap
- Catatan lengkap di dalam place: `ServerStorage.CATATAN_PERUBAHAN_BACA_DULU`. Di kode, cari `CATATAN (getar`
- Cadangan: `ServerStorage.Cadangan_SebelumPerbaikanGetar`
- Aturan: di dalam simulasi jangan menulis properti atau attribute yang berubah tiap langkah kecuali client dan server menghitung angka yang persis sama
- Belum dites: main online dengan ping sebenarnya, dua pemain asli, dan jadi penumpang di mobil bot

## 2026-12-30: Papan skor FFA menempel ke atas

- `Controllers.FFAHud` (Test Fire): papan skor dan banner di bawahnya pindah ke ScreenGui `FFAScore` yang menempel ke tepi atas layar, sama seperti `RoundScore` di Test Ingame

## 2026-12-29: Bekas tembakan

- `Controllers.BulletImpact` (baru, sama persis di Test Fire dan Test Ingame): lubang peluru, debu, serpihan, dan percikan. Hanya tampilan di client, membaca `ShotCount`/`ShotAt`
- Bahan: beton, besi, kayu, kaca (10 gambar milik grup, ID di `KINDS`). Bahan dipilih dari nama collider (`BY_NAME`); yang tidak tertulis dianggap beton. Sofa, karung pasir, ban, dan mobil hanya debu/percikan tanpa lubang
- Kaca jendela di map kota: `StringValue` `KacaPeta` di dalam tiap map di `ServerStorage.Maps` (KotaV5, Pantai, PusatKota, Bukit) berisi kotak jendela relatif terhadap pivot map. Kalau jendela map diubah, data ini harus dibuat ulang
- Lubang mulai memudar setelah 10 detik dan hilang di detik ke-12, maksimal 120 sekaligus (`LIFE`, `MAX_HOLES`)

## 2026-12-29: Suara peluru lewat

- `Controllers.BulletFlyby` (baru, sama persis di Test Fire dan Test Ingame): peluru musuh yang lewat kurang dari 12 studs dari kepala berbunyi dari arahnya, makin dekat makin keras (`rbxassetid://71781011660623`, milik grup; file dari pemilik game)
- Tidak berbunyi untuk peluru rekan setim, yang mengenai kita, dan yang tertahan tembok sebelum sampai
- Keras, jarak, dan variasi nada ada di bagian atas script (`VOLUME`, `RANGE`, `PITCH`)

## 2026-12-29: Crosshair, hitmark, dan angka damage

- `ReplicatedStorage.Reticle` (baru, sama persis di Test Fire dan Test Ingame): crosshair "Siku" yang melebar saat menembak dan merah saat mengarah ke musuh; hitmark biru (vest), putih (badan), kuning (kepala), merah (kill); angka damage dijumlahkan selama tembakan beruntun
- `Controllers.HUD` memanggilnya tiap frame; tanda X kill lama di `FFAHud` dan `RoundHud` diganti `Reticle.Kill()`
- Ukuran ada di bagian atas `Reticle` (`ARM`, `GAP`, `NUMBER_SIZE`, `STYLES`); gambar `rbxassetid://120386270151373`, milik grup

## 2026-12-29: Tulisan ronde tidak pecah lagi

- `Controllers.RoundHud` (Test Ingame): 3 2 1, FIGHT, dan ROUND WON / LOST / DRAW memakai gambar (`rbxassetid://116985428463648`, milik grup, Roboto Condensed 800 italic), karena huruf Roblox dibatasi ukuran 100

## 2026-12-29: Awal ronde 5v5

- `Controllers.RoundHud` (Test Ingame): GET READY diganti sabuk tipis berisi nomor ronde dan skor (muncul setelah menu senjata ditutup), petunjuk kecil dengan garis waktu di bawah papan skor, hitungan 3 2 1, lalu sabuk FIGHT (ScreenGui `RoundStart`)
- Pistol round dan match point punya tulisan sendiri; match point merah. Syaratnya mengikuti `RoundRules`, termasuk deuce

## 2026-12-29: Notif hasil ronde "Sabuk"

- `Controllers.RoundHud` (Test Ingame): ROUND WON, LOST, dan DRAW jadi sabuk miring warna tim yang membelah layar, skor menimpa di ujungnya, dan MVP ronde di bawahnya (ScreenGui `RoundSash`)
- Kalau kill terakhir milik sendiri, sabuk mundur 1,3 detik supaya notif kill sempat terlihat

## 2026-12-29: Panel mobil sesuai desain Figma

- `Controllers.HUD` (Test Ingame): panel mobil pindah ke tengah bawah di atas bar darah; ikon mobil dan ban dari atas, "TIRE OUT", darah mobil 12 potong, dan bar kuning kecepatan (penuh = `MaxSpeed`)

## 2026-12-29: Papan skor 5v5 sesuai desain Figma

- `Controllers.RoundHud` (Test Ingame): ikon orang per pemain, poin ronde di bawah angka tiap tim, serta waktu dan bar zona sendiri; menempel ke tepi atas layar (ScreenGui `RoundScore`)
- Jam utama saat tempur = sisa waktu sampai zona habis, karena ronde tidak punya batas waktu

## 2026-12-29: Senjata lebih hitam

- `SurfaceAppearance.Color` semua model di `WeaponModels` (Test Fire dan Test Ingame) dikali 0,26 / 0,35 / 0,50 supaya tidak tampak coklat di cahaya sore; (0,70, 0,74, 0,82) menjadi kira-kira (0,18, 0,26, 0,41)
- Tekstur tidak berubah; untuk mengembalikan, bagi warnanya dengan angka yang sama

## 2026-12-29: Tekstur senjata dan mobil diringankan

- Rifle, Wraith, Bastion, Warden, dan kedua Carbine: warna dan normal 1024, metalness dan roughness 512 (sebelumnya 2048; Carbine 1024)
- Viper, Talon, Raptor, Cobra, Fang: 512 dan 256
- `Vehicles.Sport` dan `Vehicles.Sedan` (Test Ingame): 1024 dan 512
- Perkiraan memori gambar 13 aset ini turun dari 254 MB ke 30 MB; mesh tidak berubah
- Dipasang di Test Fire dan Test Ingame. Gambar kecil ada di samping aslinya dengan akhiran ukuran; GLB di repo masih berisi tekstur asli
- Aset grup pembawa gambar: 82213153196255 dan 125216654028750

## 2026-12-29: HUD match 5v5 di Test Ingame

- Gaya HUD v2 dari Test Fire dipasang di Test Ingame: `ReplicatedStorage.Interface`, `Controllers.HUD`, `Vignette`, dan `HitDirection` disalin (yang diubah hanya bagian 5v5). Kalau salah satu diubah, samakan yang lain
- `Controllers.RoundHud` ditulis ulang: skor dan ronde kedua tim, jumlah yang masih hidup, darah rekan setim, kill feed, notif dan suara kill, layar mati lalu spectate, scoreboard (Tab), tulisan ronde; `RoundHud.Rewards` dan `Config.MatchRewards`: XP dan coins tiap kill serta layar hasil match (tampilan saja, belum disimpan)
- `Controllers.HUD`: panel mobil (kecepatan, darah, empat ban). `Controllers.Zone`: minimap di kiri atas dan peringatan zona. `TestWeaponMenu` dan `LeaveMenu`: gaya baru
- `Services.Round`: remote `KillFeed` dan folder `ReplicatedStorage.MatchStats` (kill dan mati tiap peserta, termasuk bot); alur ronde tidak berubah
- `Config.Rules` (Test Ingame): layar hasil 15 detik (sebelumnya 10)
- Versi lama ada di `ServerStorage.Cadangan_SebelumHUD5v5`

## 2026-12-29: Zoom kamera dengan scroll

- `Controllers.Camera` (Test Fire dan Test Ingame): tahan klik kanan lalu scroll untuk maju dan mundur, 3 derajat FOV per klik roda; kembali normal saat klik kanan dilepas
- Batas: tanpa senjata FOV 55 sampai 70 (`SCROLL_FREE`), saat aim 41 sampai 59 (`SCROLL_AIM`)

## 2026-12-29: Warna hover tombol nyangkut

- Test Fire: tombol kembali ke warna awal setelah menunya ditutup. `Interface.OnState` menggantikan pembacaan `GuiState` langsung; keadaan direset saat tombol atau induknya disembunyikan, dan hanya satu tombol yang bisa aktif
- Dipakai oleh semua tombol dari `Interface.Plate`, kartu profil dan PLAY (`PlayMenu`), serta menu kiri (`LobbyPanels`)

## 2026-12-29: Suara tombol

- `Controllers.ButtonSound` (Test Fire dan Test Ingame): satu suara untuk semua tombol UI dan pintasan keyboard yang membuka atau menutup menu (`rbxassetid://87168298816388`, milik grup; dari file pilihan pemilik game)
- Tombol START di `PartyMenu` diam lewat attribute `NoSound`; tombol sentuh untuk bertarung juga tidak berbunyi

## 2026-12-29: Hadiah XP dan coins, serta layar akhir match FFA (Test Fire)

- `Config.Rules`: FFA sampai 50 kill (sebelumnya 25), layar hasil 15 detik (sebelumnya 10)
- `Config.FFARewards`: rumus hadiah tiap kill (headshot, beruntun, jarak, pistol, pisau, HP tipis, pemimpin, balas dendam) dan tiap match (peringkat, K/D, waktu main), serta XP tiap level
- `Controllers.FFAHud.Rewards`: "+XP" dan coins setelah kill, "MATCH OVER" dengan alasannya, lalu peringkat, rincian hadiah, dan bar level. Menggantikan layar hasil lama di `FFAHud`
- **Hanya tampilan, belum ada database**: dihitung di client dan ditulis ke attribute lokal `Level`, `XP`, `Coins`; hilang saat keluar. Sebelum coins bisa dibelanjakan, server harus menghitung sendiri dengan rumus yang sama

## 2026-12-29: Tanda arah tembakan di FFA

- `Controllers.HitDirection`: sayatan merah di sekitar bidikan menunjuk ke arah asal tembakan, sisi layar yang kena memerah, dan pinggir layar berdenyut saat HP 25 ke bawah. Hanya tampilan; layar berputar tipis pada sumbu pandang, jadi bidikan tidak bergeser
- Penembak dicari di client dari attribute yang sudah ada (`ShotCount`, `ShotAt`, `MeleeCount`), jadi server tidak diubah. Kalau tidak ketemu, tanda tidak muncul
- Gambar gerakan milik grup: `rbxassetid://100099008168101` (masuk) dan `rbxassetid://95343276639546` (hilang)

## 2026-12-29: Senjata di punggung dan paha di Test Ingame

- `Controllers.Holster` disalin apa adanya dari Test Fire ke Test Ingame, termasuk animasi mengambil dan menyimpan; berlaku juga untuk bot. Kalau salah satu diubah, samakan yang lain
- Rifle di punggung disembunyikan selama ronde pistol (`PistolRound`), karena belum bisa dipakai

## 2026-12-29: Suara kill FFA

- `Controllers.FFAHud`: suara kill sendiri (`rbxassetid://99268273020261`, milik grup), satu suara untuk semua kill, menggantikan bunyi kena sementara; dimuat di awal supaya kill pertama tidak telat
- Volume 2 (hantaman 7 dB di atas tembakan paling keras) dan mundur 0,05 detik (`KILL_SOUND_DELAY`) supaya tidak tertutup tembakan terakhir; garis pemotong nama mengikuti hantaman suaranya

## 2026-12-29: Rifle diambil lewat atas bahu

- `Controllers.Holster`: rifle di punggung dibalik (gagang di atas bahu kanan, laras ke bawah); tangan kanan mengambil dan menyimpannya lewat atas bahu (`OVER`, `ELBOW`)
- Tangan kiri baru memegang setelah senjata sampai di depan dada (`LEFT_TIME`), jadi tidak lagi menyilang di depan muka

## 2026-12-29: Animasi mengambil dan menyimpan senjata

- `Controllers.Holster`: tangan kanan meraih rifle di punggung (0,5 detik) atau pistol di paha (0,32 detik) lewat `IKControl`; senjata yang disimpan kembali ke tempatnya. Waktunya diatur di `DRAW` dan `STOW_TIME`
- Hanya tampilan: senjata tetap bisa langsung dipakai, dan animasi berhenti saat menembak, reload, roll, mati, atau naik mobil

## 2026-12-29: Senjata di punggung dan paha

- `Controllers.Holster` (baru): rifle yang tidak dipegang tampil di punggung, pistol di paha kanan, untuk semua pemain, di Lobby dan arena; disembunyikan saat duduk di mobil
- Hanya tampilan di client: salinan model mengikuti badan tanpa disambung ke karakter, jadi `Combat` dan karakter tidak berubah. Letak dan kemiringannya diatur di `SPOTS`

## 2026-12-29: HUD Lobby dikecilkan

- `Interface.LobbyScale` (baru, 0.8): satu angka untuk ukuran HUD Lobby (kartu pemain, coins, tombol menu, sorotan, quest, party, Play, Weapons, petunjuk ALT dan TAB); menu yang dibuka, bar darah, dan panel senjata tidak ikut

## 2026-12-29: Notif kill FFA "nama ditebas"

- `Controllers.FFAHud`: nama korban muncul lalu ditebas jadi dua belahan yang terpental; di bawahnya 5 potongan kill beruntun, merah mulai kill ke-4
- Dibuang: plat kuning, serpihan, cincin, kilat layar, bayangan warna, dan "+1"; goyangan kamera dikecilkan
- Suara kill sementara memakai `HitConfirm`; ganti `killSound.SoundId` kalau suaranya sudah dipilih

## 2026-12-29: Animasi kill FFA lebih heboh

- `Controllers.FFAHud`: serpihan plat, bayangan merah-biru pada nama, kilap, cincin di crosshair, "+1" yang terbang ke papan skor, badan korban menyala dengan percikan, dan sentakan kamera; makin kuat tiap kill beruntun
- Sentakan kamera hanya memutar pada sumbu pandang dan mengubah zoom, jadi arah bidikan tidak bergeser

## 2026-12-29: Efek kill dan leaderboard Tab di FFA

- `Controllers.FFAHud`: tanda eliminasi baru: nama menghantam plat, kilat putih, X di crosshair (kuning untuk headshot), kilat di tepi layar, 5 potongan kill beruntun, dan bunyi yang nadanya naik; mulai kill beruntun ke-4 warnanya merah
- Bunyi memakai `HitConfirm` dari `Config.Sounds` dan suara bawaan Roblox; volumenya di `thump` dan `ding`
- Tahan Tab: leaderboard semua pemain (kill, mati, K/D), hanya di FFA
- Spanduk kill beruntun dihapus karena sudah tampil di tanda eliminasi

## 2026-12-29: HUD FFA sesuai desain

- `Controllers.FFAHud` (baru): papan skor, papan peringkat, kill feed, tanda eliminasi dan kill beruntun, spanduk (lead, sisa kill), layar mati, dan layar hasil. Hanya membaca `leaderstats`, `MatchEndsAt`, dan `MatchResult`; script server tidak diubah
- Siapa membunuh siapa ditebak di client dari kill dan mati yang naik bersamaan; dua kill di detik yang sama bisa tertukar di kill feed
- `Controllers.FFA` (tampilan sementara) dimatikan, isinya tidak diubah
- `Controllers.HUD`: disembunyikan selama attribute pemain `HudHidden`; `LobbyPanels` dan `PartyMenu` tidak tampil selama `InArena`
- Versi sebelumnya ada di `ServerStorage.Cadangan_SebelumFFAHud`

## 2026-12-29: Kusen pintu shooting range

- `Lobby.ShootingRange.Door_Trim_Cover` (baru): pelat tipis kuning di sisi bawah kusen; sebelumnya dinding bata dan kusen ada di tinggi yang sama sehingga tampilannya robek

## 2026-12-29: Bar darah 5 potongan, ujungnya miring

- `Controllers.HUD`: bar ditipiskan dan lebarnya jadi 560; bar darah jadi 5 potongan panjang (20 darah per potongan) supaya angka 100 muat; saat berkurang, ujung isinya, sisa darah yang baru hilang, dan batas warna angkanya ikut miring
- `Interface.Slant` bisa dipanggil ulang saat ukuran panel berubah

## 2026-12-29: Angka darah dan vest di dalam bar

- `Controllers.HUD`: bar darah dan vest dibesarkan, angkanya pindah ke dalam potongan pertama; warna angka gelap di bagian terisi dan terang di bagian kosong
- Bayangan gelap di belakang angka dihapus karena tidak diperlukan lagi

## 2026-12-29: Silau Lobby dan bayangan angka darah

- `Lighting`: glow dan pantulan dikurangi, lampu segi enam di atas mobil diredupkan; mobil dan karakter tidak silau lagi
- `Controllers.HUD`: bayangan gelap halus di belakang angka darah dan vest, memudar ke semua sisi; pekatnya diatur di `SHADE_STRENGTH`

## 2026-12-29: Tekstur bata Lobby

- `Lobby.Garage.brick`: dinding bata yang tampil polos sudah diperbaiki; `SurfaceAppearance` diganti baru berisi gambar warna saja, karena pasangannya dengan normal map gagal dimuat

## 2026-12-29: Pencahayaan Lobby

- `Lighting`: gaya Realistic, suasana sore (17.2), cahaya dasar lebih gelap supaya lampu dan bayangan terlihat, filter kuning dihapus
- `Workspace.Lobby.Lights`: lampu gantung, panel segi enam, Armory, dan lampu dinding lebih kuat; lampu gantung dan panel segi enam sekarang punya bayangan
- Setelan lama ada di `ServerStorage.Cadangan_CahayaLobby`

## 2026-12-29: Vignette

- `Controllers.Vignette` (baru): gelap tipis di bawah, kiri, dan kanan layar, di belakang semua HUD; bagian atas tidak digelapkan. Lebar dan pekatnya diatur di `BOTTOM` dan `SIDES`

## 2026-12-29: Bar darah HUD v2

- `Controllers.HUD`: bar HP, vest, dan energy lama diganti satu panel di bawah tengah: angka darah, 10 potongan darah, 4 potongan vest, garis energy, dan sisa vest
- Darah yang baru hilang tampil merah sebentar lalu menyusut; di bawah 30% bar darah jadi merah dan yang baru hilang putih pudar
- Di Lobby hanya tampil di shooting range

## 2026-12-29: Menu Get Coins di Lobby

- Tombol tambah di sebelah coins, di HUD Lobby dan di menu Shop, membuka menu Get Coins (U)
- `Config.CoinPacks` (baru): 6 paket coins dengan harga Robux; masih contoh, persentase bonus dihitung otomatis dari paket pertama
- Tampilan saja: tombol beli menampilkan "COMING SOON". Butuh Developer Product, DataStore, dan `ProcessReceipt` di server sebelum dijual

## 2026-12-29: Menu Crew dan Profile di Lobby

- `Controllers.LobbyPanels`: tombol Quests diganti Crew (G); quest dibuka dari kartu di kiri bawah atau J, tombolnya hanya tampil di layar sentuh
- Menu Crew: nama, warna lambang, dan pratinjau anggota; tampilan saja, tombol Create menampilkan "COMING SOON"
- Menu Profile (I atau klik kartu pemain): kill, menang, K/D, dan senjata favorit, dibaca dari atribut pemain `Kills`, `Deaths`, `Wins`, `FavoriteWeapon`, `FavoriteWeaponKills`; belum ada yang mengisinya

## 2026-12-29: Pilihan mode masuk ke layar lobby, kartu sorotan di HUD

- `Controllers.PartyMenu`: layar lobby punya tab mode (FFA, Casual, Ranked terkunci), hanya ketua yang bisa mengganti; HUD menampilkan 5 slot party di atas Play
- `Controllers.PlayMenu`: Play (P) selalu membuka layar lobby; menu Select Mode, tombol O, dan hitung mundur dihapus
- `Services.Party`: FFA juga bisa pakai party; status siap diulang saat mode berganti
- `Controllers.LobbyPanels`: kartu sorotan di kanan (skin dari Shop dan Daily) dan pelacak quest di kiri bawah, isinya bergantian dan bisa diklik; tidak tampil di layar sentuh

## 2026-12-29: Hover dan efek tekan di semua tombol

- `ReplicatedStorage.Interface`: setiap tombol membesar dan lebih terang saat disorot, mengecil saat ditekan; atribut `NoHover` mematikannya (dipakai kartu mode yang terkunci)
- `Controllers.PlayMenu`: dua garis di kiri tombol Play melebar saat disorot

## 2026-12-29: Party 5v5 di Lobby

- `Services.Party` (baru, server): party maksimal 5 orang (`Rules.TeamSize`); undang, terima atau tolak dalam 15 detik, siap, keluar, keluarkan anggota, dan mulai oleh ketua
- `Controllers.PartyMenu` (baru): layar party 5 slot, daftar pemain yang bisa diundang (teman Roblox dulu), dan pop up undangan (Y terima, N tolak)
- `Services.Matchmaking`: memindahkan satu party sekaligus ke server yang sama
- `Controllers.PlayMenu`: mode dengan `Private = true` (Casual, nanti Ranked) membuka layar party; FFA tetap langsung hitung mundur
- Undangan hanya untuk pemain di server Lobby yang sama; belum dites dengan dua pemain sungguhan

## 2026-12-29: HUD Lobby disusun ulang

- `Controllers.LobbyPanels`: Loadout (L), Shop (B), Quests (J), Daily (K), dan Invite jadi satu daftar berikon di kiri tengah; coins di kanan atas; di layar sentuh jadi deretan ikon di kanan atas
- `Controllers.PlayMenu`: Play pindah ke kanan bawah dengan pilihan mode di atasnya (O); Play (P) langsung memakai mode terpilih setelah hitung mundur 3 detik yang bisa dibatalkan; menggantikan tombol mode terakhir
- Kartu pemain hanya berisi nama, level, dan XP; petunjuk Alt di kiri bawah

## 2026-12-29: Panel Lobby jadi tombol

- `Controllers.LobbyPanels`: Loadout (L), Daily Reward (K), Shop (B), Quests (J), dan Invite sekarang tombol di sisi layar; isinya pindah ke menu masing-masing, di layar sentuh semua tombol tampil

## 2026-12-29: Menu Shop di Lobby

- `Controllers.ShopMenu` (baru): menu Shop dengan tab Rifles, Pistols, dan Knives; dibuka dari kartu Shop atau tombol B, hanya di garasi
- `Config.Shop` (baru): daftar skin, warna, dan harga; masih contoh. Pembelian belum ada, tombol harga menampilkan "COMING SOON"
- `Controllers.LobbyPanels`: kartu Shop di kanan, quest dipendekkan jadi satu baris; di layar sentuh yang tampil Invite dan Shop

## 2026-12-29: Panel HUD Lobby

- `Controllers.LobbyPanels` (baru): Loadout, Daily Reward, Invite, dan Quests; hanya tampil di garasi, di layar sentuh hanya Invite
- Tampilan saja, sistem data belum ada. Panel membaca atribut pemain `Level`, `XP` (0-1), `Coins`, `DailyDay` (1-7), dan `Quest_<Id>` dari `Config.Rewards`; tombol Claim menampilkan "COMING SOON"
- `Controllers.PlayMenu`: level, XP, dan coins di kartu pemain; tombol mode terakhir di atas Play (tersimpan lewat teleport setting selama satu sesi)
- Daftar pemain bawaan Roblox dimatikan di Lobby karena menempati tempat Invite dan Quests
- `ReplicatedStorage.Interface`: hitungan panel miring diperbaiki untuk panel yang lebar

## 2026-12-29: Panel senjata HUD v2

- `Controllers.HUD`: teks peluru diganti panel senjata di kanan bawah: nama, siluet model, peluru, bar sesuai isi magazin, dan slot 1-5; di layar sentuh panel pindah ke kanan atas tanpa slot
- `Controllers.PlayMenu`: petunjuk Alt pindah ke kiri di shooting range supaya tidak bertabrakan
- `Controllers.HUD`: progress reload, heal, dan vest memakai bar 12 potongan dengan sisa detik; kuning untuk reload, putih untuk heal, biru untuk vest

## 2026-12-28: HUD Lobby

- `ReplicatedStorage.Interface` (baru): warna, font, panel miring, dan siluet senjata sesuai desain Figma "Versus 5 - HUD" (page HUD v2); panel miring dibuat dari `UIGradient`, tanpa gambar yang diunggah
- `Controllers.PlayMenu`: tampilan baru untuk tombol Play dan menu mode, ditambah kartu pemain (nama, foto, lokasi, jumlah pemain di lobby); di shooting range tombol Play pindah ke atas
- `Controllers.TestWeaponMenu`: tampilan baru, senjata yang sedang dipakai berwarna kuning
- `Controllers.HUD`: bar HP, vest, dan energy tidak tampil di Lobby; crosshair hanya tampil di shooting range
- Alt di PC melepas atau mengunci kursor di Lobby (`Controllers.PlayMenu` dan `Controllers.Camera`, atribut pemain `CursorFree`); tembak dan bidik mati selama kursor bebas
- Versi lama script yang diubah ada di `ServerStorage.Cadangan_SebelumHUDLobby`

## 2026-12-27: Kaki tidak lagi menembus kolong mobil

- Kursi `MobilSport` dan `MobilSedan` dinaikkan 0,4 studs
- `Kemudi`: selama duduk, telapak kaki ditahan `IKControl` ke attachment `KakiL`/`KakiR` di kursi (arah lutut `LututL`/`LututR`), batas sendi kaki dilepas, lalu dikembalikan saat turun; karakter sendiri tidak diubah
- `StarterPlayerScripts.Controllers.VehiclePrompt` (baru): tombol pintu dan naik disembunyikan selama duduk
- Tombol F dan E di luar mobil disusun atas-bawah

## 2026-12-27: Senjata diperbesar lagi

- Menggantikan ukuran 1,08 di entri bawah: semua senjata dan pajangan sekarang 1,25 kali ukuran awal; Rifle 1,15 karena modelnya sudah paling panjang
- Panjang: Rifle 4,41; Carbine_B 3,84; Carbine_A 3,80; Bastion 3,76; Warden 3,45; Wraith 3,43; Fang 1,57; Cobra 1,44; Raptor 1,33; Viper 1,24; Talon 1,15
- Atribut `Travel` di sendi pistol mengikuti

## 2026-12-27: Semua senjata diperbesar 8%

- Menggantikan ukuran senjata di entri bawah: semua model di `WeaponModels` dan `PajanganSenjata` sekarang 1,08 kali ukuran awal, sama dengan kenaikan badan pemain dari 5,56 ke 6,0 studs
- Panjang: Rifle 4,14; Carbine_B 3,32; Carbine_A 3,28; Bastion 3,24; Warden 2,98; Wraith 2,97; Fang 1,35; Cobra 1,24; Raptor 1,15; Viper 1,07; Talon 1,00
- Atribut `Travel` di sendi pistol ikut dikali 1,08

## 2026-12-27: Ukuran senjata dan mobil untuk pemain 6,0 studs

- Patokan: pemain 6,0 studs = 1,80 m, jadi 1 m = 3,33 studs; senapan dibuat sekitar 10% lebih besar dari ukuran asli karena tangan Roblox besar
- Skala dipasang di Studio dengan `Model:ScaleTo`; file GLB di repo tetap ukuran awal
- Panjang senapan: Rifle 3,84 ke 3,40; Bastion 3,00 ke 2,85; Wraith 2,75 ke 2,93; Warden 2,76 ke 2,94; Carbine_A 3,04 ke 3,15; Carbine_B 3,07 ke 3,15
- Pistol dan `Fang` tidak berubah; kalau dikecilkan tertutup tangan
- `MobilSport` dan `MobilSedan`: skala 1,08; massa dan kekerasan suspensi tetap
- `Kemudi`: mengikuti skala model, dan membaca gas serta belok dari `MoveAction` sopir karena `VehicleSeat.ThrottleFloat` tetap 0
- Karakter tidak diubah

## 2026-12-27: Mobil Sedan sport taktis

- `Workspace.MobilSedan`: rancangan sendiri, sekeluarga dengan `MobilSport`; hidung rendah, bagasi dengan sayap, lampu belakang menyambung, kisi kaca belakang, spakbor berbaut, bar depan, rak, dan bar LED
- 10.736 segitiga termasuk empat roda; tekstur 2048 dipakai bersama
- Empat pintu terpisah: `EngselFR`, `EngselFL`, `EngselRR`, `EngselRL`
- Empat kursi: `DriverSeat`, `PassengerSeat`, `RearSeatR`, `RearSeatL`; atribut `TurunZ` menentukan titik turun
- Script `Kemudi` disesuaikan untuk empat pintu
- Aset grup: 112305113493716

## 2026-12-27: Mobil Sport menggantikan Mobil Taktis

- `Workspace.MobilSport`: bodi bersudut, hidung rendah, atap ceper, kaca depan rebah, lampu tipis, splitter, diffuser, dan spoiler; tetap hitam doff dengan spakbor berbaut, bar depan, rak, dan bar LED
- 9.804 segitiga termasuk empat roda; tekstur 2048 dipakai bersama
- Pintu, kursi, suspensi, dan script `Kemudi` sama; `KecepatanMaks` naik dari 60 ke 75
- Rangka tabrak dan kursi diturunkan mengikuti atap baru
- `MobilTaktis` dipindah ke `ServerStorage`
- Aset grup: 87092402412051

## 2026-12-27: Pintu Mobil Taktis bisa dibuka, kaca bening

- Pintu kanan dan kiri jadi mesh terpisah (`DoorR*`, `DoorL*`): bodi, kaca, spion, dan panel dalam ikut berayun
- Engsel: part `EngselR` dan `EngselL` dengan Motor6D `Pintu`; script memutar C0 sampai 62 derajat
- Tombol F di dekat pintu untuk buka atau tutup; pintu membuka sendiri saat naik dan turun, dan menutup saat mobil jalan
- Kaca bening (Transparency 0,82); interior, dashboard, dan jok diberi detail
- 11.917 segitiga; aset grup baru: 92032422395103 (menggantikan 127162316875656)

## 2026-12-27: Mobil Taktis menggantikan Mobil Kota

- `Workspace.MobilTaktis`: hitam doff, lebih tinggi, ban segala medan, bemper besi, bull bar dengan lampu sorot, rak atap berisi kotak perlengkapan dan bar LED, pelindung samping, jeruji jendela belakang
- 11.922 segitiga termasuk empat roda; tekstur 2048 dipakai bersama
- `BodyCollider` dan `HoodCollider` menahan peluru sampai garis jendela; jendela masih tembus
- Script `Kemudi` sama, radius roda 1,2
- `MobilKota` dipindah ke `ServerStorage`
- Aset grup: 127162316875656

## 2026-12-27: Lampu depan dan bemper Mobil Kota

- Lampu depan baru: rumah gelap, satu proyektor, satu reflektor, garis DRL tipis, sein kecil di sudut
- Gril, lubang bemper, dan rumah lampu kabut sekarang benar-benar masuk ke bodi; jaring sarang lebah di bawah
- Tambahan: sensor parkir, tutup kait derek, lipatan bemper; garis kap dihaluskan
- 11.464 segitiga; aset grup baru: 124118563771049 (menggantikan 97101116866294)

## 2026-12-27: Jendela dan atap Mobil Kota

- Jendela samping jadi satu garis kaca dengan sudut belakang melengkung; tiang tengah hitam mengilap
- Tambahan: list logam di bawah jendela, dudukan spion hitam, alur atap, antena sirip
- Spoiler dibuat ulang supaya menyatu dengan atap; kaca lebih gelap
- 11.830 segitiga; aset grup baru: 97101116866294 (menggantikan 76794995631962)

## 2026-12-27: Mobil Kota menggantikan Pico

- `Workspace.MobilKota`: hatchback 3 pintu desain sendiri dengan gaya realistis, sekitar 7 x 5,5 x 11,7 stud
- 11.554 segitiga termasuk empat roda; tekstur 2048 (warna, metal/kasar, normal) dipakai bersama semua bagian
- Warna cat diatur dari `SurfaceAppearance.Color` di part `Paint`
- Script `Kemudi` sama dengan Pico, hanya radius roda 1,11
- `MobilPico` dipindah ke `ServerStorage`
- Aset grup: 76794995631962

## 2026-12-27: Bodi Pico jadi kotak

- Bodi `MobilPico` dibuat ulang: samping rata, sudut dan garis bodi tegas, atap datar, lampu kotak
- 10.606 segitiga termasuk roda (sebelumnya 11.910); roda dan script kemudi tidak berubah
- `RoofCollider` dilebarkan mengikuti atap baru
- Aset grup baru: 101507113405596 (menggantikan 107152209968032)

## 2026-12-27: Mobil Pico

- Mobil kota 2 pintu desain sendiri di `Workspace.MobilPico`, sekitar 10 x 6 x 6 stud, 2 kursi
- 11.910 segitiga termasuk keempat roda
- Roda: `CylindricalConstraint` bermotor plus `SpringConstraint`; roda depan bisa belok
- Script `Kemudi` di dalam model; atribut `KecepatanMaks` 60, `KecepatanMundur` 20, `SudutBelok` 32
- `Simulation.Combat`: badan tidak lagi dipaksa menghadap kamera saat duduk (mobil ikut terputar)
- `Controllers.Camera`: kamera mundur ke belakang mobil dan mengabaikan bodi mobil saat duduk
- Aset grup: 107152209968032

## 2026-12-27: Pisau Fang

- Senjata jarak dekat pertama: `WeaponModels.Fang` dan contohnya di `PajanganSenjata`; panjang sekitar 1,25 stud
- 960 segitiga untuk seluruh pisau (Blade 344, Guard 224, Handle 392); detail gagang di normal map (tekstur 2048)
- Titik pasang: GripRight, BladeBase, BladeTip (dua yang terakhir untuk jejak tebasan dan deteksi kena)
- Aset grup: 100277833226584
- Belum tersambung ke sistem senjata; belum ada sarungnya

## 2026-12-27: Bagian belakang Cobra dirombak

- Balok belakang, pembidik belakang, tuas pengaman, dan buntut rangka disesuaikan dengan foto referensi
- 3.020 segitiga, terbesar tetap Frame 932; titik `Aim` ikut digeser
- Aset grup baru: 108537790265182 (menggantikan 95697498694771)

## 2026-12-27: Pistol Cobra

- Senjata baru `WeaponModels.Cobra` dan contohnya di `PajanganSenjata`; pistol abu-biru dan perunggu dengan senter, panjang sekitar 1,15 stud
- 2.976 segitiga, 10 mesh, terbesar Frame 932; detail kecil di normal map (tekstur 2048)
- Bagian atas diam; hanya `Bolt` di belakang yang mundur
- Motor6D: `BoltJoint` (mundur 0,12 stud, atribut `Travel`), `MagazineJoint`, `TriggerJoint`
- Titik pasang: Muzzle, GripRight, GripLeft, MagazinePoint, Eject, Aim, LightPoint (ujung senter)
- Aset grup: 95697498694771
- Belum tersambung ke sistem senjata; senter belum menyala

## 2026-12-27: Pistol Raptor

- Senjata baru `WeaponModels.Raptor` dan contohnya di `PajanganSenjata`; pistol dengan laras tembaga dan kompensator, panjang sekitar 1,06 stud
- 2.052 segitiga, 8 mesh, terbesar Frame 948; detail kecil di normal map (tekstur 2048)
- `Compensator` dan pembidik depan diam di ujung laras; hanya `Slide` yang mundur
- Motor6D: `SlideJoint` (mundur 0,13 stud, atribut `Travel`), `MagazineJoint`, `TriggerJoint`
- Titik pasang: Muzzle, GripRight, GripLeft, MagazinePoint, Eject, Aim
- Aset grup: 74044731031696
- Belum tersambung ke sistem senjata

## 2026-12-27: Pistol Talon

- Senjata baru `WeaponModels.Talon` dan contohnya di `PajanganSenjata`; pistol dengan red dot, panjang sekitar 0,92 stud
- 2.036 segitiga, 7 mesh, terbesar Frame 948; detail kecil di normal map (tekstur 2048)
- `Optic`, `ScopeGlass`, dan `ScopeReticle` menempel di `Slide`, jadi ikut mundur
- Motor6D: `SlideJoint` (mundur 0,145 stud, atribut `Travel`), `MagazineJoint`, `TriggerJoint`
- Titik pasang: Muzzle, GripRight, GripLeft, MagazinePoint, Eject, Aim (sejajar titik merah)
- Aset grup: 112698611160856
- Belum tersambung ke sistem senjata

## 2026-12-27: Pistol Viper

- Senjata baru `WeaponModels.Viper` dan contohnya di `PajanganSenjata`; panjang sekitar 1 stud
- 1.768 segitiga, 7 mesh, terbesar Frame 936; detail kecil di normal map (tekstur 2048)
- Motor6D: `SlideJoint` (mundur 0,145 stud, atribut `Travel`), `MagazineJoint`, `TriggerJoint`
- Titik pasang: Muzzle, GripRight, GripLeft, MagazinePoint, Eject, Aim
- Aset grup: 129440530687312
- Belum tersambung ke sistem senjata

## 2026-12-27: Bastion diganti versi ringan

- `WeaponModels.Bastion` dan contohnya di `PajanganSenjata`: 22.171 jadi 4.279 segitiga; semua mesh di bawah 1.000 (terbesar Body 956)
- Slot handguard tetap tembus; detail kecil dipindah ke normal map (tekstur 2048)
- Titik pasang dan ketiga Motor6D tidak berubah; bayangan dari 8 mesh besar
- Aset grup baru: 116509372811702 (Bastion ringan)
- Versi detail 122101864584410 tidak dipakai lagi di game; file-nya tetap ada di `senjata/bastion/Bastion.glb`

## 2026-12-27: Wraith diganti versi ringan

- `WeaponModels.Wraith` dan contohnya di `PajanganSenjata`: 26.543 jadi 4.462 segitiga; semua mesh di bawah 1.000 (terbesar Handguard 900)
- Scope tetap tembus; `ScopeGlass`, `ScopeReticle`, dan titik `Aim` tidak berubah. Slot handguard sekarang gambar di tekstur, tidak bolong
- Detail lain dipindah ke normal map (tekstur 2048); titik pasang dan keempat Motor6D tidak berubah; bayangan dari 8 mesh besar
- Aset grup baru: 107948925696066 (Wraith ringan)
- Versi detail 115734475898324 hanya masih dipakai untuk mesh kaca dan titik bidik; file-nya tetap ada di `senjata/wraith/Wraith.glb`

## 2026-12-27: AK diganti versi ringan

- `WeaponModels.Rifle` dan contohnya di `PajanganSenjata.AK`: 17.951 jadi 3.786 segitiga; semua mesh di bawah 1.000 (terbesar Handguard 880)
- Slot samping handguard tetap tembus; detail lain dipindah ke normal map (tekstur 2048)
- Ukuran, titik pasang, `MagazineJoint`, dan `BoltJoint` tidak berubah; bayangan hanya dari 6 mesh besar
- Aset grup baru: 107567006996294 (AK ringan)
- Versi detail 138222087103484 tidak dipakai lagi di game; file-nya tetap ada di `senjata/rifle/Rifle.glb`

## 2026-12-27: Warden diganti versi ringan

- `WeaponModels.Warden` dan contohnya di `PajanganSenjata`: 28.965 jadi 2.783 segitiga; Handguard 8.149 jadi 942, semua mesh di bawah 1.000
- Detail timbul dipindah ke normal map (tekstur 2048: warna, kilap, logam, normal)
- Skala 0,85, titik pasang, dan keempat Motor6D tidak berubah; bayangan hanya dari 6 mesh besar
- Aset grup baru: 137562161357997 (Warden ringan)
- Versi detail 73618565504441 tidak dipakai lagi di game; file-nya tetap ada di `senjata/warden/Warden.glb`

## 2026-12-27: Ukuran Warden dikecilkan

- `WeaponModels.Warden` dan contohnya di `PajanganSenjata` diskalakan 0,85 dengan `Model:ScaleTo` supaya sebadan dengan senjata lain; panjang 3,25 jadi 2,76 stud, grip 0,59 jadi 0,50 stud
- Sambungan dan titik pasang ikut terskala; `Root` tetap 0,2 stud
- `senjata/warden/Warden.glb` masih ukuran asli; kalau dipasang ulang, skalakan lagi 0,85

## 2026-12-27: Rifle Warden masuk ke Studio

- `ReplicatedStorage.WeaponModels.Warden`: rifle gaya AR dengan handguard panjang bersudut, popor segitiga, dan pisir lipat; 11 mesh, 28.965 segitiga, panjang sekitar 3,25 stud, tekstur 2048
- Bagian yang bisa digerakkan lewat Motor6D: `MagazineJoint`, `BoltJoint`, `DustCoverJoint` (engsel di bawah), `ChargingHandleJoint`
- `Workspace.PajanganSenjata`: ditambah satu contoh Warden di atas Bastion
- Belum tersambung ke sistem senjata, belum ada animasi, belum diuji saat playtest
- Aset grup baru: 73618565504441 (Warden)

## 2026-12-27: Rifle Bastion masuk ke Studio

- `ReplicatedStorage.WeaponModels.Bastion`: rifle bullpup dengan rel atas panjang dan pelindung pelatuk segitiga; 12 mesh, 22.171 segitiga, panjang 3,01 stud, tekstur 2048, dua warna (abu-abu gelap dan hitam)
- Bagian yang bisa digerakkan lewat Motor6D: `MagazineJoint`, `BoltJoint`, `ChargingHandleJoint`
- Tanpa scope dan tanpa pisir; `Aim` berada di atas rel, perlu disetel lagi kalau scope dipasang
- `GripRight` tidak tepat di titik nol seperti senjata lain; pakai posisi attachment-nya
- `Workspace.PajanganSenjata`: ditambah satu contoh Bastion
- Belum tersambung ke sistem senjata, belum ada animasi, belum diuji saat playtest
- Aset grup baru: 122101864584410 (Bastion)

## 2026-12-27: Rifle Wraith masuk ke Studio

- `ReplicatedStorage.WeaponModels.Wraith`: rifle pendek berperedam dengan scope kotak; 15 mesh, sekitar 26.500 segitiga, panjang 2,75 stud, tekstur 2048
- Bagian yang bisa digerakkan lewat Motor6D: `MagazineJoint`, `BoltJoint`, `DustCoverJoint` (pintu selongsong, engsel di bawah), `ChargingHandleJoint`
- `ScopeGlass` (kaca transparan) dan `ScopeReticle` (titik bidik merah) jadi part terpisah; `Aim` tepat di garis titik bidik
- `Workspace.PajanganSenjata`: ditambah satu contoh Wraith
- Belum tersambung ke sistem senjata, belum ada animasi, belum diuji saat playtest
- Aset grup yang dipakai: 115734475898324 (Wraith)
- Tidak dipakai lagi: 129486425919733 (unggahan pertama, arah normal handguard salah)

## 2026-12-27: Rifle masuk ke Studio

- `ReplicatedStorage.WeaponModels.Rifle`: gaya AK bersudut dengan handguard segi delapan dan popor rangka; 10 part, 17.951 segitiga, panjang 3,84 stud
- Magazin (`MagazineJoint`) dan bolt (`BoltJoint`) tersambung lewat Motor6D; titik pasang sama dengan carbine
- `Workspace.PajanganSenjata`: ditambah satu contoh Rifle
- Ketiga senjata diberi `SurfaceAppearance.Color` (0,70 0,74 0,82) supaya tetap hitam saat kena matahari
- Belum tersambung ke sistem senjata, belum ada animasi, belum diuji saat playtest
- Aset grup baru: 138222087103484 (Rifle)

## 2026-12-27: Bahan carbine disamakan

- Carbine_A: ring handguard, undakan depan receiver, dan garis rumah magazin sekarang memakai bahan yang sama dengan badan (warna, kilap, logam)
- Kedua carbine: tepi aus, goresan, dan bintik dikurangi supaya rel dan badan tidak belang
- Hanya tekstur yang diganti; tekstur di dalam file GLB masih versi sebelumnya
- Aset grup baru: 134440362042713 (warna A), 103604680100407 (kilap A), 74998416613964 (logam A), 139639180052272 (warna B)
- Tidak dipakai lagi: 127420925527967, 135590122622009

## 2026-12-27: Warna baja carbine

- Pintu selongsong, ring handguard, pelatuk, pin, dan garis rumah magazin digelapkan; sebelumnya terlalu terang dan tampak belum dicat
- Pipa popor Carbine_A dari hampir putih jadi perak
- Hanya ColorMap yang diganti; tekstur di dalam file GLB masih versi sebelumnya
- Aset grup baru: 127420925527967 (Carbine_A), 135590122622009 (Carbine_B)

## 2026-12-27: Carbine bertekstur

- Carbine_A dan Carbine_B di `WeaponModels` dan `PajanganSenjata` diganti versi bertekstur: tepi aus, bayangan celah, bintik polymer, variasi kilap (1024 per senjata)
- Warna dicocokkan dengan tampilan Blender lewat pengukuran di cahaya Test Fire
- Poligon tersembunyi dipangkas: Carbine_A 13.272 jadi 10.020, Carbine_B 11.192 jadi 8.558 segitiga
- Titik pasang dan `MagazineJoint` tidak berubah
- Aset grup yang dipakai: 91253445739788 (Carbine_A), 73919883017037 (Carbine_B)
- Tidak dipakai lagi: 137958363069682, 103119805642775, 78494147938209, 120334198963161, 100026815457572

## 2026-12-27: Dua model carbine masuk ke Studio

- `ReplicatedStorage.WeaponModels`: Carbine_A (popor perak, 13.272 segitiga) dan Carbine_B (popor segitiga, 11.192 segitiga); masing-masing 13 part, panjang sekitar 3,05 stud
- `Root` jadi PrimaryPart; titik pasang: GripRight, GripLeft, Muzzle, Eject, MagazinePoint, Aim
- Magazin tersambung lewat Motor6D `MagazineJoint` supaya bisa dilepas saat reload; peluru ikut magazin
- `Workspace.PajanganSenjata`: satu contoh tiap senjata di depan spawn, hanya untuk dilihat, boleh dihapus
- Belum tersambung ke sistem senjata, belum ada animasi, poligon belum dipangkas; belum diuji saat playtest
- Aset grup baru: 137958363069682 (Carbine_A), 103119805642775 (Carbine_B), 78494147938209 (tekstur warna)

## 2026-12-26: Perbaikan rumah yang menghadap tembok

- 3 rumah yang mukanya menghadap tembok diputar ke arah yang lebih lapang; satu di antaranya diganti dari ranch bergarasi jadi bungalow
- Atap garasi ranch disejajarkan dengan atap utama, ujungnya tidak lagi menembus
- Warna rumah yang berdekatan dibuat berbeda
- Jalan setapak disambung ke teras
- Jumlah tipe sekarang: bungalow 10, pascaperang 9, stucco Spanyol 8, ranch 5
- Aset grup baru: 124055426596175, 104239593972002 (mesh), 93329396012615 (data)

## 2026-12-26: 32 rumah diganti gaya Los Angeles selatan

- Rumah atap pelana lama diganti 4 tipe: bungalow (9), rumah pascaperang (9), stucco Spanyol (8), ranch bergarasi (6)
- Bentuk, warna, dan arah tiap rumah bervariasi; sebagian dapat halaman, pagar, jalan setapak, dan kotak surat
- Sebagian rumah dilebarkan atau dimundurkan; jarak ke bangunan lain minimal 3 m, tidak ada dinding di atas jalan
- 6 tekstur baru: jendela/pintu/garasi, genteng tanah liat, sirap abu, papan biru, kuning, dan putih
- 28 properti kecil di tapak rumah dibuang, 24 properti baru ditambah
- Uji: 32 dari 32 jalur pagar ke pintu bisa dilewati, 32 dari 32 atap bisa dipijak; sekitar 60 FPS di PC, 134 ribu segitiga, 179 draw call di area rumah. HP belum diuji
- Aset grup baru: 117009722303878, 107768108779091 (mesh), 139039635023461 (tekstur), 74256679045163 (data)

## 2026-12-26: Garasi tim A dan B dibangun ulang

- Halaman garasi dipotong mengikuti tepi trotoar; tumpang tindih dengan jalan dan trotoar sekarang 0
- Garasi 3 petak terbuka: rak, meja kerja, papan alat, lampu, pintu gulung, garis petak, panah keluar, noda oli
- Tambahan: kantor kecil, tempat isi bensin, tembok keliling, lampu sorot, tiang pengaman, kontainer, properti bengkel
- Warna tim: A biru (EASTSIDE AUTO & TIRE), B merah (HOP OUT); bentuk dan tata letak sama
- Pola noda trotoar diperbesar supaya tidak kelihatan berulang
- Uji: 6 petak mobil, 6 jalur keluar, dan 10 titik spawn bebas halangan (22 dari 22); 60 FPS di PC
- Penanda spawn dan mobil tidak dipindah
- Aset grup baru: 128503864462199, 100917663442071 (mesh), 95975740468192 (data)

## 2026-12-26: Skala gedung, sudut tembok, dan atap

- Gedung, pintu, jendela, tangga, dan papan toko 25% lebih besar (tinggi pintu sekitar 8,8 stud, tinggi lantai 12 stud); properti kecil 20% lebih besar
- Jalan, denah, titik spawn, posisi mobil, dan pusat zona tidak berubah
- Sudut tembok rapat lagi: 454 dari 454 sudut. Celah itu akibat perbaikan kedip sebelumnya yang ikut menggeser tembok
- Kaki tembok dan lis atap menyambung di sudut
- 32 rumah punya collider atap miring; kanopi toko dan teras juga
- Grafiti dirapatkan ke tembok, dari sekitar 0,3 stud jadi sekitar 0,08 stud
- Relief bata dan genteng dihalusin, arah genteng dibetulkan, pinggir atap jadi papan kayu
- Uji di Studio: 8 atap bisa diinjak, 49 dari 49 tangga bisa dinaiki, 60 FPS di PC
- Isi `Visual`, `Properti`, dan `Kolider` di `Workspace.City` diganti; `Penanda` tetap
- Aset grup baru: 124250338929578, 134182135316868, 98943342332377 (mesh), 98626525229480 (normal), 123622754841028 (data)

## 2026-12-26: Kota tidak mengkilat dan tidak kedip lagi

- Normal map dan roughness map dipasang di tembok, jalan, tanah, atap, jendela, dan pintu
- Grafiti, papan toko, daun, dan jeruji memakai roughness saja
- Sekitar 1.600 permukaan yang nyaris berimpit dipisahkan (bawah pintu, marka jalan, grafiti, plint, atap, dan lainnya); pemindaian ulang menemukan 0
- Papan toko sudah tampil. Tembok kuning tua dan gedung bata latar yang sempat polos sudah diperbaiki
- Pagar kawat lapangan basket diganti pagar jeruji karena teksturnya gagal diolah Roblox
- `EnvironmentSpecularScale` jadi 0.35
- Kota sekarang ada di `Workspace.City` (dipindah dari `Map1_Kota` oleh rekan tim); hanya isi `Visual` dan `Properti` yang diganti
- Uji di Studio (PC): 60 FPS, 105-182 ribu triangle dan 118-251 draw call di dua titik uji
- Aset grup baru: mesh 84830936828615, 89646296152041, 107951462860453; normal 103398980893968, 121386742107096; tekstur 75926402259489

## 2026-12-26: Map 1 Kota masuk ke Roblox Studio

- Seluruh kota terpasang di `Workspace.Map1_Kota` (Visual, Properti, Kolider, Penanda)
- Total 308 ribu triangle, turun dari 1,34 juta di versi Blender
- Jendela, pintu, grafiti, papan toko, dan daun diganti jadi tekstur
- 2.364 collider sederhana: gedung, tangga, pagar, atap, properti, dan batas map
- 21 penanda: 10 spawn, 6 posisi mobil, 5 pusat zona
- Lighting diubah ke suasana sore; Baseplate jadi tanah di luar kota; SpawnLocation dipindah ke garasi tim A
- Papan toko pertama ditolak moderasi Roblox. Nama soal alkohol, rokok, senjata, dan sejenisnya diganti
- Uji di Studio (PC): 13 dari 13 tangga yang dites bisa dinaiki, 60 FPS, sekitar 92 ribu triangle dan 106 draw call di satu titik uji. Belum dites di HP
- Aset grup: mesh 125495428380828, 74711711662827, 92332949885360; tekstur 140362224622835, 126431841268595; papan 74650783175121; data 89705499099087. Tidak terpakai: 71397566411007 (data lama), 117726552894736 (papan ditolak)

## 2026-12-26: Tangga dan grafiti Map 1 dirombak

- Tangga luar sekarang utuh: rangka miring, anak tangga rapat, bordes, pagar, dan tiang
- Balkon apartemen dibuka di titik tangga supaya bisa dilewati
- Grafiti jadi 909 buah dalam 9 jenis (coretan, throw-up, karya besar, semprotan, huruf roller, poster, simbol, cat tutupan, mural)
- 38 properti yang menghalangi tangga dihapus
- Font tambahan: Permanent Marker, Knewave, Rubik Bubbles, Rubik Wet Paint (Google Fonts, lisensi terbuka)

## 2026-12-26: Map 1 Kota, versi Blender pertama

- Generator kota di `maps/Test Fire/blender/` (`city.py` dijalankan di Blender 5.3)
- Gaya: kota gangster sore hari, jalan melengkung sesuai denah versi 2
- 106 gedung di area main, 10 di antaranya beratap bisa dinaiki; 96 gedung latar
- Properti hidup kota tanpa mobil: palem, tiang listrik, tempat sampah, halte, lapangan basket, skatepark, dan lainnya
- Penanda spawn, posisi mobil, dan pusat zona sudah dipasang
- Belum ada di Roblox Studio; material belum di-bake
- Font tulisan (Anton, Bangers, Rubik Spray Paint, Sedgwick Ave Display) dari Google Fonts, lisensi OFL

## 2026-12-26: Versi awal map "Test Fire"

- Titik awal: Baseplate 2048 x 2048 studs dan satu SpawnLocation di tengah
- Lighting bawaan template (jam 14.30, Sky, Atmosphere, Bloom, SunRays)
- Setelan pemain bawaan: kecepatan jalan 16, tinggi lompat 7.2
- Belum ada script, model, atau UI
