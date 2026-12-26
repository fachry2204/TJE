class_name PanelHp
extends Control
## HP manager: semua urusan halte ada di sini. Bentuknya mengikuti HP yang dipunyai.
## Mengubah Keadaan langsung; Dunia menyamakan tampilannya setelah ditutup.

signal selesai(apa: String)  ## "" = ditutup, "foto", "cp", atau "keluar"

const MENU := [["chat", "Chat"], ["keuangan", "Keuangan"], ["bangunan", "Bangunan Halte"], ["fasilitas", "Fasilitas Halte"], ["armada", "Armada"], ["pekerja", "Pekerja"], ["statistik", "Statistik"], ["igram", "IGRAM"], ["setting", "Setting"]]
const KONTAK := {"ratna": "Bu Ratna, Kantor Pusat", "dirman": "Pak Dirman, Tukang"}
const PER_HALTE := ["bangunan", "fasilitas", "pekerja"]
const REDUP := Color("b9b2a6")
const KUNING := Color("ffc21c")
const UKURAN := Vector2(404, 690)
## Tiap level HP: warna badan, sudut, tepi samping, tepi atas, tepi bawah.
const BADAN := [["6d7178", 34, 20, 44, 60], ["3f6fa8", 34, 15, 30, 34], ["2c2f36", 40, 10, 14, 14], ["b8924a", 44, 7, 9, 9]]

static var _ikon := {}  ## gambar menu; harus disimpan, kalau dilepas ikon di HP kecil jadi putih

var _k: Keadaan
var _menu := ""
var _kontak := ""  ## orang yang chat-nya terbuka; kosong = daftar kontak
var _tempat: String  ## halte yang sedang diatur
var _layar := PanelContainer.new()
var _latar := TextureRect.new()  ## wallpaper, hanya di layar depan
var _isi: VBoxContainer
var _gulung: ScrollContainer

func _init(k: Keadaan, menu := "") -> void:
	_k = k
	_tempat = k.aktif
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var badan := Control.new()
	badan.custom_minimum_size = UKURAN
	badan.set_anchors_and_offsets_preset(PRESET_CENTER)
	badan.offset_left = -UKURAN.x / 2
	badan.offset_right = UKURAN.x / 2
	badan.offset_top = -UKURAN.y / 2
	badan.offset_bottom = UKURAN.y / 2
	badan.draw.connect(func() -> void: _badan(badan, Rect2(Vector2.ZERO, UKURAN), k.level_hp()))
	add_child(badan)
	var l := _kotak_layar(Rect2(Vector2.ZERO, UKURAN), k.level_hp())
	_layar.position = l.position
	_layar.size = l.size
	_layar.clip_contents = true
	_layar.add_theme_stylebox_override("panel", Gaya.kotak(Color.TRANSPARENT, 0, 12))
	_latar.texture = load("res://aset/gambar/muat.jpg" if DataGame.ambil("merek")["aktif"] == "asli" else "res://aset/gambar/menu_aman.jpg")
	_latar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_latar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_latar.modulate = Color(0.62, 0.62, 0.66)
	_latar.position = l.position + Vector2(0, 30)
	_latar.size = l.size - Vector2(0, 76)
	badan.add_child(_latar)
	badan.add_child(_layar)
	buka(menu)

func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_kembali()
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_H:
		get_viewport().set_input_as_handled()
		selesai.emit("")

func _kembali() -> void:
	if _menu == "":
		selesai.emit("")
	elif _kontak != "":
		_kontak = ""
		buka("chat")
	else:
		buka("")

# ---------- Bentuk HP ----------

static func _kotak_layar(r: Rect2, lv: int) -> Rect2:
	var b: Array = BADAN[lv - 1]
	var s := r.size.x / UKURAN.x
	return Rect2(r.position + Vector2(b[2], b[3]) * s, r.size - Vector2(b[2] * 2, b[3] + b[4]) * s)

