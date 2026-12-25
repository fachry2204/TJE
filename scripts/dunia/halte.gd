class_name Halte
extends Node3D
## Bangunan halte: digambar ulang tiap tingkat naik atau dekorasi baru jadi. Juga penumpang, pegawai, dan tukang di dalamnya.

const LANTAI := 1.0  ## tinggi lantai peron
const RUAS := 2.175  ## pintu halte pas dengan pintu bus yang berhenti di Lalin.HALTE_X
const X0 := Lalin.HALTE_X / Lahan.METER - RUAS * 4.5
const X1 := X0 + RUAS * 11
const Z0 := 18.4
const Z1 := 22.98
const TENGAH := (X0 + X1) / 2
const ZT := (Z0 + Z1) / 2
const RAMP := 40.6  ## ujung bawah ramp
const ZR := 19.35  ## tengah ramp dan lorong
const ABU := Color("6f7178")
const HITAM := Color("1d1f22")
const KUNING := Color("f5d21f")
const BIRU := Color("1a7fd0")
const UNGU := Color("5a4fc4")
const TUA := Color("4c4e55")
const PUTIH := Color("e3e6e6")
const KREM := Color("e6dfc6")
const KARTU := Vector2(X1 - 2.0, Z1 - 1.2)  ## berdiri di depan mesin kartu
const POS := {"loket": [Vector2(1130, 898), Vector2(1170, 898)], "gate": [Vector2(1096, 892), Vector2(1200, 892)], "konter": [Lahan.LOKET + Vector2(-14, -26), Lahan.LOKET + Vector2(16, -26)]}
## Rute keliling security dan petugas kebersihan (x, z): dua sisi peron, turun lewat ramp, pelataran bawah, lalu naik lagi.
const KELILING: Array[Vector2] = [Vector2(27.6, 19.75), Vector2(24.5, 20.15), Vector2(17.0, 20.15), Vector2(10.7, 20.15), Vector2(10.7, 21.25), Vector2(17.0, 21.25), Vector2(24.5, 21.25), Vector2(27.2, 21.2), Vector2(27.2, 19.66), Vector2(31.6, 19.66), Vector2(41.0, 19.4), Vector2(41.6, 21.35), Vector2(36.0, 21.35), Vector2(41.6, 21.35), Vector2(41.0, 19.4), Vector2(31.6, 19.66)]

var kota: Kota
var tingkat := 0
var dekor: Array = []
## Benda yang tidak bisa ditembus pemain, dalam piksel peta.
var halangan: Array[Rect2] = []
var _isi := Node3D.new()
var _huruf: Node3D
var _papan_isi: Dictionary = DataGame.ambil("rute")["papan"]
var _daftar := ""  ## pegawai yang sedang terpasang
var _pegawai: Array[Orang] = []
var pramusapa: Array[Pramusapa] = []
var _tukang: Array[Orang] = []
var _patroli: Array = []  ## tiap isi: [Orang, nomor titik tujuan, laju, sisa berhenti]
var _papan := Label3D.new()
var _acak := RandomNumberGenerator.new()
var _waktu := 0.0
var _kipas: Array[MeshInstance3D] = []

func _init(k: Kota) -> void:
	kota = k
	_acak.seed = 5
	_papan.font = Gaya.TEBAL
	_papan.font_size = 56
	_papan.outline_size = 16
	_papan.pixel_size = 0.0024
	_papan.modulate = Color("ffc21c")
	_papan.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_papan.position = Vector3(X1 + 1.6, 2.35, 21.0)
	_papan.visible = false
	add_child(_papan)

## Huruf di atap selalu terbaca dari sisi kamera. Tukang memukul palu, petugas kebersihan mondar-mandir.
func _process(delta: float) -> void:
	_waktu += delta
	var k := get_viewport().get_camera_3d()
	if k and _huruf:
		_huruf.rotation.y = 0.0 if to_local(k.global_position).z > ZT else PI
	for m in _kipas:
		m.rotation.y += delta * 9
	for i in _tukang.size():
		if fmod(_waktu + i * 0.7, 1.4) < delta:
			_tukang[i].ayun_palu()
	for r: Array in _patroli:
		keliling(r, delta, KELILING)

## Berjalan ke titik berikutnya, lalu berhenti sebentar sambil menengok ke jalan.
static func keliling(r: Array, delta: float, rute: Array[Vector2]) -> void:
	var o: Orang = r[0]
	r[3] -= delta
	var dulu := Vector2(o.position.x, o.position.z)
	if r[3] > 0:
		o.langkah(0.0, delta)
		o.rotation.y = lerp_angle(o.rotation.y, 0.0 if dulu.y > ZT else PI, minf(delta * 4, 1))
		return
	var kini := dulu.move_toward(rute[r[1]], r[2] * delta)
	var t := Antrean.titik(kini)
	o.position = Vector3(t.x, lerpf(o.position.y, t.y, minf(delta * 12, 1)), t.z)
	o.langkah(dulu.distance_to(kini), delta)
	o.rotation.y = lerp_angle(o.rotation.y, atan2(kini.x - dulu.x, kini.y - dulu.y), minf(delta * 7, 1))
	if kini == rute[r[1]]:
		r[1] = (r[1] + 1) % rute.size()
		r[3] = 0.0 if kini.x > 29.5 and kini.x < 41.5 and kini.y < 19.8 else randf_range(1.5, 4.0)  # tidak berhenti di ramp

static func lantai(t: int) -> float:
	return LANTAI if t >= 2 else 0.15

## Halte yang sama dan dekorasi yang sama tidak dibangun dua kali.
func bangun(t: int, d: Array) -> void:
	if t == tingkat and d == dekor:
		return
	tingkat = t
	dekor = d.duplicate()
	Lahan.tingkat = t
	_isi.queue_free()
	_isi = Node3D.new()
	add_child(_isi)
	_huruf = null
	kota.lupakan_lampu()
	halangan.clear()
	if kota.halte_lama and kota.halte_lama != self:
		halangan.append_array(kota.halte_lama.halangan)
	var p := Perakit.new()
	var kaca := Perakit.new()
	_dasar(p, t)
	if t >= 2:
		_ramp(p)
	if t >= 3:
		_atap(p, t)
	if t >= 3:
		_papan_arah(p, X1 - 1.7)
		_papan_arah(p, X0 + 9.3)
	if t >= 4:
		_dinding(p, kaca, t)
		for sisi: float in [-1.0, 1.0]:
			_layar_rute(X0 + 5.5 * RUAS, sisi)
	if t >= 5 and not "gate" in d:
		_loket(p)
	elif t < 5:
		_konter(p)
	if t >= 6:
		_listrik(p)
	if t >= 7:
		_nama_halte(p)
	_kipas.clear()
	_dekorasi(p, kaca, d)
	_pasang(p)
	var mk := Perakit.bahan(0.1)
	mk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mk.vertex_color_is_srgb = true
	mk.metallic_specular = 0.7
	kaca.kotak(Vector3(TENGAH, -2, ZT), Vector3(0.1, 0.1, 0.1), Color.TRANSPARENT)  # supaya mesh tidak pernah kosong
	_pasang(kaca, mk).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _pasang(p: Perakit, m: Material = Perakit.polos) -> MeshInstance3D:
	var i := p.jadi(m)
	_isi.add_child(i)
	return i

