class_name Keadaan
extends RefCounted
## Seluruh keadaan permainan manager halte: waktu, kas, bangunan, pegawai, kepuasan, dan kontrakan. Tanpa tampilan.

const HARI := 1440.0  ## menit

var masalah := {}
var masalah_nanti := -1.0
var hari := 1
var menit := 0.0
var kas := 0
var energi := 100.0  ## 0 = tidak bisa lari
## Level manager dan persen menuju level berikutnya. Naik dari bangunan, fasilitas, penumpang yang naik bus, dan ngobrol.
var level := 1
var xp := 0.0
var sosial := 10.0  ## 0 sampai 100, jadi bintang 1 sampai 5
## Semua halte jalan bersamaan. Yang dibaca `level_halte`, `dekor`, `pegawai`, dan seterusnya adalah halte `aktif`; pindah lewat di().
var tempat: Dictionary = {}
var aktif := "utara"
var _t: Dictionary
var sudah_mulai := false
var pernah_ngopi := false
var sudah_rebahan := false
var posisi := Vector2(1570, 170)
var tokoh: Dictionary = Tokoh.bawaan()
const MUTU_MAKS := 10
## Urutan halte dibuka. Utara dan selatan = bus stop di trotoar untuk bus kecil dan angkot; utama = halte di median untuk bus besar.
const URUTAN := ["utara", "selatan", "utama1", "utama2"]
## 0 = belum dibuka; naik satu tiap bangunan jadi.
var level_halte: int:
	get: return int(_t["level"])
	set(v): _t["level"] = v
var dekor: Array:
	get: return _t["dekor"]
	set(v): _t["dekor"] = v
## id dekorasi: level 1 sampai MUTU_MAKS; tidak tercatat = level 1
var mutu: Dictionary:
	get: return _t["mutu"]
	set(v): _t["mutu"] = v
## Yang sedang dikerjakan tukang di halte ini: {"apa": "tingkat" atau id dekorasi, "selesai": menit sejak hari 0}. Kosong = menganggur.
var proyek: Dictionary:
	get: return _t["proyek"]
	set(v): _t["proyek"] = v
## Tiap isi: {"jabatan", "nama", "bintang"}; gajinya lihat gaji().
var pegawai: Array:
	get: return _t["pegawai"]
	set(v): _t["pegawai"] = v
var kepuasan: float:
	get: return _t["kepuasan"]
	set(v): _t["kepuasan"] = v
var kebersihan: float:
	get: return _t["kebersihan"]
	set(v): _t["kebersihan"] = v
## Sudah di halte, belum naik bus.
var menunggu: float:
	get: return _t["menunggu"]
	set(v): _t["menunggu"] = v
var pengali_tamu: int:
	get: return int(_t["pengali"])
	set(v): _t["pengali"] = v
## Id bus yang dimiliki. Dua bus kecil pertama gratis.
var armada: Array = ["kecil", "kecil"]
var sewa_sampai := 7  ## hari terakhir yang sudah dibayar
var penumpang_hari := 0.0
var masuk_hari := 0.0
var keluar_hari := 0
var total_penumpang := 0.0
var riwayat: Array = []  ## laporan tujuh malam terakhir
## Kerusakan yang belum beres: {"jenis": "bus", "halte", atau "fasilitas", "di", "apa", "judul", "biaya", "jam", "sampai"}. "sampai" 0 = belum ada montir.
var rusak: Array = []
var rusak_nanti := -1.0
var suara := 1.0  ## 0 sampai 1, dari Setting di HP
var barang: Array = ["hp_awal"]  ## id dari data/toko.json yang sudah dibeli
var igram := Igram.new()
## Isi chat di HP, yang terbaru di belakang: {"dengan": "ratna" atau "dirman", "siapa", "teks", "waktu"}.
var chat: Array = []
var chat_baru := {}  ## kontak: jumlah pesan yang belum dibaca
var misi := ""  ## misi terakhir yang dikirim kantor pusat
var kunjungan: Array = []  ## kedatangan Bu Ratna yang sudah lewat, seperti "mulai/selatan" dan "selesai/utara"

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
	for id: String in URUTAN:
		tempat[id] = {"level": 0, "dekor": [], "mutu": {}, "proyek": {}, "pegawai": [], "kepuasan": 25.0, "kebersihan": 80.0, "menunggu": 0.0, "orang": 0.0, "masuk": 0.0, "pengali": 1}
	di("utara")
	level_halte = 1
	menunggu = 5.0

# ---------- Halte yang mana ----------

func di(id: String) -> void:
	aktif = id
	_t = tempat[id]

func buka() -> Array:
	return URUTAN.filter(func(id: String) -> bool: return int(tempat[id]["level"]) > 0)

## Menjalankan `f` di tiap halte yang sudah buka, lalu kembali ke halte semula. Mengembalikan hasil tiap halte.
func tiap(f: Callable) -> Array:
	var semula := aktif
	var h := []
	for id: String in buka():
		di(id)
		h.append(f.call())
	di(semula)
	return h

static func utama(id: String) -> bool:
	return id.begins_with("utama")

func info_tempat(id := aktif) -> Dictionary:
	return _halte["tempat"][URUTAN.find(id)]

func nama_tempat(id := aktif) -> String:
	return info_tempat(id)["nama"]

## Halte yang levelnya harus dinaikkan dulu sebelum `id` boleh dibuka. Kosong = boleh.
func syarat_buka(id := aktif) -> Array[String]:
	var h: Array[String] = []
	var s: Dictionary = info_tempat(id).get("syarat", {})
	for x: String in s:
		if int(tempat[x]["level"]) < int(s[x]):
			h.append("%s sampai tahap %d" % [nama_tempat(x), int(s[x])])
	return h

