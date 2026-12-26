# Bang TIJE: Petukangan D'MASIV — Rancangan Game

Judul kerja, boleh diganti. Game simulasi 3D: pemain menjadi **pengelola halte** Transjakarta. Intinya melayani penumpang setiap hari, menghadapi kejadian seperti di dunia nyata, dan meningkatkan haltenya sedikit demi sedikit. Rasa mainnya sekelas game simulator kehidupan Indonesia seperti Warung Life Simulator, tetapi cerita, karakter, kode dan asetnya harus orisinal.

- **Platform:** Android (posisi landscape) dan Windows
- **Mesin:** Godot 4, GDScript
- **Bahasa:** Indonesia, gaya obrolan warga Jakarta Selatan
- **Mode:** satu pemain, tanpa internet
- **Satu kalimat jualan:** "Urus haltenya, layani penumpangnya, dan pasang nama bapakmu di papan."

---

## Arah terbaru: SIM Manager Halte (menang atas semua bagian di bawah)

Permintaan pemilik proyek, dikerjakan di versi 0.5. Bagian lama yang bertentangan sudah tidak berlaku.

- Pemain adalah **manager** halte, bukan tukang. Bu Ratna (kantor pusat) menyerahkan halte, Pak Dirman kepala tukang yang disuruh membangun.
- Halte mulai dari **konter biasa**: meja dan payung. Tujuh tingkat berurutan sampai papan nama; tiap pembangunan makan waktu, tidur ikut dihitung.
- Penumpang antre per arah, naik satu-satu saat bus datang, dan berkomentar: ngobrol, kesal kalau lama, marah, sampai memuji (`data/antrean.json`). Yang marah menurunkan kepuasan, yang cepat naik menambah.
- Manager bisa masuk halte, bertanya ke penumpang apa yang kurang, lalu menambah dekorasi.
- Pegawai bisa direkrut dan diberhentikan: Pramusapa, Petugas Loket, Security, Cleaning Service.
- Bus dibeli sendiri. Mulai dengan 2 bus kecil gratis (lantai rendah, tanpa pintu tengah). Bus besar terbuka setelah halte berperon.
- Masalah kecil di halte dibereskan pegawai atau dipilih penyelesaiannya oleh manager.
- Tinggal di kontrakan Mpok Leha, sewa per minggu. Tidur sampai pagi mulai pukul 21.00. Pemain yang menunggak tidur di tenda saat tutup buku.
- Hari pertama adalah Senin, 5 Januari 2026. Kalender menampilkan hari dan tanggal, serta libur nasional 2026–2027. Saat libur, permintaan penumpang bisa lebih rendah atau lebih tinggi dan tetap sama saat memuat ulang.
- Semua angka di `data/halte.json`, bisa dicoba lewat Game CP. Harga dan level masih dibahas bersama pemilik proyek.

## 1. Cerita

> **Status: usulan, menunggu persetujuan Bang Fahri.** Cerita diubah pada 25 Des 2026 karena pemain sekarang menjadi pengelola halte.

### Premis

Raka (24) menganggur sejak band garasinya bubar. Ia diterima jadi pengelola halte pengganti di Petukangan, karena tiga pengelola sebelumnya berhenti. Masa percobaannya 30 hari.

Halte itu punya dua bangunan. **Bangunan barat** masih jalan, tapi sempit, panas, dan sering diprotes. **Bangunan timur** ditutup dan harus dibangun ulang. Mandornya ternyata Pak Dirman (58), bapaknya sendiri, yang tangannya baru cedera. Jadi Raka mengurus penumpang di barat sambil jadi tangan bapaknya di timur.

Pak Dirman sudah 35 tahun membangun rumah dan ruko orang, tetapi namanya tidak pernah tertulis di satu bangunan pun.

**Tujuan emosional:** saat bangunan timur diresmikan, ada plat kecil berisi nama semua yang bekerja di situ. Baris pertama: Dirman.

**Tema:** kerja yang tidak terlihat orang, hubungan bapak dan anak, dan setiap penumpang punya cerita.

### Tokoh (semuanya fiktif)