func _tulis(isi: String, p: Vector3, w: float, h: float, warna: Color, putar := 0.0) -> void:
	var l := Perakit.tulis(DataGame.teks(isi), w, h, warna)
	l.position = p
	l.rotation.y = putar
	_isi.add_child(l)

func _balok(x: float, y: float, w: float, d: float) -> void:
	var u := Vector2(w, d) * Lahan.METER
	halangan.append(Rect2(Lahan.ke_halte(Vector2(x, y) * Lahan.METER) - u / 2, u))

# ---------- Bagian bangunan ----------

func _dasar(p: Perakit, t: int) -> void:
	for sisi: int in [2, -2]:
		_tanda(p, Antrean.pintu(sisi) + Vector2(-0.95, 0.3 * signi(sisi)))
	if t < 2:
		return
	p.kotak(Vector3(TENGAH, 0.1, ZT), Vector3(X1 - X0, LANTAI - 0.1, Z1 - Z0), Color("6a6c71"))
	p.kotak(Vector3(TENGAH, LANTAI - 0.06, ZT), Vector3(X1 - X0 + 0.1, 0.08, Z1 - Z0 + 0.1), Color("a9a59a"))
	if t < 4:  # belum ada dinding: garis kuning dan pagar rendah di tepi
		for z: float in [Z0, Z1]:
			p.kotak(Vector3(TENGAH, LANTAI + 0.02, z + (0.3 if z == Z0 else -0.3)), Vector3(X1 - X0, 0.012, 0.12), Color("e3b52c"))
			for i in 11:
				if not i in [2, 4, 6]:
					var a := X0 + i * RUAS
					p.batang(Vector3(a, LANTAI + 0.9, z), Vector3(a + RUAS, LANTAI + 0.9, z), 0.05, KREM)
					for x: float in [a, a + RUAS]:
						p.batang(Vector3(x, LANTAI, z), Vector3(x, LANTAI + 0.9, z), 0.05, KREM)

## Tiang BUS STOP di trotoar, di samping pintu bus kecil yang berhenti.
func _tanda(p: Perakit, di: Vector2) -> void:
	var t0 := Vector3(di.x, 0.15, di.y)
	p.batang(t0, t0 + Vector3(0, 2.7, 0), 0.08, Color("8d9396"))
	p.kotak(t0 + Vector3(0, 2.0, 0), Vector3(0.9, 0.75, 0.06), Color("1f78d1"))
	for s: float in [-1.0, 1.0]:
		_tulis("BUS\nSTOP", t0 + Vector3(0, 2.375, 0.05 * s), 0.7, 0.6, Color.WHITE, 0.0 if s > 0 else PI)

func _ramp(p: Perakit) -> void:
	var bidang := PackedVector2Array([Vector2(X1, 0.1), Vector2(RAMP, 0.1), Vector2(RAMP, 0.17), Vector2(X1 + 1.4, LANTAI), Vector2(X1, LANTAI)])
	var r := Perakit.new()
	r.prisma(bidang, [0.85], Color("8b8d90"))
	_pasang(r).position.z = ZR
	for s: float in [-0.85, 0.85]:
		for t: float in [0.45, 0.9]:
			p.batang(Vector3(X1, LANTAI + t, ZR + s), Vector3(X1 + 1.4, LANTAI + t, ZR + s), 0.06, KREM)
			p.batang(Vector3(X1 + 1.4, LANTAI + t, ZR + s), Vector3(RAMP, 0.17 + t, ZR + s), 0.06, KREM)
		for i in 17:
			var x := lerpf(X1, RAMP, i / 16.0)
			var y := lerpf(LANTAI, 0.17, clampf((x - X1 - 1.4) / (RAMP - X1 - 1.4), 0, 1))
			p.batang(Vector3(x, y, ZR + s), Vector3(x, y + 0.9, ZR + s), 0.045, KREM)

func _atap(p: Perakit, t: int) -> void:
	var ya := LANTAI + 3.3
	for z: float in [Z0, Z1]:
		for i in 12:
			p.kotak(Vector3(X0 + i * RUAS, 0.2, z), Vector3(0.2, 4.2, 0.2), ABU)
		p.batang(Vector3(X1 - 0.4, LANTAI, z + signf(z - ZT) * 0.05), Vector3(X1 + 0.6, ya, z + signf(z - ZT) * 0.05), 0.32, TUA)
	# lis atap: seng polos dulu, merah bata setelah dicat
	var cat := t >= 7
	p.limas(Vector3(X0 - 0.1, ya, Z0 - 0.1), Vector3(X1 + 0.1, ya + 0.95, Z1 + 0.1), 0.38, Color("b9452f") if cat else Color("9aa0a4"), Color("a3a29c"))
	p.kotak(Vector3(TENGAH, ya + 0.95, ZT), Vector3(X1 - X0 + 0.3, 0.07, Z1 - Z0 + 0.3), Color("d9694d") if cat else Color("b4babd"))
	p.kotak(Vector3(TENGAH, ya + 1.02, ZT), Vector3(X1 - X0 - 0.3, 0.03, Z1 - Z0 - 0.3), Color("9d9c96"))
	# lorong beratap sampai zebra cross
	p.kotak(Vector3((X1 + RAMP) / 2, 3.6, ZR), Vector3(RAMP - X1 + 0.4, 0.22, 2.3), TUA)
	for i in 3:
		for s: float in [-1.0, 1.0]:
			p.kotak(Vector3(lerpf(X1 + 0.4, RAMP - 0.2, i / 2.0), 0.15, ZR + s), Vector3(0.18, 3.5, 0.18), ABU)
	var a := RAMP + 0.4
	var b := 50.0
	p.limas(Vector3(a, 2.75, ZR - 0.9), Vector3(b, 3.05, ZR + 0.9), 0.2, Color("8a8272"), Color("c9c2ae"))
	for i in 5:
		p.kotak(Vector3(lerpf(a + 0.3, b - 0.3, i / 4.0), 0.15, ZR - 0.8), Vector3(0.14, 2.65, 0.14), TUA)

