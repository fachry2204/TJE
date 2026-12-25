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
const LORONG_UJUNG := 50.0  ## lorong bertemu zebra cross
const TENGAH_ZEBRA := Vector3(51.625, 0, 20.6875)  ## titik putar kedua halte utama, lihat Lahan.CERMIN
const TANGGA := X1 + 1.9  ## kaki tangga keluar
const ZK := 21.05  ## tengah tangga keluar
const LORONG: Array[float] = [19.665, 20.695, 21.725]  ## z lorong gate: masuk, masuk, keluar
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
## Rute keliling security dan petugas kebersihan (x, z): dua sisi peron, turun lewat tangga, pelataran bawah, lalu naik lewat ramp.
const KELILING: Array[Vector2] = [Vector2(27.6, 19.75), Vector2(24.5, 20.15), Vector2(17.0, 20.15), Vector2(10.7, 20.15), Vector2(10.7, 21.25), Vector2(17.0, 21.25), Vector2(24.5, 21.25), Vector2(27.2, 21.2), Vector2(27.2, 19.66), Vector2(30.4, 19.66), Vector2(30.6, ZK), Vector2(35.8, ZK), Vector2(41.6, 21.35), Vector2(41.0, 19.4), Vector2(31.6, 19.66)]

var kota: Kota
var id := "utama1"
var keliling_di: Array[Vector2] = KELILING
var tingkat := 0
var dekor: Array = []
var mutu: Dictionary = {}  ## level tiap dekorasi
## Benda yang tidak bisa ditembus pemain, dalam piksel peta.
var halangan: Array[Rect2] = []
var _isi := Node3D.new()
var _huruf: Node3D
var _papan_isi: Dictionary = DataGame.ambil("rute")["papan"]
var _rute_pintu: Array = DataGame.ambil("rute")["rute"].slice(0, 2).map(func(r: Dictionary) -> String: return r["kode"])
static var _paving := Perakit.foto("concrete_pavers_02", 2.0, 1.0)
static var _seng := Perakit.foto("corrugated_iron_02", 1.6)
var _daftar := ""  ## pegawai yang sedang terpasang
var _pegawai: Array[Orang] = []
var pramusapa: Array[Pramusapa] = []
var _tukang: Array[Orang] = []
var _patroli: Array = []  ## tiap isi: [Orang, nomor titik tujuan, laju, sisa berhenti]
var _papan := Label3D.new()
var _acak := RandomNumberGenerator.new()
var _waktu := 0.0
var _kipas: Array[MeshInstance3D] = []
var _led: Perakit  ## bagian yang menyala sendiri
var _slide: Array = []  ## tiap isi: [bahan layar, gambar, urutan awal]

func _init(k: Kota, tempat := "utama1") -> void:
	kota = k
	id = tempat
	_acak.seed = 5
	_papan.font = Gaya.TEBAL
	_papan.font_size = 56
	_papan.outline_size = 16
	_papan.pixel_size = 0.0024
	_papan.modulate = Color("ffc21c")
	_papan.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_papan.position = Vector3(X1 + 2.6, 2.35, 22.4)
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
	for s: Array in _slide:
		var g: Array = s[1]
		(s[0] as StandardMaterial3D).albedo_texture = g[(int(_waktu / 6.0) + s[2]) % g.size()]
	for i in _tukang.size():
		if fmod(_waktu + i * 0.7, 1.4) < delta:
			_tukang[i].ayun_palu()
	Lahan.kedua = id == "utama2"
	for r: Array in _patroli:
		keliling(r, delta, keliling_di)
	Lahan.kedua = false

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
		r[3] = 0.0 if kini.x > 29.5 and kini.x < 41.5 and kini.y < 21.3 else randf_range(1.5, 4.0)  # tidak berhenti di ramp dan tangga

static func lantai(t: int) -> float:
	return LANTAI if t >= 2 else 0.15

## Halte yang sama dan dekorasi yang sama tidak dibangun dua kali.
func bangun(t: int, d: Array, m := {}) -> void:
	if t == tingkat and d == dekor and m == mutu:
		return
	tingkat = t
	dekor = d.duplicate()
	mutu = m.duplicate()
	Lahan.kedua = id == "utama2"
	_gambar(t, d)
	Lahan.kedua = false

## Level 1 sampai 10 dalam tiga bentuk: 1-3, 4-6, 7-10.
static func bentuk(lv: int) -> int:
	return 3 if lv >= 7 else 2 if lv >= 4 else 1

func _bersihkan() -> void:
	_isi.queue_free()
	_isi = Node3D.new()
	add_child(_isi)
	_huruf = null
	kota.lupakan_lampu(self)
	halangan.clear()
	_kipas.clear()
	_slide.clear()
	_led = Perakit.new()
	_led.kotak(Vector3(TENGAH, -2, ZT), Vector3(0.1, 0.1, 0.1), Color.BLACK)  # supaya mesh tidak pernah kosong

func _gambar(t: int, d: Array) -> void:
	Lahan.tingkat = t
	Lahan.gate = bentuk(int(mutu.get("gate", 1))) if "gate" in d else 0
	_bersihkan()
	var p := Perakit.new()
	var kaca := Perakit.new()
	_dasar(p, t)
	if t >= 2:
		_ramp(p)
		_tangga(p, t)
	if t >= 3:
		_atap(p, t)
		_atap_keluar(p, kaca)
	if t >= 3:
		_papan_arah(p, X1 - 1.7)
		_papan_arah(p, X0 + 9.3)
	if t >= 4:
		_dinding(p, kaca, t)
		for sisi: float in [-1.0, 1.0]:
			_layar_rute(X0 + 5.5 * RUAS, sisi)
	if t >= 5 and not "gate" in d:
		_loket(p)
	elif t >= 2 and t < 5:
		_konter(p)
	if t >= 6:
		_listrik(p)
	if "neon" in d:
		_nama_halte(p, int(mutu.get("neon", 1)))
	_dekorasi(p, kaca, d)
	_selesaikan(p, kaca)

func _selesaikan(p: Perakit, kaca: Perakit) -> void:
	_pasang(p)
	var ml := StandardMaterial3D.new()
	ml.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ml.vertex_color_use_as_albedo = true
	ml.vertex_color_is_srgb = true
	_pasang(_led, ml).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	if t < 2:
		return
	p.kotak(Vector3(TENGAH, 0.1, ZT), Vector3(X1 - X0 - 0.5, LANTAI - 0.4, Z1 - Z0 - 0.5), Color("46474b"))
	p.kotak(Vector3(TENGAH, LANTAI - 0.42, ZT), Vector3(X1 - X0 + 0.04, 0.35, Z1 - Z0 + 0.04), Color("76777a"))
	for i in 12:
		p.kotak(Vector3(X0 + i * RUAS, LANTAI - 0.75, ZT), Vector3(0.3, 0.34, Z1 - Z0 - 0.1), Color("5d5f63"))
	var ubin := Perakit.new()
	ubin.kotak(Vector3(TENGAH, LANTAI - 0.06, ZT), Vector3(X1 - X0 + 0.1, 0.07, Z1 - Z0 + 0.1), Color("b9b5aa"))
	_pasang(ubin, kota.bahan["ubin"])
	# nat ubin dan jalur pemandu tunanetra di tengah peron
	for i in 40:
		p.kotak(Vector3(X0 + 0.3 + i * 0.6, LANTAI + 0.008, ZT), Vector3(0.012, 0.004, Z1 - Z0 - 0.3), Color("77746c"))
	for i in 7:
		p.kotak(Vector3(TENGAH, LANTAI + 0.008, Z0 + 0.5 + i * 0.6), Vector3(X1 - X0 - 0.3, 0.004, 0.012), Color("77746c"))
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
			p.batang(Vector3(X1, LANTAI + t, ZR + s), Vector3(X1 + 1.4, LANTAI + t, ZR + s), 0.055, KREM, 8)
			p.batang(Vector3(X1 + 1.4, LANTAI + t, ZR + s), Vector3(RAMP, 0.17 + t, ZR + s), 0.055, KREM, 8)
		for i in 17:
			var x := lerpf(X1, RAMP, i / 16.0)
			var y := lerpf(LANTAI, 0.17, clampf((x - X1 - 1.4) / (RAMP - X1 - 1.4), 0, 1))
			p.batang(Vector3(x, y, ZR + s), Vector3(x, y + 0.9, ZR + s), 0.045, KREM)
	# kaki ramp diteruskan rata sampai zebra cross, berpagar di sisi jalan
	var panjang := LORONG_UJUNG - RAMP
	var tengah := (LORONG_UJUNG + RAMP) / 2
	p.kotak(Vector3(tengah, 0.1, ZR), Vector3(panjang, 0.075, 1.7), Color("8b8d90"))
	for t: float in [0.45, 0.9]:
		p.batang(Vector3(RAMP, 0.17 + t, ZR - 0.85), Vector3(LORONG_UJUNG, 0.17 + t, ZR - 0.85), 0.055, KREM, 8)
	for i in 9:
		var x := lerpf(RAMP, LORONG_UJUNG, i / 8.0)
		p.batang(Vector3(x, 0.17, ZR - 0.85), Vector3(x, 1.07, ZR - 0.85), 0.045, KREM)
	_balok(tengah, ZR - 0.85, panjang, 0.1)

