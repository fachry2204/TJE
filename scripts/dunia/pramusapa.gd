class_name Pramusapa
extends RefCounted
## Pramusapa berjaga di pintu masuk, menyapa yang baru datang, lalu berkeliling melayani yang antre (yang paling lama menunggu dulu).
## Kalau ada yang marah, semuanya ditinggal: ia lari ke sana dan menenangkan yang marah di sekitarnya.

const LAJU := 1.15
const LARI := 3.6
## Titik keliling (x, z) kalau semua sudah dilayani; terakhir kembali ke pintu masuk.
const KELILING: Array[Vector2] = [Vector2(24.5, 21.25), Vector2(17.0, 21.25), Vector2(10.7, 21.25), Vector2(10.7, 20.15), Vector2(17.0, 20.15), Vector2(24.5, 20.15)]
const SEBERANG := Vector2(51.6, 19.0)  ## median di tengah zebra cross
const SEKITAR := 2.6  ## yang marah sedekat ini tenang sekaligus
const JARAK := 1.0  ## berdiri sejauh ini dari penumpang yang dilayani

var gambar: Orang
var melayani: Antrean.Penumpang
var _rumah: Vector2
var _jalur: Array[Vector2] = []
var _jeda := 2.0
var _bicara := 0.0
var _buru := false
var _titik := 0
var _disapa: Array = []
var _data: Dictionary = DataGame.ambil("antrean")["pramusapa"]

## Pintu masuk: ujung ramp, atau tepat setelah gate kalau gate sudah ada.
static func rumah(tingkat: int, ke: int) -> Vector2:
	return Vector2(26.4, 20.5 + ke * 0.5) if tingkat >= 5 else Vector2(31.9 - ke, 22.2)  # tidak di jalur masuk dan keluar

func _init(o: Orang, ke: int) -> void:
	gambar = o
	_rumah = rumah(Lahan.tingkat, ke)
	_jeda += ke * 3.0
	o.position = Antrean.titik(_rumah)
	o.rotation.y = PI / 2

func maju(delta: float, an: Antrean) -> void:
	var kini := Vector2(gambar.position.x, gambar.position.z)
	_bicara -= delta
	_jeda -= delta
	if melayani and melayani.keadaan != "antre":  # keburu naik bus
		_lepas()
		_pulang(kini)
	if _bicara <= 0 and not (melayani and _buru):
		var m := _yang_marah(an)
		if m:
			_lepas()
			m.ditenangkan = true
			_buru = true
			_datangi(m, kini)
	if not _jalur.is_empty():
		var baru := kini.move_toward(_jalur[0], (LARI if _buru or Lahan.tinggi(Lahan.ke_halte(kini * Lahan.METER)) == 0.0 else LAJU) * delta)
		if baru == _jalur[0]:
			_jalur.pop_front()
			if _jalur.is_empty() and melayani:
				_layani(an)
		var y := Antrean.titik(baru).y
		gambar.position = Vector3(baru.x, lerpf(gambar.position.y, y, minf(delta * 12, 1)), baru.y)
		gambar.rotation.y = lerp_angle(gambar.rotation.y, atan2(baru.x - kini.x, baru.y - kini.y), minf(delta * 7, 1))
		gambar.langkah(kini.distance_to(baru), delta)
		return
	gambar.langkah(0.0, delta)
	if melayani:
		_hadap(melayani.gambar.position, delta)
		if _bicara <= 0:
			_lepas()
			_jeda = 0.0
			if _daerah(kini) == 0 or not _cari(an, kini, true):  # selagi di trotoar, semua di sana dilayani dulu
				_pulang(kini)
		return
	_sapa(an, delta)
	if _jeda <= 0 and _bicara <= 0:
		_cari(an, kini)

## Yang lewat pintu masuk disapa sekali per kedatangan.
func _sapa(an: Antrean, delta: float) -> void:
	_disapa = _disapa.filter(func(p: Antrean.Penumpang) -> bool: return p in an.orang and p.keadaan == "antre")
	var datang := an.orang.filter(func(p: Antrean.Penumpang) -> bool: return p.keadaan == "antre" and not p.jalur.is_empty() and p.gambar.position.distance_to(gambar.position) < 3.5)
	if datang.is_empty():
		gambar.rotation.y = lerp_angle(gambar.rotation.y, PI / 2, minf(delta * 5, 1))
		return
	_hadap(datang[0].gambar.position, delta)
	for p: Antrean.Penumpang in datang:
		if _bicara <= 0 and not p in _disapa:
			_disapa.append(p)
			_ucap(an, "sapa")

func _cari(an: Antrean, kini: Vector2, sedaerah := false) -> bool:
	var calon := an.orang.filter(func(p: Antrean.Penumpang) -> bool: return p.keadaan == "antre" and p.jalur.is_empty() and not p.dilayani and (not sedaerah or _daerah(Vector2(p.gambar.position.x, p.gambar.position.z)) == _daerah(kini)))
	if sedaerah and calon.is_empty():
		return false
	_jeda = 3.0
	if calon.is_empty():
		_jalur = [KELILING[_titik] if _titik < KELILING.size() else _rumah]
		_titik = (_titik + 1) % (KELILING.size() + 1)
		return true
	calon.sort_custom(func(a: Antrean.Penumpang, b: Antrean.Penumpang) -> bool: return a.tunggu > b.tunggu)
	_datangi(calon[0], kini)
	return true

