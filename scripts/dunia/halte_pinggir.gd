class_name HaltePinggir
extends Halte
## Halte di trotoar untuk bus kecil dan angkot: mulai dari satu tiang bus stop, naik jadi halte beratap dengan papan menyala.
## Peron, orang, dan alat gambarnya memakai Halte. `_x` ke timur dari pintu bus, `_z` ke arah jalan.

var _sisi: int
var _t: Vector2  ## tempat orang terdepan

func _init(k: Kota, tempat := "utara") -> void:
	super(k, tempat)
	_sisi = 2 if tempat == "utara" else -2
	_t = Antrean.pintu(_sisi)
	keliling_di = []  # yang bawaan milik bersama semua halte
	keliling_di.assign([Vector2(-2.6, -1.3), Vector2(1.0, -1.3), Vector2(4.6, -1.3), Vector2(8.2, -1.3), Vector2(8.2, -0.75), Vector2(6.0, -1.5)].map(func(v: Vector2) -> Vector2: return _di(v.x, v.y)))
	_papan.position = _ke3(-3.4, 0.0, 2.2)

func _di(x: float, z: float) -> Vector2:
	return _t + Vector2(x, z * signi(_sisi))

func _ke3(x: float, z: float, y := 0.15) -> Vector3:
	var d := _di(x, z)
	return Vector3(d.x, y, d.y)

func _jaga(jabatan: String, i: int) -> int:
	return (3 if jabatan == "security" else 0) + i

func _pos(i: int) -> Array:
	return [_di(-0.35 - i * 0.7, -0.85), 0.0 if _sisi > 0 else PI]

func _tukang_di(i: int) -> Vector3:
	return _ke3(-3.4 + i * 1.3, -1.1)

func _gambar(t: int, d: Array) -> void:
	_bersihkan()
	if t < 1:
		return
	var p := Perakit.new()
	var kaca := Perakit.new()
	var z := signi(_sisi)
	var putar := 0.0 if _sisi > 0 else PI  # tulisan menghadap jalan
	_tanda(p, _di(-2.75, 0.3))
	if t >= 2:
		var alas := Perakit.new()
		alas.kotak(_ke3(2.05, -0.25, 0.14), Vector3(9.4, 0.02, 1.7), Color("c9b3a0"))
		_pasang(alas, _paving)
		p.kotak(_ke3(2.05, 0.42, 0.16), Vector3(9.4, 0.008, 0.1), KUNING)
		for i in 5:
			p.kotak(_ke3(i * 1.6, 0.18, 0.16), Vector3(0.7, 0.008, 0.06), Color.WHITE)
	if t >= 3:
		_kanopi(p, kaca, _t.x - 2.3, _t.x + 6.4, _di(0, -0.85).y, _di(0, 0.35).y)
	if t >= 4:
		kaca.kotak(_ke3(2.05, -0.8, 0.5), Vector3(8.3, 1.7, 0.02), Color(0.55, 0.75, 0.85, 0.28))
		p.kotak(_ke3(5.4, -0.74, 0.75), Vector3(1.2, 1.35, 0.05), HITAM)
		_tulis("{halte}\n" + ("JAK 32  Lebak Bulus\nJAK 51  St. Taman Kota" if _sisi > 0 else "JAK 32, JAK 51\nPetukangan Utara"), _ke3(5.4, -0.71, 1.45), 1.05, 0.95, Color("ffc21c"), putar)
	if t >= 5:
		_led.kotak(_ke3(2.05, -0.25, 2.7), Vector3(8.0, 0.03, 0.07), Color("fff3d6"))
		kota.lampu_di(_ke3(2.05, 0.0, 2.5), 6, 1.1, Color("fff0d0"), _isi)
		p.kotak(_ke3(2.05, 0.33, 2.62), Vector3(4.4, 0.36, 0.08), Color("1b4f9a"))
		_led.kotak(_ke3(2.05, 0.37, 2.62), Vector3(4.4, 0.03, 0.02), Color("5cc8ff"))
		_tulis("{halte}", _ke3(2.05, 0.38, 2.82), 4.0, 0.26, Color.WHITE, putar)
	_fasilitas(p, d, z, putar)
	_selesaikan(p, kaca)

