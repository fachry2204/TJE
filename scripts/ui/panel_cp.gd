class_name PanelCp
extends VBoxContainer
## Isi Game CP: angka permainan dari data/cp.json, plus tombol uji untuk keadaan yang sedang dimainkan.

signal uji(apa: String)
var level := SpinBox.new()
var kas := SpinBox.new()

func _init(k: Keadaan) -> void:
	add_theme_constant_override("separation", 12)
	var gulung := ScrollContainer.new()
	gulung.custom_minimum_size = Vector2(600, 330)
	gulung.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var kolom := VBoxContainer.new()
	kolom.size_flags_horizontal = SIZE_EXPAND_FILL
	kolom.add_theme_constant_override("separation", 8)
	gulung.add_child(kolom)
	add_child(gulung)
	kolom.add_child(Gaya.tulisan("Permainan ini", 16, Gaya.ORANYE, true))
	_atur(level, 1, DataGame.ambil("halte")["tingkat"].size(), 1, k.level_halte)
	level.value_changed.connect(func(v: float) -> void: k.level_halte = int(v))
	kolom.add_child(_baris("Level halte", level))
	_atur(kas, -1000000000, 1000000000, 500000, k.kas)
	kas.value_changed.connect(func(v: float) -> void: k.kas = int(v))
	kolom.add_child(_baris("Kas (Rp)", kas))
	var tombol := HFlowContainer.new()
	for t: Array in [["Panggil satu tamu", "satu"], ["Panggil semua tamu", "semua"], ["Maju 1 jam", "jam"], ["Rampungkan halte ini", "rampung"], ["Hujan / reda", "hujan"], ["Panggil preman (07-19)", "preman"]]:
		var b := Gaya.tombol(t[0], false)
		b.pressed.connect(func() -> void: uji.emit(t[1]))
		tombol.add_child(b)
	kolom.add_child(tombol)
	for g: Dictionary in DataGame.ambil("cp")["bagian"]:
		kolom.add_child(Gaya.tulisan(g["judul"], 16, Gaya.ORANYE, true))
		for a: Array in g["isi"]:
			var s := SpinBox.new()
			_atur(s, a[2], a[3], a[4], DataGame.nilai(g["berkas"], a[0]))
			s.value_changed.connect(func(v: float) -> void: DataGame.atur(g["berkas"], a[0], v))
			kolom.add_child(_baris(a[1], s))

func _atur(s: SpinBox, dari: float, sampai: float, langkah: float, nilai: float) -> void:
	s.min_value = dari
	s.max_value = sampai
	s.step = langkah
	s.set_value_no_signal(nilai)
	s.custom_minimum_size = Vector2(170, 30)

func _baris(teks: String, s: SpinBox) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := Gaya.tulisan(teks, 14, Color("cfc3ae"))
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(s)
	return h
