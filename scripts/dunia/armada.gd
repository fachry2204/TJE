class_name Armada
## Model kendaraan 3D, menghadap +x. Mesh dibuat sekali lalu dipakai bersama.

const BUS := ["sag_biru", "diesel", "sag_merah", "byd"]
const MOBIL := [["mpv", "5fb4d6", "taksi"], ["mpv", "1f2124"], ["mpv", "eeeeea"], ["suv", "1f2124"], ["suv", "f1f0ec"], ["suv", "7b1f1d"], ["kecil", "c33a26"], ["mpv", "b9bec2"], ["kecil", "e2b52c"], ["boks", "2f5f93"], ["angkot", "2a78c4"], ["angkot", "f1f1ec"]]
const MOTOR := [["b3261e", "2c3035", "e8e6e0", "3b4a63"], ["26282c", "2f8f4e", "2f8f4e", "26282c", "ojol"], ["e6e2d8", "56606a", "1f2124", "3b4a63"], ["2b6c9b", "8a2f2a", "c9ccce", "3a3430"], ["26282c", "b98a3a", "7b1f1d", "3b4a63"], ["8a8f94", "2f8f4e", "1f2124", "2c3035", "ojol"]]
const KACA := Color("263840")
const HITAM := Color("17181a")

static var _simpan: Dictionary = {}

static func _ambil(kunci: String, buat: Callable) -> Mesh:
	if not _simpan.has(kunci):
		_simpan[kunci] = buat.call()
	return _simpan[kunci]

static func _pasang(induk: Node3D, m: Mesh) -> void:
	var i := MeshInstance3D.new()
	i.mesh = m
	induk.add_child(i)

static func _roda(p: Perakit, x: float, z: float, r: float, tebal := 0.24) -> void:
	var s := signf(z)
	p.silinder(Vector3(x, r, z - s * tebal), Vector3(x, r, z), r, r, HITAM, 16)
	p.silinder(Vector3(x, r, z - s * 0.02), Vector3(x, r, z + s * 0.015), r * 0.62, r * 0.55, Color("a9afb3"), 12)
	p.silinder(Vector3(x, r, z), Vector3(x, r, z + s * 0.04), r * 0.2, r * 0.18, Color("4a4f53"), 8)

# ---------- Bus 12 x 2,5 m ----------

static func bus(jenis: String) -> Node3D:
	var n := Node3D.new()
	_pasang(n, _ambil("bus_" + jenis, _badan_bus.bind(jenis)))
	_pasang(n, _ambil("bus_bagian_" + jenis, _bagian_bus.bind(jenis)))
	# Nama operator ditulis dari merek.json, di bawah kaca dekat roda depan.
	for s: float in [1.0, -1.0]:
		for t: Array in [["operator", 1.55, 0.36, 1.42, Color("16489c")], ["slogan", 1.5, 0.13, 1.17, Color("6d7780")]]:
			var isi := DataGame.teks("{%s}" % t[0])
			var l := Perakit.tulis(isi.to_lower() if t[0] == "operator" else isi, t[1], t[2], t[4])
			l.position = Vector3(1.35 if jenis != "diesel" else 1.2, t[3], 1.262 * s)
			l.rotation.y = 0.0 if s > 0 else PI
			n.add_child(l)
	return n