static func _badan(ci: CanvasItem, r: Rect2, lv: int) -> void:
	var b: Array = BADAN[lv - 1]
	var s := r.size.x / UKURAN.x
	var warna := Color(str(b[0]))
	var tengah := r.get_center().x
	for y: float in [0.2, 0.29]:  # tombol samping
		ci.draw_rect(Rect2(r.end.x - 1 * s, r.position.y + r.size.y * y, 4 * s, 44 * s), warna.darkened(0.3))
	var luar := Gaya.kotak(warna, int(b[1] * s), 0)
	luar.set_border_width_all(maxi(1, int(3 * s)))
	luar.border_color = warna.lightened(0.35)
	luar.shadow_color = Color(0, 0, 0, 0.45)
	luar.shadow_size = maxi(3, int(16 * s))
	ci.draw_style_box(luar, r)
	var l := _kotak_layar(r, lv)
	ci.draw_style_box(Gaya.kotak(Color("191c22"), int((6 if lv == 1 else b[1] - b[2]) * s), 0), l)
	if lv <= 2:  # lubang suara di atas layar
		ci.draw_rect(Rect2(tengah - 26 * s, r.position.y + b[3] * s * 0.5, 52 * s, 4 * s), warna.darkened(0.5))
	if lv == 1:
		ci.draw_circle(Vector2(tengah, r.end.y - 30 * s), 17 * s, warna.darkened(0.25))
		ci.draw_circle(Vector2(tengah, r.end.y - 30 * s), 13 * s, warna.lightened(0.1))
	elif lv == 3:
		ci.draw_style_box(Gaya.kotak(warna, int(8 * s), 0), Rect2(tengah - 45 * s, l.position.y - 1, 90 * s, 13 * s))
	elif lv == 4:
		ci.draw_circle(Vector2(tengah, l.position.y + 11 * s), 6 * s, Color.BLACK)

static func _gambar(menu: String) -> Texture2D:
	return _ikon.get_or_add(menu, load("res://aset/gambar/hp_%s.png" % menu))

## Satu angka di belakang koma, tanpa ",0".
static func _angka(x: float) -> String:
	return String.num(x, 1).trim_suffix(".0")

## Gambar HP kecil di kanan layar, lengkap dengan ikon menunya.
static func kecil(ci: CanvasItem, r: Rect2, lv: int) -> void:
	_badan(ci, r, lv)
	var l := _kotak_layar(r, lv)
	var u := minf(l.size.x / 2 - 5, l.size.y / 4 - 4)  # empat baris harus muat di layar
	var tepi := (l.size - Vector2(u * 2 + 3, u * 4 + 9)) / 2
	for i in 8:
		ci.draw_texture_rect(_gambar(MENU[i][0]), Rect2(l.position + tepi + Vector2(i % 2, i / 2) * (u + 3), Vector2(u, u)), false)

# ---------- Halaman ----------

func buka(menu: String) -> void:
	var tetap := _gulung.scroll_vertical if is_instance_valid(_gulung) and menu == _menu else 0
	_menu = menu
	if menu != "chat":
		_kontak = ""
	_k.di(_tempat)
	for n in _layar.get_children():
		_layar.remove_child(n)
		n.queue_free()
	var kolom := VBoxContainer.new()
	kolom.add_theme_constant_override("separation", 7)
	_layar.add_child(kolom)
	var status := HBoxContainer.new()
	var jam := Gaya.tulisan("%s   Hari %d" % [_k.jam_teks(), _k.hari], 12, REDUP)
	jam.size_flags_horizontal = SIZE_EXPAND_FILL
	status.add_child(jam)
	status.add_child(Gaya.tulisan(DataGame.rupiah(_k.kas), 13, KUNING, true))
	kolom.add_child(status)
	_latar.visible = menu == ""
	if menu == "":
		_depan(kolom)
	else:
		kolom.add_child(Gaya.tulisan(KONTAK[_kontak] if _kontak != "" else MENU.filter(func(m: Array) -> bool: return m[0] == menu)[0][1], 17, Gaya.KREM, true))
		_halaman(kolom, menu, tetap)
	var bawah := HBoxContainer.new()
	bawah.add_theme_constant_override("separation", 6)
	for t: Array in [["Kembali", _kembali], ["Beranda", buka.bind("")], ["Tutup HP", selesai.emit.bind("")]]:
		var b := _tombol(t[0], false, t[1])
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		bawah.add_child(b)
	kolom.add_child(bawah)

