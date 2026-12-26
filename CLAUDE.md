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
- `src/` disusun sesuai lokasi di Roblox Studio.
- `maps/` berisi catatan properti map, bukan file place.
- Catat setiap perubahan di `CHANGELOG.md`.
