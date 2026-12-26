class_name Kota
extends Node3D
## Lingkungan 3D sekitar halte: tanah, gedung, halte barat, pohon, kabel, langit, dan lampu.
## Letak dalam piksel peta (1 m = 40 px). Daftar gedung dari data/gedung.json, nama dari data/merek.json.

const M := 1.0 / Lahan.METER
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
var _aspal: ORMMaterial3D
var _genangan := MeshInstance3D.new()
var basah := 0.0  ## 0 kering, 1 jalan tergenang; naik saat hujan, kering pelan-pelan
var banjir := 0.0  ## 0 surut, 1 jalan depan kampus terendam
var _banjir: MeshInstance3D
var mendung := 0.0  ## 0 cerah, 1 hujan deras
var _mendung_langit := 0.0
var _lampu: Array[OmniLight3D] = []
var halte: Dictionary = {}  ## id tempat: Halte
var kontrakan: Ruang
var bengkel := Node3D.new()
var _peneduh: Array = []  ## [pemilik, kotak di ruang pemiliknya]; hujan tidak jatuh di bawah sisi atasnya
var tenda := Node3D.new()  ## bagian bengkel yang pergi bersama Pak Dirman
var bahan_bangunan := Node3D.new()
var _bahan_huruf: StandardMaterial3D
var _jam_langit := -9.0
var _acak := RandomNumberGenerator.new()

func _ready() -> void:
	_acak.seed = 13
	_cahaya()
	_siapkan_bahan()
	_tanah()
	_gedung()
	for id: String in Keadaan.URUTAN:
		halte[id] = Halte.new(self, id) if Keadaan.utama(id) else HaltePinggir.new(self, id)
		add_child(halte[id])
	Lahan.kedua = true
	halte["utama2"].transform = Lahan.pose()
	Lahan.kedua = false
	_warung()
	_bengkel()
	_jalanan()
	set_jam(8.0)

## Browser dan HP memakai renderer ringan: bayangan lebih dekat dan benda jauh tidak digambar.
static func ringan() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"

## [baris gambar 3D, gambar per detik], dari yang paling bagus. Turun sendiri kalau perangkatnya tidak kuat.
const MUTU := [[900.0, 60], [720.0, 60], [600.0, 30]]
static var _mutu := 0
var _berat := 0  ## detik berturut-turut di bawah 45 gambar per detik