func _halaman(kolom: VBoxContainer, menu: String, tetap: int) -> void:
	if menu in PER_HALTE:
		kolom.add_child(_pilih_halte())
	if menu == "igram":
		var p := PanelIgram.new(_k)
		p.size_flags_vertical = SIZE_EXPAND_FILL
		p.foto.connect(selesai.emit.bind("foto"))
		kolom.add_child(p)
		return
	_gulung = ScrollContainer.new()
	_gulung.size_flags_vertical = SIZE_EXPAND_FILL
	_gulung.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	kolom.add_child(_gulung)
	_isi = VBoxContainer.new()
	_isi.size_flags_horizontal = SIZE_EXPAND_FILL
	_isi.add_theme_constant_override("separation", 5)
	_gulung.add_child(_isi)
	call("_" + menu)
	_gulung.set_deferred("scroll_vertical", tetap)
	if _kontak != "":  # selalu mulai dari pesan terakhir
		var g := _gulung
		g.get_v_scroll_bar().changed.connect(func() -> void: g.scroll_vertical = int(g.get_v_scroll_bar().max_value))
		_balasan(kolom)

func _depan(kolom: VBoxContainer) -> void:
	kolom.add_child(Gaya.tulisan(DataGame.rupiah(_k.kas), 23, Color("8fe36b"), true))
	kolom.add_child(Gaya.tulisan("Level %d (%d%%)     Bintang %s" % [_k.level, int(_k.xp), _angka(_k.rating())], 12, KUNING, true))
	var petak := GridContainer.new()
	petak.columns = 4
	petak.size_flags_vertical = SIZE_EXPAND_FILL
	petak.add_theme_constant_override("h_separation", 4)
	petak.add_theme_constant_override("v_separation", 8)
	for m: Array in MENU:
		var b := Gaya.tombol(m[1], false)
		b.custom_minimum_size = Vector2(78, 102)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.icon = _gambar(m[0])
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_constant_override("icon_max_width", 54)
		b.add_theme_font_size_override("font_size", 12)
		b.add_theme_constant_override("outline_size", 5)
		b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
		b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		var n: int = {"chat": _k.belum_dibaca(), "igram": _k.igram.belum_dibaca, "keuangan": _k.rusak.size()}.get(m[0], 0)
		if n > 0:
			b.draw.connect(func() -> void:
				var c := Vector2(b.size.x / 2 + 25, 9)
				b.draw_circle(c, 10, Gaya.MERAH)
				b.draw_string(Gaya.TEBAL, c + Vector2(-10, 5), str(mini(n, 99)), HORIZONTAL_ALIGNMENT_CENTER, 20, 13))
		b.pressed.connect(buka.bind(m[0]))
		petak.add_child(b)
	kolom.add_child(petak)

# ---------- Chat ----------

func _chat() -> void:
	if _kontak == "":
		for id: String in KONTAK:
			var isi := _k.chat.filter(func(c: Dictionary) -> bool: return c["dengan"] == id)
			var n := int(_k.chat_baru.get(id, 0))
			var b := Gaya.tombol("%s%s\n%s" % [KONTAK[id], "  (%d baru)" % n if n > 0 else "", "Belum ada pesan" if isi.is_empty() else isi[-1]["teks"]], false)
			b.icon = load("res://aset/gambar/potret_%s.png" % id)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			b.add_theme_constant_override("icon_max_width", 44)
			b.add_theme_font_size_override("font_size", 13)
			if n > 0:
				b.add_theme_color_override("font_color", KUNING)
			b.custom_minimum_size.y = 58
			b.pressed.connect(func() -> void:
				_kontak = id
				buka("chat"))
			_isi.add_child(b)
		return
	_k.chat_baru.erase(_kontak)
	for c: Dictionary in _k.chat:
		if c["dengan"] != _kontak:
			continue
		var aku: bool = c["siapa"] == "raka"
		var kotak := PanelContainer.new()
		kotak.add_theme_stylebox_override("panel", Gaya.kotak(Color("1f6b4a") if aku else Color("2a2e36"), 9, 8))
		kotak.custom_minimum_size.x = 250
		kotak.size_flags_horizontal = SIZE_SHRINK_END if aku else SIZE_SHRINK_BEGIN
		var k := VBoxContainer.new()
		k.add_theme_constant_override("separation", 1)
		k.add_child(_bungkus(c["teks"], 13, Gaya.KREM))
		k.add_child(Gaya.tulisan(c["waktu"], 10, REDUP))
		kotak.add_child(k)
		_isi.add_child(kotak)