## Tangga turun di samping ramp, supaya yang keluar tidak berpapasan dengan yang masuk.
func _tangga(p: Perakit, t: int) -> void:
	const L := 1.5
	const N := 5
	for i in N:
		var a := X1 + i * (TANGGA - X1) / N
		var tinggi := lerpf(LANTAI, 0.15, float(i + 1) / (N + 1))
		var w := (TANGGA - X1) / N
		p.kotak(Vector3(a + w / 2, 0.1, ZK), Vector3(w, tinggi - 0.1, L), Color("8b8d90"))
		p.kotak(Vector3(a + w - 0.03, tinggi, ZK), Vector3(0.06, 0.008, L), KUNING)
	for s: float in [-L / 2, L / 2]:
		for g: float in [0.45, 0.9]:
			p.batang(Vector3(X1, LANTAI + g, ZK + s), Vector3(TANGGA, 0.15 + g, ZK + s), 0.05, KREM, 8)
		for i in 5:
			var f := i / 4.0
			p.batang(Vector3(lerpf(X1, TANGGA, f), 0.15, ZK + s), Vector3(lerpf(X1, TANGGA, f), lerpf(LANTAI, 0.15, f) + 0.9, ZK + s), 0.045, KREM)
	for g: float in [0.45, 0.9]:  # sisa tepi peron ditutup pagar
		p.batang(Vector3(X1, LANTAI + g, ZK + L / 2), Vector3(X1, LANTAI + g, Z1), 0.05, KREM, 8)
	if t < 3:
		return
	p.kotak(Vector3(X1 + 2.4, 3.42, 21.7), Vector3(0.12, 0.12, 2.4), TUA)  # gantungan papan KELUAR
	for a: Array in [[ZR, PI / 2, "MASUK", Color("1f9d57")], [ZK, PI / 2, "KHUSUS KELUAR", Color("c8261c")], [ZR, -PI / 2, "KHUSUS MASUK", Color("c8261c")], [ZK, -PI / 2, "KELUAR", Color("1f9d57")]]:
		var luar: bool = a[1] > 0
		var g := _bidang(Vector3(X1 + (2.56 if luar else 0.1), 3.42, a[0]), a[1], Vector2(0.95, 0.2), a[3])
		_baris(g[0], a[2], -0.42, 0, 0.84, 0.13, Color.WHITE)
		g[0].add_child(g[1].jadi())

func _atap(p: Perakit, t: int) -> void:
	var ya := LANTAI + 3.3
	for z: float in [Z0, Z1]:
		for i in 12:
			var kx := X0 + i * RUAS
			for s: float in [-1.0, 1.0]:
				p.kotak(Vector3(kx + 0.085 * s, LANTAI - 0.05, z), Vector3(0.03, 3.4, 0.2), ABU)
				for k: float in [-0.07, 0.07]:
					p.silinder(Vector3(kx + 0.13 * s, LANTAI + 0.03, z + k), Vector3(kx + 0.13 * s, LANTAI + 0.06, z + k), 0.013, 0.013, Color("a9adb0"), 6)
			p.kotak(Vector3(kx, LANTAI - 0.05, z), Vector3(0.17, 3.4, 0.12), TUA)
			p.kotak(Vector3(kx, LANTAI + 0.012, z), Vector3(0.32, 0.02, 0.22), Color("8b8e92"))
		p.batang(Vector3(X1 - 0.4, LANTAI, z + signf(z - ZT) * 0.05), Vector3(X1 + 0.6, ya, z + signf(z - ZT) * 0.05), 0.32, TUA)
	# lis atap: seng polos dulu, merah bata setelah dicat
	var cat := t >= 7
	p.limas(Vector3(X0 - 0.1, ya, Z0 - 0.1), Vector3(X1 + 0.1, ya + 0.95, Z1 + 0.1), 0.38, Color("b9452f") if cat else Color("9aa0a4"), Color("a3a29c"))
	p.kotak(Vector3(TENGAH, ya + 0.95, ZT), Vector3(X1 - X0 + 0.3, 0.07, Z1 - Z0 + 0.3), Color("d9694d") if cat else Color("b4babd"))
	p.kotak(Vector3(TENGAH, ya + 1.02, ZT), Vector3(X1 - X0 - 0.3, 0.03, Z1 - Z0 - 0.3), Color("9d9c96"))
	for z: float in [-1.0, 1.0]:
		var tepi := ZT + z * ((Z1 - Z0) / 2 + 0.1)
		for i in 21:
			var x := X0 + i * (X1 - X0) / 20.0
			p.batang(Vector3(x, ya + 0.02, tepi + z * 0.385), Vector3(x, ya + 0.94, tepi + z * 0.012), 0.022, Color("7d2c1e") if cat else Color("6f7478"))
		p.kotak(Vector3(TENGAH, ya - 0.09, tepi + z * 0.36), Vector3(X1 - X0 + 0.9, 0.1, 0.1), Color("c9ccca"))
		p.kotak(Vector3(TENGAH, ya - 0.05, tepi + z * 0.17), Vector3(X1 - X0 + 0.5, 0.05, 0.36), Color("8d9194"))
		for i: int in [1, 5, 9]:
			var x := X0 + i * RUAS + 0.17
			p.batang(Vector3(x, ya - 0.06, tepi + z * 0.3), Vector3(x, ya - 0.3, tepi + z * 0.03), 0.07, Color("c9ccca"), 8)
			p.batang(Vector3(x, ya - 0.3, tepi + z * 0.03), Vector3(x, 0.2, tepi + z * 0.03), 0.07, Color("c9ccca"), 8)
	var plafon := Perakit.new()
	plafon.kotak(Vector3(TENGAH, ya - 0.05, ZT), Vector3(X1 - X0, 0.03, Z1 - Z0), Color("e4e6e4"))
	_pasang(plafon, _seng)
	for i in 12:
		p.kotak(Vector3(X0 + i * RUAS, ya - 0.22, ZT), Vector3(0.09, 0.17, Z1 - Z0 - 0.1), Color("8f9396"))
	for z: float in [-1.3, 0.0, 1.3]:
		p.kotak(Vector3(TENGAH, ya - 0.11, ZT + z), Vector3(X1 - X0 - 0.1, 0.06, 0.06), Color("a6aaac"))
	p.batang(Vector3(X0 + 0.2, ya - 0.26, ZT + 0.5), Vector3(X1 - 0.2, ya - 0.26, ZT + 0.5), 0.035, Color("d6d8d6"), 6)
	# lorong beratap satu garis dari peron sampai zebra cross, bertemu lorong halte sebelah di atas zebra
	p.kotak(Vector3((X1 + LORONG_UJUNG) / 2, 3.6, ZR), Vector3(LORONG_UJUNG - X1 + 0.4, 0.22, 2.3), TUA)
	for i in 8:
		for s: float in ([-1.0, 1.0] if i < 3 else [-1.0]):
			p.kotak(Vector3(lerpf(X1 + 0.4, LORONG_UJUNG - 0.2, i / 7.0), 0.15, ZR + s), Vector3(0.18, 3.5, 0.18), ABU)
	# Atap zebra digambar sama persis oleh kedua halte, jadi tetap utuh walau baru satu yang jadi.
	p.kotak(Vector3(TENGAH_ZEBRA.x, 3.6, TENGAH_ZEBRA.z), Vector3(3.5, 0.22, 4.9), TUA)
	for x: float in [-1.6, 1.6]:
		for z: float in [-2.3, 2.3]:
			p.kotak(TENGAH_ZEBRA + Vector3(x, 0.15, z), Vector3(0.18, 3.5, 0.18), ABU)

