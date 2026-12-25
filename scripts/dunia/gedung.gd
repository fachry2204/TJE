class_name Gedung
extends RefCounted
## Merakit gedung sungguhan dari data/gedung.json: dinding tebal, jendela masuk ke dalam, isi toko, rolling door.
## Koordinat lokal: x dari tengah, y dari tanah, z 0 = muka, negatif = ke dalam.

const M := 1.0 / Lahan.METER
const TEBAL := 0.24
const WARNA_BARANG := ["d9482b", "e6b533", "3d8fb8", "f0ece1", "5ba363", "e87f34", "7a4b9a", "2b3a55"]

var _kota: Kota
var _acak := RandomNumberGenerator.new()
var _isi: Dictionary = {}
var _ubah := Transform3D.IDENTITY

func _init(kota: Kota) -> void:
	_kota = kota
	_acak.seed = 58

func _p(bahan: String) -> Perakit:
	if not _isi.has(bahan):
		_isi[bahan] = Perakit.new()
	var p: Perakit = _isi[bahan]
	p.ubah = _ubah
	return p

## Semua gedung digabung per bahan, jadi satu deretan ruko cukup beberapa kali gambar.
func pasang(ulang := false) -> void:
	for nama: String in _isi:
		var i := _kota.pasang(_isi[nama], _kota.bahan[nama], nama != "bening")
		if ulang:
			for geser: float in [-100.0, 100.0]:
				var s := MeshInstance3D.new()
				s.mesh = i.mesh
				s.position.x = geser
				_kota.add_child(s)

func buat(g: Dictionary, ke_utara := false) -> void:
	var w: float = g["w"] * M
	var d: float = g["d"] * M
	_ubah = Transform3D(Basis(Vector3.UP, PI if ke_utara else 0.0), Kota.di(g["x"] + g["w"] / 2.0, g["muka"], 0.15))
	var cat := Color(str(g["cat"]))
	var lantai: int = g["lantai"]
	var dasar: float = g.get("dasar", 3.6)
	var t: float = g.get("tinggi", 3.15)
	var puncak := dasar + (lantai - 1) * t
	var dinding := _p("dinding")
	if lantai > 1:
		dinding.kotak(Vector3(0, dasar, -d / 2 - TEBAL / 2), Vector3(w, puncak - dasar, d - TEBAL), cat.darkened(0.12))
	for i in range(1, lantai):
		_tingkat(g, w, dasar + (i - 1) * t, t, i, cat)
	# lis atap, talang, dan isi atap
	dinding.kotak(Vector3(0, puncak, -d / 2), Vector3(w, 0.12, d), Color("8d8a83"))
	dinding.kotak(Vector3(0, puncak, -0.1), Vector3(w, 0.75, 0.2), cat)
	dinding.kotak(Vector3(0, puncak + 0.75, -0.1), Vector3(w + 0.06, 0.07, 0.3), Color("cfc9bb"))
	for s: float in [-1, 1]:
		dinding.kotak(Vector3(s * (w / 2 - 0.1), puncak, -d / 2), Vector3(0.2, 0.6, d), cat.darkened(0.08))
	if d > 5 and lantai < 5 and w < 9:
		var r := _acak.randf_range(-0.25, 0.25) * w
		_p("polos").kotak(Vector3(r, puncak, -d * 0.5), Vector3(1.3, 1.2, 1.3), Color("77736c"))
		_p("polos").silinder(Vector3(r, puncak + 1.2, -d * 0.5), Vector3(r, puncak + 2.5, -d * 0.5), 0.6, 0.6, Color(["2b62c4", "2f5fb0", "3a74d8"][_acak.randi() % 3]), 16)
	if g.has("inti"):
		dinding.kotak(Vector3(0, 0, 0.1), Vector3(w * 0.17, puncak + 1.4, 0.6), Color(str(g["inti"])))
		_p("dinding").limas(Vector3(-w / 2, puncak + 0.8, -d), Vector3(w / 2, puncak + 1.5, 0), 0.7, Color("8a3f2b"), Color("8a3f2b"))
	for i: int in g.get("strip", 0):
		dinding.kotak(Vector3((i + 0.5) / float(g["strip"]) * w - w / 2, 0, 0.35), Vector3(w * 0.034, puncak + 1.2, 0.9), Color(str(g["warna_strip"])))
	if g.has("rangka"):
		var k := Color(str(g["rangka"]))
		for i in g["jendela"] + 1:
			dinding.kotak(Vector3(lerpf(-w / 2 + 0.12, w / 2 - 0.12, float(i) / g["jendela"]), dasar, 0.06), Vector3(0.24, puncak - dasar + 0.75, 0.16), k)
		for i in lantai:
			dinding.kotak(Vector3(0, dasar + i * t - 0.05, 0.05), Vector3(w, 0.24, 0.14), k)
	_lantai_dasar(g, w, d, dasar, cat)
	if g.has("papan"):
		_papan(g["papan"], w, dasar + (g["papan"].get("lantai", 0) as float) * t)