func _enter_tree() -> void:
	if ringan():
		RenderingServer.directional_shadow_atlas_set_size(2048, true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
		var layar := get_viewport()
		layar.mesh_lod_threshold = 6.0
		layar.msaa_3d = Viewport.MSAA_DISABLED
		get_window().size_changed.connect(_atur_resolusi)
		_atur_resolusi()
		var t := Timer.new()
		t.autostart = true
		t.timeout.connect(_awasi)
		add_child(t)

func _awasi() -> void:
	_berat = _berat + 1 if Engine.get_frames_per_second() < 45 else 0
	if _berat >= 4 and _mutu < MUTU.size() - 1:
		_berat = 0
		_mutu += 1
		_atur_resolusi()

func _atur_resolusi() -> void:
	Engine.max_fps = MUTU[_mutu][1]
	get_viewport().scaling_3d_scale = clampf(MUTU[_mutu][0] / get_window().size.y, 0.3, 1.0)

## Warna titik di model disimpan sRGB supaya warna gelap tidak pecah.
static func warna_titik(n: Node) -> void:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var b := m.mesh.surface_get_material(i) as StandardMaterial3D
			if not b:
				continue
			# Sebagian impor GLB mempertahankan COLOR_0 tanpa mengaktifkannya pada bahan.
			var mesh := m.mesh as ArrayMesh
			if mesh and (mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR) != 0:
				b.vertex_color_use_as_albedo = true
			if b.vertex_color_use_as_albedo:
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
static func tertutup(p: Vector3, dari: Vector3) -> bool:
	for k in _padat:
		if p.x > k[0] and p.x < k[1] and p.z > k[2] and p.z < k[3] and p.y < k[4] and (k.size() < 6 or p.y > k[5]):
			return true
	return p.y < 0.3 or Halte.menutup(p, dari)

func _siapkan_bahan() -> void:
	var naik := func(m: ORMMaterial3D, kali: float) -> ORMMaterial3D:
		m.albedo_color = Color(kali, kali, kali)
		return m
	bahan["dinding"] = naik.call(Perakit.foto("painted_plaster_wall", 3.2, 0.8), 1.45)
	bahan["rolling"] = naik.call(Perakit.foto("worn_shutter", 2.0, 1.2), 3.4)
	bahan["genteng"] = Perakit.foto("clay_roof_tiles_02", 3.0)
	bahan["seng"] = naik.call(Perakit.foto("corrugated_iron_02", 1.6, 1.4), 1.7)
	bahan["ubin"] = naik.call(Perakit.foto("concrete_floor_worn_001", 2.5, 0.5), 2.2)
	bahan["kayu"] = naik.call(Perakit.foto("brown_planks_05", 1.6), 1.6)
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

func jam() -> float:
	return _jam_langit

func lampu_di(p: Vector3, jarak: float, kuat := 1.6, warna := Color("ffc987"), induk: Node3D = self) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.omni_range = jarak
	l.light_color = warna
	l.set_meta("kuat", kuat)
	if induk != self:
		l.set_meta("siang", 0.8)  # lampu dalam halte menyala sepanjang hari
	_lampu.append(l)
	induk.add_child(l)
	_jam_langit = -9.0  # lampu baru ikut terang langit pada giliran berikutnya

## Lampu halte lama dibuang sebelum halte dibangun ulang.
func lupakan_lampu(h: Node) -> void:
	_lampu.assign(_lampu.filter(func(l: OmniLight3D) -> bool: return not h.is_ancestor_of(l)))

## Benda di semua halte yang tidak bisa ditembus.
func halangan() -> Array[Rect2]:
	var h: Array[Rect2] = []
	for x: Halte in halte.values():
		h.append_array(x.halangan)
	return h

func bahan_huruf() -> StandardMaterial3D:
	if _bahan_huruf == null:
		_bahan_huruf = StandardMaterial3D.new()
		_bahan_huruf.albedo_color = Color.WHITE
		_bahan_huruf.emission_enabled = true
		_bahan_huruf.emission = Color("dfe8ff")
		_menyala.append(_bahan_huruf)
	_jam_langit = -9.0
	return _bahan_huruf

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
	_env.tonemap_mode = Environment.TONE_MAPPER_AGX
	_env.tonemap_agx_contrast = 1.45
	_env.tonemap_exposure = 0.86
	_env.fog_enabled = true
	_env.fog_density = 0.0055
	_env.fog_sky_affect = 0.0
	_env.glow_enabled = true
	_env.glow_intensity = 0.35
	_env.glow_hdr_threshold = 1.3
	_env.ssao_enabled = true
	_env.ssao_radius = 1.4
	_env.ssao_intensity = 2.2
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 1.0
	_env.adjustment_contrast = 1.04
	var w := WorldEnvironment.new()
	w.environment = _env
	add_child(w)
	_matahari.shadow_enabled = true
	_matahari.shadow_opacity = 0.78  # langit berasap melunakkan bayangan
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
		_langit.set_shader_parameter("kuat", 1.45)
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
			_env.fog_light_color = Color("d6d3ca").lerp(Color("e2b795"), sore)
			_env.fog_light_energy = maxf(terang, 0.05) * 0.8
			_env.ambient_light_energy = 1.35 * lerpf(a[5], b[5], t) * (1.0 + (1.0 - minf(terang, 1.0)) * (1.2 if ringan() else 0.0))
			_env.ambient_light_sky_contribution = clampf(terang * 1.6, 0.25, 1.0)
			_matahari.light_color = (a[3] as Color).lerp(b[3], t)
			_matahari.light_energy = lerpf(a[4], b[4], t) * (0.6 if ringan() else 0.8) * (1.0 - mendung * 0.85)
			var malam := lerpf(a[6], b[6], t)
			# Lewati peta bayangan matahari saat sinarnya hampir padam.
			_matahari.shadow_enabled = _matahari.light_energy >= 0.035
			Armada.lampu.emission_energy_multiplier = malam * 2.0
			for m in _menyala:
				m.emission_energy_multiplier = malam * 1.5
			for l in _lampu:
				var nyala := maxf(malam, l.get_meta("siang", 0.0))
				l.visible = nyala > 0.02
				l.light_energy = float(l.get_meta("kuat")) * nyala
			break
	# Pagi dari timur, sore dari barat, dan rendah di ujung hari supaya bayangannya panjang.
	var siang := clampf(1.0 - absf(jam - 12.0) / 6.5, 0, 1)
	_matahari.rotation = Vector3(deg_to_rad(-14 - 46 * siang), deg_to_rad(clampf((12.0 - jam) * 14.0, -80, 80)), 0)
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
	const SIMPANG := Vector2(-160, 440)  # simpang depan kampus dicor beton
	for y: Array in [[450, 730], [925, 1205]]:
		datar.call(aspal, A, SIMPANG.x, y[0], y[1], 0.0)
		datar.call(aspal, SIMPANG.y, B, y[0], y[1], 0.0)
		# tambalan, retakan halus, dan bekas oli
		for i in 34:
			var x := _acak.randf_range(-400, 4400)
			var yy := _acak.randf_range(y[0] + 12, y[1] - 60)
			var g := _acak.randf_range(0.55, 0.85)
			var x1 := x + _acak.randf_range(50, 260)
			var y1 := yy + _acak.randf_range(24, 56)
			if x1 < SIMPANG.x or x > SIMPANG.y:
				datar.call(aspal, x, x1, yy, y1, 0.003 + i * 0.0001, Color(g, g, g))
		for x in range(-1200, 7200, 100):
			if x + 50 > SIMPANG.x and x < SIMPANG.y:
				continue
			datar.call(cat, x, x + 50, (y[0] + y[1]) / 2.0 - 2, (y[0] + y[1]) / 2.0 + 2, 0.008, Color("c4c1b5"))
		var tepi: float = y[0] + 17 if y[0] < 700 else y[1] - 20
		# got beton di tepi jalan, dan sambungan cor memanjang
		var got: float = 450.0 if y[0] < 700 else 1191.0
		for x in range(-1200, 7200, 120):
			if x + 120 <= SIMPANG.x or x >= SIMPANG.y:
				var k := _acak.randf_range(0.72, 0.95)
				datar.call(beton, x, x + 118, got, got + 14, 0.005, Color("a39c8c") * k)
		datar.call(cat, 440, 7200, y[0] + 186.0, y[0] + 187.4, 0.0075, Color("4a4945"))
		datar.call(cat, -1200, 7200, tepi, tepi + 3, 0.008, Color("bdbaae"))
		for i in 12:
			var yy: float = y[0] + 12 + i * 21.8
			datar.call(cat, 2010, 2120, yy, yy + 12, 0.009, Color("cfccc0"))
	for i in 34:
		datar.call(cat, 170, 280, 462 + i * 21.8, 474 + i * 21.8, 0.009, Color("cfccc0"))
	for z: Rect2 in [Lahan.ZEBRA, Lahan.ZEBRA_KAMPUS]:
		datar.call(cat, z.position.x - 30, z.position.x - 22, 455, 725, 0.009, Color("cfccc0"))
		datar.call(cat, z.end.x + 22, z.end.x + 30, 930, 1200, 0.009, Color("cfccc0"))
	# pelat beton simpang: celah melintang tiap 5 m, celah memanjang tiap lajur
	datar.call(beton, SIMPANG.x, SIMPANG.y, 450, 1205, 0.0, Color("aaa69c"))
	for x in range(int(SIMPANG.x), int(SIMPANG.y) + 1, 200):
		datar.call(cat, x, x + 1.6, 450, 1205, 0.006, Color("55534e"))
	for y: float in [545, 640, 735, 922, 1016, 1110]:
		datar.call(cat, SIMPANG.x, SIMPANG.y, y, y + 1.6, 0.006, Color("55534e"))
	# trotoar, halaman, median
	# jalan masuk kampus memotong trotoar dan turun rata ke aspal
	datar.call(paving, A, 240, 292, 450, 0.15)
	datar.call(paving, 412, 2500, 292, 450, 0.15)
	datar.call(beton, 240, 412, 292, 436, 0.15, Color("b9b4a8"))
	beton.segi4(di(240, 436, 0.15), di(412, 436, 0.15), di(412, 452, 0.005), di(240, 452, 0.005), Color("b9b4a8"))
	datar.call(paving, 3560, B, 292, 450, 0.15)
	datar.call(beton, 2500, 3560, 260, 450, 0.15, Color("d8cdb8"))
	datar.call(beton, 660, B, -900, 292, 0.13)
	datar.call(beton, 2700, 3650, -20, 261, 0.15, Color("c9c2b4"))
	datar.call(rumput, A, 150, -900, 292, 0.15)
	datar.call(beton, 150, 370, -900, 292, 0.15)
	datar.call(rumput, 370, 660, -900, 292, 0.15)
	datar.call(beton, 345, 1650, 730, 925, 0.15)
	const T := Lahan.TENGAH_JALAN
	var r := Lahan.RUNCING
	datar.call(tanah, 1650, r.x, 730, 925, 0.15)
	datar.call(beton, 2480, 3785, 730, 925, 0.155)  # lahan Halte Utama 2
	datar.call(aspal, A, SIMPANG.x, 730, 925, 0.0)
	datar.call(rumput, A, Lahan.BUKAAN.x, T - 26, T + 26, 0.15)
	cat.kotak(di(Lahan.BUKAAN.x - 3, T, -0.02), Vector3(0.16, 0.2, 1.3), Color("d9d7cd"))
	# ujung halte membulat: kanstin mengikuti lengkung, pot besar, dan tandon air di atas rangka besi
	var pusat := Vector2(Lahan.BUKAAN.y + Lahan.UJUNG_BULAT, T)
	for i in 12:
		var a0 := PI / 2 + PI * i / 12
		var a1 := PI / 2 + PI * (i + 1) / 12
		var t0 := pusat + Vector2(cos(a0) * Lahan.UJUNG_BULAT, sin(a0) * 97.5)
		var t1 := pusat + Vector2(cos(a1) * Lahan.UJUNG_BULAT, sin(a1) * 97.5)
		beton.segi4(di(t0.x, t0.y, 0.15), di(t1.x, t1.y, 0.15), di(pusat.x, pusat.y, 0.15), di(pusat.x, pusat.y, 0.15))
		var tg := (t0 + t1) / 2
		cat.kotak(di(tg.x, tg.y, -0.02), Vector3(t0.distance_to(t1) * M, 0.2, 0.16), Color("b5b1a6") if i % 2 else Color("45443f"), Basis(Vector3.UP, -(t1 - t0).angle()))
	for d: Array in [[318, 782], [316, 812]]:
		beton.silinder(di(d[0], d[1], 0.15), di(d[0], d[1], 0.7), 0.24, 0.34, Color("a5a299"), 16)
		beton.silinder(di(d[0], d[1], 0.7), di(d[0], d[1], 0.78), 0.38, 0.38, Color("a5a299"), 16)
	var tn := di(334, 858, 0.15)
	for x: float in [-0.4, 0.4]:
		for z: float in [-0.4, 0.4]:
			cat.batang(tn + Vector3(x, 0, z), tn + Vector3(x, 1.35, z), 0.05, Color("5c6468"))
	cat.kotak(tn + Vector3(0, 1.35, 0), Vector3(1.0, 0.06, 1.0), Color("5c6468"))
	cat.silinder(tn + Vector3(0, 1.41, 0), tn + Vector3(0, 2.3, 0), 0.46, 0.46, Color("2b62c4"), 18)
	cat.silinder(tn + Vector3(0, 2.3, 0), tn + Vector3(0, 2.45, 0), 0.46, 0.2, Color("3a74d8"), 18)
	for i in 2:
		cat.silinder(tn + Vector3(0, 1.62 + i * 0.3, 0), tn + Vector3(0, 1.65 + i * 0.3, 0), 0.475, 0.475, Color("1c4694"), 18)
	tanah.segi4(di(r.x, T - 97.5, 0.15), di(r.y, T - Lahan.PEMISAH, 0.15), di(r.y, T + Lahan.PEMISAH, 0.15), di(r.x, T + 97.5, 0.15))
	datar.call(beton, r.y, Lahan.LAYANG, T - Lahan.PEMISAH, T + Lahan.PEMISAH, 0.15, Color("b9b4a8"))
	for s: float in [-1.0, 1.0]:  # garis putih mengikuti tepi median
		for a: Array in [[-1200.0, Lahan.BUKAAN.x], [345.0, r.x], [r.x, r.y], [r.y, Lahan.LAYANG]]:
			var g0 := T + s * (Lahan.setengah_median(a[0]) + 9.5) - 1.5
			var g1 := T + s * (Lahan.setengah_median(a[1]) + 9.5) - 1.5
			cat.segi4(di(a[0], g0, 0.008), di(a[1], g1, 0.008), di(a[1], g1 + 3, 0.008), di(a[0], g0 + 3, 0.008), Color("bdbaae"))
	datar.call(paving, 1990, 2140, 730, 925, 0.156)
	datar.call(aspal, r.x, B, 730, 925, 0.0)
	datar.call(cat, 1650, 2010, 772, 784, 0.158, Color("e0ac2c"))
	datar.call(cat, 2059, 2071, 730, 925, 0.162, Color("e0ac2c"))
	datar.call(paving, A, B, 1205, 1330, 0.15)
	datar.call(rumput, A, B, 1330, 1385, 0.15)
	for g: Array in [[860, 1060], [2190, 2410]]:
		datar.call(beton, g[0], g[1], 1328, 1386, 0.154)
	datar.call(beton, A, B, 1385, 4200, 0.15)
	for i in 28:
		datar.call(cat, 1560 + i * 88, 1564 + i * 88, 1420, 1600, 0.158, Color("c4c1b5"))
	# kanstin beton bercat hitam putih, tiap potong satu meter
	for y: float in [447, 1202]:
		for i in 200:
			if y < 500 and i > 55 and i < 60:  # jalan masuk kampus
				continue
			cat.kotak(di(i * 40 - 1980, y, -0.02), Vector3(0.985, 0.2, 0.16), Color("b5b1a6") if i % 2 else Color("45443f"))
		cat.kotak(di(-3000, y, -0.02), Vector3(50, 0.19, 0.16), Color("a9a69c"))
		cat.kotak(di(7800, y, -0.02), Vector3(90, 0.19, 0.16), Color("a9a69c"))
	for s: float in [-1.0, 1.0]:
		cat.kotak(di(-3000, T + s * 23, -0.02), Vector3(50, 0.19, 0.16), Color("a9a69c"))
		for i in 200:
			var x := i * 40.0 - 1980
			if x > Lahan.BUKAAN.x and x < 345:
				continue
			var serong := atan2(97.5 - Lahan.PEMISAH, r.y - r.x) if x > r.x and x < r.y else 0.0
			cat.kotak(di(x, T + s * (Lahan.setengah_median(x) - 3), -0.02), Vector3(0.985, 0.2, 0.16), Color("b5b1a6") if i % 2 else Color("45443f"), Basis(Vector3.UP, s * serong))
	cat.kotak(di(Lahan.LAYANG - 3, T, -0.02), Vector3(0.16, 0.2, 0.75), Color("d9d7cd"))
	# pot semen di atas separator
	for x in range(int(r.y) + 60, int(Lahan.LAYANG) - 60, 260):
		beton.silinder(di(x, T, 0.15), di(x, T, 0.62), 0.19, 0.28, Color("b98f7c"), 14)
		beton.silinder(di(x, T, 0.62), di(x, T, 0.7), 0.31, 0.31, Color("a9836f"), 14)
		beton.silinder(di(x, T, 0.7), di(x, T, 0.705), 0.27, 0.27, Color("3b2c22"), 14)
	# tutup gorong-gorong
	for x: float in [560, 1240, 1880, 2700, 3300]:
		cat.silinder(di(x, 620, -0.05), di(x, 620, 0.006), 0.36, 0.36, Color("4a4b4c"), 20)
	var f_aspal := Perakit.foto("asphalt_02", 5.0, 1.0)
	_aspal = f_aspal
	f_aspal.normal_scale = 0.6
	_siapkan_genangan()
	becek(0.0)
	var f_cat := Perakit.foto("painted_plaster_wall", 1.6, 1.0)
	f_cat.albedo_color = Color(1.15, 1.15, 1.15)
	var f_beton := Perakit.foto("concrete_wall_008", 5.0, 0.8)
	f_beton.albedo_color = Color(0.92, 0.92, 0.95)
	var f_paving := Perakit.foto("concrete_pavers_02", 2.4, 1.0)
	f_paving.albedo_color = Color(1.25, 1.25, 1.28)
	for d: Array in [[aspal, f_aspal], [paving, f_paving], [beton, f_beton], [tanah, Perakit.foto("brown_mud_leaves_01", 3.0)], [rumput, Perakit.foto("leafy_grass", 3.0)], [cat, f_cat]]:
		pasang(d[0], d[1], false)

## Genangan di aspal: bercak tak beraturan di pinggir kanstin dan cekungan, melebar bersama hujan.
func _siapkan_genangan() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 46:
		var x := _acak.randf_range(-700, 4300)
		var y: float = [468, 712, 942, 1186, 560, 1090][i % 6] + _acak.randf_range(-6, 6)
		var pinggir := i % 6 < 4
		var r := Vector2(_acak.randf_range(1.2, 3.4), _acak.randf_range(0.3, 0.42) if pinggir else _acak.randf_range(0.5, 0.9))
		var c := di(x, y, 0.014)
		for k in 20:
			for v: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * k / 20), Vector2.from_angle(TAU * (k + 1) / 20)]:
				st.set_normal(Vector3.UP)
				st.set_color(Color(1, 1, 1, 1.0 - v.length()))
				st.add_vertex(c + Vector3(v.x * r.x, 0, v.y * r.y) * 1.3)
	_genangan.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://aset/pbr/genangan.gdshader")
	_genangan.material_override = m
	_genangan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_genangan)
	# Banjir depan kampus: satu lembar air keruh yang naik sampai menutup trotoar.
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const KOTAK := Rect2(-2.6, 6.8, 13.6, 27.0)
	const PETAK := Vector2i(14, 26)
	for i in PETAK.x * PETAK.y:
		for t: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var u := Vector2(Vector2i(i % PETAK.x, i / PETAK.x) + t) / Vector2(PETAK)
			var tepi := minf(minf(u.x, 1 - u.x) * KOTAK.size.x, minf(u.y, 1 - u.y) * KOTAK.size.y)
			st.set_normal(Vector3.UP)
			st.set_color(Color(1, 1, 1, clampf(tepi / 2.2, 0, 1)))
			st.add_vertex(Vector3(KOTAK.position.x + u.x * KOTAK.size.x, 0, KOTAK.position.y + u.y * KOTAK.size.y))
	_banjir = MeshInstance3D.new()
	_banjir.mesh = st.commit()
	_banjir.material_override = m.duplicate()
	_banjir.material_override.set_shader_parameter("keruh", 0.75)
	_banjir.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_banjir)

