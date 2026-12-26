class_name Orang
extends Node3D
## Tokoh 3D dari aset/model. Menghadap +z. Gerakannya rekaman gerak manusia, disimpan sekali di raka.glb.

const WARGA := ["warga1", "warga2", "warga3", "warga4", "warga5", "kantor1", "kantor2", "kantor3", "kantor4", "kantor5", "kantor6"]
## Desain kaus penggemar yang cocok dengan warna bajunya. Gambarnya dari data/merek.json.
const KAUS := {"fans1": ["kaus_1", "kaus_4", "kaus_3"], "fans2": ["kaus_2", "kaus_6"], "fans3": ["kaus_6", "kaus_5"], "fans4": ["kaus_4", "kaus_3", "kaus_1"], "fans5": ["kaus_5"]}
const SKALA := 1.08
## Laju asli rekaman dalam m/detik.
const LAJU := {"jalan": 1.83 * SKALA, "lari": 3.21 * SKALA}
const DUDUK_KURSI := {"UpLeg": Vector3(.22, -.08, 1), "Leg": Vector3(0, -1, .05), "Foot": Vector3(.1, -.35, 1), "Arm": Vector3(.2, -1, .3), "ForeArm": Vector3(-.12, -.3, 1), "Hand": Vector3(-.1, -.3, 1)}
const DUDUK_MOTOR := {"UpLeg": Vector3(.2, -.22, 1), "Leg": Vector3(0, -1, -.12), "Foot": Vector3(.05, -.3, 1), "genggam": [Vector3(.27, 1.038, .526), Vector3(.16, -.02, -.07)]}
const DUDUK_BONCENG := {"UpLeg": Vector3(.32, -.3, 1), "Leg": Vector3(0, -1, -.15), "Foot": Vector3(.1, -.3, 1), "genggam": [Vector3(.17, 1.0, .3), Vector3(1, -.25, -.1)]}

static var _gerak: AnimationLibrary
static var _bahan_kaus: Dictionary = {}
const WARNA_HUJAN := ["1f3f73", "a3232b", "3d7ea6", "2c7a53", "d9a21b", "6b3f7d"]
static var _mesh_hujan: Dictionary = {}

var alat: BoneAttachment3D  ## pegangan di tangan kanan
var _tulang: Skeleton3D
var _main: AnimationPlayer
var _santai := "diam"
var _diam := 1.0
var _lama := 0.0
var _model: Node3D
var dulu := Vector2.ZERO  ## empat ini milik Kerumunan: letak terakhir, ketinggian, kecepatan, dan geseran gambar, dalam meter dunia
var setinggi := 0.0
var arah := Vector2.ZERO
var geser := Vector2.ZERO
var _berdiri_y := 0.0
var _gaya_hujan := 0  ## 0 biasa, 1 payung, 2 jas hujan
var _benda_hujan: Array[Node] = []
var _akhiran := ""  ## "_payung" = gerakan dengan tangan kanan memegang payung

static func sembarang(r: RandomNumberGenerator, fans := false) -> String:
	return "fans%d" % r.randi_range(1, 5) if fans else str(WARGA[r.randi() % WARGA.size()])

static func _ambil_gerak() -> AnimationLibrary:
	if _gerak == null:
		var asal: Node = (load("res://aset/model/raka.glb") as PackedScene).instantiate()
		_gerak = (asal.get_node("AnimationPlayer") as AnimationPlayer).get_animation_library("").duplicate(true)
		for n in _gerak.get_animation_list():
			_gerak.get_animation(n).loop_mode = Animation.LOOP_NONE if n == "palu" else Animation.LOOP_LINEAR
			_turunkan_bahu(_gerak.get_animation(n), asal.find_children("*", "Skeleton3D")[0])
		for n: String in ["diam", "tunggu", "ngobrol"]:
			_tegakkan(_gerak.get_animation(n), asal.find_children("*", "Skeleton3D")[0])
		for n in _gerak.get_animation_list():
			_luruskan_tangan(_gerak.get_animation(n), asal.find_children("*", "Skeleton3D")[0], n)
		for n in _gerak.get_animation_list():
			var a: Animation = _gerak.get_animation(n).duplicate(true)
			_angkat_payung(a, asal.find_children("*", "Skeleton3D")[0])
			_gerak.add_animation(n + "_payung", a)
		asal.free()
	return _gerak

