class_name Kota
extends Node3D
## Lingkungan 3D sekitar halte: tanah, gedung, halte barat, pohon, kabel, langit, dan lampu.
## Letak dalam piksel peta (1 m = 40 px). Daftar gedung dan papan dari data/papan.json, nama dari data/merek.json.

const M := 1.0 / Lahan.METER
const TINGKAT := 1.3  ## gambar fasad lebih pendek dari aslinya, jadi ditinggikan
const LANTAI := 1.0  ## tinggi lantai peron
## [jam, warna langit atas, cakrawala, warna matahari, kuat matahari, kuat cahaya sekitar, lampu]
const LANGIT := [
	[5.0, Color("1a2340"), Color("4a4a66"), Color("8fa3d8"), 0.22, 0.4, 1.0], [5.8, Color("4f6a9a"), Color("e0b49c"), Color("ffcfa8"), 0.45, 0.45, 0.6],
	[6.6, Color("6b9fce"), Color("ecdcc8"), Color("ffe4c4"), 0.75, 0.48, 0.0], [9.0, Color("5f9fd8"), Color("d5e2e8"), Color("fff4e4"), 0.95, 0.5, 0.0],
	[12.0, Color("5a9bd8"), Color("dbe6ea"), Color("fffaf2"), 1.0, 0.52, 0.0], [15.5, Color("6aa2d2"), Color("e6e0d2"), Color("fff0d8"), 0.95, 0.5, 0.0],
	[17.4, Color("5d6fa0"), Color("eaa878"), Color("ffbf8a"), 0.72, 0.45, 0.15], [18.4, Color("2c3560"), Color("a07478"), Color("9a86c0"), 0.35, 0.42, 0.85],
	[19.5, Color("10162e"), Color("2f3860"), Color("8fa3d8"), 0.24, 0.5, 1.0], [22.0, Color("0b1024"), Color("262e52"), Color("8298d0"), 0.22, 0.48, 1.0]]

var _matahari := DirectionalLight3D.new()
var _langit := ProceduralSkyMaterial.new()
var _env := Environment.new()
var _menyala: Array[StandardMaterial3D] = []
var _lampu: Array[OmniLight3D] = []
var _huruf := Node3D.new()
var _acak := RandomNumberGenerator.new()

func _ready() -> void:
	_acak.seed = 13
	_cahaya()
	_tanah()
	_utara()
	_selatan()
	_halte()
	_lorong()
	_warung()
	_jalanan()
	set_jam(8.0)

## Huruf di atap selalu terbaca dari sisi kamera, seperti dua muka papan aslinya.
func _process(_delta: float) -> void:
	var k := get_viewport().get_camera_3d()
	if k:
		_huruf.rotation.y = 0.0 if k.global_position.z > _huruf.position.z else PI

static func di(x: float, y: float, tinggi := 0.0) -> Vector3:
	return Vector3(x * M, tinggi, y * M)

func _pasang(p: Perakit, m: Material = Perakit.polos, bayangan := true) -> MeshInstance3D:
	var i := p.jadi(m)
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bayangan else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)
	return i

static func _gambar(nama: String, malam := "") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://aset/gambar/%s.png" % nama)
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	m.metallic_specular = 0.2
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if malam != "":
		m.emission_enabled = true
		m.emission_texture = load("res://aset/gambar/%s.png" % malam)
		m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	return m

func _tulis(kunci: String, p: Vector3, w: float, h: float, warna: Color, putar := 0.0) -> Label3D:
	var l := Perakit.tulis(DataGame.teks("{%s}" % kunci), w, h, warna)
	l.position = p
	l.rotation.y = putar
	add_child(l)
	return l

func _lampu_di(p: Vector3, jarak: float, kuat := 1.6, warna := Color("ffc987")) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.omni_range = jarak
	l.light_color = warna
	l.set_meta("kuat", kuat)
	_lampu.append(l)
	add_child(l)

# ---------- Langit ----------

func _cahaya() -> void:
	_langit.ground_bottom_color = Color("6c685f")
	_langit.sun_angle_max = 4.0
	var sky := Sky.new()
	sky.sky_material = _langit
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_env.fog_enabled = true
	_env.fog_density = 0.0035
	_env.fog_sky_affect = 0.0
	var w := WorldEnvironment.new()
	w.environment = _env
	add_child(w)
	_matahari.shadow_enabled = true
	_matahari.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_matahari.directional_shadow_max_distance = 60
	_matahari.shadow_opacity = 0.75
	_matahari.shadow_bias = 0.06
	add_child(_matahari)

func set_jam(jam: float) -> void:
	for i in LANGIT.size() - 1:
		if jam <= float(LANGIT[i + 1][0]) or i == LANGIT.size() - 2:
			var a: Array = LANGIT[i]
			var b: Array = LANGIT[i + 1]
			var t := clampf(inverse_lerp(float(a[0]), float(b[0]), jam), 0, 1)
			var cakrawala := (a[2] as Color).lerp(b[2], t)
			_langit.sky_top_color = (a[1] as Color).lerp(b[1], t)
			_langit.sky_horizon_color = cakrawala
			_langit.ground_horizon_color = cakrawala
			_env.fog_light_color = cakrawala
			_env.ambient_light_color = cakrawala.lerp(Color.WHITE, 0.35)
			_env.ambient_light_energy = lerpf(a[5], b[5], t)
			_matahari.light_color = (a[3] as Color).lerp(b[3], t)
			_matahari.light_energy = lerpf(a[4], b[4], t)
			var malam := lerpf(a[6], b[6], t)
			for m in _menyala:
				m.emission_energy_multiplier = malam * 1.1
			for l in _lampu:
				l.visible = malam > 0.02
				l.light_energy = float(l.get_meta("kuat")) * malam
			break
	# Matahari dari selatan supaya sisi yang dilihat kamera terang; pagi dari timur, sore dari barat.
	_matahari.rotation = Vector3(deg_to_rad(-52), deg_to_rad(clampf((12.0 - jam) * 9.0, -55, 55)), 0)

# ---------- Tanah ----------