func _tingkat(g: Dictionary, w: float, y: float, t: float, ke: int, cat: Color) -> void:
	var p := _p("dinding")
	var n: int = g["jendela"]
	if n == 0:
		p.kotak(Vector3(0, y, -TEBAL / 2), Vector3(w, t, TEBAL), cat)
		return
	var bidang := w / n
	var kaca: bool = g.get("kaca", false)
	var lj := bidang * 0.86 if kaca else minf(1.35, bidang * 0.62)
	var bawah := 0.35 if kaca else 0.95
	var atas := 2.65 if kaca else 2.3
	p.kotak(Vector3(0, y, -TEBAL / 2), Vector3(w, bawah, TEBAL), cat)
	p.kotak(Vector3(0, y + atas, -TEBAL / 2), Vector3(w, t - atas, TEBAL), cat)
	for i in n + 1:
		var a := -w / 2 if i == 0 else -w / 2 + (i - 0.5) * bidang + lj / 2
		var b := w / 2 if i == n else -w / 2 + (i + 0.5) * bidang - lj / 2
		p.kotak(Vector3((a + b) / 2, y + bawah, -TEBAL / 2), Vector3(b - a, atas - bawah, TEBAL), cat)
	if g.has("lis"):
		p.kotak(Vector3(0, y - 0.08, 0.05), Vector3(w, 0.18, 0.14), Color(str(g["lis"])))
	var f := _p("bingkai")
	var warna := Color("e6e4de") if not kaca else Color("dfe3e4")
	for i in n:
		var x := -w / 2 + (i + 0.5) * bidang
		var h := atas - bawah
		var tengah := Vector3(x, y + bawah, -TEBAL + 0.03)
		var balkon: bool = g.has("balkon") and i % int(g["balkon"]) == 1
		var c := _p("kaca_nyala" if _acak.randf() < 0.42 else "kaca")
		c.segi4(tengah + Vector3(-lj / 2, h, 0), tengah + Vector3(lj / 2, h, 0), tengah + Vector3(lj / 2, 0, 0), tengah + Vector3(-lj / 2, 0, 0))
		var kolom := maxi(2, roundi(lj / 0.95))
		for k in kolom + 1:
			f.kotak(tengah + Vector3(lerpf(-lj / 2 + 0.03, lj / 2 - 0.03, float(k) / kolom), 0, 0.03), Vector3(0.06, h, 0.06), warna)
		for v: float in ([0.0, h / 2, h - 0.06] if kaca else [0.0, h - 0.06]):
			f.kotak(tengah + Vector3(0, v, 0.03), Vector3(lj, 0.06, 0.06), warna)
		if not kaca:
			p.kotak(Vector3(x, y + bawah - 0.09, 0.05), Vector3(lj + 0.2, 0.09, 0.2), Color("d3cdbf"))
		if balkon:
			p.kotak(Vector3(x, y - 0.02, 0.5), Vector3(bidang * 0.9, 0.14, 1.0), Color("cfc6b4"))
			f.kotak(Vector3(x, y + 1.0, 0.97), Vector3(bidang * 0.9, 0.05, 0.05), Color("3a3d40"))
			for k in 6:
				f.kotak(Vector3(x + (k / 5.0 - 0.5) * bidang * 0.88, y + 0.1, 0.97), Vector3(0.03, 0.9, 0.03), Color("3a3d40"))
			if _acak.randf() < 0.5:
				for k in 3:
					_p("polos").kotak(Vector3(x - 0.5 + k * 0.42, y + 0.45, 0.8), Vector3(0.34, 0.62, 0.03), Color(str(WARNA_BARANG[_acak.randi() % 8])))
		elif g.has("ac") and i < int(g["ac"]) or (g.has("balkon") and _acak.randf() < 0.3):
			_ac(Vector3(x + lj * 0.5 + 0.55 if n < 5 else x, y + (0.9 if n < 5 else 0.05), 0.0))

