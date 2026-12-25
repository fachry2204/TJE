class_name Perakit
extends RefCounted
## Menyusun balok, silinder, dan bola berwarna menjadi satu mesh, supaya satu benda cukup satu kali gambar.
## Satuan meter, y ke atas. x dan z dunia = piksel peta / 40.

var _st := SurfaceTool.new()
var ubah := Transform3D.IDENTITY  ## dipakai untuk menghadapkan bangunan ke selatan atau utara

func _init() -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)

## Debu dan bekas air di semua permukaan, supaya tidak ada yang tampak baru keluar dari pabrik.
static func kotori(m: BaseMaterial3D, meter: float) -> void:
	m.detail_enabled = true
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	m.detail_albedo = load("res://aset/pbr/noda.jpg")
	m.uv2_triplanar = true
	m.uv2_triplanar_sharpness = 6.0
	m.uv2_scale = Vector3.ONE / meter

static func bahan(kasar := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = kasar
	m.metallic_specular = 0.3
	kotori(m, 4.0)
	return m

## Bahan foto (Poly Haven) yang menempel menurut letak di dunia, dikalikan warna tiap sisi.
static func foto(nama: String, meter := 2.0, relief := 1.0) -> ORMMaterial3D:
	var m := ORMMaterial3D.new()
	var berkas := "res://aset/pbr/%s_%s.jpg"
	m.albedo_texture = load(berkas % [nama, "diff"])
	m.orm_texture = load(berkas % [nama, "arm"])
	m.normal_enabled = true
	m.normal_texture = load(berkas % [nama, "nor_gl"])
	m.normal_scale = relief
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 8.0
	m.uv1_scale = Vector3.ONE / meter
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	kotori(m, 9.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

static func bahan_nyala() -> StandardMaterial3D:
	var m := bahan(0.4)
	m.emission_enabled = true
	m.emission = Color("ffe6b8")
	return m

static var polos := bahan()
static var kilap := bahan(0.32)
static var nyala := bahan_nyala()

func mesh(m: Material = polos) -> ArrayMesh:
	_st.set_material(m)
	return _st.commit()

func jadi(m: Material = polos) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh(m)
	return i

## a kiri atas, b kanan atas, c kanan bawah, d kiri bawah, dilihat dari luar.
func segi4(a: Vector3, b: Vector3, c: Vector3, d: Vector3, warna := Color.WHITE, uv := Rect2()) -> void:
	a = ubah * a
	b = ubah * b
	c = ubah * c
	d = ubah * d
	_st.set_color(warna)
	_st.set_normal((c - a).cross(b - a).normalized())
	var t := [uv.position, Vector2(uv.end.x, uv.position.y), uv.end, Vector2(uv.position.x, uv.end.y)]
	var v := [a, b, c, d]
	for i: int in [0, 1, 2, 0, 2, 3]:
		_st.set_uv(t[i])
		_st.add_vertex(v[i])

func _ke_luar(a: Vector3, b: Vector3, c: Vector3, d: Vector3, luar: Vector3, warna: Color) -> void:
	if (c - a).cross(b - a).dot(luar) < 0:
		segi4(b, a, d, c, warna)
	else:
		segi4(a, b, c, d, warna)

## `dasar` = tengah sisi bawah.
func kotak(dasar: Vector3, ukuran: Vector3, warna: Color, putar := Basis.IDENTITY) -> void:
	var h := ukuran / 2
	var s := func(x: float, y: float, z: float) -> Vector3: return dasar + putar * Vector3(x * h.x, (y + 1) * h.y, z * h.z)
	segi4(s.call(-1, 1, 1), s.call(1, 1, 1), s.call(1, -1, 1), s.call(-1, -1, 1), warna)
	segi4(s.call(1, 1, -1), s.call(-1, 1, -1), s.call(-1, -1, -1), s.call(1, -1, -1), warna)
	segi4(s.call(1, 1, 1), s.call(1, 1, -1), s.call(1, -1, -1), s.call(1, -1, 1), warna)
	segi4(s.call(-1, 1, -1), s.call(-1, 1, 1), s.call(-1, -1, 1), s.call(-1, -1, -1), warna)
	segi4(s.call(-1, 1, -1), s.call(1, 1, -1), s.call(1, 1, 1), s.call(-1, 1, 1), warna)
	segi4(s.call(-1, -1, 1), s.call(1, -1, 1), s.call(1, -1, -1), s.call(-1, -1, -1), warna)

func batang(a: Vector3, b: Vector3, tebal: float, warna: Color, sisi := 4) -> void:
	silinder(a, b, tebal / 2, tebal / 2, warna, sisi)

func silinder(a: Vector3, b: Vector3, ra: float, rb: float, warna: Color, sisi := 10) -> void:
	a = ubah * a
	b = ubah * b
	var arah := (b - a).normalized()
	var u := arah.cross(Vector3.UP if absf(arah.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := arah.cross(u)
	for i in sisi:
		var n0 := u * cos(TAU * i / sisi) + w * sin(TAU * i / sisi)
		var n1 := u * cos(TAU * (i + 1) / sisi) + w * sin(TAU * (i + 1) / sisi)
		_st.set_color(warna)
		_st.set_uv(Vector2.ZERO)
		for v: Array in [[b + n0 * rb, n0], [b + n1 * rb, n1], [a + n1 * ra, n1], [b + n0 * rb, n0], [a + n1 * ra, n1], [a + n0 * ra, n0],
			[b, arah], [b + n1 * rb, arah], [b + n0 * rb, arah], [a, -arah], [a + n0 * ra, -arah], [a + n1 * ra, -arah]]:
			_st.set_normal(v[1])
			_st.add_vertex(v[0])

func bola(pusat: Vector3, r: Vector3, warna: Color, cincin := 5, sisi := 8) -> void:
	_st.set_color(warna)
	_st.set_uv(Vector2.ZERO)
	var arah := func(i: int, j: int) -> Vector3:
		var t := PI * i / cincin
		return Vector3(sin(t) * cos(TAU * j / sisi), cos(t), sin(t) * sin(TAU * j / sisi))
	for i in cincin:
		for j in sisi:
			for k: Array in [[i, j], [i, j + 1], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i + 1, j]]:
				var n: Vector3 = arah.call(k[0], k[1])
				_st.set_normal(ubah.basis * (n / r).normalized())
				_st.add_vertex(ubah * (pusat + n * r))

## Profil samping (x, y) yang ditebalkan ke arah z. `lebar` = setengah lebar per titik; `tepi` = warna per ruas.
func prisma(titik: PackedVector2Array, lebar: Array, warna: Color, tepi: Array = []) -> void:
	var s := func(i: int, sisi: float) -> Vector3: return Vector3(titik[i].x, titik[i].y, float(lebar[i % lebar.size()]) * sisi)
	var tri := Geometry2D.triangulate_polygon(titik)
	for sisi: float in [1.0, -1.0]:
		for i in range(0, tri.size(), 3):
			var a: Vector3 = s.call(tri[i], sisi)
			var b: Vector3 = s.call(tri[i + 1], sisi)
			var c: Vector3 = s.call(tri[i + 2], sisi)
			if (c - a).cross(b - a).z * sisi < 0:
				var t := b
				b = c
				c = t
			_st.set_color(warna)
			_st.set_uv(Vector2.ZERO)
			_st.set_normal((c - a).cross(b - a).normalized())
			for v: Vector3 in [a, b, c]:
				_st.add_vertex(v)
	var luas := 0.0
	for i in titik.size():
		luas += titik[i].cross(titik[(i + 1) % titik.size()])
	for i in titik.size():
		var j := (i + 1) % titik.size()
		var d := titik[j] - titik[i]
		var luar := Vector3(d.y, -d.x, 0) * signf(luas)
		_ke_luar(s.call(i, 1), s.call(j, 1), s.call(j, -1), s.call(i, -1), luar, tepi[i] if i < tepi.size() else warna)

## Atap miring: alas lebih besar dari puncak sebesar `keluar`.
func limas(a: Vector3, b: Vector3, keluar: float, warna: Color, puncak: Color) -> void:
	var s := func(x: float, z: float, atas: bool) -> Vector3:
		return Vector3(x + (0.0 if atas else (keluar if x == b.x else -keluar)), b.y if atas else a.y, z + (0.0 if atas else (keluar if z == b.z else -keluar)))
	segi4(s.call(a.x, b.z, true), s.call(b.x, b.z, true), s.call(b.x, b.z, false), s.call(a.x, b.z, false), warna)
	segi4(s.call(b.x, a.z, true), s.call(a.x, a.z, true), s.call(a.x, a.z, false), s.call(b.x, a.z, false), warna)
	segi4(s.call(b.x, b.z, true), s.call(b.x, a.z, true), s.call(b.x, a.z, false), s.call(b.x, b.z, false), warna)
	segi4(s.call(a.x, a.z, true), s.call(a.x, b.z, true), s.call(a.x, b.z, false), s.call(a.x, a.z, false), warna)
	segi4(s.call(a.x, a.z, true), s.call(b.x, a.z, true), s.call(b.x, b.z, true), s.call(a.x, b.z, true), puncak)
	segi4(s.call(a.x, b.z, false), s.call(b.x, b.z, false), s.call(b.x, a.z, false), s.call(a.x, a.z, false), warna.darkened(0.4))

## Tulisan yang pas di kotak w x h meter, menghadap +z.
## Kata-kata di atas kepala atau kendaraan, selalu menghadap kamera.
static func ucapan(isi: String, warna: Color) -> Label3D:
	var t := Label3D.new()
	t.text = isi
	t.font = Gaya.TEBAL
	t.font_size = 44
	t.outline_size = 14
	t.fixed_size = true  # besarnya di layar sama, dekat ataupun jauh
	t.pixel_size = 0.00041
	t.modulate = warna
	t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	t.no_depth_test = true
	t.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	t.autowrap_mode = TextServer.AUTOWRAP_WORD
	t.width = 520
	return t

static func tulis(isi: String, w: float, h: float, warna: Color) -> Label3D:
	var l := Label3D.new()
	l.font = Gaya.TEBAL
	l.font_size = 72
	l.outline_size = 0
	l.text = isi
	l.modulate = warna
	l.line_spacing = -10
	var u := Gaya.TEBAL.get_multiline_string_size(isi, HORIZONTAL_ALIGNMENT_LEFT, -1, 72)
	l.pixel_size = minf(w / u.x, h / u.y)
	l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.double_sided = false
	return l
