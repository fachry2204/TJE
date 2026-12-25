class_name Jajanan
extends RefCounted
## Gerobak kaki lima, warung Mpok Leha, dan parkiran motor di trotoar ruko.
## Satu tempat digabung per bahan. Koordinat lokal: y dari tanah, z positif = ke arah jalan.

const ALU := Color("b4babd")
const BESI := Color("3b3e42")
const LEHER := 1.02  ## tinggi meja gerobak
const BARANG := ["d9482b", "e6b533", "3d8fb8", "f0ece1", "5ba363", "7a4b9a"]

var _kota: Kota
var _o := Vector3.ZERO
var _isi: Dictionary = {}

func _init(kota: Kota) -> void:
	_kota = kota
	_gerobak(960, "bubur", "BUBUR AYAM", Color("b3362b"), "warga2")
	_gerobak(1290, "esteh", "ES TEH", Color("2f7d4f"), "warga3")
	_gerobak(1410, "gorengan", "GORENGAN", Color("2f63a0"), "warga1")
	_warung()
	_parkir(692, 4, 272, [0, 4, 1, 5])
	_parkir(1075, 3, 272, [1, 3, 0])
	_parkir(2212, 5, 272, [2, 0, 3, 4, 1])
	_parkir(2560, 4, 220, [1, 0, 5, 2])
	for d: Array in [[3176, 50, 0], [3180, 100, 2], [3418, 170, 4], [3444, 170, 3]]:
		_kota._kendaraan(Armada.motor(d[2], false), d[0], d[1], PI / 2 + 0.15)
	_pasang()

func _p(bahan: String) -> Perakit:
	if not _isi.has(bahan):
		_isi[bahan] = Perakit.new()
	var p: Perakit = _isi[bahan]
	p.ubah = Transform3D(Basis.IDENTITY, _o)
	return p

func _pasang() -> void:
	for b: String in _isi:
		_kota.pasang(_isi[b], _kota.bahan[b], b not in ["bening", "nyala"])
	_isi.clear()

func _tulis(isi: String, p: Vector3, w: float, h: float, warna: Color) -> void:
	_kota._tulis(isi, _o + p, w, h, warna)

## Foto makanan di spanduk, dari gambar menu yang sama dengan di layar beli.
func _foto(menu: String, p: Vector3, besar: float) -> void:
	var s := Sprite3D.new()
	s.texture = load("res://aset/gambar/menu_%s.png" % menu)
	s.pixel_size = besar / 128
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = true
	s.double_sided = false
	s.position = _o + p
	_kota.add_child(s)

## Rangka siku di dua belas rusuk kotak; dipakai etalase, meja, dan lemari es.
func _rangka(a: Vector3, b: Vector3, tebal: float, warna: Color) -> void:
	var p := _p("bingkai")
	for y: float in [a.y, b.y]:
		for z: float in [a.z, b.z]:
			p.batang(Vector3(a.x, y, z), Vector3(b.x, y, z), tebal, warna)
		for x: float in [a.x, b.x]:
			p.batang(Vector3(x, y, a.z), Vector3(x, y, b.z), tebal, warna)
	for x: float in [a.x, b.x]:
		for z: float in [a.z, b.z]:
			p.batang(Vector3(x, a.y, z), Vector3(x, b.y, z), tebal, warna)

func _etalase(a: Vector3, b: Vector3) -> void:
	_rangka(a, b, 0.03, ALU)
	_p("bening").kotak(Vector3((a.x + b.x) / 2, a.y, (a.z + b.z) / 2), b - a, Color(0.8, 0.93, 0.98, 0.16))

