class_name Ruang
extends Node3D
## Isi ruangan yang bisa dimasuki pemain: kontrakan dan toko. Ukuran dan halangannya di Lahan.RUANG.
## Koordinat lokal: x dari tengah, y dari lantai, z 0 = muka, negatif = ke dalam.

const BESI := Color("2d2f32")
const KAYU := Color("b06a3a")
const BARANG := ["d9482b", "e6b533", "3d8fb8", "f0ece1", "5ba363", "e87f34", "7a4b9a", "2b3a55"]
const TAMPIL := 34.0  ## lebih jauh dari ini isinya tidak digambar

var _kota: Kota
var _w: float
var _d: float
var _isi: Dictionary = {}
var _daun: Node3D  ## daun pintu kontrakan
var _buka := 0.0
var _sinar: MeshInstance3D  ## cahaya matahari dari jendela kontrakan ke lantai

func _init(kota: Kota, jenis: String) -> void:
	_kota = kota
	var r: Dictionary = Lahan.RUANG[jenis]
	_w = r["w"]
	_d = r["d"]
	position = Kota.di(r["asal"].x, r["asal"].y, 0.16)
	if jenis == "kontrakan":
		_daun = Node3D.new()
		_sinar = MeshInstance3D.new()
		_kontrakan(r["pintu"])
	else:
		_toko(jenis, r["pintu"])
	for b: String in _isi:
		var i: MeshInstance3D = (_isi[b] as Perakit).jadi(kota.bahan[b])
		i.cast_shadow = SHADOW_ON if b not in ["bening", "nyala"] else SHADOW_OFF
		add_child(i)
	for g: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		g.visibility_range_end = TAMPIL

const SHADOW_ON := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
const SHADOW_OFF := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Pintu kontrakan membuka sendiri kalau pemain di dekatnya, kecuali digembok.
func maju(delta: float, pemain: Vector2) -> void:
	var dekat := not Lahan.digembok and pemain.distance_to(Lahan.KONTRAKAN) < 130
	_buka = move_toward(_buka, float(dekat), delta * 2.5)
	_daun.rotation.y = ease(_buka, -1.8) * 1.75
	_sinar.visible = absf(_kota.jam() - 11.5) < 4.5 and _kota.mendung < 0.3

func _p(bahan: String) -> Perakit:
	if not _isi.has(bahan):
		_isi[bahan] = Perakit.new()
	return _isi[bahan]

func _tulis(isi: String, p: Vector3, w: float, h: float, warna: Color, putar := 0.0) -> void:
	var l := Perakit.tulis(DataGame.teks(isi), w, h, warna)
	l.position = p
	l.rotation.y = putar
	add_child(l)

func _gambar(berkas: String, p: Vector3, muat: Vector2, putar := 0.0, terang := false) -> void:
	var g := Sprite3D.new()
	g.texture = load(berkas)
	g.pixel_size = minf(muat.x / g.texture.get_width(), muat.y / g.texture.get_height())
	g.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	g.shaded = not terang
	g.double_sided = false
	g.position = p
	g.rotation.y = putar
	add_child(g)

func _lampu(p: Vector3, jarak: float, kuat: float, warna: Color) -> void:
	_kota.lampu_di(p, jarak, kuat, warna, self)

## Lapisan dalam: lantai keramik, dinding, plafon. Terpisah dari gedungnya supaya kebagian lampu sendiri.
func _kulit(tinggi: float, cat: Color, lantai: Color, petak: float) -> void:
	var l := _p("polos")
	l.kotak(Vector3(0, -0.03, -_d / 2), Vector3(_w, 0.04, _d), lantai)
	var nat := lantai.darkened(0.22)
	for i in int(_w / petak) + 1:
		l.kotak(Vector3(-_w / 2 + i * petak, 0.01, -_d / 2), Vector3(0.012, 0.002, _d), nat)
	for i in int(_d / petak) + 1:
		l.kotak(Vector3(0, 0.01, -i * petak), Vector3(_w, 0.002, 0.012), nat)
	var p := _p("dinding")
	for s: float in [-1, 1]:
		p.kotak(Vector3(s * (_w / 2 - 0.02), 0, -_d / 2), Vector3(0.04, tinggi, _d), cat)
		l.kotak(Vector3(s * (_w / 2 - 0.05), 0, -_d / 2), Vector3(0.03, 0.12, _d), lantai.darkened(0.35))
	p.kotak(Vector3(0, 0, -_d + 0.02), Vector3(_w, tinggi, 0.04), cat)
	l.kotak(Vector3(0, 0, -_d + 0.05), Vector3(_w, 0.12, 0.03), lantai.darkened(0.35))
	l.kotak(Vector3(0, tinggi, -_d / 2), Vector3(_w, 0.05, _d), Color("f1eee6"))

# ---------- Toko ----------