## Rekaman aslinya mengangkat bahu sekitar 28 derajat. Bahu diturunkan, arah lengan tetap.
static func _turunkan_bahu(a: Animation, t: Skeleton3D) -> void:
	for sisi: String in ["Left", "Right"]:
		var bahu := -1
		var lengan := -1
		for i in a.get_track_count():
			if a.track_get_type(i) == Animation.TYPE_ROTATION_3D:
				var nama := a.track_get_path(i).get_concatenated_subnames()
				if nama == sisi + "Shoulder":
					bahu = i
				elif nama == sisi + "Arm":
					lengan = i
		if bahu < 0 or lengan < 0:
			continue
		var asli := t.get_bone_rest(t.find_bone(sisi + "Shoulder")).basis.get_rotation_quaternion()
		for k in a.track_get_key_count(lengan):
			var q := a.rotation_track_interpolate(bahu, a.track_get_key_time(lengan, k))
			a.track_set_key_value(lengan, k, q.slerp(asli, 0.85).inverse() * q * a.track_get_key_value(lengan, k))
		for k in a.track_get_key_count(bahu):
			a.track_set_key_value(bahu, k, (a.track_get_key_value(bahu, k) as Quaternion).slerp(asli, 0.85))

## Rekaman dan bentuk dasar tokoh menekuk siku, pergelangan, dan jari. Lengan dibuat menggantung dekat badan;
## saat jalan dan lari berayun berlawanan dengan kaki di sisi yang sama.
static func _luruskan_tangan(a: Animation, t: Skeleton3D, gerak: String) -> void:
	var ayun: float = {"diam": 0.0, "jalan": 0.55, "lari": 0.75}.get(gerak, -1.0)
	for i in a.get_track_count():
		var nama := a.track_get_path(i).get_concatenated_subnames()
		var sisi := "Left" if nama.begins_with("Left") else "Right"
		var bagian := nama.trim_prefix(sisi)
		var lengan: bool = ayun >= 0 and bagian in ["Arm", "ForeArm", "Hand"]
		if a.track_get_type(i) != Animation.TYPE_ROTATION_3D or not (lengan or bagian in ["Hand", "FingerBase", "HandFinger1"]):
			continue
		var b := t.find_bone(nama)
		var seberang := "RightUpLeg" if sisi == "Left" else "LeftUpLeg"
		for k in a.track_get_key_count(i):
			var tuju := t.get_bone_rest(b).basis.get_rotation_quaternion()
			if lengan:
				var maju := (_maju_paha(a, t, seberang, a.track_get_key_time(i, k)) - 0.15) * ayun if ayun > 0 else 0.0
				tuju = _menggantung(t, t.get_bone_parent(b), maju, gerak == "lari").inverse() * _menggantung(t, b, maju, gerak == "lari")
			a.track_set_key_value(i, k, (a.track_get_key_value(i, k) as Quaternion).slerp(tuju, 0.95 if lengan else 0.75))

static func _angkat_payung(a: Animation, t: Skeleton3D) -> void:
	for i in a.get_track_count():
		var nama := a.track_get_path(i).get_concatenated_subnames()
		if a.track_get_type(i) == Animation.TYPE_ROTATION_3D and nama in ["RightArm", "RightForeArm", "RightHand", "RightFingerBase", "RightHandFinger1"]:
			var b := t.find_bone(nama)
			var q := _pegang(t, t.get_bone_parent(b)).inverse() * _pegang(t, b)
			for k in a.track_get_key_count(i):
				a.track_set_key_value(i, k, q)

## Arah tulang lengan kanan di ruang tokoh saat memegang gagang payung di depan dada; jarinya melingkari gagang.
static func _pegang(t: Skeleton3D, b: int) -> Quaternion:
	var nama := t.get_bone_name(b)
	var dasar := t.get_bone_global_rest(b).basis
	var tekuk: float = {"RightHand": 0.0, "RightFingerBase": 1.0, "RightHandFinger1": 2.2}.get(nama, -1.0)
	if tekuk >= 0:
		var putar := _rangka(-TEGAK, Vector3(0.45, 0, 1)) * _rangka(KEPAL_BATANG * KANAN, KEPAL_DEPAN * KANAN).inverse()
		return (Basis(TEGAK.normalized(), tekuk) * putar * dasar).get_rotation_quaternion()
	var arah: Vector3 = {"RightArm": Vector3(-0.2, -1, 0.3), "RightForeArm": Vector3(0.3, 0.5, 0.8)}.get(nama, dasar.y)
	return (Quaternion(dasar.y.normalized(), arah.normalized()) * dasar.get_rotation_quaternion()).normalized()

