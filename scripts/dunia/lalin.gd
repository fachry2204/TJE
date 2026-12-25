class_name Lalin
extends Node
## Lalu lintas Jl. Ciledug Raya. Jumlah kendaraan tetap; yang keluar layar dipakai lagi dari ujung lain.
## Jalur kiri: sisi utara ke timur, sisi selatan ke barat. Bus memakai lajur di samping median.

const LAJUR := [
	{"y": 510.0, "arah": 1, "isi": ["mobil", "mobil", "mobil", "mobil", "mobil", "mobil", "mobil", "mobil", "mobil"], "laju": 150.0},
	{"y": 582.0, "arah": 1, "isi": ["motor", "motor", "motor", "motor", "motor", "motor", "motor", "motor", "motor", "motor", "motor"], "laju": 205.0},
	{"y": 665.0, "arah": 1, "isi": ["bus", "mobil", "mobil", "bus", "mobil", "bus", "mobil", "mobil"], "laju": 140.0},
	{"y": 990.0, "arah": -1, "isi": ["bus", "mobil", "bus", "mobil", "mobil", "bus", "mobil", "mobil"], "laju": 140.0},
	{"y": 1072.0, "arah": -1, "isi": ["motor", "motor", "motor", "motor", "motor", "motor", "motor", "motor", "motor", "motor", "motor"], "laju": 205.0},
	{"y": 1145.0, "arah": -1, "isi": ["mobil", "mobil", "mobil", "mobil", "mobil", "mobil", "mobil", "mobil", "mobil"], "laju": 150.0}]
## Kendaraan muncul dan hilang sejauh ini di luar batas main; di timur lebih jauh supaya bus sempat naik jalan layang.
const LUAR := {-1: 2000.0, 1: 3500.0}
const PANJANG := {"bus": 480.0, "mobil": 176.0, "motor": 84.0}
const LEBAR := {"bus": 100.0, "mobil": 72.0, "motor": 34.0}
const BADAN := 10.0  ## setengah lebar orang
const PELAN := 60.0  ## di bawah laju ini kendaraan masih sempat berhenti, di atasnya bisa menabrak
const HALTE_X := 760.0
const LAMA_BERHENTI := 5.0

## Di timur ruko, bus masuk ke jalan layang di tengah dan mobil di lajur yang sama menepi ke jalan biasa.
const TENGAH := 827.5
const GESER := {"bus": 70.5, "mobil": 191.5}  ## jarak dari TENGAH setelah pindah

signal marah(k: Kendaraan)
signal menabrak(k: Kendaraan)

class Kendaraan:
	var jenis: String
	var s: float  ## jarak titik tengah dari ujung masuk
	var laju := 0.0
	var henti := -1.0  ## bus: sisa waktu di halte; -1 = belum berhenti
	var gambar: Armada
	var jeda_marah := 0.0

var _tahu_bulat := true  ## satu mobil Tahu Bulat selalu ada di jalan

## Tiap lajur terurut dari yang paling depan.
var lajur: Array[Array] = []

func siapkan(induk: Node3D = null) -> void:
	var bus_ke := 0
	for l: Dictionary in LAJUR:
		var isi: Array[Kendaraan] = []
		var s: float = Lahan.LEBAR_DUNIA + LUAR[l["arah"]] - randf_range(100, 500)
		var jarak: float = (Lahan.LEBAR_DUNIA + LUAR[1] + LUAR[-1]) / l["isi"].size()  # merata, supaya jalan tidak kosong lama
		for jenis: String in l["isi"]:
			var k := Kendaraan.new()
			k.jenis = jenis
			k.s = s
			k.laju = l["laju"]
			s -= jarak * randf_range(0.7, 1.3)
			if induk:
				k.gambar = _gambar(k, bus_ke, l)
				induk.add_child(k.gambar)
			bus_ke += int(jenis == "bus")
			isi.append(k)
		lajur.append(isi)