func _toko(jenis: String, pintu: float) -> void:
	const TINGGI := 3.3
	var warna: Array = {"baju": ["f0ece2", "cfc4b2", "1f7a4a"], "sepatu": ["e9e4da", "8d857a", "ff8c2e"], "hp": ["f4f6f8", "dfe3e6", "1f5fb0"], "merch": ["2a2a2e", "77716a", "9a1b22"]}[jenis]
	_kulit(TINGGI, Color(warna[0]), Color(warna[1]), 0.6)
	var aksen := Color(warna[2])
	var p := _p("polos")
	var b := _p("bingkai")
	# lampu panel di plafon
	for z: float in [-1.6, -4.4]:
		for s: float in [-0.25, 0.25]:
			p.kotak(Vector3(s * _w, TINGGI - 0.04, z), Vector3(1.24, 0.05, 0.34), Color("d8d8d4"))
			_p("nyala").kotak(Vector3(s * _w, TINGGI - 0.05, z), Vector3(1.16, 0.02, 0.26), Color("fffaf0"))
		_lampu(Vector3(0, TINGGI - 0.5, z), 6.0, 0.8, Color("fff1dc"))
	_daun_kaca(pintu)
	_kasir(aksen)
	var c := Lahan.kasir_lokal(_w, _d)
	var o := Orang.new({"baju": "warga4", "sepatu": "warga2", "hp": "warga3", "merch": "mahasiswa2"}[jenis], "ngobrol")
	o.position = Vector3(c.x, 0, c.y - 0.6)
	add_child(o)
	_ac(Vector3(-_w / 2 + 0.6, 2.88, -_d + 0.16))
	match jenis:
		"baju": _isi_baju(false)
		"merch": _isi_baju(true)
		"sepatu": _isi_sepatu(aksen)
		"hp": _isi_hp(aksen)
	b.kotak(Vector3(0, 2.32, -_d + 0.06), Vector3(minf(_w * 0.5, 2.6), 0.5, 0.05), aksen)
	_tulis("{band}" if jenis == "merch" else DataGame.teks(DataGame.ambil("toko")[jenis]["judul"]), Vector3(0, 2.57, -_d + 0.1), minf(_w * 0.45, 2.3), 0.3, Color.WHITE)

## Dua daun pintu kaca yang terbuka ke dalam, keset, dan tanda BUKA.
func _daun_kaca(x: float) -> void:
	for s: float in [-1, 1]:
		var e := Vector3(x + s * 0.68, 0.02, -0.18)
		_p("bening").kotak(e + Vector3(0, 0, -0.33), Vector3(0.02, 2.05, 0.62), Color(0.75, 0.88, 0.92, 0.22))
		for z: float in [0.0, -0.64]:
			_p("bingkai").kotak(e + Vector3(0, 0, z), Vector3(0.05, 2.1, 0.05), BESI)
		for y: float in [0.0, 2.05]:
			_p("bingkai").kotak(e + Vector3(0, y, -0.32), Vector3(0.05, 0.06, 0.66), BESI)
		_p("bingkai").batang(e + Vector3(-s * 0.06, 0.8, -0.55), e + Vector3(-s * 0.06, 1.25, -0.55), 0.03, Color("c9ccce"), 8)
	_p("polos").kotak(Vector3(x, 0.01, 0.35), Vector3(1.1, 0.02, 0.6), Color("4a3b32"))
	_p("polos").kotak(Vector3(x - 1.05, 1.5, -0.1), Vector3(0.5, 0.24, 0.02), Color("2f8a4a"))
	_tulis("BUKA", Vector3(x - 1.05, 1.62, -0.085), 0.4, 0.16, Color.WHITE)

func _kasir(aksen: Color) -> void:
	var c := Lahan.kasir_lokal(_w, _d)
	var o := Vector3(c.x, 0, c.y)
	var p := _p("polos")
	_p("kayu").kotak(o, Vector3(1.9, 0.95, 0.55), Color("d9b98a"))
	p.kotak(o + Vector3(0, 0.95, 0), Vector3(2.0, 0.05, 0.65), Color("f0ece4"))
	p.kotak(o + Vector3(0, 0.12, 0.285), Vector3(1.7, 0.5, 0.02), aksen)
	_tulis("KASIR", o + Vector3(0, 0.37, 0.3), 0.8, 0.26, Color.WHITE)
	# komputer kasir, mesin kartu, laci struk, kantong belanja
	p.kotak(o + Vector3(-0.45, 1.0, 0), Vector3(0.2, 0.03, 0.16), BESI)
	p.batang(o + Vector3(-0.45, 1.0, 0), o + Vector3(-0.45, 1.2, 0), 0.04, BESI)
	p.kotak(o + Vector3(-0.45, 1.12, 0.02), Vector3(0.42, 0.28, 0.03), BESI, Basis(Vector3.RIGHT, 0.12))
	_p("nyala").kotak(o + Vector3(-0.45, 1.14, -0.0), Vector3(0.37, 0.23, 0.02), Color("9fd0ec"), Basis(Vector3.RIGHT, 0.12))
	p.kotak(o + Vector3(0.15, 1.0, 0.1), Vector3(0.09, 0.05, 0.17), Color("33475e"))
	p.kotak(o + Vector3(0.5, 1.0, -0.05), Vector3(0.24, 0.32, 0.12), Color("e9e2d2"))
	p.kotak(o + Vector3(0.5, 1.1, 0.015), Vector3(0.14, 0.14, 0.005), aksen)