func _dinding(p: Perakit, kaca: Perakit, t: int) -> void:
	for sisi: float in [-1.0, 1.0]:
		var z := Z0 if sisi < 0 else Z1
		var putar := 0.0 if sisi > 0 else PI
		for i in 11:
			var a := X0 + i * RUAS + 0.1
			var c := a + RUAS / 2 - 0.1
			var w := RUAS - 0.2
			# jalusi di atas semua ruas
			p.kotak(Vector3(c, LANTAI + 2.45, z), Vector3(w, 0.75, 0.06), Color("3f4146"))
			for k in 4:
				p.kotak(Vector3(c, LANTAI + 2.5 + k * 0.18, z + 0.05 * sisi), Vector3(w, 0.09, 0.06), PUTIH)
			if i in [2, 4, 6]:
				for s: float in [-1.0, 1.0]:
					p.kotak(Vector3(c + s * (w / 2 - 0.06), LANTAI, z), Vector3(0.12, 2.45, 0.14), PUTIH)
					kaca.kotak(Vector3(c + s * (w / 2 - 0.22), LANTAI + 0.1, z - 0.1 * sisi), Vector3(0.34, 2.2, 0.03), Color(0.55, 0.72, 0.78, 0.45))
				p.kotak(Vector3(c, LANTAI + 2.2, z), Vector3(w, 0.24, 0.16), Color("4a4fa8"))
				p.kotak(Vector3(c, LANTAI - 0.04, z + 0.12 * sisi), Vector3(w, 0.06, 0.42), Color("e3b52c"))
				p.kotak(Vector3(c, LANTAI + 2.52, z + 0.35 * sisi), Vector3(RUAS + 0.1, 0.07, 0.75), Color("d0573a"), Basis(Vector3.RIGHT, 0.32 * sisi))
				var l := Perakit.tulis("HATI-HATI MELANGKAH", w * 0.9, 0.14, Color("2a2418"))
				l.position = Vector3(c, LANTAI + 0.025, z + 0.13 * sisi)
				l.rotation = Vector3(-PI / 2, putar, 0)
				_isi.add_child(l)
				continue
			if i in [0, 10]:
				p.kotak(Vector3(c, LANTAI, z), Vector3(w, 2.45, 0.08), Color("c9cac5"))
				p.kotak(Vector3(c, LANTAI, z), Vector3(0.05, 2.45, 0.11), ABU)
				continue
			if i == 8:
				for k in 17:
					p.kotak(Vector3(c, LANTAI + 0.05 + k * 0.14, z), Vector3(w, 0.07, 0.09), PUTIH)
				continue
			kaca.kotak(Vector3(c, LANTAI, z), Vector3(w, 2.45, 0.02), Color(0.55, 0.72, 0.78, 0.33))
			for k in 4:
				p.kotak(Vector3(a + k * (w - 0.05) / 3 + 0.02, LANTAI, z), Vector3(0.05, 2.45, 0.07), PUTIH)
			for k in 5:
				p.kotak(Vector3(c, LANTAI + k * 0.6, z), Vector3(w, 0.05, 0.07), PUTIH)
			if i in [3, 5] and t >= 7:
				p.kotak(Vector3(c, LANTAI + 1.1, z + 0.03 * sisi), Vector3(w, 0.75, 0.06), Color("1f78d1"))
				if i == 5:
					_tulis("{halte}", Vector3(c, LANTAI + 1.475, z + 0.07 * sisi), w * 0.86, 0.4, Color.WHITE, putar)
				else:
					kota._lencana(Vector3(c, LANTAI + 1.475, z + 0.07 * sisi), 0.32, putar, _isi)
	p.kotak(Vector3(X0, LANTAI, ZT), Vector3(0.1, 2.9, Z1 - Z0), Color("c9cac5"))

## Bidang datar untuk papan: x ke kanan, y ke atas, muka papan menghadap pembaca.
func _bidang(di: Vector3, putar: float, ukuran: Vector2, warna: Color) -> Array:
	var n := Node3D.new()
	n.position = di
	n.rotation.y = putar
	_isi.add_child(n)
	var g := Perakit.new()
	g.kotak(Vector3(0, -ukuran.y / 2, 0), Vector3(ukuran.x, ukuran.y, 0.04), warna)
	return [n, g]

## Tulisan rata kiri mulai dari x; `tinggi` = tinggi satu baris, `lebar` = batas lebarnya.
func _baris(n: Node3D, isi: String, x: float, y: float, lebar: float, tinggi: float, warna: Color) -> void:
	var l := Perakit.tulis(DataGame.teks(isi), lebar, tinggi, warna)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.position = Vector3(x, y, 0.035)
	n.add_child(l)

func _panah(g: Perakit, x: float, y: float, r: float, arah: Vector2, warna: Color) -> void:
	var a := Vector3(x, y, 0.025)
	var u := Vector3(arah.x, arah.y, 0) * r
	var s := Vector3(-arah.y, arah.x, 0) * r * 0.7
	g.batang(a - u, a + u * 0.9, r * 0.28, warna)
	for k: float in [-1.0, 1.0]:
		g.batang(a + u, a + u * 0.25 + s * k, r * 0.28, warna)

func _pejalan(g: Perakit, x: float, y: float, r: float) -> void:
	var titik := func(a: float, b: float) -> Vector3: return Vector3(x + a * r, y + b * r, 0.025)
	g.silinder(titik.call(0.05, 0.85), titik.call(0.05, 0.85) + Vector3(0, 0, 0.012), r * 0.2, r * 0.2, HITAM, 10)
	for k: Array in [[0, 0.55, 0, -0.1], [0, -0.1, 0.35, -0.9], [0, -0.1, -0.35, -0.9], [0, 0.5, 0.42, 0.0], [0, 0.5, -0.4, 0.05]]:
		g.batang(titik.call(k[0], k[1]), titik.call(k[2], k[3]), r * 0.17, HITAM)

func _bulatan(n: Node3D, g: Perakit, x: float, y: float, r: float, kode: String, warna: Color) -> void:
	g.silinder(Vector3(x, y, 0.0), Vector3(x, y, 0.028), r, r, warna, 24)
	var l := Perakit.tulis(kode, r * 1.45, r * 1.5, Color.WHITE)
	l.position = Vector3(x, y, 0.035)
	n.add_child(l)