func _ac(p: Vector3) -> void:
	var b := _p("polos")
	b.kotak(p + Vector3(0, 0, 0.27), Vector3(0.82, 0.56, 0.3), Color("dcdcd6"))
	b.silinder(p + Vector3(-0.13, 0.28, 0.41), p + Vector3(-0.13, 0.28, 0.43), 0.22, 0.22, Color("45484a"), 18)
	for i in 4:
		b.silinder(p + Vector3(-0.13, 0.28, 0.43), p + Vector3(-0.13, 0.28, 0.437), 0.2 - i * 0.05, 0.2 - i * 0.05, Color("8d9190") if i % 2 == 0 else Color("45484a"), 18)
	for s: float in [-0.3, 0.3]:
		b.kotak(p + Vector3(s, -0.06, 0.2), Vector3(0.05, 0.06, 0.42), Color("6d6a64"))
	b.batang(p + Vector3(0.36, 0.05, 0.12), p + Vector3(0.36, -0.85, 0.04), 0.035, Color("e4e0d4"))

func _papan(d: Dictionary, w: float, y: float) -> void:
	var latar := Color(str(d["latar"]))
	var lw := minf(w * 0.95, 7.5)
	var p := _p("papan")
	_p("polos").kotak(Vector3(0, y - 0.62, 0.18), Vector3(lw + 0.08, 1.16, 0.3), Color("3c3d40"))
	p.kotak(Vector3(0, y - 0.58, 0.2), Vector3(lw, 1.08, 0.3), latar)
	var pita: Array = d.get("pita", [])
	for i in pita.size():
		p.kotak(Vector3(0, y - 0.55 + i * 0.09, 0.205), Vector3(lw, 0.09, 0.3), Color(str(pita[i])))
	for s: float in [-0.3, 0.3]:
		_p("polos").batang(Vector3(s * lw, y + 0.5, 0.2), Vector3(s * lw, y + 0.62, 0.75), 0.04, Color("2c2d30"))
		_p("nyala").kotak(Vector3(s * lw, y + 0.56, 0.76), Vector3(0.3, 0.06, 0.14), Color("f4ecd8"))
	var logo := DataGame.teks("{%s}" % d["logo"]) if d.has("logo") else ""
	if d.has("logo"):  # logo atau nama di kiri, keterangan di kanan
		var k := Perakit.tulis(d["teks"], lw * 0.38, 0.3, Color(str(d["warna"])))
		k.transform = _ubah * Transform3D(Basis.IDENTITY, Vector3(lw * 0.27, y - 0.04, 0.36))
		_kota.add_child(k)
		if logo != "":
			var g := Sprite3D.new()
			g.texture = load(logo)
			g.pixel_size = minf(lw * 0.5 / g.texture.get_width(), 0.8 / g.texture.get_height())
			g.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			g.transform = _ubah * Transform3D(Basis.IDENTITY, Vector3(-lw * 0.21, y - 0.04, 0.36))
			_kota.add_child(g)
			return
	var isi := DataGame.teks("{%s}" % d["kunci"]) if d.has("kunci") else str(d["teks"])
	var l := Perakit.tulis(isi, lw * (0.45 if d.has("logo") else 0.9), 0.62, Color(str(d["warna"])))
	l.shaded = true
	l.transform = _ubah * Transform3D(Basis.IDENTITY, Vector3(-lw * 0.21 if d.has("logo") else 0.0, y + (0.1 if pita.size() else -0.04), 0.36))
	_kota.add_child(l)

## Satu kaus terpajang di dinding; merchandise memakai gambar kaus dari merek.json.
func _kaus(di: Vector3, i: int, merch: bool) -> void:
	var gelap := i % 6 in [0, 2, 3, 4]
	var warna := (Color("17181a") if gelap else Color("ece9e0")) if merch else Color(str(WARNA_BARANG[(i * 3) % 8]))
	var p := _p("polos")
	p.kotak(di, Vector3(0.5, 0.68, 0.05), warna)
	for s: float in [-1, 1]:
		p.kotak(di + Vector3(s * 0.3, 0.4, 0), Vector3(0.17, 0.27, 0.05), warna, Basis(Vector3.BACK, s * 0.45))
	var berkas := DataGame.teks("{kaus_%d}" % (i % 6 + 1)) if merch else ""
	if berkas != "":
		var g := Sprite3D.new()
		g.texture = load(berkas)
		g.pixel_size = minf(0.4 / g.texture.get_width(), 0.46 / g.texture.get_height())
		g.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		g.transform = _ubah * Transform3D(Basis.IDENTITY, di + Vector3(0, 0.36, 0.035))
		_kota.add_child(g)