## Seberapa jauh paha terayun ke depan pada saat `w`.
static func _maju_paha(a: Animation, t: Skeleton3D, paha: String, w: float) -> float:
	for i in a.get_track_count():
		if a.track_get_type(i) == Animation.TYPE_ROTATION_3D and a.track_get_path(i).get_concatenated_subnames() == paha:
			var induk := t.get_bone_global_rest(t.get_bone_parent(t.find_bone(paha))).basis.get_rotation_quaternion()
			return (induk * a.rotation_track_interpolate(i, w) * Vector3.UP).z
	return 0.0

## Arah tulang di ruang tokoh saat lengan menggantung dan terayun `maju`; tulang lain memakai bentuk dasarnya.
static func _menggantung(t: Skeleton3D, b: int, maju: float, lari: bool) -> Quaternion:
	var dasar := t.get_bone_global_rest(b).basis
	var arah := Vector3.ZERO
	match t.get_bone_name(b).trim_prefix("Left").trim_prefix("Right"):
		"Arm": arah = Vector3(0.2, -1, maju - 0.04)
		"ForeArm": arah = Vector3(0.06, -1, maju + 0.2 + maxf(maju, 0) * 0.5) if not lari else Vector3(-0.15, -0.3, 1)
		"Hand": arah = Vector3(0.02, -1, maju + 0.16 + maxf(maju, 0) * 0.5) if not lari else Vector3(-0.15, -0.2, 1)
		_: return dasar.get_rotation_quaternion()
	arah.x *= signf(t.get_bone_global_rest(b).origin.x)
	return Quaternion(dasar.y.normalized(), arah.normalized()) * dasar.get_rotation_quaternion()

## Rekaman orang berdiri aslinya miring dan menunduk. Badan diluruskan, dihadapkan ke depan, dan ditaruh di tengah.
static func _tegakkan(a: Animation, t: Skeleton3D) -> void:
	var putar := Quaternion.IDENTITY
	var tengah := Vector3.ZERO
	for i in a.get_track_count():
		var b := t.find_bone(a.track_get_path(i).get_concatenated_subnames())
		if b == 0 and a.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			var q: Quaternion = a.track_get_key_value(i, 0)
			var depan := q * t.get_bone_rest(0).basis.get_rotation_quaternion().inverse() * Vector3.BACK
			putar = Quaternion(Vector3.UP, -atan2(depan.x, depan.z))
		elif b == 0 and a.track_get_type(i) == Animation.TYPE_POSITION_3D:
			for k in a.track_get_key_count(i):
				tengah += a.track_get_key_value(i, k) / a.track_get_key_count(i)
	tengah.y = 0
	for i in a.get_track_count():
		var b := t.find_bone(a.track_get_path(i).get_concatenated_subnames())
		var nama := t.get_bone_name(b)
		for k in a.track_get_key_count(i):
			var v: Variant = a.track_get_key_value(i, k)
			if a.track_get_type(i) == Animation.TYPE_POSITION_3D and b == 0:
				v = putar * (v - tengah)
				v = Vector3(v.x * 0.15, lerpf(v.y, t.get_bone_rest(0).origin.y, 0.9) + 0.075, v.z * 0.15)
				a.track_set_key_value(i, k, v)
			elif a.track_get_type(i) == Animation.TYPE_ROTATION_3D:
				var lurus := 0.94 if b == 0 else 0.0
				for d: Array in [["Spine", 0.88], ["Back", 0.88], ["Neck", 0.8], ["Head", 0.8], ["HipJoint", 0.9], ["Leg", 0.9], ["Foot", 0.9]]:
					if nama.contains(d[0]):
						lurus = d[1]
						break
				a.track_set_key_value(i, k, ((putar if b == 0 else Quaternion.IDENTITY) * v).slerp(t.get_bone_rest(b).basis.get_rotation_quaternion(), lurus))

