class_name Hud
extends CanvasLayer
## Layar utama: jam, kas, kepuasan, satu target. Juga dialog, pilihan, laporan, dan jeda.

signal bicara
signal keluar
signal minta_cp
signal minta_hp(menu: String)
signal _lanjut
signal _dipilih(kunci: String)

const PanelKalender := preload("res://scripts/ui/panel_kalender.gd")
var _potret: PanggungTokoh
var _jam := Gaya.tulisan("", 20, Gaya.KREM, true)
var _hari := Gaya.tulisan("", 14, Gaya.KREM)
var _kalender := Button.new()
var _hari_lama := 0
var _kalender_terbuka := false
var _kas := Gaya.tulisan("", 15, Gaya.KREM, true)
var _orang := Gaya.tulisan("", 15, Gaya.KREM, true)
var _energi := ProgressBar.new()
var _puas := Gaya.tulisan("", 15, Gaya.KREM, true)
var _target := Gaya.tulisan("", 13, Gaya.HITAM, true)
var _petunjuk := Gaya.tulisan("", 19)
var _petunjuk_kotak := PanelContainer.new()
var _toast := PanelContainer.new()
var _toast_teks := Gaya.tulisan("", 14)
var _toast_tween: Tween
var _antrean_judul := Gaya.tulisan("", 14, Gaya.KREM)
var _antrean_isi := GridContainer.new()
var _antrean_tombol := Gaya.tombol("", false)
static var _antrean_kecil := true
var _panah := Control.new()
var _panah_titik := Vector2.INF
var _panah_tepi := false
var _sentuh := Sentuh.new()
var _akar := Control.new()

var _dialog := PanelContainer.new()
var _wajah := TextureRect.new()
var _nama := Gaya.tulisan("", 18, Gaya.ORANYE, true)
var _isi := Gaya.tulisan("", 18)
var _lapis := ColorRect.new()

var _dialog_aktif := false
var _hp := Button.new()
var _level := Gaya.tulisan("", 15, Color("ffc21c"), true)
var _xp := ProgressBar.new()
var _persen := Gaya.tulisan("", 12)
var _rating := Gaya.tulisan("", 15, Gaya.KREM, true)
var _berita := ColorRect.new()  ## tulisan berjalan di tepi atas layar
var _berita_teks := Gaya.tulisan("", 13, Gaya.HITAM, true)
var _bingkai := Panel.new()
## Mode foto: bingkai persegi tampil, tombol F menjepret.
var memotret := false:
	set(v):
		memotret = v
		_bingkai.visible = v
		_kalender.disabled = v
var _jendela: Control
var _interaksi_baru := false
var _waktu := 0.0

func _ready() -> void:
	_akar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_akar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_akar)
	_panah.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panah.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panah.draw.connect(_gambar_panah)
	_akar.add_child(_panah)
	_akar.add_child(_sentuh)
	_buat_berita()
	_buat_atas()
	_buat_bawah()
	_buat_dialog()

func _batang(b: ProgressBar, ukuran: Vector2, warna: Color) -> void:
	b.show_percentage = false
	b.custom_minimum_size = ukuran
	b.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("background", Gaya.kotak(Color("4a443f"), 5, 0))
	b.add_theme_stylebox_override("fill", Gaya.kotak(warna, 5, 0))

