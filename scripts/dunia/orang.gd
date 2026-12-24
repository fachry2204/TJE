class_name Orang
extends Node3D
## Tokoh 3D dari aset/model. Menghadap +z. Gerakannya rekaman gerak manusia, disimpan sekali di raka.glb.

const WARGA := ["warga1", "warga2", "warga3", "warga4", "warga5"]
## Desain kaus penggemar yang cocok dengan warna bajunya. Gambarnya dari data/merek.json.
const KAUS := {"fans1": ["kaus_1", "kaus_4", "kaus_3"], "fans2": ["kaus_2", "kaus_6"], "fans3": ["kaus_6", "kaus_5"], "fans4": ["kaus_4", "kaus_3", "kaus_1"], "fans5": ["kaus_5"],
	"tamu1": ["kaus_1"], "tamu2": ["kaus_4"], "tamu4": ["kaus_3"], "tamu5": ["kaus_5"]}
const SKALA := 1.08
## Laju asli rekaman dalam m/detik.
const LAJU := {"jalan": 1.13 * SKALA, "lari": 2.79 * SKALA}
const DUDUK_KURSI := {"UpLeg": Vector3(.22, -.08, 1), "Leg": Vector3(0, -1, .05), "Foot": Vector3(.1, -.35, 1), "Arm": Vector3(.2, -1, .3), "ForeArm": Vector3(-.12, -.3, 1), "Hand": Vector3(-.1, -.3, 1)}
const DUDUK_MOTOR := {"UpLeg": Vector3(.2, -.22, 1), "Leg": Vector3(0, -1, -.12), "Foot": Vector3(.05, -.3, 1), "Arm": Vector3(.22, -.9, .62), "ForeArm": Vector3(.04, .02, 1), "Hand": Vector3(-.1, -.25, 1)}

static var _gerak: AnimationLibrary
static var _bahan_kaus: Dictionary = {}

var alat: BoneAttachment3D  ## pegangan di tangan kanan
var _tulang: Skeleton3D
var _main := AnimationPlayer.new()
var _santai := "diam"
var _diam := 1.0
var _lama := 0.0

static func sembarang(r: RandomNumberGenerator, fans := false) -> String:
	return "fans%d" % r.randi_range(1, 5) if fans else str(WARGA[r.randi() % WARGA.size()])

static func _ambil_gerak() -> AnimationLibrary:
	if _gerak == null:
		var asal: Node = (load("res://aset/model/raka.glb") as PackedScene).instantiate()
		_gerak = (asal.get_node("AnimationPlayer") as AnimationPlayer).get_animation_library("").duplicate(true)
		for n in _gerak.get_animation_list():
			_gerak.get_animation(n).loop_mode = Animation.LOOP_NONE if n == "palu" else Animation.LOOP_LINEAR
		asal.free()
	return _gerak

## `pose` kosong = berdiri memakai rekaman `santai`; selain itu duduk dengan pinggul setinggi `tinggi`.
func _init(nama := "raka", santai := "diam", pose := {}, tinggi := 0.0) -> void:
	var model: Node3D = (load("res://aset/model/%s.glb" % nama) as PackedScene).instantiate()
	model.scale = Vector3.ONE * SKALA
	add_child(model)
	_tulang = model.find_children("*", "Skeleton3D")[0]
	_santai = santai
	if model.has_node("AnimationPlayer"):
		model.get_node("AnimationPlayer").free()
	if KAUS.has(nama):
		_pasang_kaus(model, KAUS[nama])
	if not pose.is_empty():
		_duduk(pose)
		model.position.y = tinggi - _tulang.get_bone_global_pose(_tulang.find_bone("Hips")).origin.y * SKALA
		return
	alat = BoneAttachment3D.new()
	alat.bone_name = "RightHand"
	_tulang.add_child(alat)
	# Rekaman dibuat untuk pinggul Raka; tokoh lain menyesuaikan tinggi, lalu telapak diturunkan sampai menapak.
	_tulang.motion_scale = _tulang.get_bone_global_rest(0).origin.y / 0.831
	model.position.y = -0.08 * SKALA * _tulang.motion_scale
	_main.add_animation_library("", _ambil_gerak())
	model.add_child(_main)
	_main.play(santai)
	_main.seek(randf() * _main.current_animation_length)

func _pasang_kaus(model: Node3D, pilihan: Array) -> void:
	var berkas := DataGame.teks("{%s}" % pilihan[randi() % pilihan.size()])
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

## Mengarahkan tiap tulang ke arah yang diminta; sumbu x dicerminkan untuk sisi kanan.
func _duduk(pose: Dictionary) -> void:
	for sisi: String in ["Left", "Right"]:
		for b: String in pose:
			var i := _tulang.find_bone(sisi + b)
			var anak := _tulang.get_bone_children(i)[0]
			var g := _tulang.get_bone_global_pose(i)
			var arah: Vector3 = pose[b]
			if sisi == "Right":
				arah.x = -arah.x
			var kini := (_tulang.get_bone_global_pose(anak).origin - g.origin).normalized()
			g.basis = Basis(Quaternion(kini, arah.normalized())) * g.basis
			_tulang.set_bone_global_pose(i, g)

func ayun_palu() -> void:
	_main.play("palu", 0.08, 3.2)
	_main.seek(0.5)

## `jarak` = meter yang ditempuh bingkai ini; 0 = diam. Mengembalikan true tepat saat kaki menapak.
func langkah(jarak: float, delta: float) -> bool:
	if _main.current_animation == "palu" and _main.is_playing() and jarak <= 0.0:
		return false
	_diam = _diam + delta if jarak <= 0.0 else 0.0
	if _diam > 0.08:
		if _main.current_animation != _santai:
			_main.play(_santai, 0.25)
		return false
	if jarak <= 0.0:
		return false
	var laju := jarak / delta
	var gaya := "lari" if laju > 2.3 else "jalan"
	if _main.current_animation != gaya:
		_main.play(gaya, 0.18)
	_main.speed_scale = 1.0
	_main.play(gaya, -1, laju / float(LAJU[gaya]))
	var t := _main.current_animation_position / _main.current_animation_length
	var tapak := int(t * 2) != int(_lama * 2)
	_lama = t
	return tapak