func _ac(p: Vector3) -> void:
	_p("polos").kotak(p, Vector3(0.95, 0.3, 0.22), Color("f3f3ef"))
	_p("polos").kotak(p + Vector3(0, 0.02, 0.112), Vector3(0.85, 0.035, 0.01), Color("5a5d60"))

func _isi_baju(merch: bool) -> void:
	var p := _p("polos")
	var ganti := func(i: int) -> Color: return [Color("17181a"), Color("ece9e0"), Color("7c1f24")][i % 3] if merch else Color(str(BARANG[(i * 3) % 8]))
	for s: float in [-1, 1]:  # dinding samping: rel gantungan atas dan bawah, kaus dilipat di papan
		var x := s * (_w / 2 - 0.36)
		for y: float in ([1.05] if merch else [2.05, 1.05]):
			p.batang(Vector3(x, y, -1.2), Vector3(x, y, -_d + 1.7), 0.03, Color("a9adb0"), 8)
			for z: float in [-1.2, -_d / 2 - 0.2, -_d + 1.7]:
				p.batang(Vector3(x, y, z), Vector3(s * _w / 2, y, z), 0.025, Color("a9adb0"))
			var n := int((_d - 3.0) / 0.13)
			for i in n:
				_baju_gantung(Vector3(x, y, -1.26 - i * 0.13), ganti.call(i / 3 + int(y) + int(s)), 0.62 if i % 7 else 0.75, PI / 2)
		if merch:  # desain kaus dipajang di dinding, sejajar mata
			for i in 6:
				_kaus(Vector3(s * (_w / 2 - 0.07), 1.45, -1.1 - i * 0.72), i + int(s > 0) * 3, true, Color.WHITE, -s * PI / 2)
	var jarak := 0.72
	var kolom := int((_w - 2.6) / jarak)
	for i in kolom:  # pajangan di dinding belakang
		_kaus(Vector3(-_w / 2 + 0.95 + i * jarak, 1.35, -_d + 0.09), i, merch, ganti.call(i + 1))
	if not merch:
		_rel_bulat(Vector3(-1.1, 0, -2.9), ganti)
		_perabot("wooden_display_shelves_01", Vector3(-2.0, 0, -_d + 0.28), -PI / 2)
		for i in 9:
			for k in 3:
				p.kotak(Vector3(-2.33 + (i % 3) * 0.33, 0.42 + (i / 3) * 0.385 + k * 0.05, -_d + 0.3), Vector3(0.24, 0.045, 0.24), ganti.call(i + k))
	_manekin(Vector3(-_w / 2 + 0.75, 0, -0.75), ganti.call(2))
	if _w > 5:
		_manekin(Vector3(_w / 2 - 0.75, 0, -0.75), ganti.call(5))

func _baju_gantung(p: Vector3, warna: Color, panjang: float, putar: float) -> void:
	var b := Basis(Vector3.UP, putar)
	var o := _p("polos")
	o.batang(p, p - Vector3(0, 0.07, 0), 0.012, Color("7d8286"), 3)
	o.kotak(p - Vector3(0, 0.1 + panjang, 0), Vector3(0.05, panjang, 0.4), warna, b)
	for s: float in [-1, 1]:
		o.kotak(p + b * Vector3(0, -0.36, s * 0.23), Vector3(0.045, 0.27, 0.13), warna.darkened(0.1), b * Basis(Vector3.RIGHT, -s * 0.4))

func _rel_bulat(o: Vector3, ganti: Callable) -> void:
	var p := _p("polos")
	p.batang(o, o + Vector3(0, 1.4, 0), 0.05, Color("a9adb0"), 8)
	p.silinder(o, o + Vector3(0, 0.03, 0), 0.32, 0.3, BESI, 16)
	for i in 16:
		var a := TAU * i / 16
		var r := Vector3(cos(a), 0, sin(a)) * 0.42
		p.batang(o + r + Vector3(0, 1.38, 0), o + Vector3(cos(a + TAU / 16), 0, sin(a + TAU / 16)) * 0.42 + Vector3(0, 1.38, 0), 0.03, Color("a9adb0"))
		_baju_gantung(o + r + Vector3(0, 1.38, 0), ganti.call(i), 0.66, -a + PI / 2)
	for a: float in [0.0, PI / 2, PI, -PI / 2]:
		p.batang(o + Vector3(0, 1.38, 0), o + Vector3(cos(a) * 0.42, 1.38, sin(a) * 0.42), 0.025, Color("a9adb0"))

