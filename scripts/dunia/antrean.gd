class_name Antrean
extends Node3D
## Penumpang di satu halte: datang, antre di pintu tiap arah, naik bus, turun, dan berkomentar.
## Orangnya dipakai berulang: yang sudah naik disembunyikan, lalu datang lagi sebagai penumpang baru atau yang turun.

const PINTU_X := Lalin.HALTE_X / Lahan.METER
const PAS := 0.78  ## jarak antarorang dalam antrean
const PER_SISI := 10  ## antrean lebih panjang dari ini menabrak tong sampah dan loket
const MASUK := Vector2(41.0, 19.4)
const LAJU := 1.5
const JARAK := Vector2(0.6, 1.05)  ## jarak ke orang yang berjalan di depan: berhenti, dan mulai melambat
const SABAR := 3.0
const LAJU_JALAN := 1.9  ## di trotoar dan zebra cross
## Tempat penumpang muncul dan menghilang: gang kontrakan, gerbang showroom, dan ujung kedua trotoar.
const JAUH: Array[Vector2] = [Vector2(80, 8.9), Vector2(80, 32.2)]
const TROTOAR := {1: 8.9, -1: 32.2}
const TURUN_OJEK := Vector2(55.6, 30.7)
const DENGAR := 14.0  ## ucapan hanya dibuat sedekat ini dari pemain

class Penumpang:
	var gambar: Orang
	var keadaan := "luar"  ## luar, antre, naik, pulang
	var sisi := 1  ## kunci di `baris`
	var jalur: Array[Vector2] = []  ## titik x, z yang masih harus dilewati
	var tunggu := 0.0  ## detik antre
	var marah := false
	var muka: Sprite3D  ## wajah kecil di atas kepala: senang, biasa, atau marah
	var suasana := ""
	var ditenangkan := false  ## ada pramusapa yang sedang lari ke sini
	var dilayani := false  ## sudah didatangi pramusapa sejak ia antre
	var hadap := 0.0  ## sisa detik menghadap pemain
	var beli := 0.0  ## sisa detik di depan mesin kartu
	var ucapan: Ucapan
	var model := ""
	var nama := ""
	var rute: Array[Vector2] = []  ## jalur lengkap dari tempat muncul, untuk berbalik di tengah jalan
	var arah := Vector2.ZERO  ## arah melangkah; nol = berdiri di tempat
	var geser := 0.0  ## jalur sampingnya sendiri, supaya tidak semua lewat garis yang sama
	var terhalang := 0.0  ## detik menunggu orang di depannya
	var tahan := false  ## di tepi zebra cross, menunggu giliran
	var gaya := 0  ## saat hujan: 0 lari kehujanan, 1 payung, 2 jas hujan
	var diajak := false  ## sudah diajak ngobrol manager
	var tujuan := ""  ## jawabannya sama selama ia masih orang yang sama

var orang: Array[Penumpang] = []
## Kunci: 1 = ke timur, -1 = ke barat, dari peron. 2 dan -2 = arah yang sama untuk angkot dan bus kecil, dari trotoar kiri.
## Tiap halte hanya punya barisnya sendiri. Halte Utama 2 diputar, jadi 1 di sana ke barat.
var baris := {}
var id := "utama1"
## Kepuasan yang berubah sejak terakhir diambil Dunia.
var puas := 0.0
var _data: Dictionary = DataGame.ambil("antrean")
var _bus := {}  ## tiap baris: kunjungan yang sedang berjalan: sisa muat dan jeda naik
var keadaan: Keadaan
var lalin: Lalin
var _jeda_datang := 0.0
var _acak := RandomNumberGenerator.new()
var _bicara := 2.0
var tamu: Array = []  ## nama Tamu Istimewa yang sedang di halte; selama ada, semua penumpang senang dan membicarakannya
var _terakhir: Array = []
var macet := false
var banjir := false
var _hujan := 0.0
var _pemain := Vector3.ZERO
static var _zebra := 0.0  ## detik; di atas 0 = giliran penumpang menyeberang, supaya jalan tidak tertahan terus
static var _punya_ojek: Antrean  ## satu ojek saja di jalan, bergiliran antarhalte
var porsi := 1.0  ## bagian halte ini dari hitungan giliran zebra, supaya beberapa halte tidak menghitungnya dobel
var _ojek: Armada
var _bonceng: Orang
var _diantar: Penumpang
var _laju_ojek := 0.0
var _jeda_ojek := 0.0

func _init(tempat := "utama1") -> void:
	id = tempat
	for s: int in {"utara": [2], "selatan": [-2]}.get(id, [1, -1]):
		baris[s] = []
		_bus[s] = {}