## Atap bening jalur keluar, dari tangga sampai zebra cross, menempel ke atap ramp supaya pelatarannya tetap terang.
func _atap_keluar(p: Perakit, kaca: Perakit) -> void:
	const DALAM := 20.45
	const LUAR := 22.95
	const N := 7
	for i in N + 1:
		var x := lerpf(X1 + 0.4, LORONG_UJUNG - 0.2, float(i) / N)
		p.kotak(Vector3(x, 0.15, 22.82), Vector3(0.14, 3.38, 0.14), ABU)
		p.batang(Vector3(x, 3.68, DALAM), Vector3(x, 3.52, LUAR), 0.09, TUA)
		_balok(x, 22.82, 0.14, 0.14)
	p.batang(Vector3(X1, 3.52, LUAR), Vector3(LORONG_UJUNG, 3.52, LUAR), 0.11, TUA)
	kaca.kotak(Vector3((X1 + LORONG_UJUNG) / 2, 3.64, (DALAM + LUAR) / 2), Vector3(LORONG_UJUNG - X1, 0.03, LUAR - DALAM + 0.1), Color(0.25, 0.55, 0.85, 0.5), Basis(Vector3.RIGHT, atan(0.16 / (LUAR - DALAM))))
	kota.teduhi(Vector3(X0 - 0.4, 0, Z0 - 0.4), Vector3(X1 + 0.4, LANTAI + 3.3, Z1 + 0.4), _isi)
	kota.teduhi(Vector3(X1, 0, ZR - 1.15), Vector3(LORONG_UJUNG + 0.2, 3.5, LUAR), _isi)
	kota.teduhi(TENGAH_ZEBRA + Vector3(-1.75, 0, -2.45), TENGAH_ZEBRA + Vector3(1.75, 3.6, 2.45), _isi)

func _dinding(p: Perakit, kaca: Perakit, t: int) -> void:
	for sisi: float in [-1.0, 1.0]:
		var z := Z0 if sisi < 0 else Z1
		var putar := 0.0 if sisi > 0 else PI
		for i in 11:
			var a := X0 + i * RUAS + 0.1
			var c := a + RUAS / 2 - 0.1
			var w := RUAS - 0.2
			# jalusi di atas semua ruas
			_jalusi(p, c, LANTAI + 2.5, z, w, 5, sisi)
			p.kotak(Vector3(c, LANTAI + 3.02, z), Vector3(w, 0.26, 0.07), Color("b7bab9"))
			p.kotak(Vector3(c, LANTAI + 3.02, z), Vector3(0.015, 0.26, 0.078), TUA)
			for y: float in [2.44, 2.98]:
				p.kotak(Vector3(c, LANTAI + y, z), Vector3(w, 0.045, 0.12), ABU)
			if i in [2, 4, 6]:
				for s: float in [-1.0, 1.0]:
					p.kotak(Vector3(c + s * (w / 2 - 0.06), LANTAI, z), Vector3(0.12, 2.45, 0.14), PUTIH)
					kaca.kotak(Vector3(c + s * (w / 2 - 0.22), LANTAI + 0.1, z - 0.1 * sisi), Vector3(0.34, 2.2, 0.03), Color(0.55, 0.72, 0.78, 0.45))
				p.kotak(Vector3(c, LANTAI + 2.2, z), Vector3(w, 0.24, 0.16), Color("4a4fa8"))
				p.kotak(Vector3(c, LANTAI - 0.04, z + 0.12 * sisi), Vector3(w, 0.06, 0.42), Color("e3b52c"))
				# kanopi kecil bertulang siku di atas pintu
				p.kotak(Vector3(c, LANTAI + 2.52, z + 0.35 * sisi), Vector3(RUAS + 0.1, 0.05, 0.75), Color("c8553a"), Basis(Vector3.RIGHT, 0.32 * sisi))
				p.kotak(Vector3(c, LANTAI + 2.37, z + 0.7 * sisi), Vector3(RUAS + 0.12, 0.1, 0.03), Color("a5402a"))
				for s: float in [-0.95, 0.0, 0.95]:
					p.batang(Vector3(c + s, LANTAI + 2.3, z + 0.08 * sisi), Vector3(c + s, LANTAI + 2.42, z + 0.66 * sisi), 0.035, TUA)
					p.batang(Vector3(c + s, LANTAI - 0.4, z + 0.03 * sisi), Vector3(c + s, LANTAI - 0.04, z + 0.28 * sisi), 0.05, TUA)
				# rel pintu geser, garis kuning berbintik, dan bulatan nomor rute di tiang
				p.kotak(Vector3(c, LANTAI + 2.14, z - 0.1 * sisi), Vector3(w, 0.07, 0.08), Color("a9adb0"))
				p.kotak(Vector3(c, LANTAI + 0.008, z - 0.42 * sisi), Vector3(w, 0.014, 0.4), Color("d8a92e"))
				for k in 3:
					for j in 13:
						p.kotak(Vector3(c + (j - 6) * 0.145, LANTAI + 0.02, z - (0.3 + k * 0.12) * sisi), Vector3(0.05, 0.008, 0.05), Color("f0c752"))
				for k: int in _rute_pintu.size():
					var l := Perakit.tulis(_rute_pintu[k], 0.13, 0.1, Color.WHITE)
					var di := Vector3(c - RUAS / 2 * sisi, LANTAI + 1.95 - k * 0.23, z + 0.1 * sisi)
					p.silinder(di, di + Vector3(0, 0, 0.02 * sisi), 0.098, 0.098, Color("2368b8") if k == 0 else UNGU, 20)
					l.position = di + Vector3(0, 0, 0.028 * sisi)
					l.rotation.y = putar
					_isi.add_child(l)
				var l := Perakit.tulis("HATI-HATI MELANGKAH", w * 0.9, 0.14, Color("2a2418"))
				l.position = Vector3(c, LANTAI + 0.025, z + 0.13 * sisi)
				l.rotation = Vector3(-PI / 2, putar, 0)
				_isi.add_child(l)
				continue
			if i in [0, 10]:
				p.kotak(Vector3(c, LANTAI, z), Vector3(w, 2.45, 0.08), Color("c9cac5"))
				p.kotak(Vector3(c, LANTAI, z), Vector3(0.05, 2.45, 0.11), ABU)
				p.kotak(Vector3(c, LANTAI + 1.22, z), Vector3(w, 0.02, 0.09), TUA)
				for k: float in [-0.93, -0.08, 0.08, 0.93]:  # paku keling pelat
					for j in 7:
						p.kotak(Vector3(c + k, LANTAI + 0.12 + j * 0.36, z), Vector3(0.022, 0.022, 0.095), Color("8f9396"))
				continue
			if i in [1, 8]:  # jalusi penuh seperti aslinya, dengan rangka di tengah
				_jalusi(p, c, LANTAI + 0.06, z, w, 22, sisi)
				p.kotak(Vector3(c, LANTAI, z), Vector3(0.05, 2.45, 0.12), ABU)
				continue
			kaca.kotak(Vector3(c, LANTAI, z), Vector3(w, 2.45, 0.02), Color(0.55, 0.72, 0.78, 0.33))
			for k in 4:
				p.kotak(Vector3(a + k * (w - 0.05) / 3 + 0.02, LANTAI, z), Vector3(0.045, 2.45, 0.08), Color("d5d3c6"))
				p.kotak(Vector3(a + k * (w - 0.05) / 3 + 0.02, LANTAI, z), Vector3(0.062, 2.45, 0.03), TUA)  # karet kaca
			for k in 5:
				p.kotak(Vector3(c, LANTAI + k * 0.6, z), Vector3(w, 0.045, 0.08), Color("d5d3c6"))
				p.kotak(Vector3(c, LANTAI + k * 0.6 - 0.009, z), Vector3(w, 0.062, 0.03), TUA)
			kaca.kotak(Vector3(c, LANTAI, z), Vector3(w, 0.6, 0.035), Color(0.86, 0.9, 0.9, 0.55))  # kaca es di baris bawah
			if i == 7 or i == 9:  # selebaran ditempel dari dalam
				for k in 2:
					p.kotak(Vector3(a + 0.38 + k * 0.62, LANTAI + 1.3 - k * 0.55, z - 0.02 * sisi), Vector3(0.21, 0.3, 0.012), Color("f2f0e8"))
					for j in 4:
						p.kotak(Vector3(a + 0.38 + k * 0.62, LANTAI + 1.36 - k * 0.55 + j * 0.05, z - 0.02 * sisi), Vector3(0.15 - 0.03 * (j % 2), 0.012, 0.016), Color("6c7075"))
			if i in [3, 5] and t >= 7:
				p.kotak(Vector3(c, LANTAI + 1.1, z + 0.03 * sisi), Vector3(w, 0.75, 0.06), Color("1f78d1"))
				if i == 5:
					_tulis("{halte}", Vector3(c, LANTAI + 1.475, z + 0.07 * sisi), w * 0.86, 0.4, Color.WHITE, putar)
				else:
					kota._lencana(Vector3(c, LANTAI + 1.475, z + 0.07 * sisi), 0.32, putar, _isi)
	p.kotak(Vector3(X0, LANTAI, ZT), Vector3(0.1, 2.9, Z1 - Z0), Color("c9cac5"))