func _roda(c: Vector3, r: float) -> void:
	var p := _p("bingkai")
	const N := 16
	for i in N:
		var a := Vector3(cos(TAU * i / N), sin(TAU * i / N), 0)
		var b := Vector3(cos(TAU * (i + 1) / N), sin(TAU * (i + 1) / N), 0)
		p.batang(c + a * r, c + b * r, 0.06, Color("1b1c1e"), 6)
		p.batang(c + a * (r - 0.045), c + b * (r - 0.045), 0.03, ALU)
		if i % 2:
			p.batang(c, c + a * (r - 0.04), 0.009, ALU, 3)
	p.silinder(c - Vector3(0, 0, 0.05), c + Vector3(0, 0, 0.05), 0.035, 0.035, BESI, 8)

## Payung pasar: delapan bidang dua warna, rumbai, rangka, dan tiang.
func _payung(kaki: Vector3, r: float, a: Color, b: Color) -> void:
	var p := _p("polos")
	var puncak := kaki + Vector3(0, 2.62, 0)
	_kota.teduhi(_o + kaki + Vector3(-r * 0.85, 0, -r * 0.85), _o + kaki + Vector3(r * 0.85, 2.1, r * 0.85))
	p.batang(kaki, puncak, 0.04, ALU, 8)
	p.bola(puncak, Vector3(0.05, 0.06, 0.05), a.darkened(0.3))
	for i in 8:
		var u := Vector3(cos(TAU * i / 8), 0, sin(TAU * i / 8))
		var v := Vector3(cos(TAU * (i + 1) / 8), 0, sin(TAU * (i + 1) / 8))
		var w := a if i % 2 else b
		var tengah := puncak - Vector3(0, 0.2, 0)
		var tepi := puncak - Vector3(0, 0.52, 0)
		var turun := Vector3(0, -0.13, 0)
		for s: Array in [[puncak, puncak, tengah + v * r * 0.55, tengah + u * r * 0.55], [tengah + u * r * 0.55, tengah + v * r * 0.55, tepi + v * r, tepi + u * r],
				[tepi + u * r, tepi + v * r, tepi + turun + v * r, tepi + turun + u * r]]:
			p.segi4(s[1], s[0], s[3], s[2], w)
			p.segi4(s[0], s[1], s[2], s[3], w.darkened(0.3))
		p.batang(tengah + u * r * 0.55, kaki + Vector3(0, 1.95, 0), 0.012, ALU, 3)

func _bangku(p0: Vector3, warna: Color) -> void:
	var p := _p("polos")
	for x: float in [-1, 1]:
		for z: float in [-1, 1]:
			p.batang(p0 + Vector3(x * 0.15, 0, z * 0.15), p0 + Vector3(x * 0.11, 0.4, z * 0.11), 0.05, warna.darkened(0.12))
	p.kotak(p0 + Vector3(0, 0.38, 0), Vector3(0.29, 0.05, 0.29), warna)
	p.silinder(p0 + Vector3(0, 0.43, 0), p0 + Vector3(0, 0.434, 0), 0.03, 0.03, warna.darkened(0.6), 8)

func _elpiji(p0: Vector3) -> void:
	var p := _p("bingkai")
	var hijau := Color("6fae3e")
	p.silinder(p0, p0 + Vector3(0, 0.05, 0), 0.1, 0.1, hijau.darkened(0.3), 10)
	p.bola(p0 + Vector3(0, 0.19, 0), Vector3(0.14, 0.15, 0.14), hijau, 6, 12)
	p.silinder(p0 + Vector3(0, 0.33, 0), p0 + Vector3(0, 0.39, 0), 0.08, 0.08, hijau, 10)

func _toples(p0: Vector3, isi: Color, tutup := Color("b3261e")) -> void:
	_p("polos").silinder(p0 + Vector3(0, 0.01, 0), p0 + Vector3(0, 0.19, 0), 0.09, 0.09, isi, 10)
	_p("bening").silinder(p0, p0 + Vector3(0, 0.27, 0), 0.105, 0.105, Color(0.85, 0.95, 1, 0.25), 12)
	_p("polos").silinder(p0 + Vector3(0, 0.27, 0), p0 + Vector3(0, 0.32, 0), 0.11, 0.1, tutup, 12)