## `jumlah` = orang yang disiapkan untuk ditampilkan; yang benar-benar terlihat mengikuti Keadaan.menunggu.
func atur_jumlah(jumlah: int, dasar: int, awal := 5) -> void:
	while orang.size() > jumlah:
		var p := orang[-1]
		for q in orang:
			if q.keadaan == "luar":
				p = q
				break
		for b: Array in baris.values():
			b.erase(p)
		orang.erase(p)
		p.gambar.queue_free()
	while orang.size() < jumlah:
		var p := Penumpang.new()
		for n in 5:  # sebisanya tidak ada yang kembar
			p.model = Orang.sembarang(_acak, orang.size() >= dasar)
			if not orang.any(func(q: Penumpang) -> bool: return q.model == p.model):
				break
		p.geser = _acak.randf_range(-0.28, 0.28)
		p.gambar = Orang.new(p.model, ["diam", "tunggu", "ngobrol"][orang.size() % 3])
		add_child(p.gambar)
		p.muka = Sprite3D.new()
		p.muka.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		p.muka.pixel_size = 0.0018
		p.muka.visibility_range_begin = 2.2  # sedekat ini wajahnya sudah kelihatan sendiri
		p.muka.position.y = 1.98
		p.muka.visibility_range_end = DENGAR + 6
		p.gambar.add_child(p.muka)
		orang.append(p)
		if jumlah_antre() >= awal:
			_keluar(p)
			continue
		_antre(p)
		# Yang pertama sudah berdiri di tempatnya, supaya halte tidak kosong saat game dibuka.
		p.jalur.clear()
		if p == _diantar:
			_diantar = null
		p.gambar.visible = true
		var t := _tempat(p)
		p.gambar.position = titik(t)
		p.tunggu = _acak.randf_range(0, 14)

## Menuju `jumlah` satu orang tiap kali, supaya layar tidak tersendat. Yang sedang terlihat tidak dihapus.
func sesuaikan(jumlah: int, dasar: int) -> void:
	if orang.size() < jumlah:
		atur_jumlah(orang.size() + 1, dasar, 0)
	elif orang.size() > jumlah and orang.any(func(p: Penumpang) -> bool: return p.keadaan == "luar"):
		atur_jumlah(orang.size() - 1, dasar)

func jumlah_antre() -> int:
	return baris.values().reduce(func(n: int, b: Array) -> int: return n + b.size(), 0)

static func titik(t: Vector2) -> Vector3:
	return Vector3(t.x, Lahan.tinggi(Lahan.ke_halte(t * Lahan.METER)) + 0.02, t.y)

## Tempat orang terdepan berdiri.
static func pintu(sisi: int) -> Vector2:
	if absi(sisi) == 2:
		return Vector2(Lalin.henti_bawah(sisi) / Lahan.METER, 10.75 if sisi > 0 else 30.65)
	return Vector2(PINTU_X, Halte.Z0 + 0.9 if sisi > 0 else Halte.Z1 - 0.9)

## Arah z dari tempat antre ke bus: bus kecil di trotoar ada di sisi sebaliknya dari bus di peron.
static func ke_bus(sisi: int) -> int:
	return signi(sisi) if absi(sisi) == 2 else -sisi

static func kunci(model: String, arah: int) -> int:
	return arah * 2 if Lalin.di_bawah(model) else arah

## Antrean memanjang ke barat hanya untuk peron arah timur; yang lain ke timur.
static func _ekor(sisi: int) -> int:
	return -1 if sisi == 1 else 1

## Baris yang memang didatangi bus milik halte.
func _dilayani() -> Array:
	if keadaan == null:
		return baris.keys()
	var arah := keadaan.arah_bus()
	var h := baris.keys().filter(func(s: int) -> bool: return s in arah)
	return h if not h.is_empty() else baris.keys()  # tanpa bus pun yang telanjur datang tetap antre

## Baris yang tidak lagi didatangi bus (bus dijual, atau halte baru naik peron) bubar ke baris lain.
func _pindahkan() -> void:
	var ada := _dilayani()
	for s: int in baris:
		if not s in ada:
			var bubar: Array = baris[s]
			baris[s] = []
			for p: Penumpang in bubar:
				_antre(p)

func _tempat(p: Penumpang) -> Vector2:
	var i := (baris[p.sisi] as Array).find(p)
	var bawah := absi(p.sisi) == 2
	if i < PER_SISI:
		return pintu(p.sisi) + Vector2(_ekor(p.sisi) * i * PAS, 0)
	i -= PER_SISI  # sisanya berdiri di tengah peron, atau di belakang baris pertama
	if bawah:
		return pintu(p.sisi) + Vector2((i % 8 + 0.5) * PAS, -ke_bus(p.sisi) * (0.8 + 0.6 * (i / 8 + 1)))
	# dua baris berselang-seling; yang ke-13 dan seterusnya mengisi sela di antara keduanya
	return Vector2(PINTU_X - p.sisi * (1.0 + (i % 12) * 0.65 + (i / 12) * 0.3), Halte.ZT + p.sisi * (-0.5 - 0.4 * ((i + i / 12) % 2)))

