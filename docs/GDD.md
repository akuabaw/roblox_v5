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
| Ban map     | 20 detik        | Tiap tim ban 1 dari 3 map; sisanya dimainkan. Jika ban sama, pilih acak dari 2 sisanya |
| Persiapan   | 15 detik        | Pilih senjata dan mobil, barrier spawn aktif                                           |
| Hop out     | 0 detik         | Barrier terbuka, tim berangkat                                                         |
| Tempur      | maks. 120 detik | Zona mengecil sampai salah satu tim habis                                              |
| Hasil ronde | 5 detik         | Skor, MVP ronde, respawn                                                               |

### Spawn

- Tim A (5 pemain) dan Tim B (5 pemain) muncul di dua titik yang
  berjauhan.

- Tiap spawn menyediakan 3 mobil, satu dari tiap jenis. Kapasitas 2
  orang per mobil, total 6 kursi.

- Titik spawn ditukar setelah ronde 4. Saat deuce, ditukar tiap ronde.

### Aturan skor

- Ronde 1 adalah **pistol round**: hanya secondary.

- Mulai ronde 2, pemain bebas memilih 1 primary dan 1 secondary (tanpa
  sistem uang).

- Menang jika meraih **5 ronde**.

- **Deuce** pada 4-4: harus unggul 2 ronde.

- Batas deuce: jika skor 5-5, match berakhir draw (maksimal 10 ronde).

- Jika waktu habis dan zona sudah minimum, damage zona naik terus sampai
  ada pemenang.

## GDD: Senjata, mobil, zona, vest, healing, map

### Senjata (angka awal; HP 100 + vest 100)

| Slot      | Model          | Karakter                         | Damage badan | Peluru/menit | Magazine | Recoil        |
|-----------|----------------|----------------------------------|--------------|--------------|----------|---------------|
| Primary   | Rifle          | Sakit, recoil naik kuat          | 32           | 530          | 30       | Tinggi        |
| Primary   | Wraith         | Jarak dekat, tembakan cepat      | 21           | 600          | 30       | Rendah        |
| Primary   | Bastion        | Serbaguna, primary bawaan        | 28           | 600          | 30       | Sedang        |
| Primary   | Warden         | Damage tinggi, lambat            | 36           | 450          | 25       | Tinggi        |
| Secondary | Viper          | Pistol bawaan, pistol round      | 24           | 350          | 15       | Rendah        |
| Secondary | Talon          | Seimbang                         | 28           | 300          | 12       | Sedang        |
| Secondary | Raptor         | Sakit, lambat                    | 45           | 180          | 7        | Tinggi        |
| Secondary | Cobra          | Terkuat dari mobil, boros peluru | 16           | 900          | 20       | Tinggi        |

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

- Pemain spawn dengan tangan kosong; senjata keluar setelah tekan 1, 2, atau 3.
  Tekan tombol yang sama lagi untuk menyimpannya.

- Lari 24 studs/detik (angka awal), jalan biasa 12. Lari tidak berlaku
  saat aim atau memakai heal/vest.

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

- Tinggi lompat 4,5 studs (angka awal; bawaan Roblox 7,2). Tiap lompatan memakai
  15% energi dan menunda pengisian 1 detik. Saat energi habis pemain tetap bisa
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
| Rifle           | 2,4 dtk | 600 studs | 0,9°        |
| Wraith          | 1,9 dtk | 400 studs | 0,35°       |
| Bastion         | 2,5 dtk | 600 studs | 0,55°       |
| Warden          | 2,5 dtk | 700 studs | 1°          |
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
  Turun boleh saat mobil jalan; pemain muncul di sisi yang tidak
  terhalang. Mobil yang terbalik menegakkan diri sendiri.
  Badan pemain tidak bisa mendorong mobil yang diam.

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

Tiap ban punya HP sendiri (awal 60), terpisah dari HP mobil, dan
dihitung server. Ban kembali utuh di ronde baru.
Peluru yang kena ban tidak mengurangi HP mobil.

### Zona

| Tahap | Mulai (detik) | Radius (dari awal) | Damage di luar |
|-------|---------------|--------------------|----------------|
| 1     | 0             | 100%               | 2 HP/detik     |
| 2     | 40            | 60%                | 5 HP/detik     |
| 3     | 70            | 30%                | 10 HP/detik    |
| 4     | 100           | 10%                | 20 HP/detik    |

Pusat zona dipilih acak dari daftar titik yang sudah diuji di tiap map.
Lingkaran berikutnya tampil di minimap sebelum menyusut. Damage zona
menembus vest.

### Vest dan healing

| Item    | Stok        | Waktu pakai (awal) | Efek             |
|---------|-------------|--------------------|------------------|
| Healing | Tanpa batas | 4 detik            | HP kembali 100   |
| Vest    | Tanpa batas | 5 detik            | Vest kembali 100 |

Saat memakai item, pemain berjalan pelan (awal 8 studs/detik, normal 12)
dan tidak bisa menembak. Aksi
tidak batal saat ditembak; hanya batal jika dibatalkan pemain atau naik
mobil.

### Suara

