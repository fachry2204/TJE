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
const TUA := Color("4c4e55")
const PUTIH := Color("e3e6e6")
const KREM := Color("e6dfc6")
const POS := {"loket": [Vector2(1130, 898), Vector2(1170, 898)], "konter": [Lahan.LOKET + Vector2(-14, -26), Lahan.LOKET + Vector2(16, -26)]}
## Rute keliling security dan petugas kebersihan (x, z): dua sisi peron, turun lewat ramp, pelataran bawah, lalu naik lagi.
const KELILING: Array[Vector2] = [Vector2(29.9, 19.75), Vector2(24.5, 20.15), Vector2(17.0, 20.15), Vector2(10.7, 20.15), Vector2(10.7, 21.25), Vector2(17.0, 21.25), Vector2(24.5, 21.25), Vector2(29.9, 21.2), Vector2(29.9, 19.66), Vector2(31.6, 19.66), Vector2(41.0, 19.4), Vector2(41.6, 21.35), Vector2(36.0, 21.35), Vector2(41.6, 21.35), Vector2(41.0, 19.4), Vector2(31.6, 19.66)]

var kota: Kota
var tingkat := 0
var dekor: Array = []
## Benda yang tidak bisa ditembus pemain, dalam piksel peta.
var halangan: Array[Rect2] = []
var _isi := Node3D.new()
var _huruf: Node3D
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
		_huruf.rotation.y = 0.0 if k.global_position.z > ZT else PI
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
	var p := Perakit.new()
	var kaca := Perakit.new()
	_dasar(p, t)
	if t >= 2:
		_ramp(p)
	if t >= 3:
		_atap(p, t)
	if t >= 4:
		_dinding(p, kaca, t)
	if t >= 5:
		_loket(p)
	else:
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
	halangan.append(Rect2((x - w / 2) * Lahan.METER, (y - d / 2) * Lahan.METER, w * Lahan.METER, d * Lahan.METER))

# ---------- Bagian bangunan ----------

func _dasar(p: Perakit, t: int) -> void:
	if t < 2:
		_tanda(p, Vector2(Lalin.HALTE_X / Lahan.METER + 1.2, Z0 + 0.35))
		_tanda(p, Vector2(Lalin.HALTE_X / Lahan.METER - 1.2, Z1 - 0.35))
		return
	_tanda(p, Vector2(Lalin.HENTI_BAWAH[1] / Lahan.METER - 0.8, Z0 + 0.25))
	_tanda(p, Vector2(Lalin.HENTI_BAWAH[-1] / Lahan.METER - 1.2, Z1 - 0.35))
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

## Tiang BUS STOP di depan moncong bus yang berhenti.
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