func _tanah() -> void:
	const PETAK := [[0, 450, 0.15], [450, 730, 0.0], [730, 925, 0.15], [925, 1205, 0.0], [1205, 2080, 0.15]]
	for i in 2:
		var p := Perakit.new()
		for t: Array in PETAK:
			var a := di(i * 2000, t[0], t[2])
			var b := di((i + 1) * 2000, t[1], t[2])
			p.segi4(a, Vector3(b.x, a.y, a.z), b, Vector3(a.x, a.y, b.z), Color.WHITE, Rect2(0, t[0] / 2080.0, 1, (t[1] - t[0]) / 2080.0))
		for y: float in [450, 730, 925, 1205]:
			var a := di(i * 2000, y, 0.15)
			var b := di((i + 1) * 2000, y, 0.15)
			var turun := Vector3(0, -0.15, 0)
			var uv := Rect2(0, (y - 8 if y in [450.0, 925.0] else y + 2) / 2080.0, 1, 4 / 2080.0)
			if y in [450.0, 925.0]:
				p.segi4(a, b, b + turun, a + turun, Color.WHITE, uv)
			else:
				p.segi4(b, a, a + turun, b + turun, Color.WHITE, uv)
		var m := _pasang(p, _gambar("tanah_%d" % i), false)
		# Jalan diteruskan di luar batas main.
		for geser: float in ([100.0] if i == 0 else [-100.0]):
			var s := MeshInstance3D.new()
			s.mesh = m.mesh
			s.position.x = geser
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(s)
	var q := Perakit.new()
	q.kotak(Vector3(50, -0.3, 20), Vector3(500, 0.2, 400), Color("8a867b"))
	for i in 90:
		var t := _acak.randf_range(5, 13) * (1.6 if i % 11 == 0 else 1.0)
		var c := Color(["b5a797", "a89a8c", "c4b9a8", "9b8f86", "8f8d8c", "b98a72"][i % 6])
		var letak := Vector3(-70 + i * 2.7, 0, _acak.randf_range(-48, -9))
		q.kotak(letak, Vector3(_acak.randf_range(5, 10), t, 8), c)
		q.kotak(letak + Vector3(0, t, 0), Vector3(_acak.randf_range(4, 7), 0.5, 6), c.darkened(0.25))
	_pasang(q, Perakit.polos, false)

# ---------- Sisi utara ----------

func _utara() -> void:
	var data: Dictionary = DataGame.ambil("papan")
	var bagian := [Perakit.new(), Perakit.new()]
	var atap := Perakit.new()
	# Fasad dipotong di x = 2000 karena gambarnya dua lembar.
	var muka := func(x0: float, x1: float, y0: float, y1: float, dasar: float, z: float) -> void:
		for i in 2:
			var a := maxf(x0, i * 2000)
			var b := minf(x1, (i + 1) * 2000)
			if b > a:
				var atas := (dasar - y0) * M * TINGKAT + 0.15
				var bawah := (dasar - y1) * M * TINGKAT + 0.15
				bagian[i].segi4(Vector3(a * M, atas, z), Vector3(b * M, atas, z), Vector3(b * M, bawah, z), Vector3(a * M, bawah, z), Color.WHITE, Rect2((a - i * 2000) / 2000, y0 / 372, (b - a) / 2000, (y1 - y0) / 372))
	# Dinding samping memakai satu kolom piksel dari tepi fasad, jadi warnanya selalu cocok.
	var samping := func(x: float, kolom: float, kanan: bool, y0: float, y1: float, dasar: float, z0: float, z1: float) -> void:
		var i := 0 if kolom < 2000 else 1
		var atas := (dasar - y0) * M * TINGKAT + 0.15
		var bawah := (dasar - y1) * M * TINGKAT + 0.15
		var uv := Rect2((kolom - i * 2000) / 2000, y0 / 372, 0.0002, (y1 - y0) / 372)
		var c := Color(0.86, 0.86, 0.86)
		if kanan:
			bagian[i].segi4(Vector3(x * M, atas, z1), Vector3(x * M, atas, z0), Vector3(x * M, bawah, z0), Vector3(x * M, bawah, z1), c, uv)
		else:
			bagian[i].segi4(Vector3(x * M, atas, z0), Vector3(x * M, atas, z1), Vector3(x * M, bawah, z1), Vector3(x * M, bawah, z0), c, uv)
	var gedung_di := func(x: float) -> Dictionary:
		for g: Dictionary in data["gedung"]:
			if x >= g["x"] and x < g["x"] + g["w"]:
				return g
		return {}
	for g: Dictionary in data["gedung"]:
		var x: float = g["x"]
		var x1: float = x + g["w"]
		var z: float = g["muka"] * M
		var zb: float = z - g["d"] * M
		muka.call(x, x1, g["atas"], g["bawah"], g["bawah"], z)
		samping.call(x, x + 3, false, g["atas"], g["bawah"], g["bawah"], zb, z)
		samping.call(x1, x1 - 4, true, g["atas"], g["bawah"], g["bawah"], zb, z)
		var t: float = (g["bawah"] - g["atas"]) * M * TINGKAT + 0.15
		var w: float = (x1 - x) * M
		var tengah := Vector3((x + x1) / 2 * M, t, (z + zb) / 2)
		atap.kotak(tengah - Vector3(0, 0.05, 0), Vector3(w, 0.1, z - zb), Color("8d8a83"))
		atap.kotak(Vector3(tengah.x, t, z - 0.1), Vector3(w + 0.06, 0.35, 0.25), Color("c9c2b4"))
		if g["d"] > 100:
			atap.silinder(tengah + Vector3(w * 0.2, 0.7, -1), tengah + Vector3(w * 0.2, 1.9, -1), 0.55, 0.55, Color(["e07a2a", "2f5fb0", "d9d9d4"][int(x) % 3]), 12)
			atap.kotak(tengah + Vector3(w * 0.2, 0, -1), Vector3(1.1, 0.7, 1.1), Color("6d6a64"))
			atap.kotak(tengah + Vector3(-w * 0.25, 0, 1), Vector3(0.9, 0.7, 0.5), Color("dcdedd"))
	for t: Dictionary in data["tonjol"]:
		var g: Dictionary = gedung_di.call(t["x"] + t["w"] / 2)
		if g.is_empty():
			continue
		var z: float = g["muka"] * M
		var zd: float = z + t["d"] * M
		var y0: float = t["y"]
		var y1: float = y0 + t["h"]
		var x: float = t["x"]
		var x1: float = x + t["w"]
		muka.call(x, x1, y0, y1, g["bawah"], zd)
		samping.call(x, x + 2, false, y0, y1, g["bawah"], z, zd)
		samping.call(x1, x1 - 3, true, y0, y1, g["bawah"], z, zd)
		var ta: float = (g["bawah"] - y0) * M * TINGKAT + 0.15
		atap.kotak(Vector3((x + x1) / 2 * M, ta - 0.03, (z + zd) / 2), Vector3((x1 - x) * M, 0.05, zd - z), Color("b9b5ab"))
	for i in 2:
		var bahan := _gambar("fasad_%d" % i, "fasad_malam_%d" % i)
		_menyala.append(bahan)
		var m := _pasang(bagian[i], bahan)
		var s := MeshInstance3D.new()
		s.mesh = m.mesh
		s.position.x = 100.0 if i == 0 else -100.0
		add_child(s)
	_pasang(atap)
	for p: Dictionary in data["papan"]:
		var g: Dictionary = gedung_di.call(p["x"] + p["w"] / 2)
		var maju := 0.27
		if p["kunci"] == "warkop":
			maju = 58 * M + 0.02
		_tulis(p["kunci"], Vector3((p["x"] + p["w"] / 2) * M, (g["bawah"] - p["y"] - p["h"] / 2) * M * TINGKAT + 0.15, g["muka"] * M + maju), p["w"] * M * 0.92, p["h"] * M * TINGKAT * 0.95, Color(str(p["warna"])))
	_kantor()

