class_name Keadaan
extends RefCounted
## Seluruh keadaan permainan manager halte: waktu, kas, bangunan, pegawai, kepuasan, dan kontrakan. Tanpa tampilan.

const HARI := 1440.0  ## menit

var hari := 1
var menit := 0.0
var kas := 0
var energi := 100.0  ## 0 = tidak bisa lari
## 1 = konter biasa, naik satu tiap bangunan jadi. Bisa diatur dari Game CP.
var level_halte := 1
var halte_ke := 1  ## 2 = level lanjutan: halte di depan kantor band
var setoran := 0  ## pemasukan bersih per hari dari halte pertama yang sudah diserahkan
var sudah_mulai := false
var pernah_ngopi := false
var posisi := Vector2(1570, 170)
var tokoh: Dictionary = Tokoh.bawaan()
var dekor: Array = []
var mutu: Dictionary = {}  ## id dekorasi: level 1 sampai MUTU_MAKS; tidak tercatat = level 1
var mutu_lama: Dictionary = {}  ## mutu halte pertama saat diserahkan
var naik_total := 0  ## upgrade fasilitas yang pernah jadi, di semua halte
const MUTU_MAKS := 3
## Yang sedang dikerjakan Pak Dirman: {"apa": "tingkat" atau id dekorasi, "selesai": menit sejak hari 0}. Kosong = menganggur.
var proyek: Dictionary = {}
## Tiap isi: {"jabatan", "nama", "bintang", "gaji"}.
var pegawai: Array = []
## Id bus yang dimiliki. Dua bus kecil pertama gratis.
var armada: Array = ["kecil", "kecil"]
var kepuasan := 25.0
var kebersihan := 80.0
var sewa_sampai := 7  ## hari terakhir yang sudah dibayar
var penumpang_hari := 0.0
var menunggu := 5.0  ## sudah di halte, belum naik bus
var masuk_hari := 0.0
var keluar_hari := 0
var pengali_tamu := 1
var barang: Array = []  ## id dari data/toko.json yang sudah dibeli
var igram := Igram.new()

var _eko: Dictionary = DataGame.ambil("ekonomi")
var _halte: Dictionary = DataGame.ambil("halte")
var _receh := 0.0
## Preman yang sedang di halte: {"minta": rupiah, "mulai": menit sejak hari 0, "ditolak": bool}. Kosong = tidak ada.
var preman: Dictionary = {}
var preman_nanti := -1.0  ## menit sejak hari 0; -1 = belum dijadwalkan
var kacau := 0.0  ## 0 normal; 1 = semua pegawai kabur dan penumpang habis
var _preman: Dictionary = DataGame.ambil("preman")

func _init() -> void:
	menit = _eko["waktu"]["mulai_hari_pertama_menit"]
	kas = int(_eko["modal_awal"])

# ---------- Waktu dan penumpang ----------

func sekarang() -> float:
	return hari * HARI + menit

## Mengembalikan true kalau sudah jam tutup.
func maju_waktu(detik: float) -> bool:
	jalankan(detik * 60.0 / float(_eko["waktu"]["detik_per_jam"]), true)
	return menit >= _tutup()

func _tutup() -> float:
	return float(_eko["waktu"]["jam_tutup"]) * 60.0

## Halte tetap jalan walau managernya ngopi. Saat waktu berjalan biasa (`bus_tampil`), penumpang baru terhitung
## ketika naik bus di layar, lewat naik(). Saat waktu dilompati, yang terangkut dihitung dari kapasitas bus.
func jalankan(lama: float, bus_tampil := false) -> void:
	menit += lama
	if not sudah_mulai:
		return
	# Yang menunggu lebih dari dua jam menyerah dan cari ojek.
	menunggu = minf(menunggu + permintaan() * lama / 60.0, maxf(permintaan() * 2.0 + 5.0, menunggu))
	_urus_preman(lama)
	if not bus_tampil:
		naik(minf(menunggu, kapasitas() * lama / 60.0))
	kebersihan = clampf(kebersihan + (bintang("cleaning") * 1.5 - (3.0 if "sampah" in dekor else 4.0)) * lama / 60.0, 0, 100)
	kepuasan = move_toward(kepuasan, sasaran_puas(), 6.0 * lama / 60.0)

