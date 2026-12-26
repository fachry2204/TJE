class_name PanggungTokoh
extends SubViewport
## Panggung kecil berisi satu tokoh: seluruh badan untuk layar Buat Tokoh, atau wajah saja untuk dialog.
## `d` = dandanan tokoh utama, atau {"model": nama} untuk orang lain.

var putar := 0.35
var _orang: Orang
var _wajah: bool

func _init(d: Dictionary, wajah := false) -> void:
	_wajah = wajah
	own_world_3d = true
	size = Vector2i(360, 360) if wajah else Vector2i(520, 640)
	msaa_3d = Viewport.MSAA_4X
	var w := WorldEnvironment.new()
	w.environment = Environment.new()
	w.environment.background_mode = Environment.BG_COLOR
	w.environment.background_color = Color("5f7f8c") if wajah else Color("3b4a50")
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	w.environment.ambient_light_color = Color("dfe8f0")
	w.environment.ambient_light_energy = 0.4
	w.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	add_child(w)
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.6, 0.6, 0)
	l.light_energy = 0.8
	add_child(l)
	var k := Camera3D.new()
	k.fov = 17 if wajah else 30
	add_child(k)
	ganti(d)
	if wajah:
		var y: float = _orang._tulang.get_bone_global_rest(_orang._tulang.find_bone("Head")).origin.y * Orang.SKALA + _orang.get_child(0).position.y + 0.07
		k.look_at_from_position(Vector3(0.28, y + 0.04, 1.4), Vector3(0, y, 0))
	else:
		k.look_at_from_position(Vector3(0, 1.05, 3.9), Vector3(0, 0.86, 0))

func ganti(d: Dictionary) -> void:
	var waktu := 0.0
	if _orang:
		waktu = _orang._main.current_animation_position
		_orang.free()
	_orang = Orang.new(d["model"]) if d.has("model") else Orang.pemain(d)
	add_child(_orang)
	if not _wajah:
		# Pilihan pakaian memakai pose pratinjau yang sama.
		_orang._main.seek(waktu, true)
		_orang.rotation.y = putar
	if _wajah:
		_orang._main.active = false
		_orang._tulang.reset_bone_poses()

func _process(_delta: float) -> void:
	if not _wajah:
		_orang.rotation.y = putar