func _botol(p0: Vector3, warna: Color, t := 0.24) -> void:
	var p := _p("bingkai")
	p.silinder(p0, p0 + Vector3(0, t * 0.65, 0), 0.032, 0.032, warna, 7)
	p.silinder(p0 + Vector3(0, t * 0.65, 0), p0 + Vector3(0, t * 0.9, 0), 0.032, 0.012, warna, 7)
	p.silinder(p0 + Vector3(0, t * 0.9, 0), p0 + Vector3(0, t, 0), 0.015, 0.015, Color("e8e4da"), 6)

func _panci(p0: Vector3, r: float, t: float) -> void:
	var p := _p("bingkai")
	p.silinder(p0, p0 + Vector3(0, t, 0), r, r, ALU, 16)
	p.silinder(p0 + Vector3(0, t, 0), p0 + Vector3(0, t + 0.05, 0), r * 1.04, r * 0.4, ALU.lightened(0.15), 16)
	p.bola(p0 + Vector3(0, t + 0.07, 0), Vector3(0.025, 0.025, 0.025), BESI, 4, 6)
	for s: float in [-1, 1]:
		p.batang(p0 + Vector3(s * (r + 0.04), t * 0.75, -0.05), p0 + Vector3(s * (r + 0.04), t * 0.75, 0.05), 0.02, BESI)

func _mangkuk(p0: Vector3, n: int, warna: Color) -> void:
	for i in n:
		_p("bingkai").silinder(p0 + Vector3(0, i * 0.028, 0), p0 + Vector3(0, i * 0.028 + 0.05, 0), 0.045, 0.085, warna if i % 2 else warna.lightened(0.3), 12)

## Baki berisi gorengan atau lauk yang bertumpuk tidak rapi.
func _baki(p0: Vector3, ukuran: Vector2, warna: Color, banyak: int) -> void:
	_p("bingkai").kotak(p0, Vector3(ukuran.x, 0.025, ukuran.y), ALU)
	var r := _kota._acak
	for i in banyak:
		var c := warna.lightened(r.randf() * 0.22).darkened(r.randf() * 0.15)
		_p("polos").bola(p0 + Vector3(r.randf_range(-0.4, 0.4) * ukuran.x, 0.045 + 0.075 * i / banyak, r.randf_range(-0.36, 0.36) * ukuran.y), Vector3(r.randf_range(0.035, 0.06), 0.022, r.randf_range(0.025, 0.045)), c, 4, 7)