## Tingkat, fasilitas, dan urutan pegawai untuk jenis halte ini.
func jenis() -> Dictionary:
	return _halte if utama(aktif) else _halte["pinggir"]

func puas_rata() -> float:
	return tiap(func() -> float: return kepuasan).reduce(func(a: float, b: float) -> float: return a + b, 0.0) / buka().size()

func menunggu_semua() -> float:
	return tiap(func() -> float: return menunggu).reduce(func(a: float, b: float) -> float: return a + b, 0.0)

# ---------- Level dan rating sosial ----------

## `persen` dibagi makin besar tiap level, jadi makin tinggi makin lama.
func tambah_xp(persen: float) -> void:
	xp += nilai_xp(persen)
	while xp >= 100:
		xp -= 100
		level += 1

func nilai_xp(persen: float) -> float:
	return persen / (1.0 + (level - 1) * float(_eko["level"]["makin_sulit"]))

func rating() -> float:
	return 1.0 + sosial / 25.0

func ngobrol() -> void:
	sosial = minf(sosial + float(_eko["sosial"]["per_obrolan"]), 100)
	tambah_xp(float(_eko["level"]["obrolan"]))

# ---------- Waktu dan penumpang ----------

var _hari_kalender := 0
var _faktor_libur := 1.0

func faktor_libur() -> float:
	if hari != _hari_kalender:
		_hari_kalender = hari
		_faktor_libur = Kalender.faktor(Kalender.tanggal(hari))
	return _faktor_libur

func sekarang() -> float:
	return hari * HARI + menit

## Mengembalikan true kalau sudah jam tutup.
func maju_waktu(detik: float) -> bool:
	jalankan(detik * 60.0 / float(_eko["waktu"]["detik_per_jam"]), true)
	return menit >= _tutup()

func _tutup() -> float:
	return maxf(21.0, float(_eko["waktu"]["jam_tutup"])) * 60.0

## Halte tetap jalan walau managernya ngopi. Saat waktu berjalan biasa (`bus_tampil`), penumpang baru terhitung
## ketika naik bus di layar, lewat naik(). Saat waktu dilompati, yang terangkut dihitung dari kapasitas bus.
func jalankan(lama: float, bus_tampil := false) -> void:
	menit += lama
	if not sudah_mulai:
		return
	_urus_preman(lama)
	tiap(_jalan.bind(lama, bus_tampil))

func _jalan(lama: float, bus_tampil: bool) -> void:
	# Yang menunggu lebih dari dua jam menyerah dan cari ojek.
	var calon := permintaan()
	menunggu = minf(menunggu + calon * lama / 60.0, maxf(calon * 2.0 + 5.0, menunggu))
	if not preman.is_empty() and preman["ditolak"]:
		menunggu = minf(menunggu, 16.0 * (1.0 - kacau))
	if not bus_tampil:
		naik(minf(menunggu, kapasitas() * lama / 60.0))
	kebersihan = clampf(kebersihan + (bintang("cleaning") * 1.5 - (3.0 if hidup("sampah") else 4.0)) * lama / 60.0, 0, 100)
	kepuasan = move_toward(kepuasan, sasaran_puas(), 6.0 * lama / 60.0)

## `n` orang naik bus: baru di sini penumpang dan pemasukan bertambah.
func naik(n: float) -> void:
	if not sudah_mulai:
		return
	menunggu = maxf(menunggu - n, 0.0)
	penumpang_hari += n
	total_penumpang += n
	_t["orang"] += n
	if n >= 1.0 or float(_t["orang"]) >= 1.0:
		_t["pernah_terlayani"] = true
	tambah_xp(n * float(_eko["level"]["per_penumpang"]))
	var hasil := n * _per_orang()
	_t["masuk"] += hasil
	masuk_hari += hasil
	_receh += hasil
	kas += int(_receh)
	_receh -= int(_receh)

func _per_orang() -> float:
	return dekor.reduce(func(a: float, d: String) -> float: return a * (1.0 + (float(info_dekor(d).get("tambah_hasil", 0.0)) * _kuat(d) if hidup(d) else 0.0)), float(_halte["per_penumpang"]))

## Manfaat fasilitas dibanding Lv 1.
func _kuat(id: String) -> float:
	return 1.0 + float(_halte["mutu"]["puas"]) * (mutu_dekor(id) - 1)

# ---------- Harga ----------

func _kali(apa: String) -> float:
	return float(_halte["halte_dua"][apa]) if aktif == "utama2" else 1.0

func harga(d: Dictionary) -> int:
	return int(float(d["biaya"]) * _kali("biaya"))

func lengkap() -> bool:
	return tingkat_berikut().is_empty() and dekor.size() == jenis()["dekor"].size()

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
	if kapasitas() == 0:  # belum ada bus yang berhenti di sini
		return 0.0
	# Halte lain ikut mengantar penumpang ke sini: makin banyak yang buka, makin ramai semuanya.
	var sambung := (1.0 + (buka().size() - 1) * float(_halte["integrasi"])) * (1.0 + (rating() - 1.0) * float(_eko["sosial"]["ramai_per_bintang"]))
	return float(tingkat()["per_jam"]) * _kali("ramai") * ramai(jam) * (0.4 + 0.8 * kepuasan / 100.0) * loket * pengali_tamu * faktor_libur() * sambung * (1.0 - kacau) * (1.0 + _naik_sekarang() * float(_halte["mutu"]["ramai"]))

## Kepuasan pelan-pelan bergerak ke angka ini.
func sasaran_puas() -> float:
	var s := float(tingkat()["puas"])
	for d: String in dekor:
		s += float(info_dekor(d)["puas"]) * _kuat(d) if hidup(d) else 0.0
	s -= rusak.filter(func(r: Dictionary) -> bool: return r["di"] == aktif).size() * float(_eko["kerusakan"]["puas"])
	s += minf(bintang("pramusapa") * 2.5, 15) + minf(bintang("security") * 1.5, 9)
	if permintaan() > kapasitas():
		s -= 8
	return clampf(s + (kebersihan - 60) * 0.25, 0, 100)

