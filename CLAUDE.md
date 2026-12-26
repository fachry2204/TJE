# Bang TIJE — Aturan Proyek

Game simulasi 3D: pemain mengelola halte bus dan melayani penumpangnya. Rancangan lengkap ada di `GAME_DESIGN.md`. Baca bagian yang terkait sebelum mengerjakan fitur.

## Arah terbaru

Game ini simulasi **manager halte**. Lihat "Arah terbaru" di GAME_DESIGN.md; bagian itu menang atas isi lama di sini dan di PROMPT.md. Aturan ada di `scripts/logika/keadaan.gd`, angka di `data/halte.json`, bangunan bertahap di `scripts/dunia/halte.gd`, panel di `scripts/ui/panel_kelola.gd`.

## Komunikasi

- Selalu balas dalam bahasa Indonesia, singkat dan jelas. Panggil pengguna "Bang Fahri".
- Pengguna menilai dengan memainkan game. Setiap selesai kerja, tulis: apa yang berubah, cara mencobanya, dan apa yang belum beres.
- Untuk hal kecil, pilih sendiri dan sebutkan pilihannya. Tanya hanya jika mengubah cerita, mesin game, biaya, atau perizinan.

## Teknologi

- Godot 4 versi stabil terbaru, GDScript dengan tipe statis. Catat versinya di sini setelah proyek dibuat: `VERSI: 4.8 stable`
- Renderer Forward+ di Windows, Compatibility di Android dan Web. Target: Android landscape dan Windows.
- Tanpa plugin tambahan kecuali benar-benar perlu.

## Struktur

```
project.godot
data/        ekonomi.json, rute.json, tahap.json, dialog/, merek.json
scenes/      dunia, halte, bus, penumpang, ui
scripts/     mengikuti nama scene
aset/        gambar, font, suara
alat/        pembuat gambar dan musik, tidak ikut di-export
referensi/   foto asli dari pengguna, jangan ikut di-export
tests/       tes logika tanpa tampilan
ASET.md      sumber dan lisensi setiap aset
```

## Aturan kode

- Angka permainan, rute, dialog dan nama merek ada di `data/`, bukan di kode.
- Nama Transjakarta, D'MASIV dan logonya hanya boleh muncul lewat `data/merek.json`.
- Logika (kas, kualitas, waktu, antrean) dipisah dari tampilan supaya bisa dites.
- Simpanan game punya nomor versi. Perubahan format tidak boleh merusak simpanan lama.
- Tulis simpanan ke file sementara, lalu ganti nama, supaya tidak rusak jika game tertutup.

## Aturan isi

- Data nyata hanya dari `GAME_DESIGN.md` bagian 2 dan folder `referensi/`. Jangan mengarang fakta. Tandai perkiraan dengan `PERLU FOTO`.
- Tidak ada wajah, suara, dialog, lagu atau lirik personel D'MASIV. Penumpang boleh menyebut nama band dan judul lagunya, lewat `merek.json`.
- Tidak menyalin aset, teks, karakter atau tampilan dari Warung Life Simulator atau game lain.
- Aset luar hanya CC0 atau berlisensi jelas, dan wajib dicatat di `ASET.md`.
- Dialog: kalimat pendek, bahasa Jakarta sehari-hari, tidak kaku.

## Performa

- Target 30 FPS stabil di HP Android kelas menengah.
- Penumpang dan kendaraan memakai pooling. Benda berulang memakai MultiMesh.
- Maksimal 40 penumpang terlihat sekaligus.
- Siang-malam memakai satu lapisan warna dan satu gambar cahaya, bukan Light2D.
- Tekstur maksimal 4096 px per sisi.

## Cara kerja

1. Kerjakan satu tahap (M1–M6) dalam satu waktu. Jangan lompat.
2. Buat rencana singkat, lalu langsung kerjakan.
3. Bentuk sederhana dulu sampai cara mainnya seru, baru dipercantik.
4. Sebelum bilang selesai: jalankan tes, jalankan game, periksa tidak ada error, ambil tangkapan layar dan lihat sendiri hasilnya.
5. Jika tidak bisa mengetes sesuatu (misalnya di HP asli), katakan terus terang.
6. Commit setelah setiap fitur berjalan, pesan dalam bahasa Indonesia.

## Perintah

```
godot --path .                                    # main
godot --headless --path . --import                # impor aset
godot --headless --path . -s tests/jalankan.gd    # tes
```

`tests/jalankan.gd` dibuat pada M1 dan harus keluar dengan kode selain 0 jika ada tes gagal.

Gambar jangan diedit langsung. Ubah `alat/gambar.mjs`, lalu:

```
node alat/gambar.mjs                              # gambar dan data/papan.json
python3 alat/musik.py aset/suara/latar.ogg        # musik
xvfb-run -a godot --path . --audio-driver Dummy -s tests/main_otomatis.gd -- FOLDER [ceroboh]   # robot main + tangkapan layar
```

## Tes wajib

- Ekonomi: pemain biasa bisa menyelesaikan 8 tahap tanpa kas minus.
- Kualitas: batas 59/60 dan 79/80 memberi hasil yang benar.
- Simpan lalu muat menghasilkan keadaan yang sama.
- Profil merek `aman` tidak menampilkan nama asli di mana pun.
- Kendaraan tidak saling tembus dan berhenti saat Raka di zebra cross.

Editor memakai profil asli dan Game CP. Preset publik Windows, Android, dan Web memakai profil aman serta mengecualikan data dan aset khusus uji pribadi.

- Setiap selesai mengerjakan sesuatu: commit, lalu tawarkan apakah perlu push ke GitHub. Jangan push sebelum dijawab ya.

@AGENTS.md
