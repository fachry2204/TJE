class_name PanelCp
extends PanelContainer
## Halaman Game CP satu layar penuh: angka permainan dan daftar harga dari data/cp.json.
## Kalau dibuka saat bermain (`k` terisi), ada juga tombol uji untuk keadaan yang sedang dimainkan.

signal uji(apa: String)
signal selesai
const REDUP := Color("cfc3ae")
var tutup := Gaya.tombol("Kembali")
var level := SpinBox.new()
var kas := SpinBox.new()
var _k: Keadaan
var _menu := VBoxContainer.new()
var _gulung := ScrollContainer.new()
var _kelompok := ButtonGroup.new()
var _kini := 0
var _halaman: Array = []  ## tiap isi: [judul, pengisi]

func _init(k: Keadaan) -> void:
	_k = k
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", Gaya.kotak(Color("1b1816"), 0, 24))
	var kolom := VBoxContainer.new()
	kolom.add_theme_constant_override("separation", 14)
	add_child(kolom)
	var atas := HBoxContainer.new()
	atas.add_theme_constant_override("separation", 10)
	var judul := Gaya.tulisan("Game CP", 24, Gaya.KREM, true)
	atas.add_child(judul)
	var ket := Gaya.tulisan("Perubahan langsung tersimpan.", 13, REDUP)
	ket.size_flags_horizontal = SIZE_EXPAND_FILL
	ket.size_flags_vertical = SIZE_SHRINK_CENTER
	atas.add_child(ket)
	var asal := Gaya.tombol("Kembalikan ke bawaan", false)
	asal.pressed.connect(func() -> void:
		DataGame.kembalikan()
		_buka(_kini))
	atas.add_child(asal)
	tutup.pressed.connect(selesai.emit)
	atas.add_child(tutup)
	kolom.add_child(atas)
	var badan := HBoxContainer.new()
	badan.add_theme_constant_override("separation", 22)
	badan.size_flags_vertical = SIZE_EXPAND_FILL
	kolom.add_child(badan)
	var gulung_menu := ScrollContainer.new()  # tanpa ini daftar yang panjang mendorong halaman keluar layar
	gulung_menu.custom_minimum_size.x = 204
	gulung_menu.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	gulung_menu.follow_focus = true
	badan.add_child(gulung_menu)
	_menu.custom_minimum_size.x = 190
	_menu.add_theme_constant_override("separation", 4)
	gulung_menu.add_child(_menu)
	_gulung.custom_minimum_size.x = 800  # nama dan kotaknya tetap berdekatan di layar lebar
	_gulung.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	badan.add_child(_gulung)
	if k:
		_halaman.append(["Permainan ini", _permainan])
	for t: Dictionary in DataGame.ambil("cp")["tabel"]:
		_halaman.append([t["judul"], _tabel.bind(t)])
	for g: Dictionary in DataGame.ambil("cp")["bagian"]:
		_halaman.append([g["judul"], _angka.bind(g)])
	for i in _halaman.size():
		var b := Gaya.tombol(_halaman[i][0], false)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 28
		b.add_theme_font_size_override("font_size", 13)
		b.mouse_filter = MOUSE_FILTER_PASS  # geser dengan jari tetap menggulung
		b.toggle_mode = true
		b.button_group = _kelompok
		b.pressed.connect(_buka.bind(i))
		_menu.add_child(b)
	_buka(0)

func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		selesai.emit()

func _buka(i: int) -> void:
	_kini = i
	for j in _menu.get_child_count():
		var b: Button = _menu.get_child(j)
		b.set_pressed_no_signal(j == i)
		b.modulate = Color.WHITE if j == i else Color(1, 1, 1, 0.55)
	for n in _gulung.get_children():
		if n is VBoxContainer:
			_gulung.remove_child(n)
			n.queue_free()
	var isi := VBoxContainer.new()
	isi.size_flags_horizontal = SIZE_EXPAND_FILL
	isi.add_theme_constant_override("separation", 7)
	isi.add_child(Gaya.tulisan(_halaman[i][0], 18, Gaya.ORANYE, true))
	_gulung.add_child(isi)
	(_halaman[i][1] as Callable).call(isi)
	_gulung.scroll_vertical = 0

