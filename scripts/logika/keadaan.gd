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
var sudah_mulai := false
var pernah_ngopi := false
var posisi := Vector2(1570, 250)
var tokoh: Dictionary = Tokoh.bawaan()
var dekor: Array = []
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
var masuk_hari := 0.0
var keluar_hari := 0
var pengali_tamu := 1

var _eko: Dictionary = DataGame.ambil("ekonomi")
var _halte: Dictionary = DataGame.ambil("halte")
var _receh := 0.0

func _init() -> void:
	menit = _eko["waktu"]["mulai_hari_pertama_menit"]
	kas = int(_eko["modal_awal"])

# ---------- Waktu dan penumpang ----------

func sekarang() -> float:
	return hari * HARI + menit

## Mengembalikan true kalau sudah jam tutup.
func maju_waktu(detik: float) -> bool:
	jalankan(detik * 60.0 / float(_eko["waktu"]["detik_per_jam"]))
	return menit >= _tutup()

func _tutup() -> float:
	return float(_eko["waktu"]["jam_tutup"]) * 60.0

## Halte tetap jalan walau managernya ngopi: penumpang, uang, kebersihan, dan kepuasan dihitung dari waktu.
func jalankan(lama: float) -> void:
	menit += lama
	if not sudah_mulai:
		return
	var n := per_jam() * lama / 60.0
	penumpang_hari += n
	var hasil := n * float(_halte["per_penumpang"])
	for d in dekor:
		hasil *= 1.0 + float(info_dekor(d).get("tambah_hasil", 0.0))
	masuk_hari += hasil
	_receh += hasil
	kas += int(_receh)
	_receh -= int(_receh)
	kebersihan = clampf(kebersihan + (bintang("cleaning") * 1.5 - (3.0 if "sampah" in dekor else 4.0)) * lama / 60.0, 0, 100)
	kepuasan = move_toward(kepuasan, sasaran_puas(), 6.0 * lama / 60.0)

func ramai(jam: float) -> float:
	var r: Array = _halte["jam_ramai"]
	for i in r.size() - 1:
		if jam < float(r[i + 1][0]):
			return lerpf(r[i][1], r[i + 1][1], clampf(inverse_lerp(r[i][0], r[i + 1][0], jam), 0, 1))
	return r[-1][1]

func per_jam() -> float:
	return minf(permintaan(), kapasitas())

## Yang mau naik per jam. Kalau lebih dari kapasitas bus, sisanya tidak terangkut.
func permintaan() -> float:
	var loket := minf(float(_halte["pegawai"]["tanpa_loket"]) + bintang("loket") * 0.08, 1.2)
	return float(tingkat()["per_jam"]) * ramai(menit / 60.0) * (0.4 + 0.8 * kepuasan / 100.0) * loket * pengali_tamu

## Kepuasan pelan-pelan bergerak ke angka ini.
func sasaran_puas() -> float:
	var s := float(tingkat()["puas"])
	for d in dekor:
		s += float(info_dekor(d)["puas"])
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

func nama_proyek() -> String:
	return "" if proyek.is_empty() else str((tingkat_berikut() if proyek["apa"] == "tingkat" else info_dekor(proyek["apa"])).get("nama", ""))

## `apa` = "tingkat" atau id dekorasi. false kalau uang kurang, Pak Dirman sibuk, atau belum boleh.
func bangun(apa: String) -> bool:
	var d := tingkat_berikut() if apa == "tingkat" else info_dekor(apa)
	if d.is_empty() or not proyek.is_empty() or kas < int(d["biaya"]) or (apa != "tingkat" and not d in dekor_tersedia()):
		return false
	bayar(int(d["biaya"]))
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
	for p: Dictionary in pegawai:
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

func jumlah_pegawai(jabatan: String) -> int:
	return pegawai.filter(func(p: Dictionary) -> bool: return p["jabatan"] == jabatan).size()

func rekrut(calon: Dictionary) -> bool:
	if jumlah_pegawai(calon["jabatan"]) >= int(_halte["pegawai"]["maksimal"]) or kas < int(calon["gaji"]):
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
	var gaji := gaji_harian()
	bayar(gaji)
	var laporan := {"hari": hari, "penumpang": int(penumpang_hari), "masuk": int(masuk_hari), "gaji": gaji, "keluar": keluar_hari - gaji, "kas": kas, "puas": roundi(kepuasan)}
	energi = 60.0 if nunggak() else 100.0
	penumpang_hari = 0
	masuk_hari = 0
	keluar_hari = 0
	hari += 1
	menit = float(_eko["waktu"]["jam_buka"]) * 60.0
	return laporan

# ---------- Simpanan ----------

func ke_kamus() -> Dictionary:
	return {"hari": hari, "menit": menit, "kas": kas, "energi": energi, "level_halte": level_halte, "sudah_mulai": sudah_mulai, "pernah_ngopi": pernah_ngopi, "posisi": [posisi.x, posisi.y], "tokoh": tokoh.duplicate(), "dekor": dekor.duplicate(), "proyek": proyek.duplicate(), "pegawai": pegawai.duplicate(true), "armada": armada.duplicate(), "kepuasan": kepuasan, "kebersihan": kebersihan, "sewa_sampai": sewa_sampai, "penumpang_hari": penumpang_hari, "masuk_hari": masuk_hari, "keluar_hari": keluar_hari}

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
	if d.has("nilai"):  # simpanan dari cerita tukang: kas dan tokoh dipakai, haltenya mulai dari konter
		return k
	k.sudah_mulai = bool(d.get("sudah_mulai", false))
	k.level_halte = clampi(int(d.get("level_halte", 1)), 1, k._halte["tingkat"].size())
	k.dekor = (d.get("dekor", []) as Array).filter(func(x: Variant) -> bool: return x is String and not k.info_dekor(x).is_empty())
	k.pegawai = d.get("pegawai", [])
	var bus := (d.get("armada", []) as Array).filter(func(x: Variant) -> bool: return x is String and not k.info_bus(x).is_empty())
	if not bus.is_empty():
		k.armada = bus
	var pr: Dictionary = d.get("proyek", {})
	k.proyek = pr if pr.has_all(["apa", "mulai", "selesai"]) else {}
	k.kepuasan = clampf(float(d.get("kepuasan", k.kepuasan)), 0, 100)
	k.kebersihan = clampf(float(d.get("kebersihan", k.kebersihan)), 0, 100)
	k.penumpang_hari = float(d.get("penumpang_hari", 0))
	k.masuk_hari = float(d.get("masuk_hari", 0))
	k.keluar_hari = int(d.get("keluar_hari", 0))
	return k