## Papan gantung: hitam berisi nama halte untuk yang masuk, kuning berisi arah keluar untuk yang di dalam.
func _papan_arah(p: Perakit, x: float) -> void:
	var y := LANTAI + 2.72
	for s: float in [-1.2, 1.2]:
		p.batang(Vector3(x, y + 0.3, ZT + s), Vector3(x, LANTAI + 3.3, ZT + s), 0.04, TUA)
	var h := _bidang(Vector3(x + 0.03, y, ZT), PI / 2, Vector2(2.9, 0.66), HITAM)
	h[1].kotak(Vector3(-1.2, -0.33, 0.01), Vector3(0.5, 0.66, 0.04), BIRU)
	_baris(h[0], "{operator}", -1.42, 0, 0.44, 0.13, Color.WHITE)
	kota._lencana(Vector3(-0.42, 0, 0.02), 0.2, 0, h[0])
	_baris(h[0], "{halte}", 0.05, 0, 1.3, 0.26, Color.WHITE)
	h[0].add_child(h[1].jadi())
	var k := _bidang(Vector3(x - 0.03, y, ZT), -PI / 2, Vector2(2.9, 0.66), KUNING)
	_panah(k[1], -1.27, 0.18, 0.1, Vector2(0, 1), HITAM)
	_baris(k[0], "Keluar", -1.08, 0.22, 0.5, 0.15, HITAM)
	_baris(k[0], "Exit", -1.08, 0.1, 0.5, 0.11, Color("5a5230"))
	kota._lencana(Vector3(-0.28, 0.17, 0.02), 0.11, 0, k[0])
	_baris(k[0], "{halte}", 0.0, 0.17, 1.4, 0.2, HITAM)
	_baris(k[0], _papan_isi["sekitar"], -1.38, -0.03, 2.76, 0.1, HITAM)
	for i in 2:
		var b: Array = _papan_isi["bus_stop"][i]
		var kx := -1.38 + i * 1.4
		_baris(k[0], b[0], kx, -0.14, 1.3, 0.1, HITAM)
		_bulatan(k[0], k[1], kx + 0.07, -0.25, 0.06, "JAK", Color("35b4e8"))
		_pejalan(k[1], kx + 0.21, -0.25, 0.06)
		_baris(k[0], b[1], kx + 0.29, -0.25, 0.8, 0.08, HITAM)
	k[0].add_child(k[1].jadi())

## Layar rute di dinding dalam: halte sebelum dan sesudah, tujuan dari pintu ini, dan arah keluar.
func _layar_rute(x: float, sisi: float) -> void:
	var barat := (sisi > 0) != Lahan.kedua  # ruas selatan jalan menuju barat
	var isi: Dictionary = _papan_isi["barat" if barat else "timur"]
	var b := _bidang(Vector3(x, LANTAI + 1.6, ZT + (Z1 - ZT - 0.1) * sisi), PI if sisi > 0 else 0.0, Vector2(1.8, 1.24), HITAM)
	var n: Node3D = b[0]
	var g: Perakit = b[1]
	g.kotak(Vector3(-0.72, 0.24, 0.005), Vector3(0.36, 0.38, 0.04), BIRU)
	_baris(n, "{operator}", -0.88, 0.43, 0.32, 0.1, Color.WHITE)
	kota._lencana(Vector3(-0.27, 0.49, 0.02), 0.09, 0, n)
	_baris(n, "{halte}", -0.05, 0.49, 0.9, 0.17, Color.WHITE)
	var kiri: Array = _papan_isi["sebelah_timur" if barat else "sebelah_barat"]
	var kanan: Array = _papan_isi["sebelah_barat" if barat else "sebelah_timur"]
	_panah(g, -0.46, 0.31, 0.035, Vector2.LEFT, Color.WHITE)
	_bulatan(n, g, -0.36, 0.31, 0.04, kiri[0], UNGU)
	_baris(n, kiri[1], -0.29, 0.31, 0.4, 0.09, Color.WHITE)
	_baris(n, kanan[1], 0.34, 0.31, 0.36, 0.09, Color.WHITE)
	_bulatan(n, g, 0.75, 0.31, 0.04, kanan[0], UNGU)
	_panah(g, 0.84, 0.31, 0.035, Vector2.RIGHT, Color.WHITE)
	for y: float in [0.235, 0.09]:
		g.kotak(Vector3(0, y, 0.005), Vector3(1.8, 0.008, 0.04), Color.WHITE)
	_baris(n, "Pintu", -0.85, 0.165, 0.3, 0.1, Color.WHITE)
	g.kotak(Vector3(-0.56, 0.115, 0.005), Vector3(0.1, 0.1, 0.04), Color.WHITE)
	_baris(n, isi["pintu"], -0.587, 0.165, 0.1, 0.1, HITAM)
	for i: int in isi["tujuan"].size():
		var r: Array = isi["tujuan"][i]
		var y := 0.0 - i * 0.125
		_bulatan(n, g, -0.78, y, 0.052, r[0], UNGU if i == 0 else Color("7d3fa6"))
		_baris(n, r[1], -0.68, y, 1.4, 0.115, Color.WHITE)
	g.kotak(Vector3(0, -0.62, 0.005), Vector3(1.8, 0.17, 0.04), KUNING)
	var ke := -1.0 if sisi > 0 else 1.0  # pintu keluar selalu di ujung ramp
	_panah(g, 0.8 * ke, -0.535, 0.045, Vector2(ke, 0), HITAM)
	_baris(n, "Keluar", -0.72, -0.535, 0.3, 0.1, HITAM)
	_baris(n, _papan_isi["bus_stop"][1][0], -0.36, -0.535, 0.62, 0.09, HITAM)
	_pejalan(g, 0.35, -0.535, 0.05)
	_baris(n, _papan_isi["bus_stop"][1][1], 0.42, -0.535, 0.3, 0.08, HITAM)
	n.add_child(g.jadi())

## Meja tiket berpayung di antara Pak Dirman dan Bu Ratna. Dipakai sampai loket di dalam halte jadi.
func _konter(p: Perakit) -> void:
	const y := 0.15
	var x := Lahan.LOKET.x / Lahan.METER
	var z := Lahan.LOKET.y / Lahan.METER
	p.kotak(Vector3(x, y, z), Vector3(1.6, 0.8, 0.6), Color("e8e4d6"))
	p.kotak(Vector3(x, y + 0.8, z), Vector3(1.75, 0.05, 0.75), Color("8a6236"))
	p.kotak(Vector3(x + 0.45, y + 0.85, z + 0.05), Vector3(0.24, 0.2, 0.18), Color("1b4f9a"))
	p.kotak(Vector3(x - 0.4, y + 0.85, z), Vector3(0.34, 0.12, 0.24), Color("3a3c40"))
	_tulis("TIKET & ISI SALDO", Vector3(x, y + 0.45, z + 0.31), 1.45, 0.26, Color("9a1b22"))
	p.batang(Vector3(x + 0.2, y, z - 0.38), Vector3(x + 0.2, y + 2.35, z - 0.38), 0.05, Color("d9dcdd"))
	p.limas(Vector3(x + 0.05, y + 2.2, z - 0.5), Vector3(x + 0.35, y + 2.75, z - 0.2), 0.95, Color("d43d2a"), Color("f6eedc"))
	_balok(x, z, 1.8, 0.75)