func ubah_puas(banyak: float) -> void:
	kepuasan = clampf(kepuasan + banyak, 0, 100)

# ---------- Bangunan dan dekorasi ----------

func tingkat() -> Dictionary:
	var s: Array = jenis()["tingkat"]
	return s[clampi(level_halte, 1, s.size()) - 1]

## Kosong kalau halte sudah lengkap. Halte utama yang baru dibuka langsung berperon, karena bus besar butuh lantai tinggi.
func tingkat_berikut() -> Dictionary:
	var s: Array = jenis()["tingkat"]
	return s[maxi(level_halte, _tahap_awal() - 1)] if level_halte < s.size() else {}

func _tahap_awal() -> int:
	return 2 if utama(aktif) else 1

## Pembangunan yang paling masuk akal berikutnya: [id halte, tingkat]. Kosong = semua bangunan sudah jadi.
func saran() -> Array:
	var h := []
	var semula := aktif
	for id: String in URUTAN:
		di(id)
		if level_halte == 0 or id == URUTAN[-1]:
			var s: Dictionary = info_tempat().get("syarat", {})
			for x: String in s:
				if int(tempat[x]["level"]) < int(s[x]):
					di(x)
					break
			break
	for id: String in [aktif] + URUTAN:
		di(id)
		if h.is_empty() and not tingkat_berikut().is_empty():
			h = [id, tingkat_berikut()]
	di(semula)
	return h

## Semua halte sudah sampai tahap bangunan terakhir.
func bangunan_lengkap() -> bool:
	return saran().is_empty()

## Nama pekerjaan dari saran(), misalnya "bangun Halte Pinggir 2".
func nama_saran() -> String:
	var s := saran()
	return "" if s.is_empty() else ("bangun " + nama_tempat(s[0]) if int(tempat[s[0]]["level"]) == 0 else "%s di %s" % [str(s[1]["nama"]).to_lower(), nama_tempat(s[0])])

# ---------- Chat dan kantor pusat ----------

## Menaruh satu dialog dari data/dialog/bab1.json ke chat. `baru` = pemain belum melihatnya.
func kirim_chat(dengan: String, id: String, tambahan := {}, baru := true) -> void:
	for b: Dictionary in DataGame.ambil("dialog/bab1")[id]:
		chat.append({"dengan": dengan, "siapa": b["siapa"], "teks": DataGame.teks(b["teks"], tambahan), "waktu": "Hari %d, %s" % [hari, jam_teks()]})
	chat = chat.slice(-80)
	if baru:
		chat_baru[dengan] = int(chat_baru.get(dengan, 0)) + 1

func belum_dibaca() -> int:
	return chat_baru.values().reduce(func(a: int, b: int) -> int: return a + b, 0)

## Misi mengikuti saran(). true = ada misi baru yang dikirim; `ulang` = pemain menanyakannya lagi.
func tanpa_layanan() -> String:
	var arah := arah_bus()
	for id: String in buka():
		if utama(id):
			if not arah.has(1) and not arah.has(-1):
				return id
		elif not arah.has(2 if id == "utara" else -2):
			return id
	return ""

func kirim_misi(ulang := false) -> bool:
	var s := saran()
	var mentok := s.is_empty() and tiap(func() -> bool: return jenis()["dekor"].all(func(d: Dictionary) -> bool: return pekerjaan(d["id"]).is_empty())).all(func(x: bool) -> bool: return x)
	var tanpa_bus := tanpa_layanan()
	var pertama := ""
	if tanpa_bus.is_empty():
		for halte: String in buka():
			if utama(halte) and not bool(tempat[halte].get("pernah_terlayani", false)):
				pertama = halte
				break
	var kini := "armada/" + tanpa_bus if tanpa_bus != "" else "angkut/" + pertama if pertama != "" else nama_saran() if not s.is_empty() else "tamat" if mentok else "mutu"
	if kini == misi and not ulang:
		return false
	misi = kini
	if tanpa_bus != "":
		var id := "diesel" if utama(tanpa_bus) else "mikro"
		var b := info_bus(id)
		kirim_chat("ratna", "misi_armada", {"tempat": nama_tempat(tanpa_bus), "bus": DataGame.teks(b["nama"]), "harga": DataGame.rupiah(int(b["biaya"]))}, not ulang)
		return true
	if pertama != "":
		kirim_chat("ratna", "misi_penumpang", {"tempat": nama_tempat(pertama)}, not ulang)
		return true
	var isi := {}
	if not s.is_empty():
		var semula := aktif
		di(s[0])
		isi = {"misi": kini, "harga": DataGame.rupiah(harga(s[1])), "jam": int(s[1]["jam"])}
		di(semula)
	if mentok:
		isi["jumlah"] = str(int(total_penumpang))
	kirim_chat("ratna", "misi_bangun" if not s.is_empty() else "misi_tamat" if mentok else "misi_mutu", isi, not ulang)
	return true

## Bu Ratna hanya datang waktu halte baru mulai dibangun, dan waktu semua tahap bangunan satu halte selesai.
func kunjungan_berikut() -> String:
	for id: String in URUTAN:
		var t: Dictionary = tempat[id]
		var apa := ""
		if int(t["level"]) == 0 and not t["proyek"].is_empty():
			apa = "mulai/" + id
		elif int(t["level"]) == (_halte if utama(id) else _halte["pinggir"])["tingkat"].size():
			apa = "selesai/" + id
		if apa != "" and not apa in kunjungan:
			return apa
	return ""