## Bilah miring sebanyak `n`, tembus angin.
func _jalusi(p: Perakit, x: float, y: float, z: float, w: float, n: int, sisi: float) -> void:
	for k in n:
		p.kotak(Vector3(x, y + k * 0.105, z), Vector3(w, 0.014, 0.12), Color("c4c8c9"), Basis(Vector3.RIGHT, 0.75 * sisi))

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
	kota.teduhi(Vector3(x - 0.9, 0, z - 1.1), Vector3(x + 1.3, 2.35, z + 0.6), _isi)
	_balok(x, z, 1.8, 0.75)

## Gate berdiri di bekas loket: dua lorong masuk dan satu lorong keluar. Lv 1 satu lorong masuk masih tertutup.
func _gate(p: Perakit, kaca: Perakit, lv: int) -> void:
	var x := X1 - 4.4
	var badan: Color = [Color("d9dcdd"), Color("e9edf0"), Color("23272e")][lv - 1]
	var pinggir: Color = [Color("1b4f9a"), Color("1f78d1"), Color("8f9aa3")][lv - 1]
	for i in 4:
		var z := Z0 + 0.75 + i * 1.03
		p.kotak(Vector3(x, LANTAI, z), Vector3(1.1, 0.95, 0.24), badan)
		p.kotak(Vector3(x, LANTAI + 0.95, z), Vector3(1.14, 0.03, 0.26), pinggir)
		p.kotak(Vector3(x, LANTAI, z), Vector3(1.14, 0.08, 0.27), TUA)
		_balok(x, z, 1.1, 0.24)
		if lv >= 2:
			for s: float in [-1.0, 1.0]:
				_led.kotak(Vector3(x, LANTAI + 0.8, z + 0.121 * s), Vector3(0.96, 0.025, 0.006), Color("35d07f") if lv == 2 else Color("46c8ff"))
		for s: float in [-1.0, 1.0]:  # layar tap dan kode QR di dua ujung mesin
			p.kotak(Vector3(x + 0.4 * s, LANTAI + 0.98, z), Vector3(0.05, 0.3, 0.22), Color("14171c"))
			if lv == 3:
				_led.kotak(Vector3(x + 0.428 * s, LANTAI + 1.01, z), Vector3(0.006, 0.24, 0.18), Color("1c6fd6"))
			for k in 9:
				if k % 2 == 0:
					p.kotak(Vector3(x + 0.43 * s, LANTAI + 1.06 + (k / 3) * 0.05, z - 0.05 + (k % 3) * 0.05), Vector3(0.012, 0.045, 0.045), Color.WHITE)
	for i in 3:
		var z := LORONG[i]
		var buka := i != 1 or lv >= 2
		if not buka:
			p.batang(Vector3(x, LANTAI + 0.65, z - 0.4), Vector3(x, LANTAI + 0.65, z + 0.4), 0.05, Color("c8261c"))
			_balok(x, z, 0.3, 0.8)
		elif lv == 3:  # daun kaca yang terlipat ke badan mesin
			for s: float in [-1.0, 1.0]:
				kaca.kotak(Vector3(x, LANTAI + 0.35, z + 0.34 * s), Vector3(0.55, 1.05, 0.02), Color(0.45, 0.85, 1.0, 0.4))
		var warna := Color("c8261c") if not buka else Color("d9822b") if i == 2 else Color("1f9d57")
		for s: float in [-1.0, 1.0]:  # yang salah arah melihat tanda silang
			var g := _bidang(Vector3(x + 0.06 * s, LANTAI + 2.2, z), PI / 2 * s, Vector2(0.62, 0.17), warna)
			_baris(g[0], "TUTUP" if not buka else "KELUAR" if i == 2 else "MASUK", -0.27, 0, 0.34, 0.11, Color.WHITE)
			if buka and (s < 0) == (i == 2):
				_panah(g[1], 0.2, 0, 0.05, Vector2(0, -1), Color.WHITE)
			else:
				for k: float in [-1.0, 1.0]:
					g[1].batang(Vector3(0.16, -0.04 * k, 0.025), Vector3(0.24, 0.04 * k, 0.025), 0.015, Color.WHITE)
			g[0].add_child(g[1].jadi())
	p.kotak(Vector3(x, LANTAI + 2.35, ZT), Vector3(0.1, 0.3, 3.4), pinggir if lv < 3 else badan)
	for z: float in [ZT - 1.5, ZT + 1.5]:
		p.batang(Vector3(x, LANTAI + 2.6, z), Vector3(x, LANTAI + 3.3, z), 0.05, TUA)
	for s: float in [-1.0, 1.0]:
		_tulis("TAP MASUK:  E-MONEY  |  FLASH  |  QRIS", Vector3(x + 0.07 * s, LANTAI + 2.5, ZT), 2.6, 0.17, Color.WHITE, PI / 2 * s)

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
	for x: float in [X0 + 4, X0 + 12, X0 + 20]:
		kota.lampu_di(Vector3(x, LANTAI + 2.7, ZT), 10, 2.2, Color("dfeaff"), _isi)
	for i in 7:
		_led.kotak(Vector3(X0 + 2.4 + i * 3.2, LANTAI + 3.1, ZT), Vector3(1.4, 0.06, 0.16), Color("fbfdff"))
	# ramp dan tangga
	for x: float in [X1 + 1.6, RAMP - 1.6]:
		_led.kotak(Vector3(x, 3.56, ZR), Vector3(1.4, 0.06, 0.16), Color("fbfdff"))
		kota.lampu_di(Vector3(x, 3.1, ZR), 7, 2.0, Color("dfeaff"), _isi)
	for x: float in [42.5, 45.0, 47.5, TENGAH_ZEBRA.x]:
		_led.kotak(Vector3(x, 3.56, ZR), Vector3(1.4, 0.06, 0.16), Color("fbfdff"))
	for x: float in [X1 + 4, 44.0, 48.0]:
		_led.kotak(Vector3(x, 3.44, 21.7), Vector3(1.4, 0.06, 0.16), Color("fbfdff"))
	for q: Vector3 in [Vector3(45, 3.1, ZR), TENGAH_ZEBRA + Vector3(0, 3.1, 0)]:
		kota.lampu_di(q, 7, 2.0, Color("dfeaff"), _isi)
	for x: float in [X0 + 7.6, X0 + 14.2]:
		p.batang(Vector3(x, LANTAI + 2.75, ZT), Vector3(x, LANTAI + 3.3, ZT), 0.05, TUA)
		_jadwal(p, Vector3(x, LANTAI + 2.42, ZT), Vector2(1.7, 0.66), 3, PI / 2, 0, true)
	p.kotak(Vector3(46, 2.85, ZR), Vector3(1.9, 0.62, 0.08), Color("1d2430"))
	for s: float in [-1.0, 1.0]:
		_tulis("Rute Tujuan\n13  Tegal Mampang", Vector3(46, 3.16, ZR + 0.05 * s), 1.7, 0.52, Color.WHITE, 0.0 if s > 0 else PI)