## Jalan dari ramp ke dalam: lewat salah satu lorong masuk gate yang terbuka.
static func jalan_masuk(sisi: int, lorong := 0) -> Array[Vector2]:
	var z: float = Halte.LORONG[lorong]
	var j: Array[Vector2] = [Vector2(32.6, 19.6)]
	j.append_array([Vector2(29.8, z), Vector2(27.6, z)] if Lahan.tingkat >= 5 else [Vector2(29.2, 20.5)])
	if sisi < 0:
		j.append(Vector2(27.0, 21.3))
	return j

## Jalan dari peron ke zebra cross: lorong keluar, tangga turun, lalu pelataran. Tidak bertemu yang naik lewat ramp.
static func jalan_keluar(sisi: int) -> Array[Vector2]:
	var j: Array[Vector2] = []
	if sisi > 0:
		j.append(Vector2(26.6, 20.2))
	if Lahan.gate > 0:
		j.append_array([Vector2(27.6, Halte.LORONG[2]), Vector2(29.8, Halte.LORONG[2]), Vector2(30.6, 21.2)])
	else:
		j.append_array([Vector2(27.4, 20.95), Vector2(30.6, 20.95)])
	j.append_array([Vector2(32.9, Halte.ZK), Vector2(35.4, Halte.ZK), Vector2(41.6, 21.35), Vector2(45, 22.1)])
	return j

static func _gang() -> float:
	return 45.75 if Lahan.kedua else 39.25

## Ujung trotoar dipakai hanya kalau jauh dari pemain, supaya tidak ada yang muncul di depan mata.
func _asal(sisi: int) -> Vector2:
	var a: Array[Vector2] = [Vector2(_gang(), 4.4), Vector2(24, 34.5)]
	a.append_array(JAUH.filter(func(t: Vector2) -> bool: return t.distance_to(Vector2(_pemain.x, _pemain.z)) > 34))
	if absi(sisi) == 2:  # ke bus kecil: langsung dari trotoar yang sama
		a = a.filter(func(t: Vector2) -> bool: return (t.y < 20) == (sisi > 0))
	return a[_acak.randi() % a.size()]

## Seluruh jalan kaki dari `mulai`: trotoar, zebra cross, ramp, sampai lewat gate; atau sampai trotoar tempat bus kecil berhenti.
func _rute(sisi: int, mulai: Vector2) -> Array[Vector2]:
	var r: Array[Vector2] = [mulai]
	var tepi := 1 if mulai.y < 20 else -1
	if not mulai in JAUH and mulai != TURUN_OJEK:
		r.append(Vector2(mulai.x, TROTOAR[tepi]))
	if absi(sisi) == 1 or signi(sisi) != tepi:
		var x := _acak.randf_range(50.95, 51.5)
		r.append(Vector2(x, r[-1].y))
		r.append(Vector2(x, MASUK.y if absi(sisi) == 1 else TROTOAR[signi(sisi)]))
	if absi(sisi) == 1:
		r.append(MASUK)
		r.append_array(jalan_masuk(sisi, _acak.randi() % (2 if Lahan.gate > 1 else 1)))
	return r

## Di aspal zebra cross. Zebra-nya simetris, jadi sama untuk kedua halte.
static func _di_zebra(t: Vector2) -> bool:
	t *= Lahan.METER
	return Lahan.ZEBRA.has_point(t) and (t.y < 745 or t.y > 905)

## Titik peta yang harus ditunggu kendaraan: yang sedang menyeberang, dan yang sudah dapat giliran di tepi jalan.
func menyeberang() -> Array[Vector2]:
	var h: Array[Vector2] = []
	for p in orang:
		if p.keadaan == "luar" or p == _diantar:
			continue
		var t := Vector2(p.gambar.position.x, p.gambar.position.z)
		if p.tahan and _zebra > 0:
			t = t.move_toward(p.jalur[0], 1.0)
		if _di_zebra(t):
			h.append(Lahan.ke_halte(t * Lahan.METER))
	return h

## Di bawah atap halte, kanopi ramp, atau kanopi trotoar.
func _teduh(t: Vector2) -> bool:
	if t.y > Halte.Z0 and t.y < Halte.Z1:
		return Lahan.tingkat >= 3 and t.x < 53.3
	return keadaan and baris.keys().any(func(s: int) -> bool: return absi(s) == 2 and keadaan.level_halte >= 3 and absf(t.x - pintu(s).x - 2.05) < 4.3 and absf(t.y - pintu(s).y) < 1.2)

## Tujuan penumpang mengikuti bus yang lewat di baris ini.
func _tujuan(sisi: int) -> Array:
	var timur := (sisi > 0) != (id == "utama2")
	return _data["obrolan"]["tujuan"][("kecil" if absi(sisi) == 2 else "besar") + ("_timur" if timur else "_barat")]

