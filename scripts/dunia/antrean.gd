class_name Antrean
extends Node3D
## Penumpang di halte: datang, antre di pintu tiap arah, naik bus, turun, dan berkomentar.
## Orangnya dipakai berulang: yang sudah naik disembunyikan, lalu datang lagi sebagai penumpang baru atau yang turun.

const PINTU_X := Lalin.HALTE_X / Lahan.METER
const PAS := 0.78  ## jarak antarorang dalam antrean
const PER_SISI := 10  ## antrean lebih panjang dari ini menabrak tong sampah dan loket
const MASUK := Vector2(41.0, 19.4)
const LAJU := 1.5
const DENGAR := 14.0  ## ucapan hanya dibuat sedekat ini dari pemain

class Penumpang:
	var gambar: Orang
	var keadaan := "luar"  ## luar, antre, naik, pulang
	var sisi := 1  ## 1 = bus ke timur (tepi utara), -1 = bus ke barat (tepi selatan)
	var jalur: Array[Vector2] = []  ## titik x, z yang masih harus dilewati
	var tunggu := 0.0  ## detik antre
	var marah := false
	var muka: Sprite3D  ## wajah kecil di atas kepala: senang, biasa, atau marah
	var suasana := ""
	var hadap := 0.0  ## sisa detik menghadap pemain
	var ucapan: Label3D

var orang: Array[Penumpang] = []
var baris := {1: [], -1: []}
## Kepuasan yang berubah sejak terakhir diambil Dunia.
var puas := 0.0
var _data: Dictionary = DataGame.ambil("antrean")
var _bus := {1: {}, -1: {}}  ## kunjungan yang sedang berjalan: sisa muat dan jeda naik
var _keadaan: Keadaan
var _jeda_datang := 0.0
var _acak := RandomNumberGenerator.new()
var _bicara := 2.0
var _terakhir: Array = []

## `jumlah` = orang yang disiapkan untuk ditampilkan; yang benar-benar terlihat mengikuti Keadaan.menunggu.
func atur_jumlah(jumlah: int, dasar: int, awal := 5) -> void:
	while orang.size() > jumlah:
		var p := orang[-1]
		for q in orang:
			if q.keadaan == "luar":
				p = q
				break
		(baris[p.sisi] as Array).erase(p)
		orang.erase(p)
		p.gambar.queue_free()
	while orang.size() < jumlah:
		var p := Penumpang.new()
		p.gambar = Orang.new(Orang.sembarang(_acak, orang.size() >= dasar), ["diam", "tunggu", "ngobrol"][orang.size() % 3])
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
		var t := _tempat(p)
		p.gambar.position = titik(t)
		p.tunggu = _acak.randf_range(0, 14)

func jumlah_antre() -> int:
	return baris[1].size() + baris[-1].size()

static func titik(t: Vector2) -> Vector3:
	return Vector3(t.x, Lahan.tinggi(t * Lahan.METER) + 0.02, t.y)

static func _tepi(sisi: int) -> float:
	return Halte.Z0 + 0.9 if sisi > 0 else Halte.Z1 - 0.9

func _tempat(p: Penumpang) -> Vector2:
	var i := (baris[p.sisi] as Array).find(p)
	if i < PER_SISI:
		return Vector2(PINTU_X - p.sisi * i * PAS, _tepi(p.sisi))
	i -= PER_SISI  # sisanya berdiri di tengah halte
	return Vector2(PINTU_X - p.sisi * (1.0 + (i % 6) * 1.3), Halte.ZT + p.sisi * (-0.55 - 0.3 * (i / 6 % 2)))

## Jalan dari ramp ke dalam: memutari meja tiket, atau lewat celah gate paling utara.
static func jalan_masuk(sisi: int) -> Array[Vector2]:
	var j: Array[Vector2] = [Vector2(32.6, 19.6)]
	j.append_array([Vector2(31.6, 19.66), Vector2(30.0, 19.66)] if Lahan.tingkat >= 5 else [Vector2(29.2, 20.5)])
	if sisi < 0:
		j.append(Vector2(27.3, 21.3))
	return j