## Yang sudah jadi dianggap sudah dikunjungi.
func lewati_kunjungan() -> void:
	while kunjungan_berikut() != "":
		kunjungan.append(kunjungan_berikut())

## Isi {proyek} dan {kapan} untuk omongan Pak Dirman, dari halte aktif.
func info_kerja() -> Dictionary:
	return {"proyek": "%s di %s" % [nama_proyek(), nama_tempat()] if level_halte > 0 else nama_tempat(), "kapan": kapan_jadi()}

## Tahap bangunan halte yang paling maju.
func tahap_tertinggi() -> int:
	return tempat.values().reduce(func(a: int, x: Dictionary) -> int: return maxi(a, int(x["level"])), 0)

func info_dekor(id: String) -> Dictionary:
	for d: Dictionary in jenis()["dekor"]:
		if d["id"] == id:
			return d
	return {}

## Dekorasi yang belum ada dan sudah boleh dipasang.
func dekor_tersedia() -> Array:
	return jenis()["dekor"].filter(func(d: Dictionary) -> bool: return not d["id"] in dekor and level_halte >= int(d["tingkat"]))

func mutu_dekor(id: String) -> int:
	return int(mutu.get(id, 1)) if id in dekor else 0

func maks(id: String) -> int:
	return int(info_dekor(id).get("maks", MUTU_MAKS))

## Terpasang dan tidak sedang rusak.
func hidup(id: String) -> bool:
	return id in dekor and not rusak.any(func(r: Dictionary) -> bool: return r["di"] == aktif and r["apa"] == id)

func _naik_sekarang() -> int:
	return dekor.reduce(func(n: int, id: String) -> int: return n + mutu_dekor(id) - 1, 0)

## Pekerjaan berikutnya untuk "tingkat" atau id dekorasi: nama, biaya, dan jamnya. Kosong = sudah mentok atau tidak ada.
func pekerjaan(apa: String) -> Dictionary:
	if apa == "tingkat":
		return tingkat_berikut()
	var d := info_dekor(apa)
	var lv := mutu_dekor(apa) + 1
	if d.is_empty() or lv > maks(apa):
		return {}
	return d if lv == 1 else d.merged({"nama": "%s Lv %d" % [d["nama"], lv], "biaya": snappedf(float(d["biaya"]) * pow(1.0 + float(d["naik"]) / 100.0, lv - 1), 10000)}, true)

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
	if d.is_empty() or not proyek.is_empty() or kas < harga(d) or (apa != "tingkat" and level_halte < int(d["tingkat"])) or (level_halte == 0 and not syarat_buka().is_empty()):
		return false
	bayar(harga(d))
	proyek = {"apa": apa, "mulai": sekarang(), "selesai": sekarang() + float(d["jam"]) * 60.0}
	return true

## Pekerjaan yang baru jadi di halte mana pun: [nama lengkap, "halte" kalau baru dibuka, atau "tingkat", atau id dekorasi].
func cek_semua_proyek() -> Array:
	var h := []
	var semula := aktif
	for id: String in URUTAN:
		di(id)
		var baru := level_halte == 0
		var apa: String = proyek.get("apa", "")
		var n := cek_proyek()
		if n != "":
			h.append([n if baru else "%s di %s" % [n, nama_tempat()], "halte" if baru else apa])
	di(semula)
	return h

## Nama pekerjaan yang baru saja jadi di halte aktif, atau "" kalau belum ada.
func cek_proyek() -> String:
	if proyek.is_empty() or sekarang() < float(proyek["selesai"]):
		return ""
	var nama := nama_proyek()
	var untung: String
	if proyek["apa"] == "tingkat":
		untung = "bangunan" if level_halte > 0 else "halte_baru"
		if level_halte == 0:
			nama = nama_tempat()
		level_halte = maxi(level_halte + 1, _tahap_awal())
	elif not proyek["apa"] in dekor:
		untung = "fasilitas"
		dekor.append(proyek["apa"])
	else:
		untung = "upgrade"
		mutu[proyek["apa"]] = mutu_dekor(proyek["apa"]) + 1
	tambah_xp(float(_eko["level"][untung]))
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
		if j["id"] in urutan_pegawai() and bintang(j["id"]) == 0:
			h.append("Belum ada %s." % nama_jabatan(j))
	for d: Dictionary in dekor_tersedia():
		h.append(d["kurang"])
	return h

# ---------- Bus ----------

func info_bus(id: String) -> Dictionary:
	for b: Dictionary in _halte["bus"]:
		if b["id"] == id:
			return b
	return {}

## Unit diidentifikasi dengan indeks armada. Indeks kerusakan disesuaikan setiap penjualan.
func arah_bus() -> Array[int]:
	var pinggir := [2, -2].filter(func(s: int) -> bool: return int(tempat["utara" if s > 0 else "selatan"]["level"]) > 0)
	var mogok := rusak.filter(func(r: Dictionary) -> bool: return r["jenis"] == "bus").map(func(r: Dictionary) -> int: return int(r.get("unit", -1)))
	var ke := [0, 0]
	var h: Array[int] = []
	for i in armada.size():
		var besar := int(utama_bus(armada[i]))
		var pilihan: Array = [1, -1] if besar else pinggir
		h.append(0 if i in mogok else pilihan[ke[besar] % pilihan.size()])
		ke[besar] += 1
	return h

## Baris antrean milik halte ini.
func baris() -> Array:
	return {"utara": [2], "selatan": [-2]}.get(aktif, [1, -1])

func kapasitas() -> float:
	var arah := arah_bus()
	var n := 0.0
	for i in armada.size():
		if arah[i] in baris():
			n += float(info_bus(armada[i])["kapasitas"])
	return n * pengali_tamu