func _antre(p: Penumpang) -> void:
	var ada := _dilayani()
	ada.shuffle()
	p.sisi = ada.reduce(func(a: int, b: int) -> int: return b if baris[b].size() < baris[a].size() else a)
	if p.keadaan != "antre":  # orang baru, bukan yang pindah baris
		p.nama = _pilih(_data["nama"]["P" if p.model in _data["perempuan"] else "L"])
		p.tujuan = _pilih(_tujuan(p.sisi))
		p.diajak = false
		p.gaya = [0, 1, 1, 1, 2, 2][_acak.randi() % 6]
	p.keadaan = "antre"
	p.tunggu = 0.0
	p.marah = false
	p.dilayani = false
	p.ditenangkan = false
	baris[p.sisi].append(p)
	var naik_ojek := not Lahan.kedua and _ojek == null and (not is_instance_valid(_punya_ojek) or _punya_ojek._ojek == null) and _acak.randf() < float(_data["ojek"])
	p.rute = _rute(p.sisi, TURUN_OJEK if naik_ojek else _asal(p.sisi))
	p.beli = 0.0
	if absi(p.sisi) == 1 and Lahan.tingkat >= 5 and keadaan and "gate" in keadaan.dekor and _acak.randf() < 0.3:
		p.rute.insert(p.rute.find(MASUK) + 2, Halte.KARTU)
		p.beli = 3.0
	_geser(p, p.rute)
	p.jalur = p.rute.slice(1)
	p.gambar.position = titik(p.rute[0])
	p.gambar.visible = not naik_ojek
	if naik_ojek:
		_panggil_ojek(p)

func _panggil_ojek(p: Penumpang) -> void:
	_diantar = p
	_punya_ojek = self
	var o := Armada.ojek(p.model)
	_ojek = o[0]
	_bonceng = o[1]
	_ojek.position = Vector3(90, 0, 29.72)
	_ojek.rotation.y = PI
	_laju_ojek = 6.0
	add_child(_ojek)

## Ojek menepi sebelum zebra cross, menurunkan penumpangnya, lalu pergi.
func _urus_ojek(delta: float, ada_bus: bool) -> void:
	if _ojek == null:
		return
	if _diantar and (not _diantar in orang or _diantar.keadaan != "antre"):
		_diantar = null
		_jeda_ojek = 0.0
	var x := _ojek.position.x
	var sisa := INF
	if _diantar:
		sisa = x - TURUN_OJEK.x
	elif _jeda_ojek > 0:
		_jeda_ojek -= delta
		sisa = 0.0
	elif x > 53.5 and (_zebra > 0 or orang.any(func(q: Penumpang) -> bool: return q.keadaan != "luar" and _di_zebra(Vector2(q.gambar.position.x, q.gambar.position.z)))):
		sisa = maxf(x - 54.0, 0)
	elif x > 43 and ada_bus:
		sisa = x - 43.0
	_laju_ojek = minf(move_toward(_laju_ojek, 6.0, delta * 2.5), sqrt(6.0 * sisa) + 0.15 if sisa > 0.03 else 0.0)
	_ojek.position.x -= _laju_ojek * delta
	_ojek.jalan(_laju_ojek * delta, _laju_ojek, delta)
	if _diantar and sisa <= 0.03:
		_bonceng.visible = false
		_diantar.gambar.visible = true
		_ucap_acak(_diantar, "ojek")
		_diantar = null
		_jeda_ojek = 2.0
	elif x < 8:
		_ojek.queue_free()
		_ojek = null

func _keluar(p: Penumpang) -> void:
	p.keadaan = "luar"
	p.tunggu = 0.0
	p.gambar.visible = false
	if is_instance_valid(p.ucapan):
		p.ucapan.queue_free()

## `bus` = bus yang pintunya sedang terbuka untuk tiap kunci `baris`: [id, sisa detik], atau kosong.
func maju(delta: float, bus: Dictionary, pemain: Vector3, k: Keadaan, hujan: float) -> void:
	keadaan = k
	_hujan = hujan
	_pemain = pemain
	_zebra -= delta * porsi
	if _zebra < -8 and orang.any(func(p: Penumpang) -> bool: return p.tahan):
		_zebra = 6.5
	_urus_ojek(delta, not (bus.get(-2, []) as Array).is_empty())
	_pindahkan()
	_samakan(delta)
	for sisi: int in baris:
		_urus_bus(sisi, bus.get(sisi, []), delta)
	for p in orang:
		p.hadap -= delta
		if p == _diantar:
			continue
		if p.keadaan != "luar":
			var basah := hujan > 0.25 and (p.gaya == 2 or not _teduh(Vector2(p.gambar.position.x, p.gambar.position.z)))
			p.gambar.hujan(p.gaya if basah else 0)
		match p.keadaan:
			"antre":
				if p.jalur.is_empty():
					p.tunggu += delta
				if not tamu.is_empty():
					p.tunggu = minf(p.tunggu, float(_data["senang_detik"]) / 2)
					p.marah = false
				if not p.marah and p.tunggu > float(_data["marah_detik"]):
					p.marah = true
					puas += float(_data["puas_marah"])
				if p.beli > 0 and Vector2(p.gambar.position.x, p.gambar.position.z).distance_to(Halte.KARTU) < 0.05:
					p.beli -= delta
					p.gambar.langkah(0.0, delta)
					p.gambar.rotation.y = lerp_angle(p.gambar.rotation.y, 0.0, minf(delta * 7, 1))
				else:
					var di_jalan := not p.jalur.is_empty()
					_gerak(p, _tempat(p), delta, pemain)
					if di_jalan and p.jalur.is_empty():  # antre menurut siapa yang sampai duluan
						var b: Array = baris[p.sisi]
						b.erase(p)
						b.insert(b.filter(func(q: Penumpang) -> bool: return q.jalur.is_empty()).size(), p)
				_pasang_muka(p)
			"naik", "pulang":
				if _gerak(p, p.jalur[-1], delta, pemain):
					_keluar(p)
	_bicara -= delta
	if _bicara <= 0:
		_bicara = _acak.randf_range(1.8, 3.8)
		_celetuk(pemain, k, hujan)