| Tokoh | Peran | Sifat | Fungsi di game |
|---|---|---|---|
| Raka | Pemain, pengelola halte | Ceplas-ceplos, belum percaya diri | Dikendalikan pemain |
| Pak Dirman | Bapak, mandor bangunan timur | Irit bicara, teliti, gengsi memuji | Pembangunan, penilai kualitas |
| Mpok Leha | Penjual kopi dan gorengan | Tahu semua gosip | Kabar pagi, pemberi misi, mitra kios |
| Bu Ratna | Pengawas | Tegas, adil | Menilai Raka tiap akhir bab |
| Mas Bowo | Petugas halte senior | Sabar, hafal penumpang | Mengajari pelayanan |
| Ujang | Tukang serba bisa | Jago, sering telat | Memasang peningkatan |

Personel D'MASIV **tidak** dijadikan tokoh, tidak diberi dialog, dan wajahnya tidak dibuat, kecuali sudah ada izin tertulis. Kantor D'MASIV dan Soundfresh.ID hanya muncul sebagai gedung di seberang halte.

### Penumpang tetap

Mereka datang berulang kali. Cara Raka melayani mereka mengubah cerita masing-masing.

| Penumpang | Sifat dan emosi | Butuh apa | Ceritanya |
|---|---|---|---|
| Pak Haji Somad, 67 | Tenang, humoris, jalannya pelan | Tempat duduk | Tiap subuh berangkat menjenguk istrinya |
| Naya, 20, mahasiswi | Cerdas, gampang panik kalau telat | Info bus yang pasti | Skripsi, dan dulu satu band dengan Raka |
| Pak Hendra, 45, kantoran | Gampang marah, suka mengancam lapor | Tepat waktu | Terancam dipecat karena sering telat |
| Bu Yanti, 38, pedagang | Cerewet, dermawan | Tempat untuk barang | Merintis lagi setelah kiosnya kebanjiran |
| Dimas, 9, dan ibunya | Penasaran, gampang hilang | Diawasi | Hafal semua jenis bus |
| Mbak Sari, 30, kursi roda | Mandiri, tidak suka dikasihani | Ramp dan jalan yang lega | Menilai jujur apakah halte ini untuk semua orang |
| Oma Tien, 74 | Bingung, sering salah rute | Kesabaran | Ingatannya mulai menurun |
| Bagas, 17, penggemar musik | Heboh, bawa rombongan | Tempat foto | Dari pengganggu antrean jadi relawan |

### Alur 5 bab

**Bab 1: Hari Pertama (hari 1–5).** Mas Bowo mengajari cara melayani. Pak Hendra marah besar di hari pertama. Di seberang zebra cross, Raka baru tahu siapa mandornya.

**Bab 2: Macet (hari 6–12).** Koridor macet, bus 7 menit jadi 39 menit. Penumpang numpuk. **Pilihan:** jujur bus masih lama, atau menenangkan dengan janji yang belum pasti. Kalau janjinya meleset, kepercayaan turun lama.

**Bab 3: Banjir (hari 13–19).** Hujan dari malam, genangan di sekitar Swadarma, rute terputus. Oma Tien hilang di tengah kerumunan. **Pilihan:** sisa uang dipakai untuk pompa dan terpal halte, atau membantu gudang dagangan Bu Yanti yang terendam.

**Bab 4: Jam Sibuk (hari 20–26).** Tarif Rp1 dan acara musik jatuh di hari yang sama. Halte paling penuh sepanjang cerita. Raka memegang gitar lagi supaya antrean tenang. Bapaknya melihat dari jauh.

**Bab 5: Nama di Papan (hari 27–30).** Bangunan timur dibuka. Penumpang yang dulu dibantu Raka datang menolong pada hari terakhir penilaian.

### Akhir cerita

| Akhir | Syarat | Isi |
|---|---|---|
| Nama di Papan | Kepuasan ≥ 80 dan kualitas bangunan ≥ 80 | Pak Dirman menyentuh plat, lalu naik bus pertama bersama Raka |
| Halte yang Jadi | Syarat lain tidak terpenuhi | Halte dibuka, plat belum disetujui, pemain bisa lanjut memperbaiki |

Setelah tamat, permainan berlanjut tanpa batas (mode bebas).

