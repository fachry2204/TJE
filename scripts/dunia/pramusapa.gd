class_name Pramusapa
extends RefCounted
## Pramusapa berjaga di pintu masuk, menyapa yang baru datang, lalu berkeliling melayani yang antre (yang paling lama menunggu dulu).

const LAJU := 1.15
const JARAK := 1.0  ## berdiri sejauh ini dari penumpang yang dilayani

var gambar: Orang
var melayani: Antrean.Penumpang
var _rumah: Vector2
var _jalur: Array[Vector2] = []
var _jeda := 2.0
var _bicara := 0.0
var _disapa: Array = []
var _data: Dictionary = DataGame.ambil("antrean")["pramusapa"]

## Pintu masuk: ujung ramp, atau tepat setelah gate kalau gate sudah ada.
static func rumah(tingkat: int, ke: int) -> Vector2:
	return Vector2(29.6 if tingkat >= 5 else 31.5, 20.6 + ke * 0.8)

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
		melayani = null
		_pulang(kini)
	if not _jalur.is_empty():
		var baru := kini.move_toward(_jalur[0], LAJU * delta)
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
			melayani = null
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

func _cari(an: Antrean, kini: Vector2) -> void:
	var calon := an.orang.filter(func(p: Antrean.Penumpang) -> bool: return p.keadaan == "antre" and p.jalur.is_empty() and not p.dilayani)
	_jeda = 3.0
	if calon.is_empty():
		return
	calon.sort_custom(func(a: Antrean.Penumpang, b: Antrean.Penumpang) -> bool: return a.tunggu > b.tunggu)
	melayani = calon[0]
	melayani.dilayani = true
	var p := Vector2(melayani.gambar.position.x, melayani.gambar.position.z)
	# Mendatangi dari sisi tengah halte, supaya tidak menyelak antrean.
	var tuju := p + Vector2(0, JARAK if p.y < Halte.ZT else -JARAK)
	_jalur = _rute(kini, tuju, absi(melayani.sisi) == 2)

## Yang di peron didatangi menyusuri sisi tengah halte; yang menunggu di pelataran bawah didatangi lewat ramp.
func _rute(dari: Vector2, ke: Vector2, bawah: bool) -> Array[Vector2]:
	var j: Array[Vector2] = []
	if bawah:
		j = Antrean.jalan_masuk(1)
		j.reverse()
		j.append(Antrean.MASUK)
		j.append(Vector2(41.2, ke.y))
	else:
		j.append(Vector2(dari.x, ke.y))
	j.append(ke)
	return j

func _pulang(kini: Vector2) -> void:
	_jeda = 5.0
	_jalur.clear()
	if kini.x > Halte.X1 + 0.5:  # dari pelataran bawah naik lagi lewat ramp
		_jalur.append(Vector2(41.2, kini.y))
		_jalur.append(Antrean.MASUK)
		_jalur.append_array(Antrean.jalan_masuk(1))
	else:
		_jalur.append(Vector2(_rumah.x, kini.y))
	_jalur.append(_rumah)

## Yang dilayani jadi lebih sabar.
func _layani(an: Antrean) -> void:
	_ucap(an, "layani")
	melayani.tunggu = maxf(melayani.tunggu - float(_data["sabar_detik"]), 0)
	melayani.marah = melayani.marah and an.suasana(melayani) == "marah"
	melayani.hadap = 4.0
	an.puas += float(_data["puas"])
	var p := melayani
	an.create_tween().tween_callback(func() -> void:
		if p in an.orang and p.keadaan == "antre":
			an.ucap(p, (_data["balas"] as Array).pick_random(), Color.WHITE)).set_delay(2.2)

func _ucap(an: Antrean, jenis: String) -> void:
	_bicara = 4.0 if jenis == "layani" else 1.8
	an.ucap_di(gambar, (_data[jenis] as Array).pick_random(), Color("8fd3ff"))

func _hadap(ke: Vector3, delta: float) -> void:
	gambar.rotation.y = lerp_angle(gambar.rotation.y, atan2(ke.x - gambar.position.x, ke.z - gambar.position.z), minf(delta * 7, 1))
