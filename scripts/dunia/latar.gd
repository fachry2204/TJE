class_name Latar
extends Node2D
## Gambar dunia (tiga potong) dan semua papan nama. Tulisannya dari merek.json, letaknya dari papan.json.

const HALTE := Vector2(200, 786)

func _ready() -> void:
	for i in 3:
		var s := Sprite2D.new()
		s.texture = load("res://aset/gambar/dunia_%d.png" % i)
		s.centered = false
		s.scale = Vector2.ONE / 1.5
		s.position.x = i * 1334
		add_child(s)
	_papan(self, "papan", 1.0)

static func halte() -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://aset/gambar/halte.png")
	s.centered = false
	s.scale = Vector2.ONE / 1.5
	s.position = HALTE
	s.offset.y = -s.texture.get_height()
	_papan(s, "halte", 1.5)
	return s

## Label adalah anak gambar yang diperkecil, jadi ukurannya dikali `skala`.
static func _papan(induk: Node2D, daftar: String, skala: float) -> void:
	var tinggi := 0.0 if induk is not Sprite2D else (induk as Sprite2D).offset.y
	for p: Dictionary in DataGame.ambil("papan")[daftar]:
		var isi := DataGame.teks("{%s}" % p["kunci"])
		if p.get("dua", false):
			isi = isi.replace(" ", "\n")
		var l := tulisan(isi, float(p["w"]) * skala, float(p["h"]) * skala, int(float(p["ukuran"]) * skala), Color(str(p["warna"])))
		l.position = Vector2(p["x"], p["y"]) * skala + Vector2(0, tinggi)
		if p.get("huruf", false):
			l.add_theme_color_override("font_shadow_color", Color("6d7076"))
			l.add_theme_constant_override("shadow_offset_x", 5)
			l.add_theme_constant_override("shadow_offset_y", 5)
		induk.add_child(l)

static func tulisan(teks: String, lebar: float, tinggi: float, ukuran: int, warna: Color) -> Label:
	var huruf: Font = preload("res://aset/font/Barlow-ExtraBold.ttf")
	var panjang := huruf.get_multiline_string_size(teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran).x
	var l := Label.new()
	l.text = teks
	l.add_theme_font_override("font", huruf)
	l.add_theme_font_size_override("font_size", int(ukuran * minf(1.0, (lebar - 6.0) / panjang)))
	l.add_theme_color_override("font_color", warna)
	l.add_theme_constant_override("line_spacing", -4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.custom_minimum_size = Vector2(lebar, tinggi)
	l.size = Vector2(lebar, tinggi)
	return l