## Lv 1 spanduk, 2 papan cat, 3 huruf timbul, 4 huruf timbul menyala, 5 neon box.
func _nama_halte(p: Perakit, lv: int) -> void:
	var ya := LANTAI + 3.3
	if lv == 1:
		for s: float in [-1.0, 1.0]:
			var z := ZT + s * ((Z1 - Z0) / 2 + 0.55)
			p.kotak(Vector3(TENGAH, ya + 0.1, z), Vector3(7.0, 0.85, 0.02), Color("f3efe4"))
			for y: float in [0.1, 0.88]:
				p.kotak(Vector3(TENGAH, ya + y, z + 0.006 * s), Vector3(7.0, 0.07, 0.02), Color("c8261c"))
			for x: float in [-3.5, 3.5]:
				p.batang(Vector3(TENGAH + x, ya + 0.95, z), Vector3(TENGAH + x * 1.06, ya + 1.05, z - 0.55 * s), 0.02, HITAM)
			_nama(Vector3(TENGAH, ya + 0.53, z + 0.025 * s), 6.4, 0.55, Color("1b4f9a"), s, false)
		return
	p.kotak(Vector3(TENGAH, ya + 1.2, ZT), Vector3(17.5, 0.08, 0.08), Color("3a3c40"))
	for i in 12:
		p.kotak(Vector3(TENGAH - 8.5 + i * 1.545, ya + 1.0, ZT), Vector3(0.07, 0.25, 0.07), Color("3a3c40"))
	if lv == 2 or lv >= 5:
		var u := Vector2(9.5, 1.0) if lv == 2 else Vector2(16.4, 1.7)
		var c := Vector3(TENGAH, ya + 1.25, ZT)
		p.kotak(c, Vector3(u.x, u.y, 0.1 if lv == 2 else 0.4), Color("1b4f9a") if lv == 2 else Color("23262c"))
		for s: float in [-1.0, 1.0]:
			if lv >= 5:
				_led.kotak(c + Vector3(0, 0.09, 0.2 * s), Vector3(u.x - 0.18, u.y - 0.18, 0.02), Color("fff8e8"))
				_led.kotak(c + Vector3(0, 0.12, 0.212 * s), Vector3(u.x - 0.3, 0.14, 0.02), Color("d5281e"))
				_led.kotak(c + Vector3(0, 0.29, 0.212 * s), Vector3(u.x - 0.3, 0.06, 0.02), Color("1f5fc4"))
				kota._lencana(c + Vector3(-7.0 * s, 0.97, 0.24 * s), 0.46, 0.0 if s > 0 else PI, _isi)
				_nama(c + Vector3(0.9 * s, 0.97, 0.235 * s), 12.6, 1.0, Color("1b3f9a"), s, true)
				kota.lampu_di(c + Vector3(0, 0.8, 3.0 * s), 11, 2.4, Color("fff0d0"), _isi)
			else:
				_nama(c + Vector3(0, 0.5, 0.06 * s), 8.8, 0.7, Color.WHITE, s, false)
	else:
		_huruf = Node3D.new()
		_huruf.position = Vector3(TENGAH, ya + 1.95, ZT)
		_isi.add_child(_huruf)
		var h := TextMesh.new()
		h.font = Gaya.TEBAL
		h.text = DataGame.teks("{halte}")
		h.font_size = 100
		h.depth = 0.16
		h.pixel_size = minf(14.2 / Gaya.TEBAL.get_string_size(h.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x, 0.0165)
		h.material = kota.bahan_huruf() if lv == 4 else StandardMaterial3D.new()
		var m := MeshInstance3D.new()
		m.mesh = h
		m.position = Vector3(1.5, 0, 0)
		_huruf.add_child(m)
		kota._lencana(Vector3(-7.2, 0, 0), 0.62, 0, _huruf)
		if lv == 4:
			for s: float in [-1.0, 1.0]:
				kota.lampu_di(Vector3(TENGAH, ya + 1.9, ZT + 2.4 * s), 9, 1.8, Color("e6eeff"), _isi)
	p.kotak(Vector3(X0 - 0.1, ya - 1.0, ZT), Vector3(0.14, 0.95, 3.6), Color("2b2d31"))
	_tulis("{halte}", Vector3(X0 - 0.19, ya - 0.52, ZT), 3.3, 0.6, Color.WHITE, -PI / 2)

## Nama halte di papan; yang tidak `menyala` ikut gelap waktu malam.
func _nama(di: Vector3, w: float, h: float, warna: Color, sisi: float, menyala: bool) -> void:
	var l := Perakit.tulis(DataGame.teks("{halte}"), w, h, warna)
	l.position = di
	l.rotation.y = 0.0 if sisi > 0 else PI
	l.shaded = not menyala
	_isi.add_child(l)

## Tiap fasilitas makin bagus, lihat bentuk().
func _dekorasi(p: Perakit, kaca: Perakit, d: Array) -> void:
	var y := lantai(tingkat)
	var lv := func(id: String) -> int: return bentuk(int(mutu.get(id, 1))) if id in d else 0
	var sampah: int = lv.call("sampah")
	if sampah > 0:
		var warna: Array[Color] = [Color("2f8a57"), Color("e2a42a"), Color("b3261e")]
		for i in 3:
			var t := Vector3(X1 - 5.75 - i * 0.42, y, Z1 - 0.6)
			if sampah == 1:
				p.silinder(t, t + Vector3(0, 0.7, 0), 0.16, 0.19, warna[i], 12)
				continue
			p.kotak(t, Vector3(0.38, 0.85, 0.36), warna[i] if sampah == 2 else Color("b9bfc3"))
			p.kotak(t + Vector3(0, 0.85, 0), Vector3(0.4, 0.05, 0.38), TUA)
			p.kotak(t + Vector3(0, 0.62, -0.185), Vector3(0.24, 0.11, 0.01), HITAM)
			if sampah == 3:
				p.kotak(t + Vector3(0, 0.15, -0.185), Vector3(0.3, 0.4, 0.01), warna[i])
				_led.kotak(t + Vector3(0, 0.79, -0.187), Vector3(0.3, 0.02, 0.008), warna[i].lightened(0.35))
		if sampah >= 2:
			p.kotak(Vector3(X1 - 6.17, y + 1.15, Z1 - 0.42), Vector3(1.24, 0.24, 0.04), Color("1f6b45"))
			_tulis("ORGANIK   PLASTIK   LAIN", Vector3(X1 - 6.17, y + 1.27, Z1 - 0.445), 1.1, 0.1, Color.WHITE, PI)
	var bangku: int = lv.call("bangku")
	if bangku > 0:
		for x: float in [X0 + 3.5, X0 + 9.6, X0 + 15.2]:
			if bangku == 1:
				p.kotak(Vector3(x, y + 0.42, ZT), Vector3(2.2, 0.06, 0.4), Color("b9bdc0"))
			else:
				for k in 5:
					p.kotak(Vector3(x, y + 0.42, ZT - 0.18 + k * 0.09), Vector3(2.2, 0.05, 0.07), Color("a8703c") if k % 2 else Color("b57d47"))
				for s: float in [-1.0, 0.0, 1.0]:
					p.batang(Vector3(x + s * 1.02, y + 0.66, ZT - 0.18), Vector3(x + s * 1.02, y + 0.66, ZT + 0.18), 0.035, TUA)
					for k: float in [-0.17, 0.17]:
						p.batang(Vector3(x + s * 1.02, y + 0.45, ZT + k), Vector3(x + s * 1.02, y + 0.66, ZT + k), 0.03, TUA)
			for s: float in [-0.9, 0.9]:
				p.kotak(Vector3(x + s, y, ZT), Vector3(0.06, 0.42, 0.3), ABU)
			if bangku == 3:  # sandaran tengah dengan colokan
				p.kotak(Vector3(x, y + 0.5, ZT), Vector3(1.9, 0.42, 0.05), Color("2f3a47"))
				for s: float in [-1.0, 1.0]:
					_led.kotak(Vector3(x, y + 0.36, ZT + 0.21 * s), Vector3(2.1, 0.02, 0.008), Color("ffd98a"))
					for k: float in [-0.6, 0.6]:
						p.kotak(Vector3(x + k, y + 0.62, ZT + 0.028 * s), Vector3(0.13, 0.08, 0.01), Color.WHITE)
						_led.kotak(Vector3(x + k + 0.09, y + 0.64, ZT + 0.03 * s), Vector3(0.02, 0.02, 0.01), Color("4be08a"))
			_balok(x, ZT, 2.2, 0.4)
	var tanaman: int = lv.call("tanaman")
	if tanaman > 0:
		for t: Vector2 in [Vector2(X0 + 0.7, Z0 + 0.6), Vector2(X0 + 0.7, Z1 - 0.6), Vector2(X1 - 0.7, Z1 - 0.6), Vector2(X1 + 3.0, Z1 - 0.7), Vector2(X1 + 5.0, Z1 - 0.7), Vector2(X1 + 7.0, Z1 - 0.7)]:
			var b := y if t.x < X1 else 0.15
			if tanaman >= 2:
				kota._perabot("potted_plant_04", Vector3(t.x, b, t.y), t.x, 1.5, _isi)
			else:
				_pot(p, Vector3(t.x, b, t.y))
		if tanaman >= 2:  # bak bunga di sepanjang sisi ramp
			for i in 6:
				_bunga(p, Vector3(X1 + 2.9 + i * 0.95, 0.15, ZR - 1.15), i)
		if tanaman == 3 and tingkat >= 3:  # pot gantung di bawah balok atap
			for i in 5:
				for z: float in [-1.0, 1.0]:
					var g := Vector3(X0 + RUAS * (1 + i * 2) + 0.4, LANTAI + 2.55, ZT + z * 1.75)
					p.batang(g + Vector3(0, 0.2, 0), g + Vector3(0, 0.75, 0), 0.015, TUA)
					p.silinder(g, g + Vector3(0, 0.2, 0), 0.1, 0.17, KREM, 10)
					for k in 6:
						p.bola(g + Vector3(sin(k * 1.05) * 0.13, 0.24 - 0.07 * (k % 2), cos(k * 1.05) * 0.13), Vector3(0.1, 0.1, 0.1), Color("3f7a42") if k % 2 else Color("5b9a4c"), 5, 7)
	var pemandu: int = lv.call("pemandu")
	if pemandu > 0:
		var ruas: Array[Vector4] = [Vector4(TENGAH, ZT + 0.75, X1 - X0 - 1, 0.3)]
		if pemandu >= 2:  # cabang ke tiap pintu
			for i: int in [2, 4, 6]:
				for s: float in [-1.0, 1.0]:
					var ke := Z0 + 0.75 if s < 0 else Z1 - 0.75
					ruas.append(Vector4(X0 + (i + 0.5) * RUAS, (ZT + 0.75 + ke) / 2, 0.3, absf(ke - ZT - 0.75)))
		for r in ruas:
			p.kotak(Vector3(r.x, LANTAI + 0.016, r.y), Vector3(r.z, 0.012, r.w), Color("d9a92c"))
			for k in 4:
				var g := -0.105 + k * 0.07
				p.kotak(Vector3(r.x + (0.0 if r.z > r.w else g), LANTAI + 0.026, r.y + (g if r.z > r.w else 0.0)), Vector3(r.z if r.z > r.w else 0.028, 0.008, 0.028 if r.z > r.w else r.w), Color("f0c64c"))
		if pemandu == 3:
			for s: float in [-1.0, 1.0]:
				_led.kotak(Vector3(TENGAH, LANTAI + 0.014, ZT + 0.75 + 0.18 * s), Vector3(X1 - X0 - 1, 0.012, 0.025), Color("ffe9a0"))
	var poster: int = lv.call("poster")
	if poster > 0:
		var peta := DataGame.teks("{gambar_peta}")
		var di := Vector3(X0 + 0.09, LANTAI + 1.62, ZT - 1.06)
		var u := Vector2(1.76, 1.1) if poster == 1 else Vector2(1.92, 1.2)
		p.kotak(di - Vector3(0.02, u.y / 2 + 0.05, 0), Vector3(0.05, u.y + 0.1, u.x + 0.1), KREM if poster == 1 else HITAM)
		if peta != "":
			_layar([peta], di + Vector3(0.012, 0, 0), u, PI / 2, poster == 3)
		else:
			_tulis("PETA RUTE\n13  Ciledug - Tegal Mampang\n13B  Puri Beta - Pancoran\n13E  Puri Beta - Kuningan", di + Vector3(0.02, 0, 0), 1.6, 0.8, Color("1b4f9a") if poster == 1 else KREM, PI / 2)
		for x: float in [X0 + RUAS * 0.5, X0 + RUAS * 10.5]:
			for sisi: float in [-1.0, 1.0]:
				var z := ZT + (Z1 - ZT - 0.08) * sisi
				if poster >= 2:
					p.kotak(Vector3(x, LANTAI + 0.86, z + 0.01 * sisi), Vector3(1.2, 1.48, 0.04), HITAM)
				(_led if poster == 3 else p).kotak(Vector3(x, LANTAI + 0.9, z), Vector3(1.1, 1.4, 0.04), Color("e8543c") if x < TENGAH else Color("2a9d8f"))
				_tulis("ANTRE\nITU KEREN" if x < TENGAH else "JAGA\nBARANGMU", Vector3(x, LANTAI + 1.6, z - 0.04 * sisi), 0.8, 0.45, Color.WHITE, PI if sisi > 0 else 0.0)
	var tv: int = lv.call("tv")
	if tv > 0:
		var slide := Array(DataGame.teks("{slide_tv}").split(","))
		_televisi(p, slide, Vector3(X0 + 0.16, LANTAI + (1.62 if tv < 3 else 1.75), ZT + 1.1), Vector2(1.6, 1.0) if tv == 1 else Vector2(1.92, 1.2) if tv == 2 else Vector2(2.24, 1.4), PI / 2)
		for x: float in [X1 - 6.4, X0 + 12.9].slice(0, tv - 1):  # di samping layar jadwal, supaya tidak saling menutupi
			for s: float in [-1.0, 1.0]:
				_televisi(p, slide, Vector3(x + 0.05 * s, LANTAI + 2.5, ZT + 1.5), Vector2(1.12, 0.7), PI / 2 * s)
			p.batang(Vector3(x, LANTAI + 2.85, ZT + 1.5), Vector3(x, LANTAI + 3.3, ZT + 1.5), 0.05, TUA)
	var air: int = lv.call("air")
	if air > 0:
		var x := X1 - 7.9
		var lebar := 0.38 if air == 1 else 0.7
		p.kotak(Vector3(x, y, Z0 + 0.45), Vector3(lebar, 0.95, 0.38), PUTIH if air < 3 else Color("aeb6bb"))
		p.kotak(Vector3(x, y + 0.55, Z0 + 0.65), Vector3(lebar - 0.14, 0.22, 0.03), Color("3a3c40"))
		for i in 2 * mini(air, 2):
			p.kotak(Vector3(x - 0.06 * (1 if air == 1 else 3) + i * 0.12, y + 0.7, Z0 + 0.68), Vector3(0.05, 0.05, 0.06), Color("c8261c") if i % 2 else Color("1f78d1"))
		for gx: float in [0.0] if air == 1 else [-0.18, 0.18]:
			if air < 3:
				p.silinder(Vector3(x + gx, y + 0.95, Z0 + 0.45), Vector3(x + gx, y + 1.03, Z0 + 0.45), 0.06, 0.15, Color("5fb4e6"), 14)
				p.silinder(Vector3(x + gx, y + 1.03, Z0 + 0.45), Vector3(x + gx, y + 1.4, Z0 + 0.45), 0.15, 0.15, Color("6cc0ee"), 14)
		if air == 3:  # mesin saring berlayar
			p.kotak(Vector3(x, y + 0.95, Z0 + 0.42), Vector3(lebar, 0.5, 0.3), Color("23272e"))
			_led.kotak(Vector3(x, y + 1.08, Z0 + 0.575), Vector3(0.5, 0.26, 0.01), Color("49b8ea"))
			_led.kotak(Vector3(x, y + 0.52, Z0 + 0.667), Vector3(0.52, 0.015, 0.01), Color("9fe3ff"))
		p.batang(Vector3(x - lebar / 2 + 0.02, y, Z0 + 0.3), Vector3(x - lebar / 2 + 0.02, y + 1.66, Z0 + 0.3), 0.03, TUA)
		p.kotak(Vector3(x, y + 1.53, Z0 + 0.3), Vector3(0.28, 0.12, 0.03), Color("1f78d1"))
		_tulis("AIR GRATIS", Vector3(x, y + 1.59, Z0 + 0.325), 0.24, 0.07, Color.WHITE)
		_balok(x, Z0 + 0.45, lebar, 0.4)
	var wifi: int = lv.call("wifi")
	if wifi > 0:
		var t := Vector3(X1 + 2.45, 0.15, Z1 - 0.7)
		p.batang(t, t + Vector3(0, 2.75, 0), 0.06, TUA)
		_wifi(p, t + Vector3(0, 2.45, 0), 0.0)
		if tingkat >= 3:
			for x: float in [X1 - 3.4, X0 + 12.0, X0 + 5.4].slice(0, wifi):
				_wifi(p, Vector3(x, LANTAI + 2.9, ZT + 1.2), PI / 2)
				p.batang(Vector3(x, LANTAI + 3.0, ZT + 1.2), Vector3(x, LANTAI + 3.3, ZT + 1.2), 0.03, TUA)
		if wifi == 3:  # tiang isi daya HP
			var c := Vector3(X0 + 6.7, y, Z1 - 0.35)
			p.kotak(c, Vector3(0.34, 1.25, 0.22), Color("23272e"))
			_led.kotak(c + Vector3(0, 0.85, -0.113), Vector3(0.26, 0.3, 0.01), Color("3a8df0"))
			_tulis("ISI DAYA\nGRATIS", c + Vector3(0, 1.0, -0.122), 0.2, 0.13, Color.WHITE, PI)
			_balok(c.x, c.z, 0.34, 0.22)
	var kipas: int = lv.call("kipas")
	if kipas > 0:
		for x: float in [X0 + 4.4, X0 + 11, X0 + 18, X0 + 2.0, X0 + 20.6].slice(0, 3 if kipas == 1 else 5):
			p.batang(Vector3(x, LANTAI + 2.8, ZT), Vector3(x, LANTAI + 3.3, ZT), 0.05, TUA)
			var daun := Perakit.new()
			for i in 4:
				daun.kotak(Vector3(cos(i * PI / 2), 0, sin(i * PI / 2)) * 0.45, Vector3(0.8, 0.02, 0.16), PUTIH if kipas < 3 else Color("8a5a2e"), Basis(Vector3.UP, -i * PI / 2))
			var m := _pasang(daun)
			m.position = Vector3(x, LANTAI + 2.78, ZT)
			_kipas.append(m)
		if kipas == 3:  # AC di atas pintu
			for i: int in [3, 5]:
				for s: float in [-1.0, 1.0]:
					var c := Vector3(X0 + (i + 0.5) * RUAS, LANTAI + 2.72, ZT + (Z1 - ZT - 0.2) * s)
					p.kotak(c, Vector3(1.2, 0.34, 0.26), Color("f3f5f5"))
					p.kotak(c + Vector3(0, 0.03, -0.135 * s), Vector3(1.05, 0.05, 0.01), Color("4c5258"))
					_led.kotak(c + Vector3(0.5, 0.2, -0.135 * s), Vector3(0.06, 0.03, 0.01), Color("4be08a"))
	var musik: int = lv.call("musik")
	if musik > 0:
		for x: float in [X0 + 6.4, X0 + 16.6, X0 + 10.2, X0 + 3.2].slice(0, 2 if musik == 1 else 4):
			p.batang(Vector3(x, LANTAI + 2.9, ZT), Vector3(x, LANTAI + 3.3, ZT), 0.05, TUA)
			p.kotak(Vector3(x, LANTAI + 2.45, ZT), Vector3(0.3, 0.48, 0.26), Color("1b1d21"))
			for s: float in [-1.0, 1.0]:
				for k: Array in [[2.6, 0.1], [2.8, 0.05]]:
					p.silinder(Vector3(x, LANTAI + k[0], ZT + 0.13 * s), Vector3(x, LANTAI + k[0], ZT + 0.145 * s), k[1], k[1], Color("8d9396") if musik < 3 else Color("d9a441"), 14)
				if musik == 3:
					_led.kotak(Vector3(x, LANTAI + 2.47, ZT + 0.132 * s), Vector3(0.24, 0.015, 0.006), Color("c77dff"))
	var gate: int = lv.call("gate")
	if gate > 0:
		_gate(p, kaca, gate)
		_mesin_kartu(p)
	if "mesin" in d:
		_mesin(p, X1 - 6.8, Color("c8261c"), "MINUMAN DINGIN", true, lv.call("mesin"))
	if "makanan" in d:
		_mesin(p, X1 - 5.65, Color("e08a1e"), "ROTI & CAMILAN", false, lv.call("makanan"))
	var cctv: int = lv.call("cctv")
	if cctv > 0:
		for x: float in [X0 + 1.0, X1 - 1.0, X0 + 8.4, X0 + 13.6].slice(0, 2 if cctv == 1 else 4):
			for z: float in [1.75] if cctv < 3 else [1.75, -1.75]:
				p.batang(Vector3(x, LANTAI + 2.7, ZT + z), Vector3(x, LANTAI + 3.3, ZT + z), 0.05, TUA)
				if cctv < 3:
					p.kotak(Vector3(x, LANTAI + 2.55, ZT + z), Vector3(0.34, 0.16, 0.16), PUTIH)
					p.kotak(Vector3(x + (0.18 if x < TENGAH else -0.18), LANTAI + 2.58, ZT + z), Vector3(0.03, 0.1, 0.1), Color("14171c"))
				else:
					p.silinder(Vector3(x, LANTAI + 2.64, ZT + z), Vector3(x, LANTAI + 2.72, ZT + z), 0.13, 0.13, PUTIH, 16)
					p.bola(Vector3(x, LANTAI + 2.64, ZT + z), Vector3(0.1, 0.1, 0.1), Color("14171c"), 8, 12)
					_led.kotak(Vector3(x, LANTAI + 2.67, ZT + z - 0.132), Vector3(0.02, 0.02, 0.01), Color("ff4a3d"))
	if "pelataran" in d:
		_pelataran(p, lv.call("pelataran"))

func _pot(p: Perakit, t: Vector3) -> void:
	p.silinder(t, t + Vector3(0, 0.38, 0), 0.17, 0.23, Color("bdb7ab"), 10)
	p.bola(t + Vector3(0, 0.52, 0), Vector3(0.27, 0.22, 0.27), Color("3f7a42"))
	for i in 5:
		p.bola(t + Vector3(sin(i * 1.3) * 0.2, 0.62 + 0.08 * (i % 2), cos(i * 1.3) * 0.2), Vector3(0.045, 0.045, 0.045), Color("e0457b") if i % 2 else Color("ffd23c"), 4, 6)

## Rumpun bunga rendah.
func _bunga(p: Perakit, t: Vector3, i: int) -> void:
	p.bola(t + Vector3(0, 0.14, 0), Vector3(0.44, 0.24, 0.24), Color("3f7a42") if i % 2 else Color("528f45"), 6, 9)
	for k in 6:
		p.bola(t + Vector3(sin(k * 2.1) * 0.34, 0.32 + 0.05 * (k % 2), cos(k * 2.1) * 0.15), Vector3(0.055, 0.055, 0.055), [Color("e0457b"), Color("ffd23c"), Color("f4f1ea")][(i + k) % 3], 4, 6)

## Halaman antara halte dan zebra cross: paving, lalu taman, lalu plaza.
func _pelataran(p: Perakit, lv: int) -> void:
	var a := X1 + 0.1
	const B := 49.8
	const T := 0.155
	const Z := 20.68  # tengah median
	var alas := Perakit.new()
	alas.kotak(Vector3((a + B) / 2, T - 0.05, Z), Vector3(B - a, 0.06, 4.62), [Color("c9b3a0"), Color("d8c0a6"), Color("efe7da")][lv - 1])
	_pasang(alas, _paving if lv < 3 else kota.bahan["ubin"])
	for z: float in [-2.25, 2.25]:
		p.kotak(Vector3((a + B) / 2, T - 0.05, Z + z), Vector3(B - a, 0.068, 0.12), Color("9b5a44") if lv < 3 else Color("5f676e"))
	if lv == 3:  # pola ubin plaza
		for i in 8:
			p.kotak(Vector3(42.2 + i * 1.0, T + 0.012, Z), Vector3(0.09, 0.005, 4.3), Color("a9775c"))
	if lv < 2:
		return
	# taman tengah berkanstin, bangku di sisi selatannya, dan dua lampu taman
	var c := Vector3(44.2, 0.15, 20.55)
	p.kotak(c, Vector3(2.9, 0.26, 0.9), Color("b9b5aa") if lv == 2 else Color("e9e4d8"))
	p.kotak(c + Vector3(0, 0.02, 0), Vector3(2.7, 0.25, 0.7), Color("4a3526"))
	for i in 3:
		_bunga(p, c + Vector3(-0.9 + i * 0.9, 0.2, 0), i)
	for s: float in [-1.35, 1.35]:
		kota._perabot("potted_plant_04", c + Vector3(s, 0.22, 0), s, 1.7, _isi)
	_balok(c.x, c.z, 2.9, 0.9)
	for x: float in [42.7, 47.6]:
		p.batang(Vector3(x, 0.15, 22.75), Vector3(x, 2.5, 22.75), 0.06, Color("2f3438"))
		_led.bola(Vector3(x, 2.6, 22.75), Vector3(0.13, 0.13, 0.13), Color("fff0cf"), 8, 12)
		kota.lampu_di(Vector3(x, 2.6, 22.5), 6, 1.2, Color("ffe2b0"), _isi)
		_balok(x, 22.75, 0.2, 0.2)
	for x: float in [38.6, 40.6]:
		for k in 4:
			p.kotak(Vector3(x, 0.55, 22.25 + k * 0.1), Vector3(1.5, 0.05, 0.08), Color("a8703c"))
		for s: float in [-0.6, 0.6]:
			p.kotak(Vector3(x + s, 0.15, 22.4), Vector3(0.07, 0.4, 0.34), Color("2f3438"))
		_balok(x, 22.4, 1.5, 0.4)
	if lv < 3:
		return
	# Gapura di tengah, menghadap yang menyeberang dari dua arah. Kedua halte menggambarnya di tempat yang sama persis.
	for x: float in [-1.62, 1.62]:
		for z: float in [-2.42, 2.42]:
			p.kotak(TENGAH_ZEBRA + Vector3(x, 0.15, z), Vector3(0.26, 3.45, 0.26), Color("2b3038"))
			_led.kotak(TENGAH_ZEBRA + Vector3(x, 0.4, z + signf(z) * 0.135), Vector3(0.05, 3.0, 0.01), Color("ffb43c"))
			_balok(TENGAH_ZEBRA.x + x, TENGAH_ZEBRA.z + z, 0.26, 0.26)
	for s: float in [-1.0, 1.0]:
		var muka := TENGAH_ZEBRA + Vector3(0, 3.5, 2.5 * s)
		p.kotak(muka, Vector3(3.9, 0.72, 0.24), Color("2b3038"))
		p.kotak(muka + Vector3(0, 0.72, 0), Vector3(4.05, 0.07, 0.34), Color("d9694d"))
		_led.kotak(muka + Vector3(0, 0.07, 0.125 * s), Vector3(3.7, 0.58, 0.012), Color("1f4fb0"))
		_tulis("{halte}", muka + Vector3(0, 0.36, 0.14 * s), 3.45, 0.36, Color.WHITE, 0.0 if s > 0 else PI)
	kota.lampu_di(TENGAH_ZEBRA + Vector3(0, 3.3, 0), 8, 2.2, Color("ffe2b0"), _isi)

## Layar datar yang menampilkan `gambar` bergantian; `terang` = menyala sendiri.
func _layar(gambar: Array, di: Vector3, ukuran: Vector2, putar: float, terang := true) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(gambar[0])
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if terang else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.albedo_color = Color(0.9, 0.9, 0.9)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var q := QuadMesh.new()
	q.size = ukuran
	q.material = m
	var i := MeshInstance3D.new()
	i.mesh = q
	i.position = di
	i.rotation.y = putar
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_isi.add_child(i)
	if gambar.size() > 1:
		_slide.append([m, gambar.map(func(g: String) -> Texture2D: return load(g)), _slide.size()])

func _televisi(p: Perakit, gambar: Array, di: Vector3, u: Vector2, putar: float) -> void:
	var b := Basis(Vector3.UP, putar)
	p.kotak(di - Vector3(0, u.y / 2 + 0.04, 0) - b.z * 0.025, Vector3(u.x + 0.08, u.y + 0.08, 0.05), Color("0f1114"), b)
	_layar(gambar, di + b.z * 0.008, u, putar)

## Layar LED jadwal bus dengan bingkai aluminium. `bolak` = dua muka.
func _jadwal(p: Perakit, di: Vector3, u: Vector2, isi: int, putar: float, mulai := 0, bolak := false) -> void:
	var b := Basis(Vector3.UP, putar)
	p.kotak(di - Vector3(0, u.y / 2 + 0.05, 0), Vector3(u.x + 0.1, u.y + 0.1, 0.07), Color("8d949b"), b)
	p.kotak(di - Vector3(0, u.y / 2 + 0.02, 0), Vector3(u.x + 0.04, u.y + 0.04, 0.084), Color("0b0d10"), b)
	for s: float in [0.0, PI] if bolak else [0.0]:
		var w := PapanLed.new(id, u, isi, mulai)
		w.position = di + Basis(Vector3.UP, putar + s) * Vector3(0, 0, 0.046)
		w.rotation.y = putar + s
		_isi.add_child(w)

func _wifi(p: Perakit, di: Vector3, putar: float) -> void:
	var b := Basis(Vector3.UP, putar)
	p.kotak(di, Vector3(0.3, 0.1, 0.04), Color("1b4f9a"), b)
	p.kotak(di + Vector3(0, 0.12, 0), Vector3(0.24, 0.05, 0.14), PUTIH, b)
	for s: float in [-0.11, 0.11]:
		p.batang(di + b * Vector3(s, 0.16, 0), di + b * Vector3(s, 0.32, 0), 0.015, Color("14171c"))
	for s: float in [0.0, PI]:
		_tulis("WIFI GRATIS", di + Vector3(0, 0.05, 0) + Basis(Vector3.UP, putar + s) * Vector3(0, 0, 0.03), 0.26, 0.07, Color.WHITE, putar + s)

## Atap bening di atas penumpang yang menunggu bus kecil di trotoar, supaya tidak menutupi kamera.
func _kanopi(p: Perakit, kaca: Perakit, xa: float, xb: float, za: float, zb: float) -> void:
	kota.teduhi(Vector3(xa, 0, za), Vector3(xb, 2.75, zb), _isi)
	for i in 3:
		var x := lerpf(xa + 0.2, xb - 0.2, i / 2.0)
		p.kotak(Vector3(x, 0.15, za + 0.1), Vector3(0.12, 2.75, 0.12), TUA)
		p.batang(Vector3(x, 2.85, za), Vector3(x, 2.65, zb), 0.08, TUA)
	for z: float in [za, zb]:
		p.batang(Vector3(xa, 2.85 if z == za else 2.65, z), Vector3(xb, 2.85 if z == za else 2.65, z), 0.08, TUA)
	kaca.kotak(Vector3((xa + xb) / 2, 2.8, (za + zb) / 2), Vector3(xb - xa, 0.03, absf(zb - za)), Color(0.25, 0.55, 0.85, 0.5), Basis(Vector3.RIGHT, atan(0.2 / (zb - za))))

func _mesin(p: Perakit, x: float, warna: Color, tulisan: String, botol: bool, lv: int) -> void:
	p.kotak(Vector3(x, LANTAI, Z0 + 0.5), Vector3(0.95, 1.85, 0.7), warna if lv < 3 else Color("1d2127"))
	(p if lv == 1 else _led).kotak(Vector3(x - 0.1, LANTAI + 0.6, Z0 + 0.86), Vector3(0.62, 1.05, 0.03), Color("dff2f7"))
	if lv == 3:
		for s: float in [-0.46, 0.46]:
			_led.kotak(Vector3(x + s, LANTAI + 0.1, Z0 + 0.855), Vector3(0.02, 1.7, 0.02), warna.lightened(0.25))
		_led.kotak(Vector3(x + 0.34, LANTAI + 1.03, Z0 + 0.88), Vector3(0.12, 0.2, 0.01), Color("49b8ea"))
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
	Lahan.kedua = id == "utama2"
	_pasang_pegawai(daftar)
	Lahan.kedua = false

func _jaga(jabatan: String, i: int) -> int:
	return {"security": 9, "cleaning": 1}[jabatan] + i * 5  # berjauhan sejak awal

## [titik, arah hadap] petugas loket.
func _pos(i: int) -> Array:
	var gate := "gate" in dekor
	var t: Vector2 = POS["gate" if gate else "loket" if tingkat >= 5 else "konter"][i]
	return [t / Lahan.METER, (PI / 2 if i == 0 else PI * 0.75) if gate else PI if t.y > 830 else 0.0]

func _pasang_pegawai(daftar: Array) -> void:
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
			var mulai := _jaga(p["jabatan"], i)
			o.position = Antrean.titik(keliling_di[mulai])
			_patroli.append([o, mulai, 1.1 if p["jabatan"] == "security" else 0.75, 0.0])
		else:
			var di := _pos(i)
			o.position = Antrean.titik(di[0])
			o.rotation.y = di[1]
		var l := Perakit.tulis("%s\n%s" % [p["nama"], j["nama"] if j["id"] != "loket" else "Penjaga Gate" if gate else "Petugas Halte" if not Keadaan.utama(id) else j["nama"]], 0.4, 0.085, Color("ffe9a6"))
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

func _tukang_di(i: int) -> Vector3:
	return Vector3(X1 + 1.9 + i * 1.5, 0.15, 22.45)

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
			o.position = _tukang_di(i)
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
	return _menutup(p, dari, Lahan._tingkat[false]) or _menutup(_balik(p), _balik(dari), Lahan._tingkat[true])

static func _balik(p: Vector3) -> Vector3:
	return Vector3(Lahan.CERMIN.x / Lahan.METER - p.x, p.y, Lahan.CERMIN.y / Lahan.METER - p.z)

static func _menutup(p: Vector3, dari: Vector3, t: int) -> bool:
	if t >= 2 and t < 5 and absf(p.x - Lahan.LOKET.x / Lahan.METER - 0.2) < 1.1 and absf(p.z - Lahan.LOKET.y / Lahan.METER + 0.35) < 1.1 and p.y > 2.2 and p.y < 3.0:
		return true  # payung meja tiket
	if t < 3:
		return false
	var di_atap := p.x > X0 - 0.2 and p.x < X1 + 0.2 and p.z > Z0 - 0.2 and p.z < Z1 + 0.2 and p.y > 4.0 and p.y < 5.7
	if di_atap or (p.x > X1 and p.x < 53.6 and p.z > 18.0 and p.z < (23.1 if p.x < LORONG_UJUNG - 0.2 else 23.4) and p.y > 3.3 and p.y < 4.4):
		return true
	if t < 4:
		return false
	var masuk := p.x > X0 - 0.2 and p.x < X1 + 0.2 and p.z > Z0 + 0.15 and p.z < Z1 - 0.15
	return (not masuk and p.x < X1 + 0.2) if di_dalam(dari) else (p.x > X0 - 0.2 and p.x < X1 and p.z > Z0 - 0.2 and p.z < Z1 + 0.2 and p.y < 5)