## Gate berdiri di bekas loket, dengan mesin kartu di depannya.
func _gate(p: Perakit) -> void:
	var x := X1 - 4.4
	for i in 4:
		var z := Z0 + 0.75 + i * 1.03
		p.kotak(Vector3(x, LANTAI, z), Vector3(1.1, 0.95, 0.24), Color("d9dcdd"))
		p.kotak(Vector3(x + 0.35, LANTAI + 0.95, z), Vector3(0.24, 0.14, 0.2), Color("1b4f9a"))
		_balok(x, z, 1.1, 0.24)
		if i in [1, 2]:  # celah paling utara dibiarkan terbuka untuk manager
			p.batang(Vector3(x, LANTAI + 0.65, z + 0.1), Vector3(x, LANTAI + 0.65, z + 0.75), 0.05, Color("c8261c"))
			_balok(x, z + 0.5, 0.3, 0.8)
		for s: float in [-1.0, 1.0]:  # layar tap dan kode QR di dua ujung mesin
			p.kotak(Vector3(x + 0.4 * s, LANTAI + 0.95, z), Vector3(0.05, 0.3, 0.22), Color("14171c"))
			for k in 9:
				if k % 2 == 0:
					p.kotak(Vector3(x + 0.43 * s, LANTAI + 1.03 + (k / 3) * 0.05, z - 0.05 + (k % 3) * 0.05), Vector3(0.01, 0.045, 0.045), Color.WHITE)
	p.kotak(Vector3(x, LANTAI + 2.3, ZT), Vector3(0.1, 0.42, 3.4), Color("1b4f9a"))
	for z: float in [ZT - 1.5, ZT + 1.5]:
		p.batang(Vector3(x, LANTAI + 2.7, z), Vector3(x, LANTAI + 3.3, z), 0.05, TUA)
	for s: float in [-1.0, 1.0]:
		_tulis("TAP MASUK:  E-MONEY  |  FLASH  |  QRIS", Vector3(x + 0.07 * s, LANTAI + 2.51, ZT), 3.2, 0.24, Color.WHITE, PI / 2 * s)

func _loket(p: Perakit) -> void:
	var x := X1 - 4.4
	p.kotak(Vector3(x, LANTAI, Z1 - 1.0), Vector3(2.0, 1.0, 0.5), Color("1f78d1"))
	p.kotak(Vector3(x, LANTAI + 1.0, Z1 - 1.0), Vector3(2.1, 0.06, 0.6), PUTIH)
	p.kotak(Vector3(x, LANTAI + 2.05, Z1 - 1.0), Vector3(2.1, 0.32, 0.1), Color("1b4f9a"))
	for s: float in [-1.0, 1.0]:
		p.kotak(Vector3(x + s, LANTAI, Z1 - 1.0), Vector3(0.07, 2.1, 0.07), PUTIH)
	_tulis("LOKET", Vector3(x, LANTAI + 2.21, Z1 - 1.06), 1.0, 0.26, Color.WHITE, PI)
	_balok(x, Z1 - 1.0, 2.1, 0.6)

func _listrik(p: Perakit) -> void:
	for x: float in [X0 + 6, X0 + 17]:
		kota.lampu_di(Vector3(x, LANTAI + 2.9, ZT), 11, 1.5, Color("dfeaff"), _isi)
	for i in 7:
		p.kotak(Vector3(X0 + 2.4 + i * 3.2, LANTAI + 3.1, ZT), Vector3(1.4, 0.06, 0.16), Color("fbfdff"))
	for x: float in [X0 + 7.6, X0 + 14.2]:
		p.batang(Vector3(x, LANTAI + 2.75, ZT), Vector3(x, LANTAI + 3.3, ZT), 0.05, TUA)
		p.kotak(Vector3(x, LANTAI + 2.1, ZT), Vector3(0.1, 0.65, 1.7), Color("14171c"))
		for s: float in [-1.0, 1.0]:
			_tulis("13   Tegal Mampang   2 mnt\n13B  Pancoran   6 mnt\n13E  Kuningan   9 mnt", Vector3(x + 0.06 * s, LANTAI + 2.42, ZT), 1.5, 0.5, Color("ffb43c"), PI / 2 * s)
	p.kotak(Vector3(46, 2.05, ZR), Vector3(1.9, 0.62, 0.08), Color("1d2430"))
	for s: float in [-1.0, 1.0]:
		_tulis("Rute Tujuan\n13  Tegal Mampang", Vector3(46, 2.36, ZR + 0.05 * s), 1.7, 0.52, Color.WHITE, 0.0 if s > 0 else PI)
	# toren air di ujung barat
	var rangka := Color("26282b")
	for x: float in [X0 - 2.5, X0 - 1.1]:
		for z: float in [ZT - 0.7, ZT + 0.7]:
			p.batang(Vector3(x, 0.15, z), Vector3(x, 2.7, z), 0.1, rangka)
		p.batang(Vector3(x, 0.4, ZT - 0.7), Vector3(x, 2.5, ZT + 0.7), 0.06, rangka)
	p.kotak(Vector3(X0 - 1.8, 2.7, ZT), Vector3(1.8, 0.1, 1.8), rangka)
	p.silinder(Vector3(X0 - 1.8, 2.8, ZT), Vector3(X0 - 1.8, 4.3, ZT), 0.78, 0.78, Color("2348b8"), 18)
	p.silinder(Vector3(X0 - 1.8, 4.3, ZT), Vector3(X0 - 1.8, 4.55, ZT), 0.78, 0.3, Color("3a62d0"), 18)
	for i in 3:
		p.silinder(Vector3(X0 - 1.8, 3.1 + i * 0.4, ZT), Vector3(X0 - 1.8, 3.15 + i * 0.4, ZT), 0.8, 0.8, Color("17348c"), 18)