## Badan pajangan tanpa kepala di atas tiang.
func _manekin(o: Vector3, warna: Color) -> void:
	var p := _p("polos")
	p.silinder(o, o + Vector3(0, 0.03, 0), 0.2, 0.18, BESI, 16)
	p.batang(o, o + Vector3(0, 0.9, 0), 0.035, Color("a9adb0"), 8)
	p.bola(o + Vector3(0, 1.22, 0), Vector3(0.2, 0.36, 0.125), warna, 10, 16)
	p.bola(o + Vector3(0, 1.42, 0), Vector3(0.24, 0.13, 0.12), warna, 8, 14)
	p.silinder(o + Vector3(0, 1.5, 0), o + Vector3(0, 1.62, 0), 0.055, 0.05, Color("d8c3a8"), 12)
	for s: float in [-1, 1]:
		p.silinder(o + Vector3(s * 0.2, 1.46, 0), o + Vector3(s * 0.31, 1.22, 0), 0.075, 0.08, warna.darkened(0.08), 10)

## Satu kaus terpajang di dinding; merchandise memakai gambar kaus dari merek.json.
func _kaus(di: Vector3, i: int, merch: bool, warna: Color, putar := 0.0) -> void:
	var b := Basis(Vector3.UP, putar)
	if merch:
		warna = Color("17181a") if i % 6 in [0, 2, 3, 4] else Color("ece9e0")
	var p := _p("polos")
	p.kotak(di, Vector3(0.44, 0.62, 0.04), warna, b)
	for s: float in [-1, 1]:
		p.kotak(di + b * Vector3(s * 0.26, 0.37, 0), Vector3(0.15, 0.24, 0.04), warna, b * Basis(Vector3.BACK, s * 0.45))
	var berkas := DataGame.teks("{kaus_%d}" % (i % 6 + 1)) if merch else ""
	if berkas != "":
		_gambar(berkas, di + b * Vector3(0, 0.33, 0.03), Vector2(0.36, 0.42), putar)

func _sepatu(o: Vector3, warna: Color, putar: float) -> void:
	var p := _p("polos")
	var b := Basis(Vector3.UP, putar)
	for s: float in [-0.06, 0.06]:
		p.kotak(o + b * Vector3(s, 0, 0), Vector3(0.09, 0.03, 0.27), Color("f0eee8"), b)
		p.ubah = Transform3D(b, o)
		p.bola(Vector3(s, 0.045, 0.06), Vector3(0.043, 0.042, 0.075), warna, 5, 8)
		p.bola(Vector3(s, 0.055, -0.05), Vector3(0.04, 0.065, 0.08), warna.darkened(0.08), 5, 8)
		p.silinder(Vector3(s, 0.09, -0.07), Vector3(s, 0.125, -0.08), 0.033, 0.036, Color("2b2d31"), 8)
		p.kotak(Vector3(s, 0.082, 0.02), Vector3(0.035, 0.012, 0.07), Color("f0eee8"), Basis(Vector3.RIGHT, 0.5))
		p.ubah = Transform3D.IDENTITY

func _isi_sepatu(aksen: Color) -> void:
	var p := _p("polos")
	for s: float in [-1, 1]:
		for k in 3:
			var z := -1.6 - k * 1.14
			for r in 5:
				var y: float = [0.13, 0.63, 1.13, 1.63, 2.13][r]
				_p("kayu").kotak(Vector3(s * (_w / 2 - 0.22), y - 0.03, z), Vector3(0.36, 0.03, 1.1), Color("d9b98a"))
				for i in 4:
					_sepatu(Vector3(s * (_w / 2 - 0.26), y, z - 0.4 + i * 0.265), Color(str(BARANG[(i * 3 + r + k * 2) % 8])), -s * PI / 2)
	# tumpukan kardus di belakang dan bangku mencoba sepatu
	for i in 5:
		for r in 5 - i % 2:
			p.kotak(Vector3(-_w / 2 + 0.8 + i * 0.36, r * 0.13, -_d + 0.28), Vector3(0.33, 0.125, 0.22), [aksen, Color("2b2d31"), Color("c9a878")][(i + r) % 3])
	p.kotak(Vector3(-0.85, 0.3, -2.9), Vector3(0.55, 0.14, 1.4), Color("3d4046"))
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.6, 0.6]:
			p.batang(Vector3(-0.85 + x, 0, -2.9 + z), Vector3(-0.85 + x, 0.3, -2.9 + z), 0.05, Color("a9adb0"), 6)
	_sepatu(Vector3(-0.75, 0.02, -2.0), Color("c22a20"), 0.5)
	_p("bening").kotak(Vector3(-_w / 2 + 0.9, 0.7, -_d + 0.06), Vector3(1.2, 1.4, 0.02), Color(0.8, 0.9, 0.95, 0.4))