static func _badan_bus(jenis: String) -> Mesh:
	var p := Perakit.new()
	var b := 0.32
	var a := 3.12
	var bahu := 2.93  # garis atas dinding; di atasnya atap melengkung ke dalam
	var uv := func(x: float, y: float, w: float, h: float) -> Rect2: return Rect2(x / 480, y / 340, w / 480, h / 340)
	var v := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
	var hb := (a - bahu) / (a - b) * 112
	var X := 6.0
	var xd := 5.88  # kaca depan sedikit rebah
	var put := Color.WHITE
	# sisi kanan (+z) dan kiri (-z)
	p.segi4(v.call(-X, bahu, 1.25), v.call(xd, bahu, 1.25), v.call(X, b, 1.25), v.call(-X, b, 1.25), put, uv.call(0, hb, 480, 112 - hb))
	p.segi4(v.call(-X + .1, a, 1.08), v.call(xd - .1, a, 1.08), v.call(xd, bahu, 1.25), v.call(-X, bahu, 1.25), put, uv.call(0, 0, 480, hb))
	p.segi4(v.call(xd, bahu, -1.25), v.call(-X, bahu, -1.25), v.call(-X, b, -1.25), v.call(X, b, -1.25), put, uv.call(0, 114 + hb, 480, 112 - hb))
	p.segi4(v.call(xd - .1, a, -1.08), v.call(-X + .1, a, -1.08), v.call(-X, bahu, -1.25), v.call(xd, bahu, -1.25), put, uv.call(0, 114, 480, hb))
	# muka dan buritan
	var ym := 1.35
	var hm := (a - ym) / (a - b) * 112
	p.segi4(v.call(X, ym, 1.25), v.call(X, ym, -1.25), v.call(X, b, -1.25), v.call(X, b, 1.25), put, uv.call(0, 228 + hm, 100, 112 - hm))
	p.segi4(v.call(xd, bahu, 1.25), v.call(xd, bahu, -1.25), v.call(X, ym, -1.25), v.call(X, ym, 1.25), put, uv.call(0, 228 + hb, 100, hm - hb))
	p.segi4(v.call(xd - .1, a, 1.08), v.call(xd - .1, a, -1.08), v.call(xd, bahu, -1.25), v.call(xd, bahu, 1.25), put, uv.call(7, 228, 86, hb))
	p.segi4(v.call(-X, bahu, -1.25), v.call(-X, bahu, 1.25), v.call(-X, b, 1.25), v.call(-X, b, -1.25), put, uv.call(110, 228 + hb, 100, 112 - hb))
	p.segi4(v.call(-X + .1, a, -1.08), v.call(-X + .1, a, 1.08), v.call(-X, bahu, 1.25), v.call(-X, bahu, -1.25), put, uv.call(117, 228, 86, hb))
	# atap: ujung depan berwarna, tengah putih
	p.segi4(v.call(-X + .1, a, -1.08), v.call(4.4, a, -1.08), v.call(4.4, a, 1.08), v.call(-X + .1, a, 1.08), put, uv.call(230, 240, 40, 80))
	p.segi4(v.call(4.4, a, -1.08), v.call(xd - .1, a, -1.08), v.call(xd - .1, a, 1.08), v.call(4.4, a, 1.08), put, uv.call(300, 240, 40, 80))
	p.segi4(v.call(-X, b, 1.25), v.call(X, b, 1.25), v.call(X, b, -1.25), v.call(-X, b, -1.25), Color("222222"), uv.call(230, 240, 40, 80))
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://aset/gambar/bus_%s.png" % jenis)
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.35
	m.metallic_specular = 0.4
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return p.mesh(m)

static func _bagian_bus(jenis: String) -> Mesh:
	var p := Perakit.new()
	for x: float in [-3.55, 2.65]:
		for z: float in [1.24, -1.24]:
			_roda(p, x, z, 0.49, 0.3)
	var putih := Color("eef0f0")
	if jenis == "diesel":
		p.kotak(Vector3(-1.2, 3.12, 0), Vector3(2.7, 0.24, 1.6), Color("d9d4c6"))
	else: # kotak baterai dan AC di atap bus listrik
		p.kotak(Vector3(-3.6, 3.12, 0), Vector3(2.6, 0.3, 1.8), putih)
		p.kotak(Vector3(0.2, 3.12, 0), Vector3(3.4, 0.24, 1.7), putih)
		for i in 9:
			p.kotak(Vector3(-4.6 + i * 0.25, 3.3, 0.905), Vector3(0.14, 0.07, 0.02), Color("6d7276"))
			p.kotak(Vector3(-4.6 + i * 0.25, 3.3, -0.905), Vector3(0.14, 0.07, 0.02), Color("6d7276"))
	# spion gantung khas bus: tangkai dari atas kaca depan
	for s: float in [1.0, -1.0]:
		p.batang(Vector3(5.8, 2.75, 1.2 * s), Vector3(6.3, 2.72, 1.4 * s), 0.05, HITAM)
		p.batang(Vector3(6.3, 2.74, 1.4 * s), Vector3(6.3, 2.45, 1.4 * s), 0.05, HITAM)
		p.kotak(Vector3(6.3, 1.95, 1.4 * s), Vector3(0.12, 0.52, 0.24), HITAM)
	p.kotak(Vector3(5.98, 0.28, 0), Vector3(0.14, 0.2, 2.44), Color("2a2c2f"))
	return p.mesh(Perakit.kilap)

# ---------- Mobil ----------

