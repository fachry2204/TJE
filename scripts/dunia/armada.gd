class_name Armada
extends Node3D
## Satu kendaraan dari aset/model, menghadap +x. Roda berputar; badan mengangguk saat gas dan rem.

const MOBIL := [["mpv", "4aa3cf", "taksi"], ["mpv", "1f2124"], ["mpv", "eeeeea"], ["suv", "1f2124"], ["suv", "f1f0ec"], ["suv", "5a5e62"], ["kecil", "c33a26"], ["mpv", "b9bec2"], ["kecil", "e2b52c"], ["pikap", "1f2124"], ["angkot", "2a78c4", "angkot"], ["mikro"], ["mikro"], ["sedan", "4aa3cf", "taksi"], ["sedan", "f3f3ef", "taksi"], ["kecil", "eeeeea"], ["mpv", "6b6f74"], ["pikap", "eeeeea"]]
const MOTOR := [["matic", "b3261e"], ["matic_boks", "26282c", "ojol"], ["bebek", "1d3f7a"], ["matic", "e6e2d8"], ["matic", "26282c", "ojol", "warga3"], ["bebek", "26282c"], ["matic", "8a8f94", "ojol"], ["matic", "2b6c9b"], ["bebek", "8a1f1a"], ["matic", "e6e2d8", "ojol", "warga2"]]

var menawar := false  ## tukang ojek yang belum dapat penumpang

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
var _pintu: Array[Node3D] = []
var _engsel := 0.0  ## letak x daun geser saat tertutup
var _samping := 0.0
var _buka := 0.0
var _laju := 0.0
var _angguk := 0.0
var _dorong := 0.0
var _fase := randf() * 20
var _lentur := 1.0

func _init(model: String, warna := "") -> void:
	jenis = model
	var m: Node3D = (load("res://aset/model/%s.glb" % model) as PackedScene).instantiate()
	add_child(m)
	Kota.warna_titik(m)
	_badan = m.get_node("Badan")
	for n in m.get_children():
		if n.name.begins_with("Roda"):
			_roda.append(n)
		elif n.name.begins_with("Pintu"):
			n.reparent.call_deferred(_badan)  # ikut mengangguk bersama badan
			_pintu.append(n)
			_engsel = n.position.x
			_samping = n.position.z
	_jari = _roda[0].position.y
	Kota.batasi_jarak(self, 130 if model.begins_with("bus") else 70)
	var g: MeshInstance3D = _badan
	_poles(g.mesh)
	g.lod_bias = 2.5  # penyederhanaan otomatis membuat tepi kaca bergerigi
	for i in g.mesh.get_surface_count():
		# Lampu depan motor wajib menyala siang malam; lampu mobil dan bus ikut Kota.set_jam.
		if g.mesh.surface_get_material(i).resource_name == "lampu":
			g.set_surface_override_material(i, lampu_motor if model.begins_with("matic") or model == "bebek" else lampu)
	if warna != "":
		for i in g.mesh.get_surface_count():
			if g.mesh.surface_get_material(i).resource_name == "cat":
				g.set_surface_override_material(i, _bahan_cat(warna))

## Kaca memantulkan langit, dan bodi tidak semulus mobil baru. Bahannya dipakai bersama, jadi cukup sekali per model.
static func _poles(m: Mesh) -> void:
	for i in m.get_surface_count():
		var b := m.surface_get_material(i) as StandardMaterial3D
		if b == null or b.detail_enabled:
			continue
		match b.resource_name:
			"kaca":
				b.metallic = 0.55
				b.roughness = 0.06
			"putih", "livery", "rinci", "cat", "plastik":
				Perakit.kotori(b, 9.0)

static func _bahan_cat(warna: String) -> StandardMaterial3D:
	if not _cat.has(warna):
		var b := StandardMaterial3D.new()
		b.albedo_color = Color(warna) * 0.88
		b.metallic = 0.4
		b.roughness = 0.24
		Perakit.kotori(b, 9.0)
		b.clearcoat_enabled = true
		b.clearcoat = 0.9
		b.clearcoat_roughness = 0.06
		_cat[warna] = b
	return _cat[warna]

## Angkot pengumpan. Tulisannya dari merek.json.
static func mikro() -> Armada:
	var n := Armada.new("mikro", "f4f4f2")
	for s: float in [1.0, -1.0]:
		for t: Array in [["angkot", 0.72, 0.17, -0.95, 0.9, Color.WHITE], ["slogan", 0.72, 0.06, -0.95, 0.78, Color.WHITE], ["operator", 0.5, 0.12, 0.72, 0.8, Color("2b35b5")]]:
			var l := Perakit.tulis(DataGame.teks("{%s}" % t[0]).to_lower() if t[0] != "slogan" else DataGame.teks("{slogan}"), t[1], t[2], t[5])
			l.shaded = true
			l.position = Vector3(t[3], t[4], 0.81 * s)
			l.rotation.y = 0.0 if s > 0 else PI
			n._badan.add_child(l)
		var p := Perakit.tulis(DataGame.teks("{jaringan}"), 0.5, 0.12, Color("2b35b5"))
		p.position = Vector3(0.72 + 0.115 * s, 2.045, 0)
		p.rotation.y = PI / 2 * s
		n._badan.add_child(p)
	return n