func _urus_bus(sisi: int, bus: Array, delta: float) -> void:
	if bus.is_empty():
		if not _bus[sisi].is_empty() and _bus[sisi]["muat"] <= 0 and not baris[sisi].is_empty():
			_ucap_acak(baris[sisi][0], "penuh")
		_bus[sisi] = {}
		return
	var b: Dictionary = _bus[sisi]
	if b.is_empty():
		b = {"muat": keadaan.muat(bus[0]), "jeda": 0.9}
		_bus[sisi] = b
		if not baris[sisi].is_empty():
			_ucap_acak(baris[sisi].pick_random(), "datang")
		var turun := 2
		for p in orang:
			if p.keadaan == "luar" and turun > 0:
				turun -= 1
				_turun(p, sisi, turun, bus[0])
	b["jeda"] -= delta
	# Yang mulai melangkah di detik terakhir tidak sempat masuk sebelum bus jalan.
	if b["jeda"] > 0 or b["muat"] <= 0 or float(bus[1]) < 1.4 or baris[sisi].is_empty():
		return
	var p: Penumpang = baris[sisi][0]
	if absf(p.gambar.position.x - pintu(sisi).x) > 1.4 or not p.jalur.is_empty():
		return
	baris[sisi].pop_front()
	# Kalau yang menunggu lebih banyak dari yang sanggup ditampilkan, satu orang di layar mewakili rombongannya.
	var rombongan := mini(b["muat"], maxi(1, roundi(keadaan.menunggu / (orang.filter(func(q: Penumpang) -> bool: return q.keadaan == "antre" and q.jalur.is_empty()).size() + 1))))
	keadaan.naik(rombongan)
	b["muat"] -= rombongan
	p.muka.visible = false
	b["jeda"] = 0.6
	p.keadaan = "naik"
	p.jalur = [pintu(sisi), Vector2(pintu(sisi).x, _dalam_bus(sisi, bus[0]))]
	if p.tunggu < float(_data["kesal_detik"]):
		puas += float(_data["puas_cepat"])
	if _acak.randf() < 0.4:
		_ucap_acak(p, "naik_cepat" if p.tunggu < float(_data["kesal_detik"]) else "naik_lama")

## Tempat orang hilang di dalam bus; angkot atapnya rendah, jadi hanya sampai ambang pintu.
static func _dalam_bus(sisi: int, model: String) -> float:
	return pintu(sisi).y + ke_bus(sisi) * (1.4 if model == "mikro" else 2.1 if absi(sisi) == 2 else 2.7)

## Tinggi pijakan. Lantai bus hanya berlaku tepat di balik pintunya, bukan di trotoar dan zebra cross yang searah.
static func _tinggi(sisi: int, t: Vector2) -> float:
	var masuk := (t.y - pintu(sisi).y) * ke_bus(sisi)
	if masuk > 0.8 and masuk < 3.4 and absf(t.x - pintu(sisi).x) < 1.0:
		return 1.1 if absi(sisi) == 1 else 0.36
	return titik(t).y

func _turun(p: Penumpang, sisi: int, ke: int, model: String) -> void:
	p.sisi = sisi
	p.jalur.clear()
	p.gaya = [0, 1, 1, 1, 2, 2][_acak.randi() % 6]
	var t := Vector2(pintu(sisi).x, _dalam_bus(sisi, model) - ke_bus(sisi) * ke * 0.6)
	p.gambar.position = Vector3(t.x, _tinggi(sisi, t), t.y)
	_pulang(p)
	p.jalur.push_front(pintu(sisi) + Vector2(0.6, -ke_bus(sisi) * 0.8))
	p.gambar.visible = true
	if ke == 0:
		_ucap_acak(p, "turun")