func _sebaris(isi: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	for n: Control in isi:
		h.add_child(n)
	return h

func _buat_berita() -> void:
	_berita.color = Color("ffc21c")
	_berita.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_berita.offset_bottom = 21
	_berita.clip_contents = true
	_berita.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_berita.visible = false
	_berita.add_child(_berita_teks)
	add_child(_berita)

## Tampil selama masih ada kejadian; panel lain turun supaya tidak tertutup.
func atur_berita(daftar: Array[String]) -> void:
	var teks := "        •        ".join(daftar)
	if teks == _berita_teks.text:
		return
	if _berita_teks.text == "":
		_berita_teks.position.x = _berita.size.x
	_berita_teks.text = teks
	_berita_teks.reset_size()
	_berita.visible = teks != ""
	_akar.offset_top = 21.0 if _berita.visible else 0.0

func _buat_atas() -> void:
	_batang(_energi, Vector2(70, 8), Color.WHITE)
	_batang(_xp, Vector2(62, 8), Color("ffc21c"))
	var kiri := PanelContainer.new()
	kiri.position = Vector2(14, 12)
	kiri.add_theme_stylebox_override("panel", Gaya.kotak(Color(Gaya.HITAM, 0.9), 8, 7))
	kiri.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var baris := HBoxContainer.new()
	baris.add_theme_constant_override("separation", 14)
	_kalender.flat = true
	_kalender.custom_minimum_size = Vector2(44, 44)
	_kalender.focus_mode = Control.FOCUS_NONE
	_kalender.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_kalender.pressed.connect(kalender)
	_kalender.draw.connect(_gambar_kalender)
	baris.add_child(_kalender)
	var bintang := TextureRect.new()
	bintang.texture = load("res://aset/gambar/bintang.png")
	bintang.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bintang.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bintang.custom_minimum_size = Vector2(15, 15)
	bintang.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for isi: Array in [[_jam, _hari], [_level, _sebaris([_xp, _persen])], [Gaya.tulisan("Kas", 14, Color("e2d8c8")), _kas], [Gaya.tulisan("Penumpang", 14, Color("e2d8c8")), _orang], [Gaya.tulisan("Rating sosial", 14, Color("e2d8c8")), _sebaris([bintang, _rating])], [Gaya.tulisan("Kepuasan", 14, Color("e2d8c8")), _puas], [Gaya.tulisan("Energi", 14, Color("e2d8c8")), _energi]]:
		var k := VBoxContainer.new()
		k.add_theme_constant_override("separation", -2)
		k.alignment = BoxContainer.ALIGNMENT_CENTER
		for l: Control in isi:
			k.add_child(l)
		baris.add_child(k)
	kiri.add_child(baris)
	_akar.add_child(kiri)
	_buat_antrean()

	var target := PanelContainer.new()
	target.add_theme_stylebox_override("panel", Gaya.kotak(Color("ffc21c"), 5, 7))
	target.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	target.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	target.offset_right = -70
	target.offset_top = 14
	target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target.add_child(_target)
	_akar.add_child(target)

	var j := Gaya.tombol("II", false)
	j.custom_minimum_size = Vector2(44, 44)
	j.focus_mode = Control.FOCUS_NONE
	j.tooltip_text = "Jeda"
	j.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	j.offset_left = -58
	j.offset_right = -14
	j.offset_top = 12
	j.offset_bottom = 56
	j.pressed.connect(jeda)
	_akar.add_child(j)
	# HP di kanan: bentuknya mengikuti HP yang dipunyai, titik merah = ada chat atau komentar baru.
	_hp.flat = true
	_hp.focus_mode = Control.FOCUS_NONE
	_hp.tooltip_text = "Buka HP (H)"
	_hp.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_hp.offset_left = -78
	_hp.offset_right = -16
	_hp.offset_top = -56
	_hp.offset_bottom = 56
	_hp.draw.connect(func() -> void:
		PanelHp.kecil(_hp, Rect2(Vector2.ZERO, _hp.size), _k.level_hp() if _k else 1)
		if _k and _k.igram.belum_dibaca + _k.belum_dibaca() > 0:
			_hp.draw_circle(Vector2(_hp.size.x - 3, 5), 9, Gaya.MERAH)
			_hp.draw_string(Gaya.TEBAL, Vector2(_hp.size.x - 12, 9), str(mini(_k.igram.belum_dibaca + _k.belum_dibaca(), 99)), HORIZONTAL_ALIGNMENT_CENTER, 18, 12))
	for n: String in ["hover", "pressed", "focus"]:
		_hp.add_theme_stylebox_override(n, StyleBoxEmpty.new())
	_hp.mouse_entered.connect(func() -> void: _hp.modulate = Color(1.15, 1.15, 1.15))
	_hp.mouse_exited.connect(func() -> void: _hp.modulate = Color.WHITE)
	_hp.pressed.connect(func() -> void: minta_hp.emit(""))
	_akar.add_child(_hp)
	var garis := Gaya.kotak(Color.TRANSPARENT, 4, 0)
	garis.set_border_width_all(2)
	garis.border_color = Color(1, 1, 1, 0.8)
	_bingkai.add_theme_stylebox_override("panel", garis)
	_bingkai.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bingkai.visible = false
	_akar.add_child(_bingkai)

func _buat_bawah() -> void:
	for k: PanelContainer in [_petunjuk_kotak, _toast]:
		k.add_theme_stylebox_override("panel", Gaya.kotak(Color(Gaya.HITAM, 0.92), 8, 12))
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		k.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_akar.add_child(k)
	_petunjuk_kotak.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_petunjuk_kotak.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_petunjuk_kotak.offset_bottom = -34
	_petunjuk_kotak.add_child(_petunjuk)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.add_theme_stylebox_override("panel", Gaya.kotak(Color(Gaya.HITAM, 0.85), 6, 7))
	_toast.offset_top = 70  # tepat di bawah bar atas
	_toast.add_child(_toast_teks)
	_toast.modulate.a = 0

func _buat_dialog() -> void:
	_lapis.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lapis.color = Color(0, 0, 0, 0.25)
	_lapis.visible = false
	add_child(_lapis)
	_dialog.add_theme_stylebox_override("panel", Gaya.panel(10))
	_dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_dialog.custom_minimum_size = Vector2(560, 0)
	_dialog.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_dialog.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_dialog.offset_bottom = -28
	_dialog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog.visible = false
	var baris := HBoxContainer.new()
	baris.add_theme_constant_override("separation", 14)
	var bingkai := PanelContainer.new()
	bingkai.add_theme_stylebox_override("panel", Gaya.kotak(Color("c9a26b"), 10, 0))
	bingkai.clip_contents = true
	_wajah.custom_minimum_size = Vector2(76, 76)
	_wajah.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_wajah.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bingkai.add_child(_wajah)
	baris.add_child(bingkai)
	var kolom := VBoxContainer.new()
	kolom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_isi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_isi.size_flags_vertical = Control.SIZE_EXPAND_FILL
	kolom.add_theme_constant_override("separation", 2)
	var atas := HBoxContainer.new()
	_nama.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	atas.add_child(_nama)
	atas.add_child(Gaya.tulisan("Lanjut: F atau ketuk layar", 13, Color("a89c88")))
	kolom.add_child(atas)
	kolom.add_child(_isi)
	baris.add_child(kolom)
	_dialog.add_child(baris)
	add_child(_dialog)

# ---------- Masukan ----------

func sibuk() -> bool:
	return _dialog_aktif or _jendela != null

func arah_jalan() -> Vector2:
	var v := Vector2.ZERO
	for t: Array in [[KEY_A, KEY_LEFT, Vector2.LEFT], [KEY_D, KEY_RIGHT, Vector2.RIGHT], [KEY_W, KEY_UP, Vector2.UP], [KEY_S, KEY_DOWN, Vector2.DOWN]]:
		if Input.is_physical_key_pressed(t[0]) or Input.is_physical_key_pressed(t[1]):
			v += t[2]
	# Tombol: jalan, Shift lari. Joystik: makin jauh digeser makin cepat.
	return v.normalized() * (1.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 0.55) if v != Vector2.ZERO else _sentuh.arah

func interaksi_ditekan() -> bool:
	var ya := _interaksi_baru or _sentuh.interaksi_baru
	_interaksi_baru = false
	_sentuh.interaksi_baru = false
	return ya

## Geseran untuk memutar kamera sejak terakhir ditanya, ditambah tombol Q dan E.
func ambil_geser() -> Vector2:
	var g := _sentuh.geser
	_sentuh.geser = Vector2.ZERO
	g.x += (float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))) * 420 * get_process_delta_time()
	return g