func _lepas() -> void:
	if melayani:
		melayani.ditenangkan = false
	melayani = null
	_buru = false

## Yang marah dan paling dekat, kecuali yang sudah didatangi pramusapa lain.
func _yang_marah(an: Antrean) -> Antrean.Penumpang:
	var urus := an.orang.filter(func(p: Antrean.Penumpang) -> bool: return p.ditenangkan)
	var hasil: Antrean.Penumpang = null
	for p in _marah_dekat(an, gambar.position, INF):
		if urus.any(func(q: Antrean.Penumpang) -> bool: return q.gambar.position.distance_to(p.gambar.position) < SEKITAR):
			continue
		if hasil == null or p.gambar.position.distance_to(gambar.position) < hasil.gambar.position.distance_to(gambar.position):
			hasil = p
	return hasil

func _marah_dekat(an: Antrean, titik: Vector3, jarak: float) -> Array[Antrean.Penumpang]:
	return an.orang.filter(func(p: Antrean.Penumpang) -> bool: return p.keadaan == "antre" and p.jalur.is_empty() and an.suasana(p) == "marah" and p.gambar.position.distance_to(titik) < jarak)

func _datangi(siapa: Antrean.Penumpang, kini: Vector2) -> void:
	melayani = siapa
	melayani.dilayani = true
	var p := Vector2(melayani.gambar.position.x, melayani.gambar.position.z)
	# Mendatangi dari sisi tengah halte, atau dari sisi toko di trotoar, supaya tidak menyelak antrean.
	_jalur = _rute(kini, p + Vector2(0, -JARAK * Antrean.ke_bus(melayani.sisi)))

## 1 = trotoar utara dan aspalnya, -1 = selatan, 0 = halte dan median.
static func _daerah(p: Vector2) -> int:
	return 1 if p.y < 18.2 else -1 if p.y > 23.2 else 0

## Yang di peron didatangi menyusuri sisi tengah halte; yang di trotoar lewat ramp lalu zebra cross.
func _rute(dari: Vector2, ke: Vector2) -> Array[Vector2]:
	var j: Array[Vector2] = []
	var d := _daerah(dari)
	if d == _daerah(ke) and d != 0:
		j.append(Vector2(dari.x, ke.y))
	elif d == 0 and _daerah(ke) == 0 and dari.x < Halte.X1 + 0.5:
		if dari.x > 27.8:  # masih di antara gate
			j.append(Antrean.jalan_masuk(1)[-1])
		j.append(Vector2(minf(dari.x, 27.6), ke.y))
	else:
		if d != 0:
			j.append_array([Vector2(SEBERANG.x, dari.y), SEBERANG])
		elif dari.x < Halte.X1 + 0.5:
			j = Antrean.jalan_masuk(1)
			j.reverse()
		if _daerah(ke) != 0:
			if d == 0:
				if dari.x < SEBERANG.x - 0.5:
					j.append(Antrean.MASUK)
				j.append(SEBERANG)
			j.append(Vector2(SEBERANG.x, ke.y))
		else:
			j.append(Antrean.MASUK)
			j.append_array(Antrean.jalan_masuk(1))
			j.append(Vector2(j[-1].x, ke.y))
	j.append(ke)
	return j

func _pulang(kini: Vector2) -> void:
	_jeda = 5.0
	_titik = 0
	_jalur.clear()
	if kini.x > Halte.X1 + 0.5 or _daerah(kini) != 0:  # menyeberang dan naik lagi lewat ramp
		_jalur = _rute(kini, _rumah)
	else:
		_jalur.append(Vector2(_rumah.x, kini.y))
	_jalur.append(_rumah)

## Yang dilayani jadi lebih sabar.
func _layani(an: Antrean) -> void:
	var marah := _marah_dekat(an, melayani.gambar.position, SEKITAR)
	_ucap(an, "layani" if marah.is_empty() else "tenangkan")
	for q in marah:
		q.tunggu = float(DataGame.nilai("antrean", "senang_detik"))
		q.marah = false
		q.hadap = 4.0
	melayani.tunggu = maxf(melayani.tunggu - float(_data["sabar_detik"]), 0)
	melayani.marah = melayani.marah and an.suasana(melayani) == "marah"
	melayani.hadap = 4.0
	an.puas += float(_data["puas"])
	var p := melayani
	an.create_tween().tween_callback(func() -> void:
		if p in an.orang and p.keadaan == "antre":
			an.ucap(p, (_data["balas" if marah.is_empty() else "reda"] as Array).pick_random(), Color.WHITE)).set_delay(2.2)

func _ucap(an: Antrean, jenis: String) -> void:
	_bicara = 1.8 if jenis == "sapa" else 4.0
	an.ucap_di(gambar, (_data[jenis] as Array).pick_random(), Color("8fd3ff"))

func _hadap(ke: Vector3, delta: float) -> void:
	gambar.rotation.y = lerp_angle(gambar.rotation.y, atan2(ke.x - gambar.position.x, ke.z - gambar.position.z), minf(delta * 7, 1))