## `pose` kosong = berdiri memakai rekaman `santai`; selain itu duduk dengan pinggul setinggi `tinggi`.
func _init(nama := "raka", santai := "diam", pose := {}, tinggi := 0.0) -> void:
	var model: Node3D = (load("res://aset/model/%s.glb" % nama) as PackedScene).instantiate()
	model.scale = Vector3.ONE * SKALA
	add_child(model)
	_model = model
	_tulang = model.find_children("*", "Skeleton3D")[0]
	_santai = santai
	if model.has_node("AnimationPlayer"):
		model.get_node("AnimationPlayer").free()
	if KAUS.has(nama):
		_pasang_kaus(model, KAUS[nama])
	Kota.batasi_jarak(model, 34)
	Kota.warna_titik(model)
	_kedip()
	for m: Node in model.find_children("kepal", "MeshInstance3D", true, false):
		m.visible = false
	if not pose.is_empty():
		# Tulang baru bisa diarahkan setelah tokoh masuk ke adegan.
		ready.connect(func() -> void:
			model.position.y = tinggi - _tulang.get_bone_global_pose(_tulang.find_bone("Hips")).origin.y * SKALA
			_duduk(pose, model.position.y))
		return
	add_to_group("berdiri")
	alat = BoneAttachment3D.new()
	alat.bone_name = "RightHand"
	_tulang.add_child(alat)
	# Rekaman dibuat untuk pinggul Raka; tokoh lain menyesuaikan tinggi, lalu telapak diturunkan sampai menapak.
	_tulang.motion_scale = _tulang.get_bone_global_rest(0).origin.y / 0.831
	model.position.y = -0.08 * SKALA * _tulang.motion_scale
	_main = AnimationPlayer.new()
	_main.add_animation_library("", _ambil_gerak())
	model.add_child(_main)
	_main.play(santai)
	_main.seek(randf() * _main.current_animation_length)

## Tokoh utama dengan dandanan dari Tokoh.rapikan().
static func pemain(d: Dictionary) -> Orang:
	var o := Orang.new(Tokoh.model(d))
	var t: Dictionary = DataGame.ambil("tokoh")
	var rambut: String = "rambut_" + t["rambut"][d["kelamin"]][d["rambut"]][1]
	if d["helm"] == 1:  # rambut tebal menembus helm
		rambut = {"rambut_afro01": "rambut_short01", "rambut_bob01": "rambut_long01", "rambut_bob02": "rambut_long01"}.get(rambut, rambut)
	var warna := {"kulit": t["kulit"][d["kulit"]], "kaus": t["warna_baju"][d["warna_baju"]], "celana": t["warna_celana"][d["warna_celana"]]}
	o._pasang_kaus(o._model, [t["kaus"][d["kaus"]]])
	for m: MeshInstance3D in o._tulang.find_children("*", "MeshInstance3D"):
		var n := str(m.name)
		if n.begins_with("rambut_"):
			m.visible = n == rambut
		elif n.begins_with("helm") or n.begins_with("pet") or n.begins_with("rusuk"):
			m.visible = d["helm"] == 1
		elif n.begins_with("lensa") or n.begins_with("gagang") or n.begins_with("jembatan"):
			m.visible = d["kacamata"] == 1
		elif n.begins_with("rompi"):
			m.visible = d["rompi"] == 1
		for i in m.mesh.get_surface_count():
			var b := m.mesh.surface_get_material(i) as StandardMaterial3D
			var w: String = t["warna_rambut"][d["warna_rambut"]] if n == rambut else str(warna.get("kulit" if n == "kulit" else b.resource_name, ""))
			if n.begins_with("shoes") or b.resource_name.contains("shoes"):
				w = t["sepatu"][d["sepatu"]]
				if w != "":
					b = b.duplicate()
					b.albedo_texture = null
			if w != "":
				b = b.duplicate()
				b.albedo_color = Color(w)
				m.set_surface_override_material(i, b)
	return o

