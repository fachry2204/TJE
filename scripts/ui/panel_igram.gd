class_name PanelIgram
extends VBoxContainer
## Layar HP: akun IGRAM, daftar foto, komentar, dan balasannya.

signal foto

const REDUP := Color("a9a2b8")
var _k: Keadaan
var _r := RandomNumberGenerator.new()
var _isi: VBoxContainer
var _angka: Label

func _init(k: Keadaan) -> void:
	_k = k
	_r.randomize()
	add_theme_constant_override("separation", 8)
	if not k.igram.akun:
		var ajak := Gaya.tulisan("Unggah foto halte, kumpulkan pengikut, dan balas komentar.\nNama akunmu: %s" % Igram.nama_akun(k.tokoh), 14, REDUP)
		ajak.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(ajak)
		var buat := Gaya.tombol("Buat akun")
		buat.pressed.connect(func() -> void:
			k.igram.akun = true
			for n in get_children():
				n.queue_free()
			_susun())
		add_child(buat)
		return
	_susun()

func _susun() -> void:
	_isi = VBoxContainer.new()
	_angka = Gaya.tulisan("", 13, REDUP)
	_k.igram.belum_dibaca = 0
	add_child(Gaya.tulisan(Igram.nama_akun(_k.tokoh), 15, Gaya.KREM, true))
	add_child(_angka)
	var baris := HBoxContainer.new()
	baris.add_theme_constant_override("separation", 6)
	var jepret := Gaya.tombol("Ambil foto")
	jepret.pressed.connect(foto.emit)
	var semua := Gaya.tombol("Balas semua", false)
	semua.pressed.connect(func() -> void:
		for p: Dictionary in _k.igram.posting:
			for c: Dictionary in _k.igram.komentar(p, _k.sekarang()):
				_k.igram.balas(c, _r)
		_tampilkan())
	for b: Button in [jepret, semua]:
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		baris.add_child(b)
	add_child(baris)
	var gulung := ScrollContainer.new()
	gulung.size_flags_vertical = SIZE_EXPAND_FILL
	gulung.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_isi.size_flags_horizontal = SIZE_EXPAND_FILL
	_isi.add_theme_constant_override("separation", 6)
	gulung.add_child(_isi)
	add_child(gulung)
	_tampilkan()

func _tampilkan() -> void:
	var g := _k.igram
	_angka.text = "%d foto     %d pengikut" % [g.posting.size(), g.pengikut]
	for n in _isi.get_children():
		n.queue_free()
	if g.posting.is_empty():
		_isi.add_child(Gaya.tulisan("Belum ada foto. Yuk ambil yang pertama.", 13, REDUP))
	for p: Dictionary in g.posting:
		var jalur := _k.igram.jalur_foto(int(p["id"]))
		var gambar := Image.load_from_file(jalur) if FileAccess.file_exists(jalur) else null
		if gambar:
			var t := TextureRect.new()
			t.texture = ImageTexture.create_from_image(gambar)
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			t.custom_minimum_size = Vector2(0, 250)
			_isi.add_child(t)
		_isi.add_child(_kalimat(p["caption"], 14, Gaya.KREM))
		var komentar := g.komentar(p, _k.sekarang())
		_isi.add_child(Gaya.tulisan("%d suka     %d komentar" % [g.suka(p, _k.sekarang()), komentar.size()], 12, REDUP))
		for c: Dictionary in komentar:
			var b := HBoxContainer.new()
			var isi := _kalimat("%s  %s" % [c["nama"], c["teks"]], 13, Color("ded6ea"))
			b.add_child(isi)
			if c["balas"] == "":
				var t := Gaya.tombol("Balas", false)
				t.custom_minimum_size = Vector2(58, 24)
				t.add_theme_font_size_override("font_size", 12)
				t.size_flags_vertical = SIZE_SHRINK_CENTER
				t.pressed.connect(func() -> void:
					g.balas(c, _r)
					_tampilkan())
				b.add_child(t)
			_isi.add_child(b)
			if c["balas"] != "":
				_isi.add_child(_kalimat("      Kamu: %s" % c["balas"], 13, Color("ffc21c")))
		_isi.add_child(HSeparator.new())

func _kalimat(teks: String, ukuran: int, warna: Color) -> Label:
	var l := Gaya.tulisan(teks, ukuran, warna)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	return l