- Langkah, lompat, dan jatuh memakai suara bawaan Roblox. Di dalam mobil
  tidak ada suara langkah.
- Suara tempur dibuat dengan
  `tools/make_sounds.ps1`, kecuali Wraith, Warden, dan Bastion. Wraith:
  letusan teredam `assets/sounds/Wraith2.wav` dan gemanya `Silenced_Echo.wav`.
  Warden: letusan dan gema dari rekaman `assets/sounds/wraith.mp3` lewat
  `tools/make_wraith_sounds.ps1`.
  Bastion: `assets/sounds/Bastion.wav` dan gemanya `Bastion_Echo.wav`.
- Tembakan dua lapis: letusan tajam sampai sekitar 500 studs, gema rendah
  sampai sekitar 1.500 studs, makin jauh makin kecil.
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
| Ranked 5v5 | 10, semua pemain asli | Privat          | Ya     | Setelah pemain cukup ramai     |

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

- Match (Test Ingame) khusus Casual dan Ranked. Script FFA lama di sana, dengan
  map acak dari Bukit, Pantai, dan PusatKota, hanya sisa untuk tes di Studio
  sampai alur ronde 5v5 dibuat, dan tidak dikembangkan lagi.

- Tiap map 5v5 dikelilingi dinding tak terlihat `BatasMap` di folder `Tabrakan`,
  rapat di tepi kota supaya pemain tidak naik ke gunung atau keluar ke laut.

- Senjata dipilih bebas lewat menu tes (M) sampai ada loadout.

- Selesai saat ada yang mencapai 25 kill, atau kill terbanyak setelah 10
  menit. Hasil 3 besar tampil 10 detik, lalu skor direset dan match baru
  dimulai di arena yang sama.

**Casual 5v5**

- Antre paling lama 45 detik, lalu slot kosong diisi bot. Pemain asli
  dibagi rata ke dua tim.

- Pemain baru boleh menggantikan bot di awal ronde berikutnya.

- Bot diberi tanda BOT. Kill terhadap bot tidak dihitung untuk quest.

- Versi pertama: bot tidak menyetir, hanya berjalan kaki atau menumpang, dan
  muncul lebih dekat ke zona.

**Ranked 5v5**

- Harus 10 pemain asli. Tidak ada bot dan tidak ada pengganti, kecuali
  pemain yang sama rejoin.

- Mencari rating berdekatan (±100), melebar tiap 15 detik. Selisih rating
  tertinggi dan terendah dalam satu party maksimal 300; diperketat ke 200
  saat game sudah ramai.

- Pemain keluar: rating turun dan cooldown antrean.

### Matchmaking

- Antre solo atau party sampai 5. Party diantrekan sebagai satu kelompok.

- Antre bisa dimulai dari menu Lobby atau **sambil main FFA**, karena keduanya
  di server yang sama. Antrean disimpan di MemoryStore yang dibaca semua server.

- Party: anggota boleh main FFA, latihan, atau diam di menu tanpa keluar dari
  party. Saat match ketemu, seluruh party dipindah bersama ke Match.

- Selama antre tampil tulisan kecil "Searching...". Saat match ketemu tampil
  "Match Found" dengan tombol Accept, 10 detik.

- Semua pemain match dipindah ke satu server privat yang sama, walaupun
  berasal dari server berbeda. Skor FFA disimpan sebelum pindah.

- Pemain di region yang sama didahulukan supaya ping rendah.

- Setelah match, Play Again mengantrekan party yang sama.

| Kejadian                                | Penanganan                                                                  |
|-----------------------------------------|-----------------------------------------------------------------------------|
| Match ketemu saat pemain masih loading  | Undangan disimpan, dibaca begitu pemain sampai                              |
| Pemain keluar dari game saat antre      | Terhapus dari antrean setelah sekitar 30 detik                              |
| Tidak menekan Accept atau gagal pindah  | Casual: diganti bot. Ranked: match batal, yang lain kembali ke antrean depan |

### Ranked

Rating awal 1000. Naik/turun dihitung dengan ELO antar rata-rata tim (K
= 32). Draw bernilai 0,5: tim dengan rating lebih rendah naik sedikit,
tim yang lebih tinggi turun sedikit. Draw tidak dihitung sebagai menang
untuk quest.

| Tier     | Rating (awal) |
|----------|---------------|
| Rookie   | di bawah 1000 |
| Bronze   | 1000-1099     |
| Silver   | 1100-1199     |
| Gold     | 1200-1349     |
| Platinum | 1350-1499     |
| Diamond  | 1500-1699     |
| Master   | 1700-1899     |
| Legend   | 1900 ke atas  |

### Quest hadiah

| Quest    | Target             | Hadiah (koin) |
|----------|--------------------|---------------|
| Harian   | Main 3 match       | 100           |
| Harian   | 10 kill            | 120           |
| Harian   | Menang 1 match     | 150           |
| Mingguan | Menang 10 match    | 800           |
| Mingguan | 20 kill dari mobil | 600           |

Kill dan match di FFA ikut dihitung untuk quest. Untuk quest menang, FFA
dihitung menang jika masuk 3 besar.