func _pasang_kaus(model: Node3D, pilihan: Array) -> void:
	var kunci: String = pilihan[randi() % pilihan.size()]
	var berkas := DataGame.teks("{%s}" % kunci) if kunci != "" else ""
	for m: MeshInstance3D in model.find_children("sablon*", "MeshInstance3D"):
		m.visible = berkas != ""
		if berkas == "":
			continue
		if not _bahan_kaus.has(berkas):
			var b := StandardMaterial3D.new()
			b.albedo_texture = load(berkas)
			b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			b.roughness = 0.9
			_bahan_kaus[berkas] = b
		m.material_override = _bahan_kaus[berkas]

## Letak batang, arah batang, dan arah depan pada tangan kiri istirahat; hasil cetak alat/blender/manusia.py.
const KEPAL_PUSAT := Vector3(.2, -.72, .66)
const KEPAL_BATANG := Vector3(.385, -.41, -.825)
const KEPAL_DEPAN := Vector3(.5, -.62, .6)
const KANAN := Vector3(-1, 1, 1)
const TEGAK := Vector3(0.14, 1, -0.2)  ## arah gagang payung: condong ke atas kepala

## Mengarahkan tiap tulang ke arah yang diminta; sumbu x dicerminkan untuk sisi kanan.
## "genggam" = [letak, arah batang yang dipegang]; siku dihitung dari panjang lengan tokohnya.
func _duduk(pose: Dictionary, naik: float) -> void:
	for sisi: String in ["Left", "Right"]:
		var cermin := Vector3(1 if sisi == "Left" else -1, 1, 1)
		for b: String in pose:
			if b != "genggam":
				_arahkan(sisi + b, pose[b] * cermin)
				continue
			var letak := func(n: String) -> Vector3: return _tulang.get_bone_global_pose(_tulang.find_bone(sisi + n)).origin
			var tangan := _tulang.find_bone(sisi + "Hand")
			var panjang := _tulang.get_bone_global_rest(tangan).origin.distance_to(_tulang.get_bone_global_rest(_tulang.find_bone(sisi + "HandFinger1")).origin)
			var putar := _rangka(pose[b][1] * cermin, Vector3(0, -0.3, 1)) * _rangka(KEPAL_BATANG * cermin, KEPAL_DEPAN * cermin).inverse()
			var bahu: Vector3 = letak.call("Arm")
			var tuju: Vector3 = (pose[b][0] * cermin - Vector3(0, naik, 0)) / SKALA - putar * (KEPAL_PUSAT * cermin * panjang) - bahu
			var atas: float = bahu.distance_to(letak.call("ForeArm"))
			var bawah: float = (letak.call("ForeArm") as Vector3).distance_to(letak.call("Hand"))
			var jarak := minf(tuju.length(), (atas + bawah) * 0.995)
			tuju = tuju.normalized() * jarak
			var maju := (atas * atas - bawah * bawah + jarak * jarak) / (2 * jarak)
			var siku := (Vector3(0.45, -1, -0.2) * cermin).slide(tuju.normalized()).normalized() * sqrt(maxf(atas * atas - maju * maju, 0)) + tuju.normalized() * maju
			_arahkan(sisi + "Arm", siku)
			_arahkan(sisi + "ForeArm", tuju - siku)
			_putar(tangan, putar * _tulang.get_bone_global_rest(tangan).basis)
	for m: Node in _tulang.find_children("tangan*", "MeshInstance3D", true, false):
		m.visible = not pose.has("genggam")
	for m: Node in _tulang.find_children("kepal", "MeshInstance3D", true, false):
		m.visible = pose.has("genggam")

static func _rangka(x: Vector3, z: Vector3) -> Basis:
	x = x.normalized()
	z = z.slide(x).normalized()
	return Basis(x, z.cross(x), z)

func _putar(i: int, dasar: Basis) -> void:
	var induk := _tulang.get_bone_global_pose(_tulang.get_bone_parent(i)).basis
	_tulang.set_bone_pose_rotation(i, (induk.inverse() * dasar).get_rotation_quaternion())
	_tulang.force_update_all_bone_transforms()

func _arahkan(tulang: String, arah: Vector3) -> void:
	var i := _tulang.find_bone(tulang)
	var g := _tulang.get_bone_global_pose(i)
	var kini := (_tulang.get_bone_global_pose(_tulang.get_bone_children(i)[0]).origin - g.origin).normalized()
	_putar(i, Basis(Quaternion(kini, arah.normalized())) * g.basis)

