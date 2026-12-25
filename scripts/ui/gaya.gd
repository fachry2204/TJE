class_name Gaya
## Warna dan bentuk tombol yang dipakai semua layar.

const HITAM := Color("1b1917")
const ORANYE := Color("f26a1b")
const KREM := Color("fbf3e2")
const HIJAU := Color("4fb05a")
const MERAH := Color("d8432e")
const TEBAL: Font = preload("res://aset/font/Barlow-ExtraBold.ttf")
const SEDANG: Font = preload("res://aset/font/Barlow-SemiBold.ttf")

static func kotak(warna: Color, sudut := 10, isi := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = warna
	s.set_corner_radius_all(sudut)
	s.set_content_margin_all(isi)
	return s

## Jendela dan kotak dialog: gelap tembus pandang, bersudut bulat, bergaris tipis.
static func panel(isi := 18) -> StyleBoxFlat:
	var s := kotak(Color("1a2230", 0.93), 16, isi)
	s.set_border_width_all(2)
	s.border_color = Color("8fa3bd", 0.35)
	return s

static func tulisan(teks: String, ukuran: int, warna := KREM, tebal := false) -> Label:
	var l := Label.new()
	l.text = teks
	l.add_theme_font_override("font", TEBAL if tebal else SEDANG)
	l.add_theme_font_size_override("font_size", ukuran)
	l.add_theme_color_override("font_color", warna)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

## Tombol tebal: tepi terang dan sisi bawah lebih gelap, seperti tombol sungguhan.
static func _timbul(warna: Color, isi: int, tebal := 4.0) -> StyleBoxFlat:
	var s := kotak(warna, 9, isi)
	s.set_border_width_all(2)
	s.border_color = warna.lightened(0.4)
	s.shadow_color = warna.darkened(0.55)
	s.shadow_size = 1
	s.shadow_offset = Vector2(0, tebal)
	return s

## `besar` hanya untuk halaman depan dan pilih tokoh; jendela di dalam permainan memakai yang kecil.
static func tombol(teks: String, utama := true, besar := false) -> Button:
	var b := Button.new()
	b.text = teks
	b.custom_minimum_size = Vector2(230, 56) if besar else Vector2(120, 34)
	b.add_theme_font_override("font", TEBAL)
	b.add_theme_font_size_override("font_size", 22 if besar else 15)
	var isi := 12 if besar else 7
	var dasar := ORANYE if utama else Color("33425a")
	for n: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(n, HITAM if utama else KREM)
	b.add_theme_stylebox_override("normal", _timbul(dasar, isi))
	b.add_theme_stylebox_override("hover", _timbul(dasar.lightened(0.15), isi))
	b.add_theme_stylebox_override("pressed", _timbul(dasar.darkened(0.2), isi, 1.0))
	var f := kotak(Color.TRANSPARENT, 8, isi)
	f.set_border_width_all(3 if besar else 2)
	f.border_color = KREM
	b.add_theme_stylebox_override("focus", f)
	return b