func _isi_hp(aksen: Color) -> void:
	var p := _p("polos")
	var layar := [Color("3fa0d8"), Color("e0862f"), Color("52b06b"), Color("a05fc0")]
	for s: float in [-1, 1]:  # etalase kaca di kiri dan kanan
		var x := s * (_w / 2 - 0.36)
		for k in 3:
			var o := Vector3(x, 0, -1.5 - k * 1.22)
			p.kotak(o, Vector3(0.55, 0.45, 1.18), Color("eef0f2"))
			p.kotak(o + Vector3(-s * 0.28, 0.1, 0), Vector3(0.01, 0.25, 1.1), aksen)
			_p("bening").kotak(o + Vector3(0, 0.45, 0), Vector3(0.55, 0.5, 1.18), Color(0.8, 0.93, 1, 0.18))
			for z: float in [-0.58, 0.58]:
				for dx: float in [-0.265, 0.265]:
					p.kotak(o + Vector3(dx, 0.45, z), Vector3(0.02, 0.52, 0.02), Color("a9adb0"))
			for r in 2:
				p.kotak(o + Vector3(0, 0.46 + r * 0.25, 0), Vector3(0.5, 0.01, 1.14), Color("dfe5e8"))
				for i in 6:
					var t := o + Vector3(0, 0.48 + r * 0.25, -0.46 + i * 0.185)
					var miring := Basis(Vector3.UP, -s * PI / 2) * Basis(Vector3.RIGHT, -0.7)
					p.kotak(t, Vector3(0.085, 0.17, 0.012), Color("15171b"), miring)
					_p("nyala").kotak(t + miring * Vector3(0, 0.008, 0.008), Vector3(0.075, 0.154, 0.004), layar[(i + r + k) % 4], miring)
			# aksesori gantung di dinding
			for r in 3:
				for i in 6:
					p.kotak(Vector3(s * (_w / 2 - 0.06), 1.2 + r * 0.34, o.z - 0.46 + i * 0.185), Vector3(0.03, 0.24, 0.12), Color(str(BARANG[(i + r * 3 + k) % 8])))
	# meja coba di tengah
	var m := Vector3(-0.9, 0, -2.7)
	_p("kayu").kotak(m + Vector3(0, 0.82, 0), Vector3(1.7, 0.06, 0.75), Color("e6c79a"))
	for x: float in [-0.75, 0.75]:
		p.kotak(m + Vector3(x, 0, 0), Vector3(0.06, 0.82, 0.6), Color("eef0f2"))
	for i in 5:
		var t := m + Vector3(-0.64 + i * 0.32, 0.88, 0)
		var miring := Basis(Vector3.RIGHT, -0.6)
		p.batang(t, t + Vector3(0, 0.1, -0.03), 0.03, Color("a9adb0"))
		p.kotak(t + Vector3(0, 0.05, 0), Vector3(0.09, 0.18, 0.012), Color("15171b"), miring)
		_p("nyala").kotak(t + Vector3(0, 0.05, 0) + miring * Vector3(0, 0.008, 0.008), Vector3(0.08, 0.164, 0.004), layar[i % 4], miring)
	for i in 3:
		var x := -_w / 2 + 0.95 + i * 1.0
		p.kotak(Vector3(x, 0.95, -_d + 0.07), Vector3(0.84, 1.24, 0.04), Color("15171b"))
		_p("nyala").kotak(Vector3(x, 1.0, -_d + 0.1), Vector3(0.76, 1.14, 0.02), layar[i])
		_tulis(["5G\nNGEBUT", "KAMERA\n108 MP", "CICIL\n0%"][i], Vector3(x, 1.57, -_d + 0.12), 0.62, 0.5, Color.WHITE)

# ---------- Kontrakan ----------