## Helm motor. Rambut pendek disembunyikan supaya tidak menembus batoknya.
func pakai_helm(cat: Material) -> void:
	var benda: Node3D = (load("res://aset/model/helm.glb") as PackedScene).instantiate()
	(benda.find_children("*", "MeshInstance3D")[0] as MeshInstance3D).set_surface_override_material(0, cat)
	for m: MeshInstance3D in _tulang.find_children("*", "MeshInstance3D", true, false):
		if str(m.name).contains("short") or str(m.name).contains("bob"):
			m.visible = false
	var b := BoneAttachment3D.new()
	b.bone_name = "Head"
	_tulang.add_child(b)
	var r := _tulang.get_bone_global_rest(_tulang.find_bone("Head"))
	benda.transform = r.affine_inverse() * Transform3D(Basis.IDENTITY, r.origin)
	b.add_child(benda)

## Duduk di kursi memakai pose yang sama dengan tokoh yang duduk terus.
## Berhenti bergerak sama sekali, misalnya tergeletak. Kembali biasa lewat berdiri().
func kaku() -> void:
	_berdiri_y = _model.position.y
	_main.play("diam", 0)
	_main.seek(0, true)
	_main.pause()

func duduk(tinggi: float) -> void:
	kaku()
	var y := tinggi - _tulang.get_bone_global_pose(_tulang.find_bone("Hips")).origin.y * SKALA
	_model.position.y = y
	_duduk(DUDUK_KURSI, y)

func berdiri() -> void:
	_model.position.y = _berdiri_y
	_main.play(_santai, 0.2)

## Perlengkapan hujan: 0 tidak ada, 1 payung, 2 jas hujan. Hanya untuk tokoh yang berdiri.
func hujan(gaya: int) -> void:
	if gaya == _gaya_hujan:
		return
	_gaya_hujan = gaya
	for n in _benda_hujan:
		n.queue_free()
	_benda_hujan.clear()
	_akhiran = "_payung" if gaya == 1 else ""
	_diam = 0.0  # gerakan diam dipasang lagi dengan tangan yang benar
	var kepal := _tulang.find_children("kepal", "MeshInstance3D", true, false)
	if not kepal.is_empty():
		for m: Node in _tulang.find_children("tangan*", "MeshInstance3D", true, false):
			m.visible = gaya != 1
		kepal[0].visible = gaya == 1
	if gaya == 0:
		return
	var warna: String = WARNA_HUJAN.pick_random()
	if gaya == 2:
		_pakai_jas(Color(warna))
		return
	if not _mesh_hujan.has(warna):
		_mesh_hujan[warna] = _payung(Color(warna))
	var m := MeshInstance3D.new()
	m.mesh = _mesh_hujan[warna]
	m.visibility_range_end = 34
	var tangan := _tulang.get_bone_global_rest(_tulang.find_bone("RightHand"))
	var panjang := tangan.origin.distance_to(_tulang.get_bone_global_rest(_tulang.find_bone("RightHandFinger1")).origin)
	var ke_tangan := tangan.basis.orthonormalized().inverse()
	var batang := ke_tangan * (-KEPAL_BATANG * KANAN).normalized()
	m.transform = Transform3D(Basis(Quaternion(Vector3.UP, batang)), ke_tangan * (KEPAL_PUSAT * KANAN * panjang) + batang * 0.1)
	alat.add_child(m)
	_benda_hujan.append(m)

static func _payung(warna: Color) -> ArrayMesh:
	var p := Perakit.new()
	p.silinder(Vector3(0, -0.14, 0), Vector3(0, 0.92, 0), 0.009, 0.009, Color("3a3c40"), 6)
	p.silinder(Vector3(0, -0.2, 0), Vector3(0, -0.02, 0), 0.015, 0.015, Color("2a1d14"), 8)
	p.silinder(Vector3(0, 0.66, 0), Vector3(0, 0.80, 0), 0.58, 0.40, warna, 8)
	p.silinder(Vector3(0, 0.80, 0), Vector3(0, 0.88, 0), 0.40, 0.02, warna, 8)
	return p.mesh()