func atur_tombol(interaksi: bool) -> void:
	_sentuh.atur(interaksi)
	if not interaksi:
		interaksi_ditekan()

func _input(e: InputEvent) -> void:
	if _dialog_aktif:
		var tekan: bool = (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_F, KEY_SPACE, KEY_ENTER])
		if tekan:
			get_viewport().set_input_as_handled()
			if _isi.visible_ratio < 1.0:
				_isi.visible_ratio = 1.0
			else:
				_lanjut.emit()
		return

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_K:
		if _kalender_terbuka:
			_tutup()
		else:
			kalender()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE:
		if memotret:
			memotret = false
		elif _kalender_terbuka:
			_tutup()
		elif _jendela == null:
			jeda()
		return
	if sibuk():
		return
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		_sentuh.sentuhan(e)
	elif e is InputEventMouseMotion and e.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT) and e.device != InputEvent.DEVICE_ID_EMULATION:
		_sentuh.geser += e.relative
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F10 and DataGame.cp_aktif():
		minta_cp.emit()
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_M:
		minta_hp.emit("bangunan")
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_H:
		minta_hp.emit("")
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F:
		_interaksi_baru = true

func _mulai_sibuk() -> void:
	memotret = false
	_sentuh.lepas()
	_interaksi_baru = false
	_akar.modulate.a = 0.0 if _dialog_aktif else 0.35