## Balasan cepat di bawah percakapan.
func _balasan(kolom: VBoxContainer) -> void:
	if _kontak == "ratna":
		kolom.add_child(_tombol("Misi saya apa, Bu?", true, func() -> void:
			_k.kirim_chat("ratna", "tanya_misi", {}, false)
			_k.kirim_misi(true)
			buka("chat")))
		return
	var s := _k.saran()
	if not s.is_empty():
		_k.di(s[0])
		var b := _tombol("Tolong %s (%s)" % [_k.nama_saran(), DataGame.rupiah(_k.harga(s[1]))], true, _suruh.bind(s[0]))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.disabled = not _bisa_pesan(s[1])
		_k.di(_tempat)
		kolom.add_child(b)
	kolom.add_child(_tombol("Kerjaan gimana, Pak?", false, _tanya_dirman))
	kolom.add_child(_tombol("Mau bangun yang lain", false, buka.bind("bangunan")))

func _suruh(id: String) -> void:
	_k.kirim_chat("dirman", "pesan_dirman", {"misi": _k.nama_saran()}, false)
	_k.di(id)
	if _k.bangun("tingkat"):
		_k.kirim_chat("dirman", "dirman_mulai", _k.info_kerja(), false)
	buka("chat")

func _tanya_dirman() -> void:
	_k.kirim_chat("dirman", "tanya_dirman", {}, false)
	var sibuk := false
	for id: String in Keadaan.URUTAN:
		_k.di(id)
		if not _k.proyek.is_empty():
			sibuk = true
			_k.kirim_chat("dirman", "dirman_sibuk", _k.info_kerja(), false)
			break
	if not sibuk:
		_k.kirim_chat("dirman", "dirman_nganggur", {}, false)
	buka("chat")

func _pilih_halte() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	for id: String in Keadaan.URUTAN:
		var b := Gaya.tombol(_k.nama_tempat(id).trim_prefix("Halte "), id == _tempat)
		b.custom_minimum_size = Vector2(0, 30)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 13)
		if int(_k.tempat[id]["level"]) == 0 and id != _tempat:
			b.modulate = Color(1, 1, 1, 0.55)
		b.pressed.connect(func() -> void:
			_tempat = id
			buka(_menu))
		h.add_child(b)
	return h

func _tombol(teks: String, utama: bool, aksi: Callable) -> Button:
	var b := Gaya.tombol(teks, utama)
	b.custom_minimum_size = Vector2(0, 28)
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(aksi)
	return b

func _judul(teks: String, ket := "") -> void:
	_isi.add_child(Gaya.tulisan(teks, 15, Gaya.ORANYE, true))
	if ket != "":
		_isi.add_child(_bungkus(ket, 12, REDUP))

func _bungkus(teks: String, ukuran: int, warna: Color, tebal := false) -> Label:
	var l := Gaya.tulisan(teks, ukuran, warna, tebal)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	return l

## Satu baris angka: nama di kiri, nilainya di kanan.
func _garis(kiri: String, kanan: String, warna := Gaya.KREM) -> void:
	var h := HBoxContainer.new()
	h.add_child(_bungkus(kiri, 13, REDUP))
	h.add_child(Gaya.tulisan(kanan, 13, warna, true))
	_isi.add_child(h)

