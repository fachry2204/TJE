class_name Hud
extends CanvasLayer
## Layar utama: jam, kas, kepuasan, satu target. Juga dialog, pilihan, laporan, dan jeda.

signal bicara
signal keluar
signal minta_cp
signal _lanjut
signal _dipilih(kunci: String)

var _potret: PanggungTokoh
var _jam := Gaya.tulisan("", 34, Gaya.KREM, true)
var _hari := Gaya.tulisan("", 15, Color("cfc3ae"))
var _kas := Gaya.tulisan("", 20, Gaya.KREM, true)
var _energi := ProgressBar.new()
var _puas := Gaya.tulisan("", 20, Gaya.KREM, true)
var _target := Gaya.tulisan("", 20, Gaya.HITAM, true)
var _petunjuk := Gaya.tulisan("", 19)
var _petunjuk_kotak := PanelContainer.new()
var _toast := PanelContainer.new()
var _toast_teks := Gaya.tulisan("", 19)
var _toast_tween: Tween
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
var _jendela: Control
var _teks_alat := ""
var _tikus := false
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
	_buat_atas()
	_buat_bawah()
	_buat_dialog()

func _buat_atas() -> void:
	_energi.show_percentage = false
	_energi.custom_minimum_size = Vector2(120, 14)
	_energi.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	_energi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_energi.add_theme_stylebox_override("background", Gaya.kotak(Color("4a443f"), 5, 0))
	_energi.add_theme_stylebox_override("fill", Gaya.kotak(Color.WHITE, 5, 0))
	var kiri := PanelContainer.new()
	kiri.position = Vector2(20, 18)
	kiri.add_theme_stylebox_override("panel", Gaya.kotak(Color(Gaya.HITAM, 0.9), 10, 12))
	kiri.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var baris := HBoxContainer.new()
	baris.add_theme_constant_override("separation", 22)
	for isi: Array in [[_jam, _hari], [Gaya.tulisan("Kas", 15, Color("cfc3ae")), _kas], [Gaya.tulisan("Kepuasan", 15, Color("cfc3ae")), _puas], [Gaya.tulisan("Energi", 15, Color("cfc3ae")), _energi]]:
		var k := VBoxContainer.new()
		k.add_theme_constant_override("separation", -2)
		k.alignment = BoxContainer.ALIGNMENT_CENTER
		for l: Control in isi:
			k.add_child(l)
		baris.add_child(k)
	kiri.add_child(baris)
	_akar.add_child(kiri)

	var target := PanelContainer.new()
	target.add_theme_stylebox_override("panel", Gaya.kotak(Color("ffc21c"), 6, 11))
	target.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	target.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	target.offset_right = -88
	target.offset_top = 22
	target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target.add_child(_target)
	_akar.add_child(target)

	var j := Gaya.tombol("II", false)
	j.custom_minimum_size = Vector2(52, 48)
	j.focus_mode = Control.FOCUS_NONE
	j.tooltip_text = "Jeda"
	j.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	j.offset_left = -72
	j.offset_right = -20
	j.offset_top = 21
	j.offset_bottom = 69
	j.pressed.connect(jeda)
	_akar.add_child(j)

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
	_toast.offset_top = 104
	_toast.add_child(_toast_teks)
	_toast.modulate.a = 0

func _buat_dialog() -> void:
	_lapis.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lapis.color = Color(0, 0, 0, 0.25)
	_lapis.visible = false
	add_child(_lapis)
	_dialog.add_theme_stylebox_override("panel", Gaya.kotak(Color(Gaya.HITAM, 0.9), 12, 10))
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

func alat_ditahan() -> bool:
	return _tikus or _sentuh.alat or Input.is_physical_key_pressed(KEY_SPACE)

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

func atur_tombol(interaksi: bool, alat: bool) -> void:
	_sentuh.atur(interaksi, alat)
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
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		_tikus = false

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE:
		if _jendela == null:
			jeda()
		return
	if sibuk():
		return
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		_sentuh.sentuhan(e)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		_tikus = e.pressed
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_RIGHT and e.device != InputEvent.DEVICE_ID_EMULATION:
		_sentuh.geser += e.relative
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F10 and DataGame.ambil("cp")["aktif"]:
		minta_cp.emit()
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F:
		_interaksi_baru = true

func _mulai_sibuk() -> void:
	_sentuh.lepas()
	_tikus = false
	_interaksi_baru = false
	_akar.modulate.a = 0.0 if _dialog_aktif else 0.35

# ---------- Tampilan ----------

func _process(delta: float) -> void:
	_waktu += delta
	if _dialog_aktif and _isi.visible_ratio < 1.0:
		_isi.visible_ratio += delta * 48.0 / maxi(_isi.text.length(), 1)
	_panah.queue_redraw()