## Penuh setelah sekitar 25 detik hujan, kering lagi dalam semenit setelah reda.
func becek(delta: float) -> void:
	basah = move_toward(basah, mendung, delta / (25.0 if mendung > basah else 60.0))
	_genangan.visible = basah > 0.02
	_genangan.material_override.set_shader_parameter("basah", basah)
	_genangan.material_override.set_shader_parameter("hujan", mendung)
	_banjir.visible = banjir > 0.02
	_banjir.position.y = 0.26 * banjir
	_banjir.material_override.set_shader_parameter("basah", minf(banjir * 2, 1))
	_banjir.material_override.set_shader_parameter("hujan", mendung)
	var t := lerpf(1.12, 0.8, basah)
	_aspal.albedo_color = Color(t, t, t)

# ---------- Gedung ----------

## Isi ruangan dan dinding yang menahan kameranya: kiri, kanan, belakang, muka di kiri kanan pintu, lalu plafon.
func _ruang(n: String) -> void:
	var r := Ruang.new(self, n)
	add_child(r)
	if n == "kontrakan":
		kontrakan = r
	var a := Vector2(Lahan.RUANG[n]["asal"]) * M
	var w: float = Lahan.RUANG[n]["w"] / 2
	var d: float = Lahan.RUANG[n]["d"]
	var x: float = a.x + Lahan.RUANG[n]["pintu"]
	for k: Array in [[a.x - w - 0.3, a.x - w + 0.1, a.y - d, a.y, 14], [a.x + w - 0.1, a.x + w + 0.3, a.y - d, a.y, 14], [a.x - w, a.x + w, a.y - d - 1.6, a.y - d + 0.1, 14],
		[a.x - w, x - 0.42, a.y - 0.25, a.y + 0.1, 14], [x + 0.42, a.x + w, a.y - 0.25, a.y + 0.1, 14], [a.x - w, a.x + w, a.y - d, a.y + 0.1, 14, 2.6 if n == "kontrakan" else 3.15]]:
		_padat.append(PackedFloat32Array(k))