## `aksi` kosong = hanya keterangan di kanan.
func _baris(nama: String, ket: String, tombol: String, bisa := false, aksi := Callable()) -> void:
	var kotak := PanelContainer.new()
	kotak.add_theme_stylebox_override("panel", Gaya.kotak(Color("2a2e36"), 8, 8))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var kiri := VBoxContainer.new()
	kiri.size_flags_horizontal = SIZE_EXPAND_FILL
	kiri.alignment = BoxContainer.ALIGNMENT_CENTER
	kiri.add_theme_constant_override("separation", 0)
	kiri.add_child(_bungkus(nama, 14, Gaya.KREM, true))
	if ket != "":
		kiri.add_child(_bungkus(ket, 12, REDUP))
	h.add_child(kiri)
	if aksi.is_valid():
		var b := _tombol(tombol, bisa, func() -> void:
			aksi.call()
			buka(_menu))
		b.custom_minimum_size.x = 96
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		b.disabled = not bisa
		h.add_child(b)
	elif tombol != "":
		h.add_child(Gaya.tulisan(tombol, 13, KUNING, true))
	kotak.add_child(h)
	_isi.add_child(kotak)

# ---------- Keuangan ----------

func _keuangan() -> void:
	_judul("Hari ini")
	_garis("Pemasukan", DataGame.rupiah(int(_k.masuk_hari)), Gaya.HIJAU)
	_garis("Pengeluaran", DataGame.rupiah(-_k.keluar_hari))
	if not _k.rusak.is_empty():
		_judul("Rusak, perlu montir")
		for x: Dictionary in _k.rusak:
			var di: String = "" if x["di"] == "" else _k.nama_tempat(x["di"]) + ". "
			if float(x["sampai"]) > 0:
				_baris(x["judul"], di + "Montir sedang bekerja.", "%d menit lagi" % maxi(1, ceili(float(x["sampai"]) - _k.sekarang())))
			else:
				_baris(x["judul"], "%sBeres dalam %s jam." % [di, _angka(x["jam"])], DataGame.rupiah(int(x["biaya"])), _k.kas >= int(x["biaya"]), _k.perbaiki.bind(x))
	var total := 0
	_judul("Biaya tiap malam", "Dibayar otomatis waktu tutup buku.")
	for id: String in _k.buka():
		_k.di(id)
		_isi.add_child(Gaya.tulisan(_k.nama_tempat(), 13, KUNING, true))
		total += _rincian(_k.biaya_halte())
	_isi.add_child(Gaya.tulisan("Armada", 13, KUNING, true))
	total += _rincian(_k.biaya_armada())
	_garis("Total tiap malam", DataGame.rupiah(-total), Color("ff8f6b"))
	_judul("Perawatan bulanan", "Dibayar malam hari ke-%d." % _k.hari_perawatan())
	for id: String in _k.buka():
		_k.di(id)
		_garis(_k.nama_tempat(), DataGame.rupiah(-_k.perawatan_halte()))
	_garis("Servis semua bus", DataGame.rupiah(-_k.servis_armada()))
	_judul("Kontrakan")
	_garis("Sewa per minggu, lunas sampai hari %d" % _k.sewa_sampai, DataGame.rupiah(-int(DataGame.nilai("halte", "sewa_mingguan"))))
	_k.di(_tempat)

func _rincian(b: Dictionary) -> int:
	var total := 0
	for n: String in b:
		_garis("   " + n, DataGame.rupiah(-b[n]))
		total += b[n]
	return total

# ---------- Bangunan dan fasilitas ----------

func _bisa_pesan(d: Dictionary) -> bool:
	return _k.proyek.is_empty() and _k.kas >= _k.harga(d)

func _ongkos(d: Dictionary, apa: String) -> String:
	return "%s, %d jam kerja, Level +%s%%" % [DataGame.rupiah(_k.harga(d)), int(d["jam"]), _angka(_k.nilai_xp(DataGame.nilai("ekonomi", "level/" + apa)))]

