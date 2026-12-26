extends Control
## Menu awal dan keterangan bahwa ceritanya fiktif.

var _yakin := false

func _ready() -> void:
	if DataGame.ambil("merek")["aktif"] == "asli":
		$Latar.texture = load("res://aset/gambar/menu.jpg")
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
	kolom.add_child(Gaya.tulisan("Kamu managernya. Bangun halte\ndari konter biasa sampai megah.", 21))
	var ada := Simpanan.ada()
	if not ada and FileAccess.file_exists(Simpanan.jalur):
		kolom.add_child(Gaya.tulisan("Simpanan tidak bisa dibaca. Cek versi game.", 16, Gaya.KREM))
	var pertama: Button
	if ada:
		pertama = Gaya.tombol("Pulihkan cadangan" if Simpanan.cadangan else "Lanjutkan", true, true)
		pertama.pressed.connect(_mulai.bind(false))
		kolom.add_child(pertama)
	var baru := Gaya.tombol("Main baru", not ada, true)
	baru.pressed.connect(func() -> void:
		if (ada or FileAccess.file_exists(Simpanan.jalur)) and not _yakin:
			_yakin = true
			baru.text = "Hapus simpanan lama?"
			return
		_buat_tokoh())
	kolom.add_child(baru)
	if DataGame.cp_aktif():
		var cp := Gaya.tombol("Game CP", false, true)
		cp.pressed.connect(func() -> void:
			var p := PanelCp.new(null)
			p.selesai.connect(func() -> void:
				p.queue_free()
				cp.grab_focus())
			add_child(p)
			p.tutup.grab_focus())
		kolom.add_child(cp)
	if not OS.has_feature("web"):
		var keluar := Gaya.tombol("Keluar", false, true)
		keluar.pressed.connect(get_tree().quit)
		kolom.add_child(keluar)
	(pertama if pertama else baru).grab_focus()
	var ket := Gaya.tulisan("Cerita, tokoh, dan pembangunan halte di game ini fiktif. Game buatan penggemar, bukan game resmi.  Versi %s" % ProjectSettings.get_setting("application/config/version"), 16, Color("d8ccb8"))
	ket.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	ket.offset_left = 84
	ket.offset_top = -46
	add_child(ket)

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
	# Tulisan harus sempat tampil sebelum kota dibangun; sesudah itu TiraiMuat di Dunia yang meneruskan.
	add_child(TiraiMuat.layar(0.05))
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/dunia/dunia.tscn")