## Tahap halte utama yang paling jauh; menentukan bus besar yang boleh dibeli.
func tahap_bus() -> int:
	return maxi(1, maxi(int(tempat["utama1"]["level"]), int(tempat["utama2"]["level"])))

## Tempat kosong satu bus tiap singgah.
func muat(id: String) -> int:
	return maxi(1, roundi(float(info_bus(id).get("kapasitas", 0)) * float(_halte["jam_per_putaran"]) * pengali_tamu))

func beli_bus(id: String) -> bool:
	var b := info_bus(id)
	if b.is_empty() or tahap_bus() < int(b["tingkat"]) or kas < int(b["biaya"]) or armada.size() >= int(_halte["armada"]["maksimal"]):
		return false
	bayar(int(b["biaya"]))
	armada.append(id)
	return true

func harga_jual(id: String) -> int:
	return int(float(info_bus(id)["biaya"]) * float(_halte["armada"]["harga_jual"]))

func utama_bus(id: String) -> bool:
	return int(info_bus(id)["tingkat"]) > 1

func _unit_jual(id: String) -> int:
	for r: Dictionary in rusak:
		if r["jenis"] == "bus" and r["apa"] == id:
			return int(r["unit"])
	return armada.find(id)

func boleh_jual(id: String) -> bool:
	var i := _unit_jual(id)
	if i < 0 or armada.size() <= 1:
		return false
	var arah := arah_bus()
	return arah[i] == 0 or armada.size() - arah.count(0) > 1

func jual_bus(id: String) -> bool:
	if not boleh_jual(id):
		return false
	var i := _unit_jual(id)
	armada.remove_at(i)
	rusak = rusak.filter(func(r: Dictionary) -> bool: return not (r["jenis"] == "bus" and int(r["unit"]) == i))
	for r: Dictionary in rusak:
		if r["jenis"] == "bus" and int(r["unit"]) > i:
			r["unit"] = int(r["unit"]) - 1
	kas += harga_jual(id)
	return true

# ---------- Pegawai ----------

func bintang(jabatan: String) -> int:
	var n := 0
	for p: Dictionary in pegawai_bertahan():
		n += int(p["bintang"]) if p["jabatan"] == jabatan else 0
	return n

## Dihitung dari data, jadi gaji yang diubah di Game CP langsung berlaku untuk pegawai lama juga.
func gaji(p: Dictionary) -> int:
	return int(DataGame.nilai("halte", "pegawai/jabatan/%s/gaji" % p["jabatan"])) + int(p["bintang"]) * int(_halte["pegawai"]["gaji_per_bintang"])

func gaji_harian() -> int:
	return pegawai.reduce(func(a: int, p: Dictionary) -> int: return a + gaji(p), 0)

## Pelamar hari ini. Sama sepanjang hari, ganti besok.
func pelamar(j: Dictionary) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d %s %s" % [hari, j["id"], aktif])
	var nama: Array = j["calon"].duplicate()
	var h := []
	for i in int(_halte["pegawai"]["calon_per_hari"]):
		var n: String = nama.pop_at(r.randi() % nama.size())
		var b := absi(hash("%s %d %s" % [n, hari, j["id"]])) % 5 + 1
		if not pegawai.any(func(p: Dictionary) -> bool: return p["jabatan"] == j["id"] and p["nama"] == n):
			h.append({"jabatan": j["id"], "nama": n, "bintang": b})
	return h

## Setelah gate terpasang loketnya hilang, jadi petugasnya menjaga gate.
func nama_jabatan(j: Dictionary) -> String:
	if not utama(aktif) and j["id"] == "loket":
		return "Petugas Halte"
	return "Penjaga Gate" if j["id"] == "loket" and "gate" in dekor else str(j["nama"])

func jumlah_pegawai(jabatan: String) -> int:
	return pegawai.filter(func(p: Dictionary) -> bool: return p["jabatan"] == jabatan).size()

## Tempat ke-n di "urutan" pegawai terbuka kalau halte sudah tingkat n dan semua fasilitas tingkat sebelumnya terpasang.
## Mengembalikan apa yang masih kurang; kosong = sudah terbuka. Tempat pertama, penjual tiket, terbuka dari awal.
func syarat_pegawai(n: int) -> Array[String]:
	var kurang: Array[String] = []
	var perlu := mini(n, jenis()["tingkat"].size())
	if level_halte < perlu:
		kurang.append(jenis()["tingkat"][perlu - 1]["nama"])
	for d: Dictionary in jenis()["dekor"]:
		if int(d["tingkat"]) < n and not d["id"] in dekor:
			kurang.append(d["nama"])
	return kurang

func urutan_pegawai() -> Array:
	return jenis().get("urutan", _halte["pegawai"]["urutan"])

func batas_pegawai(jabatan: String) -> int:
	var u := urutan_pegawai()
	return range(u.size()).filter(func(i: int) -> bool: return u[i] == jabatan and syarat_pegawai(i + 1).is_empty()).size()

func rekrut(calon: Dictionary) -> bool:
	if jumlah_pegawai(calon["jabatan"]) >= batas_pegawai(calon["jabatan"]) or kas < gaji(calon):
		return false
	pegawai.append(calon)
	return true

## Yang dipecat dibayar gajinya hari itu.
func pecat(p: Dictionary) -> void:
	if p in pegawai:
		pegawai.erase(p)
		bayar(gaji(p))

# ---------- Biaya harian dan kerusakan ----------