func _lantai_dasar(g: Dictionary, w: float, d: float, h: float, cat: Color) -> void:
	var isi: String = g["isi"]
	var p := _p("dinding")
	if isi == "kosong":
		p.kotak(Vector3(0, 0, -d / 2), Vector3(w, h, d), cat.darkened(0.05))
		for i in int(w / 3.2):
			var x := (i + 0.5) * 3.2 - int(w / 3.2) * 1.6
			_p("kaca").kotak(Vector3(x, 0.3, 0.01), Vector3(2.2, 2.3, 0.04), Color.WHITE)
			for s: float in [-1.1, 0, 1.1]:
				_p("bingkai").kotak(Vector3(x + s, 0.3, 0.04), Vector3(0.07, 2.3, 0.06), Color("4a4d50"))
		return
	var dalam := 8.0 if isi == "showroom" else 3.4
	var isian := _p("polos")
	p.kotak(Vector3(0, 0, -(d + dalam) / 2), Vector3(w, h, d - dalam), cat.darkened(0.1))
	for s: float in [-1, 1]:
		p.kotak(Vector3(s * (w / 2 - 0.12), 0, -dalam / 2), Vector3(0.24, h, dalam), cat)
	p.kotak(Vector3(0, h - 0.9, -TEBAL / 2), Vector3(w - 0.48, 0.9, TEBAL), cat)
	_p("ubin").kotak(Vector3(0, 0, -dalam / 2 + 0.2), Vector3(w - 0.4, 0.06, dalam + 0.4), Color("e4e0d8"))
	isian.kotak(Vector3(0, h - 0.2, -dalam / 2), Vector3(w - 0.4, 0.1, dalam), Color("e8e6e0"))
	if isi == "rolling":
		_p("rolling").kotak(Vector3(0, 0.05, -0.14), Vector3(w - 0.5, h - 0.9, 0.06), Color("9aa3a6") if _acak.randf() < 0.5 else Color("6f8793"))
		for s: float in [-1, 1]:
			_p("bingkai").kotak(Vector3(s * (w / 2 - 0.28), 0, -0.08), Vector3(0.1, h - 0.9, 0.12), Color("5a5e60"))
		return
	for i in maxi(1, int(w / 3.5)):
		var x := (i + 0.5) / maxi(1, int(w / 3.5)) * w - w / 2
		_p("nyala").kotak(Vector3(x, h - 0.24, -dalam * 0.45), Vector3(1.3, 0.04, 0.35), Color("fdf8ea"))
	_kota.lampu_di(_ubah * Vector3(0, h - 0.9, -dalam * 0.35), 7.0 if isi != "showroom" else 14.0, 1.5, Color("ffe9c8"))
	match isi:
		"showroom":
			for i in 5:
				var m := Armada.mobil([3, 2, 5, 7, 4][i])
				m.transform = _ubah * Transform3D(Basis(Vector3.UP, -PI / 2 + 0.5), Vector3((i - 2) * 4.8, 0.06, -3.6))
				_kota.add_child(m)
		"warteg", "warkop":
			isian.kotak(Vector3(0, 0, -0.8), Vector3(w - 1.4, 0.95, 0.6), Color("c43a2e") if isi == "warteg" else Color("9a5a2c"))
			isian.kotak(Vector3(0, 0.95, -0.8), Vector3(w - 1.3, 0.05, 0.7), Color("e8dcc0"))
			_p("bening").kotak(Vector3(-0.3, 1.0, -0.75), Vector3(w - 2.4, 0.62, 0.5), Color(0.8, 0.95, 1, 0.22))
			for i in int((w - 2.6) / 0.42):
				var x := -w / 2 + 1.4 + i * 0.42
				isian.silinder(Vector3(x, 1.0, -0.75), Vector3(x, 1.07, -0.75), 0.12, 0.18, Color("eceae4"), 14)
				isian.bola(Vector3(x, 1.09, -0.75), Vector3(0.14, 0.06, 0.14), Color(["8a4a1f", "c4622a", "4d7a35", "d9a63a", "a8321f"][i % 5]), 5, 10)
			_rak(Vector3(0, 1.4, -3.0), w - 1.2, 3)
			for i in 9: # sachet kopi dan mi gantung
				isian.kotak(Vector3(-w / 2 + 0.7 + i * (w - 1.4) / 8, h - 1.45, -0.35), Vector3(0.2, 0.5, 0.05), Color(str(WARNA_BARANG[i % 6])))
		"rak":
			_rak(Vector3(0, 0.35, -3.0), w - 1.0, 5)
			for s: float in [-1, 1]:
				_rak_samping(s * (w / 2 - 0.45), dalam)
			isian.kotak(Vector3(w * 0.12, 0, -0.85), Vector3(w * 0.45, 0.95, 0.5), Color("a8794a"))
			_p("bening").kotak(Vector3(w * 0.12, 0.95, -0.85), Vector3(w * 0.45, 0.3, 0.5), Color(0.8, 0.95, 1, 0.22))
			for i in 7:
				isian.kotak(Vector3(w * (-0.05 + i * 0.055), 0.97, -0.85), Vector3(0.16, 0.14, 0.2), Color(str(WARNA_BARANG[(i * 3) % 8])))
		"baju", "merch":
			for r in 2:
				for i in int((w - 0.8) / 0.95):
					var x := (i + 0.5) * 0.95 - int((w - 0.8) / 0.95) * 0.475
					_kaus(Vector3(x, 0.75 + r * 1.05, -2.9), i + r * 3, isi == "merch")
			for s: float in [-1, 1]:  # gantungan baju di kiri dan kanan
				var x := s * w * 0.26
				isian.batang(Vector3(x - 0.7, 1.35, -1.5), Vector3(x + 0.7, 1.35, -1.5), 0.035, Color("8d9396"))
				for k: float in [-0.7, 0.7]:
					isian.batang(Vector3(x + k, 0.06, -1.5), Vector3(x + k, 1.35, -1.5), 0.035, Color("8d9396"))
				for k in 10:
					isian.kotak(Vector3(x - 0.6 + k * 0.133, 0.6, -1.5), Vector3(0.05, 0.7, 0.42), Color(str(WARNA_BARANG[(k * 3 + int(s)) % 8])) if isi == "baju" else [Color("17181a"), Color("ece9e0")][k % 2])
		"sepatu":
			for r in 4:
				isian.kotak(Vector3(0, 0.55 + r * 0.5, -2.95), Vector3(w - 0.9, 0.04, 0.4), Color("d9c7a4"))
				for i in int((w - 1.2) / 0.42):
					var x := (i + 0.5) * 0.42 - int((w - 1.2) / 0.42) * 0.21
					var c := Color(str(WARNA_BARANG[(i * 3 + r) % 8]))
					for s: float in [-0.07, 0.07]:
						isian.kotak(Vector3(x + s, 0.59 + r * 0.5, -2.9), Vector3(0.1, 0.03, 0.28), Color("f0eee8"))
						isian.bola(Vector3(x + s, 0.65 + r * 0.5, -2.85), Vector3(0.05, 0.045, 0.12), c, 4, 8)
						isian.kotak(Vector3(x + s, 0.62 + r * 0.5, -2.98), Vector3(0.085, 0.11, 0.1), c)
			isian.kotak(Vector3(0, 0.06, -1.5), Vector3(1.6, 0.38, 0.45), Color("3a3d42"))
		"hp":
			for i in 3:
				var x := (i - 1) * w * 0.29
				isian.kotak(Vector3(x, 0.06, -1.4), Vector3(1.3, 0.85, 0.6), Color("eef0f2"))
				for k in 4:
					isian.kotak(Vector3(x - 0.45 + k * 0.3, 0.93, -1.3), Vector3(0.13, 0.25, 0.02), Color("15171b"), Basis(Vector3.RIGHT, -0.5))
					_p("nyala").kotak(Vector3(x - 0.45 + k * 0.3, 0.945, -1.285), Vector3(0.11, 0.22, 0.012), [Color("3fa0d8"), Color("e0862f"), Color("52b06b"), Color("a05fc0")][(k + i) % 4], Basis(Vector3.RIGHT, -0.5))
			for i in 3:
				isian.kotak(Vector3((i - 1) * w * 0.29, 1.15, -3.05), Vector3(0.85, 1.35, 0.05), Color("15171b"))
				_p("nyala").kotak(Vector3((i - 1) * w * 0.29, 1.2, -3.0), Vector3(0.77, 1.25, 0.03), [Color("3b7fc4"), Color("e8a13a"), Color("57b58a")][i])
		"etalase":
			_rak(Vector3(0, 0.3, -3.0), w - 1.0, 5)
			for i in int(w / 2.4):
				var x := (i + 0.5) * 2.4 - int(w / 2.4) * 1.2
				isian.kotak(Vector3(x, 0.05, -1.7), Vector3(1.7, 1.25, 0.12), Color("e6e6e2"))
				for r in 3:
					for k in 9:
						isian.kotak(Vector3(x - 0.76 + k * 0.19, 0.2 + r * 0.4, -1.5), Vector3(0.15, _acak.randf_range(0.18, 0.3), 0.22), Color(str(WARNA_BARANG[(k / 2 + r * 3 + i) % 8])))
	if isi in ["etalase", "showroom", "baju", "merch", "sepatu", "hp"]:
		var hk := h - 0.95
		_p("bening").kotak(Vector3(0, 0.06, -0.12), Vector3(w - 0.5, hk, 0.02), Color(0.75, 0.88, 0.92, 0.2))
		var n := maxi(3, int(w / 1.6))
		for i in n + 1:
			_p("bingkai").kotak(Vector3(lerpf(-w / 2 + 0.28, w / 2 - 0.28, float(i) / n), 0.05, -0.12), Vector3(0.07, hk, 0.09), Color("2d2f32"))
		for y: float in [0.05, 2.15, hk]:
			_p("bingkai").kotak(Vector3(0, y, -0.12), Vector3(w - 0.5, 0.07, 0.09), Color("2d2f32"))