## Jumlah yang antre di layar disamakan dengan Keadaan.menunggu: kurang = ada yang datang dari ramp, lebih = pulang.
func _samakan(delta: float) -> void:
	_jeda_datang -= delta
	var perlu := int(keadaan.menunggu)
	while jumlah_antre() > ceili(keadaan.menunggu):
		var sisi: int = baris.keys().reduce(func(a: int, b: int) -> int: return b if baris[b].size() > baris[a].size() else a)
		var p: Penumpang = baris[sisi].pop_back()
		if p == _diantar or jumlah_antre() > perlu + 4:  # habis tidur: tidak perlu kelihatan bubar
			_keluar(p)
		else:
			_pulang(p)
	if jumlah_antre() >= perlu or _jeda_datang > 0:
		return
	var luar := orang.filter(func(p: Penumpang) -> bool: return p.keadaan == "luar")
	# Dua orang disisakan untuk penumpang yang turun dari bus berikutnya.
	if luar.size() > 2:
		_antre(luar[_acak.randi() % luar.size()])
		_jeda_datang = _acak.randf_range(0.8, 2.2)

func suasana(p: Penumpang) -> String:
	if p.tunggu > float(_data["marah_detik"]):
		return "marah"
	return "senang" if p.tunggu < float(_data["senang_detik"]) else "biasa"

func _pasang_muka(p: Penumpang) -> void:
	var s := suasana(p)
	p.muka.visible = true
	if s != p.suasana:
		p.suasana = s
		p.muka.texture = load("res://aset/gambar/muka_%s.png" % s)

## Banyaknya orang antre tiap suasana, untuk HUD.
func hitung_suasana() -> Dictionary:
	var h := {"senang": 0, "biasa": 0, "marah": 0}
	for p in orang:
		if p.keadaan == "antre":
			h[suasana(p)] += 1
	return h

## Di trotoar dan zebra cross tiap orang punya jalurnya sendiri. Di tangga, gate, dan ramp tetap satu barisan.
func _geser(p: Penumpang, r: Array[Vector2]) -> void:
	for i in r.size():
		if r[i].x > 49.0 or r[i].y < Halte.Z0 - 1 or r[i].y > Halte.Z1 + 1:
			r[i] += Vector2(p.geser if r[i].x > 49.0 and r[i].x < 53.0 else 0.0, p.geser)

## Berjalan keluar lewat ramp dan zebra cross. Yang belum sampai halte berbalik lewat jalan yang sudah ditempuh.
func _pulang(p: Penumpang) -> void:
	p.keadaan = "pulang"
	p.muka.visible = false
	var dari_peron := p.jalur.is_empty() and absi(p.sisi) == 1 and Lahan.tingkat >= 2
	p.jalur = _rute(p.sisi, _asal(p.sisi)) if p.jalur.is_empty() else p.rute.slice(0, p.rute.size() - p.jalur.size())
	if dari_peron:
		p.jalur = p.jalur.slice(0, p.jalur.find(MASUK))
		p.jalur[-1].y = 22.1
		p.jalur.reverse()
		p.jalur = jalan_keluar(p.sisi) + p.jalur
	else:
		p.jalur.reverse()
	if dari_peron:
		_geser(p, p.jalur)
	p.rute = []

## Laju yang boleh dipakai di belakang orang yang berjalan searah: 1 = lega, 0 = berhenti. Melambat sedikit demi sedikit,
## jadi mengikuti lajunya dan tidak berhenti-jalan. Yang terlalu lama terhalang boleh lewat sebentar supaya tidak macet.
func _lega(p: Penumpang, t: Vector2, ke: Vector2) -> float:
	var f := 1.0
	if p.terhalang >= SABAR or ke == Vector2.ZERO:
		return f
	for q in orang:
		if q == p or q == _diantar or q.keadaan == "luar" or q.keadaan == "naik" or q.arah.dot(ke) < 0.3:
			continue
		var s := Vector2(q.gambar.position.x, q.gambar.position.z) - t
		if s.length_squared() < JARAK.y * JARAK.y and (s.dot(ke) > 0.05 or s.length_squared() < 0.0025 and orang.find(q) < orang.find(p)):
			f = minf(f, clampf(inverse_lerp(JARAK.x, JARAK.y, s.length()), 0, 1))
	return f if f > 0.08 else 0.0