func _kontrakan(pintu: float) -> void:
	const TINGGI := 2.75
	_kulit(TINGGI, Color("e8c9a0"), Color("b9aab4"), 0.4)
	var p := _p("polos")
	var kayu := _p("kayu")
	var kiri := -_w / 2
	var blk := -_d
	# dinding muka dari dalam, dengan lubang pintu dan jendela
	_muka(pintu, TINGGI, Color("e8c9a0"), -0.12, 0.2)
	# ranjang kayu di sudut kiri belakang
	var r := Vector3(kiri + 1.13, 0, blk + 0.68)
	kayu.kotak(r + Vector3(0, 0.12, 0), Vector3(2.1, 0.24, 1.14), KAYU)
	for s: float in [-1, 1]:
		var t := 1.05 if s < 0 else 0.62
		for z: float in [-0.56, 0.56]:
			kayu.kotak(r + Vector3(s * 1.05, 0, z), Vector3(0.09, t, 0.09), KAYU.darkened(0.15))
		kayu.kotak(r + Vector3(s * 1.05, 0.25, 0), Vector3(0.05, t - 0.33, 1.06), KAYU)
	p.kotak(r + Vector3(0, 0.36, 0), Vector3(2.0, 0.2, 1.06), Color("f1d8cd"))
	p.bola(r + Vector3(-0.72, 0.62, 0), Vector3(0.23, 0.09, 0.36), Color("fbeee6"), 8, 16)
	var s0 := r + Vector3(0.42, 0.3, 0)  # selimut kotak-kotak
	p.kotak(s0, Vector3(1.05, 0.285, 1.12), Color("8e3b22"))
	for i in 5:
		p.kotak(s0 + Vector3(-0.42 + i * 0.21, -0.002, 0), Vector3(0.07, 0.291, 1.126), Color("c9743c"))
	for i in 5:
		p.kotak(s0 + Vector3(0, 0.002, -0.44 + i * 0.22), Vector3(1.052, 0.289, 0.06), Color("4a2116"))
	# meja kecil dengan radio dan termos di kiri, di bawah kalender
	var n := Vector3(kiri + 0.32, 0, blk + 1.75)
	_perabot("painted_wooden_nightstand", n, PI / 2)
	_perabot("boombox", n + Vector3(-0.02, 0.615, 0.02), PI / 2, 0.55)
	# meja TV di dinding kiri
	var m := Vector3(kiri + 0.29, 0, blk + 3.35)
	kayu.kotak(m + Vector3(0, 0.08, 0), Vector3(0.46, 0.46, 1.5), KAYU)
	kayu.kotak(m + Vector3(0, 0.54, 0), Vector3(0.52, 0.04, 1.58), KAYU.lightened(0.1))
	for z: float in [-0.5, 0.0, 0.5]:
		kayu.kotak(m + Vector3(0.235, 0.12, z), Vector3(0.02, 0.38, 0.46), KAYU.darkened(0.12))
		p.bola(m + Vector3(0.255, 0.31, z + 0.16), Vector3(0.018, 0.018, 0.018), Color("d9a92c"), 4, 8)
	_perabot("Television_01", m + Vector3(0, 0.58, -0.15), PI / 2)
	_termos(m + Vector3(0, 0.58, 0.45), Color("b3261e"))
	_perabot("potted_plant_04", m + Vector3(0, 0.58, 0.66), 0.0, 0.7)
	# lemari dua pintu di sudut kanan belakang
	var l := Vector3(_w / 2 - 0.68, 0, blk + 0.36)
	kayu.kotak(l + Vector3(0, 0.08, 0), Vector3(1.2, 1.92, 0.58), KAYU)
	kayu.kotak(l + Vector3(0, 2.0, 0.02), Vector3(1.32, 0.07, 0.68), KAYU.darkened(0.2))
	kayu.kotak(l + Vector3(0, 0, 0), Vector3(1.26, 0.1, 0.62), KAYU.darkened(0.2))
	for s: float in [-1, 1]:
		kayu.kotak(l + Vector3(s * 0.295, 0.52, 0.295), Vector3(0.56, 1.44, 0.02), KAYU.lightened(0.08))
		kayu.kotak(l + Vector3(s * 0.295, 0.62, 0.31), Vector3(0.38, 1.22, 0.015), KAYU.darkened(0.12))
		kayu.kotak(l + Vector3(s * 0.295, 0.13, 0.295), Vector3(0.56, 0.35, 0.02), KAYU.lightened(0.08))
		p.batang(l + Vector3(s * 0.06, 1.1, 0.325), l + Vector3(s * 0.06, 1.28, 0.325), 0.022, Color("d9a92c"), 6)
		p.bola(l + Vector3(s * 0.295, 0.31, 0.315), Vector3(0.02, 0.02, 0.02), Color("d9a92c"), 4, 8)
	p.kotak(l + Vector3(-0.2, 2.07, 0), Vector3(0.6, 0.28, 0.4), Color("a9804f"))  # kardus di atas lemari
	p.kotak(l + Vector3(-0.2, 2.351, 0), Vector3(0.6, 0.004, 0.06), Color("d8c08a"))
	# tikar pandan dan sajadah
	var t := Vector3(0.1, 0.012, blk + 2.75)
	p.kotak(t, Vector3(2.0, 0.012, 1.45), Color("d3a95c"))
	for i in 13:
		p.kotak(t + Vector3(0, 0.001, -0.63 + i * 0.105), Vector3(1.96, 0.013, 0.03), Color("bd8f45"))
	for s: float in [-1, 1]:
		p.kotak(t + Vector3(0, 0.002, s * 0.7), Vector3(2.0, 0.013, 0.05), Color("3c5a35"))
		p.kotak(t + Vector3(s * 0.975, 0.002, 0), Vector3(0.05, 0.013, 1.45), Color("3c5a35"))
	_sajadah(Vector3(_w / 2 - 0.62, 0.012, blk + 1.75))
	# dapur kecil di dinding kanan: galon, rak piring, magic com
	var d := Vector3(_w / 2 - 0.27, 0, -1.55)
	kayu.kotak(d, Vector3(0.44, 0.72, 1.0), Color("cfae86"))
	p.kotak(d + Vector3(0, 0.72, 0), Vector3(0.48, 0.04, 1.04), Color("e9e4da"))
	p.silinder(d + Vector3(0, 0.76, 0.24), d + Vector3(0, 0.98, 0.24), 0.15, 0.16, Color("f0eee8"), 18)
	p.bola(d + Vector3(0, 0.98, 0.24), Vector3(0.155, 0.06, 0.155), Color("d9482b"), 6, 16)
	for i in 5:
		p.silinder(d + Vector3(-0.02, 0.86, -0.3 + i * 0.05), d + Vector3(-0.02, 0.86, -0.29 + i * 0.05), 0.1, 0.1, Color("f4f2ec"), 14)
	p.kotak(d + Vector3(-0.02, 0.76, -0.2), Vector3(0.26, 0.05, 0.36), Color("3d8fb8"))
	var g := Vector3(_w / 2 - 0.3, 0, -0.75)
	p.silinder(g, g + Vector3(0, 0.36, 0), 0.13, 0.13, Color("eceae4"), 16)
	_p("bening").silinder(g + Vector3(0, 0.36, 0), g + Vector3(0, 0.72, 0), 0.135, 0.135, Color(0.35, 0.65, 0.95, 0.55), 16)
	# jam, kalender, gantungan baju, kipas dinding
	_perabot("wall_clock", Vector3(0.55, 1.95, blk + 0.07), 0.0)
	_kalender(Vector3(-0.35, 1.35, blk + 0.06))
	for i in 4:
		var k := Vector3(_w / 2 - 0.06, 1.75, blk + 2.75 + i * 0.22)
		p.kotak(k, Vector3(0.05, 0.04, 0.04), KAYU)
		if i != 2:
			p.kotak(k + Vector3(-0.06, -0.62, 0), Vector3(0.09, 0.62, 0.19), [Color("2b3a55"), Color("a4492c"), BESI, Color("5f8f86")][i])
	var f := Vector3(kiri + 0.05, 2.15, blk + 3.35)
	p.batang(f, f + Vector3(0.22, 0, 0), 0.05, Color("e9e9e4"), 8)
	p.silinder(f + Vector3(0.2, 0, 0), f + Vector3(0.24, 0, 0), 0.21, 0.21, Color(0.86, 0.87, 0.86), 20)
	for i in 3:
		p.kotak(f + Vector3(0.25, 0, 0), Vector3(0.01, 0.17, 0.1), Color("4a7fb0"), Basis(Vector3.RIGHT, TAU * i / 3))
	# bohlam
	p.batang(Vector3(0, TINGGI, blk / 2), Vector3(0, TINGGI - 0.3, blk / 2), 0.012, BESI, 3)
	_p("nyala").bola(Vector3(0, TINGGI - 0.36, blk / 2), Vector3(0.055, 0.075, 0.055), Color("fff0cc"), 8, 12)
	_lampu(Vector3(0, TINGGI - 0.5, blk / 2), 6.5, 1.35, Color("ffdfb0"))
	_tirai(Lahan.JENDELA)
	var sinar := StandardMaterial3D.new()
	sinar.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sinar.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sinar.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sinar.albedo_color = Color(1.0, 0.72, 0.36, 0.42)
	var c := Perakit.new()
	for i in 2:
		for k in 3:
			var a := Vector3(-1.25 + i * 0.52 + k * 0.17, 0.035, -1.15 - k * 0.5)
			c.segi4(a + Vector3(0.15, 0, -0.44), a + Vector3(0.61, 0, -0.44), a + Vector3(0.46, 0, 0), a)
	_sinar.mesh = c.mesh(sinar)
	_sinar.cast_shadow = SHADOW_OFF
	add_child(_sinar)

