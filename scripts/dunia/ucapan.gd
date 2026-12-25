class_name Ucapan
extends Node3D
## Kata-kata di atas kepala. Digambar di lapisan layar, bukan di dunia 3D, supaya tetap tajam waktu resolusi 3D diturunkan.

const UKURAN := 12
var teks := ""
var jangkau := INF  ## meter dari kamera
var _tulisan := Label.new()

func _init(isi: String, warna: Color) -> void:
	teks = isi
	_tulisan.text = isi
	_tulisan.add_theme_font_override("font", Gaya.TEBAL)
	_tulisan.add_theme_font_size_override("font_size", UKURAN)
	_tulisan.add_theme_color_override("font_color", warna)
	_tulisan.add_theme_color_override("font_outline_color", Color("1b1816"))
	_tulisan.add_theme_constant_override("outline_size", 5)
	_tulisan.add_theme_constant_override("line_spacing", -2)
	_tulisan.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tulisan.autowrap_mode = TextServer.AUTOWRAP_WORD
	_tulisan.size.x = minf(Gaya.TEBAL.get_string_size(isi, HORIZONTAL_ALIGNMENT_LEFT, -1, UKURAN).x + 8, 190)
	_tulisan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tulisan.visible = false
	add_child(_tulisan)
	add_to_group("ucapan")

func _process(_delta: float) -> void:
	var kamera := get_viewport().get_camera_3d()
	_tulisan.visible = kamera != null and is_visible_in_tree() and not kamera.is_position_behind(global_position) and kamera.global_position.distance_to(global_position) < jangkau
	if _tulisan.visible:
		_tulisan.position = kamera.unproject_position(global_position) - Vector2(_tulisan.size.x / 2, _tulisan.size.y)
		# Yang tertimpa ucapan lain naik ke atasnya, supaya dua-duanya terbaca.
		for u: Ucapan in get_tree().get_nodes_in_group("ucapan"):
			if u == self:
				break
			if u._tulisan.visible and u._tulisan.get_rect().intersects(_tulisan.get_rect()):
				_tulisan.position.y = u._tulisan.position.y - _tulisan.size.y