---

## 2. Data nyata halte

Pakai data ini supaya terasa asli. Jangan menambah "fakta" lain tanpa sumber.

| Hal | Data |
|---|---|
| Letak | Median Jalan Ciledug Raya, Petukangan Utara, Pesanggrahan, Jakarta Selatan |
| Posisi | Sebidang jalan, bukan di jalan layang, dua bangunan terpisah masing-masing sekitar 31 × 5 m (denah OpenStreetMap) |
| Akses | Menyeberang bebas. Di luar zebra cross diklakson, dimarahi, dan bisa tertabrak: rumah sakit Rp1.000.000 (mobil, bus) atau Rp500.000 (motor), lalu diomeli Pak Dirman |
| Sekitar, sisi utara | Kampus Budi Luhur, deretan warung, Alfamart, FamilyMart, Mixue, Janji Jiwa, **ruko biru 3 lantai: Kantor D'MASIV + Soundfresh.ID**, Momoyo |
| Sekitar, sisi selatan | Showroom Toyota, Apartemen Gateway (19 lantai), hotel |
| Bentuk halte | Lis atap merah bata, huruf putih di atap, rangka abu-abu, jalusi, kaca kotak-kotak, panel biru, tenda oranye di atas pintu, ramp berpagar krem, lorong beratap ke zebra cross, toren biru di ujung barat |
| Nama lama | Petukangan Utara, berganti nama 3 Maret 2025 |
| Pembagian | Dua area: satu untuk 13 dan 13B, satu untuk 13E dan L13E, dengan ruang antre di antaranya |
| Masalah khas | Ruang tunggu sempit saat jam sibuk, macet di sekitar Puri Beta 2 dan kolong JORR, genangan di sekitar Swadarma |

| Rute | Tujuan |
|---|---|
| 13 | Ciledug / Puri Beta 2 – Tegal Mampang |
| 13B | Puri Beta – Pancoran |
| 13E | Puri Beta – Flyover Kuningan |
| L13E | Puri Beta – Flyover Kuningan (ekspres) |

Catatan:
- Jam operasi dan rute bisa berubah. Simpan semua rute di file data, bukan di kode.
- Tarif normal di game: Rp3.500 (**cek ulang ke situs Transjakarta sebelum rilis**).
- Tata letak, warna dan ukuran bangunan mengikuti foto di folder `referensi/`. Jika foto belum ada, buat perkiraan dan tandai `PERLU FOTO`.
- Pembangunan ulang di game ini **fiktif**. Tampilkan keterangan itu di layar pembuka.

---

## 3. Putaran main

Satu hari game = 05.00–22.00. Satu jam game = 45 detik, jadi satu hari sekitar 13 menit.

1. **05.00 Pagi:** cek cuaca, kas dan target, ambil kopi di Mpok Leha.
2. **06.00–09.00 Jam sibuk:** layani penumpang.
3. **09.00–16.00 Kerja proyek:** pesan bahan, angkut, bangun, atur tukang.
4. **16.00–19.00 Jam sibuk sore:** layani penumpang lagi.
5. **19.00–22.00 Malam:** bersih-bersih, ngobrol, misi warga.
6. **22.00 Tutup buku:** laporan hari itu, lalu simpan otomatis.

Bangunan barat melayani penumpang sejak hari pertama. Bangunan timur dibuka setelah Tahap 8.

---

## 4. Sistem membangun (bangunan timur)

Pemain benar-benar mengerjakan, bukan hanya menekan tombol "bangun".

| Tahap | Pekerjaan | Aksi pemain | Bahan (juta) | Hari |
|---|---|---|---|---|
| 1 | Ukur lahan dan pagar proyek | Tarik meteran, pasang patok dan rambu | 5 | 1 |
| 2 | Pondasi | Gali, pasang besi, tuang semen, ratakan | 20 | 2 |
| 3 | Lantai peron | Pasang panel, cek waterpas | 25 | 2 |
| 4 | Rangka baja | Angkat tiang, kencangkan baut, las | 35 | 3 |
| 5 | Atap | Pasang lembar atap dan talang | 25 | 2 |
| 6 | Pintu peron dan gate tap | Pasang, sambung, tes buka-tutup | 30 | 2 |
| 7 | Listrik, lampu, layar jadwal | Sambung kabel sesuai warna | 20 | 2 |
| 8 | Papan nama, cat, jalur pemandu | Cat, pasang ubin pemandu, naikkan papan | 15 | 1 |
| | **Total** | | **175** | **15** |