func _gedung() -> void:
	var data: Dictionary = DataGame.ambil("gedung")
	_padat.clear()
	var u := Gedung.new(self)
	for g: Dictionary in data["utara"]:
		u.buat(g)
		if not Lahan.RUANG.has(g["isi"]):
			_padat.append(PackedFloat32Array([g["x"] * M - 0.1, (g["x"] + g["w"]) * M + 0.1, (g["muka"] - g["d"]) * M, g["muka"] * M + 0.35, 14]))
	for n: String in Lahan.RUANG:
		_ruang(n)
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
	_neon_box("studio", "logo_studio", di(3290, 0, 8.75), Vector2(3.9, 1.95), 0.4)
	_neon_box("kantor", "logo_kantor", di(3290, 0, 5.75), Vector2(4.3, 0.98), 0.4)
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
	lampu_di(di(3290, 90, 3.0), 9, 1.7)
	# petak parkir di halaman ruko yang mundur
	var g := Perakit.new()
	for i in Lahan.PARKIR.size():
		var m := Lahan.PARKIR[i]
		for s: float in [-1.0, 1.0]:
			g.kotak(di(m.x + s * 47, m.y, 0.15), Vector3(0.09, 0.012, 4.9), Color("cfccc0"))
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
		p.segi4(naik.call(a, 826, 0.03), naik.call(a + 30, 826, 0.03), naik.call(a + 30, 829, 0.03), naik.call(a, 829, 0.03), Color("c4c1b5"))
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
			p.kotak(di(x0 - 16 - i * 22, luar + sisi * -(6 + i * 1.5), 0.0), Vector3(0.14, 0.012, 0.75 - i * 0.12), Color("cfccc0"), Basis(Vector3.UP, sisi * 0.7))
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

