class_name PanelTokoh
extends PanelContainer
## Layar Buat Tokoh sebelum permainan baru. Geser gambarnya untuk memutar tokoh.

signal selesai(d: Dictionary)
signal batal

var d := Tokoh.bawaan()
var _panggung := PanggungTokoh.new(d)
var _kolom := VBoxContainer.new()
var _nama := LineEdit.new()
var _data: Dictionary = DataGame.ambil("tokoh")

func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	add_theme_stylebox_override("panel", Gaya.kotak(Color("262220"), 0, 26))
	var baris := HBoxContainer.new()
	baris.add_theme_constant_override("separation", 30)
	add_child(baris)
	var layar := SubViewportContainer.new()
	layar.stretch = true
	layar.custom_minimum_size = Vector2(500, 0)
	layar.add_child(_panggung)
	layar.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_panggung.putar += e.relative.x * 0.012)
	baris.add_child(layar)
	var kanan := VBoxContainer.new()
	kanan.size_flags_horizontal = SIZE_EXPAND_FILL
	kanan.add_theme_constant_override("separation", 12)
	baris.add_child(kanan)
	kanan.add_child(Gaya.tulisan("Buat Tokoh", 38, Gaya.KREM, true))
	var gulung := ScrollContainer.new()
	gulung.size_flags_vertical = SIZE_EXPAND_FILL
	gulung.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_kolom.size_flags_horizontal = SIZE_EXPAND_FILL
	_kolom.add_theme_constant_override("separation", 7)
	gulung.add_child(_kolom)
	kanan.add_child(gulung)
	_nama.max_length = Tokoh.PANJANG_NAMA
	_nama.text = d["nama"]
	_nama.custom_minimum_size = Vector2(0, 48)
	_nama.add_theme_font_size_override("font_size", 22)
	_nama.text_changed.connect(func(n: String) -> void: d["nama"] = n)
	var bawah := HBoxContainer.new()
	bawah.add_theme_constant_override("separation", 10)
	for t: Array in [["Kembali", false, batal.emit], ["Acak", false, _acak], ["Mulai main", true, func() -> void: selesai.emit(Tokoh.rapikan(d))]]:
		var b := Gaya.tombol(t[0], t[1], true)
		b.custom_minimum_size.x = 150
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(t[2])
		bawah.add_child(b)
	kanan.add_child(bawah)
	_isi()

func _acak() -> void:
	d = Tokoh.acak(d["nama"])
	_berubah()

func _berubah() -> void:
	var nama: String = d["nama"]
	d = Tokoh.rapikan(d)
	d["nama"] = nama  # biarkan yang sedang diketik
	_panggung.ganti(d)
	_isi.call_deferred()

func _isi() -> void:
	for n in _kolom.get_children():
		_kolom.remove_child(n)
		if n != _nama.get_parent():
			n.queue_free()
	_kolom.add_child(_nama.get_parent() if _nama.get_parent() else _baris("Nama", _nama))
	_pilihan("Jenis kelamin", "kelamin", _data["kelamin"].map(func(x: Array) -> String: return x[0]))
	_pilihan("Rambut", "rambut", _data["rambut"][d["kelamin"]].map(func(x: Array) -> String: return x[0]))
	_warna("Warna rambut", "warna_rambut")
	_warna("Warna kulit", "kulit")
	_pilihan("Baju", "baju", _data["baju"].map(func(x: Array) -> String: return x[0]))
	if d["baju"] == 0:
		_warna("Warna kaus", "warna_baju")
		_warna("Warna celana", "warna_celana")
	for t: Array in [["Rompi", "rompi"], ["Helm proyek", "helm"], ["Kacamata", "kacamata"]]:
		_pilihan(t[0], t[1], ["Tidak", "Pakai"])

func _baris(teks: String, isi: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := Gaya.tulisan(teks, 20, Color("cfc3ae"))
	l.custom_minimum_size.x = 170
	h.add_child(l)
	isi.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(isi)
	return h

func _pilihan(teks: String, kunci: String, nama: Array) -> void:
	var h := HBoxContainer.new()
	var tengah := Gaya.tulisan(nama[d[kunci]], 21, Gaya.KREM, true)
	tengah.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tengah.size_flags_horizontal = SIZE_EXPAND_FILL
	for geser: int in [-1, 1]:
		var b := Gaya.tombol("<" if geser < 0 else ">", false, true)
		b.custom_minimum_size = Vector2(60, 46)
		b.pressed.connect(func() -> void:
			d[kunci] = posmod(d[kunci] + geser, nama.size())
			if kunci == "kelamin" and d[kunci] == 1:
				d["rambut"] = 0  # Kuncir pada daftar rambut perempuan.
			_berubah())
		h.add_child(b)
		if geser < 0:
			h.add_child(tengah)
	_kolom.add_child(_baris(teks, h))

func _warna(teks: String, kunci: String) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for i in _data[kunci].size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(46, 46)
		b.tooltip_text = "%s %d" % [teks, i + 1]
		for g: String in ["normal", "hover", "pressed", "focus"]:
			var s := Gaya.kotak(Color(str(_data[kunci][i])), 23, 0)
			s.set_border_width_all(4 if i == d[kunci] else (2 if g != "normal" else 1))
			s.border_color = Gaya.ORANYE if i == d[kunci] else Gaya.KREM
			b.add_theme_stylebox_override(g, s)
		b.pressed.connect(func() -> void:
			d[kunci] = i
			_berubah())
		h.add_child(b)
	_kolom.add_child(_baris(teks, h))