### Claim daily

| Hari | 1   | 2   | 3   | 4   | 5   | 6   | 7          |
|------|-----|-----|-----|-----|-----|-----|------------|
| Koin | 50  | 75  | 100 | 125 | 150 | 200 | 400 + skin |

Reset pukul 00.00 UTC (07.00 WIB). Bolong satu hari mengulang dari
hari 1. Koin hanya untuk kosmetik (skin senjata dan mobil), tidak
menambah kekuatan.

## PRD: Tujuan dan requirement

Target rilis awal (MVP) adalah satu match 5v5 yang adil dan stabil dari
antrean sampai hasil, lalu ranked, quest, dan daily.

### Target terukur (usulan)

| Metrik                    | Target                       |
|---------------------------|------------------------------|
| Waktu antre casual        | maksimal 45 detik, lalu bot  |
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

- Menu Play di Lobby (sementara, sebelum antrean Fase 4): FFA masuk
  arena di Lobby, Casual masuk server privat bersama pemain lain dari lobby yang
  sama, Ranked masih terkunci. Client hanya mengirim nama mode; tujuan, server,
  dan kunci mode ditentukan server.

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
| Data         | Profil, rating, koin, progres                            | DataStoreService dengan session locking (mis. ProfileStore)       |
| Client       | Kamera, input, recoil, HUD                               | LocalScript dan ModuleScript                                      |
| Config       | Statistik senjata, mobil, zona, ronde, hadiah            | ModuleScript di ReplicatedStorage (hadiah diverifikasi di server) |

Gameplay memakai **Server Authority** Roblox (Workspace.AuthorityMode =
Server): simulasi yang sama berjalan di server dan client, dan server yang
menentukan hasilnya. Logika senjata dan mobil ada di
ReplicatedStorage/Simulation, bukan di Services; Controllers hanya untuk
kamera, efek, dan HUD.

Badan pemain dan mobil digerakkan lewat fisika (kecepatan atau constraint).
Jangan menulis CFrame tiap langkah: itu dianggap teleport, sehingga di layar
pemain lain gerakannya patah-patah.

ReplicatedStorage/Simulation/ Combat  
ServerScriptService/Services/ Round, Zone, Match, Data,
Quest, Daily  
ReplicatedStorage/Config/ Weapons, Vehicles, Zone, Rules, Rewards  
ReplicatedStorage/Remotes/  
StarterPlayerScripts/Controllers/ Camera, Weapon, Vehicle, HUD  
ServerStorage/Maps/ Kota, Pelabuhan, Gurun

State ronde dikendalikan satu mesin status: Waiting → MapBan → Prep →
Combat → RoundEnd → MatchEnd. Sistem lain hanya membaca state ini,
sehingga tidak saling tabrakan.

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
| Ban map               | 3 kartu map                                                            | P1        |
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

- [ ] **Fase 1, combat (90%).** 1 rifle + 1 pistol placeholder, hit server,
  recoil, HP, vest, heal; baru tambah senjata lain lewat config. Gerbang:
  1v1 terasa enak di PC dan HP.

- [ ] **Fase 2, mobil (80%; dimulai sebelum gerbang Fase 1 lolos, keputusan pemilik).** 1 mobil dulu: handling, 2 kursi, tembak
  secondary, HP mobil, ban pecah; lalu 2 jenis lain. Gerbang: tidak ada
  bug terbang atau pemain tersangkut.

- [ ] **Fase 3, FFA lalu ronde (20%).** FFA dulu (respawn dan skor), lalu state
  machine, tim 5v5, spawn, pistol round, skor, deuce, zona, spectate. Jumlah
  pemain per match tidak dikunci 10. Gerbang: playtest 10 orang menyelesaikan
  3 match.

- [ ] **Fase 4, online.** Lobby, party, antrean, teleport, simpan data. Antre
  dari Lobby dulu, lalu dari FFA, terakhir bot untuk Casual.
  Gerbang: match jalan dari antrean sampai kembali ke lobby.

- [ ] **Fase 5, progres.** Ranked, quest, daily, koin. Gerbang: tidak
  bisa klaim dobel.

- [ ] **Fase 6, konten final.** Pasang model dan UI final, map 2 dan 3,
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
| Antrean 10 pemain sulit penuh saat game masih sepi | FFA tanpa antre, Casual diisi bot, Ranked dibuka setelah ramai; custom room dengan kode |
| Vest dan heal tanpa batas membuat ronde molor      | Jalan pelan saat memakai item, zona menembus vest; atur waktu pakai dari hasil playtest |
| Scope terlalu besar                                | Tahan P2; map 2 dan 3 setelah gameplay stabil                                           |
| Cheat (aimbot, speed)                              | Validasi server, log, dan report                                                        |

Sudah diputuskan untuk Fase 0:

- ☑ ~~Kamera third person.~~

- ☑ ~~Pengemudi boleh menembak.~~

- ☑ ~~Healing dan vest tidak batal saat ditembak.~~

- ☑ ~~Skor 5-5 berakhir draw.~~

- ☑ ~~Nama final: Versus 5.~~
