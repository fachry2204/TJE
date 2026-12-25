class_name Armada
extends Node3D
## Satu kendaraan dari aset/model, menghadap +x. Roda berputar; badan mengangguk saat gas dan rem.

const BUS := ["sag_biru", "diesel", "sag_merah", "byd"]
const MOBIL := [["mpv", "4aa3cf", "taksi"], ["mpv", "1f2124"], ["mpv", "eeeeea"], ["suv", "1f2124"], ["suv", "f1f0ec"], ["suv", "5a5e62"], ["kecil", "c33a26"], ["mpv", "b9bec2"], ["kecil", "e2b52c"], ["pikap", "1f2124"], ["angkot", "2a78c4", "angkot"], ["angkot", "2a78c4", "angkot"], ["sedan", "4aa3cf", "taksi"], ["sedan", "f3f3ef", "taksi"], ["kecil", "eeeeea"], ["mpv", "6b6f74"], ["pikap", "eeeeea"]]
const MOTOR := [["matic", "b3261e"], ["matic_boks", "26282c", "ojol"], ["bebek", "1d3f7a"], ["matic", "e6e2d8"], ["matic", "26282c", "ojol", "warga3"], ["bebek", "26282c"], ["matic", "8a8f94", "ojol"], ["matic", "2b6c9b"], ["bebek", "8a1f1a"], ["matic", "e6e2d8", "ojol", "warga2"]]

const HIJAU := "0d7a34"  ## helm dan jaket ojek online

static var lampu := _bahan_lampu(0.0)
static var lampu_motor := _bahan_lampu(1.3)

static func _bahan_lampu(kuat: float) -> StandardMaterial3D:
	var b := StandardMaterial3D.new()
	b.albedo_color = Color("dfe6ec")
	b.roughness = 0.08
	b.metallic = 0.3
	b.emission_enabled = true
	b.emission = Color("fff3d6")
	b.emission_energy_multiplier = kuat
	return b

static var _cat: Dictionary = {}

var jenis: String  ## nama model
var _badan: Node3D
var _roda: Array[Node3D] = []
var _jari := 0.32
var _laju := 0.0
var _angguk := 0.0
var _dorong := 0.0
var _fase := randf() * 20
var _lentur := 1.0

func _init(model: String, warna := "") -> void:
	jenis = model
	var m: Node3D = (load("res://aset/model/%s.glb" % model) as PackedScene).instantiate()
	add_child(m)
	_badan = m.get_node("Badan")
	for n in m.get_children():
		if n.name.begins_with("Roda"):
			_roda.append(n)
	_jari = _roda[0].position.y
	Kota.batasi_jarak(self, 130 if model.begins_with("bus") else 85)
	var g: MeshInstance3D = _badan
	for i in g.mesh.get_surface_count():
		# Lampu depan motor wajib menyala siang malam; lampu mobil dan bus ikut Kota.set_jam.
		if g.mesh.surface_get_material(i).resource_name == "lampu":
			g.set_surface_override_material(i, lampu_motor if model.begins_with("matic") or model == "bebek" else lampu)
	if warna != "":
		for i in g.mesh.get_surface_count():
			if g.mesh.surface_get_material(i).resource_name == "cat":
				g.set_surface_override_material(i, _bahan_cat(warna))

static func _bahan_cat(warna: String) -> StandardMaterial3D:
	if not _cat.has(warna):
		var b := StandardMaterial3D.new()
		b.albedo_color = Color(warna)
		b.metallic = 0.25
		b.roughness = 0.34
		b.clearcoat_enabled = true
		b.clearcoat = 0.9
		b.clearcoat_roughness = 0.06
		_cat[warna] = b
	return _cat[warna]

static func bus(jenis: String) -> Armada:
	var n := Armada.new("bus_" + jenis)
	n._lentur = 0.45
	# Nama operator ditulis dari merek.json, di bawah kaca dekat roda depan.
	for s: float in [1.0, -1.0]:
		for t: Array in [["operator", 1.55, 0.36, 1.42, Color("16489c")], ["slogan", 1.5, 0.13, 1.17, Color("6d7780")]]:
			var isi := DataGame.teks("{%s}" % t[0])
			var l := Perakit.tulis(isi.to_lower() if t[0] == "operator" else isi, t[1], t[2], t[4])
			l.shaded = true
			l.position = Vector3(1.35 if jenis != "diesel" else 1.2, t[3], 1.268 * s)
			l.rotation.y = 0.0 if s > 0 else PI
			n._badan.add_child(l)
	return n

static func mobil(ke: int) -> Armada:
	var d: Array = MOBIL[ke]
	var n := Armada.new(d[0], d[1])
	if d.size() > 2:
		var l := MeshInstance3D.new()
		l.visible = d[2] == "taksi"
		var k := BoxMesh.new()
		k.size = Vector3(0.2, 0.15, 0.55)
		k.material = Perakit.nyala
		l.mesh = k
		l.position = Vector3(-0.3, 1.78 if d[0] == "mpv" else 1.54, 0)
		n._badan.add_child(l)
		for s: float in [1.0, -1.0]:
			var t := Perakit.tulis(str(d[2]).to_upper(), 0.62, 0.2, Color.WHITE if d[1] != "f3f3ef" else Color("1d5a9c"))
			t.shaded = true
			t.position = Vector3(-0.1, 0.72, (0.885 if d[2] == "taksi" else 0.8) * s)
			t.rotation.y = 0.0 if s > 0 else PI
			n._badan.add_child(t)
	return n

static func motor(ke: int, penumpang := true) -> Armada:
	var d: Array = MOTOR[ke]
	var n := Armada.new(d[0], d[1])
	n._lentur = 0.7
	if penumpang:
		var ojol := d.size() > 2
		n._naikkan("ojol" if ojol else str(Orang.WARGA[ke % Orang.WARGA.size()]), -0.3, 0.86, Orang.DUDUK_MOTOR, HIJAU if ojol else str(["1f2124", "e8e6e0", "8a2f2a", "2b6c9b"][ke % 4]))
		if d.size() > 3:
			n._naikkan(d[3], -0.66, 0.92, Orang.DUDUK_BONCENG, HIJAU)
	else:
		n._badan.rotation.x = 0.13  # bertumpu pada standar samping
	return n

func _naikkan(siapa: String, x: float, tinggi: float, pose: Dictionary, helm: String) -> void:
	var o := Orang.new(siapa, "", pose, tinggi)
	o.position.x = x
	o.rotation.y = PI / 2
	_badan.add_child(o)
	o.pakai_helm(_bahan_cat(helm))

## `jarak` meter bingkai ini, `laju` m/detik.
func jalan(jarak: float, laju: float, delta: float) -> void:
	var gas := clampf((laju - _laju) / maxf(delta, 0.001), -7, 5)
	_laju = laju
	_fase += jarak
	for r in _roda:
		r.rotation.z -= jarak / _jari
	# Pegas teredam: rem membuat hidung turun lalu memantul pelan.
	_dorong += ((gas * 0.011 * _lentur - _angguk) * 70 - _dorong * 7) * minf(delta, 0.04)
	_angguk += _dorong * minf(delta, 0.04)
	var goyang := clampf(laju / 4.0, 0, 1) * _lentur
	_badan.rotation.z = _angguk
	_badan.position.y = (sin(_fase * 2.1) + sin(_fase * 3.7)) * 0.006 * goyang
	_badan.rotation.x = (sin(_fase * 0.9) + sin(_fase * 1.63)) * 0.006 * goyang
