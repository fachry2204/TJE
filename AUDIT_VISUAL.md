# Audit visual Bang TIJE

Revisi dasar `5513a99`. Target perbaikan adalah wajah yang meyakinkan saat dialog dan deretan bangunan yang mudah dibedakan dari trotoar.

| Prioritas | Temuan | Perubahan yang disarankan | Cara menilai |
|---|---|---|---|
| 1 · Pemain | Dalam dialog, HUD merender model pilihan pemain. Panggung mematikan animasi dan mereset pose tulang. Pilihan baju, rambut, dan warna kulit tersedia, tetapi bentuk wajah per jenis kelamin tetap sama. | Mulai dari satu kepala pemain. Periksa mata, garis rambut dan bentuk rahang dari depan serta tiga perempat. Gunakan mekanisme kedip yang sudah ada di Orang. Keenam GLB pemain belum menyertakan bentuk bernama `kedip`. Tambahkan bentuk kelopak itu dan gerak kecil saat diam yang tetap menjaga arah pandang ke lawan bicara. | Buka dialog setelah mengubah dandanan. Periksa wajah ketika diam, dengan helm dan tanpa helm, pada ukuran HUD sebenarnya. |
| 2 · NPC | Pada potret Dirman, Leha dan Ratna, iris gelap mendominasi bukaan mata, alis berbentuk pita tebal dan pipi tampak licin. Generator kepala mengatur ukuran bola dan bukaan mata bersama. Mengubah tekstur kulit saja akan menyisakan siluet yang sama. | Jadikan Dirman contoh pertama. Kurangi tinggi bukaan mata, atur tumpang tindih kelopak dengan iris, lalu bentuk pipi dan garis mulut sesuai usianya. Terapkan patokan yang sama pada Leha dan Ratna sambil mempertahankan ciri masing-masing. | Bandingkan ketiganya di bawah cahaya dan sudut yang sama. Setelah model disetujui, render kembali potret PNG yang dipakai HUD. |
| 3 · Ruko | Delapan dari 17 entri utara memakai muka 240 dan kedalaman 320. Lantai atas dibangun sebagai satu volume, dengan bukaan jendela berjarak seragam dan lis atap mendatar. Balkon, kusen masuk, dan detail toko sudah ada. | Pertahankan tapak jalan. Bedakan tiga tetangga lewat teras fotokopi yang terlindung kanopi, lantai atas kost yang mundur, dan etalase distro yang terbuka. Pilih kedalaman yang memberi bayangan nyata dari samping. | Bandingkan tangkapan kamera jalan pada jam dan posisi identik. Fungsi ketiga tempat seharusnya dapat dibedakan meski teks papan ditutup. Periksa jalur pejalan, batas kamera dan biaya render di Android. |

## Lokasi implementasi

- Pemain dan dialog berada di `scripts/logika/tokoh.gd`, `scripts/dunia/orang.gd`, `scripts/ui/panggung_tokoh.gd` dan `scripts/ui/hud.gd`.
- Sumber kepala NPC berada di `alat/blender/tokoh.py` dan parameter tokoh di `alat/blender/daftar_tokoh.py`. Potret dialog dibuat lewat `alat/potret.gd`.
- Denah dan fungsi toko berada di `data/gedung.json`. Volume dan jendela dirakit di `scripts/dunia/gedung.gd`. Kamera pembanding tersedia di `tests/foto.gd`.

![Pemain bawaan, Dirman, Leha, dan Ratna dari kiri ke kanan](docs/audit-visual/wajah.jpg)

Keempat gambar dirender dari model proyek dengan sudut dan pencahayaan potret yang sama di Godot 4.7.2 Compatibility. Pada pemain bawaan terlihat tekstur kulit dan hidung yang lebih anatomis. Dari sudut ini, garis rambut depan terlihat sebagai satu bidang gelap dan iris sulit dibedakan dari pupil. Pada NPC, ukuran mata dan lengkung alis jauh lebih menonjol.

![Potret Dirman, Leha, dan Ratna yang tersimpan untuk dialog](docs/audit-visual/potret-dialog.jpg)

Ada selisih warna yang perlu diuji ulang pada versi target. Di render lokal, helm Dirman, hijab Leha dan rambut Ratna tampak putih. PNG dialog yang dikirim proyek menampilkan kuning dan hitam pada bagian tersebut. Kedua set menunjukkan proporsi mata yang sama. Penyebab selisih warna belum dipastikan. Proyek mendeklarasikan Godot 4.8.

![Kamera warung dari trotoar](docs/audit-visual/warung.jpg)

Dari depan warteg, awning dan isi toko memberi kedalaman di lantai dasar. Tepian atas papan warteg, laundry dan toko sepatu hampir segaris. Jendela dan unit AC di atasnya mengulang ritme yang sama. Mulai uji variasi tinggi kanopi dan posisi papan di deretan ini agar hasilnya langsung bisa dibandingkan dari tempat pemain berdiri. Beberapa NPC pada tangkapan lokal juga tampak putih, sehingga pemeriksaan material pada perangkat target patut didahulukan.

## Sebelum dan sesudah pemasangan skill serta audit

![Perbandingan isi repo pada 5513a99 dan eef8419](docs/audit-visual/ringkasan-repo.png)

Pada revisi 5513a99 belum ada skill lokal Codex, laporan visual, atau gambar bukti audit di direktori tersebut. Pada eef8419 sudah tersedia 82 skill dan satu router, satu laporan, dan tiga gambar bukti. Angka dihitung dari daftar berkas Git pada kedua revisi.

Gambar wajah, potret dialog, dan jalan di atas merekam **kondisi awal visual game**. Pasangan sesudah untuk masing-masing objek akan ditambahkan ketika perubahan visualnya sudah diterapkan dan dirender.

## Perbaikan warna NPC di warteg

Pada Godot 4.7.2 Compatibility, impor model Dirman mempertahankan warna per titik (`COLOR_0`), tetapi material `tokoh_kain`, `tokoh_kilap`, dan `tokoh_rambut` memiliki `vertex_color_use_as_albedo = false`. Akibatnya, bagian model dengan warna dasar putih tampil putih. Model seperti warga1 menggunakan tekstur gambar untuk pakaian dan tetap berwarna.

Saat memasang model, game kini memeriksa setiap permukaan mesh dan mengaktifkan warna titik jika kanal tersebut tersedia. Pada kamera potret yang sama, helm Dirman kembali kuning, rompinya oranye, dan hijab Leha kembali berwarna. Potret kontrol pemain bawaan identik sebelum dan sesudah.

![Dirman dan Leha sebelum dan sesudah perbaikan](docs/audit-visual/warna-npc.jpg)

![Warteg sebelum dan sesudah perbaikan](docs/audit-visual/warna-warteg.jpg)

Kamera jalan menggunakan posisi, jam awal, resolusi 640 × 360, dan renderer yang sama. Posisi pejalan dapat berbeda antar-run.