## Papan tujuan: [x, y, z, lebar, tinggi, putar]. Menutupi tulisan yang tercetak di cat.
const LED := {
	"besar": [[5.9, 2.72, 0, 1.76, 0.26, PI / 2], [-6.0, 2.72, 0, 1.0, 0.2, -PI / 2]],
	"kecil": [[3.57, 2.52, 0, 1.4, 0.26, PI / 2], [1.33, 1.81, 1.1, 0.86, 0.17, 0], [1.33, 1.81, -1.1, 0.86, 0.17, PI]],
	"mikro": [[1.46, 1.6, 0, 0.9, 0.14, PI / 2]],
}
var _led: Array[MeshInstance3D] = []

func tujuan(rute: Dictionary) -> void:
	if _led.is_empty():
		for t: Array in LED.get(jenis.trim_prefix("bus_"), LED["besar"]):
			var m := PapanLed.strip(t[3], t[4], Color("ff8a1c"))
			m.position = Vector3(t[0], t[1], t[2])
			m.rotation.y = t[5]
			_badan.add_child(m)
			_led.append(m)
	for m in _led:
		PapanLed.tulis(m, "%s  %s%s" % [rute["kode"].replace("JAK", "JAK "), rute["tujuan"], "  via " + rute["lewat"] if rute.has("lewat") and rute["lewat"] != "Ekspres" else "  " + rute.get("lewat", "")], true)

static func bus(jenis: String) -> Armada:
	if jenis == "mikro":
		return mikro()
	var n := Armada.new("bus_" + jenis)
	n._lentur = 0.45
	if jenis == "kecil":
		for sisi: float in [1.0, -1.0]:
			for t: Array in [["bus_kecil", 0.95, 0.27, 1.27, Color("1f86c4")], ["slogan", 1.15, 0.1, 1.05, Color("4d565e")]]:
				var l := Perakit.tulis(DataGame.teks("{%s}" % t[0]), t[1], t[2], t[4])
				l.shaded = true
				l.position = Vector3(1.05, t[3], 1.095 * sisi)
				l.rotation.y = 0.0 if sisi > 0 else PI
				n._badan.add_child(l)
		return n
	# Nama operator ditulis dari merek.json, di antara pintu tengah (sampai x 0,61) dan roda depan.
	for s: float in [1.0, -1.0]:
		for t: Array in [["operator", 1.2, 0.3, 1.42, Color("16489c")], ["slogan", 1.2, 0.11, 1.2, Color("6d7780")]]:
			var isi := DataGame.teks("{%s}" % t[0])
			var l := Perakit.tulis(isi.to_lower() if t[0] == "operator" else isi, t[1], t[2], t[4])
			l.shaded = true
			l.position = Vector3(1.42, t[3], 1.268 * s)
			l.rotation.y = 0.0 if s > 0 else PI
			n._badan.add_child(l)
	return n

static func mobil(ke: int) -> Armada:
	var d: Array = MOBIL[ke]
	if d[0] == "mikro":
		return mikro()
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

