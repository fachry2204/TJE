class_name Sentuh
extends Control
## Joystik kiri dan dua tombol kanan untuk HP. Muncul di HP, atau setelah layar disentuh.

const JARI := 78.0
var arah := Vector2.ZERO
var alat := false
var geser := Vector2.ZERO  ## geseran jari yang memutar kamera
var interaksi_baru := false
var ada_interaksi := false
var ada_alat := false

var _jari_joystik := -1
var _jari_alat := -1
var _jari_kamera := -1
var _pusat := Vector2.ZERO
var _ujung := Vector2.ZERO

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")

func lepas() -> void:
	arah = Vector2.ZERO
	alat = false
	interaksi_baru = false
	_jari_joystik = -1
	_jari_alat = -1
	_jari_kamera = -1
	geser = Vector2.ZERO
	queue_redraw()

func atur(interaksi: bool, pakai: bool) -> void:
	if interaksi != ada_interaksi or pakai != ada_alat:
		ada_interaksi = interaksi
		ada_alat = pakai
		queue_redraw()

func _letak_alat() -> Vector2:
	return size - Vector2(130, 140)

func _letak_interaksi() -> Vector2:
	return size - Vector2(290, 105)

func sentuhan(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if not visible:
			visible = true
		if e.pressed:
			if e.position.distance_to(_letak_alat()) < 92:
				_jari_alat = e.index
				alat = true
			elif e.position.distance_to(_letak_interaksi()) < 76:
				interaksi_baru = true
			elif e.position.x < size.x * 0.5 and e.position.y > 120 and _jari_joystik < 0:
				_jari_joystik = e.index
				_pusat = e.position
				_ujung = e.position
			elif _jari_kamera < 0:
				_jari_kamera = e.index
		else:
			if e.index == _jari_alat:
				_jari_alat = -1
				alat = false
			if e.index == _jari_kamera:
				_jari_kamera = -1
			if e.index == _jari_joystik:
				_jari_joystik = -1
				arah = Vector2.ZERO
	elif e is InputEventScreenDrag and e.index == _jari_kamera:
		geser += e.relative
	elif e is InputEventScreenDrag and e.index == _jari_joystik:
		_ujung = _pusat + (e.position - _pusat).limit_length(JARI)
		arah = (_ujung - _pusat) / JARI
		if arah.length() < 0.15:
			arah = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	var p := _pusat if _jari_joystik >= 0 else Vector2(170, size.y - 160)
	var u := _ujung if _jari_joystik >= 0 else p
	draw_circle(p, JARI, Color(0, 0, 0, 0.32), true, -1, true)
	draw_arc(p, JARI, 0, TAU, 48, Color(1, 1, 1, 0.55), 3, true)
	draw_circle(u, 34, Color(1, 1, 1, 0.8), true, -1, true)
	_tombol(_letak_alat(), 72, "ALAT", ada_alat, alat)
	_tombol(_letak_interaksi(), 54, "AKSI", ada_interaksi, false)

func _tombol(p: Vector2, r: float, teks: String, aktif: bool, tekan: bool) -> void:
	draw_circle(p, r, Color(Gaya.ORANYE, 1.0 if tekan else 0.9) if aktif else Color(0, 0, 0, 0.32), true, -1, true)
	draw_arc(p, r, 0, TAU, 48, Color(1, 1, 1, 0.9 if aktif else 0.35), 3, true)
	draw_string(Gaya.TEBAL, p + Vector2(-r, 7), teks, HORIZONTAL_ALIGNMENT_CENTER, r * 2, 20, Gaya.HITAM if aktif else Color(1, 1, 1, 0.5))