## Kantor band: neon box studio di lantai 3 dan band di lantai 2, warkop di lantai dasar.
func _kantor() -> void:
	_neon_box("studio", "logo_studio", di(3290, 220, 9.0), Vector2(3.9, 1.95), 0.45)
	_neon_box("kantor", "logo_kantor", di(3290, 246, 6.1), Vector2(4.3, 0.98), 0.45)
	var p := Perakit.new()
	# kursi plastik dan meja warkop di teras
	for i in 3:
		var x := 3222.0 + i * 58
		p.kotak(di(x, 306, 0.85), Vector3(0.9, 0.05, 0.6), Color("8a5a34"))
		p.kotak(di(x, 306, 0.15), Vector3(0.1, 0.7, 0.1), Color("4a3524"))
		for s: float in [-1, 1]:
			p.silinder(di(x + s * 27, 308, 0.15), di(x + s * 27, 308, 0.6), 0.2, 0.15, Color(["d8362a", "2f6fb5", "2f9a66"][i]), 8)
		p.silinder(di(x - 4, 304, 0.9), di(x - 4, 304, 1.02), 0.04, 0.05, Color("5a3018"), 8)
		p.silinder(di(x + 6, 308, 0.9), di(x + 6, 308, 1.0), 0.05, 0.05, Color("e8e4d8"), 8)
	_pasang(p)
	_lampu_di(di(3290, 330, 3.0), 9, 1.7)

func _neon_box(kunci: String, logo: String, pusat: Vector3, ukuran: Vector2, tebal: float) -> void:
	var p := Perakit.new()
	p.kotak(pusat - Vector3(0, ukuran.y / 2 + 0.06, 0), Vector3(ukuran.x + 0.12, ukuran.y + 0.12, tebal - 0.04), Color("2b2d31"))
	for s: float in [-1, 1]:
		p.batang(pusat + Vector3(ukuran.x * 0.35 * s, 0, -tebal), pusat + Vector3(ukuran.x * 0.35 * s, 0, 0), 0.08, Color("2b2d31"))
	_pasang(p)
	var muka := Perakit.new()
	muka.kotak(pusat - Vector3(0, ukuran.y / 2, 0), Vector3(ukuran.x, ukuran.y, tebal), Color.WHITE)
	var putih := StandardMaterial3D.new()
	putih.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	putih.albedo_color = Color("fffdf6")
	_pasang(muka, putih)
	var berkas := DataGame.teks("{%s}" % logo)
	var depan := pusat + Vector3(0, 0, tebal / 2 + 0.01)
	if berkas == "":
		_tulis(kunci, depan, ukuran.x * 0.9, ukuran.y * 0.8, Color("9a1b22"))
		return
	var gambar: Texture2D = load(berkas)
	var s := Sprite3D.new()
	s.texture = gambar
	s.pixel_size = minf(ukuran.x * 0.92 / gambar.get_width(), ukuran.y * 0.86 / gambar.get_height())
	s.shaded = false
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	s.position = depan
	add_child(s)

# ---------- Sisi selatan (menghadap utara) ----------

func _selatan() -> void:
	var badan := Perakit.new()
	for d: Array in [
		["apartemen", 2050.0, 1480.0, 2240.0, 620.0, 50.0 / 570, 18.0, Color("e6dcc8"), 50.0],
		["hotel", 0.0, 330.0, 2080.0, 574.0, 1.0 / 26, 12.0, Color("ece5d4"), 0.0],
		["showroom", 400.0, 1080.0, 2000.0, 330.0, 1.0 / 38, 14.0, Color("c9cdce"), 0.0]]:
		var z: float = d[3] * M
		var x0: float = d[1] * M
		var x1: float = (d[1] + d[2]) * M
		var t: float = d[4] * d[5]
		var p := Perakit.new()
		p.segi4(Vector3(x1, t + .15, z), Vector3(x0, t + .15, z), Vector3(x0, .15, z), Vector3(x1, .15, z), Color.WHITE, Rect2(0, 0, 1, 1))
		var b := _gambar(d[0], d[0] + "_malam" if d[0] != "showroom" else "")
		b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		if d[0] != "showroom":
			_menyala.append(b)
		_pasang(p, b, false)
		badan.kotak(Vector3((x0 + x1) / 2, 0.15, z + d[6] / 2 + 0.03), Vector3(x1 - x0, t - d[8] * d[5], d[6]), d[7])
	_tulis("dealer", di(940, 1998, 5.1), 9, 2.2, Color("d8232a"), PI)
	_tulis("apartemen", di(2790, 2238, 47.5), 16, 3, Color("7a2f1d"), PI)
	_tulis("hotel", di(165, 2078, 21.0), 7, 1.1, Color("8a5a2b"), PI)
	# minimarket kecil di selatan
	badan.kotak(di(1760, 2090, 0.15), Vector3(9, 4, 6), Color("e6e6e2"))
	badan.kotak(di(1760, 1968, 3.0), Vector3(9.1, 1.0, 0.2), Color.WHITE)
	for i in 3:
		badan.kotak(di(1760, 1967, 2.7 + i * 0.12), Vector3(9.12, 0.12, 0.2), Color(["d5281e", "f2c21a", "1f4fa0"][i]))
	badan.kotak(di(1760, 1968, 0.3), Vector3(8, 2.3, 0.1), Color("35525f"))
	_tulis("minimarket_a", di(1760, 1963, 3.55), 6, 0.7, Color("1f4fa0"), PI)
	# pagar tepi jalan, bukaan di gerbang dealer dan apartemen
	for i in 200:
		var x := i * 20.0
		if (x > 860 and x < 1060) or (x > 2190 and x < 2410):
			continue
		badan.kotak(di(x, 1296, 0.15), Vector3(0.05, 1.1, 0.05), Color("23272a"))
	for r: Array in [[0, 860], [1060, 2190], [2410, 4000]]:
		for t: float in [0.35, 1.15]:
			badan.kotak(di((r[0] + r[1]) / 2.0, 1296, t), Vector3((r[1] - r[0]) * M, 0.05, 0.05), Color("23272a"))
	for d: Array in [["dealer", 1130, "ffffff", "c8102e"], ["apartemen", 2470, "7a2f1d", "fff3dc"], ["hotel", 260, "2a2320", "f0c96b"]]:
		badan.kotak(di(d[1], 1880, 0.15), Vector3(0.3, 5.5, 0.3), Color("7d8386"))
		badan.kotak(di(d[1], 1880, 5.5), Vector3(4.4, 1.5, 0.3), Color(str(d[2])))
		_tulis(d[0], di(d[1], 1873, 6.25), 3.9, 0.9, Color(str(d[3])), PI)
	_pasang(badan)
	for i in 13:
		_kendaraan(Armada.mobil([1, 2, 3, 4, 5, 6, 7, 8][i % 8]), 1600 + i * 176, 1510, PI / 2 if i % 3 else -PI / 2)
	for i in 6:
		_kendaraan(Armada.mobil([2, 4, 5][i % 3]), 480 + i * 170, 1800, -PI / 2)