func _gerobak(x: float, jenis: String, nama: String, cat: Color, penjual: String) -> void:
	_o = Kota.di(x, 281, 0.15)
	var p := _p("polos")
	var besi := _p("bingkai")
	# badan: papan bercat di dalam rangka aluminium, sedikit terangkat di atas roda
	p.kotak(Vector3(0, 0.46, 0), Vector3(1.66, 0.52, 0.66), cat)
	p.kotak(Vector3(0, 0.46, 0), Vector3(1.67, 0.1, 0.67), Color("e6dcc2"))
	_rangka(Vector3(-0.85, 0.44, -0.35), Vector3(0.85, 1.0, 0.35), 0.045, ALU)
	_p("kayu").kotak(Vector3(0, LEHER - 0.04, 0), Vector3(1.86, 0.045, 0.82), Color("c9a77c"))
	_tulis(nama, Vector3(0, 0.77, 0.345), 1.35, 0.25, Color("ffeebc"))
	for z: float in [-0.42, 0.42]:
		_roda(Vector3(-0.45, 0.31, z), 0.31)
		besi.batang(Vector3(0.75, 0, z * 0.8), Vector3(0.75, 0.46, z * 0.8), 0.045, BESI)
		besi.batang(Vector3(0.85, 0.86, z * 0.75), Vector3(1.2, 0.93, z * 0.75), 0.035, BESI, 6)
	besi.batang(Vector3(-0.45, 0.31, -0.42), Vector3(-0.45, 0.31, 0.42), 0.04, BESI, 6)
	besi.batang(Vector3(1.2, 0.93, -0.32), Vector3(1.2, 0.93, 0.32), 0.035, BESI, 6)
	# lap dan kantong plastik di gagang
	p.kotak(Vector3(1.2, 0.62, 0.1), Vector3(0.03, 0.32, 0.2), Color("d8d2c0"))
	p.bola(Vector3(1.2, 0.72, -0.18), Vector3(0.07, 0.16, 0.09), Color("c23a34"), 5, 8)
	var m := LEHER
	match jenis:
		"bubur":
			_etalase(Vector3(-0.82, m, -0.3), Vector3(-0.05, m + 0.55, 0.32))
			_mangkuk(Vector3(-0.68, m, 0.15), 8, Color("d9e4ea"))
			_mangkuk(Vector3(-0.47, m, 0.15), 6, Color("d9e4ea"))
			for i in 4: # cakwe, ayam suwir, seledri, kacang
				_toples(Vector3(-0.7 + i * 0.18, m, -0.12), Color(["c98a3c", "d8b27a", "4f8a3a", "a8672f"][i]), ALU)
			_panci(Vector3(0.27, m, 0), 0.24, 0.32)
			p.silinder(Vector3(0.68, m, -0.12), Vector3(0.68, m + 0.42, -0.12), 0.15, 0.15, Color("c8322a"), 12)  # kaleng kerupuk
			p.kotak(Vector3(0.68, m + 0.1, 0.02), Vector3(0.18, 0.2, 0.02), Color("f3e2a8"))
			for i in 3:
				_botol(Vector3(0.58 + i * 0.09, m, 0.28), Color(["3a1c12", "c4301f", "3a1c12"][i]))
			_payung(Vector3(0.05, 0, -0.38), 1.3, Color("b5433a"), Color("c9615a"))
			for s: float in [-1.15, -1.55]:
				_bangku(Vector3(s, 0, 0.3), Color("2f6fb5"))
		"esteh":
			for i in 2: # teko kaca besar berkeran
				var c := Vector3(-0.55 + i * 0.42, m, 0.05)
				besi.silinder(c, c + Vector3(0, 0.12, 0), 0.15, 0.13, BESI, 12)
				p.silinder(c + Vector3(0, 0.13, 0), c + Vector3(0, 0.45 - i * 0.08, 0), 0.145, 0.145, Color("9a4a17") if i == 0 else Color("d9a032"), 14)
				_p("bening").silinder(c + Vector3(0, 0.12, 0), c + Vector3(0, 0.55, 0), 0.16, 0.16, Color(0.85, 0.95, 1, 0.25), 14)
				p.silinder(c + Vector3(0, 0.55, 0), c + Vector3(0, 0.6, 0), 0.165, 0.15, Color("2f7d4f"), 14)
				besi.batang(c + Vector3(0, 0.18, 0.14), c + Vector3(0, 0.18, 0.24), 0.03, ALU, 6)
			for i in 3: # gelas plastik bertumpuk
				p.silinder(Vector3(0.25 + i * 0.12, m, 0.22), Vector3(0.25 + i * 0.12, m + 0.42 - i * 0.07, 0.22), 0.04, 0.05, Color("dfe9ea"), 10)
			p.kotak(Vector3(0.55, m, -0.1), Vector3(0.55, 0.34, 0.36), Color("d8463a"))  # termos es
			p.kotak(Vector3(0.55, m + 0.34, -0.1), Vector3(0.58, 0.07, 0.39), Color("f0eee8"))
			for i in 5:
				p.bola(Vector3(0.62 + (i % 3) * 0.08, m + 0.03 + (i / 3) * 0.05, 0.27), Vector3(0.036, 0.034, 0.036), Color("b9c43c"), 5, 8)
			_payung(Vector3(0.18, 0, -0.38), 1.3, Color("3f7f5c"), Color("d9d5c4"))
			_krat(Vector3(-1.2, 0, 0.1), Color("b8352c"))
		"gorengan":
			_etalase(Vector3(-0.84, m, -0.3), Vector3(0.12, m + 0.5, 0.34))
			for i in 3:
				_baki(Vector3(-0.68 + i * 0.32, m, 0.03), Vector2(0.29, 0.56), Color(["b8702a", "c98d42", "a8581f"][i]), 34)
			_baki(Vector3(-0.36, m + 0.27, 0.0), Vector2(0.9, 0.34), Color("bd7a30"), 30)
			besi.kotak(Vector3(0.5, m, 0), Vector3(0.5, 0.12, 0.45), BESI)
			besi.silinder(Vector3(0.5, m + 0.13, 0), Vector3(0.5, m + 0.24, 0), 0.13, 0.29, Color("2a2b2d"), 16)  # wajan dan minyaknya
			p.silinder(Vector3(0.5, m + 0.235, 0), Vector3(0.5, m + 0.243, 0), 0.26, 0.26, Color("a86a1c"), 16)
			for i in 6:
				p.bola(Vector3(0.5 + cos(i * 1.05) * 0.15, m + 0.25, sin(i * 1.05) * 0.15), Vector3(0.05, 0.02, 0.035), Color("d9a24a"), 4, 7)
			besi.batang(Vector3(0.6, m + 0.26, 0.1), Vector3(0.86, m + 0.46, 0.3), 0.018, ALU)
			_elpiji(Vector3(1.0, 0, -0.1))
			# atap terpal kecil dan spanduk
			for sx: float in [-0.82, 0.82]:
				for z: float in [-0.33, 0.36]:
					besi.batang(Vector3(sx, m, z), Vector3(sx, 2.25 - z * 0.25, z), 0.035, ALU)
			_terpal(Vector3(-1.0, 2.38, -0.55), Vector3(1.0, 2.12, 0.62), Color("2f63a0"), Color("2f63a0"))
			p.kotak(Vector3(0, 1.8, 0.38), Vector3(1.66, 0.34, 0.012), Color("efe6cf"))
			_tulis("BAKWAN  TEMPE  PISANG", Vector3(-0.17, 1.97, 0.39), 1.15, 0.2, Color("a3271f"))
			_foto("gorengan", Vector3(0.62, 1.97, 0.395), 0.3)
			_bangku(Vector3(-1.2, 0, 0.25), Color("c23a34"))
	# ember cuci
	p.silinder(Vector3(1.05, 0, 0.28), Vector3(1.05, 0.27, 0.28), 0.12, 0.16, Color("3b6fa8"), 12)
	p.silinder(Vector3(1.05, 0.2, 0.28), Vector3(1.05, 0.272, 0.28), 0.14, 0.145, Color("8fa6ad"), 12)
	var o := Orang.new(penjual)
	o.position = _o + Vector3(-0.1, 0, -0.68)
	_kota.add_child(o)