**Kualitas (0–100)** tiap tahap = ketelitian aksi pemain 60% + mutu bahan 25% + keahlian tukang 15%.

- Di bawah 60: tidak lulus inspeksi, harus diperbaiki.
- 60–79: lulus, tetapi lebih cepat rusak.
- 80 ke atas: lulus, dapat bonus reputasi.

Setiap tahap harus mengubah bentuk halte secara terlihat.

---

## 5. Sistem operasional

| Aksi | Cara main |
|---|---|
| Tap kartu | Bantu penumpang yang saldonya kurang atau kartunya gagal |
| Atur antrean | Arahkan ke area 13/13B atau 13E/L13E |
| Buka pintu peron | Tepat saat bus berhenti sejajar |
| Jawab pertanyaan | Pilih rute yang benar |
| Prioritas | Dahulukan lansia, ibu hamil dan penyandang disabilitas |
| Kebersihan | Sapu, pel saat hujan, buang sampah |
| Barang tertinggal | Simpan dan kembalikan ke pemilik |

### Emosi penumpang

Setiap penumpang punya tujuan, kesabaran, dan suasana hati yang terlihat di wajahnya.

| Emosi | Muncul saat | Yang harus dilakukan |
|---|---|---|
| Senang | Dilayani cepat, kipas nyala, ada hiburan | Tidak ada. Bisa memberi ulasan bagus |
| Gelisah | Menunggu terlalu lama, tidak ada kabar | Umumkan jadwal, sapa |
| Kesal | Penuh, panas, bocor, diserobot | Atur antrean, minta maaf, beri tempat |
| Marah | Kesal dibiarkan | Hadapi langsung lewat dialog. Kesal bisa menular ke sekitarnya |
| Panik | Barang atau anak hilang, takut telat | Bantu sekarang juga |
| Bingung | Salah rute, pertama kali naik | Tunjukkan rute yang benar |

Emosi dihitung dari jenis orang, lama menunggu, kepadatan, cuaca, dan jawaban Raka. Jawaban yang sama bisa menenangkan Pak Haji Somad tetapi membuat Pak Hendra makin marah.

### Kejadian

Maksimal dua kejadian per hari. Kejadian besar mengikuti cerita.

| Jenis | Kejadian | Akibat | Pilihan pemain |
|---|---|---|---|
| Cuaca | Terik | Kesabaran cepat habis | Nyalakan kipas, bagi air minum |
| Cuaca | Hujan deras | Lantai licin, orang berteduh memenuhi halte | Pel, pasang rambu, atur tempat |
| Cuaca | Banjir dekat halte | Bus memutar atau berhenti, kendaraan mogok | Umumkan, alihkan rute, pasang pompa |
| Jalan | Macet Puri Beta 2 | Bus 7 menit jadi 39 menit | Jujur, beri kompensasi, atur antrean |
| Jalan | Motor masuk jalur bus | Bus tertahan | Lapor petugas |
| Alat | Listrik padam | Gate dan layar mati | Genset, atau catat manual |
| Alat | Gate atau kartu gagal | Antrean mengular | Bantu tap, buka gate manual |
| Orang | Dompet hilang, anak terpisah | Panik menular | Cari, umumkan |
| Orang | Serobot antrean, adu mulut | Kesal menular | Lerai |
| Orang | Penumpang pingsan | Semua berhenti | Pertolongan pertama, buka ruang |
| Khusus | Tarif Rp1 | Penumpang naik dua kali lipat | Tambah petugas |
| Khusus | Rombongan penggemar musik | Pintu terhalang | Buat titik foto |
| Khusus | Pengamen datang | Ada yang senang, ada yang terganggu | Beri tempat atau tolak halus |

---

## 6. Ekonomi

Semua angka disimpan di `data/ekonomi.json`.