static func mobil(ke: int) -> Node3D:
	var n := Node3D.new()
	_pasang(n, _ambil("mobil_%d" % ke, _badan_mobil.bind(ke)))
	return n

static func _badan_mobil(ke: int) -> Mesh:
	var d: Array = MOBIL[ke]
	var c := Color(str(d[1]))
	var p := Perakit.new()
	# [profil badan, profil kaca, setengah lebar]
	var bentuk: Dictionary = {
		"mpv": [[[-2.2, .3], [-2.24, .95], [1.15, 1.0], [2.05, .82], [2.2, .6], [2.18, .3]], [[-2.2, .95], [-1.98, 1.68], [.45, 1.7], [1.3, 1.0]], .86],
		"suv": [[[-2.25, .42], [-2.3, 1.06], [1.0, 1.1], [2.1, 1.0], [2.25, .72], [2.22, .42]], [[-2.22, 1.05], [-1.95, 1.8], [.35, 1.82], [1.1, 1.09]], .92],
		"kecil": [[[-1.8, .28], [-1.85, .88], [.95, .92], [1.72, .76], [1.85, .56], [1.82, .28]], [[-1.75, .88], [-1.3, 1.48], [.3, 1.5], [1.05, .91]], .8],
		"angkot": [[[-2.0, .32], [-2.05, 1.0], [1.55, 1.02], [2.0, .85], [2.08, .6], [2.05, .32]], [[-2.03, 1.0], [-1.95, 1.8], [1.05, 1.84], [1.68, 1.0]], .82],
		"boks": [[[-2.3, .45], [-2.3, .85], [1.0, .85], [1.05, 1.2], [2.2, 1.12], [2.32, .8], [2.3, .45]], [[1.05, 1.15], [1.08, 1.95], [1.75, 1.97], [2.2, 1.12]], .88]}
	var b: Array = bentuk[d[0]]
	var w: float = b[2]
	var titik := func(a: Array) -> PackedVector2Array: return PackedVector2Array(a.map(func(t: Array) -> Vector2: return Vector2(t[0], t[1])))
	p.prisma(titik.call(b[0]), [w], c)
	var kaca: PackedVector2Array = titik.call(b[1])
	var atas := w - 0.16
	p.prisma(kaca, [w - .03, atas, atas, w - .03], KACA, [KACA, c, KACA, c])
	# rangka jendela: tiang dan bibir atap sewarna badan
	for s: float in [1.0, -1.0]:
		for i in ([kaca[0], kaca[1], Vector2(-.75, 0), Vector2(.12, 0)] as Array).size():
			if i == 1:
				continue
			var x0: float = [kaca[0].x + .06, 0.0, -.75, .1][i]
			var x1: float = [kaca[1].x + .06, 0.0, -.72, .06][i]
			if d[0] == "boks":
				x0 = 1.12
				x1 = 1.14
			p.batang(Vector3(x0, kaca[0].y, (w - .02) * s), Vector3(x1, kaca[1].y, atas * s), .09, c)
		p.batang(Vector3(kaca[1].x, kaca[1].y, atas * s), Vector3(kaca[2].x, kaca[2].y, atas * s), .09, c)
		p.batang(Vector3(kaca[2].x, kaca[2].y, atas * s), Vector3(kaca[3].x, kaca[3].y, (w - .02) * s), .08, c)
		p.kotak(Vector3(kaca[3].x - .35, kaca[3].y, (w + .1) * s), Vector3(.14, .16, .2), c)
		p.kotak(Vector3(-.4, b[0][1][1] - .16, (w + .01) * s), Vector3(.18, .035, .02), HITAM)
	var ujung: float = b[0][b[0].size() - 2][0]
	var yl: float = b[0][b[0].size() - 2][1]
	for s: float in [1.0, -1.0]:
		p.kotak(Vector3(ujung - .07, yl - .04, (w - .22) * s), Vector3(.2, .16, .36), Color("fff4d8"))
		p.kotak(Vector3(b[0][1][0] + .05, b[0][1][1] - .3, (w - .13) * s), Vector3(.14, .28, .2), Color("c8261c"))
	p.kotak(Vector3(ujung - .06, .42, 0), Vector3(.18, .2, w * 1.0), HITAM)
	p.kotak(Vector3(ujung + .02, .36, 0), Vector3(.06, .12, .44), Color("eceae2"))
	p.kotak(Vector3(b[0][1][0] - .02, .5, 0), Vector3(.06, .12, .44), Color("eceae2"))
	var r := .36 if d[0] == "suv" else .32
	for x: float in [b[0][0][0] + .78, ujung - .78]:
		for z: float in [w + .02, -w - .02]:
			_roda(p, x, z, r)
	if d[0] == "angkot":
		for s: float in [1.0, -1.0]:
			for q: Array in ([[.7, "2f9a56"], [.55, "d8322a"]] if ke == 11 else [[.62, "f3f3ee"]]):
				p.kotak(Vector3(-.02, q[0], (w + .005) * s), Vector3(3.9, .13, .02), Color(str(q[1])))
	if d[0] == "boks":
		p.kotak(Vector3(-.7, .85, 0), Vector3(3.2, 1.75, 1.9), Color("e9e6dd"))
	if d.size() > 2:
		p.kotak(Vector3(-.5, 1.7, 0), Vector3(.22, .16, .6), Color("fff3c0"))
	return p.mesh(Perakit.kilap)

