class_name Kota
extends Node3D
## Lingkungan 3D sekitar halte: tanah, gedung, halte barat, pohon, kabel, langit, dan lampu.
## Letak dalam piksel peta (1 m = 40 px). Daftar gedung dari data/gedung.json, nama dari data/merek.json.

const M := 1.0 / Lahan.METER
const LANTAI := 1.0  ## tinggi lantai peron
## [jam, terang langit, campuran langit senja, warna matahari, kuat matahari, cahaya sekitar, lampu]
const LANGIT := [
	[5.0, 0.03, 1.0, Color("8fa3d8"), 0.12, 0.55, 1.0], [5.8, 0.4, 1.0, Color("ffc79c"), 0.7, 0.8, 0.6], [6.6, 0.8, 0.75, Color("ffd9ae"), 1.7, 0.95, 0.0],
	[9.0, 1.0, 0.1, Color("fff0da"), 2.3, 1.0, 0.0], [12.0, 1.05, 0.0, Color("fff9ef"), 2.6, 1.0, 0.0], [15.5, 1.0, 0.15, Color("ffe9c8"), 2.4, 1.0, 0.0],
	[17.4, 0.75, 1.0, Color("ffad70"), 1.7, 0.95, 0.15], [18.4, 0.2, 1.0, Color("a58ac0"), 0.35, 0.75, 0.85], [19.5, 0.03, 1.0, Color("8fa3d8"), 0.16, 0.6, 1.0], [22.0, 0.02, 1.0, Color("8298d0"), 0.14, 0.55, 1.0]]
## Deret gedung menghalangi kamera: [x awal, x akhir, z awal, z akhir, tinggi] dalam meter.
static var _padat: Array[PackedFloat32Array] = []

var _matahari := DirectionalLight3D.new()
var _langit := ShaderMaterial.new()
var bahan: Dictionary = {}
var _env := Environment.new()
var _menyala: Array[StandardMaterial3D] = []
var mendung := 0.0  ## 0 cerah, 1 hujan deras
var _mendung_langit := 0.0
var _lampu: Array[OmniLight3D] = []
var _huruf := Node3D.new()
var _penumpang: Array[Orang] = []
var _jam_langit := -9.0
var _acak := RandomNumberGenerator.new()

func _ready() -> void:
	_acak.seed = 13
	_cahaya()
	_siapkan_bahan()
	_tanah()
	_gedung()
	_halte()
	_lorong()
	_warung()
	_jalanan()
	_padat.append(PackedFloat32Array([9.0, 33.2, 18.2, 23.2, 6.0]))
	_padat.append(PackedFloat32Array([33.0, 50.2, 18.2, 20.5, 4.0]))
	set_jam(8.0)

## Huruf di atap selalu terbaca dari sisi kamera, seperti dua muka papan aslinya.
func _process(_delta: float) -> void:
	var k := get_viewport().get_camera_3d()
	if k:
		_huruf.rotation.y = 0.0 if k.global_position.z > _huruf.position.z else PI

## Browser dan HP memakai renderer ringan: bayangan lebih dekat dan benda jauh tidak digambar.
static func ringan() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"

## Supaya laptop biasa tidak kepanasan: 30 gambar per detik dan 3D digambar paling banyak 600 baris. Tulisan tetap tajam.
func _enter_tree() -> void:
	if ringan():
		Engine.max_fps = 30
		RenderingServer.directional_shadow_atlas_set_size(2048, true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
		var layar := get_viewport()
		layar.mesh_lod_threshold = 6.0
		layar.msaa_3d = Viewport.MSAA_DISABLED
		get_window().size_changed.connect(_atur_resolusi)
		_atur_resolusi()

func _atur_resolusi() -> void:
	get_viewport().scaling_3d_scale = clampf(600.0 / get_window().size.y, 0.3, 1.0)

## Warna titik di model disimpan sRGB supaya warna gelap tidak pecah.
static func warna_titik(n: Node) -> void:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var b := m.mesh.surface_get_material(i) as StandardMaterial3D
			if b and b.vertex_color_use_as_albedo:
				b.vertex_color_is_srgb = true

static func batasi_jarak(n: Node, jarak: float) -> void:
	if ringan():
		for m: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
			m.visibility_range_end = jarak

static func di(x: float, y: float, tinggi := 0.0) -> Vector3:
	return Vector3(x * M, tinggi, y * M)

func pasang(p: Perakit, m: Material = Perakit.polos, bayangan := true) -> MeshInstance3D:
	var i := p.jadi(m)
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bayangan else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)
	return i

