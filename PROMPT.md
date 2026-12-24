# Prompt untuk Claude Code

Kirim satu per satu. Lanjut ke prompt berikutnya setelah hasil sebelumnya dicoba dan cocok.

## Persiapan

1. Buat folder baru, misalnya `mandor-halte`.
2. Masukkan `CLAUDE.md` dan `GAME_DESIGN.md` ke folder itu.
3. Buat folder `referensi/`, isi dengan foto halte: depan, samping, dalam, gate, papan nama, jalan sekitar, siang dan malam.
4. Buka Claude Code di folder itu.

## Prompt 1 — Purwarupa (M1)

```
Baca CLAUDE.md dan GAME_DESIGN.md sampai selesai, lalu lihat semua foto di folder referensi/.

Kita membuat game simulasi 2D dengan Godot 4: pemain menjadi Raka, pengelola halte bus di Petukangan.

Kerjakan M1 saja:
1. Cek apakah Godot 4 sudah terpasang. Kalau belum, pandu saya memasangnya, lalu catat versinya di CLAUDE.md.
2. Buat proyek dengan struktur folder sesuai CLAUDE.md.
3. Buat area main sederhana: median jalan, dua arah jalan, zebra cross, warung Mpok Leha, dan lahan halte.
4. Buat gerak 2D untuk keyboard dan mouse, plus joystik sentuh untuk Android.
5. Buat jam game 05.00–22.00 dengan perubahan cahaya dari pagi sampai malam.
6. Buat Tahap bangun 1 yang benar-benar dimainkan: tarik meteran, pasang patok, pasang pagar dan rambu.
7. Pak Dirman memandu lewat dialog, lalu Bu Ratna melakukan inspeksi dan dana cair.
8. Buat simpan dan muat otomatis, serta tes logikanya.

Pakai bentuk sederhana dulu. Yang penting cara mainnya terasa enak.
Jalankan game, ambil tangkapan layar, periksa sendiri hasilnya, dan perbaiki yang salah sebelum melapor.
```

## Prompt 2 — Membangun halte (M2)

```
Lanjut M2 sesuai GAME_DESIGN.md bagian 4 dan 6.

Buat 8 tahap pembangunan lengkap. Setiap tahap punya aksi yang berbeda di tangan pemain dan mengubah bentuk halte secara terlihat. Tambahkan HP Raka dengan Toko Bahan, Tukang dan Kas, pengiriman bahan pakai truk, serta tukang yang bekerja sesuai keahliannya.

Buat tes yang mensimulasikan pemain ceroboh, biasa dan rapi dari Tahap 1 sampai 8. Pemain biasa tidak boleh kehabisan kas. Tunjukkan hasil ketiga simulasi, dan ubah angka di data/ekonomi.json kalau belum seimbang.
```

## Prompt 3 — Penumpang dan bus (M3)

```
Lanjut M3 sesuai GAME_DESIGN.md bagian 2 dan 5.

Buat bus rute 13, 13B, 13E dan L13E yang datang di jalurnya, berhenti sejajar pintu peron, lalu berangkat. Buat penumpang yang menyeberang di zebra cross, tap kartu, antre di area yang benar, naik dan turun. Tambahkan kesabaran, prioritas untuk lansia dan disabilitas, kebersihan, serta semua kejadian acak.

Jam sibuk harus terasa tegang tapi adil. Uji dengan 40 penumpang sekaligus dan laporkan FPS-nya.
```

## Prompt 4 — Cerita (M4)

```
Lanjut M4 sesuai GAME_DESIGN.md bagian 1 dan 9.

Buat 5 bab cerita, dialog semua tokoh, pilihan baja murah di Bab 3 beserta akibatnya, dan 2 akhir cerita. Dialog disimpan di data/dialog/. Gayanya pendek, lucu dan hangat, bahasa Jakarta sehari-hari. Momen sedih jangan dijelaskan panjang, cukup lewat tindakan tokohnya.

Mainkan otomatis dari hari pertama sampai kedua akhir cerita untuk memastikan tidak ada yang macet.
```

## Prompt 5 — Dibuat nyata (M5)

```
Lanjut M5 sesuai GAME_DESIGN.md bagian 7.

Bandingkan setiap sudut halte dengan foto di referensi/, lalu perbaiki bentuk, warna dan ukurannya. Tambahkan bahan semi-realistis, cahaya pagi sampai malam, hujan dan aspal basah, lalu lintas, kabel, ruko, spanduk, kucing halte, serta suara lingkungan. Aset luar hanya CC0 dan dicatat di ASET.md.

Ambil tangkapan layar pagi, siang, sore, malam dan hujan dari sudut yang sama dengan foto. Tulis perbedaan yang masih ada, lalu perbaiki yang paling terlihat.
```

## Prompt 6 — Siap rilis (M6)

```
Lanjut M6.

Optimalkan sampai 30 FPS stabil di HP Android kelas menengah. Buat menu utama, pengaturan suara dan grafis, layar keterangan bahwa cerita ini fiktif, ikon game, lalu export APK dan versi Windows.

Pakai profil merek "aman" untuk versi publik dan pastikan tidak ada nama atau logo asli yang tertinggal. Beri saya daftar hal yang harus saya coba di HP, dan daftar yang masih harus saya urus sebelum masuk Play Store.
```

## Prompt perbaikan

```
Saya sudah coba. Masalahnya: [tulis apa yang terjadi].
Seharusnya: [tulis yang diinginkan].
Cari penyebabnya dulu, perbaiki, jalankan lagi, dan tunjukkan tangkapan layarnya.
```