## Mobil bak penjual tahu bulat: wajan, tenda, pengeras suara, dan penjualnya di bak.
static func tahu_bulat() -> Armada:
	var n := Armada.new("pikap", "eeeeea")
	var p := Perakit.new()
	var merah := Color("d42a1e")
	var kuning := Color("ffc81f")
	for x: float in [-1.98, -0.2]:
		for z: float in [-0.74, 0.74]:
			p.batang(Vector3(x, 1.1, z), Vector3(x, 2.72, z), 0.04, Color("c9ced1"), 8)
	p.kotak(Vector3(-1.09, 2.72, 0), Vector3(2.0, 0.05, 1.66), kuning)
	for z: float in [-0.83, 0.83]:
		p.kotak(Vector3(-1.09, 2.42, z), Vector3(2.0, 0.34, 0.02), merah)
		p.kotak(Vector3(-1.09, 0.74, z), Vector3(1.8, 0.34, 0.02), kuning)
	p.kotak(Vector3(-2.08, 2.42, 0), Vector3(0.02, 0.34, 1.66), merah)
	# kompor, wajan, dan tahu yang sedang digoreng
	p.kotak(Vector3(-0.62, 0.8, 0), Vector3(0.7, 0.42, 1.0), Color("9aa1a5"))
	p.silinder(Vector3(-0.62, 1.22, 0), Vector3(-0.62, 1.4, 0), 0.2, 0.4, Color("2a2a2c"), 24)
	p.silinder(Vector3(-0.62, 1.36, 0), Vector3(-0.62, 1.365, 0), 0.37, 0.37, Color("c98a1c"), 24)
	for i in 26:
		var a := i * 2.4
		p.bola(Vector3(-0.62 + cos(a) * 0.063 * sqrt(i), 1.39, sin(a) * 0.063 * sqrt(i)), Vector3(0.042, 0.042, 0.042), Color("e8a93a"), 6, 8)
	# pengeras suara di atap kabin
	p.silinder(Vector3(0.45, 1.93, 0), Vector3(0.8, 1.97, 0), 0.05, 0.17, Color("e9e9e4"), 18)
	p.kotak(Vector3(0.4, 1.78, 0), Vector3(0.12, 0.15, 0.12), Color("5d666b"))
	var toa := SuaraKota._pemutar(9.0)
	toa.stream = SuaraKota.ambil("tahu_bulat", true)
	toa.volume_db = -10.0
	toa.max_distance = 60
	toa.autoplay = true
	toa.position = Vector3(0.8, 1.97, 0)
	n._badan.add_child(toa)
	n._badan.add_child(p.jadi())
	for s: float in [1.0, -1.0]:
		for t: Array in [["TAHU BULAT", 1.7, 0.27, 2.59, Color.WHITE], ["DIGORENG DADAKAN", 1.6, 0.2, 0.91, merah]]:
			var l := Perakit.tulis(t[0], t[1], t[2], t[4])
			l.position = Vector3(-1.09, t[3], 0.85 * s)
			l.rotation.y = 0.0 if s > 0 else PI
			n._badan.add_child(l)
	var belakang := Perakit.tulis("TAHU BULAT", 1.4, 0.27, Color.WHITE)
	belakang.position = Vector3(-2.1, 2.59, 0)
	belakang.rotation.y = -PI / 2
	n._badan.add_child(belakang)
	var seru := Perakit.tulis("\"Tahu bulat, digoreng dadakan! Anget-anget!\"", 3.4, 0.4, kuning)
	seru.outline_size = 16
	seru.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	seru.position.y = 3.15
	seru.visibility_range_end = 22
	n._badan.add_child(seru)
	var o := Orang.new("warga1")
	o.position = Vector3(-1.35, 0.78, 0)
	o.rotation.y = PI / 2
	n._badan.add_child(o)
	return n

static func motor(ke: int, penumpang := true) -> Armada:
	var d: Array = MOTOR[ke]
	var n := Armada.new(d[0], d[1])
	n._lentur = 0.7
	if penumpang:
		var ojol := d.size() > 2
		n.menawar = d.size() == 3
		n._naikkan("ojol" if ojol else str(Orang.WARGA[ke % Orang.WARGA.size()]), -0.3, 0.86, Orang.DUDUK_MOTOR, HIJAU if ojol else str(["1f2124", "e8e6e0", "8a2f2a", "2b6c9b"][ke % 4]))
		if d.size() > 3:
			n._naikkan(d[3], -0.66, 0.92, Orang.DUDUK_BONCENG, HIJAU)
	else:
		n._badan.rotation.x = 0.13  # bertumpu pada standar samping
	return n

func _naikkan(siapa: String, x: float, tinggi: float, pose: Dictionary, helm: String) -> Orang:
	var o := Orang.new(siapa, "", pose, tinggi)
	o.position.x = x
	o.rotation.y = PI / 2
	_badan.add_child(o)
	o.pakai_helm(_bahan_cat(helm))
	return o

## Ojek online yang sedang mengantar orang ini. Mengembalikan [motor, yang dibonceng].
static func ojek(siapa: String) -> Array:
	var n := motor(6)
	return [n, n._naikkan(siapa, -0.66, 0.92, Orang.DUDUK_BONCENG, HIJAU)]

## Dua daun melipat ke dalam seperti pintu bus, satu daun (angkot) menggeser ke belakang.
func buka_pintu(buka: bool, delta: float) -> void:
	var kini := move_toward(_buka, 1.0 if buka else 0.0, delta / 0.7)
	if kini == _buka:
		return
	_buka = kini
	if _pintu.size() == 1:
		_pintu[0].position.x = _engsel - 0.82 * _buka
		_pintu[0].position.z = _samping - 0.05 * minf(_buka * 5, 1)
		return
	for i in _pintu.size():
		_pintu[i].rotation.y = smoothstep(0, 1, _buka) * 1.45 * (1.0 if i == 0 else -1.0) * signf(_pintu[0].position.z)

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