## Baris paling atas selama tukang bekerja di halte ini.
func _lembur() -> void:
	if _k.proyek.is_empty():
		return
	var sisa := maxi(0, ceili(float(_k.proyek["selesai"]) - _k.sekarang()))
	var ket := "Selesai begitu HP ditutup." if sisa == 0 else "Sisa %d jam %d menit. Lembur %s: sisa waktunya %s." % [sisa / 60, sisa % 60, DataGame.rupiah(_k.biaya_lembur()), "tinggal separuh" if sisa > 60 else "habis"]
	_baris("Dikerjakan: " + _k.nama_proyek(), ket, "Percepat", sisa > 0 and _k.kas >= _k.biaya_lembur(), _k.percepat)

func _bangunan() -> void:
	var syarat := _k.syarat_buka() if _k.level_halte == 0 else ([] as Array[String])
	_judul("%s  (%s)" % [_k.nama_tempat(), _k.info_tempat()["arah"]], "" if syarat.is_empty() else "Belum bisa dibangun. Naikkan dulu %s." % " dan ".join(syarat))
	_lembur()
	var semua: Array = _k.jenis()["tingkat"]
	var berikut := _k.tingkat_berikut()
	for i in range(int(Keadaan.utama(_tempat)), semua.size()):
		var t: Dictionary = semua[i]
		var nama := "%d. %s" % [i + 1, t["nama"]]
		if _k.level_halte > i:
			_baris(nama, "", "Sudah jadi")
		elif t == berikut and _k.proyek.get("apa", "") == "tingkat":
			_baris(nama, "", "Jadi " + _k.kapan_jadi())
		elif t == berikut:
			_baris(nama, _ongkos(t, "bangunan" if _k.level_halte > 0 else "halte_baru"), "Bangun", syarat.is_empty() and _bisa_pesan(t), _k.bangun.bind("tingkat"))
		else:
			_baris(nama, DataGame.rupiah(_k.harga(t)), "Berurutan")
	_daftar_fasilitas("bangun")

func _fasilitas() -> void:
	_judul(_k.nama_tempat(), "Halte ini belum buka." if _k.level_halte == 0 else "Tiap fasilitas bisa naik sampai Lv %d, papan nama sampai Lv 5." % Keadaan.MUTU_MAKS)
	_lembur()
	_daftar_fasilitas("")

func _daftar_fasilitas(tab: String) -> void:
	for d: Dictionary in _k.jenis()["dekor"].filter(func(x: Dictionary) -> bool: return x.get("tab", "") == tab):
		var lv := _k.mutu_dekor(d["id"])
		var p := _k.pekerjaan(d["id"])
		var nama: String = d["nama"] + ("   Lv %d" % lv if lv > 0 else "")
		if p.is_empty():
			_baris(nama, "", "Paling bagus")
			continue
		var puas := float(d["puas"]) * (1.0 if lv == 0 else DataGame.nilai("halte", "mutu/puas"))
		var ket := "%s\nKepuasan +%s" % [_ongkos(p, "fasilitas" if lv == 0 else "upgrade"), _angka(puas)]
		if d.has("tambah_hasil"):
			ket += ", pemasukan +%s%%" % _angka(float(d["tambah_hasil"]) * 100 * (1.0 if lv == 0 else DataGame.nilai("halte", "mutu/puas")))
		var bentuk := lv if d.has("maks") else lv / 3
		if d.has("ket") and (d.has("maks") or lv in [0, 3, 6]):  # level berikutnya mengubah bentuknya
			ket = "%s\n%s" % [d["ket"][bentuk], ket]
		if _k.proyek.get("apa", "") == d["id"]:
			_baris(nama, "", "Jadi " + _k.kapan_jadi())
		elif _k.level_halte < int(d["tingkat"]):
			_baris(nama, "Butuh bangunan tahap %d: %s" % [int(d["tingkat"]), str(_k.jenis()["tingkat"][int(d["tingkat"]) - 1]["nama"]).to_lower()], "")
		else:
			_baris(nama, ket, "Pasang" if lv == 0 else "Ke Lv %d" % (lv + 1), _bisa_pesan(p), _k.bangun.bind(d["id"]))

# ---------- Armada ----------