- **Modal awal:** Rp15.000.000
- **Nilai kontrak tiap tahap:** biaya bahan standar × 1,2
- **Pencairan:** 50% di awal tahap, 50% setelah lulus inspeksi
- **Upah tukang:** Rp150.000 per orang per hari, mulai dengan 2 tukang
- **Biaya layanan:** Rp2.000 per penumpang terlayani (angka game, bukan data asli)
- **Tarif Rp3.500** tampil di gate, tetapi bukan milik pemain

Contoh: Tahap 2 bernilai kontrak Rp24 juta. Pemain menerima Rp12 juta, membeli bahan Rp20 juta, lalu menerima Rp12 juta setelah lulus.

**Energi tokoh (0–100):** tiap pekerjaan dan lari mengurangi. Habis = tidak bisa lari dan kerja, masih bisa jalan pelan. Diisi dengan makan dan minum (Warkop 58, Mpok Leha, gerobak), duduk di kursi warkop (sampai 30), atau tidur. Angka di `data/makanan.json`.

Kalau kas habis: Mpok Leha meminjamkan Rp5 juta (sekali), berikutnya proyek tertunda satu hari. **Tidak ada game over.**

### Peningkatan

Enam cabang. Harga masih **draf** dan akan diseimbangkan setelah pelayanan bisa dimainkan.

| Cabang | Tingkat 1 | Tingkat 2 | Tingkat 3 |
|---|---|---|---|
| Gate masuk | Satu gate, sering macet | Dua gate | Gate lebar untuk kursi roda dan barang |
| Tiket dan pembayaran | Kartu saja, isi saldo di petugas | Mesin isi saldo | Bayar lewat HP |
| Kenyamanan | Kipas dan bangku | Tempat sampah, air minum | Pendingin udara, ruang prioritas |
| Dekorasi | Cat dan tanaman | Mural, titik foto musik | Panggung akustik kecil |
| Jualan | Rak minuman | Kios Mpok Leha | Kios oleh-oleh dan mesin jual otomatis |
| Tenaga dan keselamatan | Mas Bowo | Petugas tambahan, CCTV | Genset, pompa banjir |

### Naik level

**Belum diputuskan, dibahas bersama Bang Fahri.** Usulan awal: halte naik level lewat bintang dari Bu Ratna, dan tiap bintang membuka tingkat peningkatan berikutnya. Uang saja tidak cukup.

---

## 7. Dunia dan suasana

**Area main:** halte di median, dua arah jalan, zebra cross, deretan ruko, warung Mpok Leha, gerbang kampus, gang rumah Raka. Di timur ruko, busway naik ke jalan layang khusus bus (tidak bisa dimasuki pemain).

**Supaya terasa nyata:**
- Pagi keemasan, siang terik, sore jingga, malam dengan lampu toko dan pantulan aspal basah.
- Motor, angkot, mobil, dan bus yang datang di jalurnya.
- Kabel listrik semrawut, spanduk, gerobak, kucing halte, genangan air.
- Bekas pakai: noda semen, cat tergores, stiker, debu proyek.
- Suara: klakson, mesin bus, bunyi tap, azan dari jauh, hujan di atap seng, pedagang.
- Alat terlihat di tangan Raka, ada getar kamera halus saat bekerja.

**Gaya visual:** 3D dari belakang bahu, mengikuti bentuk lokasi acuan. Aksen oranye, merah, hitam dan putih untuk unsur musik.

**Musik:** instrumental orisinal atau CC0. **Jangan** pakai lagu, melodi atau lirik D'MASIV tanpa lisensi.

---

## 8. Kontrol dan layar

| Aksi | Android | Windows |
|---|---|---|
| Jalan | Joystik kiri | WASD, Shift lari (menguras energi) |
| Interaksi | Tombol besar kanan | F |
| Putar kamera | Geser sisi kanan layar | Q dan E, atau tahan klik kanan |
| Pakai alat | Tahan tombol alat | Klik kiri |
| HP Raka | Ikon HP | Tab |

**HP Raka** adalah menu game: Pesan (cerita), Toko Bahan, Tukang, Kas, Jadwal Bus, Target.