## `n` orang naik bus: baru di sini penumpang dan pemasukan bertambah.
func naik(n: float) -> void:
	if not sudah_mulai:
		return
	menunggu = maxf(menunggu - n, 0.0)
	penumpang_hari += n
	var hasil := n * _per_orang()
	masuk_hari += hasil
	_receh += hasil
	kas += int(_receh)
	_receh -= int(_receh)

func _per_orang() -> float:
	return dekor.reduce(func(a: float, d: String) -> float: return a * (1.0 + float(info_dekor(d).get("tambah_hasil", 0.0)) * mutu_dekor(d)), float(_halte["per_penumpang"]))

# ---------- Level dan halte kedua ----------

func _kali(apa: String) -> float:
	return float(_halte["halte_dua"][apa]) if halte_ke == 2 else 1.0

func harga(d: Dictionary) -> int:
	return int(float(d["biaya"]) * _kali("biaya"))

## Naik satu tiap bangunan atau fasilitas jadi, di semua halte.
func level() -> int:
	return level_halte + dekor.size() + naik_total + (halte_ke - 1) * (_halte["tingkat"].size() - 1 + _halte["dekor"].size())

func lengkap() -> bool:
	return tingkat_berikut().is_empty() and dekor.size() == _halte["dekor"].size()

## Halte pertama beserta bus dan pegawainya diserahkan ke asisten dan menyetor tiap malam. Halte kedua mulai dari konter.
func buka_halte_dua() -> void:
	pengali_tamu = 1
	kacau = 0
	var kotor := range(5, 22).reduce(func(a: float, jam: int) -> float: return a + minf(permintaan(jam + 0.5), kapasitas()), 0.0) * _per_orang() as float
	setoran = maxi(0, int((kotor - gaji_harian()) * float(_halte["halte_dua"]["setoran"])))
	var awal := Keadaan.new()
	halte_ke = 2
	mutu_lama = mutu
	for n: String in ["level_halte", "dekor", "mutu", "pegawai", "armada", "kepuasan", "kebersihan", "proyek", "preman", "preman_nanti", "menunggu", "sudah_mulai"]:
		set(n, awal.get(n))

# ---------- Preman ----------

func _urus_preman(lama: float) -> void:
	if preman.is_empty():
		kacau = move_toward(kacau, 0.0, lama / float(_preman["pulih_menit"]))
		return
	if not preman["ditolak"]:
		if sekarang() - float(preman["mulai"]) > float(_preman["sabar_menit"]):
			tolak_preman()
		return
	kacau = move_toward(kacau, 1.0, lama / float(_preman["kosong_menit"]))
	menunggu = minf(menunggu, 16.0 * (1.0 - kacau))

func jadwalkan_preman(r: RandomNumberGenerator) -> void:
	var j: Array = _preman["jeda_jam"]
	preman_nanti = sekarang() + r.randf_range(j[0], j[1]) * 60.0

## Mengembalikan true tepat saat preman baru datang.
func cek_preman(r: RandomNumberGenerator) -> bool:
	if not sudah_mulai or not preman.is_empty():
		return false
	if preman_nanti < 0:
		jadwalkan_preman(r)
	if sekarang() < preman_nanti or menit < float(_preman["jam"][0]) * 60 or menit > float(_preman["jam"][1]) * 60:
		return false
	var u := int(_preman["kelipatan"])
	var paling := maxi(int(_preman["minta_min"]), int(_preman["minta_max"]))  # Game CP bisa membalik batasnya
	preman = {"minta": r.randi_range(int(_preman["minta_min"]) / u, paling / u) * u, "mulai": sekarang(), "ditolak": false}
	return true

func _preman_pergi(r: RandomNumberGenerator, alasan: String) -> void:
	preman = {}
	jadwalkan_preman(r)
	ubah_puas(float(_preman["puas"][alasan]))