func _perabot(nama: String, p: Vector3, putar: float, skala := 1.0, induk: Node3D = self) -> void:
	var n: Node3D = (load("res://aset/perabot/%s/%s.gltf" % [nama, nama]) as PackedScene).instantiate()
	n.position = p
	n.rotation.y = putar
	n.scale = Vector3.ONE * skala
	induk.add_child(n)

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
		badan.kotak(di(x, 1336, 0.15), Vector3(0.05, 1.1, 0.05), Color("23272a"))
	for r: Array in [[0, 860], [1060, 2190], [2410, 4000]]:
		for t: float in [0.35, 1.15]:
			badan.kotak(di((r[0] + r[1]) / 2.0, 1336, t), Vector3((r[1] - r[0]) * M, 0.05, 0.05), Color("23272a"))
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

# ---------- Warung, tenda, jalanan ----------

## Mendaftarkan atap. `a` dan `b` pojok berseberangan; ikut hilang bersama pemiliknya.
func teduhi(a: Vector3, b: Vector3, milik: Node3D = self) -> void:
	_peneduh.append([milik, AABB(a, b - a).abs()])

## Atap di sekitar `p`, di ruang dunia.
func atap_dekat(p: Vector3, jarak: float) -> Array[AABB]:
	_peneduh = _peneduh.filter(func(a: Array) -> bool: return is_instance_valid(a[0]) and not a[0].is_queued_for_deletion())
	var kotak := AABB(p - Vector3.ONE * jarak, Vector3.ONE * jarak * 2)
	var h: Array[AABB] = []
	for a: Array in _peneduh:
		if a[0].is_visible_in_tree():
			var k: AABB = a[0].global_transform * a[1]
			if k.intersects(kotak):
				h.append(k)
	return h

## Tenda, kursi, dan tumpukan bahan Pak Dirman. Dunia memindahkannya mengikuti Lahan.dirman().
func _bengkel() -> void:
	var p := Perakit.new()
	var t := Vector3(0, 0, -0.075)
	for x: float in [-1.5, 1.5]:
		for z: float in [-0.9, 0.9]:
			p.batang(t + Vector3(x, 0, z), t + Vector3(x, 2.25, z), 0.06, Color("b7bec1"))
	p.limas(t + Vector3(-0.2, 2.25, -0.1), t + Vector3(0.2, 2.95, 0.1), 1.6, Color("2b6cb3"), Color("4a8ad0"))
	p.kotak(t + Vector3(0.95, 0, 0.1), Vector3(0.7, 0.65, 0.5), Color("8a6236"))
	p.kotak(t + Vector3(0.95, 0.66, 0.1), Vector3(0.6, 0.02, 0.42), Color("eceadf"))
	teduhi(t + Vector3(-1.75, 0, -1.65), t + Vector3(1.75, 2.3, 1.65), tenda)
	_perabot("plastic_monobloc_chair_01", Vector3.ZERO, 0.0, 1.0, tenda)
	tenda.add_child(p.jadi())
	lampu_di(Vector3(0, 1.95, 0.075), 7, 1.6, Color("ffc987"), tenda)
	# tumpukan bahan
	p = Perakit.new()
	var b := Vector3(-2, 0, 1.95)
	for i in 6:
		p.kotak(b + Vector3(0.02 * i, i * 0.08, -0.05), Vector3(2.3, 0.07, 0.55), Color("b98a55") if i % 2 else Color("d1a56c"))
	for i in 5:
		p.batang(b + Vector3(-0.9 + i * 0.12, 0.5, 0.25), b + Vector3(1.0 + i * 0.05, 0.52, -0.3), 0.06, Color("8f959a"))
	p.kotak(b + Vector3(0.75, 0.48, 0.05), Vector3(0.45, 0.28, 0.3), Color("c8261c"))
	bahan_bangunan.add_child(p.jadi())
	bengkel.add_child(tenda)
	bengkel.add_child(bahan_bangunan)
	bengkel.position = di(Lahan.dirman().x, Lahan.dirman().y, 0.15)
	add_child(bengkel)