static func _gambar(nama: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://aset/gambar/%s.png" % nama)
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.5
	m.metallic = 0.35
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

## Dipakai kamera supaya tidak masuk ke dalam gedung atau halte.
static func tertutup(p: Vector3) -> bool:
	for k in _padat:
		if p.x > k[0] and p.x < k[1] and p.z > k[2] and p.z < k[3] and p.y < k[4]:
			return true
	return p.y < 0.3

func _siapkan_bahan() -> void:
	var naik := func(m: ORMMaterial3D, kali: float) -> ORMMaterial3D:
		m.albedo_color = Color(kali, kali, kali)
		return m
	bahan["dinding"] = naik.call(Perakit.foto("painted_plaster_wall", 3.2, 0.8), 1.45)
	bahan["rolling"] = naik.call(Perakit.foto("worn_shutter", 2.0, 1.2), 3.4)
	bahan["genteng"] = Perakit.foto("clay_roof_tiles_02", 3.0)
	bahan["ubin"] = naik.call(Perakit.foto("concrete_floor_worn_001", 2.5, 0.5), 2.2)
	bahan["polos"] = Perakit.polos
	bahan["bingkai"] = Perakit.kilap
	bahan["papan"] = Perakit.bahan(0.4)
	bahan["nyala"] = Perakit.nyala
	_menyala.append(Perakit.nyala)
	for nama: String in ["kaca", "kaca_nyala"]:
		var k := StandardMaterial3D.new()
		k.albedo_color = Color("1a2429")
		k.metallic = 0.55
		k.metallic_specular = 0.8
		k.roughness = 0.07
		bahan[nama] = k
	bahan["kaca_nyala"].emission_enabled = true
	bahan["kaca_nyala"].emission = Color("ffcf8a")
	_menyala.append(bahan["kaca_nyala"])
	var b := Perakit.bahan(0.05)
	b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	b.metallic_specular = 0.8
	bahan["bening"] = b

## `isi` boleh teks biasa atau penanda merek seperti "{kantor}".
func _tulis(isi: String, p: Vector3, w: float, h: float, warna: Color, putar := 0.0) -> Label3D:
	var l := Perakit.tulis(DataGame.teks(isi), w, h, warna)
	l.position = p
	l.rotation.y = putar
	add_child(l)
	return l

func lampu_di(p: Vector3, jarak: float, kuat := 1.6, warna := Color("ffc987")) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.omni_range = jarak
	l.light_color = warna
	l.set_meta("kuat", kuat)
	_lampu.append(l)
	add_child(l)

# ---------- Langit ----------

func _cahaya() -> void:
	_langit.shader = load("res://aset/langit/langit.gdshader")
	_langit.set_shader_parameter("siang", load("res://aset/langit/kloofendal_48d_partly_cloudy_puresky.hdr"))
	_langit.set_shader_parameter("senja", load("res://aset/langit/belfast_sunset_puresky.hdr"))
	var sky := Sky.new()
	sky.sky_material = _langit
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.ambient_light_color = Color("6a7db0")
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.tonemap_white = 6.0
	_env.tonemap_exposure = 0.72
	_env.fog_enabled = true
	_env.fog_density = 0.0022
	_env.fog_sky_affect = 0.0
	_env.glow_enabled = true
	_env.glow_intensity = 0.35
	_env.glow_hdr_threshold = 1.3
	_env.ssao_enabled = true
	_env.ssao_radius = 1.4
	_env.ssao_intensity = 2.2
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 1.06
	_env.adjustment_contrast = 1.04
	var w := WorldEnvironment.new()
	w.environment = _env
	add_child(w)
	_matahari.shadow_enabled = true
	_matahari.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_matahari.directional_shadow_max_distance = 90
	_matahari.shadow_bias = 0.03
	_matahari.shadow_normal_bias = 1.0
	_matahari.shadow_blur = 1.0
	if ringan():
		_matahari.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		_matahari.directional_shadow_max_distance = 26
		_env.glow_enabled = false
		_env.ssao_enabled = false
		_env.adjustment_enabled = false
		sky.radiance_size = Sky.RADIANCE_SIZE_64
		_matahari.shadow_bias = 0.08
		_matahari.shadow_normal_bias = 2.5
		# Renderer ringan menampilkan langit lebih gelap dan matahari lebih keras.
		_langit.set_shader_parameter("kuat", 2.2)
	add_child(_matahari)

func set_jam(jam: float) -> void:
	# Langit cukup digambar ulang tiap beberapa menit permainan.
	if absf(jam - _jam_langit) < (0.25 if ringan() else 0.08) and absf(mendung - _mendung_langit) < 0.06:
		return
	_jam_langit = jam
	_mendung_langit = mendung
	for i in LANGIT.size() - 1:
		if jam <= float(LANGIT[i + 1][0]) or i == LANGIT.size() - 2:
			var a: Array = LANGIT[i]
			var b: Array = LANGIT[i + 1]
			var t := clampf(inverse_lerp(float(a[0]), float(b[0]), jam), 0, 1)
			var terang := lerpf(a[1], b[1], t)
			var sore := lerpf(a[2], b[2], t)
			_langit.set_shader_parameter("terang", terang * (1.0 - mendung * 0.5))
			_langit.set_shader_parameter("mendung", mendung)
			_langit.set_shader_parameter("sore", sore)
			terang *= 1.0 - mendung * 0.45
			_env.fog_light_color = Color("c4d3de").lerp(Color("e2b795"), sore)
			_env.fog_light_energy = maxf(terang, 0.05) * 0.8
			_env.ambient_light_energy = lerpf(a[5], b[5], t) * (1.0 + (1.0 - minf(terang, 1.0)) * (1.2 if ringan() else 0.0))
			_env.ambient_light_sky_contribution = clampf(terang * 1.6, 0.25, 1.0)
			_matahari.light_color = (a[3] as Color).lerp(b[3], t)
			_matahari.light_energy = lerpf(a[4], b[4], t) * (0.72 if ringan() else 1.0) * (1.0 - mendung * 0.85)
			var malam := lerpf(a[6], b[6], t)
			Armada.lampu.emission_energy_multiplier = malam * 2.0
			for m in _menyala:
				m.emission_energy_multiplier = malam * 1.5
			for l in _lampu:
				l.visible = malam > 0.02
				l.light_energy = float(l.get_meta("kuat")) * malam
			break
	# Pagi dari timur, sore dari barat, dan rendah di ujung hari supaya bayangannya panjang.
	var siang := clampf(1.0 - absf(jam - 12.0) / 6.5, 0, 1)
	_matahari.rotation = Vector3(deg_to_rad(-14 - 46 * siang), deg_to_rad(clampf((12.0 - jam) * -11.0, -62, 62)), 0)
	_env.sky_rotation.y = _matahari.rotation.y + PI + TAU * 0.6

# ---------- Tanah ----------

func _tanah() -> void:
	const A := -3600.0
	const B := 9600.0
	var aspal := Perakit.new()
	var paving := Perakit.new()
	var beton := Perakit.new()
	var tanah := Perakit.new()
	var rumput := Perakit.new()
	var cat := Perakit.new()
	var datar := func(p: Perakit, x0: float, x1: float, y0: float, y1: float, t: float, c := Color.WHITE) -> void:
		p.segi4(di(x0, y0, t), di(x1, y0, t), di(x1, y1, t), di(x0, y1, t), c)
	for y: Array in [[450, 730], [925, 1205]]:
		datar.call(aspal, A, B, y[0], y[1], 0.0)
		# tambalan, retakan halus, dan bekas oli
		for i in 34:
			var x := _acak.randf_range(-400, 4400)
			var yy := _acak.randf_range(y[0] + 12, y[1] - 60)
			var g := _acak.randf_range(0.55, 0.85)
			datar.call(aspal, x, x + _acak.randf_range(50, 260), yy, yy + _acak.randf_range(24, 56), 0.003 + i * 0.0001, Color(g, g, g))
		for x in range(-1200, 7200, 100):
			datar.call(cat, x, x + 50, (y[0] + y[1]) / 2.0 - 2, (y[0] + y[1]) / 2.0 + 2, 0.008, Color("dcdad0"))
		for g: float in [y[0] + 8, y[1] - 11]:
			datar.call(cat, -1200, Lahan.MEDIAN_HABIS if g > 700 and g < 940 else 7200.0, g, g + 3, 0.008, Color("d8d6cc"))
		for i in 12:
			var yy: float = y[0] + 12 + i * 21.8
			datar.call(cat, 2010, 2120, yy, yy + 12, 0.009, Color("e6e4da"))
	datar.call(cat, 1980, 1988, 455, 725, 0.009, Color("e6e4da"))
	datar.call(cat, 2142, 2150, 930, 1200, 0.009, Color("e6e4da"))
	# trotoar, halaman, median
	datar.call(paving, A, 2500, 372, 450, 0.15)
	datar.call(paving, 3560, B, 372, 450, 0.15)
	datar.call(beton, 2500, 3560, 340, 450, 0.15, Color("d8cdb8"))
	datar.call(beton, 660, B, -900, 372, 0.13)
	datar.call(beton, 2700, 3650, 60, 341, 0.15, Color("c9c2b4"))
	datar.call(rumput, A, 150, -900, 372, 0.15)
	datar.call(beton, 150, 370, -900, 372, 0.15)
	datar.call(rumput, 370, 660, -900, 372, 0.15)
	datar.call(rumput, A, 200, 730, 925, 0.15)
	datar.call(beton, 200, 1650, 730, 925, 0.15)
	datar.call(tanah, 1650, Lahan.MEDIAN_HABIS, 730, 925, 0.15)
	datar.call(paving, 1990, 2140, 730, 925, 0.156)
	datar.call(aspal, Lahan.MEDIAN_HABIS, B, 730, 925, 0.0)
	datar.call(cat, 1650, 2010, 772, 784, 0.158, Color("e0ac2c"))
	datar.call(cat, 2059, 2071, 730, 925, 0.162, Color("e0ac2c"))
	datar.call(paving, A, B, 1205, 1290, 0.15)
	datar.call(rumput, A, B, 1290, 1345, 0.15)
	for g: Array in [[860, 1060], [2190, 2410]]:
		datar.call(beton, g[0], g[1], 1288, 1346, 0.154)
	datar.call(beton, A, B, 1345, 4200, 0.15)
	for i in 28:
		datar.call(cat, 1560 + i * 88, 1564 + i * 88, 1420, 1600, 0.158, Color("dcdad0"))
	# kanstin beton bercat hitam putih, tiap potong satu meter
	for y: float in [447, 733, 928, 1202]:
		var tengah := y > 700 and y < 1000
		for i in (189 if tengah else 200):
			cat.kotak(di(i * 40 - 1980, y, -0.02), Vector3(0.985, 0.2, 0.16), Color("d9d7cd") if i % 2 else Color("2b2c2e"))
		cat.kotak(di(-3000, y, -0.02), Vector3(50, 0.19, 0.16), Color("a9a69c"))
		if tengah:
			continue
		cat.kotak(di(7800, y, -0.02), Vector3(90, 0.19, 0.16), Color("a9a69c"))
	for i in 5:
		cat.kotak(di(Lahan.MEDIAN_HABIS, 749.5 + i * 39, -0.02), Vector3(0.16, 0.2, 0.96), Color("d9d7cd") if i % 2 else Color("2b2c2e"))
	# tutup gorong-gorong dan genangan sisa hujan
	for x: float in [560, 1240, 1880, 2700, 3300]:
		cat.silinder(di(x, 620, -0.05), di(x, 620, 0.006), 0.36, 0.36, Color("4a4b4c"), 20)
	var air := Perakit.new()
	for d: Array in [[700, 640, 1.6], [1010, 602, 1.1], [3230, 700, 1.7], [3650, 640, 1.2], [880, 1172, 1.4], [2380, 1130, 1.1], [3120, 1050, 1.6], [3290, 1150, 1.2], [2360, 895, 0.7]]:
		air.bola(di(d[0], d[1], 0.002 if d[1] != 895 else 0.152), Vector3(d[2], 0.006, d[2] * 0.42), Color("30353a"), 6, 22)
	var ma := Perakit.bahan(0.02)
	ma.metallic_specular = 1.0
	ma.metallic = 0.3
	var f_aspal := Perakit.foto("asphalt_02", 5.0, 1.0)
	f_aspal.albedo_color = Color(0.95, 0.94, 0.93)
	var f_cat := Perakit.foto("painted_plaster_wall", 1.6, 1.0)
	f_cat.albedo_color = Color(1.35, 1.35, 1.35)
	var f_beton := Perakit.foto("concrete_wall_008", 5.0, 0.8)
	f_beton.albedo_color = Color(0.92, 0.92, 0.95)
	var f_paving := Perakit.foto("concrete_pavers_02", 2.4, 1.0)
	f_paving.albedo_color = Color(1.25, 1.25, 1.28)
	for d: Array in [[aspal, f_aspal], [paving, f_paving], [beton, f_beton], [tanah, Perakit.foto("brown_mud_leaves_01", 3.0)], [rumput, Perakit.foto("leafy_grass", 3.0)], [cat, f_cat], [air, ma]]:
		pasang(d[0], d[1], false)

# ---------- Gedung ----------

func _gedung() -> void:
	var data: Dictionary = DataGame.ambil("gedung")
	_padat.clear()
	var u := Gedung.new(self)
	for g: Dictionary in data["utara"]:
		u.buat(g)
		_padat.append(PackedFloat32Array([g["x"] * M - 0.1, (g["x"] + g["w"]) * M + 0.1, -20, g["muka"] * M + 0.35, 14]))
	u.pasang(true)
	var s := Gedung.new(self)
	for g: Dictionary in data["selatan"]:
		s.buat(g, true)
	for i in 64:
		var lantai := 1 + _acak.randi() % 3 + (6 if i % 13 == 0 else 0)
		var c := Color(["d9cbb4", "c9bba8", "e4dccb", "b9ada0", "a9b4b0", "cf9f82", "e6d9a8"][i % 7])
		s.jauh(Vector3(-62 + (i % 32) * 7.4, 0, -11.5 - _acak.randf_range(0, 5) - (15 if i > 31 else 0)), _acak.randf_range(6, 8.5), 9, lantai + int(i > 31), c, lantai < 3 and i % 3 > 0, false)
	for i in 14:
		s.jauh(Vector3(94 + i * 9.0, 0, 52 + _acak.randf_range(0, 12)), 8.4, 10, 2 + _acak.randi() % 4, Color(["d9cbb4", "c9bba8", "a9b4b0", "cf9f82"][i % 4]), i % 2 == 0, true)
		s.jauh(Vector3(-6 - i * 9.0, 0, 52 + _acak.randf_range(0, 12)), 8.4, 10, 2 + _acak.randi() % 4, Color(["d9cbb4", "c9bba8", "a9b4b0", "cf9f82"][i % 4]), i % 2 == 0, true)
	s.pasang()
	_kantor()
	_selatan()
	_layang()

## Kantor band: neon box studio di lantai 3 dan band di lantai 2, warkop di lantai dasar.
func _kantor() -> void:
	_neon_box("studio", "logo_studio", di(3290, 80, 8.75), Vector2(3.9, 1.95), 0.4)
	_neon_box("kantor", "logo_kantor", di(3290, 80, 5.75), Vector2(4.3, 0.98), 0.4)
	for i in 3:
		var x := Lahan.MEJA[i].x
		var y := Lahan.MEJA[i].y
		var p := Perakit.new()
		p.kotak(di(x, y, 0.85), Vector3(0.75, 0.04, 0.6), Color("8a5a34"))
		for s: float in [-0.3, 0.3]:
			p.batang(di(x, y, 0.15) + Vector3(s, 0, 0.2), di(x, y, 0.85) + Vector3(s, 0, 0.2), 0.05, Color("4a3524"))
			p.batang(di(x, y, 0.15) + Vector3(s, 0, -0.2), di(x, y, 0.85) + Vector3(s, 0, -0.2), 0.05, Color("4a3524"))
		p.silinder(di(x - 6, y - 2, 0.89), di(x - 6, y - 2, 1.02), 0.035, 0.045, Color("5a3018"), 14)
		p.silinder(di(x + 7, y + 4, 0.89), di(x + 7, y + 4, 0.99), 0.045, 0.045, Color("e8e4d8"), 14)
		pasang(p)
		_perabot("plastic_monobloc_chair_01", di(x, y + Lahan.KURSI.y, 0.15), PI)
		if i != 1:
			_perabot("plastic_monobloc_chair_01", di(x, y - Lahan.KURSI.y, 0.15), 0.0)
			var o := Orang.new(["warga2", "", "kantor1"][i], "", Orang.DUDUK_KURSI, 0.5)
			o.position = di(x, y - Lahan.KURSI.y, 0.15)
			add_child(o)
	lampu_di(di(3290, 170, 3.0), 9, 1.7)
	# petak parkir di halaman ruko yang mundur
	var g := Perakit.new()
	for i in Lahan.PARKIR.size():
		var m := Lahan.PARKIR[i]
		for s: float in [-1.0, 1.0]:
			g.kotak(di(m.x + s * 47, m.y, 0.15), Vector3(0.09, 0.012, 4.9), Color("e6e4da"))
		if i != 3:  # satu petak kosong
			_kendaraan(Armada.mobil([7, 4, 6, 0, 15, 14][i]), m.x, m.y, PI / 2 if i % 2 else -PI / 2)
	pasang(g)


## Jalan layang khusus busway: dinding beton, pagar hijau kuning, rambu, dan lampu dua lengan.
func _layang() -> void:
	const HIJAU := Color("1f8a5b")
	const KUNING := Color("d9b32c")
	const UJUNG := 9600.0
	var y0 := Lahan.LAYANG_Y.x
	var y1 := Lahan.LAYANG_Y.y
	var jalan := Perakit.new()
	var beton := Perakit.new()
	var p := Perakit.new()
	var naik := func(x: float, y: float, t := 0.0) -> Vector3: return di(x, y, Lahan.tinggi_layang(x) + t)
	for i in 60:
		var a := Lahan.LAYANG + i * 60.0
		var b := a + 60.0
		var ha := Lahan.tinggi_layang(a)
		var hb := Lahan.tinggi_layang(b)
		jalan.segi4(naik.call(a, y0, 0.02), naik.call(b, y0, 0.02), naik.call(b, y1, 0.02), naik.call(a, y1, 0.02))
		p.segi4(naik.call(a, 826, 0.03), naik.call(a + 30, 826, 0.03), naik.call(a + 30, 829, 0.03), naik.call(a, 829, 0.03), Color("dcdad0"))
		# kanstin hitam putih di kaki dinding, lalu dinding sampai setinggi jalan
		for sisi: float in [-1.0, 1.0]:
			var luar := y0 if sisi < 0 else y1
			for k in 2:
				p.kotak(di(a + 15 + k * 30, luar + sisi * 4, -0.02), Vector3(0.74, 0.22, 0.2), Color("d9d7cd") if k else Color("2b2c2e"))
			_dinding(beton, a, b, luar, sisi, -0.1, ha + 0.25, hb + 0.25, Color("b9b6ad"))
			_dinding(beton, a, b, luar - sisi * 12, -sisi, ha, ha + 0.25, hb + 0.25, Color("b9b6ad"), hb)
			_dinding(p, a, b, luar, sisi, ha + 0.25, ha + 1.15, hb + 1.15, HIJAU, hb + 0.25)
			_dinding(p, a, b, luar - sisi * 12, -sisi, ha + 0.25, ha + 1.15, hb + 1.15, HIJAU, hb + 0.25)
			var kiri := minf(luar, luar - sisi * 12)
			p.segi4(naik.call(a, kiri, 1.15), naik.call(b, kiri, 1.15), naik.call(b, kiri + 12, 1.15), naik.call(a, kiri + 12, 1.15), HIJAU.lightened(0.1))
			# motif: bulatan kuning di atas segitiga kuning
			for muka: Array in [[luar + sisi * 0.6, sisi], [luar - sisi * 12.6, -sisi]]:
				for k in 2:
					var x := a + 15 + k * 30
					_segi(p, naik.call(x, muka[0], 0.88), 0.12, 10, muka[1], KUNING)
					var m0: Vector3 = naik.call(x - 14, muka[0], 0.27)
					var m1: Vector3 = naik.call(x + 14, muka[0], 0.27)
					var atas: Vector3 = naik.call(x, muka[0], 0.7)
					if muka[1] > 0:
						p.segi4(atas, m1, m0, atas, KUNING)
					else:
						p.segi4(atas, m0, m1, atas, KUNING)
	# ujung pagar dan gerbang kuning pembatas tinggi
	var x0 := Lahan.LAYANG
	for y: float in [y0 + 6, y1 - 6]:
		p.kotak(di(x0, y, -0.05), Vector3(0.12, 1.2, 0.32), HIJAU)
		for dx: float in [30, 75]:
			p.batang(di(x0 + dx, y, 0), di(x0 + dx, y, 4.6), 0.16, KUNING)
		for t: float in [1.6, 2.6, 3.6, 4.55]:
			p.batang(di(x0 + 30, y, t), di(x0 + 75, y, t), 0.09, KUNING)
	for dx: float in [30, 75]:
		p.batang(di(x0 + dx, y0 + 6, 4.6), di(x0 + dx, y1 - 6, 4.6), 0.16, KUNING)
	# garis serong di ujung pemisah
	for sisi: float in [-1.0, 1.0]:
		var luar := y0 if sisi < 0 else y1
		for i in 5:
			p.kotak(di(x0 - 16 - i * 22, luar + sisi * -(6 + i * 1.5), 0.0), Vector3(0.14, 0.012, 0.75 - i * 0.12), Color("e6e4da"), Basis(Vector3.UP, sisi * 0.7))
	# rambu petunjuk hijau di atas tiang
	var t := di(x0 - 20, y0 + 6, 0)
	p.silinder(t, t + Vector3(0, 7.6, 0), 0.13, 0.11, Color("8d9396"), 10)
	for d: Array in [[-1.0, "Cipulir\nKby. Lama\nPdk. Indah"], [1.0, "Khusus\nJalur\nBusway"]]:
		var g := t + Vector3(-0.1, 0, d[0] * 1.55)
		p.batang(t + Vector3(0, 6.7, 0), g + Vector3(0.1, 6.7, d[0] * 0.8), 0.08, Color("8d9396"))
		p.kotak(g + Vector3(0, 5.3, 0), Vector3(0.05, 2.0, 2.4), Color("e9ece8"))
		p.kotak(g + Vector3(-0.01, 5.35, 0), Vector3(0.05, 1.9, 2.3), Color("0d6b4a"))
		_tulis(d[1], g + Vector3(-0.045, 6.58, 0), 1.9, 1.15, Color.WHITE, -PI / 2)
		var u := g + Vector3(-0.05, 5.48, d[0] * 0.9)  # panah serong ke bawah
		p.batang(u + Vector3(0, 0.4, -0.35 * d[0]), u, 0.07, Color.WHITE)
		p.batang(u, u + Vector3(0, 0.3, 0), 0.07, Color.WHITE)
		p.batang(u, u + Vector3(0, 0, -0.3 * d[0]), 0.07, Color.WHITE)
	# larangan masuk selain busway
	var l := di(x0 - 12, y1 - 6, 0)
	p.silinder(l, l + Vector3(0, 3.6, 0), 0.05, 0.05, Color("8d9396"), 8)
	p.silinder(l + Vector3(-0.05, 3.2, 0), l + Vector3(-0.08, 3.2, 0), 0.4, 0.4, Color("c8202a"), 22)
	p.kotak(l + Vector3(-0.09, 3.13, 0), Vector3(0.02, 0.14, 0.56), Color.WHITE)
	p.kotak(l + Vector3(-0.07, 2.25, 0), Vector3(0.04, 0.42, 0.9), Color.WHITE)
	_tulis("KECUALI\nBUSWAY", l + Vector3(-0.1, 2.46, 0), 0.8, 0.36, Color("1c1c1c"), -PI / 2)
	# lampu jalan dua lengan di dinding utara
	for i in 4:
		var x := x0 + 260 + i * 800
		var a: Vector3 = naik.call(x, y0 + 6, 0.9)
		p.silinder(a, a + Vector3(0, 8, 0), 0.11, 0.07, Color("8d9396"), 8)
		for s: float in [-1.0, 1.0]:
			p.batang(a + Vector3(0, 7.2, 0), a + Vector3(0, 7.8, 1.2 * s), 0.08, Color("8d9396"))
			p.batang(a + Vector3(0, 7.8, 1.2 * s), a + Vector3(0, 8.0, 2.4 * s), 0.08, Color("8d9396"))
			p.kotak(a + Vector3(0, 7.94, 2.7 * s), Vector3(0.24, 0.09, 0.8), Color("e8e4cf"))
	var f_beton := Perakit.foto("concrete_wall_008", 3.0, 1.0)
	pasang(beton, f_beton)
	pasang(jalan, f_beton, false)
	pasang(p)
	_padat.append(PackedFloat32Array([x0 * M, UJUNG * M, y0 * M - 0.2, y1 * M + 0.2, 1.6]))

## Bidang tegak sepanjang x menghadap `sisi`; tinggi atasnya boleh beda di kedua ujung.
func _dinding(p: Perakit, a: float, b: float, y: float, sisi: float, bawah: float, ta: float, tb: float, warna: Color, bawah_b := INF) -> void:
	var bb := bawah if bawah_b == INF else bawah_b
	if sisi > 0:
		p.segi4(di(a, y, ta), di(b, y, tb), di(b, y, bb), di(a, y, bawah), warna)
	else:
		p.segi4(di(b, y, tb), di(a, y, ta), di(a, y, bawah), di(b, y, bb), warna)

func _segi(p: Perakit, pusat: Vector3, r: float, n: int, sisi: float, warna: Color) -> void:
	for i in n:
		var a := pusat + Vector3(cos(TAU * i / n), sin(TAU * i / n), 0) * r
		var b := pusat + Vector3(cos(TAU * (i + 1) / n), sin(TAU * (i + 1) / n), 0) * r
		if sisi > 0:
			p.segi4(pusat, b, a, pusat, warna)
		else:
			p.segi4(pusat, a, b, pusat, warna)

func _perabot(nama: String, p: Vector3, putar: float, skala := 1.0) -> void:
	var n: Node3D = (load("res://aset/perabot/%s/%s.gltf" % [nama, nama]) as PackedScene).instantiate()
	n.position = p
	n.rotation.y = putar
	n.scale = Vector3.ONE * skala
	add_child(n)

func _neon_box(kunci: String, logo: String, pusat: Vector3, ukuran: Vector2, tebal: float) -> void:
	var p := Perakit.new()
	p.kotak(pusat - Vector3(0, ukuran.y / 2 + 0.06, 0), Vector3(ukuran.x + 0.12, ukuran.y + 0.12, tebal - 0.04), Color("2b2d31"))
	for s: float in [-1, 1]:
		p.batang(pusat + Vector3(ukuran.x * 0.35 * s, 0, -tebal), pusat + Vector3(ukuran.x * 0.35 * s, 0, 0), 0.08, Color("2b2d31"))
	pasang(p)
	var muka := Perakit.new()
	muka.kotak(pusat - Vector3(0, ukuran.y / 2, 0), Vector3(ukuran.x, ukuran.y, tebal), Color.WHITE)
	var putih := StandardMaterial3D.new()
	putih.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	putih.albedo_color = Color("fffdf6")
	pasang(muka, putih)
	var berkas := DataGame.teks("{%s}" % logo)
	var depan := pusat + Vector3(0, 0, tebal / 2 + 0.01)
	if berkas == "":
		_tulis("{%s}" % kunci, depan, ukuran.x * 0.9, ukuran.y * 0.8, Color("9a1b22"))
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
	badan.kotak(di(940, 1994, 5.0), Vector3(10, 2.4, 0.2), Color("f4f5f5"))
	_tulis("SHOWROOM MOBIL", di(940, 1990, 6.2), 9, 1.9, Color("d8232a"), PI)
	_tulis("{apartemen}", di(2790, 2238, 51.3), 16, 3, Color("7a2f1d"), PI)
	_tulis("HOTEL MELATI", di(165, 2076, 22.8), 7, 1.0, Color("8a5a2b"), PI)
	# pagar tepi jalan, bukaan di gerbang dealer dan apartemen
	for i in 200:
		var x := i * 20.0
		if (x > 860 and x < 1060) or (x > 2190 and x < 2410):
			continue
		badan.kotak(di(x, 1296, 0.15), Vector3(0.05, 1.1, 0.05), Color("23272a"))
	for r: Array in [[0, 860], [1060, 2190], [2410, 4000]]:
		for t: float in [0.35, 1.15]:
			badan.kotak(di((r[0] + r[1]) / 2.0, 1296, t), Vector3((r[1] - r[0]) * M, 0.05, 0.05), Color("23272a"))
	for d: Array in [["SHOWROOM", 1130, "ffffff", "c8102e"], ["{apartemen}", 2470, "7a2f1d", "fff3dc"], ["HOTEL MELATI", 260, "2a2320", "f0c96b"]]:
		badan.kotak(di(d[1], 1880, 0.15), Vector3(0.3, 5.5, 0.3), Color("7d8386"))
		badan.kotak(di(d[1], 1880, 5.5), Vector3(4.4, 1.5, 0.3), Color(str(d[2])))
		_tulis(d[0], di(d[1], 1873, 6.25), 3.9, 0.9, Color(str(d[3])), PI)
	pasang(badan)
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
					_tulis("{halte}", Vector3(c, LANTAI + 1.475, z + 0.07 * sisi), w * 0.86, 0.4, Color.WHITE, 0.0 if sisi > 0 else PI)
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
	_tulis("{halte}", Vector3(x0 - 0.19, ya - 0.52, zt), 3.3, 0.6, Color.WHITE, -PI / 2)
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
	pasang(p)
	var mk := Perakit.bahan(0.1)
	mk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mk.vertex_color_is_srgb = true
	mk.metallic_specular = 0.7
	pasang(kaca, mk, false)
	for x: float in [x0 + 6, x0 + 17]:
		lampu_di(Vector3(x, LANTAI + 2.9, zt), 11, 1.5, Color("dfeaff"))

## Titik berdiri ke-`i` di dalam halte, tersebar tapi tetap.
static func titik_halte(i: int) -> Vector3:
	var x0 := Lalin.HALTE_X * M - 2.175 * 4.5
	var baris := i % 4
	var kolom := (i * 7 / 4) % 10
	return Vector3(x0 + 1.5 + kolom * 1.95 + sin(i * 12.9) * 0.45 + baris * 0.3, LANTAI + 0.02, 18.4 + [0.85, 3.7, 1.75, 2.85][baris] + sin(i * 7.3) * 0.12)

## Jumlah penumpang yang menunggu di halte. Yang datang karena tamu kebanyakan penggemar.
func atur_penumpang(jumlah: int, dasar: int) -> void:
	while _penumpang.size() > jumlah:
		(_penumpang.pop_back() as Orang).queue_free()
	while _penumpang.size() < jumlah:
		var i := _penumpang.size()
		var o := Orang.new(Orang.sembarang(_acak, i >= dasar), ["diam", "tunggu", "ngobrol"][i % 3])
		o.position = titik_halte(i + 5)
		o.rotation.y = _acak.randf_range(-0.7, 0.7) + (PI if i % 4 in [0, 2] else 0.0)
		add_child(o)
		_penumpang.append(o)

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
	var m := pasang(r)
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
	pasang(p)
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
	pasang(p)
	lampu_di(di(1735, 372, 2.2), 8)
	lampu_di(di(1812, 818, 2.1), 7)

## Satu model tanaman digambar sekaligus di banyak tempat.
func _tanam(nama: String, letak: Array[Transform3D]) -> void:
	var asal: Node3D = (load("res://aset/model/%s.glb" % nama) as PackedScene).instantiate()
	var g: MeshInstance3D = asal.find_children("*", "MeshInstance3D")[0]
	var mesh: ArrayMesh = g.mesh.duplicate()
	for i in mesh.get_surface_count():
		var b: StandardMaterial3D = mesh.surface_get_material(i).duplicate()
		if b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			b.alpha_scissor_threshold = 0.4
			b.cull_mode = BaseMaterial3D.CULL_BACK
			b.backlight_enabled = true
			b.backlight = Color(0.2, 0.26, 0.06)
			b.roughness = 1.0
			b.metallic_specular = 0.1
		mesh.surface_set_material(i, b)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = letak.size()
	for i in letak.size():
		mm.set_instance_transform(i, letak[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	add_child(n)
	asal.free()

func _letak(x: float, y: float, s: float, t := 0.1) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _acak.randf() * TAU).scaled(Vector3(s, s * _acak.randf_range(0.92, 1.1), s)), di(x, y, t))

func _jalanan() -> void:
	var pohon: Array = [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	for t: Array in [[60, 180, 1.0], [600, 200, 1.0], [460, 60, 1.1], [100, 40, 1.2], [40, 830, .9], [3850, 120, 1.2], [3950, 180, 1.3], [-120, 200, 1.2], [-300, 820, 1.0], [4200, 160, 1.3],
		[1300, 1880, 1.0], [1540, 1870, 1.1], [1950, 1870, 1.0], [360, 1870, .9], [3560, 1870, 1.2], [3750, 1880, 1.1], [3920, 1860, 1.2], [1480, 1360, .8], [700, 1360, .85], [3000, 1360, .8], [3620, 1360, .9], [130, 1360, .85]]:
		(pohon[_acak.randi() % 3] as Array[Transform3D]).append(_letak(t[0], t[1], t[2]))
	for i in 3:
		_tanam("pohon%d" % (i + 1), pohon[i])
	var palem: Array[Transform3D] = []
	for x: float in [2150, 2350, 2620, 2900, 3200, 3450]:
		palem.append(_letak(x, 1900, 1.1))
	_tanam("palem", palem)
	var semak: Array[Transform3D] = []
	for i in 130:
		var x := i * 32.0 - 60
		if not ((x > 830 and x < 1090) or (x > 2160 and x < 2440)):
			semak.append(_letak(x, 1322, _acak.randf_range(0.7, 1.0), 0.12))
	_tanam("semak", semak)
	var rumput: Array[Transform3D] = []
	for i in (250 if ringan() else 700):
		var petak: Array = [[-400, 200, 740, 915], [1660, Lahan.MEDIAN_HABIS, 738, 760], [1660, Lahan.MEDIAN_HABIS, 900, 920], [0, 150, 40, 365], [380, 650, 40, 325], [0, 4000, 1294, 1312], [2160, Lahan.MEDIAN_HABIS, 740, 920]][i % 7]
		var x := _acak.randf_range(petak[0], petak[1])
		if x < 1990 or x > 2140:
			rumput.append(_letak(x, _acak.randf_range(petak[2], petak[3]), _acak.randf_range(0.35, 0.9), 0.14))
	_tanam("rumput", rumput)
	for d: Array in [[2480, 392], [2520, 330], [1500, 380]]:
		_perabot("trashbag", di(d[0], d[1], 0.15), d[0], 1.0)
	for x: float in [2710, 2850, 3040, 3390, 1060, 2270]:
		_perabot("potted_plant_04", di(x, 102 if x > 2500 else 350, 0.15), x, 1.3)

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
	_tulis("{kampus}", di(326, 341, 3.9), 5.0, 0.7, Color.WHITE)
	p.kotak(di(452, 310, 0.15), Vector3(1.4, 2.3, 1.2), Color("f0ead9"))
	p.kotak(di(452, 310, 2.45), Vector3(1.7, 0.2, 1.5), Color("1d3f7a"))
	# tembok parkir ruko di antara warkop dan es buah
	p.kotak(di(3403, 140, 0.15), Vector3(1.15, 2.4, 0.2), Color("c9c0a8"))
	p.kotak(di(3403, 145, 1.1), Vector3(1.1, 0.75, 0.12), Color("d5281e"))
	var l := Perakit.tulis("PARKIR KHUSUS\nPELANGGAN RUKO", 1.0, 0.5, Color.WHITE)
	l.position = di(3403, 148, 1.48)
	add_child(l)
	# tiang listrik, kabel semrawut
	var tiang: Array[int] = [-300, 140, 655, 1060, 1480, 1945, 2258, 2700, 3030, 3390, 3800, 4200]
	var kabel := Color("17181a")
	for i in tiang.size():
		var a := di(tiang[i], 441, 0.1)
		_padat.append(PackedFloat32Array([a.x - 0.4, a.x + 0.4, a.z - 0.4, a.z + 0.4, 9.0]))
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
	for x: float in [120, 2150, 3480]:
		var a := di(x, 745 if x == 2150 else 828, 0.1)
		_padat.append(PackedFloat32Array([a.x - 0.4, a.x + 0.4, a.z - 0.4, a.z + 0.4, 7.0]))
		p.silinder(a, a + Vector3(0, 7.5, 0), 0.13, 0.08, Color("5c6468"), 8)
		for s: float in [-1.0, 1.0]:
			p.batang(a + Vector3(0, 7.4, 0), a + Vector3(0, 7.8, 2.2 * s), 0.09, Color("5c6468"))
			p.kotak(a + Vector3(0, 7.72, 2.4 * s), Vector3(0.28, 0.1, 0.8), Color("e8e4cf"))
		lampu_di(a + Vector3(0, 7.2, 0), 17, 2.2)
	pasang(p)
	for d: Array in [[720, 352, 0], [775, 350, 4], [1110, 352, 1], [1165, 350, 3], [1220, 352, 5], [2110, 352, 2], [2165, 350, 0], [2320, 352, 3], [2375, 350, 4], [2590, 300, 1], [2640, 302, 0], [2690, 300, 5], [3150, 130, 0], [3162, 180, 2], [3418, 250, 4], [3444, 250, 3]]:
		_kendaraan(Armada.motor(d[2], false), d[0], d[1], PI / 2 + _acak.randf_range(-0.2, 0.2))
	_kendaraan(Armada.mobil(3), 3560, 350, 3.1)
	_kendaraan(Armada.mobil(6), 3740, 320, PI / 2)