func bayar_preman(r: RandomNumberGenerator) -> bool:
	if preman.is_empty() or kas < int(preman["minta"]):
		return false
	bayar(int(preman["minta"]))
	_preman_pergi(r, "bayar")
	return true

func tolak_preman() -> void:
	preman["ditolak"] = true

func peluang_usir() -> float:
	return clampf(bintang("security") * float(_preman["usir_per_bintang"]), 0, 0.95)

func usir_preman(r: RandomNumberGenerator) -> bool:
	if r.randf() < peluang_usir():
		_preman_pergi(r, "usir")
		return true
	tolak_preman()
	ubah_puas(float(_preman["puas"]["gagal"]))
	return false

## Halte sudah kosong, jadi tidak ada lagi yang bisa dipalak.
func preman_bosan(r: RandomNumberGenerator) -> bool:
	if preman.is_empty() or kacau < 1.0:
		return false
	_preman_pergi(r, "kosong")
	return true

## Pegawai yang masih bertahan; yang direkrut terakhir kabur duluan.
func pegawai_bertahan() -> Array:
	return pegawai.slice(0, ceili(pegawai.size() * (1.0 - kacau)))

func ramai(jam: float) -> float:
	var r: Array = _halte["jam_ramai"]
	for i in r.size() - 1:
		if jam < float(r[i + 1][0]):
			return lerpf(r[i][1], r[i + 1][1], clampf(inverse_lerp(r[i][0], r[i + 1][0], jam), 0, 1))
	return r[-1][1]

func per_jam() -> float:
	return minf(permintaan(), kapasitas())

## Yang mau naik per jam. Kalau lebih dari kapasitas bus, sisanya tidak terangkut.
func permintaan(jam := menit / 60.0) -> float:
	var loket := minf(float(_halte["pegawai"]["tanpa_loket"]) + bintang("loket") * 0.08, 1.2)
	return float(tingkat()["per_jam"]) * _kali("ramai") * ramai(jam) * (0.4 + 0.8 * kepuasan / 100.0) * loket * pengali_tamu * (1.0 - kacau) * (1.0 + _naik_sekarang() * float(_halte["mutu"]["ramai"]))

## Kepuasan pelan-pelan bergerak ke angka ini.
func sasaran_puas() -> float:
	var s := float(tingkat()["puas"])
	for d in dekor:
		s += float(info_dekor(d)["puas"]) * (1.0 + float(_halte["mutu"]["puas"]) * (mutu_dekor(d) - 1))
	s += minf(bintang("pramusapa") * 2.5, 15) + minf(bintang("security") * 1.5, 9)
	if permintaan() > kapasitas():
		s -= 8
	return clampf(s + (kebersihan - 60) * 0.25, 0, 100)

func ubah_puas(banyak: float) -> void:
	kepuasan = clampf(kepuasan + banyak, 0, 100)

# ---------- Bangunan dan dekorasi ----------

func tingkat() -> Dictionary:
	return _halte["tingkat"][clampi(level_halte, 1, _halte["tingkat"].size()) - 1]

## Kosong kalau halte sudah lengkap.
func tingkat_berikut() -> Dictionary:
	return _halte["tingkat"][level_halte] if level_halte < _halte["tingkat"].size() else {}

func info_dekor(id: String) -> Dictionary:
	for d: Dictionary in _halte["dekor"]:
		if d["id"] == id:
			return d
	return {}

## Dekorasi yang belum ada dan sudah boleh dipasang.
func dekor_tersedia() -> Array:
	return _halte["dekor"].filter(func(d: Dictionary) -> bool: return not d["id"] in dekor and level_halte >= int(d["tingkat"]))

func mutu_dekor(id: String) -> int:
	return int(mutu.get(id, 1)) if id in dekor else 0

func _naik_sekarang() -> int:
	return dekor.reduce(func(n: int, id: String) -> int: return n + mutu_dekor(id) - 1, 0)