func _warung() -> void:
	Jajanan.new(self)
	_kontrakan_luar()

## Rumah petak berderet di ujung gang: atap genteng, teras, jemuran, dan gang sempit di antara dua ruko.
func _kontrakan_luar() -> void:
	const CAT := Color("9fc4b7")
	const LIS := Color("5f8f86")
	const KAYU := Color("8a5530")
	var o := di(Lahan.KONTRAKAN.x - 40, Lahan.RUANG["kontrakan"]["asal"].y, 0.15)
	var isi := {}
	for b: String in ["polos", "dinding", "genteng", "kayu", "seng", "kaca", "nyala"]:
		isi[b] = Perakit.new()
		isi[b].ubah = Transform3D(Basis.IDENTITY, o)
	var p: Perakit = isi["polos"]
	var t: Perakit = isi["dinding"]
	var kayu: Perakit = isi["kayu"]
	var lebar: float = Lahan.RUANG["kontrakan"]["w"]
	var dalam: float = Lahan.RUANG["kontrakan"]["d"]
	for u in [-1, 0, 1]:  # tiga petak; yang tengah punya pemain dan bisa dimasuki
		var x: float = u * (lebar + 0.3)
		Ruang.dinding_muka(t, Vector3(x, 0, 0.04), lebar + 0.3, 1.0, Lahan.JENDELA, 2.95, CAT, 0.12)
		for s: Array in [[-2.75, Lahan.JENDELA - 0.7], [Lahan.JENDELA - 0.7, 0.55], [1.45, 2.75]]:  # cat bawah lebih gelap, tidak menutup pintu
			t.kotak(Vector3(x + (s[0] + s[1]) / 2, 0, 0.055), Vector3(s[1] - s[0], 0.8, 0.12), LIS)
		t.kotak(Vector3(x + lebar / 2 + 0.15, 0, 0.09), Vector3(0.22, 2.95, 0.16), Color("e6e0d0"))
		if u:
			t.kotak(Vector3(x, 0, -dalam / 2 - 0.1), Vector3(lebar, 2.95, dalam), CAT.darkened(0.2))
			kayu.kotak(Vector3(x + 1.0, 0.02, 0.02), Vector3(0.9, 2.06, 0.06), KAYU)
		# kusen pintu, lubang angin, jendela berdaun dua
		for s: float in [-0.48, 0.48]:
			kayu.kotak(Vector3(x + 1.0 + s, 0, 0.09), Vector3(0.08, 2.16, 0.16), KAYU.lightened(0.15))
		kayu.kotak(Vector3(x + 1.0, 2.1, 0.09), Vector3(1.04, 0.08, 0.16), KAYU.lightened(0.15))
		for s in 6:
			p.kotak(Vector3(x + 0.7 + s * 0.12, 2.3, 0.105), Vector3(0.07, 0.24, 0.01), Color("2c3234"))
		var j := Vector3(x + Lahan.JENDELA, 0.9, 0.06)
		for s: float in [-0.7, 0.0, 0.7]:
			kayu.kotak(j + Vector3(s, 0, 0.02), Vector3(0.07, 1.2, 0.12), KAYU.lightened(0.15))
		for y: float in [-0.04, 1.17]:
			kayu.kotak(j + Vector3(0, y, 0.03), Vector3(1.56, 0.07, 0.18), KAYU.lightened(0.15))
		for s in 9:  # tralis
			p.batang(j + Vector3(-0.62 + s * 0.155, 0, 0.04), j + Vector3(-0.62 + s * 0.155, 1.18, 0.04), 0.014, Color("e8e6e0"), 4)
		if u:
			(isi["kaca"] as Perakit).kotak(j + Vector3(0, 0, -0.04), Vector3(1.36, 1.17, 0.02), Color.WHITE)
		else:
			for s: float in [-1, 1]:  # daun jendela terbuka ke luar
				kayu.kotak(j + Vector3(s * 0.78, 0.02, 0.36), Vector3(0.04, 1.13, 0.62), KAYU)
				p.kotak(j + Vector3(s * 0.78, 0.12, 0.36), Vector3(0.045, 0.93, 0.44), Color("9fb9bd"))
		for s: float in [-2.2, 0.1, 2.2]:  # siku kayu penyangga teritisan
			kayu.batang(Vector3(x + s, 2.35, 0.1), Vector3(x + s, 2.85, 0.85), 0.07, KAYU)
		p.kotak(Vector3(x + 0.28, 1.65, 0.12), Vector3(0.18, 0.26, 0.1), Color("3c4a55"))  # meteran
		p.kotak(Vector3(x + 1.0, 0.0, 0.42), Vector3(0.8, 0.02, 0.45), Color("7d4a35"))
		p.batang(Vector3(x + 1.0, 2.75, 0.5), Vector3(x + 1.0, 2.6, 0.5), 0.02, Color("2b2d2f"))
		(isi["nyala"] as Perakit).bola(Vector3(x + 1.0, 2.54, 0.5), Vector3(0.05, 0.065, 0.05), Color("fff0cc"), 6, 10)
	t.kotak(Vector3(0, 0, -dalam - 0.2), Vector3(lebar + 0.3, 2.95, 0.2), CAT.darkened(0.2))
	t.kotak(Vector3(0, 2.85, -dalam / 2), Vector3(lebar * 3 + 0.9, 0.12, dalam + 0.3), Color("8d8a83"))
	(isi["genteng"] as Perakit).limas(Vector3(-5.2, 2.92, -dalam / 2 - 0.1), Vector3(5.2, 4.75, -dalam / 2 + 0.1), 3.7, Color.WHITE, Color.WHITE)
	(isi["genteng"] as Perakit).kotak(Vector3(0, 4.68, -dalam / 2), Vector3(10.5, 0.14, 0.34), Color("c98a6a"))
	teduhi(o + Vector3(-9, 0, -dalam), o + Vector3(9, 2.9, 1.0))
	kayu.kotak(Vector3(0, 2.8, 0.98), Vector3(17.6, 0.18, 0.04), KAYU)
	p.silinder(Vector3(-8.8, 2.84, 1.06), Vector3(8.8, 2.84, 1.06), 0.07, 0.07, Color("b9bdb8"), 8)
	p.kotak(Vector3(0, -0.02, 0.6), Vector3(16.8, 0.035, 1.1), Color("a89f90"))  # teras semen
	_tulis_papan(p, o + Vector3(-1.0, 2.36, 0.13))
	# barang di teras
	for d: Array in [[Vector3(1.75, 0.02, 0.4), "2b2d31"], [Vector3(1.98, 0.02, 0.38), "b3261e"]]:
		for s: float in [-0.05, 0.05]:
			p.kotak(d[0] + Vector3(s, 0, 0), Vector3(0.08, 0.03, 0.24), Color(d[1]))
	for i in 2:
		p.silinder(Vector3(2.35, 0, 0.4 + i * 0.36), Vector3(2.35, 0.42, 0.4 + i * 0.36), 0.15, 0.15, Color("4f9a4a"), 14)
		p.silinder(Vector3(2.35, 0.42, 0.4 + i * 0.36), Vector3(2.35, 0.56, 0.4 + i * 0.36), 0.09, 0.08, Color("3f7f3b"), 12)
	p.silinder(Vector3(-2.35, 0, 1.0), Vector3(-2.35, 0.3, 1.0), 0.14, 0.18, Color("3d8fb8"), 16)
	for x: float in [-1.75, -0.35]:
		_perabot("potted_plant_04", o + Vector3(x, 0.01, 0.42), x, 1.5)
	# jemuran di halaman
	for x: float in [-2.6, -1.5]:
		p.batang(Vector3(x, 0, 1.55), Vector3(x, 1.5, 1.55), 0.035, Color("a9adb0"), 6)
	p.batang(Vector3(-2.6, 1.48, 1.55), Vector3(-1.5, 1.48, 1.55), 0.02, Color("a9adb0"))
	for i in 5:
		p.kotak(Vector3(-2.45 + i * 0.2, 0.75 + (i % 2) * 0.15, 1.55), Vector3(0.17, 0.72 - (i % 2) * 0.15, 0.025), Color(["2f6fa8", "f0ece1", "b3261e", "6f8a5e", "e2a42a"][i]))
	# gang: selokan, pipa, kabel, AC, pot, dan jemuran melintang dari tembok ke tembok
	var ujung := 9.9
	for s: float in [-1, 1]:
		var x := s * 1.96
		p.batang(Vector3(x, 0.35, 2.1), Vector3(x, 0.35, ujung), 0.06, Color("d9d6cc"), 6)
		p.batang(Vector3(x, 2.6, 2.1), Vector3(x, 2.7, ujung), 0.03, Color("232426"), 4)
		p.batang(Vector3(x, 2.52, 2.1), Vector3(x, 2.66, ujung), 0.02, Color("232426"), 4)
		for z: float in [3.6, 7.2]:
			p.batang(Vector3(x, 0.35, z), Vector3(x, 5.0, z), 0.07, Color("d9d6cc"), 6)
		t.kotak(Vector3(s * 1.97, 0, 6.0), Vector3(0.05, 0.9, 7.9), Color("6f8f7a") if s < 0 else Color("a9684c"))
	p.kotak(Vector3(1.55, -0.015, 6.0), Vector3(0.34, 0.03, 7.8), Color("3a3c3a"))
	for i in 20:
		p.kotak(Vector3(1.55, 0.0, 2.3 + i * 0.39), Vector3(0.36, 0.025, 0.16), Color("8c8a84"))
	for z: float in [4.4, 6.4, 8.6]:
		_perabot("potted_plant_04", o + Vector3(-1.62, 0.01, z), z, 1.6)
	for k: Array in [[4.6, 3.6, 0], [6.6, 4.1, 3]]:
		p.batang(Vector3(-1.98, k[1], k[0]), Vector3(1.98, k[1], k[0]), 0.014, Color("e8e6e0"), 3)
		for i in 7:
			var h: float = [0.62, 0.8, 0.5, 0.7, 0.62, 0.85, 0.55][i]
			p.kotak(Vector3(-1.55 + i * 0.5, k[1] - h, k[0]), Vector3([0.4, 0.34, 0.3, 0.42][i % 4], h, 0.02), Color(["d9482b", "f0ece1", "3d8fb8", "2b3a55", "e6b533", "5ba363", "e9b7c0"][(i + k[2]) % 7]))
	_ac_dinding(p, Vector3(1.98, 2.9, 5.5))
	# papan di mulut gang
	for x: float in [-1.9, 1.9]:
		p.batang(Vector3(x, 0, ujung), Vector3(x, 3.0, ujung), 0.08, Color("4a4d50"))
	p.kotak(Vector3(0, 2.62, ujung), Vector3(3.8, 0.46, 0.06), Color("f4f1e6"))
	p.kotak(Vector3(0, 2.62, ujung + 0.005), Vector3(3.8, 0.05, 0.06), Color("9a1b22"))
	_tulis("KONTRAKAN MPOK LEHA", o + Vector3(0, 2.92, ujung + 0.04), 3.2, 0.24, Color("9a1b22"))
	_tulis("MASUK GANG 10 METER", o + Vector3(0, 2.73, ujung + 0.045), 1.6, 0.1, Color("2b2d2f"))
	lampu_di(o + Vector3(1.0, 2.3, 0.9), 5.5, 1.5)
	lampu_di(o + Vector3(0, 2.7, 7.0), 5.5, 1.1)
	for b: String in isi:
		pasang(isi[b], bahan[b], b != "nyala")