func _gambar(k: Kendaraan, bus_ke: int, l: Dictionary) -> Armada:
	var g: Armada
	match k.jenis:
		"bus": g = Armada.bus(Armada.BUS[bus_ke % Armada.BUS.size()])
		"mobil" when _tahu_bulat:
			g = Armada.tahu_bulat()
			_tahu_bulat = false
		"mobil": g = Armada.mobil(randi() % Armada.MOBIL.size())
		_: g = Armada.motor(randi() % Armada.MOTOR.size())
	g.position.z = l["y"] / Lahan.METER
	g.rotation.y = 0.0 if l["arah"] > 0 else PI
	return g

## Roda depan dan belakang sama-sama mengikuti lajur, jadi badan ikut berbelok dan menanjak.
func _letakkan(k: Kendaraan, i: int, x: float) -> void:
	var g := k.gambar
	if (i != 2 and i != 3) or x < Lahan.MEDIAN_HABIS - 300:
		# Semua disetel ulang: kendaraan daur ulang masih membawa tinggi dan arah dari jalan layang.
		g.position = Vector3(x, 0, LAJUR[i]["y"]) / Lahan.METER
		g.rotation = Vector3(0, 0.0 if LAJUR[i]["arah"] > 0 else PI, 0)
		return
	var p: float = PANJANG[k.jenis] * 0.35
	var titik := func(px: float) -> Vector3:
		return Vector3(px / Lahan.METER, Lahan.tinggi_layang(px) if k.jenis == "bus" else 0.0, y_di(k.jenis, i, px) / Lahan.METER)
	var a: Vector3 = titik.call(x - p)
	var b: Vector3 = titik.call(x + p)
	var arah := (b - a).normalized()
	var timur: bool = LAJUR[i]["arah"] > 0
	g.position = (a + b) / 2
	g.rotation = Vector3(0, atan2(-arah.z, arah.x) + (0.0 if timur else PI), asin(arah.y) * (1 if timur else -1))

## 1 = bus sisi utara sedang berhenti di halte, -1 = sisi selatan, 0 = tidak ada.
func bus_di_halte() -> int:
	for i in LAJUR.size():
		for k: Kendaraan in lajur[i]:
			if k.jenis == "bus" and k.henti > 0:
				return LAJUR[i]["arah"]
	return 0

## Kotak badan bus dan mobil di sekitar titik ini, untuk dihindari kamera.
func badan_dekat(p: Vector3) -> Array[AABB]:
	var hasil: Array[AABB] = []
	for l in lajur:
		for k: Kendaraan in l:
			if k.jenis != "motor" and k.gambar.position.distance_squared_to(p) < 170:
				hasil.append(_kotak(k).grow(0.3))
	return hasil

## Kendaraan yang tetap mengenai kamera disembunyikan sebentar, supaya bagian dalamnya tidak terlihat.
func buka_pandangan(kamera: Vector3) -> void:
	for l in lajur:
		for k: Kendaraan in l:
			k.gambar.visible = not _kotak(k).grow(0.1).has_point(kamera)

static func _kotak(k: Kendaraan) -> AABB:
	var u := Vector3(PANJANG[k.jenis] / Lahan.METER, 3.4 if k.jenis == "bus" else 1.9, LEBAR[k.jenis] / Lahan.METER)
	return AABB(k.gambar.position - Vector3(u.x / 2, 0, u.z / 2), u)

## Badan kendaraan yang menempati titik ini.
func di_titik(p: Vector2) -> Kendaraan:
	for i in LAJUR.size():
		for k: Kendaraan in lajur[i]:
			if _kena(k, i, p):
				return k
	return null

func _kena(k: Kendaraan, i: int, p: Vector2) -> bool:
	return absf(p.y - y_di(k.jenis, i, p.x)) < LEBAR[k.jenis] / 2 + BADAN and absf(p.x - x_dari(k.s, LAJUR[i]["arah"])) < PANJANG[k.jenis] / 2 + BADAN