func _armada() -> void:
	var batas := int(DataGame.nilai("halte", "armada/maksimal"))
	var arah := _k.arah_bus()
	if not _k.tanpa_layanan().is_empty():
		_isi.add_child(_bungkus("%s belum terlayani. Cek bus rusak di Keuangan atau beli bus yang cocok di bawah." % _k.nama_tempat(_k.tanpa_layanan()), 15, KUNING))
	_judul("Bus milikmu  (%d dari %d)" % [_k.armada.size(), batas], "Bus kecil dan angkot melayani halte pinggir. Bus besar melayani dua halte utama.")
	for id: String in _k.buka():
		_k.di(id)
		_garis("%s: mau naik %d, muat %d per jam" % [_k.nama_tempat(), roundi(_k.permintaan()), roundi(_k.kapasitas())], "Kurang" if _k.permintaan() > _k.kapasitas() else "Cukup", Color("ff8f6b") if _k.permintaan() > _k.kapasitas() else Gaya.HIJAU)
	_k.di(_tempat)
	for b: Dictionary in DataGame.ambil("halte")["bus"]:
		var punya := _k.armada.count(b["id"])
		if punya > 0:
			var mogok := range(arah.size()).filter(func(i: int) -> bool: return arah[i] == 0 and _k.armada[i] == b["id"]).size()
			_baris("%s x%d" % [DataGame.teks(b["nama"]), punya], "BBM %s, supir %s per hari tiap bus.%s" % [DataGame.rupiah(int(b["bbm"])), DataGame.rupiah(int(b["supir"])), "  %d rusak (dijual lebih dulu)." % mogok if mogok > 0 else ""], "Jual %s" % DataGame.rupiah(_k.harga_jual(b["id"])), _k.boleh_jual(b["id"]), _k.jual_bus.bind(b["id"]))
	_judul("Beli bus")
	for b: Dictionary in DataGame.ambil("halte")["bus"]:
		var ket := "%s %d orang per jam." % [b["ket"], int(b["kapasitas"])]
		if _k.tahap_bus() < int(b["tingkat"]):
			_baris(DataGame.teks(b["nama"]), "%s Butuh Halte Utama tahap %d." % [ket, int(b["tingkat"])], "")
		else:
			_baris(DataGame.teks(b["nama"]), ket, DataGame.rupiah(int(b["biaya"])), _k.kas >= int(b["biaya"]) and _k.armada.size() < batas, _k.beli_bus.bind(b["id"]))

# ---------- Pekerja ----------

func _pekerja() -> void:
	if _k.level_halte == 0:
		_judul(_k.nama_tempat(), "Halte ini belum buka.")
		return
	var urutan := _k.urutan_pegawai()
	var jabatan: Array = DataGame.ambil("halte")["pegawai"]["jabatan"].filter(func(j: Dictionary) -> bool: return j["id"] in urutan)
	jabatan.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return urutan.find(a["id"]) < urutan.find(b["id"]))
	for i in range(1, urutan.size()):
		var kurang := _k.syarat_pegawai(i + 1)
		if not kurang.is_empty():
			var j: Dictionary = jabatan.filter(func(x: Dictionary) -> bool: return x["id"] == urutan[i])[0]
			_baris("Berikutnya: " + _k.nama_jabatan(j), "Selesaikan dulu: " + ", ".join(kurang) + ".", "")
			break
	for j: Dictionary in jabatan:
		var batas := _k.batas_pegawai(j["id"])
		_judul(_k.nama_jabatan(j) + ("  (%d dari %d)" % [_k.jumlah_pegawai(j["id"]), batas] if batas > 0 else "  (belum terbuka)"), j["tugas"])
		for p: Dictionary in _k.pegawai.filter(func(x: Dictionary) -> bool: return x["jabatan"] == j["id"]):
			_baris(p["nama"], "Keahlian %d/5, gaji %s per hari" % [int(p["bintang"]), DataGame.rupiah(_k.gaji(p))], "Berhentikan", true, _k.pecat.bind(p))
		if _k.jumlah_pegawai(j["id"]) < batas:
			for p: Dictionary in _k.pelamar(j):
				_baris(p["nama"], "Pelamar. Keahlian %d/5, gaji %s per hari" % [int(p["bintang"]), DataGame.rupiah(_k.gaji(p))], "Rekrut", _k.kas >= _k.gaji(p), _k.rekrut.bind(p))

