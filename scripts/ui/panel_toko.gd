class_name PanelToko
extends HBoxContainer
## Isi toko pakaian, sepatu, HP, dan merchandise. Barang yang ditunjuk langsung dicoba di tokohnya sebelum dibeli.

var _k: Keadaan
var _barang: Array
var _panggung: PanggungTokoh
var _daftar := VBoxContainer.new()

func _init(k: Keadaan, barang: Array) -> void:
	_k = k
	_barang = barang
	add_theme_constant_override("separation", 12)
	if barang[0].has("pakai"):
		_panggung = PanggungTokoh.new(k.tokoh)
		var layar := SubViewportContainer.new()
		layar.stretch = true
		layar.custom_minimum_size = Vector2(230, 330)
		layar.add_child(_panggung)
		layar.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
				_panggung.putar += e.relative.x * 0.012)
		add_child(layar)
	var gulung := ScrollContainer.new()
	gulung.custom_minimum_size = Vector2(330, 330)
	gulung.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_daftar.size_flags_horizontal = SIZE_EXPAND_FILL
	_daftar.add_theme_constant_override("separation", 5)
	gulung.add_child(_daftar)
	add_child(gulung)
	_isi()

func _isi() -> void:
	for n in _daftar.get_children():
		n.queue_free()
	for b: Dictionary in _barang:
		var kotak := PanelContainer.new()
		kotak.add_theme_stylebox_override("panel", Gaya.kotak(Color("322d2a"), 6, 6))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var contoh := PanelContainer.new()
		contoh.custom_minimum_size = Vector2(34, 34)
		contoh.add_theme_stylebox_override("panel", Gaya.kotak(Color(str(b["warna"])), 5, 2))
		var berkas := DataGame.teks("{%s}" % b["gambar"]) if b.has("gambar") else ""
		if berkas != "":
			var g := TextureRect.new()
			g.texture = load(berkas)
			g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			g.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			contoh.add_child(g)
		h.add_child(contoh)
		var kiri := VBoxContainer.new()
		kiri.size_flags_horizontal = SIZE_EXPAND_FILL
		kiri.add_theme_constant_override("separation", -2)
		var nama := Gaya.tulisan(b["nama"], 13, Gaya.KREM, true)
		nama.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		kiri.add_child(nama)
		var punya: bool = b["id"] in _k.barang
		kiri.add_child(Gaya.tulisan("Sudah punya" if punya else DataGame.rupiah(int(b["harga"])), 12, Color("cfc3ae")))
		h.add_child(kiri)
		var dipakai := punya and (not b.has("pakai") or _k.sedang_dipakai(b))
		var t := Gaya.tombol(("Dipakai" if b.has("pakai") else "Punya") if dipakai else "Pakai" if punya else "Beli", not punya)
		t.custom_minimum_size = Vector2(72, 28)
		t.size_flags_vertical = SIZE_SHRINK_CENTER
		t.disabled = dipakai or (not punya and _k.kas < int(b["harga"]))
		t.pressed.connect(func() -> void:
			_k.beli_barang(b)
			_coba({})
			_isi())
		h.add_child(t)
		kotak.add_child(h)
		if _panggung:
			for n: Control in [kotak, t]:
				n.mouse_entered.connect(_coba.bind(b["pakai"]))
		_daftar.add_child(kotak)

func _coba(pakai: Dictionary) -> void:
	if _panggung:
		_panggung.ganti(Tokoh.rapikan(_k.tokoh.merged(pakai, true)))