func _gate(p: Perakit) -> void:
	for i in 4:
		var z := Z0 + 0.75 + i * 1.03
		p.kotak(Vector3(X1 - 2.2, LANTAI, z), Vector3(1.1, 0.95, 0.24), Color("d9dcdd"))
		p.kotak(Vector3(X1 - 1.85, LANTAI + 0.95, z), Vector3(0.24, 0.14, 0.2), Color("1b4f9a"))
		_balok(X1 - 2.2, z, 1.1, 0.24)
		if i in [1, 2]:  # celah paling utara dibiarkan terbuka untuk manager
			p.batang(Vector3(X1 - 2.2, LANTAI + 0.65, z + 0.1), Vector3(X1 - 2.2, LANTAI + 0.65, z + 0.75), 0.05, Color("c8261c"))
			_balok(X1 - 2.2, z + 0.5, 0.3, 0.8)
		for s: float in [-1.0, 1.0]:  # layar tap dan kode QR di dua ujung mesin
			p.kotak(Vector3(X1 - 2.2 + 0.4 * s, LANTAI + 0.95, z), Vector3(0.05, 0.3, 0.22), Color("14171c"))
			for k in 9:
				if k % 2 == 0:
					p.kotak(Vector3(X1 - 2.2 + 0.43 * s, LANTAI + 1.03 + (k / 3) * 0.05, z - 0.05 + (k % 3) * 0.05), Vector3(0.01, 0.045, 0.045), Color.WHITE)
	p.kotak(Vector3(X1 - 2.2, LANTAI + 2.3, ZT), Vector3(0.1, 0.42, 3.4), Color("1b4f9a"))
	for z: float in [ZT - 1.5, ZT + 1.5]:
		p.batang(Vector3(X1 - 2.2, LANTAI + 2.7, z), Vector3(X1 - 2.2, LANTAI + 3.3, z), 0.05, TUA)
	for s: float in [-1.0, 1.0]:
		_tulis("TAP MASUK:  E-MONEY  |  FLASH  |  QRIS", Vector3(X1 - 2.2 + 0.07 * s, LANTAI + 2.51, ZT), 3.2, 0.24, Color.WHITE, PI / 2 * s)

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
		p.kotak(Vector3(x, y + 1.5, Z0 + 0.3), Vector3(0.62, 0.34, 0.04), Color("1f78d1"))
		_tulis("AIR MINUM\nGRATIS", Vector3(x, y + 1.67, Z0 + 0.33), 0.55, 0.28, Color.WHITE)
		_balok(x, Z0 + 0.45, 0.4, 0.4)
	if "wifi" in d:
		p.batang(Vector3(35.0, 0.15, 20.5), Vector3(35.0, 2.6, 20.5), 0.07, TUA)
		_wifi(p, Vector3(35.0, 2.1, 20.5), 0.0)
		if tingkat >= 3:
			p.batang(Vector3(X1 - 4.6, LANTAI + 2.7, ZT), Vector3(X1 - 4.6, LANTAI + 3.3, ZT), 0.05, TUA)
			_wifi(p, Vector3(X1 - 4.6, LANTAI + 2.25, ZT), PI / 2)
	if "kanopi" in d:
		_kanopi(p, kaca, 34.9, 41.6, 20.8, 22.8)
		for x: float in [37.14, 39.14]:  # di antara pot bunga
			p.kotak(Vector3(x, 0.55, Z1 - 1.0), Vector3(1.3, 0.06, 0.36), Color("b9bdc0"))
			for s: float in [-0.5, 0.5]:
				p.kotak(Vector3(x + s, 0.15, Z1 - 1.0), Vector3(0.06, 0.4, 0.28), ABU)
			_balok(x, Z1 - 1.0, 1.3, 0.36)
		if tingkat < 3:  # sesudah itu sisi ini sudah tertutup lorong beratap
			_kanopi(p, kaca, 41.0, 46.9, 18.5, 20.2)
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
		var lagu := SuaraKota._pemutar(5.0)
		lagu.stream = SuaraKota.ambil("musik_halte", true)
		lagu.volume_db = -14
		lagu.position = Vector3(TENGAH, LANTAI + 2.6, ZT)
		lagu.autoplay = true
		_isi.add_child(lagu)
	if "gate" in d:
		_gate(p)
	if "mesin" in d:
		_mesin(p, X1 - 6.8, Color("c8261c"), "MINUMAN DINGIN", true)
	if "makanan" in d:
		_mesin(p, X1 - 5.65, Color("e08a1e"), "ROTI & CAMILAN", false)
	if "cctv" in d:
		for x: float in [X0 + 1.0, X1 - 1.0]:
			p.batang(Vector3(x, LANTAI + 2.7, ZT), Vector3(x, LANTAI + 3.3, ZT), 0.05, TUA)
			p.kotak(Vector3(x, LANTAI + 2.55, ZT), Vector3(0.34, 0.16, 0.16), PUTIH)
			p.kotak(Vector3(x + (0.18 if x < TENGAH else -0.18), LANTAI + 2.58, ZT), Vector3(0.03, 0.1, 0.1), Color("14171c"))

func _wifi(p: Perakit, di: Vector3, putar: float) -> void:
	var b := Basis(Vector3.UP, putar)
	p.kotak(di, Vector3(1.0, 0.42, 0.05), Color("1b4f9a"), b)
	p.kotak(di + Vector3(0, 0.44, 0), Vector3(0.3, 0.06, 0.16), PUTIH, b)
	for s: float in [-0.11, 0.11]:
		p.batang(di + b * Vector3(s, 0.5, 0), di + b * Vector3(s, 0.72, 0), 0.02, Color("14171c"))
	for s: float in [0.0, PI]:
		_tulis("WIFI GRATIS", di + Vector3(0, 0.21, 0) + Basis(Vector3.UP, putar + s) * Vector3(0, 0, 0.04), 0.9, 0.28, Color.WHITE, putar + s)

## Atap bening di atas penumpang yang menunggu di pelataran bawah, supaya tidak menutupi kamera.
func _kanopi(p: Perakit, kaca: Perakit, xa: float, xb: float, za: float, zb: float) -> void:
	for i in 3:
		var x := lerpf(xa + 0.2, xb - 0.2, i / 2.0)
		p.kotak(Vector3(x, 0.15, za + 0.1), Vector3(0.12, 2.75, 0.12), TUA)
		p.batang(Vector3(x, 2.85, za), Vector3(x, 2.65, zb), 0.08, TUA)
	for z: float in [za, zb]:
		p.batang(Vector3(xa, 2.85 if z == za else 2.65, z), Vector3(xb, 2.85 if z == za else 2.65, z), 0.08, TUA)
	kaca.kotak(Vector3((xa + xb) / 2, 2.8, (za + zb) / 2), Vector3(xb - xa, 0.03, zb - za), Color(0.25, 0.55, 0.85, 0.5), Basis(Vector3.RIGHT, atan(0.2 / (zb - za))))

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

# ---------- Orang ----------

## Pegawai yang sama tidak dipasang ulang, supaya gerakannya tidak mulai dari awal.
func atur_pegawai(daftar: Array) -> void:
	var kini := str(tingkat, daftar)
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
			var t: Vector2 = POS["loket" if tingkat >= 5 else "konter"][i]
			o.position = Kota.di(t.x, t.y, Lahan.tinggi(t) + 0.02)
			o.rotation.y = PI if t.y > 830 else 0.0
		var l := Perakit.tulis("%s\n%s" % [p["nama"], j["nama"]], 0.6, 0.13, Color("ffe9a6"))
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
	var t := Lahan.tingkat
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