## Biaya halte aktif per hari.
func biaya_halte() -> Dictionary:
	var b: Dictionary = _eko["biaya"]
	var jenis_ini := "utama" if utama(aktif) else "pinggir"
	var listrik := float(b["listrik_" + jenis_ini])
	for id: String in dekor:
		listrik += float(b["listrik_fasilitas"].get(id, 0)) * mutu_dekor(id)
	var daring := maxi(mutu_dekor("wifi"), int(["tv", "cctv", "gate"].any(func(id: String) -> bool: return id in dekor)))
	return {"Listrik": int(listrik), "Kebersihan": int(b["kebersihan_" + jenis_ini]) * level_halte, "Internet": int(b["internet"]) * daring, "Gaji pegawai": gaji_harian()}

## Biaya semua bus per hari. Yang rusak tidak jalan, jadi tidak minum bahan bakar.
func biaya_armada() -> Dictionary:
	var arah := arah_bus()
	var h := {"Bahan bakar bus": 0, "Gaji supir": 0}
	for i in armada.size():
		h["Bahan bakar bus"] += int(info_bus(armada[i])["bbm"]) if arah[i] != 0 else 0
		h["Gaji supir"] += int(info_bus(armada[i])["supir"])
	return h

func biaya_semua() -> Dictionary:
	var h := {}
	for d: Dictionary in tiap(biaya_halte) + [biaya_armada()]:
		for n: String in d:
			h[n] = h.get(n, 0) + d[n]
	return h

func perawatan_halte() -> int:
	return int(_eko["biaya"]["perawatan"]) * (level_halte + dekor.reduce(func(n: int, id: String) -> int: return n + mutu_dekor(id), 0))

func servis_armada() -> int:
	return armada.reduce(func(n: int, id: String) -> int: return n + int(info_bus(id)["servis"]), 0)

## Perawatan dibayar sekali sebulan game.
func hari_perawatan() -> int:
	var b := int(_eko["biaya"]["hari_per_bulan"])
	return ceili(float(hari) / b) * b

func _jadwalkan_rusak(r: RandomNumberGenerator) -> void:
	var j: Dictionary = _eko["kerusakan"]
	rusak_nanti = sekarang() + r.randf_range(j["jeda_min"], maxf(j["jeda_maks"], j["jeda_min"])) * 60.0

## Mengembalikan kerusakan yang baru saja terjadi, atau kosong.
func cek_rusak(r: RandomNumberGenerator) -> Dictionary:
	if not sudah_mulai:
		return {}
	if rusak_nanti < 0:
		_jadwalkan_rusak(r)
	var d: Dictionary = _eko["kerusakan"]
	if sekarang() < rusak_nanti or rusak.size() >= int(d["paling_banyak"]):
		return {}
	_jadwalkan_rusak(r)
	return bikin_rusak(["bus", "fasilitas", "halte"][r.randi() % 3], r)

func bikin_rusak(apa: String, r: RandomNumberGenerator) -> Dictionary:
	var d: Dictionary = _eko["kerusakan"]
	var semula := aktif
	di(buka()[r.randi() % buka().size()])
	var x := {"jenis": apa, "di": aktif, "apa": apa, "sampai": 0.0}
	var calon := dekor.filter(hidup)
	if apa == "bus":
		var arah := arah_bus()
		var jalan := range(armada.size()).filter(func(i: int) -> bool: return arah[i] != 0)
		if jalan.size() <= 1:  # satu bus selalu jalan
			di(semula)
			return {}
		x["unit"] = jalan[r.randi() % jalan.size()]
		x["apa"] = armada[x["unit"]]
		x["di"] = ""
	elif apa == "fasilitas" and calon.is_empty():
		x["jenis"] = "halte"
	if x["jenis"] == "fasilitas":
		x["apa"] = calon[r.randi() % calon.size()]
		var f := info_dekor(x["apa"])
		x.merge({"judul": "%s rusak" % f["nama"], "biaya": int(float(f["biaya"]) * _kuat(x["apa"]) * float(d["fasilitas_biaya"])), "jam": float(d["fasilitas_jam"])})
	else:
		var m: Dictionary = d[x["jenis"]][r.randi() % d[x["jenis"]].size()]
		x.merge({"judul": "%s: %s" % [DataGame.teks(info_bus(x["apa"])["nama"]), str(m["judul"]).to_lower()] if apa == "bus" else str(m["judul"]), "biaya": int(m["biaya"]), "jam": float(m["jam"])})
	di(semula)
	rusak.append(x)
	return x

## Panggil montir: bayar sekarang, beres setelah beberapa jam.
func perbaiki(x: Dictionary) -> bool:
	if not x in rusak or float(x["sampai"]) > 0 or kas < int(x["biaya"]):
		return false
	bayar(int(x["biaya"]))
	x["sampai"] = sekarang() + float(x["jam"]) * 60.0
	return true

## Judul kerusakan yang baru selesai diperbaiki.
func cek_perbaikan() -> Array:
	var beres := rusak.filter(func(x: Dictionary) -> bool: return float(x["sampai"]) > 0 and sekarang() >= float(x["sampai"]))
	rusak = rusak.filter(func(x: Dictionary) -> bool: return not x in beres)
	return beres.map(func(x: Dictionary) -> String: return x["judul"])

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

## Level HP 1 sampai 4, sesuai urutan di Toko HP. Dari awal sudah punya yang paling sederhana.
func level_hp() -> int:
	var semua: Array = DataGame.ambil("toko")["hp"]["barang"]
	return range(semua.size()).filter(func(i: int) -> bool: return semua[i]["id"] in barang).max() + 1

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
	if boleh_tidur() or sudah_rebahan:
		return
	sudah_rebahan = true
	_lewati(minf(menit + 120, 21 * 60))
	pakai_energi(-40)

var selesai_malam := []  ## bangunan yang jadi selama waktu dilompati

func _lewati(sampai: float) -> void:
	while menit < sampai:
		jalankan(minf(10, sampai - menit))
		selesai_malam.append_array(cek_semua_proyek())
		cek_perbaikan()