func perbarui(k: Keadaan, petunjuk: String, titik: Vector3, kamera: Camera3D) -> void:
	_akar.modulate.a = 1.0
	_jam.text = k.jam_teks()
	_hari.text = "Hari %d" % k.hari
	_kas.text = DataGame.rupiah(k.kas)
	_puas.text = "Belum buka"
	_energi.value = k.energi
	(_energi.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Pekerjaan.HIJAU if k.energi > 50 else (Color("ffc93c") if k.energi > DataGame.nilai("makanan", "energi/peringatan") else Pekerjaan.MERAH)
	var teks := ""
	if petunjuk != "":
		teks = petunjuk if _sentuh.visible else "[F]  " + petunjuk
	elif _teks_alat != "" and _sentuh.ada_alat:
		teks = _teks_alat if _sentuh.visible else "[Klik kiri / Spasi]  " + _teks_alat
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

func atur_target(teks: String, teks_alat: String) -> void:
	_target.text = teks
	_teks_alat = teks_alat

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
	_potret = PanggungTokoh.new(d, true)
	add_child(_potret)

func dialog(baris: Array, tambahan: Dictionary = {}) -> void:
	_dialog_aktif = true
	_mulai_sibuk()
	_dialog.visible = true
	var tokoh: Dictionary = DataGame.ambil("dialog/bab1")["tokoh"]
	for b: Dictionary in baris:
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
	p.add_theme_stylebox_override("panel", Gaya.kotak(Color("262220"), 14, 28))
	var kolom := VBoxContainer.new()
	kolom.add_theme_constant_override("separation", 14)
	var j := Gaya.tulisan(judul, 34, Gaya.KREM, true)
	kolom.add_child(j)
	p.add_child(kolom)
	pusat.add_child(p)
	add_child(pusat)
	_jendela = pusat
	_mulai_sibuk()
	return kolom

func _tutup() -> void:
	_lapis.visible = false
	if _jendela:
		_jendela.queue_free()
	_jendela = null

func laporan(judul: String, baris: Array, tombol: String) -> void:
	var kolom := _buka(judul, 460)
	for b: Array in baris:
		var h := HBoxContainer.new()
		var kiri := Gaya.tulisan(b[0], 22, Color("cfc3ae"))
		kiri.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(kiri)
		h.add_child(Gaya.tulisan(b[1], 24, Pekerjaan.MERAH if b[1] == "Bongkar" else Gaya.KREM, true))
		kolom.add_child(h)
	var t := Gaya.tombol(tombol)
	kolom.add_child(t)
	t.grab_focus()
	await t.pressed
	_tutup()

## Mengembalikan kunci pilihan, atau "" kalau batal.
func pilih(judul: String, opsi: Dictionary) -> String:
	var kolom := _buka(judul, 560)
	var baris := HBoxContainer.new()
	baris.add_theme_constant_override("separation", 14)
	for kunci: String in opsi:
		var b := Gaya.tombol(opsi[kunci], false)
		b.icon = load("res://aset/gambar/rambu_%s.png" % kunci)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_font_size_override("font_size", 17)
		b.custom_minimum_size = Vector2(212, 190)
		b.pressed.connect(func() -> void: _dipilih.emit(kunci))
		baris.add_child(b)
	kolom.add_child(baris)
	var batal := Gaya.tombol("Nanti dulu", false)
	batal.pressed.connect(func() -> void: _dipilih.emit(""))
	kolom.add_child(batal)
	(baris.get_child(0) as Button).grab_focus.call_deferred()
	var hasil: String = await _dipilih
	_tutup()
	return hasil

## Daftar jajanan. Mengembalikan nomor pilihan, atau -1 kalau selesai.
func jajan(judul: String, menu: Array, k: Keadaan) -> int:
	var kolom := _buka(judul, 560)
	kolom.add_theme_constant_override("separation", 8)
	kolom.add_child(Gaya.tulisan("Energi %d/100     Kas %s" % [roundi(k.energi), DataGame.rupiah(k.kas)], 20, Color("cfc3ae")))
	for i in menu.size():
		var m: Array = menu[i]
		var b := Gaya.tombol("%s   +%d energi   %s" % [m[0], int(m[2]), DataGame.rupiah(int(m[1]))], false)
		b.custom_minimum_size.y = 46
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

func jeda() -> void:
	if sibuk():
		return
	var kolom := _buka("Jeda", 420)
	kolom.add_child(Gaya.tulisan("Jalan: WASD atau panah. Tahan Shift: lari\nBicara / ambil barang: F\nPakai alat: klik kiri atau spasi\nPutar kamera: Q dan E, tahan klik kanan, atau geser sisi kanan layar", 18, Color("cfc3ae")))
	var lanjut := Gaya.tombol("Lanjut main")
	lanjut.pressed.connect(_tutup)
	kolom.add_child(lanjut)
	if DataGame.ambil("cp")["aktif"]:
		var cp := Gaya.tombol("Game CP", false)
		cp.pressed.connect(func() -> void:
			_tutup()
			minta_cp.emit())
		kolom.add_child(cp)
	var menu := Gaya.tombol("Simpan dan ke menu", false)
	menu.pressed.connect(func() -> void: keluar.emit())
	kolom.add_child(menu)
	lanjut.grab_focus()

## Panel admin. Selesai saat ditutup.
func game_cp(k: Keadaan, uji: Callable) -> void:
	var kolom := _buka("Game CP", 800)
	var panel := PanelCp.new(k)
	panel.uji.connect(func(apa: String) -> void:
		_tutup()
		uji.call(apa)
		_dipilih.emit(""))
	kolom.add_child(panel)
	var baris := HBoxContainer.new()
	baris.add_theme_constant_override("separation", 12)
	var tutup := Gaya.tombol("Selesai")
	tutup.pressed.connect(func() -> void: _dipilih.emit(""))
	baris.add_child(tutup)
	var asal := Gaya.tombol("Kembalikan ke bawaan", false)
	asal.pressed.connect(func() -> void:
		DataGame.kembalikan()
		_dipilih.emit("ulang"))
	baris.add_child(asal)
	kolom.add_child(baris)
	tutup.grab_focus()
	var hasil: String = await _dipilih
	if _jendela:
		_tutup()
	if hasil == "ulang":
		await game_cp(k, uji)