# ---------- Tampilan ----------

func _process(delta: float) -> void:
	if _k:  # tetap jalan saat jendela belanja terbuka
		_kas.text = DataGame.rupiah(_k.kas)
	_waktu += delta
	if _berita.visible:
		_berita_teks.position.x -= delta * 75
		if _berita_teks.position.x < -_berita_teks.size.x:
			_berita_teks.position.x = _berita.size.x
	if _dialog_aktif and _isi.visible_ratio < 1.0:
		_isi.visible_ratio += delta * 48.0 / maxi(_isi.text.length(), 1)
	_panah.queue_redraw()

var _k: Keadaan

func perbarui(k: Keadaan, petunjuk: String, titik: Vector3, kamera: Camera3D) -> void:
	_akar.modulate.a = 1.0
	_k = k
	_jam.text = k.jam_teks()
	if _hari_lama != k.hari:
		_hari_lama = k.hari
		var t := Kalender.tanggal(k.hari)
		var libur := Kalender.libur(t)
		_hari.text = "%s, %d %s" % [Kalender.HARI[t.weekday], t.day, Kalender.BULAN[t.month - 1].left(3)]
		if libur != "":
			_hari.text += "  •  Ramai" if Kalender.faktor(t) > 1.0 else "  •  Sepi"
		_hari.modulate = Color("ffc21c") if libur != "" else Color.WHITE
		_kalender.tooltip_text = "Kalender (K)  •  Hari %d%s" % [k.hari, "  •  " + libur if libur != "" else ""]
		_kalender.queue_redraw()
	_orang.text = str(int(k.penumpang_hari))
	_level.text = "Level %d" % k.level
	_xp.value = k.xp
	_persen.text = "%d%%" % int(k.xp)
	_rating.text = String.num(k.rating(), 1)
	var tanda := [k.level_hp(), k.igram.belum_dibaca + k.belum_dibaca()]
	if _hp.get_meta("tanda", []) != tanda:
		_hp.set_meta("tanda", tanda)
		_hp.queue_redraw()
	var b := kotak_foto(_akar.size)
	_bingkai.position = b.position
	_bingkai.size = b.size
	_puas.text = "%d%%" % roundi(k.kepuasan)
	_energi.value = k.energi
	(_energi.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Gaya.HIJAU if k.energi > 50 else (Color("ffc93c") if k.energi > DataGame.nilai("makanan", "energi/peringatan") else Gaya.MERAH)
	var teks := ""
	if petunjuk != "":
		teks = petunjuk if _sentuh.visible else "[F]  " + petunjuk
	_petunjuk.text = teks
	_petunjuk_kotak.visible = teks != ""
	_petunjuk_kotak.reset_size()
	_panah_titik = Vector2.INF
	if titik.is_finite():
		var layar := _akar.size
		var p := kamera.unproject_position(titik)
		if kamera.is_position_behind(titik):
			p = layar / 2 + (layar / 2 - p).normalized() * 9999
		var aman := Rect2(Vector2(60, 130), layar - Vector2(120, 230))
		_panah_tepi = not aman.has_point(p)
		_panah_titik = p.clamp(aman.position, aman.end)
		_panah.set_meta("arah", (p - _panah_titik).angle() if _panah_tepi else PI / 2)

## Panel kiri: penumpang yang menunggu di tiap halte, wajah senang, biasa, dan marah, lalu totalnya. Bisa dikecilkan.
func _buat_antrean() -> void:
	var p := PanelContainer.new()
	p.position = Vector2(14, 76)
	p.add_theme_stylebox_override("panel", Gaya.kotak(Color(Gaya.HITAM, 0.9), 8, 7))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kolom := VBoxContainer.new()
	kolom.add_theme_constant_override("separation", 3)
	var judul := _sebaris([_antrean_judul, _antrean_tombol])
	_antrean_judul.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_antrean_tombol.focus_mode = Control.FOCUS_NONE
	_antrean_tombol.custom_minimum_size = Vector2(44, 44)
	_antrean_tombol.pressed.connect(_kecilkan_antrean)
	_antrean_isi.columns = 8
	_antrean_isi.add_theme_constant_override("h_separation", 5)
	_antrean_isi.add_theme_constant_override("v_separation", 1)
	kolom.add_child(judul)
	kolom.add_child(_antrean_isi)
	p.add_child(kolom)
	_akar.add_child(p)
	_antrean_isi.resized.connect(p.reset_size)
	_antrean_kecil = not _antrean_kecil
	_kecilkan_antrean()

func _kecilkan_antrean() -> void:
	_antrean_kecil = not _antrean_kecil
	_antrean_isi.visible = not _antrean_kecil
	_antrean_tombol.text = "+" if _antrean_kecil else "–"
	_antrean_tombol.tooltip_text = "Tampilkan per halte" if _antrean_kecil else "Kecilkan"
	(_antrean_isi.get_parent().get_parent() as Control).reset_size.call_deferred()

## `baris` = [nama halte, jumlah menunggu, hitungan suasana, sedang di halte ini] tiap halte yang buka.
func atur_antrean(baris: Array) -> void:
	var total := [0, 0, 0, 0]
	var isi := []
	for b: Array in baris:
		var angka := bagi_suasana(int(b[1]), b[2])
		isi.append([b[0], angka, Color("ffc21c") if b[3] else Gaya.KREM])
		for i in 4:
			total[i] += angka[i]
	isi.append(["Total", total, Color.WHITE])
	_antrean_judul.text = "Antrean: %d orang" % total[0] if _antrean_kecil else "Penumpang menunggu"
	while _antrean_isi.get_child_count() < isi.size() * 8:
		_antrean_isi.add_child(Gaya.tulisan("", 14))
		_antrean_isi.add_child(Gaya.tulisan("", 14, Color.WHITE, true))
		for s: String in ["senang", "biasa", "marah"]:
			var g := TextureRect.new()
			g.texture = load("res://aset/gambar/muka_%s.png" % s)
			g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			g.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			g.custom_minimum_size = Vector2(15, 15)
			g.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_antrean_isi.add_child(g)
			_antrean_isi.add_child(Gaya.tulisan("", 14))
	for n in _antrean_isi.get_child_count():
		var c := _antrean_isi.get_child(n)
		c.visible = n < isi.size() * 8
		if c is Label and c.visible:
			var b: Array = isi[n / 8]
			c.text = b[0] if n % 8 == 0 else str(b[1][n % 8 / 2])
			c.modulate = b[2]

## [jumlah, senang, biasa, marah]. Yang tidak kebagian tempat di layar dianggap sama suasananya; ketiganya selalu pas dengan jumlahnya.
static func bagi_suasana(jumlah: int, suasana: Dictionary) -> Array:
	var tampil: int = suasana["senang"] + suasana["biasa"] + suasana["marah"]
	var marah := roundi(float(jumlah) * suasana["marah"] / maxi(tampil, 1))
	var biasa := mini(roundi(float(jumlah) * suasana["biasa"] / maxi(tampil, 1)), jumlah - marah)
	return [jumlah, jumlah - marah - biasa, biasa, marah]

func atur_target(teks: String) -> void:
	_target.text = teks

func _gambar_panah() -> void:
	if not _panah_titik.is_finite() or sibuk():
		return
	var arah: float = _panah.get_meta("arah")
	_panah.draw_set_transform(_panah_titik + Vector2.from_angle(arah) * sin(_waktu * 5.0) * 6.0, arah)
	var b := PackedVector2Array([Vector2(18, 0), Vector2(-10, -17), Vector2(-3, 0), Vector2(-10, 17)])
	_panah.draw_colored_polygon(b, Color("ffc21c"))
	b.append(b[0])
	_panah.draw_polyline(b, Gaya.HITAM, 3, true)

func toast(teks: String) -> void:
	_toast_teks.text = teks
	_toast.reset_size()
	if _toast_tween:
		_toast_tween.kill()
	_toast.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5).set_delay(3.6)