## Halte jalan sampai tutup, gaji dibayar, lalu pagi berikutnya. Yang nunggak sewa tidur di tenda dan bangun masih capek.
func boleh_tidur() -> bool:
	return menit >= 21 * 60

func tidur() -> Dictionary:
	if not boleh_tidur():
		return {}
	_lewati(_tutup())
	if not preman.is_empty():  # halte tutup, dia ikut pulang; jadwal berikutnya diundi besok
		preman = {}
		preman_nanti = -1
	kacau = 0
	var belanja := keluar_hari
	var biaya := biaya_semua()
	if hari == hari_perawatan():
		biaya["Perawatan bulanan halte"] = tiap(perawatan_halte).reduce(func(a: int, b: int) -> int: return a + b, 0)
		biaya["Servis bulanan bus"] = servis_armada()
	for n: String in biaya:
		bayar(biaya[n])
	var laporan := {"hari": hari, "penumpang": int(penumpang_hari), "masuk": int(masuk_hari), "biaya": biaya, "keluar": belanja, "kas": kas, "puas": roundi(puas_rata())}
	riwayat.append(laporan)
	riwayat = riwayat.slice(-7)
	energi = 60.0 if hari + 1 > sewa_sampai else 100.0
	penumpang_hari = 0
	for id: String in URUTAN:
		tempat[id].merge({"menunggu": 5.0 if id in buka() else 0.0, "orang": 0.0, "masuk": 0.0, "pengali": 1}, true)
	masuk_hari = 0
	keluar_hari = 0
	hari += 1
	sudah_rebahan = false
	menit = float(_eko["waktu"]["jam_buka"]) * 60.0
	return laporan

# ---------- Simpanan ----------

func ke_kamus() -> Dictionary:
	var insiden := {}
	if not masalah.is_empty():
		var titik: Vector2 = masalah["titik"]
		insiden = {"judul": masalah["judul"], "di": masalah["di"], "batas": masalah["batas"], "titik": [titik.x, titik.y]}
	return {"masalah": insiden, "masalah_nanti": masalah_nanti, "hari": hari, "level": level, "xp": xp, "sosial": sosial, "tempat": tempat.duplicate(true), "menit": menit, "kas": kas, "energi": energi, "sudah_mulai": sudah_mulai, "pernah_ngopi": pernah_ngopi, "sudah_rebahan": sudah_rebahan, "posisi": [posisi.x, posisi.y], "tokoh": tokoh.duplicate(), "armada": armada.duplicate(), "sewa_sampai": sewa_sampai, "penumpang_hari": penumpang_hari, "total_penumpang": total_penumpang, "riwayat": riwayat.duplicate(true), "rusak": rusak.duplicate(true), "rusak_nanti": rusak_nanti, "suara": suara, "preman": preman.duplicate(), "preman_nanti": preman_nanti, "kacau": kacau, "masuk_hari": masuk_hari, "keluar_hari": keluar_hari, "barang": barang.duplicate(), "igram": igram.ke_kamus(), "chat": chat.duplicate(true), "chat_baru": chat_baru.duplicate(), "misi": misi, "kunjungan": kunjungan.duplicate()}

static func _mutu_sah(m: Variant) -> Dictionary:
	var h := {}
	if m is Dictionary:
		for id: String in m:
			h[id] = clampi(int(m[id]), 1, MUTU_MAKS)
	return h

## Mengisi halte aktif dari simpanan; yang aneh dibuang.
func _isi_tempat(d: Dictionary) -> void:
	level_halte = clampi(int(d.get("level", 0)), 1 if aktif == "utara" else 0, jenis()["tingkat"].size())
	dekor = (d.get("dekor", []) as Array).filter(func(x: Variant) -> bool: return x is String and not info_dekor(x).is_empty())
	mutu = _mutu_sah(d.get("mutu"))
	pegawai = d.get("pegawai", [])
	var pr: Variant = d.get("proyek", {})
	proyek = pr if pr is Dictionary and pr.has_all(["apa", "mulai", "selesai"]) and not pekerjaan(str(pr["apa"])).is_empty() else {}
	kepuasan = clampf(float(d.get("kepuasan", 25)), 0, 100)
	kebersihan = clampf(float(d.get("kebersihan", 80)), 0, 100)
	menunggu = maxf(float(d.get("menunggu", 5)), 0)
	_t["orang"] = float(d.get("orang", 0))
	if bool(d.get("pernah_terlayani", _t["orang"] > 0)):
		_t["pernah_terlayani"] = true
	_t["masuk"] = float(d.get("masuk", 0))

## Simpanan sebelum haltenya saling terhubung: satu halte yang sedang dikelola, dan halte pertama yang dulu diserahkan ke asisten.
## Level tetap; upgrade Lv 1-3 yang dulu jadi Lv 1, 4, 7 supaya bentuknya sama.
func _dari_lama(d: Dictionary) -> void:
	var naik_lv := func(m: Dictionary) -> Dictionary:
		for id: String in m:
			m[id] = int(m[id]) * 3 - 2
		return m
	var kedua := int(d.get("halte_ke", 1)) == 2
	var tahap := int(d.get("level_halte", 1))
	level = tahap + (d.get("dekor", []) as Array).size() + int(d.get("naik_total", 0)) + (22 if kedua else 0)
	if tahap >= 2 or kedua:  # bus kecil dulu sudah berhenti di dua sisi jalan
		tempat["utara"]["level"] = 3
		tempat["selatan"]["level"] = 3
	if kedua:
		di("utama1")
		_isi_tempat({"level": 7, "dekor": _halte["dekor"].map(func(x: Dictionary) -> String: return x["id"]), "mutu": naik_lv.call(_mutu_sah(d.get("mutu_lama"))), "kepuasan": 70})
	di("utama2" if kedua else "utama1" if tahap >= 2 else "utara")
	_isi_tempat(d.merged({"level": tahap if tahap >= 2 or not kedua else 0, "mutu": naik_lv.call(_mutu_sah(d.get("mutu")))}, true))
	if utama(aktif) and level_halte >= 5 and not d.has("gate_terpisah") and not "gate" in dekor:  # dulu gate satu paket dengan loket
		dekor.append("gate")
	di("utara")