func _kendaraan(n: Node3D, x: float, y: float, putar: float) -> void:
	n.position = di(x, y, 0.15)
	n.rotation.y = putar
	add_child(n)

# ---------- Halte barat ----------

func _halte() -> void:
	const ABU := Color("6f7178")
	const TUA := Color("4c4e55")
	const PUTIH := Color("e3e6e6")
	const BIRU := Color("1f78d1")
	const RUAS := 2.175  ## pintu halte pas dengan pintu bus yang berhenti di Lalin.HALTE_X
	var x0 := Lalin.HALTE_X * M - RUAS * 4.5
	var x1 := x0 + RUAS * 11
	var z0 := 18.4
	var z1 := 22.98
	var tengah := (x0 + x1) / 2
	var zt := (z0 + z1) / 2
	var p := Perakit.new()
	var kaca := Perakit.new()
	p.kotak(Vector3(tengah, 0.1, zt), Vector3(x1 - x0, LANTAI - 0.1, z1 - z0), Color("6a6c71"))
	p.kotak(Vector3(tengah, LANTAI - 0.06, zt), Vector3(x1 - x0 + 0.1, 0.08, z1 - z0 + 0.1), Color("a9a59a"))
	p.kotak(Vector3(tengah, LANTAI + 0.02, zt), Vector3(x1 - x0 - 1, 0.012, 0.3), Color("d9a92c"))
	for sisi: float in [-1.0, 1.0]:
		var z := z0 if sisi < 0 else z1
		for i in 12:
			p.kotak(Vector3(x0 + i * RUAS, 0.2, z), Vector3(0.2, 4.2, 0.2), ABU)
		for i in 11:
			var a := x0 + i * RUAS + 0.1
			var c := a + RUAS / 2 - 0.1
			var w := RUAS - 0.2
			# jalusi di atas semua ruas
			p.kotak(Vector3(c, LANTAI + 2.45, z), Vector3(w, 0.75, 0.06), Color("3f4146"))
			for k in 4:
				p.kotak(Vector3(c, LANTAI + 2.5 + k * 0.18, z + 0.05 * sisi), Vector3(w, 0.09, 0.06), PUTIH)
			if i in [2, 4, 6]:
				for s: float in [-1.0, 1.0]:
					p.kotak(Vector3(c + s * (w / 2 - 0.06), LANTAI, z), Vector3(0.12, 2.45, 0.14), PUTIH)
					kaca.kotak(Vector3(c + s * (w / 2 - 0.22), LANTAI + 0.1, z - 0.1 * sisi), Vector3(0.34, 2.2, 0.03), Color(0.55, 0.72, 0.78, 0.45))
				p.kotak(Vector3(c, LANTAI + 2.2, z), Vector3(w, 0.24, 0.16), Color("4a4fa8"))
				p.kotak(Vector3(c, LANTAI - 0.04, z + 0.12 * sisi), Vector3(w, 0.06, 0.42), Color("e3b52c"))
				p.kotak(Vector3(c, LANTAI + 2.52, z + 0.35 * sisi), Vector3(RUAS + 0.1, 0.07, 0.75), Color("d0573a"), Basis(Vector3.RIGHT, 0.32 * sisi))
				var l := Perakit.tulis("HATI-HATI MELANGKAH", w * 0.9, 0.14, Color("2a2418"))
				l.position = Vector3(c, LANTAI + 0.025, z + 0.13 * sisi)
				l.rotation = Vector3(-PI / 2, 0.0 if sisi > 0 else PI, 0)
				add_child(l)
				continue
			if i in [0, 10]:
				p.kotak(Vector3(c, LANTAI, z), Vector3(w, 2.45, 0.08), Color("c9cac5"))
				p.kotak(Vector3(c, LANTAI, z), Vector3(0.05, 2.45, 0.11), ABU)
				continue
			if i == 8:
				for k in 17:
					p.kotak(Vector3(c, LANTAI + 0.05 + k * 0.14, z), Vector3(w, 0.07, 0.09), PUTIH)
				continue
			kaca.kotak(Vector3(c, LANTAI, z), Vector3(w, 2.45, 0.02), Color(0.55, 0.72, 0.78, 0.33))
			for k in 4:
				p.kotak(Vector3(a + k * (w - 0.05) / 3 + 0.02, LANTAI, z), Vector3(0.05, 2.45, 0.07), PUTIH)
			for k in 5:
				p.kotak(Vector3(c, LANTAI + k * 0.6, z), Vector3(w, 0.05, 0.07), PUTIH)
			if i in [3, 5]:
				p.kotak(Vector3(c, LANTAI + 1.1, z + 0.03 * sisi), Vector3(w, 0.75, 0.06), BIRU)
				if i == 5:
					_tulis("halte", Vector3(c, LANTAI + 1.475, z + 0.07 * sisi), w * 0.86, 0.4, Color.WHITE, 0.0 if sisi > 0 else PI)
				else:
					_lencana(Vector3(c, LANTAI + 1.475, z + 0.07 * sisi), 0.32, 0.0 if sisi > 0 else PI)
	for x: float in [x0, x1]:
		if x == x0:
			p.kotak(Vector3(x, LANTAI, zt), Vector3(0.1, 2.9, z1 - z0), Color("c9cac5"))
	# bangku panjang dan mesin tap di dalam
	for x: float in [x0 + 3.5, x0 + 12.2, x0 + 17]:
		p.kotak(Vector3(x, LANTAI + 0.42, zt), Vector3(2.2, 0.06, 0.4), Color("b9bdc0"))
		for s: float in [-0.9, 0.9]:
			p.kotak(Vector3(x + s, LANTAI, zt), Vector3(0.06, 0.42, 0.3), ABU)
	for i in 4:
		var z := z0 + 0.75 + i * 1.03
		p.kotak(Vector3(x1 - 2.2, LANTAI, z), Vector3(1.1, 0.95, 0.24), Color("d9dcdd"))
		p.kotak(Vector3(x1 - 1.85, LANTAI + 0.95, z), Vector3(0.24, 0.14, 0.2), Color("1b4f9a"))
		if i < 3:
			p.batang(Vector3(x1 - 2.2, LANTAI + 0.65, z + 0.1), Vector3(x1 - 2.2, LANTAI + 0.65, z + 0.75), 0.05, Color("c8261c"))
	# lis atap merah bata yang miring keluar
	var ya := LANTAI + 3.3
	p.limas(Vector3(x0 - 0.1, ya, z0 - 0.1), Vector3(x1 + 0.1, ya + 0.95, z1 + 0.1), 0.38, Color("b9452f"), Color("a3a29c"))
	p.kotak(Vector3(tengah, ya + 0.95, zt), Vector3(x1 - x0 + 0.3, 0.07, z1 - z0 + 0.3), Color("d9694d"))
	p.kotak(Vector3(tengah, ya + 1.02, zt), Vector3(x1 - x0 - 0.3, 0.03, z1 - z0 - 0.3), Color("9d9c96"))
	# rangka huruf di atap, menghadap dua arah
	_huruf.position = Vector3(tengah, ya + 1.95, zt)
	add_child(_huruf)
	for sisi: float in [1.0]:
		var z := zt
		p.kotak(Vector3(tengah, ya + 1.2, z), Vector3(17.5, 0.08, 0.08), Color("3a3c40"))
		for i in 12:
			p.kotak(Vector3(tengah - 8.5 + i * 1.545, ya + 1.0, z), Vector3(0.07, 0.25, 0.07), Color("3a3c40"))
		var h := TextMesh.new()
		h.font = Gaya.TEBAL
		h.text = DataGame.teks("{halte}")
		h.font_size = 100
		h.depth = 0.16
		h.pixel_size = minf(14.2 / Gaya.TEBAL.get_string_size(h.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x, 0.0165)
		var bahan := StandardMaterial3D.new()
		bahan.albedo_color = Color.WHITE
		bahan.emission_enabled = true
		bahan.emission = Color("dfe8ff")
		_menyala.append(bahan)
		h.material = bahan
		var m := MeshInstance3D.new()
		m.mesh = h
		m.position = Vector3(1.5, 0, 0)
		_huruf.add_child(m)
		_lencana(Vector3(-7.2, 0, 0), 0.62, 0, _huruf)
	# tiang ujung timur yang miring
	for z: float in [z0 - 0.05, z1 + 0.05]:
		p.batang(Vector3(x1 - 0.4, LANTAI, z), Vector3(x1 + 0.6, ya, z), 0.32, TUA)
	# ujung barat: papan nama gelap, toren biru, pot bunga
	p.kotak(Vector3(x0 - 0.1, ya - 1.0, zt), Vector3(0.14, 0.95, 3.6), Color("2b2d31"))
	_tulis("halte", Vector3(x0 - 0.19, ya - 0.52, zt), 3.3, 0.6, Color.WHITE, -PI / 2)
	for x: float in [x0 - 2.5, x0 - 1.1]:
		for z: float in [zt - 0.7, zt + 0.7]:
			p.batang(Vector3(x, 0.15, z), Vector3(x, 2.7, z), 0.1, Color("26282b"))
		p.batang(Vector3(x, 0.4, zt - 0.7), Vector3(x, 2.5, zt + 0.7), 0.06, Color("26282b"))
	p.batang(Vector3(x0 - 2.5, 0.4, zt + 0.7), Vector3(x0 - 1.1, 2.5, zt + 0.7), 0.06, Color("26282b"))
	p.kotak(Vector3(x0 - 1.8, 2.7, zt), Vector3(1.8, 0.1, 1.8), Color("26282b"))
	p.silinder(Vector3(x0 - 1.8, 2.8, zt), Vector3(x0 - 1.8, 4.3, zt), 0.78, 0.78, Color("2348b8"), 18)
	p.silinder(Vector3(x0 - 1.8, 4.3, zt), Vector3(x0 - 1.8, 4.55, zt), 0.78, 0.3, Color("3a62d0"), 18)
	for i in 3:
		p.silinder(Vector3(x0 - 1.8, 3.1 + i * 0.4, zt), Vector3(x0 - 1.8, 3.15 + i * 0.4, zt), 0.8, 0.8, Color("17348c"), 18)
		p.silinder(Vector3(x0 - 4.2, 0.15, 19.4 + i * 1.3), Vector3(x0 - 4.2, 0.75, 19.4 + i * 1.3), 0.32, 0.42, Color("bdb7ab"), 10)
		p.bola(Vector3(x0 - 4.2, 1.0, 19.4 + i * 1.3), Vector3(0.5, 0.42, 0.5), Color("3f7a42"))
		p.bola(Vector3(x0 - 4.1, 1.3, 19.6 + i * 1.3), Vector3(0.12, 0.12, 0.12), Color("e0457b"), 4, 6)
	_pasang(p)
	var mk := Perakit.bahan(0.1)
	mk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mk.vertex_color_is_srgb = true
	mk.metallic_specular = 0.7
	_pasang(kaca, mk, false)
	for i in 5:
		var o := Orang.new(Orang.sembarang(_acak))
		o.position = Vector3(x0 + [4.9, 9.3, 10.1, 14.0, 15.4][i], LANTAI + 0.02, zt + [0.9, -1.2, 1.3, 1.0, -0.9][i])
		o.rotation.y = [0.4, 2.8, 0.2, -0.6, 3.4][i]
		add_child(o)
	for x: float in [x0 + 6, x0 + 17]:
		_lampu_di(Vector3(x, LANTAI + 2.9, zt), 11, 1.5, Color("dfeaff"))

## Tanda BRT dan bulatan nomor koridor.
func _lencana(p: Vector3, r: float, putar: float, induk: Node3D = self) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = putar
	var b := Perakit.new()
	b.kotak(Vector3(-r * 1.25, -r * 0.95, 0), Vector3(r * 1.7, r * 1.9, 0.05), Color.WHITE)
	b.kotak(Vector3(-r * 1.25, -r * 0.1, 0.02), Vector3(r * 1.25, r * 0.7, 0.04), Color("3a3c40"))
	for s: float in [-1, 1]:
		b.silinder(Vector3(-r * 1.25 + s * r * 0.5, -r * 0.5, 0), Vector3(-r * 1.25 + s * r * 0.5, -r * 0.5, 0.045), r * 0.16, r * 0.16, Color("3a3c40"), 10)
	b.silinder(Vector3(r * 0.95, 0, -0.025), Vector3(r * 0.95, 0, 0.02), r, r, Color.WHITE, 24)
	b.silinder(Vector3(r * 0.95, 0, -0.02), Vector3(r * 0.95, 0, 0.035), r * 0.9, r * 0.9, Color("6b5fc7"), 24)
	n.add_child(b.jadi())
	var l := Perakit.tulis("13\n12", r * 1.2, r * 1.35, Color.WHITE)
	l.position = Vector3(r * 0.95, 0, 0.045)
	n.add_child(l)
	induk.add_child(n)

## Ramp turun ke timur, lalu lorong beratap sampai zebra cross.
func _lorong() -> void:
	const TUA := Color("4c4e55")
	const KREM := Color("e6dfc6")
	var x0 := Lalin.HALTE_X * M + 2.175 * 6.5
	var x1 := 40.6
	var z := 19.35
	var p := Perakit.new()
	var bidang := PackedVector2Array([Vector2(x0, 0.1), Vector2(x1, 0.1), Vector2(x1, 0.17), Vector2(x0 + 1.4, LANTAI), Vector2(x0, LANTAI)])
	var r := Perakit.new()
	r.prisma(bidang, [0.85], Color("8b8d90"))
	var m := _pasang(r)
	m.position.z = z
	for s: float in [-0.85, 0.85]:
		for t: float in [0.45, 0.9]:
			p.batang(Vector3(x0, LANTAI + t, z + s), Vector3(x0 + 1.4, LANTAI + t, z + s), 0.06, KREM)
			p.batang(Vector3(x0 + 1.4, LANTAI + t, z + s), Vector3(x1, 0.17 + t, z + s), 0.06, KREM)
		for i in 17:
			var x := lerpf(x0, x1, i / 16.0)
			var y := lerpf(LANTAI, 0.17, clampf((x - x0 - 1.4) / (x1 - x0 - 1.4), 0, 1))
			p.batang(Vector3(x, y, z + s), Vector3(x, y + 0.9, z + s), 0.045, KREM)
	p.kotak(Vector3((x0 + x1) / 2, 3.6, z), Vector3(x1 - x0 + 0.4, 0.22, 2.3), TUA)
	for i in 3:
		for s: float in [-1.0, 1.0]:
			p.kotak(Vector3(lerpf(x0 + 0.4, x1 - 0.2, i / 2.0), 0.15, z + s), Vector3(0.18, 3.5, 0.18), Color("6f7178"))
	var a := x1 + 0.4
	var b := 50.0
	p.limas(Vector3(a, 2.75, z - 0.9), Vector3(b, 3.05, z + 0.9), 0.2, Color("8a8272"), Color("c9c2ae"))
	for i in 5:
		p.kotak(Vector3(lerpf(a + 0.3, b - 0.3, i / 4.0), 0.15, z - 0.8), Vector3(0.14, 2.65, 0.14), TUA)
	p.kotak(Vector3(46, 2.05, z), Vector3(1.9, 0.62, 0.08), Color("1d2430"))
	_pasang(p)
	for putar: float in [0.0, PI]:
		var l := Perakit.tulis("Rute Tujuan\n13  Tegal Mampang", 1.7, 0.52, Color.WHITE)
		l.position = Vector3(46, 2.36, z + (0.05 if putar == 0 else -0.05))
		l.rotation.y = putar
		add_child(l)

# ---------- Warung, tenda, jalanan ----------

func _garis_atap(p: Perakit, x: float, z: float, w: float, d: float, depan: float, belakang: float, warna: Array) -> void:
	var n := 8
	for i in n:
		var a := x - w / 2 + w * i / n
		var c := a + w / n
		var k: Color = warna[i % warna.size()]
		p.segi4(Vector3(a, belakang, z - d), Vector3(c, belakang, z - d), Vector3(c, depan, z), Vector3(a, depan, z), k)
		p.segi4(Vector3(c, belakang, z - d), Vector3(a, belakang, z - d), Vector3(a, depan, z), Vector3(c, depan, z), k.darkened(0.3))
		p.segi4(Vector3(a, depan, z), Vector3(c, depan, z), Vector3(c, depan - 0.22, z), Vector3(a, depan - 0.22, z), k)

func _warung() -> void:
	var p := Perakit.new()
	var c := di(1735, 350, 0.15)
	p.kotak(c, Vector3(4.2, 0.95, 0.9), Color("8f5a30"))
	p.kotak(c + Vector3(0, 0.95, 0), Vector3(4.4, 0.06, 1.05), Color("d9b98a"))
	p.kotak(c + Vector3(0, 0, -0.75), Vector3(4.4, 2.3, 0.08), Color("4a3426"))
	for r in 3:
		p.kotak(c + Vector3(0, 1.2 + r * 0.38, -0.6), Vector3(4.2, 0.04, 0.3), Color("93765a"))
		for i in 20:
			p.kotak(c + Vector3(-1.95 + i * 0.205, 1.24 + r * 0.38, -0.58), Vector3(0.13, _acak.randf_range(0.14, 0.28), 0.1), Color(["d9482b", "e6b533", "3d8fb8", "f0ece1", "5ba363", "e87f34"][(i * 7 + r) % 6]))
	for s: float in [-2.15, 2.15]:
		p.kotak(c + Vector3(s, 0, 0.6), Vector3(0.09, 2.35, 0.09), Color("6f4b2a"))
	for i in 5:
		p.silinder(c + Vector3(-1.7 + i * 0.36, 1.01, 0.2), c + Vector3(-1.7 + i * 0.36, 1.3, 0.2), 0.13, 0.13, Color(["e7d3a1", "8a4b2a", "f0f0ec", "d9882a", "c43d2a"][i]), 10)
		p.silinder(c + Vector3(-1.7 + i * 0.36, 1.3, 0.2), c + Vector3(-1.7 + i * 0.36, 1.35, 0.2), 0.14, 0.14, Color("b3261e"), 10)
	p.silinder(c + Vector3(1.2, 1.0, 0), c + Vector3(1.2, 1.35, 0), 0.24, 0.24, Color("b9bdc0"), 14)
	_garis_atap(p, c.x, c.z + 1.25, 4.9, 2.1, 2.4, 3.0, [Color("d43d2a"), Color("f6eedc")])
	# tenda Pak Dirman di median
	var t := di(1812, 812, 0.15)
	for x: float in [-1.5, 1.5]:
		for z: float in [-0.9, 0.9]:
			p.batang(t + Vector3(x, 0, z), t + Vector3(x, 2.25, z), 0.06, Color("b7bec1"))
	p.limas(t + Vector3(-0.2, 2.25, -0.1), t + Vector3(0.2, 2.95, 0.1), 1.6, Color("2b6cb3"), Color("4a8ad0"))
	p.kotak(t + Vector3(0.95, 0, 0.1), Vector3(0.7, 0.65, 0.5), Color("8a6236"))
	p.kotak(t + Vector3(0.95, 0.66, 0.1), Vector3(0.6, 0.02, 0.42), Color("eceadf"))
	# tumpukan bahan
	var b := di(1732, 893, 0.15)
	for i in 6:
		p.kotak(b + Vector3(0.02 * i, i * 0.08, -0.05), Vector3(2.3, 0.07, 0.55), Color("b98a55") if i % 2 else Color("d1a56c"))
	for i in 5:
		p.batang(b + Vector3(-0.9 + i * 0.12, 0.5, 0.25), b + Vector3(1.0 + i * 0.05, 0.52, -0.3), 0.06, Color("8f959a"))
	p.kotak(b + Vector3(0.75, 0.48, 0.05), Vector3(0.45, 0.28, 0.3), Color("c8261c"))
	# gerobak kaki lima
	for d: Array in [[960, "d8322a", "BUBUR AYAM"], [1290, "e8b21c", "ES TEH"], [1410, "2f6fb5", "GORENGAN"]]:
		var g := di(d[0], 352, 0.15)
		var k := Color(str(d[1]))
		p.kotak(g + Vector3(0, 0.45, 0), Vector3(1.6, 0.55, 0.75), Color("b8332a"))
		p.kotak(g + Vector3(0, 1.0, 0), Vector3(1.7, 0.05, 0.85), Color("e8e2d2"))
		p.kotak(g + Vector3(-0.3, 1.05, 0), Vector3(0.9, 0.5, 0.6), Color("a9c4c8"))
		p.batang(g + Vector3(0.4, 1.0, 0), g + Vector3(0.4, 2.5, 0), 0.05, Color("9aa0a4"))
		p.silinder(g + Vector3(0.4, 2.2, 0), g + Vector3(0.4, 2.7, 0), 1.35, 0.03, k, 10)
		for s: float in [-0.5, 0.5]:
			p.silinder(g + Vector3(s, 0.3, 0.36), g + Vector3(s, 0.3, 0.42), 0.3, 0.3, Color("222222"), 14)
		var l := Perakit.tulis(d[2], 1.4, 0.3, Color("ffe9a6"))
		l.position = g + Vector3(0, 0.73, 0.385)
		add_child(l)
	_pasang(p)
	_lampu_di(di(1735, 372, 2.2), 8)
	_lampu_di(di(1812, 818, 2.1), 7)

func _pohon(p: Perakit, x: float, y: float, s: float) -> void:
	var a := di(x, y, 0.1)
	p.silinder(a, a + Vector3(0.1, 2.4 * s, 0), 0.2 * s, 0.13 * s, Color("5a4230"), 8)
	for i in 9:
		var t := TAU * i / 8
		var o := Vector3(cos(t) * 1.15, 3.0 + _acak.randf_range(-0.3, 0.8), sin(t) * 1.15) if i < 8 else Vector3(0, 4.1, 0)
		var r := _acak.randf_range(0.85, 1.2) * s
		p.bola(a + o * s, Vector3(r, r * 0.85, r), Color(["35653a", "4b8446", "2d5a34", "5c9550"][i % 4]), 5, 8)

func _palem(p: Perakit, x: float, y: float) -> void:
	var a := di(x, y, 0.1)
	var u := a + Vector3(0.2, 6.0, 0)
	p.silinder(a, u, 0.24, 0.16, Color("6b5540"), 8)
	for i in 13:
		var t := TAU * i / 13
		var arah := Vector3(cos(t), 0, sin(t))
		var g := arah.cross(Vector3.UP) * 0.28
		var m := u + arah * 1.3 + Vector3(0, 0.5, 0)
		var e := u + arah * 2.5 + Vector3(0, -0.7, 0)
		var c := Color(["4c7a35", "6d9a45", "3b6330"][i % 3])
		p.segi4(u, m - g, m + g, u, c)
		p.segi4(m - g, e, e, m + g, c)
		p.segi4(m + g, e, e, m - g, c.darkened(0.2))
		p.segi4(u, m + g, m - g, u, c.darkened(0.2))

func _jalanan() -> void:
	var hijau := Perakit.new()
	for t: Array in [[60, 180, .95], [600, 200, .9], [460, 60, 1.0], [100, 40, 1.1], [40, 830, .8], [3700, 830, .85], [3880, 825, .8], [3850, 120, 1.0], [3950, 180, 1.1],
		[1300, 1880, 1.0], [1540, 1870, 1.1], [1950, 1870, 1.0], [360, 1870, .9], [3560, 1870, 1.2], [3750, 1880, 1.1], [3920, 1860, 1.2]]:
		_pohon(hijau, t[0], t[1], t[2])
	for x: float in [2150, 2350, 2620, 2900, 3200, 3450]:
		_palem(hijau, x, 1900)
	for i in 60:
		var y := 1330.0
		var x := i * 66.0 + 20
		if (x > 840 and x < 1080) or (x > 2170 and x < 2430):
			continue
		hijau.bola(di(x, y, 0.35), Vector3(0.75, 0.5, 0.5), Color(["35653a", "4b8446", "2d5a34"][i % 3]), 4, 7)
	_pasang(hijau)

	var p := Perakit.new()
	# pagar dan gerbang kampus
	var besi := Color("2f3a33")
	for i in 67:
		if i > 24 and i < 41:
			continue
		p.kotak(di(i * 10.0, 330, 0.15), Vector3(0.05, 1.7, 0.05), besi)
	for r: Array in [[0, 245], [405, 660]]:
		for t: float in [0.4, 1.6]:
			p.kotak(di((r[0] + r[1]) / 2.0, 330, t), Vector3((r[1] - r[0]) * M, 0.06, 0.06), besi)
	for x: float in [240, 412]:
		p.kotak(di(x, 330, 0.15), Vector3(0.7, 3.4, 0.7), Color("b7503a"))
	p.kotak(di(326, 330, 3.4), Vector3(5.4, 1.0, 0.5), Color("1d3f7a"))
	_tulis("kampus", di(326, 341, 3.9), 5.0, 0.7, Color.WHITE)
	p.kotak(di(452, 310, 0.15), Vector3(1.4, 2.3, 1.2), Color("f0ead9"))
	p.kotak(di(452, 310, 2.45), Vector3(1.7, 0.2, 1.5), Color("1d3f7a"))
	# tembok parkir ruko di antara warkop dan es buah
	p.kotak(di(3403, 300, 0.15), Vector3(1.15, 2.4, 0.2), Color("c9c0a8"))
	p.kotak(di(3403, 305, 1.1), Vector3(1.1, 0.75, 0.12), Color("d5281e"))
	var l := Perakit.tulis("PARKIR KHUSUS\nPELANGGAN RUKO", 1.0, 0.5, Color.WHITE)
	l.position = di(3403, 308, 1.48)
	add_child(l)
	# tiang listrik, kabel semrawut
	var tiang := [-300, 140, 655, 1060, 1480, 1945, 2258, 2700, 3030, 3390, 3800, 4200]
	var kabel := Color("17181a")
	for i in tiang.size():
		var a := di(tiang[i], 441, 0.1)
		p.silinder(a, a + Vector3(0, 9.2, 0), 0.17, 0.12, Color("8f8b84"), 8)
		p.kotak(a + Vector3(0, 8.6, 0), Vector3(1.7, 0.1, 0.1), Color("55524d"))
		p.kotak(a + Vector3(0, 7.9, 0), Vector3(1.3, 0.08, 0.1), Color("55524d"))
		p.kotak(a + Vector3(0, 1.8, 0.17), Vector3(0.36, 0.45, 0.02), Color("e9e2cc"))
		for k in 7: # gulungan kabel di tiang
			p.batang(a + Vector3(cos(k * 0.9) * 0.45, 7.0 + sin(k * 0.9) * 0.4, 0.2), a + Vector3(cos(k * 0.9 + 0.9) * 0.45, 7.0 + sin(k * 0.9 + 0.9) * 0.4, 0.2), 0.05, kabel, 3)
		if i == 0:
			continue
		var b := di(tiang[i - 1], 441, 0.1)
		for k in 11:
			var y := 6.4 + k * 0.22
			var kendur := _acak.randf_range(0.35, 1.3)
			var z := _acak.randf_range(-0.2, 0.2)
			var lama := b + Vector3(0, y, z)
			for s in range(1, 9):
				var t := s / 8.0
				var baru := b.lerp(a, t) + Vector3(0, y - 4 * kendur * t * (1 - t), z)
				p.batang(lama, baru, 0.035 + 0.02 * (k % 3), kabel, 3)
				lama = baru
	# menara seluler
	var m := di(1420, 90, 0)
	var merah := Color("b9564a")
	for i in 14:
		var r0 := 1.4 - i * 0.09
		var r1 := 1.4 - (i + 1) * 0.09
		for k in 4:
			var s := Vector3(1 if k in [0, 1] else -1, 0, 1 if k in [1, 2] else -1)
			var n := Vector3(1 if (k + 1) % 4 in [0, 1] else -1, 0, 1 if (k + 1) % 4 in [1, 2] else -1)
			var c := merah if i % 4 < 2 else Color("e8e6e0")
			p.batang(m + s * r0 + Vector3(0, i * 2, 0), m + s * r1 + Vector3(0, i * 2 + 2, 0), 0.14, c, 3)
			p.batang(m + s * r0 + Vector3(0, i * 2, 0), m + n * r1 + Vector3(0, i * 2 + 2, 0), 0.08, c, 3)
	# lampu jalan
	for x: float in [120, 2150, 3620]:
		var a := di(x, 745 if x == 2150 else 828, 0.1)
		p.silinder(a, a + Vector3(0, 7.5, 0), 0.13, 0.08, Color("5c6468"), 8)
		for s: float in [-1.0, 1.0]:
			p.batang(a + Vector3(0, 7.4, 0), a + Vector3(0, 7.8, 2.2 * s), 0.09, Color("5c6468"))
			p.kotak(a + Vector3(0, 7.72, 2.4 * s), Vector3(0.28, 0.1, 0.8), Color("e8e4cf"))
		_lampu_di(a + Vector3(0, 7.2, 0), 17, 2.2)
	_pasang(p)
	for d: Array in [[720, 352, 0], [775, 350, 4], [1110, 352, 1], [1165, 350, 3], [1220, 352, 5], [2110, 352, 2], [2165, 350, 0], [2320, 352, 3], [2375, 350, 4], [2590, 300, 1], [2640, 302, 0], [2690, 300, 5], [2740, 300, 3], [2930, 296, 0], [2985, 300, 2], [3090, 300, 4]]:
		_kendaraan(Armada.motor(d[2], false), d[0], d[1], PI / 2 + _acak.randf_range(-0.2, 0.2))
	_kendaraan(Armada.mobil(7), 2820, 300, 0.05)
	_kendaraan(Armada.mobil(3), 3560, 350, 3.1)
	_kendaraan(Armada.mobil(6), 3740, 320, PI / 2)