func _termos(o: Vector3, warna: Color) -> void:
	var p := _p("polos")
	p.silinder(o, o + Vector3(0, 0.27, 0), 0.06, 0.06, warna, 14)
	p.silinder(o + Vector3(0, 0.27, 0), o + Vector3(0, 0.33, 0), 0.05, 0.04, Color("e8e4d8"), 14)

func _kalender(o: Vector3) -> void:
	var p := _p("polos")
	p.kotak(o, Vector3(0.4, 0.58, 0.015), Color("f6f3ea"))
	p.kotak(o + Vector3(0, 0.36, 0.005), Vector3(0.36, 0.19, 0.012), Color("4f8a6a"))
	p.kotak(o + Vector3(0, 0.36, 0.008), Vector3(0.36, 0.06, 0.012), Color("d9b46a"))
	for i in 28:
		p.kotak(o + Vector3(-0.15 + (i % 7) * 0.05, 0.25 - (i / 7) * 0.06, 0.007), Vector3(0.025, 0.022, 0.004), Color("c33a2c") if i % 7 == 0 else Color("44484c"))

## Sajadah hijau dengan lengkung mihrab, digambar sendiri.
func _sajadah(o: Vector3) -> void:
	var p := _p("polos")
	p.kotak(o, Vector3(0.72, 0.012, 1.2), Color("1f5a3c"))
	for s: float in [-1, 1]:
		p.kotak(o + Vector3(s * 0.32, 0.001, 0), Vector3(0.03, 0.013, 1.12), Color("c9a24a"))
		p.kotak(o + Vector3(0, 0.001, s * 0.55), Vector3(0.67, 0.013, 0.03), Color("c9a24a"))
		p.kotak(o + Vector3(s * 0.17, 0.002, 0.12), Vector3(0.05, 0.013, 0.62), Color("e6d3a0"))
		p.kotak(o + Vector3(s * 0.085, 0.002, -0.27), Vector3(0.05, 0.013, 0.28), Color("e6d3a0"), Basis(Vector3.UP, s * PI / 4))
		for i in 12:
			p.kotak(o + Vector3(-0.33 + i * 0.06, 0, s * 0.63), Vector3(0.012, 0.006, 0.07), Color("e6d3a0"))
	p.kotak(o + Vector3(0, 0.002, 0.1), Vector3(0.12, 0.013, 0.12), Color("c9a24a"), Basis(Vector3.UP, PI / 4))