func _rak(p: Vector3, w: float, baris: int) -> void:
	var b := _p("polos")
	for r in baris:
		b.kotak(p + Vector3(0, r * 0.42, 0), Vector3(w, 0.03, 0.4), Color("b9b4a8"))
		var x := -w / 2 + 0.12
		while x < w / 2 - 0.1:
			var lebar := _acak.randf_range(0.1, 0.24)
			b.kotak(p + Vector3(x + lebar / 2, r * 0.42 + 0.03, 0.05), Vector3(lebar * 0.92, _acak.randf_range(0.16, 0.34), 0.24), Color(str(WARNA_BARANG[_acak.randi() % 8])).lightened(_acak.randf() * 0.2))
			x += lebar

func _rak_samping(x: float, dalam: float) -> void:
	var b := _p("polos")
	for r in 4:
		b.kotak(Vector3(x, 0.4 + r * 0.45, -dalam * 0.55), Vector3(0.35, 0.03, dalam * 0.7), Color("b9b4a8"))
		for k in 9:
			b.kotak(Vector3(x, 0.43 + r * 0.45, -dalam * 0.87 + k * dalam * 0.075), Vector3(0.24, _acak.randf_range(0.18, 0.34), 0.18), Color(str(WARNA_BARANG[_acak.randi() % 8])))