static func y_di(jenis: String, i: int, x: float) -> float:
	var y: float = LAJUR[i]["y"]
	if i != 2 and i != 3:
		return y
	return lerpf(y, TENGAH + GESER[jenis] * (-1 if i == 2 else 1), smoothstep(Lahan.MEDIAN_HABIS, Lahan.LAYANG - 20, x))

static func x_dari(s: float, arah: int) -> float:
	return s if arah > 0 else Lahan.LEBAR_DUNIA - s

func maju(delta: float, raka: Vector2) -> void:
	var liar := Lahan.menyeberang_liar(raka)
	var di_aspal := Lahan.tinggi(raka) == 0.0
	var korban_dari: Kendaraan = null
	for i in LAJUR.size():
		var arah: int = LAJUR[i]["arah"]
		var isi := lajur[i]
		# Raka di zebra cross menghentikan sisi jalan yang sedang ia lewati, sejak selangkah sebelum turun.
		var menyeberang := Lahan.ZEBRA.has_point(raka) and (raka.y < 745 if arah > 0 else raka.y > 905)
		var garis := x_dari(Lahan.ZEBRA.position.x if arah > 0 else Lahan.ZEBRA.end.x, arah) - 24
		var halte := x_dari(HALTE_X, arah)
		for n in isi.size():
			var k: Kendaraan = isi[n]
			var depan: float = k.s + PANJANG[k.jenis] / 2
			var ruang := INF
			if n > 0:
				ruang = isi[n - 1].s - PANJANG[isi[n - 1].jenis] / 2 - depan - 26
			if menyeberang and depan <= garis + 6:
				ruang = minf(ruang, garis - depan)
			if k.jenis == "bus" and k.s <= halte + 2 and k.henti != 0.0:
				ruang = minf(ruang, halte - k.s)
				if halte - k.s < 6:
					k.henti = LAMA_BERHENTI if k.henti < 0 else maxf(k.henti - delta, 0.0)
			var tuju: float = LAJUR[i]["laju"]
			var ke_raka := x_dari(raka.x, arah) - BADAN - depan
			k.jeda_marah -= delta
			if di_aspal and ke_raka > -PANJANG[k.jenis] - BADAN * 2:
				if liar and ke_raka > 0 and ke_raka < 420 and (raka.y < 800) == (arah > 0) and k.jeda_marah <= 0:
					k.jeda_marah = randf_range(3.0, 5.0)
					marah.emit(k)
				if ke_raka < 420 and absf(raka.y - y_di(k.jenis, i, raka.x)) < LEBAR[k.jenis] / 2 + BADAN:
					if not liar or k.laju <= PELAN:
						ruang = minf(ruang, ke_raka - 14)
					else:
						tuju *= 0.6
			# Kecepatan yang masih bisa direm sebelum ruang habis.
			var aman := sqrt(2.0 * 260.0 * maxf(ruang, 0.0))
			k.laju = minf(move_toward(k.laju, tuju, 110 * delta), aman)
			var maju_s := minf(k.laju * delta, maxf(ruang, 0.0))
			k.s += maju_s
			if liar and k.laju > PELAN and _kena(k, i, raka):
				korban_dari = k
			if k.gambar:
				k.gambar.jalan(maju_s / Lahan.METER, k.laju / Lahan.METER, delta)
		if isi[0].s > Lahan.LEBAR_DUNIA + LUAR[arah]:
			var k: Kendaraan = isi.pop_front()
			k.s = minf(-LUAR[-arah], isi[-1].s - PANJANG[isi[-1].jenis] / 2 - PANJANG[k.jenis] / 2 - randf_range(120, 420))
			k.henti = -1.0
			isi.append(k)
		for k: Kendaraan in isi:
			if k.gambar:
				_letakkan(k, i, x_dari(k.s, arah))
	if korban_dari:
		menabrak.emit(korban_dari)