## Wajah tokoh utama dipotret sekali dari model 3D-nya, sesuai dandanan.
func potret_pemain(d: Dictionary) -> void:
	if _potret:
		_potret.queue_free()
	_potret = PanggungTokoh.new(d, true)
	add_child(_potret)

## `lawan` = [nama, gambar wajah] untuk orang yang tidak punya potret tetap, dipakai baris "penumpang".
func dialog(baris: Array, tambahan: Dictionary = {}, lawan: Array = []) -> void:
	_dialog_aktif = true
	_mulai_sibuk()
	_dialog.visible = true
	var tokoh: Dictionary = DataGame.ambil("dialog/bab1")["tokoh"]
	for b: Dictionary in baris:
		if b["siapa"] == "penumpang":
			_nama.text = lawan[0]
			_wajah.texture = lawan[1]
		else:
			_nama.text = DataGame.teks(tokoh[b["siapa"]])
			_wajah.texture = _potret.get_texture() if b["siapa"] == "raka" else load("res://aset/gambar/potret_%s.png" % b["siapa"])
		_isi.text = DataGame.teks(b["teks"], tambahan)
		_isi.visible_ratio = 0.0
		bicara.emit()
		await _lanjut
	_dialog.visible = false
	_dialog_aktif = false

func _buka(judul: String, lebar: float) -> VBoxContainer:
	_lapis.visible = true
	var pusat := CenterContainer.new()
	pusat.set_anchors_preset(Control.PRESET_FULL_RECT)
	var p := PanelContainer.new()
	p.custom_minimum_size.x = lebar
	p.add_theme_stylebox_override("panel", Gaya.panel())
	var kolom := VBoxContainer.new()
	kolom.add_theme_constant_override("separation", 12)
	var j := Gaya.tulisan(judul, 24, Color.WHITE, true)
	j.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kolom.add_child(j)
	p.add_child(kolom)
	pusat.add_child(p)
	add_child(pusat)
	_jendela = pusat
	_mulai_sibuk()
	return kolom