## Terpal miring dengan rumbai: `a` pojok belakang atas, `b` pojok depan bawah.
func _terpal(a: Vector3, b: Vector3, w1: Color, w2: Color) -> void:
	var p := _p("polos")
	_kota.teduhi(_o + Vector3(a.x, 0, a.z), _o + b)
	var n := maxi(4, int((b.x - a.x) / 0.32))
	for i in n:
		var x0 := lerpf(a.x, b.x, float(i) / n)
		var x1 := lerpf(a.x, b.x, float(i + 1) / n)
		var w := w1 if i % 2 else w2
		var lama := [Vector3(x0, a.y, a.z), Vector3(x1, a.y, a.z)]
		for k in range(1, 5): # kainnya melendut di antara rangka
			var t := k / 4.0
			var y := lerpf(a.y, b.y, t) - 0.09 * sin(t * PI)
			var kini := [Vector3(x0, y, lerpf(a.z, b.z, t)), Vector3(x1, y, lerpf(a.z, b.z, t))]
			p.segi4(lama[0], lama[1], kini[1], kini[0], w)
			p.segi4(lama[1], lama[0], kini[0], kini[1], w.darkened(0.3))
			lama = kini
		var bawah := Vector3(0, -0.2 - 0.05 * (i % 2), 0)
		p.segi4(lama[0], lama[1], lama[1] + bawah, lama[0] + bawah, w)
		p.segi4(lama[1], lama[0], lama[0] + bawah, lama[1] + bawah, w.darkened(0.3))