## Pekerjaan berikutnya untuk "tingkat" atau id dekorasi: nama, biaya, dan jamnya. Kosong = sudah mentok atau tidak ada.
func pekerjaan(apa: String) -> Dictionary:
	if apa == "tingkat":
		return tingkat_berikut()
	var d := info_dekor(apa)
	var lv := mutu_dekor(apa) + 1
	if d.is_empty() or lv > MUTU_MAKS:
		return {}
	return d if lv == 1 else d.merged({"nama": "%s Lv %d" % [d["nama"], lv], "biaya": d["biaya%d" % lv]}, true)

## Yang dibilang penumpang tentang fasilitas yang sudah terpasang.
func komentar_fasilitas() -> Array:
	return dekor.reduce(func(h: Array, id: String) -> Array: return h + info_dekor(id).get("komentar", []), [])

func _info_proyek() -> Dictionary:
	return {} if proyek.is_empty() else pekerjaan(proyek["apa"])

func nama_proyek() -> String:
	return str(_info_proyek().get("nama", ""))

func biaya_lembur() -> int:
	return 0 if proyek.is_empty() else int(harga(_info_proyek()) * float(_halte["lembur"]))

## Bayar lembur: sisa waktu tinggal separuh, dan yang tinggal sejam langsung jadi.
func percepat() -> bool:
	if proyek.is_empty() or kas < biaya_lembur():
		return false
	var sisa := float(proyek["selesai"]) - sekarang()
	if sisa <= 0:
		return false
	bayar(biaya_lembur())
	proyek["selesai"] = sekarang() + (sisa / 2 if sisa > 60 else 0.0)
	return true

## `apa` = "tingkat" atau id dekorasi. false kalau uang kurang, Pak Dirman sibuk, atau belum boleh.
func bangun(apa: String) -> bool:
	var d := pekerjaan(apa)
	if d.is_empty() or not proyek.is_empty() or kas < harga(d) or (apa != "tingkat" and level_halte < int(d["tingkat"])):
		return false
	bayar(harga(d))
	proyek = {"apa": apa, "mulai": sekarang(), "selesai": sekarang() + float(d["jam"]) * 60.0}
	return true

## Nama pekerjaan yang baru saja jadi, atau "" kalau belum ada.
func cek_proyek() -> String:
	if proyek.is_empty() or sekarang() < float(proyek["selesai"]):
		return ""
	var nama := nama_proyek()
	if proyek["apa"] == "tingkat":
		level_halte = mini(level_halte + 1, _halte["tingkat"].size())
	elif not proyek["apa"] in dekor:
		dekor.append(proyek["apa"])
	else:
		mutu[proyek["apa"]] = mini(mutu_dekor(proyek["apa"]) + 1, MUTU_MAKS)
		naik_total += 1
	proyek = {}
	ubah_puas(4)
	return nama

func kapan_jadi() -> String:
	var beda := int(float(proyek["selesai"]) / HARI) - hari
	var m := int(fmod(float(proyek["selesai"]), HARI))
	return "%s %02d.%02d" % [["hari ini", "besok"][beda] if beda in [0, 1] else "hari %d" % (hari + beda), m / 60, m % 60]

func porsi_jadi() -> float:
	return clampf(inverse_lerp(float(proyek["mulai"]), float(proyek["selesai"]), sekarang()), 0, 1)

## Yang masih kurang menurut penumpang, paling penting dulu.
func kekurangan() -> Array[String]:
	var h: Array[String] = []
	if kebersihan < 45:
		h.append("Haltenya kotor.")
	if permintaan() > kapasitas():
		h.append("Busnya penuh terus, saya nggak keangkut.")
	if not tingkat_berikut().is_empty():
		h.append(tingkat_berikut()["kurang"])
	for j: Dictionary in _halte["pegawai"]["jabatan"]:
		if bintang(j["id"]) == 0:
			h.append("Belum ada %s." % j["nama"])
	for d: Dictionary in dekor_tersedia():
		h.append(d["kurang"])
	return h

# ---------- Bus ----------