# ---------- Motor ----------

static func motor(ke: int, orang := true) -> Node3D:
	var n := Node3D.new()
	_pasang(n, _ambil("motor_%d_%s" % [ke, orang], _badan_motor.bind(ke, orang)))
	return n

static func _badan_motor(ke: int, orang: bool) -> Mesh:
	var d: Array = MOTOR[ke]
	var c := Color(str(d[0]))
	var p := Perakit.new()
	for x: float in [-.62, .62]:
		p.silinder(Vector3(x, .29, -.05), Vector3(x, .29, .05), .29, .29, HITAM, 14)
		p.silinder(Vector3(x, .29, -.06), Vector3(x, .29, .06), .17, .17, Color("8f959a"), 10)
	p.prisma(PackedVector2Array([Vector2(-.85, .62), Vector2(-.3, .7), Vector2(-.05, .36), Vector2(.28, .36), Vector2(.36, .9), Vector2(.5, .92), Vector2(.52, .3), Vector2(-.4, .26)]), [.13], c)
	p.kotak(Vector3(-.42, .7, 0), Vector3(.75, .1, .24), Color("222222"))
	p.batang(Vector3(.62, .29, .07), Vector3(.42, .98, .03), .05, Color("9aa0a4"))
	p.batang(Vector3(.38, 1.0, -.32), Vector3(.38, 1.0, .32), .045, HITAM)
	p.kotak(Vector3(.5, .82, 0), Vector3(.1, .13, .2), Color("fff3c4"))
	p.kotak(Vector3(-.88, .6, 0), Vector3(.06, .09, .16), Color("d8362a"))
	for s: float in [1.0, -1.0]:
		p.batang(Vector3(.38, 1.0, .24 * s), Vector3(.34, 1.17, .3 * s), .02, HITAM)
		p.kotak(Vector3(.34, 1.15, .32 * s), Vector3(.03, .08, .12), HITAM)
	if d.size() > 4:
		p.kotak(Vector3(-.78, .82, 0), Vector3(.42, .42, .44), Color("2f8f4e"))
		p.kotak(Vector3(-.78, 1.2, 0), Vector3(.44, .06, .46), Color("256f3d"))
	if orang:
		var baju := Color(str(d[1]))
		var celana := Color(str(d[3]))
		p.silinder(Vector3(-.28, .78, 0), Vector3(-.2, 1.12, 0), .16, .19, baju)
		p.silinder(Vector3(-.2, 1.12, 0), Vector3(-.16, 1.34, 0), .19, .1, baju)
		for s: float in [1.0, -1.0]:
			p.batang(Vector3(-.28, .82, .1 * s), Vector3(.14, .76, .17 * s), .16, celana, 8)
			p.batang(Vector3(.14, .78, .17 * s), Vector3(.1, .4, .17 * s), .13, celana, 8)
			p.kotak(Vector3(.16, .32, .17 * s), Vector3(.26, .09, .1), Color("2a2320"))
			p.batang(Vector3(-.17, 1.28, .19 * s), Vector3(.05, 1.06, .27 * s), .11, baju, 8)
			p.batang(Vector3(.05, 1.06, .27 * s), Vector3(.36, 1.03, .25 * s), .09, baju, 8)
		p.bola(Vector3(-.12, 1.52, 0), Vector3(.17, .18, .16), Color(str(d[2])), 8, 12)
		p.bola(Vector3(-.03, 1.5, 0), Vector3(.1, .08, .12), Color("1f262b"), 6, 10)
	return p.mesh(Perakit.kilap)