## Gorden biru di kiri kanan jendela, bergelombang.
func _tirai(x: float) -> void:
	var p := _p("polos")
	p.batang(Vector3(x - 0.95, 2.22, -0.36), Vector3(x + 0.95, 2.22, -0.36), 0.03, KAYU.darkened(0.2), 8)
	for s: float in [-1, 1]:
		for i in 6:
			p.silinder(Vector3(x + s * (0.88 - i * 0.065), 0.75, -0.36 + (i % 2) * 0.025), Vector3(x + s * (0.88 - i * 0.065), 2.2, -0.36 + (i % 2) * 0.025), 0.045, 0.04, Color("2f6fa8") if i % 2 else Color("3b82bf"), 8)

func _perabot(nama: String, p: Vector3, putar: float, skala := 1.0) -> void:
	_kota._perabot(nama, p, putar, skala, self)

## Dinding muka kontrakan setebal `tebal`: satu lubang pintu, satu lubang jendela. Dipakai dari dalam dan luar.
func _muka(pintu: float, tinggi: float, cat: Color, z: float, tebal: float) -> void:
	Ruang.dinding_muka(_p("dinding"), Vector3(0, 0, z), _w, pintu, Lahan.JENDELA, tinggi, cat, tebal)
	var k := _p("kayu")
	k.kotak(Vector3(Lahan.JENDELA, 0.86, z), Vector3(1.5, 0.05, tebal + 0.12), KAYU)
	_daun.position = Vector3(pintu + 0.45, 0, z - 0.02)
	add_child(_daun)
	var d := Perakit.new()
	d.kotak(Vector3(-0.45, 0.02, 0), Vector3(0.88, 2.05, 0.05), KAYU)
	for y: float in [0.18, 0.82, 1.46]:
		for s: float in [-1, 1]:
			d.kotak(Vector3(-0.45, y, s * 0.028), Vector3(0.62, 0.5, 0.01), KAYU.darkened(0.18))
			d.kotak(Vector3(-0.45, y + 0.05, s * 0.034), Vector3(0.52, 0.4, 0.01), KAYU.lightened(0.08))
	_daun.add_child(d.jadi(_kota.bahan["kayu"]))
	var g := Perakit.new()
	for s: float in [-1, 1]:
		g.batang(Vector3(-0.8, 1.02, s * 0.06), Vector3(-0.7, 1.02, s * 0.06), 0.025, Color("c9ccce"), 6)
		g.kotak(Vector3(-0.8, 0.94, s * 0.03), Vector3(0.05, 0.18, 0.01), Color("c9ccce"))
	_daun.add_child(g.jadi())

static func dinding_muka(p: Perakit, o: Vector3, w: float, pintu: float, jendela: float, tinggi: float, cat: Color, tebal: float) -> void:
	var a := -w / 2
	var lubang := [[jendela - 0.7, jendela + 0.7, 0.9, 2.1], [pintu - 0.45, pintu + 0.45, 0.0, 2.1]]
	if pintu < jendela:
		lubang.reverse()
	for l: Array in lubang:
		p.kotak(o + Vector3((a + l[0]) / 2, 0, 0), Vector3(l[0] - a, tinggi, tebal), cat)
		var x: float = (l[0] + l[1]) / 2
		p.kotak(o + Vector3(x, l[3], 0), Vector3(l[1] - l[0], tinggi - l[3], tebal), cat)
		if l[2] > 0:
			p.kotak(o + Vector3(x, 0, 0), Vector3(l[1] - l[0], l[2], tebal), cat)
		a = l[1]
	p.kotak(o + Vector3((a + w / 2) / 2, 0, 0), Vector3(w / 2 - a, tinggi, tebal), cat)