func _nama_halte(p: Perakit) -> void:
	var ya := LANTAI + 3.3
	_huruf = Node3D.new()
	_huruf.position = Vector3(TENGAH, ya + 1.95, ZT)
	_isi.add_child(_huruf)
	p.kotak(Vector3(TENGAH, ya + 1.2, ZT), Vector3(17.5, 0.08, 0.08), Color("3a3c40"))
	for i in 12:
		p.kotak(Vector3(TENGAH - 8.5 + i * 1.545, ya + 1.0, ZT), Vector3(0.07, 0.25, 0.07), Color("3a3c40"))
	var h := TextMesh.new()
	h.font = Gaya.TEBAL
	h.text = DataGame.teks("{halte}")
	h.font_size = 100
	h.depth = 0.16
	h.pixel_size = minf(14.2 / Gaya.TEBAL.get_string_size(h.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x, 0.0165)
	h.material = kota.bahan_huruf()
	var m := MeshInstance3D.new()
	m.mesh = h
	m.position = Vector3(1.5, 0, 0)
	_huruf.add_child(m)
	kota._lencana(Vector3(-7.2, 0, 0), 0.62, 0, _huruf)
	p.kotak(Vector3(X0 - 0.1, ya - 1.0, ZT), Vector3(0.14, 0.95, 3.6), Color("2b2d31"))
	_tulis("{halte}", Vector3(X0 - 0.19, ya - 0.52, ZT), 3.3, 0.6, Color.WHITE, -PI / 2)

func _dekorasi(p: Perakit, kaca: Perakit, d: Array) -> void:
	var y := lantai(tingkat)
	if "sampah" in d:
		for i in 3:
			p.silinder(Vector3(X1 - 5.6 - i * 0.42, y, Z1 - 0.6), Vector3(X1 - 5.6 - i * 0.42, y + 0.7, Z1 - 0.6), 0.16, 0.19, [Color("2f8a57"), Color("e2a42a"), Color("b3261e")][i], 12)
	if "bangku" in d:
		for x: float in [X0 + 3.5, X0 + 9.6, X0 + 15.2]:
			p.kotak(Vector3(x, y + 0.42, ZT), Vector3(2.2, 0.06, 0.4), Color("b9bdc0"))
			for s: float in [-0.9, 0.9]:
				p.kotak(Vector3(x + s, y, ZT), Vector3(0.06, 0.42, 0.3), ABU)
			_balok(x, ZT, 2.2, 0.4)
	if "tanaman" in d:
		for t: Vector2 in [Vector2(X0 + 0.7, Z0 + 0.6), Vector2(X0 + 0.7, Z1 - 0.6), Vector2(X1 - 0.7, Z1 - 0.6), Vector2(X1 + 3.0, Z1 - 1.0), Vector2(X1 + 5.0, Z1 - 1.0), Vector2(X1 + 7.0, Z1 - 1.0)]:
			var b := y if t.x < X1 else 0.15
			p.silinder(Vector3(t.x, b, t.y), Vector3(t.x, b + 0.5, t.y), 0.24, 0.32, Color("bdb7ab"), 10)
			p.bola(Vector3(t.x, b + 0.75, t.y), Vector3(0.4, 0.36, 0.4), Color("3f7a42"))
			for i in 5:
				p.bola(Vector3(t.x + sin(i * 1.3) * 0.3, b + 0.9 + 0.12 * (i % 2), t.y + cos(i * 1.3) * 0.3), Vector3(0.08, 0.08, 0.08), Color("e0457b") if i % 2 else Color("ffd23c"), 4, 6)
	if "pemandu" in d:
		p.kotak(Vector3(TENGAH, LANTAI + 0.02, ZT + 0.75), Vector3(X1 - X0 - 1, 0.012, 0.3), Color("d9a92c"))
		for i in 22:
			p.kotak(Vector3(X0 + 1 + i * 1.05, LANTAI + 0.03, ZT + 0.75), Vector3(0.7, 0.012, 0.05), Color("f0c64c"))
	if "poster" in d:
		p.kotak(Vector3(X0 + 0.08, LANTAI + 0.9, ZT), Vector3(0.04, 1.4, 2.4), Color("f4f1e6"))
		_tulis("PETA RUTE\n13  Ciledug - Tegal Mampang\n13B  Puri Beta - Pancoran\n13E  Puri Beta - Kuningan", Vector3(X0 + 0.12, LANTAI + 1.6, ZT), 2.1, 1.0, Color("1b4f9a"), PI / 2)
		for x: float in [X0 + RUAS * 0.5, X0 + RUAS * 10.5]:
			for sisi: float in [-1.0, 1.0]:
				var z := ZT + (Z1 - ZT - 0.08) * sisi
				p.kotak(Vector3(x, LANTAI + 0.9, z), Vector3(1.1, 1.4, 0.04), Color("e8543c") if x < TENGAH else Color("2a9d8f"))
				_tulis("ANTRE\nITU KEREN" if x < TENGAH else "JAGA\nBARANGMU", Vector3(x, LANTAI + 1.6, z - 0.04 * sisi), 0.95, 0.6, Color.WHITE, PI if sisi > 0 else 0.0)
	if "air" in d:
		var x := X1 - 7.9
		p.kotak(Vector3(x, y, Z0 + 0.45), Vector3(0.38, 0.95, 0.38), PUTIH)
		p.kotak(Vector3(x, y + 0.55, Z0 + 0.65), Vector3(0.24, 0.22, 0.03), Color("3a3c40"))
		for i in 2:
			p.kotak(Vector3(x - 0.06 + i * 0.12, y + 0.7, Z0 + 0.68), Vector3(0.05, 0.05, 0.06), [Color("1f78d1"), Color("c8261c")][i])
		p.silinder(Vector3(x, y + 0.95, Z0 + 0.45), Vector3(x, y + 1.03, Z0 + 0.45), 0.06, 0.15, Color("5fb4e6"), 14)
		p.silinder(Vector3(x, y + 1.03, Z0 + 0.45), Vector3(x, y + 1.4, Z0 + 0.45), 0.15, 0.15, Color("6cc0ee"), 14)
		p.batang(Vector3(x - 0.17, y, Z0 + 0.3), Vector3(x - 0.17, y + 1.75, Z0 + 0.3), 0.04, TUA)
		p.kotak(Vector3(x, y + 1.5, Z0 + 0.3), Vector3(0.4, 0.22, 0.04), Color("1f78d1"))
		_tulis("AIR MINUM\nGRATIS", Vector3(x, y + 1.61, Z0 + 0.33), 0.35, 0.17, Color.WHITE)
		_balok(x, Z0 + 0.45, 0.4, 0.4)
	if "wifi" in d:
		p.batang(Vector3(35.0, 0.15, 20.5), Vector3(35.0, 2.6, 20.5), 0.07, TUA)
		_wifi(p, Vector3(35.0, 2.1, 20.5), 0.0)
		if tingkat >= 3:
			p.batang(Vector3(X1 - 4.6, LANTAI + 2.7, ZT), Vector3(X1 - 4.6, LANTAI + 3.3, ZT), 0.05, TUA)
			_wifi(p, Vector3(X1 - 4.6, LANTAI + 2.25, ZT), PI / 2)
	if "kanopi" in d:
		for sisi: int in [2, -2]:
			var t := Antrean.pintu(sisi)
			var z := signi(sisi)
			_kanopi(p, kaca, t.x - 2.3, t.x + 6.4, t.y - 0.85 * z, t.y + 0.35 * z)
			var x := t.x - 1.65
			p.kotak(Vector3(x, 0.55, t.y - 0.5 * z), Vector3(1.1, 0.06, 0.36), Color("b9bdc0"))
			for s: float in [-0.42, 0.42]:
				p.kotak(Vector3(x + s, 0.15, t.y - 0.5 * z), Vector3(0.06, 0.4, 0.28), ABU)
			_balok(x, t.y - 0.5 * z, 1.1, 0.36)
	if "kipas" in d:
		for x: float in [X0 + 4.4, X0 + 11, X0 + 18]:
			p.batang(Vector3(x, LANTAI + 2.8, ZT), Vector3(x, LANTAI + 3.3, ZT), 0.05, TUA)
			var daun := Perakit.new()
			for i in 4:
				daun.kotak(Vector3(cos(i * PI / 2), 0, sin(i * PI / 2)) * 0.45, Vector3(0.8, 0.02, 0.16), PUTIH, Basis(Vector3.UP, -i * PI / 2))
			var m := _pasang(daun)
			m.position = Vector3(x, LANTAI + 2.78, ZT)
			_kipas.append(m)
	if "musik" in d:
		for x: float in [X0 + 6.4, X0 + 16.6]:
			p.batang(Vector3(x, LANTAI + 2.9, ZT), Vector3(x, LANTAI + 3.3, ZT), 0.05, TUA)
			p.kotak(Vector3(x, LANTAI + 2.45, ZT), Vector3(0.3, 0.48, 0.26), Color("1b1d21"))
			for s: float in [-1.0, 1.0]:
				for k: Array in [[2.6, 0.1], [2.8, 0.05]]:
					p.silinder(Vector3(x, LANTAI + k[0], ZT + 0.13 * s), Vector3(x, LANTAI + k[0], ZT + 0.145 * s), k[1], k[1], Color("8d9396"), 14)
	if "gate" in d:
		_gate(p)
		_mesin_kartu(p)
	if "mesin" in d:
		_mesin(p, X1 - 6.8, Color("c8261c"), "MINUMAN DINGIN", true)
	if "makanan" in d:
		_mesin(p, X1 - 5.65, Color("e08a1e"), "ROTI & CAMILAN", false)
	if "cctv" in d:
		for x: float in [X0 + 1.0, X1 - 1.0]:
			p.batang(Vector3(x, LANTAI + 2.7, ZT + 1.75), Vector3(x, LANTAI + 3.3, ZT + 1.75), 0.05, TUA)
			p.kotak(Vector3(x, LANTAI + 2.55, ZT + 1.75), Vector3(0.34, 0.16, 0.16), PUTIH)
			p.kotak(Vector3(x + (0.18 if x < TENGAH else -0.18), LANTAI + 2.58, ZT + 1.75), Vector3(0.03, 0.1, 0.1), Color("14171c"))

func _wifi(p: Perakit, di: Vector3, putar: float) -> void:
	var b := Basis(Vector3.UP, putar)
	p.kotak(di, Vector3(0.56, 0.24, 0.05), Color("1b4f9a"), b)
	p.kotak(di + Vector3(0, 0.26, 0), Vector3(0.3, 0.06, 0.16), PUTIH, b)
	for s: float in [-0.11, 0.11]:
		p.batang(di + b * Vector3(s, 0.32, 0), di + b * Vector3(s, 0.54, 0), 0.02, Color("14171c"))
	for s: float in [0.0, PI]:
		_tulis("WIFI GRATIS", di + Vector3(0, 0.12, 0) + Basis(Vector3.UP, putar + s) * Vector3(0, 0, 0.04), 0.48, 0.14, Color.WHITE, putar + s)

## Atap bening di atas penumpang yang menunggu bus kecil di trotoar, supaya tidak menutupi kamera.
func _kanopi(p: Perakit, kaca: Perakit, xa: float, xb: float, za: float, zb: float) -> void:
	for i in 3:
		var x := lerpf(xa + 0.2, xb - 0.2, i / 2.0)
		p.kotak(Vector3(x, 0.15, za + 0.1), Vector3(0.12, 2.75, 0.12), TUA)
		p.batang(Vector3(x, 2.85, za), Vector3(x, 2.65, zb), 0.08, TUA)
	for z: float in [za, zb]:
		p.batang(Vector3(xa, 2.85 if z == za else 2.65, z), Vector3(xb, 2.85 if z == za else 2.65, z), 0.08, TUA)
	kaca.kotak(Vector3((xa + xb) / 2, 2.8, (za + zb) / 2), Vector3(xb - xa, 0.03, absf(zb - za)), Color(0.25, 0.55, 0.85, 0.5), Basis(Vector3.RIGHT, atan(0.2 / (zb - za))))

func _mesin(p: Perakit, x: float, warna: Color, tulisan: String, botol: bool) -> void:
	p.kotak(Vector3(x, LANTAI, Z0 + 0.5), Vector3(0.95, 1.85, 0.7), warna)
	p.kotak(Vector3(x - 0.1, LANTAI + 0.6, Z0 + 0.86), Vector3(0.62, 1.05, 0.03), Color("dff2f7"))
	p.kotak(Vector3(x + 0.34, LANTAI + 1.0, Z0 + 0.86), Vector3(0.16, 0.3, 0.03), Color("14171c"))
	p.kotak(Vector3(x - 0.1, LANTAI + 0.2, Z0 + 0.86), Vector3(0.55, 0.2, 0.03), Color("26282b"))
	for r in 3:
		for i in 4:
			var di := Vector3(x - 0.32 + i * 0.15, LANTAI + 0.66 + r * 0.34, Z0 + 0.89)
			var isi: Color = [Color("e2a42a"), Color("2f8a57"), Color("1f6fa8")][(i + r) % 3]
			if botol:
				p.silinder(di, di + Vector3(0, 0.22, 0), 0.045, 0.045, isi, 8)
			else:
				p.kotak(di, Vector3(0.12, 0.2, 0.05), isi)
	_tulis(tulisan, Vector3(x, LANTAI + 1.75, Z0 + 0.86), 0.85, 0.14, Color.WHITE)
	_balok(x, Z0 + 0.5, 0.95, 0.7)

func _mesin_kartu(p: Perakit) -> void:
	var a := Vector3(KARTU.x, LANTAI, Z1 - 0.42)
	p.kotak(a, Vector3(0.8, 1.7, 0.5), Color("e9ecee"))
	p.kotak(a + Vector3(0, 1.42, -0.02), Vector3(0.82, 0.3, 0.52), Color("c8261c"))
	p.kotak(a + Vector3(-0.1, 0.92, -0.26), Vector3(0.46, 0.36, 0.03), Color("14171c"))
	p.kotak(a + Vector3(-0.1, 0.95, -0.28), Vector3(0.4, 0.3, 0.01), Color("2f86c8"))
	p.kotak(a + Vector3(0.27, 0.95, -0.26), Vector3(0.13, 0.2, 0.03), Color("14171c"))
	p.kotak(a + Vector3(-0.1, 0.62, -0.26), Vector3(0.3, 0.06, 0.03), Color("14171c"))
	p.kotak(a + Vector3(-0.1, 0.63, -0.3), Vector3(0.1, 0.01, 0.09), Color("ffc21c"))
	p.kotak(a + Vector3(0.05, 0.3, -0.26), Vector3(0.5, 0.18, 0.03), Color("3a3d42"))
	_tulis("{kartu}", a + Vector3(0, 1.57, -0.29), 0.62, 0.15, Color.WHITE, PI)
	_tulis("BELI & ISI SALDO", a + Vector3(-0.1, 1.2, -0.295), 0.34, 0.07, Color.WHITE, PI)
	_balok(a.x, a.z, 0.8, 0.5)

# ---------- Orang ----------

## Pegawai yang sama tidak dipasang ulang, supaya gerakannya tidak mulai dari awal.
func atur_pegawai(daftar: Array) -> void:
	var gate := "gate" in dekor
	var kini := str(tingkat, gate, daftar)
	if kini == _daftar:
		return
	_daftar = kini
	for o in _pegawai:
		o.queue_free()
	_pegawai.clear()
	_patroli.clear()
	pramusapa.clear()
	var ke := {}
	for p: Dictionary in daftar:
		var j: Dictionary = DataGame.ambil("halte")["pegawai"]["jabatan"].filter(func(x: Dictionary) -> bool: return x["id"] == p["jabatan"])[0]
		var i: int = ke.get(p["jabatan"], 0)
		ke[p["jabatan"]] = i + 1
		var o := Orang.new(j["model"][0 if p["nama"] in j["perempuan"] else 1], "tunggu")
		if p["jabatan"] == "pramusapa":
			pramusapa.append(Pramusapa.new(o, i))
		elif p["jabatan"] in ["security", "cleaning"]:
			var mulai: int = {"security": 9, "cleaning": 1}[p["jabatan"]] + i * 5  # berjauhan sejak awal
			o.position = Antrean.titik(KELILING[mulai])
			_patroli.append([o, mulai, 1.1 if p["jabatan"] == "security" else 0.75, 0.0])
		else:
			var t: Vector2 = POS["gate" if gate else "loket" if tingkat >= 5 else "konter"][i]
			o.position = Antrean.titik(t / Lahan.METER)
			o.rotation.y = PI if t.y > 830 else 0.0
			if gate:
				o.rotation.y = PI / 2 if i == 0 else PI * 0.75
		var l := Perakit.tulis("%s\n%s" % [p["nama"], "Penjaga Gate" if gate and j["id"] == "loket" else j["nama"]], 0.4, 0.085, Color("ffe9a6"))
		l.outline_size = 16
		l.alpha_cut = Label3D.ALPHA_CUT_DISABLED  # garis tepi menutupi huruf kalau dipotong
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position.y = 2.0
		l.visibility_range_end = 9
		o.add_child(l)
		if p["jabatan"] == "cleaning":
			var s := Perakit.new()
			s.batang(Vector3(0, 0.1, 0.45), Vector3(0, 0.1, -0.7), 0.025, Color("a87443"), 8)
			s.kotak(Vector3(0, 0.04, -0.75), Vector3(0.3, 0.12, 0.2), Color("d9b45a"))
			o.alat.add_child(s.jadi())
		add_child(o)
		_pegawai.append(o)

## Papan dan dua tukang di samping halte selama ada yang dikerjakan. Teks kosong = selesai.
func tandai_proyek(teks: String) -> void:
	_papan.visible = teks != ""
	_papan.text = teks
	if teks == "":
		for o in _tukang:
			o.queue_free()
		_tukang.clear()
	elif _tukang.is_empty():
		for i in 2:
			var o := Orang.new("raka")
			o.position = Vector3(X1 + 1.0 + i * 1.7, 0.15, 20.9 + i * 0.3)
			o.rotation.y = -PI / 2 if i == 0 else PI
			var p := Perakit.new()
			p.batang(Vector3(0, 0.08, -0.08), Vector3(0, 0.08, 0.26), 0.034, Color("a87443"), 10)
			p.kotak(Vector3(0, 0.0, 0.26), Vector3(0.05, 0.15, 0.05), Color("5d666b"))
			o.alat.add_child(p.jadi())
			add_child(o)
			_tukang.append(o)

# ---------- Kamera ----------

static func di_dalam(p: Vector3) -> bool:
	return p.x > X0 and p.x < X1 and p.z > Z0 and p.z < Z1

## Kamera pemain yang di dalam halte tetap di dalam; dari luar tidak menembus dinding dan atap.
static func menutup(p: Vector3, dari: Vector3) -> bool:
	if Lahan.kedua and _menutup(p, dari, 7):
		return true
	return _menutup(Lahan.pose() * p, Lahan.pose() * dari, Lahan.tingkat)

static func _menutup(p: Vector3, dari: Vector3, t: int) -> bool:
	if t < 5 and absf(p.x - Lahan.LOKET.x / Lahan.METER - 0.2) < 1.1 and absf(p.z - Lahan.LOKET.y / Lahan.METER + 0.35) < 1.1 and p.y > 2.2 and p.y < 3.0:
		return true  # payung meja tiket
	if t < 3:
		return false
	var di_atap := p.x > X0 - 0.2 and p.x < X1 + 0.2 and p.z > Z0 - 0.2 and p.z < Z1 + 0.2 and p.y > 4.0 and p.y < 5.7
	if di_atap or (p.x > X1 and p.x < 50.2 and p.z > 18.2 and p.z < 20.5 and p.y > 2.7 and p.y < 4.0):
		return true
	if t < 4:
		return false
	var masuk := p.x > X0 - 0.2 and p.x < X1 + 0.2 and p.z > Z0 + 0.15 and p.z < Z1 - 0.15
	return (not masuk and p.x < X1 + 0.2) if di_dalam(dari) else (p.x > X0 - 0.2 and p.x < X1 and p.z > Z0 - 0.2 and p.z < Z1 + 0.2 and p.y < 5)