func _krat(p0: Vector3, warna: Color) -> void:
	var p := _p("polos")
	for r in 2:
		var q := p0 + Vector3(0, r * 0.31, 0)
		for y: float in [0.0, 0.1, 0.2]:
			for s: float in [-1, 1]:
				p.kotak(q + Vector3(0, y, s * 0.15), Vector3(0.44, 0.07, 0.02), warna)
				p.kotak(q + Vector3(s * 0.21, y, 0), Vector3(0.02, 0.07, 0.3), warna)
		for i in 8:
			_botol(q + Vector3(-0.15 + (i % 4) * 0.1, 0.02, -0.06 + (i / 4) * 0.12), Color("2f4a33") if i % 3 else Color("5a2a18"), 0.28)

func _warung() -> void:
	_o = Kota.di(1735, 268, 0.15)
	var p := _p("polos")
	var kayu := _p("kayu")
	var besi := _p("bingkai")
	var tua := Color("a07850")
	# tiang, dinding papan belakang, dan rangka atap
	for x: float in [-2.2, 0.0, 2.2]:
		if x != 0.0:
			kayu.kotak(Vector3(x, 0, 0.78), Vector3(0.09, 2.3, 0.09), tua)
		kayu.batang(Vector3(x, 2.88, -0.75), Vector3(x, 2.3, 0.95), 0.07, tua)
	kayu.batang(Vector3(-2.3, 2.34, 0.78), Vector3(2.3, 2.34, 0.78), 0.07, tua)
	kayu.kotak(Vector3(0, 0, -0.75), Vector3(4.4, 2.8, 0.06), tua.darkened(0.25))
	_terpal(Vector3(-2.45, 2.98, -0.85), Vector3(2.45, 2.36, 1.2), Color("c9473a"), Color("ece3cd"))
	# meja papan dengan etalase lauk di kiri
	kayu.kotak(Vector3(-0.35, 0, 0.12), Vector3(3.4, 0.9, 0.62), Color("b98d5e"))
	kayu.kotak(Vector3(-0.35, 0.9, 0.12), Vector3(3.56, 0.05, 0.76), Color("e0c398"))
	var m := 0.95
	_etalase(Vector3(-1.98, m, -0.12), Vector3(-0.72, m + 0.6, 0.44))
	for r in 2:
		if r:
			_p("bening").kotak(Vector3(-1.35, m + 0.3, 0.16), Vector3(1.24, 0.01, 0.54), Color(0.8, 0.95, 1, 0.3))
		for i in 4:
			_baki(Vector3(-1.81 + i * 0.31, m + r * 0.31, 0.16), Vector2(0.27, 0.42), Color([["8a4a1f", "c4622a", "4d7a35", "d9a63a"], ["b8702a", "c98d42", "a8321f", "e3d3a8"]][r][i]), 16)
	for i in 5:
		_toples(Vector3(-0.5 + i * 0.25, m, 0.3), Color(["e7d3a1", "8a4b2a", "d8c9a0", "d9882a", "c43d2a"][i]))
	_mangkuk(Vector3(-0.45, m, 0.0), 7, Color("e4e6e2"))
	for i in 4:
		p.silinder(Vector3(-0.2 + i * 0.09, m, 0.0), Vector3(-0.2 + i * 0.09, m + 0.13, 0.0), 0.03, 0.036, Color("cfdadd"), 8)
	# kompor, ceret, dan termos
	besi.kotak(Vector3(0.62, m, 0.02), Vector3(0.46, 0.1, 0.34), ALU)
	besi.silinder(Vector3(0.62, m + 0.12, 0.02), Vector3(0.62, m + 0.29, 0.02), 0.14, 0.1, ALU.lightened(0.1), 14)
	besi.batang(Vector3(0.74, m + 0.19, 0.02), Vector3(0.88, m + 0.29, 0.02), 0.03, ALU, 6)
	for s: float in [-0.09, 0.09]:
		besi.batang(Vector3(0.62 + s, m + 0.28, 0.02), Vector3(0.62 + s * 0.6, m + 0.4, 0.02), 0.016, BESI)
	besi.batang(Vector3(0.56, m + 0.4, 0.02), Vector3(0.68, m + 0.4, 0.02), 0.02, BESI)
	for i in 2:
		var c := Vector3(0.98 + i * 0.2, m, 0.0)
		p.silinder(c, c + Vector3(0, 0.3, 0), 0.075, 0.075, Color(["b3362b", "2f63a0"][i]), 12)
		besi.silinder(c + Vector3(0, 0.3, 0), c + Vector3(0, 0.38, 0), 0.07, 0.04, ALU, 12)
	# rak belakang: mi instan, kaleng, botol kecap dan sirop
	for r in 3:
		var y := 1.25 + r * 0.4
		kayu.kotak(Vector3(-0.35, y, -0.58), Vector3(3.5, 0.035, 0.28), Color("c49a68"))
		for i in 26:
			var x := -2.02 + i * 0.134
			var w := Color(str(BARANG[(i / 3 + r * 2) % 6]))
			match (i / 3 + r) % 3:
				0: p.kotak(Vector3(x, y + 0.035, -0.55), Vector3(0.115, 0.17 + 0.05 * (i % 2), 0.12), w)
				1: _botol(Vector3(x, y + 0.035, -0.55), w.darkened(0.25), 0.29)
				2:
					besi.silinder(Vector3(x, y + 0.035, -0.55), Vector3(x, y + 0.17, -0.55), 0.05, 0.05, w, 9)
					besi.silinder(Vector3(x, y + 0.17, -0.55), Vector3(x, y + 0.18, -0.55), 0.05, 0.05, ALU, 9)
	# renteng sachet di bawah atap
	for i in 11:
		var x := -1.95 + i * 0.3
		if absf(x) < 0.2:
			continue
		for k in 5 + i % 2:
			p.kotak(Vector3(x, 2.13 - k * 0.105, 0.66), Vector3(0.11, 0.095, 0.012), Color(str(BARANG[i % 6])))
			p.kotak(Vector3(x, 2.155 - k * 0.105, 0.665), Vector3(0.112, 0.022, 0.012), Color("f0ece1"))
	# lemari es minuman di kanan
	p.kotak(Vector3(1.85, 0, -0.2), Vector3(0.68, 1.85, 0.6), Color("c9302a"))
	p.kotak(Vector3(1.85, 0.14, 0.1), Vector3(0.58, 1.42, 0.012), Color("e9eef0"))
	_p("nyala").kotak(Vector3(1.85, 1.6, 0.1), Vector3(0.6, 0.2, 0.02), Color("f7f3e4"))
	_tulis("MINUMAN DINGIN", Vector3(1.85, 1.7, 0.115), 0.52, 0.12, Color("b3261e"))
	for r in 4:
		besi.kotak(Vector3(1.85, 0.16 + r * 0.35, 0.17), Vector3(0.58, 0.015, 0.14), ALU)
		for i in 7:
			_botol(Vector3(1.62 + i * 0.077, 0.175 + r * 0.35, 0.17), Color(["c4301f", "3a1c12", "e08a2a", "3f8a45"][r]).lightened(0.12 * (i % 2)), 0.27)
	_etalase(Vector3(1.55, 0.13, 0.1), Vector3(2.15, 1.57, 0.26))
	besi.batang(Vector3(1.6, 0.7, 0.29), Vector3(1.6, 1.1, 0.29), 0.025, BESI)
	# galon, elpiji, krat, bangku panjang
	for i in 2:
		_p("bingkai").silinder(Vector3(-2.02 + i * 0.32, 0, 0.62), Vector3(-2.02 + i * 0.32, 0.36, 0.62), 0.135, 0.135, Color("7fb2d6"), 14)
		_p("bingkai").silinder(Vector3(-2.02 + i * 0.32, 0.36, 0.62), Vector3(-2.02 + i * 0.32, 0.47, 0.62), 0.135, 0.04, Color("7fb2d6"), 14)
	_elpiji(Vector3(1.3, 0, 0.62))
	_krat(Vector3(-2.6, 0, 0.1), Color("c23a34"))
	kayu.kotak(Vector3(0.0, 0.42, 0.8), Vector3(2.0, 0.045, 0.26), Color("c49a68"))
	for x: float in [-0.85, 0.85]:
		for z: float in [0.7, 0.9]:
			kayu.kotak(Vector3(x, 0, z), Vector3(0.05, 0.42, 0.05), tua)
	# spanduk di muka meja dan lampu gantung
	p.kotak(Vector3(-0.2, 0.44, 0.44), Vector3(3.0, 0.42, 0.012), Color("d9b13a"))
	_tulis("WARUNG MPOK LEHA", Vector3(-0.2, 0.71, 0.455), 1.9, 0.2, Color("9a1b22"))
	_tulis("KOPI  •  NASI UDUK  •  ES JERUK", Vector3(-0.2, 0.52, 0.455), 1.8, 0.1, Color("3a2418"))
	_foto("nasi_uduk", Vector3(-1.47, 0.65, 0.46), 0.36)
	_foto("kopi_susu", Vector3(1.05, 0.65, 0.46), 0.36)
	besi.batang(Vector3(-0.3, 2.6, 0.2), Vector3(-0.3, 2.2, 0.2), 0.012, BESI, 3)
	_p("nyala").bola(Vector3(-0.3, 2.14, 0.2), Vector3(0.05, 0.065, 0.05), Color("fff2cf"), 6, 10)
	_kota.lampu_di(_o + Vector3(-0.3, 2.05, 0.6), 8)

