class_name SuaraKota
extends Node3D
## Suara jalanan: mesin kendaraan terdekat, klakson, angin, burung, hujan, dan orang ngobrol.
## Berkasnya dibuat alat/suara.py.

const JUMLAH_MESIN := 6  ## kendaraan terdekat yang terdengar sekaligus
const DEKAT := 42.0      ## meter
const JANGKAU_TAMU := 15.0  ## meter dari halte, lagu Tamu Istimewa masih terdengar
const KUAT_LAGU := {"musik_halte": 0.45, "musik_tamu": 1.9}  ## berkas lagu tamu sekitar 10 dB lebih pelan
var dekat := ""  ## halte terdekat dari pemain; hanya pengeras suaranya yang berbunyi
var pusat := Vector3.ZERO  ## tengah halte itu
var hujan := 0.0         ## 0 kering, 1 deras
var _lalin: Lalin
var _mesin: Array[AudioStreamPlayer3D] = []
var _milik: Array = []   ## kendaraan yang disuarakan tiap pemutar, atau null
var _latar: Dictionary = {}
var _klakson := _pemutar(12.0)
var _pengumuman := _pemutar(9.0)
var _lagu := AudioStreamPlayer.new()  ## musik halte, atau lagu Tamu Istimewa selama mereka di sana
var _judul := ""
var _jeda_klakson := 5.0
var _jeda_pilih := 0.0
var _jeda_ojek := 4.0
var _pukul := 8.0
var _sambung := false  ## setelah rute, rekaman pengumuman halte utama diputar
var libur := false
var _giliran := randi() % 5
var _tirai: GPUParticles3D
var _bahan_hujan := ShaderMaterial.new()
var _kota: Kota

func _init(lalin: Lalin, kota: Kota) -> void:
	_lalin = lalin
	_kota = kota
	_bahan_hujan.shader = load("res://aset/pbr/hujan.gdshader")
	add_child(_klakson)
	add_child(_pengumuman)
	add_child(_lagu)
	lalin.bus_tiba.connect(_umumkan)
	_pengumuman.finished.connect(_umumkan_halte)
	for i in JUMLAH_MESIN:
		var p := _pemutar(5.0)
		add_child(p)
		_mesin.append(p)
		_milik.append(null)
	for nama: String in ["angin", "burung", "hujan"]:
		var p := AudioStreamPlayer.new()
		p.stream = ambil(nama, true)
		p.volume_db = -80
		p.autoplay = true
		add_child(p)
		_latar[nama] = p
	_tirai = _buat_tirai()
	add_child(_tirai)

static func ambil(nama: String, ulang := false) -> AudioStreamOggVorbis:
	var s: AudioStreamOggVorbis = load("res://aset/suara/%s.ogg" % nama)
	s.loop = ulang
	return s