## Setelan jas hujan: salinan baju dan kulit tokoh yang digembungkan, jadi berlengan, bercelana, dan ikut bergerak; ditambah tudung.
func _pakai_jas(warna: Color) -> void:
	var bahan: Array = []
	for w: Color in [warna, warna.darkened(0.25)]:
		var b := StandardMaterial3D.new()
		b.albedo_color = w
		b.roughness = 0.5
		b.cull_mode = BaseMaterial3D.CULL_DISABLED
		b.vertex_color_use_as_albedo = true
		bahan.append(b)
	var kepala := AABB()
	for m: MeshInstance3D in _tulang.find_children("*", "MeshInstance3D", true, false):
		if m.skin == null or ["tas", "sablon", "kepal", "tangan"].any(func(n: String) -> bool: return str(m.name).begins_with(n)):
			continue
		if not _mesh_hujan.has(m.mesh):
			_mesh_hujan[m.mesh] = _gembungkan(m, _tulang)
		var h: Array = _mesh_hujan[m.mesh]
		if h[1].size != Vector3.ZERO:
			kepala = h[1] if kepala.size == Vector3.ZERO else kepala.merge(h[1])
		if h[0] == null:
			continue
		var s := MeshInstance3D.new()
		s.mesh = h[0]
		s.material_override = bahan[0]
		s.skin = m.skin
		s.visibility_range_end = 34
		m.get_parent().add_child(s)
		s.skeleton = s.get_path_to(_tulang)
		_benda_hujan.append(s)
	var t := BoneAttachment3D.new()
	t.bone_name = "Head"
	_tulang.add_child(t)
	var tudung := MeshInstance3D.new()
	tudung.mesh = _tudung(kepala.size / 2 + Vector3(0.018, 0.02, 0.018))
	tudung.material_override = bahan[1]
	tudung.transform = _tulang.get_bone_global_rest(_tulang.find_bone("Head")).affine_inverse() * Transform3D(Basis.IDENTITY, kepala.get_center() - Vector3(0, 0, 0.012))
	t.add_child(tudung)
	_benda_hujan.append(t)

## [mesh jas atau null, kotak kepala]. Kepala, tangan, dan kaki dibuang; badan lebih longgar daripada lengan.
static func _gembungkan(m: MeshInstance3D, t: Skeleton3D) -> Array:
	var asal := m.mesh.surface_get_arrays(0)
	var titik: PackedVector3Array = asal[Mesh.ARRAY_VERTEX]
	var arah: PackedVector3Array = asal[Mesh.ARRAY_NORMAL]
	var tulang: PackedInt32Array = asal[Mesh.ARRAY_BONES]
	var bobot: PackedFloat32Array = asal[Mesh.ARRAY_WEIGHTS]
	var longgar: Array[float] = []
	var kepala: Array[bool] = []
	for i in m.skin.get_bind_count():
		var nama := str(m.skin.get_bind_name(i))
		if nama == "":
			nama = t.get_bone_name(m.skin.get_bind_bone(i))
		kepala.append(nama == "Head")
		longgar.append(-1.0 if ["Head", "Neck", "Hand", "Finger", "Thumb", "Foot", "Toe"].any(func(n: String) -> bool: return nama.contains(n)) else 0.02 if nama.contains("Arm") else 0.03)
	var leher := t.get_bone_global_rest(t.find_bone("Head")).origin.y
	var pinggul := t.get_bone_global_rest(0).origin.y
	var rata := {}  # normal dihaluskan antar titik yang berimpit, supaya jahitan tidak robek
	for i in titik.size():
		var k := titik[i].snapped(Vector3.ONE * 0.0005)
		rata[k] = rata.get(k, Vector3.ZERO) + arah[i]
	var pakai := PackedByteArray()
	pakai.resize(titik.size())
	var warna := PackedColorArray()
	var kotak := AABB()
	var baru := PackedVector3Array()
	for i in titik.size():
		var utama := i * 4
		var tebal := 0.0
		for j in 4:
			if bobot[i * 4 + j] > bobot[utama]:
				utama = i * 4 + j
			tebal += bobot[i * 4 + j] * maxf(longgar[tulang[i * 4 + j]], 0.012)
		pakai[i] = int(longgar[tulang[utama]] > 0)
		if kepala[tulang[utama]] and titik[i].y > leher:
			kotak = AABB(titik[i], Vector3(0.001, 0.001, 0.001)) if kotak.size == Vector3.ZERO else kotak.expand(titik[i])
		var n: Vector3 = (rata[titik[i].snapped(Vector3.ONE * 0.0005)] as Vector3).normalized()
		arah[i] = n
		baru.append(titik[i] + n * tebal)
		warna.append(Color.WHITE if titik[i].y > pinggul - 0.06 else Color(0.72, 0.72, 0.72))
	var rusuk: PackedInt32Array = []
	var segi: PackedInt32Array = asal[Mesh.ARRAY_INDEX]
	for i in range(0, segi.size(), 3):
		if pakai[segi[i]] + pakai[segi[i + 1]] + pakai[segi[i + 2]] >= 2:
			rusuk.append_array([segi[i], segi[i + 1], segi[i + 2]])
	if rusuk.is_empty() or ["long", "short", "bob", "rambut", "afro", "shoes", "kilap"].any(func(n: String) -> bool: return str(m.name).contains(n)):
		return [null, kotak]
	var isi := []
	isi.resize(Mesh.ARRAY_MAX)
	isi[Mesh.ARRAY_VERTEX] = baru
	isi[Mesh.ARRAY_NORMAL] = arah
	isi[Mesh.ARRAY_COLOR] = warna
	isi[Mesh.ARRAY_BONES] = tulang
	isi[Mesh.ARRAY_WEIGHTS] = bobot
	isi[Mesh.ARRAY_INDEX] = rusuk
	var hasil := ArrayMesh.new()
	hasil.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, isi)
	return [hasil, kotak]

