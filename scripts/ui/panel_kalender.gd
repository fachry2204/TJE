extends VBoxContainer
## Tanggal pilihan hanya untuk melihat jadwal. Waktu game tetap pada hari ini.

signal tutup

const EMAS := Color("ffc21c")
const LIBUR := Color("ffad91")
const LEBAR := 54

var _kini: Dictionary
var _judul := Gaya.tulisan("", 25, Gaya.KREM, true)
var _kisi := GridContainer.new()
var _daftar := VBoxContainer.new()
var _tanggal := Gaya.tulisan("", 18, Gaya.KREM, true)
var _acara := Gaya.tulisan("", 17, LIBUR)
var _ramai := Gaya.tulisan("", 16, EMAS, true)
var _awal: int
var _akhir: int

func _init(hari: int) -> void:
	_kini = Kalender.tanggal(hari)
	add_theme_constant_override("separation", 14)
	var isi := HBoxContainer.new()
	isi.add_theme_constant_override("separation", 20)
	add_child(isi)
	var kiri := VBoxContainer.new()
	kiri.add_theme_constant_override("separation", 8)
	isi.add_child(kiri)
	var navigasi := HBoxContainer.new()
	kiri.add_child(navigasi)
	_judul.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_judul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sebelum := Gaya.tombol("<", false)
	var sesudah := Gaya.tombol(">", false)
	for b: Button in [sebelum, sesudah]:
		b.custom_minimum_size = Vector2(48, 44)
		b.add_theme_font_size_override("font_size", 21)
		b.tooltip_text = "Bulan sebelumnya" if b == sebelum else "Bulan berikutnya"
	sebelum.pressed.connect(func() -> void: _bulan(Time.get_date_dict_from_unix_time(_awal - 86400)))
	sesudah.pressed.connect(func() -> void: _bulan(Time.get_date_dict_from_unix_time(_akhir)))
	navigasi.add_child(sebelum)
	navigasi.add_child(_judul)
	navigasi.add_child(sesudah)
	_kisi.columns = 7
	_kisi.add_theme_constant_override("h_separation", 6)
	_kisi.add_theme_constant_override("v_separation", 6)
	_kisi.custom_minimum_size.y = 320  # Enam pekan supaya tombol bawah tetap di tempat saat bulan berganti.
	kiri.add_child(_kisi)
	kiri.add_child(Gaya.tulisan("Pilih tanggal libur untuk melihat perkiraan penumpang.", 15, Color("c1cde1")))

	var kanan := PanelContainer.new()
	kanan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kanan.add_theme_stylebox_override("panel", Gaya.kotak(Color("111925"), 10, 14))
	isi.add_child(kanan)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 8)
	kanan.add_child(info)
	info.add_child(_tanggal)
	_acara.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(_acara)
	info.add_child(_ramai)
	info.add_child(HSeparator.new())
	info.add_child(Gaya.tulisan("Libur nasional bulan ini", 17, Gaya.KREM, true))
	info.add_child(_daftar)
	var bawah := HBoxContainer.new()
	bawah.add_theme_constant_override("separation", 12)
	add_child(bawah)
	var kini := Gaya.tombol("Hari ini", false)
	var selesai := Gaya.tombol("Tutup")
	for b: Button in [kini, selesai]:
		b.custom_minimum_size.y = 46
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bawah.add_child(b)
	kini.pressed.connect(_bulan.bind(_kini))
	selesai.pressed.connect(tutup.emit)
	_bulan(_kini)

func _bulan(t: Dictionary) -> void:
	for wadah: Container in [_kisi, _daftar]:
		for anak in wadah.get_children():
			wadah.remove_child(anak)
			anak.queue_free()
	_judul.text = "%s %d" % [Kalender.BULAN[t.month - 1], t.year]
	_awal = Time.get_unix_time_from_datetime_dict({"year": t.year, "month": t.month, "day": 1})
	var banyak := Kalender.jumlah_hari(t.year, t.month)
	_akhir = _awal + banyak * 86400
	var grup := ButtonGroup.new()
	var pertama := Time.get_date_dict_from_unix_time(_awal)
	var geser: int = (pertama.weekday + 6) % 7
	for i in 7:
		var nama := Gaya.tulisan(Kalender.HARI[(i + 1) % 7].left(3), 15, Color("c1cde1"))
		nama.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nama.custom_minimum_size.x = LEBAR
		_kisi.add_child(nama)
	for i in geser:
		_kisi.add_child(Control.new())
	for i in banyak:
		var tanggal := Time.get_date_dict_from_unix_time(_awal + i * 86400)
		var libur := Kalender.libur(tanggal)
		var hari_ini: bool = tanggal.day == _kini.day and tanggal.month == _kini.month and tanggal.year == _kini.year
		var b := Gaya.tombol(str(i + 1), hari_ini)
		b.custom_minimum_size = Vector2(LEBAR, 44)
		b.add_theme_font_size_override("font_size", 18)
		b.toggle_mode = true
		b.button_group = grup
		var aktif := b.get_theme_stylebox("pressed").duplicate() as StyleBoxFlat
		aktif.border_color = EMAS
		b.add_theme_stylebox_override("pressed", aktif)
		b.tooltip_text = "%s, %d %s" % [Kalender.HARI[tanggal.weekday], i + 1, _judul.text]
		b.pressed.connect(_pilih.bind(tanggal, b))
		_kisi.add_child(b)
		if libur != "":
			b.tooltip_text += "  •  " + libur
			b.draw.connect(func() -> void: b.draw_circle(Vector2(b.size.x - 9, 9), 4, Gaya.HITAM if hari_ini else LIBUR))
			var acara := Gaya.tombol("%d   %s" % [i + 1, libur], false)
			acara.custom_minimum_size = Vector2(0, 44)
			acara.alignment = HORIZONTAL_ALIGNMENT_LEFT
			acara.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			acara.pressed.connect(_pilih.bind(tanggal, b))
			_daftar.add_child(acara)
		if i + 1 == t.day:
			_pilih(tanggal, b)
	if _daftar.get_child_count() == 0:
		_daftar.add_child(Gaya.tulisan("Tidak ada libur bulan ini.", 16, Color("c1cde1")))

func _pilih(t: Dictionary, b: Button) -> void:
	b.button_pressed = true
	b.grab_focus.call_deferred()
	_tanggal.text = "%s, %d %s %d" % [Kalender.HARI[t.weekday], t.day, Kalender.BULAN[t.month - 1], t.year]
	var libur := Kalender.libur(t)
	_acara.text = libur if libur != "" else "Akhir pekan" if t.weekday in [0, 6] else "Hari kerja"
	_acara.add_theme_color_override("font_color", LIBUR if libur != "" else Color("c1cde1"))
	_ramai.text = "Penumpang ramai" if Kalender.faktor(t) > 1.0 else "Penumpang sepi"
	_ramai.visible = libur != ""