func _permainan(isi: VBoxContainer) -> void:
	level = SpinBox.new()
	kas = SpinBox.new()
	_atur(level, 1, 999, 1, _k.level)
	level.value_changed.connect(func(v: float) -> void: _k.level = int(v))
	isi.add_child(_baris("Level manager", [level]))
	for id: String in Keadaan.URUTAN:
		var s := SpinBox.new()
		_k.di(id)
		_atur(s, int(id == "utara"), _k.jenis()["tingkat"].size(), 1, _k.level_halte)
		s.value_changed.connect(func(v: float) -> void: _k.tempat[id]["level"] = int(v))
		isi.add_child(_baris("Tahap %s (0 = belum buka)" % _k.nama_tempat(), [s]))
	_atur(kas, -1000000000, 1000000000, 500000, _k.kas)
	kas.value_changed.connect(func(v: float) -> void: _k.kas = int(v))
	isi.add_child(_baris("Kas (Rp)", [kas]))
	var tombol := HFlowContainer.new()
	for t: Array in [["Panggil satu tamu", "satu"], ["Panggil semua tamu", "semua"], ["Maju 1 jam", "jam"], ["Rampungkan semua halte", "rampung"], ["Semua fasilitas jadi Lv 10", "mutu"], ["Bikin kerusakan", "rusak"], ["Hujan / reda", "hujan"], ["Panggil preman (07-19)", "preman"]]:
		var b := Gaya.tombol(t[0], false)
		b.pressed.connect(func() -> void: uji.emit(t[1]))
		tombol.add_child(b)
	isi.add_child(tombol)

func _angka(isi: VBoxContainer, g: Dictionary) -> void:
	for a: Array in g["isi"]:
		var s := SpinBox.new()
		_atur(s, a[2], a[3], a[4], DataGame.nilai(g["berkas"], a[0]))
		s.value_changed.connect(func(v: float) -> void: DataGame.atur(g["berkas"], a[0], v))
		isi.add_child(_baris(a[1], [s]))

## Satu baris tiap barang di halte.json, satu kotak tiap kolom. Harga ditulis dalam juta rupiah.
func _tabel(isi: VBoxContainer, t: Dictionary) -> void:
	var kepala: Array = t["kolom"].map(func(c: Array) -> Label:
		var l := Gaya.tulisan(c[1], 13, Color("ffc21c"), true)
		l.custom_minimum_size.x = 118
		return l)
	isi.add_child(_baris("", kepala))
	var daftar: Array = DataGame._telusur(DataGame.ambil("halte"), str(t["daftar"]).split("/"))
	for i in daftar.size():
		if not daftar[i].has("biaya"):  # konter awal sudah ada sejak mulai
			continue
		var kotak := []
		for c: Array in t["kolom"]:
			var jalan := "%s/%s/%s" % [t["daftar"], daftar[i].get("id", str(i)), c[0]]
			var satuan := float(c[2])
			var s := SpinBox.new()
			_atur(s, 0 if satuan > 1 else 1, 1000 if satuan > 1 else 200, 0.1 if satuan > 1 else 1.0, DataGame.nilai("halte", jalan) / satuan)
			s.custom_minimum_size.x = 118
			s.value_changed.connect(func(v: float) -> void: DataGame.atur("halte", jalan, roundf(v * satuan)))
			kotak.append(s)
		isi.add_child(_baris(DataGame.teks(daftar[i]["nama"]), kotak))

func _atur(s: SpinBox, dari: float, sampai: float, langkah: float, nilai: float) -> void:
	s.min_value = dari
	s.max_value = sampai
	s.step = langkah
	s.set_value_no_signal(nilai)
	s.custom_minimum_size = Vector2(170, 30)

func _baris(teks: String, kotak: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var l := Gaya.tulisan(teks, 14, REDUP)
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(l)
	for s: Control in kotak:
		h.add_child(s)
	return h