func _tulis_papan(p: Perakit, di_dunia: Vector3) -> void:
	p.kotak(di_dunia - p.ubah.origin - Vector3(0, 0.13, 0), Vector3(1.5, 0.28, 0.03), Color("f4f1e6"))
	_tulis("KONTRAKAN MPOK LEHA", di_dunia + Vector3(0, 0.01, 0.02), 1.38, 0.18, Color("9a1b22"))

func _ac_dinding(p: Perakit, o: Vector3) -> void:
	p.kotak(o + Vector3(-0.18, 0, 0), Vector3(0.3, 0.56, 0.82), Color("dcdcd6"))
	p.silinder(o + Vector3(-0.33, 0.28, -0.13), o + Vector3(-0.35, 0.28, -0.13), 0.22, 0.22, Color("45484a"), 18)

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
			b.backlight = Color(0.12, 0.16, 0.05)
			b.albedo_color = Color(0.72, 0.74, 0.7)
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
	for t: Array in [[60, 100, 1.0], [600, 120, 1.0], [460, -20, 1.1], [100, -40, 1.2], [-420, 828, .9], [3850, 40, 1.2], [3950, 100, 1.3], [-120, 120, 1.2], [-250, 828, 1.0], [4200, 80, 1.3],
		[1300, 1880, 1.0], [1540, 1870, 1.1], [1950, 1870, 1.0], [360, 1870, .9], [3560, 1870, 1.2], [3750, 1880, 1.1], [3920, 1860, 1.2], [1480, 1400, .8], [700, 1400, .85], [3000, 1400, .8], [3620, 1400, .9], [130, 1400, .85]]:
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
			semak.append(_letak(x, 1362, _acak.randf_range(0.7, 1.0), 0.12))
	for d: Array in [[318, 782], [316, 812]]:
		semak.append(_letak(d[0], d[1], 0.5, 0.7))
	_tanam("semak", semak)
	var rumput: Array[Transform3D] = []
	for i in (250 if ringan() else 700):
		var petak: Array = [[-400, Lahan.BUKAAN.x, 806, 849], [1660, Lahan.RUNCING.x, 738, 760], [1660, Lahan.RUNCING.x, 900, 920], [0, 150, -40, 285], [380, 650, -40, 245], [0, 4000, 1334, 1352], [2160, Lahan.RUNCING.y, 740, 920]][i % 7]
		var x := _acak.randf_range(petak[0], petak[1])
		var y := _acak.randf_range(petak[2], petak[3])
		if petak[2] > 730 and petak[2] < 925 and ((x > 1640 and x < 2010) or x > 2110):  # lahan halte dan pelatarannya
			continue
		if (x < 1990 or x > 2140) and (petak[2] < 730 or petak[2] > 925 or absf(y - Lahan.TENGAH_JALAN) < Lahan.setengah_median(x) - 5):
			rumput.append(_letak(x, y, _acak.randf_range(0.35, 0.9), 0.14))
	_tanam("rumput", rumput)
	for d: Array in [[2480, 312], [2520, 250], [1500, 300]]:
		_perabot("trashbag", di(d[0], d[1], 0.15), d[0], 1.0)
	for x: float in [2710, 2850, 3040, 3390, 1035, 2062]:
		_perabot("potted_plant_04", di(x, 22 if x > 2500 else 270, 0.15), x, 1.3)

	var p := Perakit.new()
	# pagar dan gerbang kampus
	var besi := Color("2f3a33")
	for i in 67:
		if i > 24 and i < 41:
			continue
		p.kotak(di(i * 10.0, 250, 0.15), Vector3(0.05, 1.7, 0.05), besi)
	for r: Array in [[0, 245], [405, 660]]:
		for t: float in [0.4, 1.6]:
			p.kotak(di((r[0] + r[1]) / 2.0, 250, t), Vector3((r[1] - r[0]) * M, 0.06, 0.06), besi)
	# gerbang: pilar krem melengkung di kiri, dua kolom abu di kanan, palang bertulisan
	for i in 12:
		var s := i / 11.0
		p.kotak(di(228 + 34 * s * s, 250, 0.15 + i * 0.42), Vector3(1.1 - s * 0.35, 0.44, 0.6), Color("d8c79c") if i % 2 else Color("cfbd90"))
	for x: float in [402, 424]:
		p.kotak(di(x, 250, 0.15), Vector3(0.38, 4.3, 0.5), Color("9b9a96"))
	p.kotak(di(413, 250, 4.0), Vector3(1.0, 0.3, 0.55), Color("9b9a96"))
	p.kotak(di(326, 250, 3.3), Vector3(4.6, 0.75, 0.36), Color("d8c79c"))
	_tulis("{kampus}", di(331, 258, 3.68), 3.05, 0.42, Color("c9661a"))
	p.kotak(di(452, 230, 0.15), Vector3(1.4, 2.3, 1.2), Color("f0ead9"))
	p.kotak(di(452, 230, 2.45), Vector3(1.7, 0.2, 1.5), Color("1d3f7a"))
	# tembok parkir ruko di antara warkop dan es buah
	p.kotak(di(3403, 60, 0.15), Vector3(1.15, 2.4, 0.2), Color("c9c0a8"))
	p.kotak(di(3403, 65, 1.1), Vector3(1.1, 0.75, 0.12), Color("d5281e"))
	var l := Perakit.tulis("PARKIR KHUSUS\nPELANGGAN RUKO", 1.0, 0.5, Color.WHITE)
	l.position = di(3403, 68, 1.48)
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
	var m := di(1420, 10, 0)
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
	for x: float in [-110, 2150]:
		var a := di(x, 745 if x == 2150 else 828, 0.1)
		_padat.append(PackedFloat32Array([a.x - 0.4, a.x + 0.4, a.z - 0.4, a.z + 0.4, 7.0]))
		p.silinder(a, a + Vector3(0, 7.5, 0), 0.13, 0.08, Color("5c6468"), 8)
		for s: float in [-1.0, 1.0]:
			p.batang(a + Vector3(0, 7.4, 0), a + Vector3(0, 7.8, 2.2 * s), 0.09, Color("5c6468"))
			p.kotak(a + Vector3(0, 7.72, 2.4 * s), Vector3(0.28, 0.1, 0.8), Color("e8e4cf"))
		lampu_di(a + Vector3(0, 7.2, 0), 17, 2.2)
	pasang(p)
	_kendaraan(Armada.mobil(3), 3560, 270, 3.1)
	_kendaraan(Armada.mobil(6), 3740, 240, PI / 2)