## Tudung bulat dengan lubang muka dan bibir tebal.
static func _tudung(r: Vector3) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_color(Color.WHITE)
	const A := 20
	const B := 12
	# Kutubnya di belakang kepala; makin besar b makin ke depan sampai tepi lubang muka.
	var di := func(a: int, b: int) -> Vector3:
		var u := TAU * a / A
		var v := lerpf(0.0, 2.05, float(b) / B)
		return Vector3(sin(v) * cos(u), sin(v) * sin(u) - (0.25 * maxf(0, -sin(u)) if b > 5 else 0.0), -cos(v))
	for a in A:
		for b in B:
			for t: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
				var q: Vector3 = di.call(a + t[0], b + t[1])
				s.set_normal((q / r).normalized())
				s.add_vertex(q * r)
	return s.commit()

func ayun_palu() -> void:
	_main.play("palu", 0.08, 3.2)
	_main.seek(0.5)

## `jarak` = meter yang ditempuh bingkai ini; 0 = diam. Mengembalikan true tepat saat kaki menapak.
func geser_ke(g: Vector2) -> void:
	if g == Vector2.ZERO and geser == g:
		return
	geser = g
	var l := global_basis.inverse() * Vector3(g.x, 0, g.y)
	_model.position.x = l.x
	_model.position.z = l.z

func langkah(jarak: float, delta: float) -> bool:
	if _main.current_animation == "palu" and _main.is_playing() and jarak <= 0.0:
		return false
	_diam = _diam + delta if jarak <= 0.0 else 0.0
	if _diam > 0.08:
		if _main.current_animation != _santai + _akhiran:
			_main.play(_santai + _akhiran, 0.25)
		return false
	if jarak <= 0.0:
		return false
	var laju := jarak / delta
	var gaya := "lari" if laju > 3.0 else "jalan"
	if _main.current_animation != gaya + _akhiran:
		_main.play(gaya + _akhiran, 0.18)
	_main.speed_scale = 1.0
	_main.play(gaya + _akhiran, -1, laju / float(LAJU[gaya]))
	var t := _main.current_animation_position / _main.current_animation_length
	var tapak := int(t * 2) != int(_lama * 2)
	_lama = t
	return tapak

## Berkedip tiap beberapa detik. Hanya tokoh dengan bentuk wajah "kedip" yang punya.
func _kedip() -> void:
	var kelopak: Array = _tulang.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.find_blend_shape_by_name("kedip") >= 0)
	if kelopak.is_empty():
		return
	ready.connect(func() -> void:
		var t := create_tween().set_loops()
		t.tween_interval(randf_range(2.2, 5.0))
		for tutup: float in [1.0, 0.0]:
			t.tween_method(func(v: float) -> void:
				for m: MeshInstance3D in kelopak:
					m.set_blend_shape_value(m.find_blend_shape_by_name("kedip"), v), 1.0 - tutup, tutup, 0.09))