## Rumah dan gedung jauh: kotak dengan jendela gelap, tanpa detail.
func jauh(p: Vector3, w: float, d: float, lantai: int, cat: Color, genteng: bool, ke_utara: bool) -> void:
	_ubah = Transform3D(Basis(Vector3.UP, PI if ke_utara else 0.0), p)
	var t := lantai * 3.1
	_p("dinding").kotak(Vector3(0, 0, -d / 2), Vector3(w, t, d), cat)
	for i in lantai:
		var n := int(w / 2.2)
		for k in n:
			var x := (k + 0.5) / n * w - w / 2
			var c := _p("kaca_nyala" if _acak.randf() < 0.4 else "kaca")
			c.segi4(Vector3(x - 0.55, i * 3.1 + 2.3, 0.02), Vector3(x + 0.55, i * 3.1 + 2.3, 0.02), Vector3(x + 0.55, i * 3.1 + 1.0, 0.02), Vector3(x - 0.55, i * 3.1 + 1.0, 0.02))
	if genteng:
		_p("genteng").limas(Vector3(-w * 0.2, t, -d * 0.6), Vector3(w * 0.2, t + 2.2, -d * 0.4), w * 0.34, Color.WHITE, Color.WHITE)
	else:
		_p("dinding").kotak(Vector3(0, t, -d / 2), Vector3(w + 0.2, 0.5, d + 0.2), cat.darkened(0.25))