func info_bus(id: String) -> Dictionary:
	for b: Dictionary in _halte["bus"]:
		if b["id"] == id:
			return b
	return {}

func kapasitas() -> float:
	return armada.reduce(func(a: float, id: String) -> float: return a + float(info_bus(id)["kapasitas"]), 0.0) * pengali_tamu

## Tempat kosong satu bus tiap singgah.
func muat(id: String) -> int:
	return maxi(1, roundi(float(info_bus(id).get("kapasitas", 0)) * float(_halte["jam_per_putaran"]) * pengali_tamu))

func beli_bus(id: String) -> bool:
	var b := info_bus(id)
	if b.is_empty() or level_halte < int(b["tingkat"]) or kas < int(b["biaya"]) or armada.size() >= int(_halte["armada"]["maksimal"]):
		return false
	bayar(int(b["biaya"]))
	armada.append(id)
	return true

func harga_jual(id: String) -> int:
	return int(float(info_bus(id)["biaya"]) * float(_halte["armada"]["harga_jual"]))

## Bus terakhir tidak bisa dijual, supaya halte tetap dilayani.
func jual_bus(id: String) -> bool:
	if armada.size() <= 1 or not id in armada:
		return false
	armada.erase(id)
	kas += harga_jual(id)
	return true

# ---------- Pegawai ----------

func bintang(jabatan: String) -> int:
	var n := 0
	for p: Dictionary in pegawai_bertahan():
		n += int(p["bintang"]) if p["jabatan"] == jabatan else 0
	return n

func gaji_harian() -> int:
	return pegawai.reduce(func(a: int, p: Dictionary) -> int: return a + int(p["gaji"]), 0)

## Pelamar hari ini. Sama sepanjang hari, ganti besok.
func pelamar(j: Dictionary) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d %s" % [hari, j["id"]])
	var nama: Array = j["calon"].duplicate()
	var h := []
	for i in int(_halte["pegawai"]["calon_per_hari"]):
		var n: String = nama.pop_at(r.randi() % nama.size())
		var b := absi(hash("%s %d %s" % [n, hari, j["id"]])) % 5 + 1
		if not pegawai.any(func(p: Dictionary) -> bool: return p["jabatan"] == j["id"] and p["nama"] == n):
			h.append({"jabatan": j["id"], "nama": n, "bintang": b, "gaji": int(j["gaji"]) + b * 20000})
	return h

## Setelah gate terpasang loketnya hilang, jadi petugasnya menjaga gate.
func nama_jabatan(j: Dictionary) -> String:
	return "Penjaga Gate" if j["id"] == "loket" and "gate" in dekor else str(j["nama"])

func jumlah_pegawai(jabatan: String) -> int:
	return pegawai.filter(func(p: Dictionary) -> bool: return p["jabatan"] == jabatan).size()

## Tempat ke-n di "urutan" pegawai terbuka kalau halte sudah tingkat n dan semua fasilitas tingkat sebelumnya terpasang.
## Mengembalikan apa yang masih kurang; kosong = sudah terbuka. Tempat pertama, penjual tiket, terbuka dari awal.
func syarat_pegawai(n: int) -> Array[String]:
	var kurang: Array[String] = []
	var perlu := mini(n, _halte["tingkat"].size())
	if level_halte < perlu:
		kurang.append(_halte["tingkat"][perlu - 1]["nama"])
	for d: Dictionary in _halte["dekor"]:
		if int(d["tingkat"]) < n and not d["id"] in dekor:
			kurang.append(d["nama"])
	return kurang

func batas_pegawai(jabatan: String) -> int:
	var u: Array = _halte["pegawai"]["urutan"]
	return range(u.size()).filter(func(i: int) -> bool: return u[i] == jabatan and syarat_pegawai(i + 1).is_empty()).size()

func rekrut(calon: Dictionary) -> bool:
	if jumlah_pegawai(calon["jabatan"]) >= batas_pegawai(calon["jabatan"]) or kas < int(calon["gaji"]):
		return false
	pegawai.append(calon)
	return true