func _antre(p: Penumpang) -> void:
	p.sisi = 1 if baris[1].size() < baris[-1].size() or (baris[1].size() == baris[-1].size() and _acak.randf() < 0.5) else -1
	p.keadaan = "antre"
	p.tunggu = 0.0
	p.marah = false
	baris[p.sisi].append(p)
	p.jalur = jalan_masuk(p.sisi)
	p.gambar.position = titik(MASUK)
	p.gambar.visible = true

func _keluar(p: Penumpang) -> void:
	p.keadaan = "luar"
	p.tunggu = 0.0
	p.gambar.visible = false
	if is_instance_valid(p.ucapan):
		p.ucapan.queue_free()

## `bus` = {1: id bus atau "", -1: ...} yang pintunya sedang terbuka, beserta sisa waktunya: [id, sisa].
func maju(delta: float, bus: Dictionary, pemain: Vector3, k: Keadaan, hujan: float) -> void:
	_keadaan = k
	_samakan(delta)
	for sisi: int in [1, -1]:
		_urus_bus(sisi, bus[sisi], delta)
	for p in orang:
		p.hadap -= delta
		match p.keadaan:
			"antre":
				p.tunggu += delta
				if not p.marah and p.tunggu > float(_data["marah_detik"]):
					p.marah = true
					puas += float(_data["puas_marah"])
				_gerak(p, _tempat(p), delta, pemain)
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
		b = {"muat": _keadaan.muat(bus[0]), "jeda": 0.9}
		_bus[sisi] = b
		if not baris[sisi].is_empty():
			_ucap_acak(baris[sisi].pick_random(), "datang")
		var turun := 2
		for p in orang:
			if p.keadaan == "luar" and turun > 0:
				turun -= 1
				_turun(p, sisi, turun)
	b["jeda"] -= delta
	# Yang mulai melangkah di detik terakhir tidak sempat masuk sebelum bus jalan.
	if b["jeda"] > 0 or b["muat"] <= 0 or float(bus[1]) < 1.4 or baris[sisi].is_empty():
		return
	var p: Penumpang = baris[sisi][0]
	if absf(p.gambar.position.x - PINTU_X) > 1.4 or not p.jalur.is_empty():
		return
	baris[sisi].pop_front()
	# Kalau yang menunggu lebih banyak dari yang sanggup ditampilkan, satu orang di layar mewakili rombongannya.
	var rombongan := mini(b["muat"], maxi(1, roundi(_keadaan.menunggu / (jumlah_antre() + 1))))
	_keadaan.naik(rombongan)
	b["muat"] -= rombongan
	p.muka.visible = false
	b["jeda"] = 0.6
	p.keadaan = "naik"
	p.jalur = [Vector2(PINTU_X, _tepi(sisi)), Vector2(PINTU_X, _dalam_bus(sisi))]
	if p.tunggu < float(_data["kesal_detik"]):
		puas += float(_data["puas_cepat"])
	if _acak.randf() < 0.4:
		_ucap_acak(p, "naik_cepat" if p.tunggu < float(_data["kesal_detik"]) else "naik_lama")

static func _dalam_bus(sisi: int) -> float:
	return 17.0 if sisi > 0 else 24.4

func _turun(p: Penumpang, sisi: int, ke: int) -> void:
	p.sisi = sisi
	p.gambar.position = titik(Vector2(PINTU_X + 0.3 - ke * 0.6, _tepi(sisi) - sisi * 0.9))
	_pulang(p)
	p.jalur.push_front(Vector2(PINTU_X + 0.6, _tepi(sisi) + sisi * 0.8))
	p.gambar.visible = true
	if ke == 0:
		_ucap_acak(p, "turun")