## Sederet motor miring searah dengan garis petak, papan tarif, dan juru parkir di deret yang paling ramai.
func _parkir(x: float, n: int, y: float, jenis: Array) -> void:
	const JARAK := 31.0
	_o = Kota.di(x, y, 0.15)
	var p := _p("polos")
	for i in n + 1:
		p.kotak(Vector3((i - 0.5) * JARAK / Lahan.METER, 0, 0), Vector3(0.05, 0.008, 1.9), Color("c9c6ba"), Basis(Vector3.UP, 0.25))
	for i in n:
		_kota._kendaraan(Armada.motor(jenis[i], false), x + i * JARAK, y, PI / 2 + 0.25)
	if n < 5:
		return
	# kardus penutup jok, papan tarif, dan juru parkir
	p.kotak(Vector3(JARAK * 2 / Lahan.METER - 0.05, 0.84, 0.3), Vector3(0.36, 0.012, 0.62), Color("b58a57"), Basis(Vector3.UP, 0.4))
	var t := Vector3(n * JARAK / Lahan.METER, 0, -0.35)
	_p("bingkai").batang(t, t + Vector3(0, 1.9, 0), 0.05, ALU, 8)
	p.silinder(t, t + Vector3(0, 0.12, 0), 0.24, 0.2, Color("77756e"), 14)
	p.kotak(t + Vector3(0, 1.4, 0.03), Vector3(0.62, 0.62, 0.02), Color("1f56a0"))
	_tulis("P", t + Vector3(0, 1.84, 0.045), 0.4, 0.27, Color.WHITE)
	_tulis("MOTOR\nRp2.000", t + Vector3(0, 1.55, 0.045), 0.52, 0.22, Color.WHITE)
	var o := Orang.pemain(Tokoh.rapikan({"rompi": 1, "helm": 0}))
	o.position = _o + t + Vector3(0.1, 0, 0.75)
	_kota.add_child(o)