**Layar utama:** jam, kas, kepuasan, satu target aktif. Tidak lebih.

---

## 9. Contoh dialog

**Pak Dirman, hari pertama**
> "Telat sepuluh menit. Semen nggak nungguin orang, Ka."

**Mpok Leha**
> "Kopi dulu, Mandor. Muka lu udah kayak semen belum diaduk."

**Bu Ratna, inspeksi gagal**
> "Miring dua senti. Saya nggak bisa tanda tangan. Penumpang yang berdiri di sini, bukan kita."

**Pak Haji Somad**
> "Halte sementara juga nggak apa-apa. Yang penting busnya bukan sementara."

**Pak Dirman, akhir cerita**
> "Tulisannya kekecilan." *(diam sebentar)* "Tapi rapi."

---

## 10. Izin sebelum rilis

Nama Transjakarta dan D'MASIV adalah milik pihak lain. Untuk belajar atau purwarupa pribadi, pakai nama kerja. Sebelum masuk Play Store, minta izin tertulis dari PT Transportasi Jakarta dan manajemen D'MASIV.

Semua nama dan logo merek ada di `data/merek.json`, dengan dua profil:

| Profil | Operator | Nama halte |
|---|---|---|
| `asli` | Transjakarta | Petukangan D'MASIV |
| `aman` | TransKota | Petukangan Musik |

Versi publik memakai `aman` sampai izin keluar. Ganti profil harus mengubah seluruh game tanpa mengubah kode.

---

## 11. Tahap pembuatan

| Tahap | Isi | Selesai jika |
|---|---|---|
| M1 Purwarupa | Jalan, dunia mirip lokasi asli, lalu lintas, waktu, Tahap bangun 1 | **Selesai**, menunggu dicoba |
| M2 Pelayanan | Penumpang, emosi, tap, antrean, pintu, bus, hari kerja | Satu hari jam sibuk terasa seru dan bisa gagal |
| M3 Kejadian | Cuaca, macet, banjir, kejadian orang dan alat | Dua hari berbeda terasa berbeda |
| M4 Peningkatan dan bangun | Enam cabang peningkatan, level, Tahap bangun 2–8 | Halte berubah terlihat jelas |
| M5 Cerita | 5 bab, penumpang tetap, pilihan, 2 akhir | Cerita tamat dari hari 1 |
| M6 Rilis | Optimasi, APK, versi Windows, izin merek | 30 FPS stabil di HP kelas menengah |

**Tidak dikerjakan di versi pertama:** multiplayer, papan peringkat, iklan, pembelian dalam aplikasi, halte kedua.

---

## 12. Sumber data nyata

- Wikipedia, Halte Transjakarta Petukangan d'Masiv: https://id.wikipedia.org/wiki/Halte_Transjakarta_Petukangan_d'Masiv
- Kompas, alasan nama halte: https://otomotif.kompas.com/read/2025/05/21/152513115/ini-alasan-halte-transjakarta-petukangan-pakai-nama-dmasiv
- Kompas, antrean penumpang: https://megapolitan.kompas.com/read/2025/10/14/10443321/penumpang-padati-halte-petukangan-dmasiv-antrean-mengular-dan-desak
- JawaPos, macet koridor 13: https://www.jawapos.com/jabodetabek/2602230057/koridor-13-alias-jalur-langit-transjakarta-macet-parah-waktu-tempuh-7-menit-molor-jadi-39-menit
- Antara, genangan Swadarma: https://megapolitan.antaranews.com/berita/501206/transjakarta-koridor-13-puri-beta-petukangan-terlambat-pada-jumat-pagi-akibat-banjir
- Antara, tarif Rp1: https://www.antaranews.com/berita/5934554/transjakarta-berlakukan-tarif-rp1-tetap-harus-tap-in-dan-tap-out
- Google Street View, Jl. Ciledug Raya, Sep–Okt 2026 (dilihat sebagai acuan bentuk, gambarnya tidak dipakai di game)
- OpenStreetMap, denah bangunan sekitar halte (ODbL, © kontributor OpenStreetMap)
- Wikipedia, Transjakarta Corridor 13: https://en.wikipedia.org/wiki/Transjakarta_Corridor_13