## Yang dipecat dibayar gajinya hari itu.
func pecat(p: Dictionary) -> void:
	if p in pegawai:
		pegawai.erase(p)
		bayar(int(p["gaji"]))

# ---------- Uang, energi, istirahat ----------

func bayar(banyak: int) -> void:
	kas -= banyak
	keluar_hari += banyak

func pakai_energi(banyak: float) -> void:
	energi = clampf(energi - banyak, 0.0, 100.0)

## `menu` = [nama, harga, energi]. Mengembalikan false kalau uangnya kurang.
func beli(menu: Array) -> bool:
	if kas < int(menu[1]):
		return false
	bayar(int(menu[1]))
	pakai_energi(-float(menu[2]))
	return true

## `b` dari data/toko.json. Yang sudah punya tinggal dipakai lagi, gratis.
func beli_barang(b: Dictionary) -> bool:
	if not b["id"] in barang:
		if kas < int(b["harga"]):
			return false
		bayar(int(b["harga"]))
		barang.append(b["id"])
	tokoh = Tokoh.rapikan(tokoh.merged(b.get("pakai", {}), true))
	return true

func sedang_dipakai(b: Dictionary) -> bool:
	return b["pakai"].keys().all(func(n: String) -> bool: return int(tokoh[n]) == int(b["pakai"][n]))

## Mutu kamera HP terbaik yang dimiliki; 0 = belum punya HP.
func kamera_hp() -> float:
	return DataGame.ambil("toko")["hp"]["barang"].reduce(func(a: float, b: Dictionary) -> float: return maxf(a, float(b["kamera"])) if b["id"] in barang else a, 0.0)

func jam_teks() -> String:
	return "%02d.%02d" % [int(menit) / 60, int(menit) % 60]

func nunggak() -> bool:
	return hari > sewa_sampai

func bayar_sewa() -> bool:
	if kas < int(_halte["sewa_mingguan"]) or sewa_sampai >= hari + 21:
		return false
	bayar(int(_halte["sewa_mingguan"]))
	sewa_sampai += 7
	return true

## Istirahat sebentar tanpa ganti hari.
func rebahan() -> void:
	_lewati(minf(menit + 120, _tutup()))
	pakai_energi(-40)

func _lewati(sampai: float) -> void:
	while menit < sampai:
		jalankan(minf(10, sampai - menit))
		cek_proyek()

## Halte jalan sampai tutup, gaji dibayar, lalu pagi berikutnya. Yang nunggak sewa tidur di tenda dan bangun masih capek.
func tidur() -> Dictionary:
	_lewati(_tutup())
	if not preman.is_empty():  # halte tutup, dia ikut pulang; jadwal berikutnya diundi besok
		preman = {}
		preman_nanti = -1
	kacau = 0
	var gaji := gaji_harian()
	bayar(gaji)
	kas += setoran
	var laporan := {"hari": hari, "penumpang": int(penumpang_hari), "masuk": int(masuk_hari), "gaji": gaji, "setoran": setoran, "keluar": keluar_hari - gaji, "kas": kas, "puas": roundi(kepuasan)}
	energi = 60.0 if nunggak() else 100.0
	penumpang_hari = 0
	menunggu = 5
	masuk_hari = 0
	keluar_hari = 0
	hari += 1
	menit = float(_eko["waktu"]["jam_buka"]) * 60.0
	return laporan

# ---------- Simpanan ----------

func ke_kamus() -> Dictionary:
	return {"hari": hari, "halte_ke": halte_ke, "setoran": setoran, "menit": menit, "kas": kas, "energi": energi, "level_halte": level_halte, "sudah_mulai": sudah_mulai, "pernah_ngopi": pernah_ngopi, "posisi": [posisi.x, posisi.y], "tokoh": tokoh.duplicate(), "dekor": dekor.duplicate(), "mutu": mutu.duplicate(), "mutu_lama": mutu_lama.duplicate(), "naik_total": naik_total, "proyek": proyek.duplicate(), "pegawai": pegawai.duplicate(true), "armada": armada.duplicate(), "kepuasan": kepuasan, "kebersihan": kebersihan, "sewa_sampai": sewa_sampai, "penumpang_hari": penumpang_hari, "menunggu": menunggu, "preman": preman.duplicate(), "preman_nanti": preman_nanti, "kacau": kacau, "masuk_hari": masuk_hari, "keluar_hari": keluar_hari, "gate_terpisah": true, "barang": barang.duplicate(), "igram": igram.ke_kamus()}

