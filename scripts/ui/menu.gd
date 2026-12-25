extends Control
## Menu awal dan keterangan bahwa ceritanya fiktif.

var _yakin := false
var _lalin := Lalin.new()
var _waktu := 0.0
var _suara: SuaraKota

func _ready() -> void:
	_lalin.siapkan($Kota)
	($Kota as Kota).set_jam(9.0)
	_suara = SuaraKota.new(_lalin)
	add_child(_suara)
	var kolom := VBoxContainer.new()
	kolom.add_theme_constant_override("separation", 12)
	kolom.set_anchors_and_offsets_preset(PRESET_CENTER_LEFT)
	kolom.grow_vertical = GROW_DIRECTION_BOTH
	kolom.offset_left = 84
	add_child(kolom)
	var judul := Gaya.tulisan(DataGame.teks("{judul}").replace(" ", "\n"), 104, Gaya.KREM, true)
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
		_buat_tokoh())
	kolom.add_child(baru)
	if not OS.has_feature("web"):
		var keluar := Gaya.tombol("Keluar", false)
		keluar.pressed.connect(get_tree().quit)
		kolom.add_child(keluar)
	(pertama if pertama else baru).grab_focus()
	var ket := Gaya.tulisan("Cerita, tokoh, dan pembangunan ulang halte di game ini fiktif. Game buatan penggemar, bukan game resmi.  Versi 0.4", 16, Color("d8ccb8"))
	ket.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	ket.offset_left = 84
	ket.offset_top = -46
	add_child(ket)

## Kamera menyusuri jalan pelan-pelan, dari halte ke deretan ruko lalu balik lagi.
func _process(delta: float) -> void:
	_waktu += delta
	_lalin.maju(minf(delta, 0.05), Vector2.ZERO)
	var x := lerpf(17.0, 76.0, (1.0 - cos(_waktu * 0.035)) / 2)
	($Kamera as Camera3D).look_at_from_position(Vector3(x - 3, 6.2, 37), Vector3(x + 1, 3.0, 18))
	_suara.perbarui(delta, ($Kamera as Camera3D).position + Vector3(0, -3, -8), 9.0)

func _exit_tree() -> void:
	_lalin.free()

func _notification(apa: int) -> void:
	if apa == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()

func _buat_tokoh() -> void:
	var p := PanelTokoh.new()
	p.batal.connect(p.queue_free)
	p.selesai.connect(func(d: Dictionary) -> void:
		Simpanan.tokoh_baru = d
		_mulai(true))
	add_child(p)

func _mulai(baru: bool) -> void:
	Simpanan.mulai_baru = baru
	get_tree().change_scene_to_file("res://scenes/dunia/dunia.tscn")