func _tutup() -> void:
	_kalender_terbuka = false
	_lapis.visible = false
	if _jendela:
		_jendela.queue_free()
	_jendela = null

func laporan(judul: String, baris: Array, tombol: String) -> void:
	var kolom := _buka(judul, 340)
	for b: Array in baris:
		var h := HBoxContainer.new()
		var kiri := Gaya.tulisan(b[0], 15, Color("cfc3ae"))
		kiri.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(kiri)
		h.add_child(Gaya.tulisan(b[1], 16, Gaya.KREM, true))
		kolom.add_child(h)
	var t := Gaya.tombol(tombol)
	kolom.add_child(t)
	t.grab_focus()
	await t.pressed
	_tutup()

## Mengembalikan nomor tombol yang dipilih.
func pilih(judul: String, cerita: String, opsi: Array) -> int:
	var kolom := _buka(judul, 440)
	var c := Gaya.tulisan(cerita, 15, Gaya.KREM, true)
	c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	kolom.add_child(c)
	# Pilihan pendek berdampingan dua-dua; sisa ganjil dan yang panjang memakai satu baris penuh.
	var dua := GridContainer.new()
	dua.columns = 2
	dua.add_theme_constant_override("h_separation", 12)
	dua.add_theme_constant_override("v_separation", 12)
	kolom.add_child(dua)
	var pendek := opsi.all(func(o: String) -> bool: return o.length() <= 26)
	for i in opsi.size():
		var b := Gaya.tombol(opsi[i], i == 0)
		b.pressed.connect(func() -> void: _dipilih.emit(str(i)))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		(dua if pendek and i < opsi.size() - opsi.size() % 2 else kolom).add_child(b)
		if i == 0:
			b.grab_focus.call_deferred()
	var hasil: String = await _dipilih
	_tutup()
	return int(hasil)