# ---------- Statistik ----------

func _statistik() -> void:
	_judul("Manager")
	_garis("Level %d menuju Level %d" % [_k.level, _k.level + 1], "%s%%" % _angka(_k.xp), KUNING)
	_isi.add_child(_batang(_k.xp / 100, KUNING))
	_garis("Rating sosial (ngobrol sama orang)", "%s dari 5 bintang" % _angka(_k.rating()), KUNING)
	_isi.add_child(_batang(_k.sosial / 100, KUNING))
	_garis("Total penumpang", str(int(_k.total_penumpang)))
	_judul("Halte hari ini")
	for id: String in _k.buka():
		_k.di(id)
		_baris(_k.nama_tempat(), "Kepuasan %d%%, kebersihan %d%%, menunggu %d\nPemasukan %s" % [roundi(_k.kepuasan), roundi(_k.kebersihan), int(_k.menunggu), DataGame.rupiah(int(_k._t["masuk"]))], "%d orang" % int(_k._t["orang"]))
	_judul("Penumpang tujuh hari terakhir")
	if _k.riwayat.is_empty():
		_isi.add_child(_bungkus("Belum ada. Muncul setelah tutup buku pertama.", 12, REDUP))
	var paling: float = _k.riwayat.reduce(func(a: float, l: Dictionary) -> float: return maxf(a, l["penumpang"]), 1.0)
	for l: Dictionary in _k.riwayat:
		var laba := int(l["masuk"]) - int(l["keluar"]) - int(l["biaya"].values().reduce(func(a: float, b: float) -> float: return a + b, 0.0))
		_garis("Hari %d: %d orang" % [int(l["hari"]), int(l["penumpang"])], ("Untung " if laba >= 0 else "Rugi ") + DataGame.rupiah(absi(laba)), Gaya.HIJAU if laba >= 0 else Color("ff8f6b"))
		_isi.add_child(_batang(float(l["penumpang"]) / paling, Color("4aa3f0")))
	_judul("Kata penumpang, yang masih kurang")
	for id: String in _k.buka():
		_k.di(id)
		for k in _k.kekurangan().slice(0, 3):
			_isi.add_child(_bungkus("%s: %s" % [_k.nama_tempat(), k], 12, REDUP))
	_k.di(_tempat)

func _batang(porsi: float, warna: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size.y = 7
	b.max_value = 1.0
	b.step = 0.0
	b.value = porsi
	b.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("background", Gaya.kotak(Color("2a2e36"), 4, 0))
	b.add_theme_stylebox_override("fill", Gaya.kotak(warna, 4, 0))
	return b

# ---------- Setting ----------

func _setting() -> void:
	_judul("Suara")
	var s := HSlider.new()
	s.max_value = 1.0
	s.step = 0.05
	s.value = _k.suara
	s.custom_minimum_size.y = 26
	s.value_changed.connect(func(v: float) -> void:
		_k.suara = v
		AudioServer.set_bus_volume_db(0, linear_to_db(v)))
	_isi.add_child(s)
	_judul("Cara main")
	_isi.add_child(_bungkus("Geser kiri untuk jalan. Geser kanan untuk kamera. Ketuk Aksi untuk berinteraksi. Ketuk ikon tanggal untuk kalender." if OS.has_feature("mobile") else "Jalan: WASD atau panah. Shift: lari.\nAksi: F. HP: H. Bangunan: M. Kalender: K.\nKamera: tahan klik lalu geser, atau Q dan E.", 15, REDUP))
	_judul("Permainan")
	if DataGame.cp_aktif():
		_isi.add_child(_tombol("Game CP", false, selesai.emit.bind("cp")))
	_isi.add_child(_tombol("Simpan dan ke menu", false, selesai.emit.bind("keluar")))
