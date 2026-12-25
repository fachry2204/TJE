class_name PapanLed
extends Node3D
## Layar LED: baris judul, jadwal yang berganti halaman, dan tulisan berjalan di bawah. `strip` juga dipakai papan tujuan bus.

const BARIS := 16  ## lampu per baris tulisan
const HURUF := 17
const KUNING := Color("ffb02e")
const HIJAU := Color("7dff6a")
const HARI := ["SENIN", "SELASA", "RABU", "KAMIS", "JUMAT", "SABTU", "MINGGU"]
const GANTI := 6.0  ## detik per halaman

static var _huruf: FontFile
static var _gambar := {}

var di: String  ## id halte
var _strip: Array[Array] = []  ## tiap baris: [kiri, kanan]
var _jalan: MeshInstance3D
var _mulai: int

## `u` = lebar dan tinggi layar, titik asal di tengah layar, menghadap +z. `mulai` = halaman pertama.
func _init(halte: String, u: Vector2, isi: int, mulai := 0) -> void:
	di = halte
	_mulai = mulai
	add_to_group("papan_led")
	var t := u.y / (isi + 2)
	for i in isi + 1:
		var y := u.y / 2 - t * (i + 0.5)
		var latar := Color("0d3f8f") if i == 0 else Color("07090c")
		var kanan := t * 4.1
		var pasang: Array[MeshInstance3D] = [strip(u.x - kanan, t * 0.94, Color.WHITE if i == 0 else KUNING, latar), strip(kanan, t * 0.94, Color.WHITE if i == 0 else HIJAU, latar)]
		pasang[0].position = Vector3(-kanan / 2, y, 0)
		pasang[1].position = Vector3((u.x - kanan) / 2, y, 0)
		for m in pasang:
			add_child(m)
		_strip.append(pasang)
	_jalan = strip(u.x, t * 0.94, Color("7fd8ff"), Color("07090c"))
	_jalan.position.y = -u.y / 2 + t * 0.5
	add_child(_jalan)
	tulis(_jalan, "   •   ".join(DataGame.ambil("rute")["papan"]["pesan"].map(func(x: String) -> String: return DataGame.teks(x))), true)

## `jadwal` = Lalin.jadwal(di).
func segarkan(jadwal: Array, menit: float, hari: int, hujan: bool) -> void:
	var isi: Array = jadwal.map(func(j: Array) -> Array: return ["%s  %s" % [j[0]["kode"].replace("JAK", "JAK "), j[0]["tujuan"]], "TIBA" if j[1] == 0 else "--" if j[1] < 0 else "%d MNT" % j[1]])
	var n := _strip.size() - 1
	while isi.size() % n > 0:
		isi.append(["", ""])
	isi.append_array([["HARI " + HARI[(hari - 1) % 7], ""], ["CUACA " + ("HUJAN" if hujan else "TIDAK HUJAN"), ""]])
	var hal := (int(Time.get_ticks_msec() / 1000.0 / GANTI) + _mulai) % ceili(isi.size() / float(n))
	tulis(_strip[0][0], DataGame.teks("{halte}"))
	tulis(_strip[0][1], "%02d.%02d" % [int(menit / 60) % 24, int(menit) % 60])
	for i in n:
		var b: Array = isi[hal * n + i] if hal * n + i < isi.size() else ["", ""]
		tulis(_strip[i + 1][0], b[0])
		tulis(_strip[i + 1][1], b[1])

static func strip(w: float, h: float, warna: Color, latar := Color("07090c")) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	m.mesh = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 70
	var b := ShaderMaterial.new()
	b.shader = load("res://aset/pbr/led.gdshader")
	b.set_shader_parameter("titik", Vector2(roundi(w / h * BARIS), BARIS))
	b.set_shader_parameter("warna", warna)
	b.set_shader_parameter("latar", latar)
	m.material_override = b
	return m

## Tulisan yang tidak muat selalu berjalan; `jalan` memaksanya berjalan.
static func tulis(m: MeshInstance3D, isi: String, jalan := false) -> void:
	if m.get_meta("isi", "?") == isi:
		return
	m.set_meta("isi", isi)
	var b: ShaderMaterial = m.material_override
	var kolom := int(b.get_shader_parameter("titik").x)
	var g := _tulisan(isi.to_upper(), kolom, jalan)
	b.set_shader_parameter("tulisan", g)
	b.set_shader_parameter("lebar", float(g.get_width()))
	b.set_shader_parameter("laju", 26.0 if jalan or g.get_width() > kolom else 0.0)

static func _tulisan(isi: String, kolom: int, jalan: bool) -> ImageTexture:
	var kunci := [isi, kolom, jalan]
	if _gambar.has(kunci):
		return _gambar[kunci]
	if _huruf == null:
		_huruf = Gaya.SEDANG.duplicate()
		_huruf.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		_huruf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		_huruf.generate_mipmaps = false
	var ts := TextServerManager.get_primary_interface()
	var f: RID = _huruf.get_rids()[0]
	var u := Vector2i(HURUF, 0)
	var x := 5
	var huruf: Array[Array] = []
	for c in isi:
		var h := ts.font_get_glyph_index(f, HURUF, c.unicode_at(0), 0)
		huruf.append([h, x])
		x += ceili(ts.font_get_glyph_advance(f, HURUF, h).x)
	jalan = jalan or x > kolom
	var g := Image.create_empty(maxi(kolom, x + 30) if jalan else kolom, BARIS, false, Image.FORMAT_RGBA8)
	g.fill(Color.BLACK)
	for h: Array in huruf:
		ts.font_render_glyph(f, u, h[0])
		var r := ts.font_get_glyph_uv_rect(f, u, h[0])
		if r.has_area():
			var sumber := ts.font_get_texture_image(f, u, ts.font_get_glyph_texture_idx(f, u, h[0]))
			sumber.convert(Image.FORMAT_RGBA8)
			g.blend_rect(sumber, Rect2i(r), Vector2i(h[1], 14) + Vector2i(ts.font_get_glyph_offset(f, u, h[0])))
	g.generate_mipmaps()
	_gambar[kunci] = ImageTexture.create_from_image(g)
	return _gambar[kunci]