static func _pemutar(satuan: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.unit_size = satuan
	p.max_distance = 90
	p.attenuation_filter_cutoff_hz = 20500  # tanpa saringan jarak, lebih ringan
	return p

## Gumam orang di satu tempat, misalnya warung.
func ramai_di(p: Vector3, volume_db: float) -> void:
	var s := _pemutar(3.0)
	s.stream = ambil("ramai", true)
	s.volume_db = volume_db
	s.position = p
	s.autoplay = true
	add_child(s)

func perbarui(delta: float, telinga: Vector3, jam: float) -> void:
	_pukul = jam
	var pagi := clampf(1.0 - absf(jam - 6.8) / 2.6, 0, 1) + 0.6 * clampf(1.0 - absf(jam - 16.8) / 1.6, 0, 1)
	var siang := 1.0 if jam > 5.0 and jam < 18.3 else 0.0
	_volume("angin", 0.10 + hujan * 0.14, delta)
	_volume("burung", maxf(pagi, 0.22) * 0.5 * siang * (1.0 - hujan), delta)
	_volume("hujan", hujan * 0.6, delta)
	_tirai.emitting = hujan > 0.05
	_tirai.position = telinga
	_tirai.visible = Lahan.di_ruang(Vector2(telinga.x, telinga.z) * Lahan.METER) == ""
	_jeda_pilih -= delta
	if _jeda_pilih <= 0:
		_jeda_pilih = 0.25
		_pilih_mesin(telinga)
		if hujan > 0:
			_teduhkan(telinga)
	for i in JUMLAH_MESIN:
		var k: Lalin.Kendaraan = _milik[i]
		if k and not is_instance_valid(k.gambar):  # kendaraannya baru saja dihapus dari jalan
			_milik[i] = null
			_mesin[i].stop()
		elif k:
			_mesin[i].global_position = k.gambar.global_position + Vector3(0, 0.6, 0)
			_mesin[i].pitch_scale = lerpf(0.62, 1.15, clampf(k.laju / 205.0, 0, 1))
	_jeda_ojek -= delta
	if _jeda_ojek <= 0:
		_jeda_ojek = 0.3
		_tawarkan_ojek(telinga)
	_jeda_klakson -= delta
	if _jeda_klakson <= 0:
		_jeda_klakson = randf_range(5, 15) * (0.25 if _lalin.macet or _lalin.banjir else 1.0)
		_bunyikan_klakson()

## Musik dan pengumuman hanya terdengar di dalam halte; dua meter di luar pintunya sudah hilang. Lagu tamu lebih jauh.
## `jarak` ke halte yang bermusik (INF = tidak ada), `jarak_umum` ke halte yang bus-nya diumumkan.
## Mengembalikan true selama masih terdengar.
func putar_lagu(delta: float, jarak: float, jarak_umum: float, lagu := "musik_halte") -> bool:
	var umum := clampf(1.0 - jarak_umum / 2.0, 0, 1)
	_pengumuman.volume_db = linear_to_db(maxf(move_toward(db_to_linear(_pengumuman.volume_db), umum, delta * 1.5), 0.0001))
	var kuat := clampf(1.0 - jarak / (JANGKAU_TAMU if lagu == "musik_tamu" else 2.0), 0, 1) * float(KUAT_LAGU[lagu]) * (0.35 if _pengumuman.playing and umum > 0 else 1.0)
	var kini := db_to_linear(_lagu.volume_db) if _lagu.stream else 0.0
	if lagu != _judul and _lagu.stream:  # ganti lagu: yang lama dipelankan dulu sampai habis
		kuat = 0.0
		if kini < 0.001:
			_lagu.stream = null
	if kuat > 0 and _lagu.stream == null:
		_judul = lagu
		_lagu.stream = load(DataGame.teks("{%s}" % lagu))
		(_lagu.stream as AudioStreamOggVorbis).loop = true
		_lagu.volume_db = -80
		_lagu.play()
	kini = move_toward(kini, kuat, delta * 0.6)
	_lagu.volume_db = linear_to_db(maxf(kini, 0.0001))
	_lagu.stream_paused = kini < 0.001
	return kini >= 0.001

func _volume(nama: String, kuat: float, delta: float) -> void:
	var p: AudioStreamPlayer = _latar[nama]
	p.volume_db = linear_to_db(maxf(move_toward(db_to_linear(p.volume_db), kuat, delta * 0.25), 0.0001))

func _pilih_mesin(telinga: Vector3) -> void:
	var semua: Array = []
	for l: Array in _lalin.lajur:
		for k: Lalin.Kendaraan in l:
			var d := telinga.distance_to(k.gambar.global_position)
			if d < DEKAT:
				semua.append([d, k])
	semua.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var pilihan := semua.slice(0, JUMLAH_MESIN).map(func(a: Array) -> Lalin.Kendaraan: return a[1])
	for i in JUMLAH_MESIN:
		if _milik[i] in pilihan:
			pilihan.erase(_milik[i])
		else:
			_milik[i] = null
	for i in JUMLAH_MESIN:
		if _milik[i] == null and not pilihan.is_empty():
			var k: Lalin.Kendaraan = pilihan.pop_front()
			_milik[i] = k
			_mesin[i].stream = ambil("bus_listrik" if k.jenis == "bus" and k.gambar.jenis != "bus_diesel" else k.jenis, true)
			_mesin[i].volume_db = {"motor": -9.0, "mobil": -11.0, "bus": -6.0}[k.jenis]
			_mesin[i].global_position = k.gambar.global_position
			_mesin[i].play(randf())
		elif _milik[i] == null:
			_mesin[i].stop()

## Yang paling pelan di sekitar pemain yang paling tidak sabar.
func _bunyikan_klakson() -> void:
	var siapa: Lalin.Kendaraan = null
	for k: Lalin.Kendaraan in _milik:
		if k and (siapa == null or k.laju < siapa.laju):
			siapa = k
	if siapa:
		_klakson.stream = ambil("klakson_" + siapa.jenis)
		_klakson.global_position = siapa.gambar.global_position
		_klakson.volume_db = -9
		_klakson.pitch_scale = randf_range(0.92, 1.1)
		_klakson.play()

## Rute yang beroperasi pada jam dan hari itu. Rute malam melewati tengah malam: [22, 5].
static func rute_jalan(kunci: String, pukul: float, hari_libur: bool) -> Array:
	return DataGame.ambil("rute")["pengumuman"][kunci].filter(func(r: Dictionary) -> bool:
		var j: Array = r.get("jam", [0, 24])
		var buka: bool = pukul >= j[0] and pukul < j[1] if j[0] < j[1] else pukul >= j[0] or pukul < j[1]
		return buka and r.get("hari", "libur" if hari_libur else "kerja") == ("libur" if hari_libur else "kerja"))

## Pengeras suara halte: tujuan bus yang baru berhenti. Isinya dari data/rute.json, dibuat alat/pengumuman.py.
func _umumkan(model: String, arah: int, di: String) -> void:
	if _pengumuman.playing or di != dekat:
		return
	var sisi := "timur" if arah > 0 else "barat"
	var rute := rute_jalan("%s_%s" % ["kecil" if Lalin.di_bawah(model) else "besar", sisi], _pukul, libur)
	_giliran += 1
	_pengumuman.stream = ambil("umum_%s_%s" % [str(rute[_giliran % rute.size()]["kode"]).to_lower(), sisi])
	_pengumuman.position = pusat
	_sambung = Keadaan.utama(di)
	_pengumuman.play()

func _umumkan_halte() -> void:
	var berkas := DataGame.teks("{umum_halte}")
	if _sambung and Keadaan.utama(dekat) and berkas != "":
		_sambung = false
		_pengumuman.stream = load(berkas)
		_pengumuman.play()

## Tukang ojek kosong yang lewat dekat pemain menawarkan diri, lalu diam dulu supaya tidak berisik.
func _tawarkan_ojek(telinga: Vector3) -> void:
	for k: Lalin.Kendaraan in _milik:
		if k and k.gambar.menawar and telinga.distance_to(k.gambar.global_position) < 14:
			sekali(k.gambar, "ojek", -22.0)
			_jeda_ojek = randf_range(12, 24)
			return

## Klakson sekali bunyi dari kendaraan yang marah.
func klakson(k: Lalin.Kendaraan) -> void:
	sekali(k.gambar, "klakson_" + k.jenis, -5, randf_range(0.9, 1.12))

func sekali(induk: Node3D, nama: String, volume_db: float, nada := 1.0) -> void:
	var p := _pemutar(14.0)
	p.stream = ambil(nama)
	p.volume_db = volume_db
	p.pitch_scale = nada
	p.finished.connect(p.queue_free)
	induk.add_child(p)
	p.play()

## Memberi tahu tirai hujan atap mana saja di sekitar pemain; yang terdekat didahulukan kalau lebih dari 24.
func _teduhkan(telinga: Vector3) -> void:
	var dekat_dulu := _kota.atap_dekat(telinga, 14.0)
	var jauh := func(k: AABB) -> float: return telinga.distance_squared_to(telinga.clamp(k.position, k.end))
	dekat_dulu.sort_custom(func(a: AABB, b: AABB) -> bool: return jauh.call(a) < jauh.call(b))
	var kotak := PackedVector4Array()
	var tinggi := PackedFloat32Array()
	for k: AABB in dekat_dulu.slice(0, 24):
		kotak.append(Vector4(k.position.x, k.position.z, k.end.x, k.end.z))
		tinggi.append(k.end.y)
	_bahan_hujan.set_shader_parameter("jumlah", kotak.size())
	kotak.resize(24)
	tinggi.resize(24)
	_bahan_hujan.set_shader_parameter("atap", kotak)
	_bahan_hujan.set_shader_parameter("tinggi", tinggi)

func _buat_tirai() -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = 900 if Kota.ringan() else 1800
	g.lifetime = 0.7
	g.emitting = false
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.visibility_aabb = AABB(Vector3(-14, -8, -14), Vector3(28, 20, 28))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(12, 1, 12)
	m.emission_shape_offset = Vector3(0, 7, 0)
	m.direction = Vector3(0.08, -1, 0)
	m.spread = 1.0
	m.initial_velocity_min = 15
	m.initial_velocity_max = 18
	m.gravity = Vector3.ZERO
	g.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.5)
	q.material = _bahan_hujan
	g.draw_pass_1 = q
	return g