func _fasilitas(p: Perakit, d: Array, z: int, putar: float) -> void:
	var lv := func(apa: String) -> int: return bentuk(int(mutu.get(apa, 1))) if apa in d else 0
	var sampah: int = lv.call("sampah")
	for i in sampah:
		var t := _ke3(-1.75 - i * 0.42, -0.55)
		var w: Color = [Color("2f8a57"), Color("e2a42a"), Color("b3261e")][i]
		if sampah == 1:
			p.silinder(t, t + Vector3(0, 0.7, 0), 0.16, 0.19, w, 12)
		else:
			p.kotak(t, Vector3(0.38, 0.85, 0.36), w)
			p.kotak(t + Vector3(0, 0.62, 0.185 * z), Vector3(0.24, 0.11, 0.01), HITAM)
		_balok(t.x, t.z, 0.4, 0.38)
	var bangku: int = lv.call("bangku")
	for x: float in [1.2, 3.6].slice(0, mini(bangku, 2)):
		var t := _ke3(x, -0.55)
		p.kotak(t + Vector3(0, 0.4, 0), Vector3(1.5, 0.06, 0.34), Color("b9bdc0") if bangku == 1 else Color("a8703c"))
		for s: float in [-0.6, 0.6]:
			p.kotak(t + Vector3(s, 0, 0), Vector3(0.06, 0.4, 0.28), ABU)
		if bangku == 3:
			_led.kotak(t + Vector3(0, 0.36, 0.175 * z), Vector3(1.4, 0.02, 0.008), Color("ffd98a"))
		_balok(t.x, t.z, 1.5, 0.34)
	var tanaman: int = lv.call("tanaman")
	for x: float in [7.0, -4.9, 7.8].slice(0, tanaman):
		var t := _ke3(x, -0.55)
		if tanaman == 1:
			_pot(p, t)
		else:
			kota._perabot("potted_plant_04", t, x, 1.4, _isi)
	var air: int = lv.call("air")
	if air > 0:
		var t := _ke3(-3.35, -0.6)
		p.kotak(t, Vector3(0.42, 0.95, 0.38), PUTIH if air < 3 else Color("aeb6bb"))
		p.kotak(t + Vector3(0, 0.6, 0.2 * z), Vector3(0.3, 0.2, 0.03), Color("3a3c40"))
		if air < 3:
			p.silinder(t + Vector3(0, 0.95, 0), t + Vector3(0, 1.35, 0), 0.15, 0.15, Color("6cc0ee"), 14)
		else:
			p.kotak(t + Vector3(0, 0.95, 0), Vector3(0.42, 0.45, 0.3), Color("23272e"))
			_led.kotak(t + Vector3(0, 1.05, 0.155 * z), Vector3(0.3, 0.24, 0.01), Color("49b8ea"))
		_tulis("AIR GRATIS", t + Vector3(0, 0.86, 0.2 * z), 0.3, 0.07, Color("1b4f9a"), putar)
		_balok(t.x, t.z, 0.42, 0.4)
	var wifi: int = lv.call("wifi")
	if wifi > 0:
		_wifi(p, _ke3(-0.95, 0.3, 2.95), putar)
	var cctv: int = lv.call("cctv")
	for x: float in [6.2, -2.0, 2.05].slice(0, cctv):
		p.kotak(_ke3(x, -0.6, 2.52), Vector3(0.3, 0.15, 0.15), PUTIH)
		p.kotak(_ke3(x, -0.51, 2.55), Vector3(0.1, 0.1, 0.03), Color("14171c"))
	var mesin: int = lv.call("mesin")
	if mesin > 0:
		var t := _ke3(-4.1, -0.62)
		p.kotak(t, Vector3(0.85, 1.8, 0.62), Color("c8261c") if mesin < 3 else Color("1d2127"))
		(p if mesin == 1 else _led).kotak(t + Vector3(-0.08, 0.6, 0.315 * z), Vector3(0.56, 1.0, 0.02), Color("dff2f7"))
		for r in 3:
			for i in 4:
				p.silinder(t + Vector3(-0.29 + i * 0.14, 0.66 + r * 0.32, 0.34 * z), t + Vector3(-0.29 + i * 0.14, 0.87 + r * 0.32, 0.34 * z), 0.042, 0.042, [Color("e2a42a"), Color("2f8a57"), Color("1f6fa8")][(i + r) % 3], 8)
		_tulis("MINUMAN DINGIN", t + Vector3(0, 1.7, 0.32 * z), 0.75, 0.12, Color.WHITE, putar)
		_balok(t.x, t.z, 0.85, 0.62)
	var tv: int = lv.call("tv")
	if tv > 0:
		var u := Vector2(0.95 + 0.2 * tv, 0.6 + 0.12 * tv)
		p.kotak(_ke3(-0.6, -0.7, 1.72 - u.y / 2), Vector3(u.x + 0.08, u.y + 0.08, 0.05), Color("0f1114"))
		_tulis("BUS KECIL\n" + ("JAK 32  Lebak Bulus   4 mnt\nJAK 51  St. Taman Kota  11 mnt" if _sisi > 0 else "JAK 32  Ptk. Utara   4 mnt\nJAK 51  Ptk. Utara  11 mnt"), _ke3(-0.6, -0.665, 1.76), u.x * 0.9, u.y * 0.8, Color("ffb43c"), putar)