## HP manager. Mengembalikan "foto", "cp", "keluar", atau "" kalau hanya ditutup.
func hp(k: Keadaan, menu := "") -> String:
	_lapis.visible = true
	var p := PanelHp.new(k, menu)
	p.selesai.connect(func(apa: String) -> void: _dipilih.emit(apa))
	add_child(p)
	_jendela = p
	_mulai_sibuk()
	var hasil: String = await _dipilih
	_tutup()
	return hasil

## Selesai saat ditutup. Barang yang dibeli langsung tercatat di `k`.
func toko(judul: String, barang: Array, k: Keadaan) -> void:
	var kolom := _buka(judul, 340)
	kolom.add_child(PanelToko.new(k, barang))
	var tutup := Gaya.tombol("Udah, cukup")
	tutup.pressed.connect(func() -> void: _dipilih.emit(""))
	kolom.add_child(tutup)
	tutup.grab_focus.call_deferred()
	await _dipilih
	_tutup()

## Persegi di tengah layar yang ikut terfoto.
static func kotak_foto(layar: Vector2) -> Rect2:
	var s := minf(layar.x, layar.y) * 0.8
	return Rect2((layar - Vector2(s, s)) / 2, Vector2(s, s))

## Pratinjau sebelum diunggah. Mengembalikan captionnya, atau "" kalau fotonya dibuang.
func unggah(gambar: Image, buat_caption: Callable) -> String:
	var kolom := _buka("Unggah ke IGRAM", 340)
	var t := TextureRect.new()
	t.texture = ImageTexture.create_from_image(gambar)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(0, 300)
	kolom.add_child(t)
	var c := Gaya.tulisan(buat_caption.call(), 14)
	c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	kolom.add_child(c)
	for a: Array in [["Unggah", true, "ya"], ["Caption lain", false, "lagi"], ["Buang foto", false, "buang"]]:
		var b := Gaya.tombol(a[0], a[1])
		b.pressed.connect(func() -> void:
			if a[2] == "lagi":
				c.text = buat_caption.call()
			else:
				_dipilih.emit(a[2]))
		kolom.add_child(b)
	var hasil: String = await _dipilih
	var teks := c.text
	_tutup()
	return teks if hasil == "ya" else ""

static func gambar_menu(nama: String) -> String:
	return "res://aset/gambar/menu_%s.png" % nama.to_lower().replace(" ", "_")