## Melangkah ke titik jalur berikutnya, lalu ke `akhir`. Mengembalikan true kalau sudah sampai.
func _gerak(p: Penumpang, akhir: Vector2, delta: float, pemain: Vector3) -> bool:
	var g := p.gambar
	var dulu := Vector2(g.position.x, g.position.z)
	var tuju: Vector2 = akhir if p.jalur.is_empty() else p.jalur[0]
	var laju := LAJU * (1.35 if p.keadaan == "naik" else 1.0)
	if p.keadaan != "naik" and not (dulu.y > Halte.Z0 and dulu.y < Halte.Z1 and dulu.x < Halte.RAMP) and not p.jalur.is_empty():
		laju = 3.4 if _hujan > 0.25 and p.gaya == 0 else LAJU_JALAN
	var ke := dulu.direction_to(tuju)
	var lega := _lega(p, dulu, ke) if p.keadaan != "naik" else 1.0
	var kini := dulu.move_toward(tuju, laju * lega * delta)
	if ke != Vector2.ZERO:
		p.arah = ke
	if lega == 0.0:
		p.terhalang += delta
	else:
		p.terhalang = maxf(p.terhalang - delta * 3, 0.0) if p.terhalang < SABAR else p.terhalang + delta
		if p.terhalang > SABAR + 1.0:
			p.terhalang = 0.0
	p.tahan = _di_zebra(kini) and not _di_zebra(dulu) and (_zebra <= 0 or _zebra > 5.2 or not lalin.zebra_kosong(Lahan.ke_halte(kini * Lahan.METER).y < 827))
	if p.tahan:
		kini = dulu
	if kini == tuju and not p.jalur.is_empty() and p.jalur.size() > (0 if p.keadaan == "antre" else 1):
		p.jalur.pop_front()
	var y := _tinggi(p.sisi, kini)
	g.position = Vector3(kini.x, lerpf(g.position.y, y, minf(delta * 12, 1)), kini.y)
	var geser := kini - dulu
	if p.jalur.is_empty() and geser == Vector2.ZERO:
		p.arah = Vector2.ZERO
	g.langkah(geser.length(), delta)
	var arah := g.rotation.y
	if geser.length() > 0.0001:
		arah = atan2(geser.x, geser.y)
	elif p.hadap > 0:
		arah = atan2(pemain.x - kini.x, pemain.z - kini.y)
	elif p.keadaan == "antre":  # paling depan melihat ke jalan, yang lain ke punggung orang di depannya
		arah = (0.0 if ke_bus(p.sisi) > 0 else PI) if baris[p.sisi][0] == p else -PI / 2 * _ekor(p.sisi)
	g.rotation.y = lerp_angle(g.rotation.y, arah, minf(delta * 7, 1))
	return kini.is_equal_approx(akhir) and p.jalur.size() <= 1

# ---------- Ucapan ----------

func _celetuk(pemain: Vector3, k: Keadaan, hujan: float) -> void:
	var dekat := orang.filter(func(p: Penumpang) -> bool: return p.keadaan == "antre" and p.jalur.is_empty() and not is_instance_valid(p.ucapan) and p.gambar.position.distance_to(pemain) < DENGAR)
	var bicara := orang.filter(func(p: Penumpang) -> bool: return is_instance_valid(p.ucapan))
	# Yang berdiri dekat orang yang sedang bicara diam dulu, supaya tulisannya tidak bertumpuk.
	dekat = dekat.filter(func(p: Penumpang) -> bool: return bicara.all(func(q: Penumpang) -> bool: return q.gambar.position.distance_to(p.gambar.position) > 2.4))
	if dekat.is_empty() or bicara.size() >= 2:
		return
	var p: Penumpang = dekat[_acak.randi() % dekat.size()]
	_ucap_acak(p, tema(p.tunggu, k, hujan))

## Hal yang dibicarakan: kesal dan marah kalau lama, selain itu cuaca, jam, kebersihan, pujian, atau obrolan biasa.
func tema(tunggu: float, k: Keadaan, hujan: float) -> String:
	if tunggu > float(_data["marah_detik"]):
		return "marah_macet" if (macet or banjir) and _acak.randf() < 0.5 else "marah"
	if tunggu > float(_data["kesal_detik"]):
		return "kesal"
	if not tamu.is_empty() and _acak.randf() < 0.85:
		return "tamu"
	var jam := k.menit / 60.0
	var t: Array[String] = ["tunggu", "tunggu"]
	if banjir:
		t.append_array(["banjir", "banjir"])
	elif macet:
		t.append_array(["macet", "macet"])
	if hujan > 0.3:
		t.append("hujan")
	elif jam >= 11 and jam < 15:
		t.append("siang")
	if jam < 8:
		t.append("pagi")
	elif jam >= 16 and jam < 19:
		t.append("sore")
	elif jam >= 19:
		t.append("malam")
	if k.kebersihan < 45:
		t.append_array(["kotor", "kotor"])
	if k.kepuasan >= 55 and k.level_halte >= 3:
		t.append_array(["puji", "puji"])
	if not k.komentar_fasilitas().is_empty():
		t.append_array(["fasilitas", "fasilitas"])
	return t[_acak.randi() % t.size()]

