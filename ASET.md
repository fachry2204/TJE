# Sumber dan lisensi aset

| Aset | Sumber | Lisensi |
|---|---|---|
| `aset/gambar/*` | Buatan sendiri, dihasilkan `alat/gambar.mjs` | Milik proyek |
| `aset/suara/musik_halte.ogg` | Buatan sendiri, dihasilkan `alat/musik.py ... halte`. Cadangan musik halte untuk profil `aman` | Milik proyek |
| `aset/merek/musik_halte.ogg` | Lagu band dari pemilik proyek, dikecilkan jadi 1,5 MB. Untuk main sendiri; sebelum game dibagikan ke umum perlu izin tertulis pemilik lagu dan rekamannya | Hak cipta pemilik lagu |
| `aset/merek/musik_tamu.ogg` | Lagu band dari pemilik proyek, dikecilkan jadi 1,2 MB, diputar selama Tamu Istimewa di halte. Untuk main sendiri; sebelum game dibagikan ke umum perlu izin tertulis pemilik lagu dan rekamannya | Hak cipta pemilik lagu |
| `aset/suara/latar.ogg` | Buatan sendiri, dihasilkan `alat/musik.py`. Bukan lagu D'MASIV | Milik proyek |
| Efek suara | Dibuat saat game berjalan, `scripts/dunia/suara.gd` | Milik proyek |
| `aset/merek/umum_halte.ogg` | Rekaman pengumuman halte dari pemilik proyek, 13 detik. Keterangan berkasnya menyebut video berita Bisniscom, jadi untuk main sendiri; sebelum game dibagikan ke umum perlu izin pemilik rekaman dan pemilik suaranya | Hak cipta pemilik rekaman |
| `aset/suara/umum_*.ogg` | Suara buatan mesin (bukan rekaman orang), dihasilkan `alat/pengumuman.py` dengan model Supertonic 3 dari teks di `data/rute.json` | Model OpenRAIL-M, hasil suara tidak diklaim pembuat model |
| `aset/suara/ojek.ogg` | Rekaman dari pemilik proyek, diucapkan tukang ojek kosong yang lewat dekat pemain | Dari pemilik proyek |
| `aset/suara/preman_datang.ogg`, `preman_ditolak.ogg` | Rekaman dari pemilik proyek, diucapkan preman saat datang dan saat tidak dilayani | Dari pemilik proyek |
| `aset/suara/penumpang_sorak.ogg` | Rekaman dari pemilik proyek, suara penumpang saat preman berhasil diusir | Dari pemilik proyek |
| `aset/suara/tahu_bulat.ogg` | Rekaman dari pemilik proyek, diputar pengeras suara mobil Tahu Bulat | Dari pemilik proyek |
| `aset/model/ojol2.glb`, `aset/model/tamu1.glb`, `aset/model/tamu3.glb` | Dibuat pemilik proyek lewat Meshy, diringankan dan diberi rangka oleh `alat/blender/meshy.py` | Mengikuti paket Meshy pemilik. PERLU DICEK sebelum rilis |
| `aset/model/dirman.glb` | Gambar acuan dan model 3D dibuat lewat Mable (akun pemilik proyek), wajah karangan; diringankan dan diberi rangka oleh `alat/blender/meshy.py` | Mengikuti ketentuan Mable, hasil milik pembuatnya. PERLU DICEK sebelum rilis |
| Tokoh lain gaya baru di `aset/model` | Buatan sendiri, dipahat `alat/blender/tokoh.py`; tangan, kaki, dan rangka dari MakeHuman/MPFB | Milik proyek; MakeHuman CC0 |
| Kendaraan di `aset/model`, termasuk `bus_kecil.glb` | Buatan sendiri, `alat/blender/kendaraan.py` | Milik proyek |
| Tekstur lain di `aset/pbr` (asphalt_02, brown_planks_05, dan seterusnya), `aset/langit/*.hdr`, dan `aset/perabot` | Poly Haven, https://polyhaven.com, dicari dengan nama berkasnya | CC0 |
| `aset/pbr/noda.jpg` | Buatan sendiri, `alat/noda.py` | Milik proyek |
| `aset/gambar/menu_aman.jpg` | Tangkapan viewport game dengan profil aman | Milik proyek |
| `aset/gambar/muat.jpg` | Tangkapan layar game sendiri untuk layar muat | Milik proyek |
| `aset/gambar/tv_*.jpg` | Buatan sendiri, dihasilkan `alat/papan_tv.mjs`. Letak halte dan jalur di `tv_peta.jpg` dan `tv_garis.jpg` dari data GTFS terbuka Transjakarta (https://gtfs.transjakarta.co.id/files/file_gtfs.zip), diringkas `alat/peta.py` ke `alat/peta.json` | Gambar milik proyek; syarat pakai data GTFS PERLU DICEK sebelum rilis |
| `aset/font/Barlow-*.ttf` | Barlow, The Barlow Project Authors | SIL OFL 1.1 (`aset/font/OFL.txt`) |

Letak dan ukuran bangunan mengacu ke OpenStreetMap (ODbL, © kontributor OpenStreetMap).

Foto Google Street View dan berita hanya dilihat sebagai acuan bentuk. Tidak ada foto yang disalin ke proyek atau ke game. Nama toko, kampus, apartemen, dan operator hanya teks biasa, tanpa logo asli, dan semuanya dari `data/merek.json`.