## Kunci yang tidak ada di simpanan lama memakai nilai awal.
static func dari_kamus(d: Dictionary) -> Keadaan:
	var k := Keadaan.new()
	k.hari = int(d.get("hari", k.hari))
	k.masalah_nanti = float(d.get("masalah_nanti", -1))
	var lama: Dictionary = d.get("masalah", {})
	if lama.has_all(["judul", "titik", "di", "batas"]) and k.tempat.has(lama["di"]) and lama["titik"] is Array and lama["titik"].size() == 2:
		for m: Dictionary in k._halte["masalah"]["daftar"]:
			if m["judul"] == lama["judul"]:
				k.masalah = m.duplicate()
				k.masalah.merge({"di": lama["di"], "titik": Vector2(lama["titik"][0], lama["titik"][1]), "batas": float(lama["batas"])})
	k.menit = float(d.get("menit", k.menit))
	k.kas = int(d.get("kas", k.kas))
	k.energi = clampf(float(d.get("energi", 100.0)), 0.0, 100.0)
	k.pernah_ngopi = bool(d.get("pernah_ngopi", false))
	k.sudah_rebahan = bool(d.get("sudah_rebahan", false))
	var p: Array = d.get("posisi", [k.posisi.x, k.posisi.y])
	k.posisi = Vector2(p[0], p[1])
	k.tokoh = Tokoh.rapikan(d["tokoh"] if d.get("tokoh") is Dictionary else {})
	k.sewa_sampai = int(d.get("sewa_sampai", k.hari + 6))
	k.barang = ["hp_awal"] + (d.get("barang", []) as Array).filter(func(x: Variant) -> bool: return x is String and x != "hp_awal")
	k.igram = Igram.dari_kamus(d.get("igram", {}))
	if d.has("nilai"):  # simpanan dari cerita tukang: kas dan tokoh dipakai, haltenya mulai dari konter
		return k
	k.sudah_mulai = bool(d.get("sudah_mulai", false))
	k.sosial = clampf(float(d.get("sosial", k.sosial)), 0, 100)
	k.suara = clampf(float(d.get("suara", 1.0)), 0, 1)
	k.total_penumpang = float(d.get("total_penumpang", 0))
	k.riwayat = (d.get("riwayat", []) as Array).filter(func(x: Variant) -> bool: return x is Dictionary and x.has_all(["hari", "penumpang", "masuk", "biaya", "keluar", "puas"]) and x["biaya"] is Dictionary)
	if d.get("tempat") is Dictionary:
		k.level = maxi(int(d.get("level", 1)), 1)
		k.xp = clampf(float(d.get("xp", 0)), 0, 99.9)
		for id: String in URUTAN:
			k.di(id)
			if d["tempat"].get(id) is Dictionary:
				k._isi_tempat(d["tempat"][id])
		k.di("utara")
	else:
		k._dari_lama(d)
	if d.has("chat"):
		k.chat = (d["chat"] as Array).filter(func(x: Variant) -> bool: return x is Dictionary and x.has_all(["dengan", "siapa", "teks", "waktu"]))
		k.chat_baru = d.get("chat_baru", {})
		k.misi = str(d.get("misi", ""))
		k.kunjungan = d.get("kunjungan", [])
	else:  # simpanan sebelum ada chat: papan nama dulu satu paket dengan cat, dan yang sudah jadi tidak dikunjungi lagi
		for id: String in ["utama1", "utama2"]:
			if int(k.tempat[id]["level"]) >= 7 and not "neon" in k.tempat[id]["dekor"]:
				k.tempat[id]["dekor"].append("neon")
				k.tempat[id]["mutu"]["neon"] = 5
		k.lewati_kunjungan()
	var bus := (d.get("armada", []) as Array).filter(func(x: Variant) -> bool: return x is String and not k.info_bus(x).is_empty())
	if not bus.is_empty():
		k.armada = bus
	for x: Variant in d.get("rusak", []):
		if x is Dictionary and x.has_all(["jenis", "di", "apa", "judul", "biaya", "jam", "sampai"]) and (x["apa"] in k.armada if x["jenis"] == "bus" else k.tempat.has(x["di"])):
			if x["jenis"] == "bus":
				var arah := k.arah_bus()
				if arah.count(0) >= k.armada.size() - 1:
					continue
				var unit: int = int(x.get("unit", -1))
				if unit < 0 or unit >= arah.size() or arah[unit] == 0 or k.armada[unit] != x["apa"]:
					unit = -1
					for i in k.armada.size():
						if k.armada[i] == x["apa"] and arah[i] != 0:
							unit = i
							break
				if unit < 0:
					continue
				x = x.duplicate()
				x["unit"] = unit
			k.rusak.append(x)
	k.rusak_nanti = float(d.get("rusak_nanti", -1))
	k.penumpang_hari = float(d.get("penumpang_hari", 0))
	var pm: Variant = d.get("preman", {})
	k.preman = pm if pm is Dictionary and pm.has_all(["minta", "mulai", "ditolak"]) else {}
	k.preman_nanti = float(d.get("preman_nanti", -1))
	k.kacau = clampf(float(d.get("kacau", 0)), 0, 1)
	k.masuk_hari = float(d.get("masuk_hari", 0))
	k.keluar_hari = int(d.get("keluar_hari", 0))
	return k