## Daftar jajanan. Mengembalikan nomor pilihan, atau -1 kalau selesai.
func jajan(judul: String, menu: Array, k: Keadaan) -> int:
	var kolom := _buka(judul, 340)
	kolom.add_theme_constant_override("separation", 5)
	kolom.add_child(Gaya.tulisan("Energi %d/100     Kas %s" % [roundi(k.energi), DataGame.rupiah(k.kas)], 14, Color("cfc3ae")))
	for i in menu.size():
		var m: Array = menu[i]
		var b := Gaya.tombol("%s\n+%d energi   %s" % [m[0], int(m[2]), DataGame.rupiah(int(m[1]))], false)
		b.icon = load(gambar_menu(m[0]))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("icon_max_width", 38)
		b.add_theme_constant_override("h_separation", 12)
		b.disabled = k.kas < int(m[1]) or k.energi >= 100
		b.pressed.connect(func() -> void: _dipilih.emit(str(i)))
		kolom.add_child(b)
	var selesai := Gaya.tombol("Udah, cukup")
	selesai.pressed.connect(func() -> void: _dipilih.emit("-1"))
	kolom.add_child(selesai)
	selesai.grab_focus.call_deferred()
	var hasil: String = await _dipilih
	_tutup()
	return int(hasil)

func _gambar_kalender() -> void:
	if not _k:
		return
	var t := Kalender.tanggal(_k.hari)
	var pos := _kalender.size * 0.5
	_kalender.draw_style_box(Gaya.kotak(Gaya.KREM, 4, 0), Rect2(pos - Vector2(18, 16), Vector2(36, 35)))
	_kalender.draw_style_box(Gaya.kotak(Gaya.ORANYE, 4, 0), Rect2(pos - Vector2(18, 17), Vector2(36, 10)))
	for x in [-9, 9]:
		_kalender.draw_line(pos + Vector2(x, -21), pos + Vector2(x, -13), Gaya.KREM, 3)
	_kalender.draw_string(Gaya.TEBAL, pos + Vector2(-18, 12), str(t.day), HORIZONTAL_ALIGNMENT_CENTER, 36, 20, Gaya.HITAM)

func kalender() -> void:
	if sibuk() or memotret or not _k:
		return
	_kalender_terbuka = true
	var kolom := _buka("Kalender   /   Hari %d" % _k.hari, 780)
	var panel := PanelKalender.new(_k.hari)
	panel.tutup.connect(_tutup)
	kolom.add_child(panel)

func jeda() -> void:
	if _kalender_terbuka:
		_tutup()
		return
	if sibuk():
		return
	var kolom := _buka("Jeda", 415)
	var cara := "WASD atau panah untuk jalan. Tahan Shift untuk lari.\nPutar kamera dengan Q dan E atau seret mouse.\nTekan F saat dekat orang, pintu, atau halte.\nH untuk HP, M untuk bangunan, K untuk kalender."
	if _sentuh.visible:
		cara = "Geser sisi kiri layar untuk jalan, makin jauh untuk lari.\nGeser sisi kanan untuk memutar kamera.\nKetuk AKSI untuk bicara, masuk, atau mengurus halte.\nKetuk HP untuk chat atau ikon kalender untuk lihat libur."
	kolom.add_child(Gaya.tulisan(cara, 16, Gaya.KREM))
	var lanjut := Gaya.tombol("Lanjut main")
	lanjut.pressed.connect(_tutup)
	kolom.add_child(lanjut)
	if DataGame.cp_aktif():
		var cp := Gaya.tombol("Game CP", false)
		cp.pressed.connect(func() -> void:
			_tutup()
			minta_cp.emit())
		kolom.add_child(cp)
	var menu := Gaya.tombol("Simpan dan ke menu", false)
	menu.pressed.connect(func() -> void: keluar.emit())
	kolom.add_child(menu)
	lanjut.grab_focus()

## Halaman admin satu layar penuh. Selesai saat ditutup.
func game_cp(k: Keadaan, uji: Callable) -> void:
	var panel := PanelCp.new(k)
	panel.uji.connect(func(apa: String) -> void:
		_tutup()
		uji.call(apa)
		_dipilih.emit(""))
	panel.selesai.connect(func() -> void: _dipilih.emit(""))
	add_child(panel)
	_jendela = panel
	_mulai_sibuk()
	panel.tutup.grab_focus()
	await _dipilih
	if _jendela:
		_tutup()