static func _mutu_sah(m: Variant) -> Dictionary:
	var h := {}
	if m is Dictionary:
		for id: String in m:
			h[id] = clampi(int(m[id]), 1, MUTU_MAKS)
	return h

## Kunci yang tidak ada di simpanan lama memakai nilai awal.
static func dari_kamus(d: Dictionary) -> Keadaan:
	var k := Keadaan.new()
	k.hari = int(d.get("hari", k.hari))
	k.menit = float(d.get("menit", k.menit))
	k.kas = int(d.get("kas", k.kas))
	k.energi = clampf(float(d.get("energi", 100.0)), 0.0, 100.0)
	k.pernah_ngopi = bool(d.get("pernah_ngopi", false))
	var p: Array = d.get("posisi", [k.posisi.x, k.posisi.y])
	k.posisi = Vector2(p[0], p[1])
	k.tokoh = Tokoh.rapikan(d["tokoh"] if d.get("tokoh") is Dictionary else {})
	k.sewa_sampai = int(d.get("sewa_sampai", k.hari + 6))
	k.barang = (d.get("barang", []) as Array).filter(func(x: Variant) -> bool: return x is String)
	k.igram = Igram.dari_kamus(d.get("igram", {}))
	if d.has("nilai"):  # simpanan dari cerita tukang: kas dan tokoh dipakai, haltenya mulai dari konter
		return k
	k.sudah_mulai = bool(d.get("sudah_mulai", false))
	k.halte_ke = clampi(int(d.get("halte_ke", 1)), 1, 2)
	k.setoran = maxi(int(d.get("setoran", 0)), 0)
	k.level_halte = clampi(int(d.get("level_halte", 1)), 1, k._halte["tingkat"].size())
	k.dekor = (d.get("dekor", []) as Array).filter(func(x: Variant) -> bool: return x is String and not k.info_dekor(x).is_empty())
	if k.level_halte >= 5 and not d.has("gate_terpisah") and not "gate" in k.dekor:  # dulu gate satu paket dengan loket
		k.dekor.append("gate")
	k.mutu = _mutu_sah(d.get("mutu"))
	k.mutu_lama = _mutu_sah(d.get("mutu_lama"))
	k.naik_total = maxi(int(d.get("naik_total", 0)), 0)
	k.pegawai = d.get("pegawai", [])
	var bus := (d.get("armada", []) as Array).filter(func(x: Variant) -> bool: return x is String and not k.info_bus(x).is_empty())
	if not bus.is_empty():
		k.armada = bus
	var pr: Dictionary = d.get("proyek", {})
	k.proyek = pr if pr.has_all(["apa", "mulai", "selesai"]) and not k.pekerjaan(str(pr["apa"])).is_empty() else {}
	k.kepuasan = clampf(float(d.get("kepuasan", k.kepuasan)), 0, 100)
	k.kebersihan = clampf(float(d.get("kebersihan", k.kebersihan)), 0, 100)
	k.penumpang_hari = float(d.get("penumpang_hari", 0))
	k.menunggu = maxf(float(d.get("menunggu", 5)), 0)
	var pm: Variant = d.get("preman", {})
	k.preman = pm if pm is Dictionary and pm.has_all(["minta", "mulai", "ditolak"]) else {}
	k.preman_nanti = float(d.get("preman_nanti", -1))
	k.kacau = clampf(float(d.get("kacau", 0)), 0, 1)
	k.masuk_hari = float(d.get("masuk_hari", 0))
	k.keluar_hari = int(d.get("keluar_hari", 0))
	return k