func _ucap_acak(p: Penumpang, jenis: String) -> void:
	var semua: Array = keadaan.komentar_fasilitas() if jenis == "fasilitas" else _data["ucapan"][jenis]
	var pilihan: Array = semua.filter(func(u: Variant) -> bool: return not _terakhir.has(u))
	if pilihan.is_empty():
		pilihan = semua
	var u: Variant = pilihan[_acak.randi() % pilihan.size()]
	_terakhir.append(u)
	if _terakhir.size() > 14:
		_terakhir.pop_front()
	var warna: Color = {"marah": Color("ff7a5c"), "marah_macet": Color("ff7a5c"), "banjir": Color("ffc46b"), "macet": Color("ffc46b"), "kesal": Color("ffc46b"), "penuh": Color("ffc46b"), "kotor": Color("ffc46b"), "puji": Color("9be58a"), "fasilitas": Color("9be58a"), "tamu": Color("9be58a"), "naik_cepat": Color("9be58a")}.get(jenis, Color.WHITE)
	if u is String:
		ucap(p, u, warna)
		return
	ucap(p, u[0], warna)
	# Orang terdekat dalam antrean yang menyahut.
	var teman: Array = baris[p.sisi].filter(func(q: Penumpang) -> bool: return q != p and q.jalur.is_empty())
	teman.sort_custom(func(a: Penumpang, b: Penumpang) -> bool: return a.gambar.position.distance_to(p.gambar.position) < b.gambar.position.distance_to(p.gambar.position))
	if not teman.is_empty():
		var q: Penumpang = teman[0]
		create_tween().tween_callback(func() -> void:
			if is_instance_valid(p.ucapan):
				p.ucapan.queue_free()
			if q in orang and q.gambar.visible:
				ucap(q, u[1], Color.WHITE)).set_delay(2.4)

func ucap(p: Penumpang, isi: String, warna: Color) -> void:
	if is_instance_valid(p.ucapan):
		p.ucapan.queue_free()
	p.ucapan = ucap_di(p.gambar, isi, warna)

func ucap_di(siapa: Orang, isi: String, warna: Color) -> Ucapan:
	isi = _sebut_tamu(isi)
	var l := Ucapan.new(isi, warna)
	l.position.y = 2.18
	l.jangkau = DENGAR + 2
	siapa.add_child(l)
	l.create_tween().tween_callback(l.queue_free).set_delay(2.6 + isi.length() * 0.035)
	return l

## {tamu} diisi salah satu yang sedang hadir.
func _sebut_tamu(isi: String) -> String:
	return DataGame.teks(isi, {} if tamu.is_empty() else {"tamu": tamu.pick_random()})

func _pilih(dari: Array) -> String:
	return dari[_acak.randi() % dari.size()]

## Pertanyaan yang bisa diajukan pemain: {kunci: kalimat}. Minta maaf hanya ke yang sedang marah.
func pertanyaan(p: Penumpang) -> Dictionary:
	var t: Dictionary = _data["obrolan"]["tanya"].duplicate()
	if suasana(p) != "marah":
		t.erase("maaf")
	if tamu.is_empty():
		t.erase("tamu")
	return t

func sapaan(p: Penumpang) -> Array:
	return [{"siapa": "penumpang", "teks": _pilih(_data["obrolan"]["sapa"][suasana(p)])}]

func pamitan() -> Array:
	return [{"siapa": "penumpang", "teks": _pilih(_data["obrolan"]["pamit"])}]

## Percakapan untuk satu pertanyaan. Permintaan maaf meredakan yang marah.
func jawaban(p: Penumpang, tanya: String) -> Array:
	var o: Dictionary = _data["obrolan"]
	var b := [{"siapa": "raka", "teks": o["tanya"][tanya]}]
	match tanya:
		"kurang":
			var kurang := keadaan.kekurangan().slice(0, 4)
			b.append({"siapa": "penumpang", "teks": _pilih(o["lengkap"] if kurang.is_empty() else kurang)})
			if not kurang.is_empty():
				b.append({"siapa": "raka", "teks": _pilih(o["dicatat"])})
		"tujuan": b.append({"siapa": "penumpang", "teks": p.tujuan})
		"lama": b.append({"siapa": "penumpang", "teks": _pilih(o["lama"][suasana(p)])})
		"tamu": b.append({"siapa": "penumpang", "teks": _sebut_tamu(_pilih(o["tamu"]))})
		"maaf":
			b.append({"siapa": "penumpang", "teks": _pilih(o["maaf"])})
			p.tunggu = float(_data["senang_detik"])
			p.marah = false
			_pasang_muka(p)
	return b

## Jarak yang dirasakan pemain: yang dihadapi dihitung apa adanya, yang di belakang dua kali lebih jauh.
static func jarak_hadap(dari: Vector3, hadap: float, ke: Vector3) -> float:
	var s := Vector2(ke.x - dari.x, ke.z - dari.z)
	return s.length() * (1.5 - 0.5 * s.normalized().dot(Vector2(sin(hadap), cos(hadap))))

## Penumpang yang sedang antre dan paling dekat dan dihadapi dari titik ini, atau null.
func terdekat(dari: Vector3, hadap: float, jauh := 1.8) -> Penumpang:
	var hasil: Penumpang = null
	var jarak := INF
	for p in orang:
		if p.keadaan != "antre" or p.gambar.position.distance_to(dari) > jauh:
			continue
		var d := jarak_hadap(dari, hadap, p.gambar.position)
		if d < jarak:
			jarak = d
			hasil = p
	return hasil
