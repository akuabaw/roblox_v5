# GDD & PRD: Versus 5 (5v5 PvP Roblox)

Dec 26, 2026 · @Mastermind

## Ringkasan dan referensi

Versus 5 adalah PvP 5v5 berbasis ronde di Roblox: tim turun dari titik
berjauhan, bergerak pakai mobil, lalu bertarung di dalam zona yang
mengecil. Tim pertama yang meraih 5 ronde menang, dengan aturan deuce;
skor 5-5 berarti draw.

| Hal          | Keputusan                                          |
|--------------|----------------------------------------------------|
| Genre        | Tactical shooter PvP, third person                 |
| Platform     | PC dan mobile; kontrol mobile dirancang sejak awal |
| Mode         | FFA, Casual 5v5 (diisi bot), Ranked 5v5            |
| Alat         | Roblox Studio (Luau), Blender, Figma               |
| Pilar desain | Aim adil, rotasi mobil, tempo cepat                |

### Referensi: V3 PVP (FiveM)

| Yang tercatat di V3 PVP                                                                                            | Diterapkan di Versus 5                                |
|--------------------------------------------------------------------------------------------------------------------|-------------------------------------------------------|
| [Ranked 5v5 “Hopouts”, ban map, menang di 4 ronde](https://www.v3pvp.com/)                                         | Ban map; target dinaikkan ke 5 ronde + deuce          |
| [8 tier ranked, ELO awal 970](https://www.v3pvp.com/)                                                              | 8 tier dengan nama sendiri, rating awal 1000          |
| [Party sampai 5, pemain solo diisikan ke tim](https://www.v3pvp.com/)                                              | Sama                                                  |
| [Pistol Arena, Rifle Arena, practice range](https://www.v3pvp.com/)                                                | Practice range masuk setelah rilis awal               |
| [Versi lama: armor dan health unlimited, modifikasi mobil](https://forum.cfx.re/t/v3-pvp-fivem-pvp-server/4778431) | Vest dan healing tanpa stok; modifikasi mobil ditunda |

Halaman publik V3 PVP tidak merinci alur ronde, mobil, atau zona. Aturan
bagian itu di dokumen ini berasal dari konsep Versus 5 dan usulan
desain. Angka bertanda “awal” adalah titik mulai untuk playtest.

Yang ditiru hanya pola gameplay. Nama, logo, UI, model, dan map dibuat
sendiri.

## GDD: Alur match dan ronde

Satu match terdiri dari ronde-ronde pendek; satu nyawa per ronde, dan
ronde selesai saat satu tim habis.

| Fase        | Durasi (awal)   | Yang terjadi                                                                           |
|-------------|-----------------|----------------------------------------------------------------------------------------|
| Ban map     | 20 detik        | Tiap pemain satu suara ban; map dengan suara paling sedikit dimainkan                  |
| Perkenalan  | 10 detik        | Sekali di awal match: kamera menampilkan Team A di spawn-nya, lalu Team B              |
| Persiapan   | 15 detik        | Pilih senjata dan mobil, barrier spawn aktif                                           |
| Hop out     | 0 detik         | Barrier terbuka, tim berangkat                                                         |
| Tempur      | tanpa batas     | Zona mengecil bertahap sampai salah satu tim habis                                           |
| Hasil ronde | 5 detik         | Skor, MVP ronde, respawn                                                               |
| Podium      | 8 detik         | Sekali setelah match: tim pemenang berjejer dengan nama, K / D / A, dan damage         |

- **Ban map:** semua pemain dari kedua tim memilih bersamaan, satu pemain satu
  suara, dan suaranya digabung. Seri, atau tidak ada yang memilih, diundi. Bot
  tidak ikut memilih. Ban selesai lebih cepat kalau semua sudah memilih. Server
  yang dibuka lagi memakai map yang sama tanpa ban ulang.

- **Podium:** tempatnya berbeda tiap map (`Config/Maps`): pasir pantai, simpang
  kota, dan jalan menurun di bukit. Kill terbanyak berdiri di tengah. Yang
  kalah ikut menonton. Saat draw, tiap pemain melihat timnya sendiri; kedua tim
  berjejer di dua tempat berbeda supaya tidak bertumpuk.

### Spawn

- Tim A (5 pemain) dan Tim B (5 pemain) muncul di dua titik yang
  berjauhan.

- Tiap spawn menyediakan 3 mobil: 2 Sport dan 1 Sedan. Kapasitas 2
  orang per mobil, total 6 kursi. SUV belum dipakai.

- Mobil hanya bisa dinaiki tim pemiliknya, sebagai pengemudi maupun penumpang.
- Warna mobil mengikuti tim: Team A biru, Team B merah. Kalau pengemudinya
  memasang skin untuk jenis mobil itu, mobil berubah ke skin itu dan tetap memakainya setelah ia
  turun, sampai pemilik skin lain menyetir atau ronde berganti. Skin penumpang
  tidak berpengaruh.

- Titik spawn ditukar setelah ronde 4. Saat deuce, ditukar tiap ronde.

### Aturan skor

- Ronde 1 adalah **pistol round**: hanya secondary.

- Mulai ronde 2, pemain bebas memilih 1 primary dan 1 secondary (tanpa
  sistem uang).

- Menang jika meraih **5 ronde**.

- **Deuce** pada 4-4: harus unggul 2 ronde.

- Batas deuce: jika skor 5-5, match berakhir draw (maksimal 10 ronde).

- Ronde tidak punya batas waktu; zona yang memaksanya selesai. Kalau kedua tim
  habis bersamaan, ronde diulang tanpa poin.

- Rekan setim tidak bisa saling menembak. Ledakan mobil tetap mengenai semua orang.
  Damage hanya berlaku di fase Tempur.

- MVP ronde adalah pemain dengan kill terbanyak di ronde itu.

## GDD: Senjata, mobil, zona, vest, healing, map

### Senjata (angka awal; HP 100 + vest 100)

| Slot      | Model          | Karakter                         | Damage badan | Peluru/menit | Magazine | Recoil        |
|-----------|----------------|----------------------------------|--------------|--------------|----------|---------------|
| Primary   | Rifle          | Sakit, recoil naik kuat          | 14           | 580          | 30       | Sedang        |
| Primary   | Wraith         | Jarak dekat, tembakan cepat      | 12           | 600          | 30       | Rendah        |
| Primary   | Bastion        | Serbaguna, primary bawaan        | 12           | 600          | 30       | Sedang        |
| Primary   | Warden         | Damage tinggi, lambat            | 14           | 550          | 30       | Sedang        |
| Secondary | Viper          | Pistol bawaan, pistol round      | 9            | 350          | 15       | Rendah        |
| Secondary | Talon          | Seimbang                         | 9            | 300          | 12       | Sedang        |
| Secondary | Raptor         | Sakit, lambat                    | 12           | 180          | 7        | Tinggi        |
| Secondary | Cobra          | Terkuat dari mobil, boros peluru | 8            | 900          | 20       | Tinggi        |

Headshot mengalikan damage x2,5. Peluru cadangan tidak terbatas, tetapi
tetap perlu reload.

### Pisau (angka awal)

Setiap pemain membawa pisau Fang di slot ketiga. Menahan tombol serang
menjalankan dua gerakan bergantian:

| Gerakan | Damage | Kena setelah | Jeda ke serangan berikutnya | Lebar jangkauan |
|---------|--------|--------------|-----------------------------|-----------------|
| Tebasan | 40     | 0,2 dtk      | 0,5 dtk                     | 100°            |
| Tusukan | 55     | 0,22 dtk     | 0,6 dtk                     | 60°             |

- Jangkauan 7 studs dari tengah badan ke tengah badan. Yang kena hanya satu
  target terdekat di depan pemain, dan tembok menghalangi.

- Tidak ada headshot, peluru, reload, atau aim, jadi roll juga tidak bisa.
  Ganti senjata atau memakai item sebelum kena membatalkan serangan.

- Angkanya ada di `Config/Melee`.

### Badan pemain

- Semua pemain memakai badan yang sama: bundle Robloxian 2.0 milik Roblox, R15,
  tinggi skala 1,2 (badan sekitar 6 studs). Kepala, warna kulit, pakaian, dan aksesori tetap milik pemain.
  Lengan bawah dan telapak dikecilkan (skala di `Config/Avatar`), termasuk hitbox-nya.

- ID badan ada di `Config/Avatar`. Pemain dimunculkan oleh `Services/Spawn`,
  jadi `Players.CharacterAutoLoads` harus mati di setiap place.

### Kontrol dan aim

| Aksi               | PC                  | Mobile            |
|--------------------|---------------------|-------------------|
| Primary, secondary | 1, 2                | Tombol 1, 2       |
| Pisau              | 3                   | Tombol 3          |
| Vest, healing      | 4, 5                | Tombol VEST, HEAL |
| Tembak, reload     | Klik kiri, R        | FIRE, RELOAD      |
| Serang (pisau)     | Klik kiri           | FIRE              |
| Aim                | Tahan klik kanan    | Ketuk AIM         |
| Lari               | Tahan Shift kiri    | Ketuk RUN         |
| Roll (saat aim)    | Spasi               | ROLL              |
| Jongkok, berdiri   | Ctrl kiri           | Ketuk CROUCH      |
| Naik mobil         | F di samping pintu  | Tombol di pintu   |
| Turun dari mobil   | F                   | EXIT              |
| Gas, rem, belok    | W, S, A dan D       | Stik gerak        |
| Mark (Match saja)  | Z                   | Tombol MARK       |

- Pemain spawn dengan tangan kosong; senjata keluar setelah tekan 1, 2, atau 3.
  Tekan tombol yang sama lagi untuk menyimpannya.

- Lari 24 studs/detik (angka awal), jalan biasa 12. Lari tidak berlaku
  saat aim; saat memakai heal atau vest pemain tetap bisa lari.

- Setelah tombol arah dilepas, pemain masih melangkah sebentar sebelum diam:
  sekitar 3 studs (0,5 detik) dari jalan dan 9 studs (0,8 detik) dari lari.
  Di akhir badan tertarik ke belakang, kaki belakang merapat, lalu tubuh tegak.
  Saat aim jauh lebih singkat (0,1 detik); jongkok atau berada di udara
  membuatnya berhenti seketika, supaya posisi berlindung tetap tepat.
  Semua angka awal.

- Kecepatan tidak berubah mendadak: mulai bergerak, dan berganti antara jalan,
  lari, dan aim, memakai percepatan 34 studs/detik kuadrat (angka awal).

- Lari memakai energi, dengan atau tanpa senjata: habis dalam 6 detik, terisi
  penuh dalam 5 detik, mulai 1 detik setelah berhenti lari. Saat energi habis
  pemain tetap bisa lari, tetapi kecepatannya 18. Energi yang sudah habis baru
  bisa dipakai lagi setelah terisi 40%; sebelum itu lari tetap 18, lompat tetap
  rendah, dan energi tidak terpakai. Berlari menahan pengisian. Bar ENERGY ada
  di atas vest dan berwarna merah selama belum bisa dipakai. Semua angka awal.

- Lari biasa: primary dipegang dua tangan melintang di depan dada
  seperti tentara; badan dan senjata terayun sedikit ke kiri dan kanan mengikuti
  langkah.

- Lari saat energi habis, dan lari dengan pistol atau pisau: senjata dibawa di tangan kanan dengan laras
  turun; tangan kanan hanya terayun sedikit, tangan kiri mengikuti lari.
  Senjata panjang (Rifle, Warden) larasnya condong ke depan supaya tidak
  menembus lantai.
  Menembak, aim, atau reload mengembalikan
  pose pegang.

- Kamera bebas berputar tanpa memutar badan. Badan menghadap arah gerak,
  dan berputar ke bidikan hanya saat aim, menembak, atau menyerang dengan
  pisau. Peluru selalu mengikuti crosshair, juga saat badan masih berputar.

- Saat kamera terdorong tembok sampai dekat badan, badan sendiri memudar
  supaya tidak menutup layar. Hanya di layar pemain itu; pemain lain tetap
  melihat badannya utuh.

- Aim memakai zoom ringan (FOV 70 ke 50) tetap dari kamera bahu, tanpa
  scope atau red dot. Saat aim, sensitivitas kamera 50% dan
  kecepatan jalan 8 studs/detik (angka awal).

- Saat aim atau menembak, badan, kepala, dan senjata mengikuti arah bidik
  ke atas dan ke bawah, dan terlihat oleh semua pemain. Senjata naik ke pose aim
  dalam 0,25 detik dan badan menyusul bidikan dengan lembut; arah peluru tetap
  tepat di crosshair. Hitbox badan dan
  kepala ikut bergerak.

- Diam memegang primary atau secondary: kuda-kuda, pinggul menyamping, kaki kiri
  di depan, kaki kanan di belakang, lutut ditekuk. Berjalan: badan tetap sedikit
  menyamping, tetapi kaki melangkah wajar dan saling melewati (bukan jalan
  kepiting), sedangkan badan bergerak luwes tanpa mengguncang
  senjata: dada berlawanan arah dengan pinggul sekitar 3 derajat dan kepala
  tetap lurus. Lari cepat
  (Shift) memakai langkah lari biasa.
  Pada primary, telapak kiri menyangga laras dari bawah. Pistol dipegang di sisi kanan badan, tidak di tengah.

- Jalan dan lari tanpa senjata, serta lari cepat, memakai animasi sendiri yang
  luwes; badan ikut terayun mengikuti langkah. Saat berjalan lengan berayun lebar
  dan menyusul badan, dan bahu memutar berlawanan dengan pinggul.
- Di atas semua pose, badan condong sedikit saat kecepatan berubah, dada dan
  senjata tertinggal sedikit saat badan berputar, dan dada bernapas saat diam.
  Hanya tampilan: arah peluru tidak berubah.

- Jongkok: tekan sekali untuk turun, sekali lagi untuk berdiri; bisa dengan senjata
  apa pun, saat aim, dan saat memakai heal/vest. Kecepatan 6 studs/detik. Badan,
  hitbox, kamera, dan titik keluar peluru ikut turun, jadi pemain bisa
  berlindung di balik benda rendah. Lari, lompat, dan roll membuat pemain
  berdiri; tidak bisa berdiri jika ada benda tepat di atas kepala. Tidak
  mengubah recoil. Semua angka awal.

- Tinggi lompat 4,5 studs (angka awal; bawaan Roblox 7,2). Lompat tidak
  memakai energi, tetapi ada jeda 1 detik (angka awal) dari satu lompatan ke
  lompatan berikutnya. Saat energi habis pemain tetap bisa
  melompat, tetapi tingginya 50% (sekitar 2,25 studs).

- Lompat: satu lutut naik dan lengan terayun, lalu lutut menekuk saat
  mendarat (lebih ringan jika sambil bergerak).

- Roll hanya bisa saat aim dan di tanah: 0,7 detik, sekitar 14 studs ke
  arah gerak (ke depan jika diam), jeda 0,5 detik. Ada delapan animasi
  (empat arah dan serongnya); badan tetap menghadap bidikan. Selama aim, Spasi
  tidak melompat. Saat roll pemain tidak bisa menembak, tetapi tetap
  bisa kena tembak. Di mobile, tombol ROLL hanya muncul saat aim.

### Recoil

- Peluru tidak punya sebaran: selalu tepat ke crosshair, juga saat
  bergerak atau lompat. Recoil hanya naik, tanpa gerakan ke samping.

- Peluru dihitung server dari titik tetap di bahu kanan (0,8 studs dari tengah
  badan), sama untuk semua
  senjata dan avatar; jejaknya terlihat keluar dari laras. Jika tembok
  menghalangi sebelum titik crosshair, tanda X muncul di titik yang kena. Hanya saat aim dan
  temboknya dalam jarak 10 studs.
  Kamera 1,8 studs di kanan badan dan setinggi mata, dekat dengan bahu, supaya
  ini jarang terjadi
  (angka awal).
  Titik keluar sengaja di dalam badan: pemain yang menembak dari sudut kanan
  selalu memperlihatkan sekitar 11 sampai 15% badannya, jadi bisa ditembak balik.

- Tiap peluru mendorong lengan, bahu kanan, dan senjata ke belakang, sedikit
  mengangkat badan, dan memunculkan kilat di laras. Ini hanya tampilan.

- Tiap senjata punya tendangan naik sendiri. Setelah berhenti menembak,
  bidikan kembali ke titik sebelum peluru pertama. Tarikan pemain ke bawah
  dihitung, jadi bidikan tidak pernah turun melewati titik awal itu.

- Semua angka disimpan di satu ModuleScript config agar mudah
  di-balance.

Angka awal untuk playtest. Damage tidak berkurang oleh jarak. Key config
senjata sama dengan nama model di `ReplicatedStorage.WeaponModels`.

| Senjata         | Reload  | Jarak     | Recoil naik |
|-----------------|---------|-----------|-------------|
| Rifle           | 2,4 dtk | 600 studs | 0,65°       |
| Wraith          | 1,9 dtk | 400 studs | 0,45°       |
| Bastion         | 2,5 dtk | 600 studs | 0,55°       |
| Warden          | 2,5 dtk | 700 studs | 0,7°        |
| Viper           | 1,5 dtk | 300 studs | 1,2°        |
| Talon           | 1,6 dtk | 300 studs | 1,6°        |
| Raptor          | 1,9 dtk | 350 studs | 3°          |
| Cobra           | 1,8 dtk | 200 studs | 0,7°        |

### Mobil

| Jenis | Kecepatan (awal, studs/detik) | HP mobil (awal) | Peran          |
|-------|-------------------------------|-----------------|----------------|
| Sport | 90                            | 600             | Rebut posisi   |
| Sedan | 75                            | 900             | Serbaguna      |
| SUV   | 60                            | 1300            | Cover bergerak |

- 1 mobil berisi 2 orang: pengemudi dan penumpang.
  Pintu terdekat menentukan kursinya; kursi belakang tidak dipakai.

- Naik hanya bisa saat mobil hampir berhenti (di bawah 12 studs/detik).
  Turun boleh saat mobil jalan; pemain muncul di sisi kursinya. Kalau
  terhalang, di sisi satunya; kalau keduanya terhalang, di atap. Mobil yang terbalik menegakkan diri sendiri.
  Badan pemain tidak bisa mendorong mobil yang diam.

- Mobil yang sedang disetir (atau masih meluncur) menembus pemain, tanpa
  mendorong dan tanpa damage. Mobil parkir tetap padat, jadi bisa dipakai
  berlindung. Mobil tetap bertabrakan dengan mobil lain dan map.

- Selama di mobil, aksesoris kepala selain rambut disembunyikan dan
  kembali saat turun.

- Di dalam mobil **hanya secondary, heal, dan vest**; primary dan pisau
  otomatis disimpan saat naik dan terkunci sampai turun.

- Pengemudi dan penumpang boleh menembak. Pengemudi memegang setir dengan
  dua tangan; saat memegang pistol, tangan kiri tetap di setir. Dada,
  kepala, dan lengan mengikuti arah bidikan.

- Arah tembak dibatasi 120 derajat ke kiri dan ke kanan dari depan mobil
  untuk kedua kursi (angka awal). Di luar batas itu pistol turun, tidak
  bisa menembak, dan crosshair memudar.

- Peluru dari dalam mobil melewati orang di kursi sebelah tanpa damage.

- Mobil hancur tidak bisa dipakai lagi di ronde itu; semua mobil
  di-reset tiap ronde.
  Bangkainya tetap jadi cover.

- Di bawah 40% HP mobil berasap hitam. Saat HP habis, mesin mati dan
  mobil terbakar 4,5 detik, lalu meledak. Penumpang masih bisa turun
  selama terbakar.

- Ledakan memberi 200 damage ke yang masih di dalam, mengecil sampai nol
  di jarak 22 studs. Tembok menahan ledakan, vest menyerap dulu, dan
  mobil lain tidak ikut rusak (angka awal).

- Damage ke mobil sama dengan damage badan senjata. Peluru tembus
  jendela, dan peluru dari dalam tidak mengenai mobil sendiri.

### Ban mobil bisa pecah

Ban bisa ditembak sampai pecah; makin banyak yang pecah, makin susah
mobil dikendalikan. Penurunan di bawah adalah angka awal.

| Ban pecah | Kendali                                 | Kecepatan maksimum |
|-----------|-----------------------------------------|--------------------|
| 1 dari 4  | Mulai oleng, menarik ke sisi yang pecah | 80%                |
| 2 dari 4  | Susah dikendalikan                      | 55%                |
| 3 dari 4  | Sangat susah, hampir tidak bisa jalan   | 15%                |
| 4 dari 4  | Tidak bisa jalan                        | 0%                 |

Tiap ban punya HP sendiri (awal 25, pecah oleh 2 sampai 4 peluru), terpisah dari HP mobil, dan
dihitung server. Ban kembali utuh di ronde baru.
Peluru yang kena ban tidak mengurangi HP mobil.
Ban dan badan mobil tim sendiri tidak bisa ditembak, sama seperti rekan setim.

### Zona

Zona berjalan seperti PUBG: tiga lingkaran, dari besar ke kecil. Semua angka awal,
ada di `Config/Zone`.

| Zona    | Radius (studs) | Tampil, belum bergerak | Lama mengecil | Damage di luar |
|---------|----------------|------------------------|---------------|----------------|
| 1       | 180 (besar)    | 25 detik               | 15 detik      | 2 HP/detik     |
| 2       | 90 (sedang)    | 20 detik               | 20 detik      | 5 HP/detik     |
| 3       | 40 (kecil)     | 20 detik               | 20 detik      | 10 HP/detik    |
| Penutup | 0              | 15 detik               | 15 detik      | 20 HP/detik    |

- Letaknya acak tiap ronde. Zona 2 selalu utuh di dalam zona 1, dan zona 3 utuh
  di dalam zona 2.

- Zona 1 selalu utuh di dalam pembatas kota (`BatasMap`), jadi semua zona
  tidak pernah keluar pembatas.

- Pusat zona 1 dipilih supaya jaraknya ke spawn kedua tim berselisih paling
  banyak 200 studs. Pusat zona 3 harus bisa didatangi jalan kaki.

- Sebelum zona 1 mulai bergerak seluruh kota aman. Setelah zona 3 habis, damage naik
  5 HP/detik tiap detik, supaya heal tanpa batas tidak membuat ronde macet.

- Zona 1 tampil di minimap sejak Persiapan. Zona berikutnya baru tampil setelah zona
  sebelumnya selesai mengecil. Damage zona menembus vest dan tidak dihitung kill.

- Minimap menampilkan jalan dan bangunan dalam 150 studs di sekitar pemain, dan
  berputar mengikuti kamera; panah pemain mengikuti arah badannya. Hanya posisi
  rekan setim yang tampil, musuh tidak pernah.

- Mark: Z menandai titik yang ditunjuk crosshair. Hanya rekan setim yang melihatnya, di
  dunia (nama penanda dan jarak) dan di minimap. Kuning milik sendiri, biru milik rekan,
  merah kalau yang ditandai musuh. Titiknya diam, tidak mengikuti musuh, supaya tidak
  membocorkan posisi di balik tembok. Satu penanda per pemain, tampil 8 detik, jeda
  1 detik (angka awal). Hanya saat Persiapan dan tempur, dan hanya pemain yang hidup.

- Nametag dan backpack bawaan Roblox dimatikan di Lobby dan Match, diganti
  nametag buatan sendiri dengan tag crew di atas nama. Di Lobby tampil di atas
  pemain lain dalam 60 studs. Di Match hanya rekan setim. Lawan, termasuk di
  arena FFA, tidak diberi nama supaya posisinya tidak bocor.
- Di Match, badan rekan setim diberi garis tepi sesuai warna tim (Team A biru,
  Team B merah) yang terlihat menembus tembok. Lawan tidak diberi garis.
- Kill feed menampilkan tag crew di depan nama.
- Di Lobby, badan pemain lain bisa diklik untuk membuka profilnya: level, crew
  (atau NONE), kill, win, K/D, dan senjata favorit. Pemain yang ditunjuk kursor
  menyala, yang diklik menyala lebih terang.
- Profil pemain lain punya tombol ADD FRIEND yang membuka jendela permintaan
  teman milik Roblox. Yang sudah berteman bertulisan FRIENDS.
- **Match History** di profil, milik sendiri dan pemain lain di server yang
  sama: 10 match terakhir Casual dan 10 Ranked di tab terpisah, dan papan skor
  lengkap tiap match. FFA tidak dicatat. Yang keluar di tengah match tercatat
  kalah dan bertanda LEFT. Match Ranked yang dibatalkan admin bertanda
  CANCELLED. Selama penempatan, perubahan rating tidak ditampilkan.

### Vest dan healing

| Item    | Stok        | Waktu pakai (awal) | Efek             |
|---------|-------------|--------------------|------------------|
| Healing | Tanpa batas | 4 detik            | HP kembali 100   |
| Vest    | Tanpa batas | 5 detik            | Vest kembali 100 |

Saat memakai item, pemain tetap bisa jalan, lari, dan lompat seperti biasa,
dengan tangan kosong. Tombol senjata, tembak, atau aim membatalkannya dan
mengeluarkan senjata; setelah selesai, senjata sebelumnya dipegang lagi. Aksi
tidak batal saat ditembak; hanya batal jika dibatalkan pemain atau naik
mobil.

### Suara

- Langkah, lompat, dan jatuh memakai suara bawaan Roblox. Di dalam mobil
  tidak ada suara langkah.
- Suara tempur dibuat dengan
  `tools/make_sounds.ps1`, kecuali letusan senjata. Semua letusan dari
  dua soundpack di `assets/sounds/` dengan nama senjatanya (Bastion:
  `Bastion2.wav`; Wraith: `Wraith3.wav`), dengan gema umum `ShotEcho`. Lisensi soundpack belum dipastikan.
- Tembakan dua lapis: letusan tajam sampai sekitar 500 studs, gema rendah
  sampai sekitar 1.500 studs, makin jauh makin kecil.
- Penembak mendengar suara peluru kena badan (`assets/sounds/BulletHit.wav`),
  hanya di client-nya. Pisau memakai suara kena yang lama.
- Pemain yang mati tertembak mendengar suara mati (`assets/sounds/Death.wav`).
  Hanya dia yang mendengar; mati karena pisau, zona, atau ledakan tanpa suara ini.
  Suara mati bawaan Roblox dimatikan.
- Mesin semua mobil menyala, juga yang kosong. Saat diam semua jenis memakai
  `assets/sounds/Idlee.wav`; saat jalan berganti halus ke `Sport.wav` atau
  `Sedan.wav` sesuai jenisnya, dengan nada makin tinggi saat makin cepat.
  Terdengar sampai sekitar 300 studs. Mobil hancur tidak bersuara.
- Gema bisa dimatikan di `Config/Sounds`: `EchoEnabled = false` untuk semua
  senjata, atau `Echo = false` pada satu senjata.
- Angka awal ada di `Config/Sounds`.

### Map (3 di awal)

| Map                | Tema                 | Fokus                            |
|--------------------|----------------------|----------------------------------|
| 1\. Kota           | Jalan, gang, rooftop | Pertarungan jarak dekat-menengah |
| 2\. Pelabuhan      | Kontainer, gudang    | Cover padat                      |
| 3\. Gurun/pedesaan | Bukit, jalan terbuka | Manuver mobil                    |

Map 1 memakai model `City` (sebelumnya `Map1_Kota`), menggantikan
greybox. Titik spawn, mobil, dan zona sudah ditandai di dalamnya:
`SPAWN_A1-5`, `SPAWN_B1-5`, `CAR_A1-3`, `CAR_B1-3`, `ZONE_1-5`.

## GDD: Matchmaking, ranked, quest, daily

### Mode permainan

Semua angka di bagian ini angka awal.

| Mode       | Pemain               | Server           | Rating | Kapan dibuka                   |
|------------|----------------------|------------------|--------|--------------------------------|
| FFA        | Sampai 12, tanpa tim | Lobby, tanpa antre  | Tidak  | Pertama, saat game masih sepi  |
| Casual 5v5 | 10, kekurangan diisi bot | Privat       | Tidak  | Setelah ronde stabil           |
| Ranked 5v5 | 10, semua pemain asli | Privat          | Ya     | Saat total online minimal 20   |

**FFA**

- FFA dimainkan di Lobby, di satu arena kecil
  yang jauh dari area menu dan shooting range. Pemain hanya dipindah posisinya,
  tanpa teleport antar place, jadi anggota party tetap di server yang sama.

- Semua pemain di arena saling lawan, tanpa mobil. Pemain di luar arena tidak
  bisa memberi atau menerima damage. Paling banyak 12 pemain per arena; satu
  party masuk bersama atau tidak sama sekali. Sementara ini arena penuh berarti
  ditolak dengan pesan; antrean slot kosong belum dibuat.

- Masuk lewat PLAY, pilih FFA, lalu START. Tombol LOBBY (P) di kiri atas untuk
  kembali kapan saja. Skor pemain mulai dari nol tiap masuk; waktu match baru
  jalan saat ada pemain di arena.

- Arena: sekitar 200-250 studs per sisi, dibuat di Blender dari sedikit mesh
  yang dipakai ulang. Arena pertama: Container yard
  (`assets/arenas/container_yard/`), sekitar 9 ribu triangle dan 6 tekstur
  maksimal 1024x1024. Terpasang di Lobby (Test Fire) di pusat (800, 0, 0)
  dan terhubung ke mode FFA. Batasnya Attribute `ArenaZone` di Workspace.

- Spawn dan respawn (3 detik) di titik acak di arena, minimal 60 studs dari
  musuh terdekat, kebal 2 detik. Titiknya Part `SPAWN_FFA_n` di folder
  `Penanda` (16-20 titik).

- Layar besar di Lobby menayangkan arena secara langsung selama ada yang
  bermain. Kamera berganti tiap 6 detik antara kamera tetap (Part
  `CAMERA_FFA_n` di folder `Penanda`) dan kamera di belakang seorang pemain.
  Kamera pemain lepas saat ia keluar arena. Arena kosong: WAITING FOR MATCH.
  Jejak peluru dan api laras ikut terlihat. Nama pemain tidak ditampilkan.
  Siarannya digambar di client yang melihat layar itu saja.

- Tiap kill mengembalikan 50 HP, paling tinggi sampai 100. Vest tidak ikut
  bertambah. Hanya di FFA.

- Angka senjata di FFA sama dengan Casual dan Ranked.

- Match (Test Ingame) khusus Casual dan Ranked. Script FFA di sana sudah
  dihapus; alur ronde dijalankan `Services/Round`, dan tiap ronde mobil disalin dari
  `ServerStorage.Vehicles`.

- Match mulai 15 detik setelah kedua tim terisi, atau langsung saat sudah 10
  pemain. Yang masuk di tengah ronde menonton dulu dan ikut di ronde berikutnya.
  Kalau satu tim keluar semua, tim yang tersisa menang. Hasil match tampil 15
  detik, lalu semua pemain dipindah bersama ke Lobby. Di Studio tanpa antrean,
  match baru dimulai di server yang sama. Di Studio satu pemain cukup untuk mulai.

- Tiap map 5v5 dikelilingi dinding tak terlihat `BatasMap` di folder `Tabrakan`,
  rapat di tepi kota supaya pemain tidak naik ke gunung atau keluar ke laut.

- Senjata dipilih bebas lewat menu tes (M) sampai ada loadout.

- Selesai saat ada yang mencapai 50 kill, atau kill terbanyak setelah 10
  menit. Hasil 3 besar tampil 15 detik, lalu skor direset dan match baru
  dimulai di arena yang sama.

**Casual 5v5**

- Match dimulai begitu ada 10 pemain. Kalau kelompok yang paling lama antre
  sudah menunggu 2 menit, match dimulai dengan pemain yang ada dan slot kosong
  diisi bot. Pemain asli dibagi serata mungkin, dan tiap tim punya minimal satu
  pemain asli. Kalau yang antre hanya satu orang atau satu party, mereka terus
  menunggu sampai ada kelompok lain; party tidak dipecah. Match yang sudah
  dimulai tetap berjalan walaupun semua lawan keluar dan tersisa bot.

- Pemain baru boleh menggantikan bot di awal ronde berikutnya.

- Bot tampil seperti pemain, tanpa tanda BOT: nama, wajah, rambut, pakaian, dan
  aksesorinya diacak tiap match dan tetap selama match itu. Itemnya hanya buatan
  Roblox, dan namanya disusun dari potongan kata, bukan diambil dari pemain asli.
  Badan dan hitbox sama dengan pemain. Kill terhadap bot dihitung untuk quest.

- Bot naik mobil timnya di 6 detik terakhir persiapan, berdua per mobil, dan
  menyetir ke dalam zona. Satu mobil disisakan untuk tiap pemain asli yang
  masih berjalan kaki di dekatnya, dan bot boleh menumpang mobil pemain.
  Tanpa mobil, atau kalau tujuannya dekat, bot berjalan kaki.

- Bot turun saat melihat musuh dalam 80 studs, saat sampai, atau saat mobilnya
  rusak. Setelah itu bot mencari musuh: mendatangi suara tembakan, tempat musuh
  terakhir terlihat, atau daerah sekitar musuh terdekat (meleset sampai 60
  studs), selalu di dalam zona berikutnya.

- Bot belum jongkok, roll, atau memakai pisau. Angkanya di `Config/Bots`.

**Ranked 5v5**

- Harus 10 pemain asli. Tidak ada bot dan tidak ada pengganti, kecuali
  pemain yang sama rejoin.

- Mencari lawan dari ±1 divisi, melebar tiap 15 detik sampai paling jauh ±4
  divisi.

- Party 4-5 orang diutamakan melawan party 3-5 orang; setelah 2 menit boleh
  melawan siapa saja.

- Syarat level, rating, party beda divisi, dan hukuman keluar ada di bagian
  Ranked di bawah.

### Matchmaking

- Antre solo atau party sampai 5. Party diantrekan sebagai satu kelompok.

- Antre bisa dimulai dari menu Lobby atau **sambil main FFA**, karena keduanya
  di server yang sama. Antrean disimpan di MemoryStore yang dibaca semua server.

- Party: anggota boleh main FFA, latihan, atau diam di menu tanpa keluar dari
  party. Saat match ketemu, seluruh party dipindah bersama ke Match.

- Selama antre tampil tulisan kecil "Searching" dengan lama menunggu, jumlah
  pemain yang antre di semua server, dan tombol Cancel. Saat match ketemu tampil
  "Match Found" 3 detik, lalu pindah. Khusus Ranked, semua 10 pemain harus menekan
  ACCEPT (Enter) dalam 10 detik dulu.

- Semua pemain match dipindah ke satu server privat yang sama, walaupun
  berasal dari server berbeda. Skor FFA disimpan sebelum pindah.

- Pemain di region yang sama didahulukan supaya ping rendah (belum dibuat).

- Setelah match, Play Again mengantrekan party yang sama (belum dibuat).

- Tombol LEAVE (P) di Match memindahkan pemain ke Lobby, dengan konfirmasi.
  Slotnya diisi bot mulai ronde berikutnya.

- Pemain yang keluar atau terputus melihat pilihan saat masuk Lobby lagi selama
  match-nya masih berjalan:
  - **Rejoin Match**: kembali ke tim yang sama, dan main di awal ronde berikutnya.
  - **Abandon Match**: tidak bisa kembali; bot memegang slotnya sampai selesai.
    Harus ditekan dua kali. Di Casual hanya dicatat lose, tanpa hukuman lain.

  Pemain harus memilih dulu sebelum bisa antre match baru. Kalau semua pemain
  keluar, match disimpan sekitar 5 menit dan dilanjutkan dari skor terakhir.

| Kejadian                                | Penanganan                                                                  |
|-----------------------------------------|-----------------------------------------------------------------------------|
| Match ketemu saat pemain masih loading  | Undangan disimpan, dibaca begitu pemain sampai                              |
| Pemain keluar dari game saat antre      | Langsung terhapus dari antrean; kalau servernya mati, setelah 30 detik      |
| Tidak menekan Accept (Ranked)           | Keluar dari antrean bersama party-nya, tanpa hukuman; yang lain tetap di antrean depan |
| Gagal pindah atau tidak sampai          | Casual: diganti bot. Ranked: setelah 60 detik match batal tanpa mengubah rating, yang sudah sampai kembali ke antrean depan |

### Ranked

Sudah dibuat (2026-12-31), kecuali hadiah akhir season. Semua angka
adalah angka awal, ada di `Config/Ranked`. Belum diuji dengan 10 pemain asli.

Syarat masuk: level 20.

Ranked terbuka saat total pemain online di semua server (Lobby dan Match)
mencapai 20, misalnya 5 di server A dan 15 di server B, dan baru tertutup lagi
saat turun di bawah 15 supaya tidak buka-tutup terus. Selama tertutup, tombolnya
terkunci dan menampilkan jumlahnya. Tiap server melaporkan jumlah pemainnya lewat
MemoryStore tiap 15 detik, dan server yang memeriksanya saat pemain masuk antrean.
Match yang sudah berjalan tidak terpengaruh kalau jumlahnya turun. Owner bisa
mengganti aturan ini dari admin menu: Open mengabaikan jumlah pemain online, Off
menutup Ranked untuk semua orang.

Yang disimpan hanya satu angka, poin rank (rating), mulai dari 1000 dan
paling rendah 0. Tier dan divisi dibaca dari angka itu. Batas tier tidak
diubah di tengah season.

Poin dasar ditentukan tier pemain sendiri, jadi makin tinggi makin sulit:

| Tier              | Menang | Kalah | Win rate supaya tidak turun |
|-------------------|--------|-------|-----------------------------|
| Iron, Bronze      | +24    | -14   | 37%                         |
| Silver, Gold      | +22    | -16   | 42%                         |
| Platinum, Diamond | +20    | -20   | 50%                         |
| Phantom, Overlord | +18    | -22   | 55%                         |

- Kekuatan lawan: 2 poin per divisi selisih rata-rata kedua tim, maksimal 6.
  Melawan tim yang lebih tinggi, menang dapat lebih banyak dan kalah hilang
  lebih sedikit; melawan tim yang lebih rendah sebaliknya.
- Partisipasi menambah atau mengurangi maksimal 6. Poinnya damage + 50 per
  kill + 25 per assist, dibandingkan dengan rata-rata tim sendiri.
- Menang selalu naik dan kalah selalu turun. Pemain yang bagus tetapi kalah
  hanya turun sedikit.
- Draw: hanya kekuatan lawan yang dihitung, jadi tim yang lebih rendah naik
  sedikit dan tim yang lebih tinggi turun sedikit. Draw tidak dihitung sebagai
  menang untuk quest.
- Urutan: (dasar + kekuatan lawan + partisipasi), dikali penalti party, dikali
  penempatan atau potongan tim yang ditinggal, lalu dibulatkan.

Party beda divisi kena penalti, dihitung per pemain dari jarak divisi ke
anggota party yang paling jauh darinya. Jarak sampai 3 divisi masih normal,
misalnya Silver 1 dan Gold 1:

| Jarak divisi  | Rating saat menang | Rating saat kalah |
|---------------|--------------------|-------------------|
| 0-3           | 100%               | 100%              |
| 4             | 75%                | 125%              |
| 5             | 50%                | 150%              |
| 6 atau lebih  | tidak bisa antre bersama | -           |

Jarak divisi = selisih `floor(rating / 100)`, juga di Overlord yang tidak punya
divisi, dan selama penempatan saat tier belum tampil.

Saat draw, penalti party tidak dihitung.

- Penempatan: 5 match pertama rating berubah dua kali lipat, dan tier baru
  tampil setelahnya. Diulang tiap awal season.
- Pemain keluar boleh rejoin. Kalau tidak kembali: dihitung kalah, ditambah
  -20, dan cooldown antrean 10 menit, 1 jam, lalu 24 jam kalau diulang. Hitungan
  pengulangan kembali ke awal tiap Senin 00.00 UTC, sama dengan quest mingguan;
  cooldown yang sedang berjalan tetap dihabiskan. Menekan Abandon Match langsung
  memulai cooldown; ratingnya dipotong saat match itu selesai.
- Tim yang ditinggal dan kalah hanya kehilangan setengah rating.
- Season sekitar 2 bulan, lalu rating ditarik setengah jalan ke 1000 (1600
  menjadi 1300). Season pertama mulai saat game rilis: isi `Ranked.Season.Start`
  dengan tanggalnya. Selama masih 0, season tidak pernah berganti. Hadiah akhir season
  belum ditentukan.
- Statistik Ranked (match, win, lose, kill, death) terpisah dari Casual. Quest "Main 3
  match" hanya Casual; kill dan win Ranked tetap dihitung untuk quest lain dan poin crew.

Ditunda: rating tersembunyi khusus untuk mencari lawan, setelah pemain ramai.

Sopir tidak mendapat poin partisipasi tambahan, karena ia juga bisa menembak.

Tiap tier punya 3 divisi selebar 100 rating; 1 paling rendah, 3 paling tinggi.
Pemain baru (1000) mulai dari Bronze 1.

| Tier     | Divisi 1     | Divisi 2  | Divisi 3  |
|----------|--------------|-----------|-----------|
| Iron     | di bawah 800 | 800-899   | 900-999   |
| Bronze   | 1000-1099    | 1100-1199 | 1200-1299 |
| Silver   | 1300-1399    | 1400-1499 | 1500-1599 |
| Gold     | 1600-1699    | 1700-1799 | 1800-1899 |
| Platinum | 1900-1999    | 2000-2099 | 2100-2199 |
| Diamond  | 2200-2299    | 2300-2399 | 2400-2499 |
| Phantom  | 2500-2599    | 2600-2699 | 2700-2799 |
| Overlord | 2800 ke atas, tanpa divisi | - | -     |

Logo tiap tier ada di `assets/ranks/` (digambar `tools/make_rank_logos.ps1`).
Iron sampai Diamond memakai lambang V, Phantom bertudung, Overlord bertanduk dan
bermahkota. Angka divisi 1-3 ada di pelat di ujung bawah logo; Overlord tidak
memakainya. Divisi 3 memakai logo penuh, divisi 2 dan 1 kehilangan sebagian
(sayap, mahkota, atau perisainya lebih retak). Logo tanpa angka selalu penuh dan
dipakai saat menyebut tier saja.
Efek bergerak (contoh: `assets/ranks/effects_preview.html`) makin megah menurut
tier: Iron sampai Gold kilau tipis yang sama, Platinum cahaya mengelilingi logo,
Diamond pecahan kristal, Phantom api ungu dan roh, Overlord kobaran api dan sinar.
Efek penuh hanya di logo besar (profil, layar ACCEPT, hasil match, podium).

Logo rank tampil di: kartu pemain dan profil di Lobby, slot party dan daftar undangan,
daftar anggota dan profil crew, layar ACCEPT, papan skor (Tab), kartu perkenalan tim dan
podium, serta hasil match dengan perubahan ratingnya. Di dalam match hanya tampil di
Ranked. Selama penempatan yang tampil adalah jumlah match-nya, tanpa logo tier.

### Quest hadiah

| Quest    | Target             | Hadiah (koin) |
|----------|--------------------|---------------|
| Harian   | Main 3 match Casual | 100          |
| Harian   | 10 kill            | 120           |
| Harian   | Menang 1 match     | 150           |
| Mingguan | Menang 10 match    | 800           |
| Mingguan | 20 kill dari mobil | 600           |

Quest main match hanya menghitung Casual. Kill di FFA tetap dihitung untuk
quest kill, dan FFA dihitung menang jika masuk 3 besar dengan minimal 1
kill. Kill terhadap bot ikut dihitung untuk quest.

Quest harian reset pukul 00.00 UTC, mingguan Senin 00.00 UTC. Hadiah
diambil dengan tombol CLAIM; kalau quest sudah selesai tetapi belum diklaim
saat reset, koinnya masuk otomatis. Untuk pemain offline, masuk saat ia main lagi.

### Claim daily

| Hari | 1   | 2   | 3   | 4   | 5   | 6   | 7          |
|------|-----|-----|-----|-----|-----|-----|------------|
| Koin | 50  | 75  | 100 | 125 | 150 | 200 | 400 + skin |

Reset pukul 00.00 UTC (07.00 WIB). Bolong satu hari mengulang dari
hari 1. Skin hari ke-7 sementara memakai skin contoh termurah
di Shop yang belum dimiliki; diatur ulang setelah skin asli ada.
Koin hanya untuk kosmetik (skin senjata dan mobil), tidak menambah
kekuatan.

### Data pemain dan leaderboard

Disimpan dengan ProfileStore (`PlayerData`), satu data per pemain, dipakai
bersama oleh Lobby dan Match. Yang sudah disimpan:

- Level. Yang disimpan total XP, level dihitung dari situ. Naik dari
  level n butuh 1000 + 250 x (n - 1) XP (`Config/Rewards`).
- Koin dan skin senjata (yang dimiliki dan yang dipakai).
- Pilihan senjata terakhir, progres quest, dan daily.
- Kill, death, match, win, dan lose Casual; FFA tidak dicatat. K/D dihitung
  dari angka ini. Assist belum disimpan.
- Kill per senjata, untuk senjata favorit di menu profil.
- Id crew yang diikuti dan waktu terakhir keluar dari crew.
- Rating Ranked (tier dihitung darinya), season, jumlah match penempatan, statistik
  Ranked, dan hukuman keluar.
- Riwayat 10 match terakhir Casual dan Ranked dengan papan skornya (sekitar 20 KB).
  Pemain disimpan sebagai UserId. Dikirim ke client hanya saat diminta.

Skin dipasang di menu SKINS Lobby, per senjata dan per jenis mobil. Yang
tampil hanya skin miliknya, ditambah warna bawaan (mobil: warna tim).
Membeli tetap di Shop. Skin mobil tidak boleh merah atau biru, supaya tidak
tertukar dengan warna tim. Skin dan harganya sekarang masih contoh.

Aturan penyimpanan:

- Hanya server yang mengubah data. Permintaan dari client (klaim, beli,
  pasang skin) hanya berisi nama barang; harga dan syaratnya dicek server.
- Perubahan terjadi di memori. DataStore dihubungi saat masuk, tiap 5
  menit, dan saat keluar, jadi banyaknya kill atau klik tidak menambah beban.
- Satu data hanya boleh dibuka satu server. Kalau dibuka server lain,
  pemain dikeluarkan dari server lama supaya data tidak dobel.
- Kalau data lambat dimuat, pemain tetap bisa bermain; hadiahnya masuk
  begitu data selesai dimuat.
- Tes di Studio memakai penyimpanan terpisah (`PlayerData_Studio`).
- Key data tidak boleh diganti nama atau artinya setelah rilis. Menambah
  key baru boleh.

Kill terhadap bot tidak masuk statistik dan leaderboard, tetapi tetap
memberi XP, koin penuh, dan progres quest.

Casual, saat semua pemain asli di tim lawan keluar dan tersisa bot:

- Setelah 4 ronde selesai (separuh match): match tetap dihitung.
- Sebelum itu: match dan win/lose tidak dihitung, tetapi XP dan koin
  tetap diberikan. Muncul tulisan "ALL ENEMIES LEFT" dan "You still earn
  XP and coins, but this match won't be scored."
- Kill dan death melawan pemain asli sebelum mereka keluar tetap dihitung.
- Pemain yang keluar dan tidak kembali sampai match selesai dicatat lose,
  juga saat match itu tidak dihitung untuk pemain yang bertahan.
- Kalau ada lawan yang kembali lewat Rejoin, match dihitung lagi.

Draw dicatat sebagai match, bukan win maupun lose.

Leaderboard (sudah dibuat, `Services/Leaderboard`) menampilkan 8 pemain teratas
dari semua server di dua papan Lobby:

| Papan       | Panel  | Isi                                              |
|-------------|--------|--------------------------------------------------|
| LEADERBOARD | Kiri   | Win Casual dan win Ranked, bergantian            |
| LEADERBOARD | Tengah | Rank: logo dan rating                            |
| LEADERBOARD | Kanan  | Kill Casual dan kill Ranked, bergantian          |
| TOP PLAYERS | -      | Level dan Rank, bergantian                       |

- Panel dengan dua isi berganti tiap 10 detik.
- Rank hanya berisi pemain yang sudah menyelesaikan penempatan, dan mulai dari
  kosong tiap season. Yang lain sepanjang masa.
- Nilai pemain dikirim tiap 2 menit dan saat keluar dari server, hanya yang
  berubah. Papan dibaca ulang tiap 2 menit.
- Rank yang utama; hadiah besar hanya di sana, karena kill dan win Casual bisa
  diatur sesama teman.
- Kalau pemain meminta datanya dihapus, hapus juga UserId-nya di semua store
  `Board_*`.

Assist: minimal 40 damage ke korban dalam 10 detik sebelum ia dibunuh
pemain lain (`Rules.Assist`). Damage: HP dan vest musuh yang benar-benar
berkurang, tanpa mobil dan ledakan. Keduanya hanya tampil di papan skor
match (Tab; di layar sentuh ketuk papan skor), tidak disimpan. Di papan
itu bot ikut dihitung, sama seperti kill. Daftar pemain bawaan Roblox
dimatikan.

Tidak ada leaderboard K/D untuk pemain; K/D hanya tampil sebagai rata-rata di
leaderboard crew.

### Crew

Sudah dibuat. Angka di bawah angka awal (`Config/Crew`).

| Hal          | Aturan                                                                      |
|--------------|-----------------------------------------------------------------------------|
| Membuat      | Level 5 dan 1.000 koin                                                      |
| Nama         | Unik, 3-14 huruf, lewat filter teks Roblox; belum bisa diganti              |
| Tag          | Unik, 3-4 huruf atau angka, lewat filter teks; tampil di nametag dan kill feed |
| Logo         | Pilih 1 dari 12 logo dan 1 dari 5 warna saat membuat; belum bisa diganti   |
| Anggota      | Maksimal 20; satu pemain satu crew                                          |
| Jabatan      | Leader, Officer, Member; Officer boleh mengundang, menjawab permintaan, mengubah Open/Request, dan mengeluarkan Member |
| Masuk        | Open: siapa pun langsung masuk. Request (awal): meminta dulu, lalu diterima. Undangan tetap bisa di keduanya |
| Keluar       | Jeda 24 jam sebelum masuk, meminta masuk, atau membuat crew lain; berlaku juga untuk yang dikeluarkan |
| Leader keluar| Pindah ke Officer terlama, lalu Member terlama                              |

- Pemain tanpa crew yang membuka menu Crew melihat daftar crew (50 teratas menurut
  poin) dengan tombol JOIN atau REQUEST, dan tombol CREATE CREW.
- Permintaan masuk tersimpan di data crew, maksimal 50, dan menunggu sampai dijawab
  walaupun Leader dan semua Officer sedang offline. Hanya Leader dan Officer yang
  melihatnya. Pemain boleh meminta ke beberapa crew; yang pertama menerima yang
  berlaku. Kalau diterima saat offline, ia sudah menjadi anggota saat masuk lagi.
- Undangan dikirim dari menu Crew atau dari profil pemain yang diklik di Lobby, hanya
  ke pemain di lobby yang sama yang belum punya crew.
- Crew yang ditinggal anggota terakhirnya dihapus, dan nama serta tag-nya bisa
  dipakai lagi.
- Level crew naik dari poin yang dikumpulkan anggotanya: kill pemain asli
  1 poin, win yang sah 10 poin. Naik dari level n butuh 100 x n poin.
  Poin tetap di crew saat anggotanya keluar.
- Leaderboard crew dibuka dari tombol LEADERBOARD di menu Crew: 50 teratas menurut
  level crew, lalu total poin, dengan level, rata-rata K/D anggota, dan jumlah
  anggota. Posisi crew sendiri selalu tampil, sampai 1.000. Rata-rata K/D memakai
  K/D Casual; anggota yang belum pernah bertanding tidak dihitung. Tidak ada
  peringkat mingguan untuk awal.
- Daftar crew untuk pemain tanpa crew menampilkan nomor urut dan rata-rata K/D yang
  sama.
- Daftar anggota diurutkan dari yang online, lalu jabatan (Leader,
  Officer, Member). Anggota online menampilkan tempatnya (Lobby, FFA,
  atau Match) dan kode pendek servernya, karena server Roblox tidak
  bernomor.
- Tiap baris anggota juga menampilkan logo rank, level, dan K/D Casual. Angkanya
  ringkasan yang disimpan di data crew, diperbarui setelah match dan saat
  anggota keluar, supaya membuka menu tidak membaca 20 profil.
- Profil anggota bisa dibuka saat online maupun offline. Di server lain
  atau offline, yang tampil adalah data terakhir yang tersimpan.
- Data crew disimpan terpisah dari profil pemain, dan daftar anggota di
  crew yang menjadi patokan. Status online cukup di MemoryStore.
- Kalau pemain meminta datanya dihapus, namanya di daftar anggota dan daftar
  permintaan crew harus dihapus juga secara manual; Roblox tidak bisa menandainya
  otomatis untuk lebih dari 4 pemain per data.
- Ditunda: chat crew, bank koin, perang crew, upload logo sendiri, dan pencarian
  nama di daftar crew.

### Admin menu

Menu untuk pengelola game, dipakai di Lobby dan Match, PC dan HP. Dibuka
dengan tombol titik koma (;), atau tombol ADMIN di layar sentuh. Hanya akun
dengan role grup di bawah ini yang menerima tampilannya.

| Jabatan                          | Lihat data, spectate, kick | Ban                | Unban | Coins                                              | Log   |
|----------------------------------|----------------------------|--------------------|-------|----------------------------------------------------|-------|
| Owner (pemilik grup dan Co Owner) | Ya                         | Sampai permanen    | Ya    | Tanpa limit, boleh menarik dan memberi diri sendiri | Ya    |
| Admin                            | Ya                         | Sampai permanen    | Ya    | 3.000 per hari, 1.000 per pemain per hari          | Ya    |
| Moderator                        | Ya                         | Paling lama 7 hari | Tidak | Tidak                                              | Tidak |

- **Jabatan** dibaca dari id role grup, bukan nomor rank. Gagal dibaca =
  bukan admin. Role yang dicabut berhenti berlaku paling lama beberapa
  menit kemudian.

- Hanya bisa menindak pemain yang jabatannya di bawahnya.

- **Ban** 1, 7, 30 hari, atau permanen lewat Ban API Roblox, berlaku di
  semua server dan ikut mengenai akun lain milik orang yang sama. Alasan
  dipilih dari daftar dan dibaca pemain; catatan bebas hanya untuk admin.
  Admin dan Moderator paling banyak 10 ban per jam.

- **Coins** untuk kompensasi, juga ke pemain yang sedang offline (masuk saat
  login berikutnya). Limit dihitung di database dan reset pukul 00.00 UTC.
  Jumlah di atas 10.000 harus diketik dua kali. Coins tidak pernah di bawah 0.

- **Spectate** tidak terlihat: di Match admin masuk tanpa tim dan tanpa
  badan, dan tidak dihitung sebagai peserta. Namanya tetap ada di daftar
  pemain Roblox. Admin yang sedang bermain tidak bisa memakainya.

- **Log**: setiap tindakan dicatat di database (30 hari terakhir terbaca
  dari menu, tidak bisa dihapus dari sana). Kick, ban, unban, coins, dan
  percobaan tanpa izin juga dikirim ke Discord. Alamat webhook hanya
  disimpan di Secrets milik game dengan nama `AdminLogWebhook`; tindakan
  tetap jalan walaupun Discord gagal.

- **Tanda otomatis (FLAGS)**: daftar pemain mencurigakan dari semua server.
  Semua jabatan bisa melihat dan menonton; Owner dan Admin bisa menghapus
  tandanya. Tanda bertambah kalau 70% dari 50 serangan yang mengenai pemain
  asli adalah headshot, kalau bergerak terlalu cepat 3 detik berturut-turut
  saat berjalan kaki, atau kalau mencoba perintah admin tanpa jabatan. Tanda
  hanya petunjuk, bukan bukti: tidak ada hukuman otomatis dan pemainnya
  tidak diberi tahu. Yang tidak bertambah terhapus sendiri setelah 30 hari.

- **Sakelar fitur** (hanya Owner), berlaku di semua server paling lama 30
  detik kemudian, tanpa publish. Match yang sudah berjalan tetap selesai,
  dan yang sedang antre dikeluarkan dari antrean.

  | Sakelar                   | Pilihan                                                                 |
  |---------------------------|-------------------------------------------------------------------------|
  | Ranked                    | Default: buka dari 20 pemain online, tutup di bawah 15. Open: buka berapa pun pemain online; level 20 dan cooldown tetap berlaku. Off: tertutup untuk semua orang |
  | Casual, FFA, Shop, Crews  | On atau Off. Shop Off tetap mengizinkan memasang skin yang sudah dimiliki; Crews Off tetap mengizinkan keluar dari crew |

- **Pengumuman** (Owner dan Admin) ke semua pemain di semua server, paling
  panjang 100 huruf, lewat filter teks Roblox, dan 30 detik sekali tiap
  admin.

- **Crew dan leaderboard** (Owner dan Admin): nama dan tag crew yang tidak
  pantas diganti dengan yang netral, dan nama lamanya terkunci selama
  crew-nya ada. Pemain bisa disembunyikan dari semua leaderboard pemain dan
  ditampilkan lagi.

- **Batal hasil match** (hanya Owner): dipilih dari 10 match Ranked terakhir
  seorang pemain, berlaku untuk semua peserta match itu. Rating dan
  win/loss kembali seperti tanpa match itu; coins, XP, kill, poin crew, dan
  cooldown tidak berubah. Satu match hanya bisa dibatalkan sekali.

- **Ditunda:** laporan dari pemain.

- **Tidak dibuat:** kotak kode bebas, god mode, terbang, senjata di match
  asli, dan mengubah rating langsung.

## PRD: Tujuan dan requirement

Target rilis awal (MVP) adalah satu match 5v5 yang adil dan stabil dari
antrean sampai hasil, lalu ranked, quest, dan daily.

### Target terukur (usulan)

| Metrik                    | Target                       |
|---------------------------|------------------------------|
| Waktu antre casual        | maksimal 2 menit, lalu bot (kalau sudah ada lawan asli) |
| Lama match                | 8-20 menit                   |
| Match selesai tanpa error | minimal 98%                  |
| FPS di HP kelas menengah  | minimal 30                   |
| Retensi hari ke-1         | minimal 20%                  |

### Requirement fitur

P0 wajib untuk playtest, P1 wajib untuk rilis, P2 setelah rilis.

| ID  | Fitur                                         | Prioritas | Diterima jika                                                                                                                      |
|-----|-----------------------------------------------|-----------|------------------------------------------------------------------------------------------------------------------------------------|
| F01 | Senjata dan hit server                        | P0        | Damage hanya ditentukan server; 8 senjata berjalan dari config                                                                     |
| F02 | Recoil                                        | P0        | Tiap senjata terasa beda; berlaku di mouse dan layar sentuh                                                                        |
| F03 | Vest dan healing                              | P0        | Tanpa stok, ada progress bar, bisa dibatalkan                                                                                      |
| F04 | Mobil 2 kursi                                 | P0        | 3 jenis; tidak terguling di jalan datar; di mobil hanya secondary; pengemudi bisa menembak; ban bisa pecah dan memengaruhi kendali |
| F05 | Sistem ronde 5v5                              | P0        | Pistol round, menang 5, deuce, dan draw di 5-5 lolos uji                                                                           |
| F06 | Zona mengecil                                 | P0        | Sinkron di semua client; damage dari server                                                                                        |
| F07 | 1 map final                                   | P0        | Rotasi mobil dan cover sudah diuji 10 pemain                                                                                       |
| F08 | Matchmaking + party                           | P1        | Antre dari Lobby dan dari FFA; pemain dari server berbeda masuk server privat yang sama; gagal teleport dicoba ulang               |
| F09 | Penyimpanan data                              | P1        | Rating, koin, progres tidak hilang atau dobel saat pindah server                                                                   |
| F10 | Ranked                                        | P1        | Hanya mulai dengan 10 pemain asli; rating berubah sekali per match; penalti leaver jalan                                           |
| F11 | Quest hadiah                                  | P1        | Progres dihitung server; hadiah hanya bisa diklaim sekali                                                                          |
| F12 | Claim daily                                   | P1        | Berdasarkan waktu server, bukan jam perangkat                                                                                      |
| F13 | 3 map + ban map                               | P1        | Ketiga map lolos uji performa                                                                                                      |
| F14 | Spectate setelah mati                         | P1        | Hanya bisa menonton rekan setim                                                                                                    |
| F15 | Practice range, leaderboard global, shop skin | P2        | Tidak mengubah keseimbangan                                                                                                        |
| F16 | Mode FFA                                      | P0        | Masuk tanpa antre; respawn tidak di dekat musuh; skor dihitung server                                                              |
| F17 | Bot di Casual                                 | P1        | Match tetap mulai saat pemain kurang dari 10; bot digantikan pemain di awal ronde                                                  |

### Di luar lingkup rilis awal

Modifikasi performa mobil, mode 2v2-4v4, turnamen, dan attachment
senjata.

### Non-fungsional

- **Anti-cheat:** server memvalidasi fire rate, jarak, garis pandang,
  ammo, dan kecepatan mobil.

- **Ping:** validasi tembakan memakai riwayat posisi (lag compensation).

- **Aturan Roblox:** isi kuesioner maturity konten dengan jujur,
  terutama untuk kekerasan senjata.

## Arsitektur teknis Roblox

Gunakan satu experience dengan dua place: Lobby dan Match. Server match
menjadi satu-satunya penentu damage, skor, dan hadiah.

- **Lobby** (start place, sekarang bernama Test Fire): menu, party, antrean,
  quest, shop, shooting range, dan arena FFA. Gerak, animasi, dan senjata sama dengan
  Match, tanpa map pertandingan dan mobil yang bisa dikendarai.

- Di Lobby senjata hanya bisa dipakai di dalam shooting range (Attribute
  `WeaponZone` di Workspace). Keluar dari sana senjata otomatis disimpan,
  dan pemain tidak bisa saling melukai. Arena FFA menjadi
  pengecualian: senjata dan damage aktif di dalamnya.

- Menu Play di Lobby: FFA masuk arena di Lobby, Casual dan Ranked masuk antrean
  masing-masing yang dibaca semua server Lobby. Client hanya mengirim nama mode; tujuan,
  server, dan syarat masuk mode ditentukan server.

- Access Control for Places di Creator Dashboard dipasang ke "Secure within
  universe only", supaya Match hanya bisa dimasuki lewat teleport dari server.

- **Match** (sekarang bernama Test Ingame): semua map 5v5 dan gameplay.
  Server privatnya untuk Casual dan Ranked.

- Senjata, mobil, dan combat hanya diedit di Match. Perubahan di satu place
  tidak ikut otomatis ke place lain.

| Bagian       | Isi                                                      | Teknologi                                                         |
|--------------|----------------------------------------------------------|-------------------------------------------------------------------|
| Lobby        | Antrean, party, quest, daily, shop                       | MemoryStoreService, TeleportService (ReservedServerId)            |
| Match server | RoundService, ZoneService, WeaponService, VehicleService | RemoteEvent, validasi server                                      |
| Data         | Profil, rating, koin, progres                            | DataStoreService dengan session locking (ProfileStore)            |
| Client       | Kamera, input, recoil, HUD                               | LocalScript dan ModuleScript                                      |
| Config       | Statistik senjata, mobil, zona, ronde, hadiah            | ModuleScript di ReplicatedStorage (hadiah diverifikasi di server) |

Gameplay memakai **Server Authority** Roblox (Workspace.AuthorityMode =
Server): simulasi yang sama berjalan di server dan client, dan server yang
menentukan hasilnya. Logika senjata dan mobil ada di
ReplicatedStorage/Simulation, bukan di Services; Controllers hanya untuk
kamera, efek, dan HUD.

Badan pemain dan mobil digerakkan lewat fisika (kecepatan, impuls, atau
constraint).
Jangan menulis CFrame tiap langkah: itu dianggap teleport, sehingga di layar
pemain lain gerakannya patah-patah.

ReplicatedStorage/Simulation/ Combat  
ServerScriptService/Services/ Round, Zone, Match, Data,
Quest, Daily  
ReplicatedStorage/Config/ Weapons, Vehicles, Zone, Rules, Rewards  
ReplicatedStorage/Remotes/  
StarterPlayerScripts/Controllers/ Camera, Weapon, Vehicle, HUD  
ServerStorage/Maps/ Kota, Pelabuhan, Gurun

State ronde dikendalikan satu mesin status: Waiting → MapBan → Loading →
Intro → Prep → Combat → RoundEnd → (Prep lagi, atau) Podium → MatchEnd.
Sistem lain hanya membaca state ini, sehingga tidak saling tabrakan.

## Pipeline Blender dan Figma

Model dan UI final baru dibuat setelah ukuran dan alur terbukti di
greybox, supaya tidak kerja dua kali.

### Blender ke Roblox

| Aset              | Jumlah  | Target triangle (awal) | Catatan                                                                    |
|-------------------|---------|------------------------|----------------------------------------------------------------------------|
| Senjata primary   | 4       | 5-8 ribu               | Pisahkan magazine dan bagian bergerak                                      |
| Senjata secondary | 4       | 2-4 ribu               | Pivot di grip                                                              |
| Mobil             | 3       | 12-18 ribu             | Roda, pintu, body terpisah; model ban utuh dan kempes; collision sederhana |
| Vest dan medkit   | 2       | 1-2 ribu               | Untuk animasi pemakaian                                                    |
| Prop map          | per map | 100-3.000              | Modular, dipakai ulang                                                     |

1.  Ukur rig dan mobil greybox di Studio, lalu bawa sebagai acuan skala
    ke Blender.

2.  Apply transform, atur pivot, beri nama WPN_AR_Body, CAR_Suv_WheelFL.

3.  Jaga tiap mesh di bawah 20.000 triangle (batas impor MeshPart).

4.  Ekspor FBX, impor lewat 3D Importer, cek skala dan collision.

5.  Animasi (pegang, reload, heal, vest, duduk menembak) dibuat setelah
    model senjata terkunci.

### Figma ke Roblox

| Layar                 | Isi utama                                                              | Prioritas |
|-----------------------|------------------------------------------------------------------------|-----------|
| HUD tempur            | HP, vest, energi, ammo, skor, timer, minimap zona, kill feed, status ban mobil | P0        |
| Persiapan ronde       | Pilih primary, secondary, mobil                                        | P0        |
| Hasil ronde dan match | Menang, kalah, atau draw; skor, MVP, perubahan rating                  | P0 / P1   |
| Lobby dan antrean     | FFA, Casual, Ranked, party, status antre, Match Found                  | P1        |
| Ban map               | 3 kartu map, nama dan jumlah suara, hitung mundur, hasil ban           | P1        |
| Perkenalan dan podium | Nama tim dan pemain; pemenang dengan K / D / A dan damage              | P1        |
| Quest, daily, ranked  | Progres dan tombol klaim                                               | P1        |
| Kontrol mobile        | Tembak, aim, heal, vest, kemudi                                        | P0        |

1.  Wireframe abu-abu dulu, frame 1920x1080 dan 844x390.

2.  Buat komponen: tombol, kartu, bar, ikon; satu palet dan satu font
    yang tersedia di Roblox.

3.  Ekspor ikon sebagai PNG, maksimal 1024x1024.

4.  Susun di Studio memakai Scale, UIAspectRatioConstraint, dan safe
    area.

## Urutan pengerjaan

Kerjakan gameplay dengan balok placeholder dulu; Blender dan Figma
berjalan paralel tetapi selalu mengikuti hasil fase Studio sebelumnya.

![Urutan 8 fase, 3 jalur kerja](images/roadmap.png)

Dalam satu baris, ketiga jalur boleh dikerjakan bersamaan.

### Checklist per fase

Pindah fase hanya jika gerbangnya lolos.

- [x] **Fase 0, fondasi.** Kunci keputusan terbuka, buat struktur
  folder, Config, Git/backup, greybox map 1. Gerbang: ukuran jalan dan
  jarak spawn disetujui (map City final: jalan sekitar 48 studs, jarak
  spawn 1.114 studs).

- [ ] **Fase 1, combat (95%).** 1 rifle + 1 pistol placeholder, hit server,
  recoil, HP, vest, heal; baru tambah senjata lain lewat config. Gerbang:
  1v1 terasa enak di PC dan HP.

- [ ] **Fase 2, mobil (95%; dimulai sebelum gerbang Fase 1 lolos, keputusan pemilik).** 1 mobil dulu: handling, 2 kursi, tembak
  secondary, HP mobil, ban pecah; lalu 2 jenis lain. Gerbang: tidak ada
  bug terbang atau pemain tersangkut.

- [ ] **Fase 3, FFA lalu ronde (95%).** FFA dulu (respawn dan skor), lalu state
  machine, tim 5v5, spawn, pistol round, skor, deuce, zona, spectate. Jumlah
  pemain per match tidak dikunci 10. Gerbang: playtest 10 orang menyelesaikan
  3 match.

- [ ] **Fase 4, online (95%).** Lobby, party, antrean, teleport, simpan data. Antre
  dari Lobby dulu, lalu dari FFA, terakhir bot untuk Casual.
  Gerbang: match jalan dari antrean sampai kembali ke lobby.

- [ ] **Fase 5, progres (95%).** Ranked, quest, daily, koin. Gerbang: tidak
  bisa klaim dobel.

- [ ] **Fase 6, konten final (95%).** Pasang model dan UI final, map 2 dan 3,
  suara, VFX, ban map. Gerbang: 30 FPS di HP.

- [ ] **Fase 7, rilis.** Balancing, anti-cheat, soft launch terbatas,
  perbaikan bug.

### Supaya tidak tabrakan

- Studio memegang ukuran dan nama objek; Blender mengikuti.

- Figma mengunci wireframe sebelum UI di-script; visual boleh diganti
  belakangan.

- Script memanggil nama attachment tetap (Muzzle, Grip, Seat1, Seat2)
  agar model bisa ditukar tanpa ubah kode.

- Matchmaking menunggu ronde stabil; ranked menunggu penyimpanan data.

## Risiko dan keputusan

| Risiko                                             | Penanganan                                                                              |
|----------------------------------------------------|-----------------------------------------------------------------------------------------|
| Fisika mobil dan tembak dari mobil tidak sinkron   | Prototipe di Fase 2, uji dengan ping tinggi sebelum lanjut                              |
| Antrean 10 pemain sulit penuh saat game masih sepi | FFA tanpa antre, Casual diisi bot, Ranked terbuka saat total online minimal 20; custom room dengan kode |
| Vest dan heal tanpa batas membuat ronde molor      | Tidak bisa menembak saat memakai item, zona menembus vest; atur waktu pakai dari hasil playtest |
| Scope terlalu besar                                | Tahan P2; map 2 dan 3 setelah gameplay stabil                                           |
| Cheat (aimbot, speed)                              | Validasi server, log, dan report                                                        |

Sudah diputuskan untuk Fase 0:

- ☑ ~~Kamera third person.~~

- ☑ ~~Pengemudi boleh menembak.~~

- ☑ ~~Healing dan vest tidak batal saat ditembak.~~

- ☑ ~~Skor 5-5 berakhir draw.~~

- ☑ ~~Nama final: Versus 5.~~