## Jumlah yang antre di layar disamakan dengan Keadaan.menunggu: kurang = ada yang datang dari ramp, lebih = pulang.
func _samakan(delta: float) -> void:
	_jeda_datang -= delta
	var perlu := int(_keadaan.menunggu)
	while jumlah_antre() > ceili(_keadaan.menunggu):
		var sisi := 1 if baris[1].size() > baris[-1].size() else -1
		var p: Penumpang = baris[sisi].pop_back()
		if jumlah_antre() > perlu + 4:  # habis tidur: tidak perlu kelihatan bubar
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

## Berjalan keluar lewat ramp.
func _pulang(p: Penumpang) -> void:
	p.keadaan = "pulang"
	p.muka.visible = false
	p.jalur = jalan_masuk(p.sisi)
	p.jalur.reverse()
	p.jalur.append(MASUK)

## Melangkah ke titik jalur berikutnya, lalu ke `akhir`. Mengembalikan true kalau sudah sampai.
func _gerak(p: Penumpang, akhir: Vector2, delta: float, pemain: Vector3) -> bool:
	var g := p.gambar
	var dulu := Vector2(g.position.x, g.position.z)
	var tuju: Vector2 = akhir if p.jalur.is_empty() else p.jalur[0]
	var kini := dulu.move_toward(tuju, LAJU * (1.35 if p.keadaan == "naik" else 1.0) * delta)
	if kini == tuju and not p.jalur.is_empty() and p.jalur.size() > (0 if p.keadaan == "antre" else 1):
		p.jalur.pop_front()
	var y := titik(kini).y
	if p.keadaan == "naik" and absf(kini.y - Halte.ZT) > 2.6:  # melangkah ke lantai bus
		y = minf(y, 0.6)
	g.position = Vector3(kini.x, lerpf(g.position.y, maxf(y, 0.17), minf(delta * 12, 1)), kini.y)
	var geser := kini - dulu
	g.langkah(geser.length(), delta)
	var arah := g.rotation.y
	if geser.length() > 0.0001:
		arah = atan2(geser.x, geser.y)
	elif p.hadap > 0:
		arah = atan2(pemain.x - kini.x, pemain.z - kini.y)
	elif p.keadaan == "antre":  # paling depan melihat ke jalan, yang lain ke punggung orang di depannya
		arah = (PI if p.sisi > 0 else 0.0) if baris[p.sisi][0] == p else PI / 2 * p.sisi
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
		return "marah"
	if tunggu > float(_data["kesal_detik"]):
		return "kesal"
	var jam := k.menit / 60.0
	var t: Array[String] = ["tunggu", "tunggu"]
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
	return t[_acak.randi() % t.size()]

func _ucap_acak(p: Penumpang, jenis: String) -> void:
	var pilihan: Array = (_data["ucapan"][jenis] as Array).filter(func(u: Variant) -> bool: return not _terakhir.has(u))
	if pilihan.is_empty():
		pilihan = _data["ucapan"][jenis]
	var u: Variant = pilihan[_acak.randi() % pilihan.size()]
	_terakhir.append(u)
	if _terakhir.size() > 14:
		_terakhir.pop_front()
	var warna: Color = {"marah": Color("ff7a5c"), "kesal": Color("ffc46b"), "penuh": Color("ffc46b"), "kotor": Color("ffc46b"), "puji": Color("9be58a"), "naik_cepat": Color("9be58a")}.get(jenis, Color.WHITE)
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
	p.ucapan = Perakit.ucapan(isi, warna)
	p.ucapan.position.y = 2.18
	p.ucapan.visibility_range_end = DENGAR + 2
	p.gambar.add_child(p.ucapan)
	p.ucapan.create_tween().tween_callback(p.ucapan.queue_free).set_delay(2.6 + isi.length() * 0.035)

## Penumpang yang sedang antre dan paling dekat dari titik ini, atau null.
func terdekat(dari: Vector3) -> Penumpang:
	var hasil: Penumpang = null
	var jarak := 1.8
	for p in orang:
		var d := p.gambar.position.distance_to(dari)
		if p.keadaan == "antre" and d < jarak:
			jarak = d
			hasil = p
	return hasil
