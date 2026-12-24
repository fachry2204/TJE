extends Control
## Menu awal dan keterangan bahwa ceritanya fiktif.

var _yakin := false

func _ready() -> void:
	var latar: Node2D = $Latar
	latar.add_child(Latar.halte())
	var t := create_tween().set_loops()
	t.tween_property(latar, "position:x", -2700.0, 90.0).from(0.0).set_trans(Tween.TRANS_SINE)
	t.tween_property(latar, "position:x", 0.0, 90.0).set_trans(Tween.TRANS_SINE)
	var kolom := VBoxContainer.new()
	kolom.add_theme_constant_override("separation", 12)
	kolom.set_anchors_and_offsets_preset(PRESET_CENTER_LEFT)
	kolom.grow_vertical = GROW_DIRECTION_BOTH
	kolom.offset_left = 84
	add_child(kolom)
	var judul := Gaya.tulisan("MANDOR\nHALTE", 104, Gaya.KREM, true)
	judul.add_theme_constant_override("line_spacing", -34)
	kolom.add_child(judul)
	kolom.add_child(Gaya.tulisan(DataGame.teks("Halte {halte}"), 26, Color("ffc21c"), true))
	kolom.add_child(Gaya.tulisan("Bangun haltenya, layani penumpangnya,\ndan pasang nama bapakmu di papan.", 21))
	var ada := Simpanan.ada()
	var pertama: Button
	if ada:
		pertama = Gaya.tombol("Lanjutkan")
		pertama.pressed.connect(_mulai.bind(false))
		kolom.add_child(pertama)
	var baru := Gaya.tombol("Main baru", not ada)
	baru.pressed.connect(func() -> void:
		if ada and not _yakin:
			_yakin = true
			baru.text = "Hapus simpanan lama?"
			return
		_mulai(true))
	kolom.add_child(baru)
	if not OS.has_feature("web"):
		var keluar := Gaya.tombol("Keluar", false)
		keluar.pressed.connect(get_tree().quit)
		kolom.add_child(keluar)
	(pertama if pertama else baru).grab_focus()
	var ket := Gaya.tulisan("Cerita, tokoh, dan pembangunan ulang halte di game ini fiktif. Game buatan penggemar, bukan game resmi.  Versi 0.2 (M1)", 16, Color("d8ccb8"))
	ket.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	ket.offset_left = 84
	ket.offset_top = -46
	add_child(ket)

func _notification(apa: int) -> void:
	if apa == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()

func _mulai(baru: bool) -> void:
	Simpanan.mulai_baru = baru
	get_tree().change_scene_to_file("res://scenes/dunia/dunia.tscn")
