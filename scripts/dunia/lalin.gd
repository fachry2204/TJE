class_name Lalin
extends Node
## Lalu lintas Jl. Ciledug Raya. Jumlah kendaraan tetap; yang keluar layar dipakai lagi dari ujung lain.
## Jalur kiri: sisi utara ke timur, sisi selatan ke barat. Bus besar memakai lajur di samping median, bus kecil dan angkot lajur di samping trotoar.

const LAJUR := [
	{"y": 510.0, "arah": 1, "isi": ["mobil", "mobil", "mobil", "mobil", "mobil", "mobil", "mobil", "mobil", "mobil"], "laju": 150.0},
	{"y": 582.0, "arah": 1, "isi": ["motor", "motor", "motor", "motor", "motor", "motor", "motor", "motor", "motor", "motor", "motor"], "laju": 205.0},
	{"y": 665.0, "arah": 1, "isi": ["mobil", "mobil", "mobil", "mobil", "mobil"], "laju": 140.0},
	{"y": 990.0, "arah": -1, "isi": ["mobil", "mobil", "mobil", "mobil", "mobil"], "laju": 140.0},
	{"y": 1072.0, "arah": -1, "isi": ["motor", "motor", "motor", "motor", "motor", "motor", "motor", "motor", "motor", "motor", "motor"], "laju": 205.0},
	{"y": 1145.0, "arah": -1, "isi": ["mobil", "mobil", "mobil", "mobil", "mobil", "mobil", "mobil", "mobil", "mobil"], "laju": 150.0}]
## Kendaraan muncul dan hilang sejauh ini di luar batas main; di timur lebih jauh supaya bus sempat naik jalan layang.
const LUAR := {-1: 2000.0, 1: 3500.0}
const PANJANG_BUS := {"kecil": 304.0, "mikro": 160.0}  ## selain ini 12 m
const PANJANG := {"bus": 480.0, "mobil": 176.0, "motor": 84.0}
const LEBAR := {"bus": 100.0, "mobil": 72.0, "motor": 34.0}
const BADAN := 10.0  ## setengah lebar orang
const PELAN := 60.0  ## di bawah laju ini kendaraan masih sempat berhenti, di atasnya bisa menabrak
const HALTE_X := 760.0
## Angkot dan bus kecil memakai lajur paling kiri dan berhenti di trotoar: x pintu tiap arah.
const HENTI_BAWAH := {1: 1664.0, -1: 1416.0}
const LAMA_BERHENTI := 7.5  ## cukup untuk dua orang turun dan antrean naik satu-satu
## Lajur untuk tiap kunci Antrean.baris.
const LAJUR_BUS := {1: 2, -1: 3, 2: 0, -2: 5}
const PINTU := {"kecil": 126.0}  ## pintu depan bus kecil di muka titik tengahnya; bus lain memakai pintu tengah

## Setelah median meruncing, bus merapat ke separator untuk naik jalan layang; mobil dan angkot di lajur yang sama menepi ke jalan biasa.
const TENGAH := Lahan.TENGAH_JALAN
const PINDAH := Vector2(4150, 5850)
const GESER := {"bus": 70.5, "mobil": 191.5}  ## jarak dari TENGAH setelah pindah

static func henti_bawah(sisi: int) -> float:
	return HENTI_BAWAH[signi(sisi)]

## Halte yang sudah buka; bus hanya berhenti di sana. Bus besar mampir ke kedua halte utama.
var buka: Array = ["utara", "selatan", "utama1"]

signal bus_tiba(k: Kendaraan, arah: int, di: String)
signal marah(k: Kendaraan)
signal menabrak(k: Kendaraan)

class Kendaraan:
	var jenis: String
	var model := ""  ## bus: id di data/halte.json
	var lewat := ""  ## seperti jenis, tapi angkot milik halte lewat jalur mobil: tidak naik jalan layang
	var panjang := 0.0
	var s: float  ## jarak titik tengah dari ujung masuk
	var laju := 0.0
	var henti := -1.0  ## bus: sisa waktu di halte; -1 = sedang menuju halte berikutnya
	var di := ""  ## bus: halte tempatnya sedang atau terakhir berhenti
	var rute := {}  ## bus: isi data/rute.json "pengumuman", sama untuk LED, papan halte, dan pengeras suara
	var ke := 0  ## bus: nomor halte berikutnya di sepanjang lajurnya
	var gambar: Armada
	var jeda_marah := 0.0

var jam := 8.0
var libur := false
var _giliran := randi() % 5
var _tahu_bulat := true  ## satu mobil Tahu Bulat selalu ada di jalan

## Jam berangkat dan pulang kerja: kendaraan merayap maju-berhenti di ruas depan halte sampai titik SUMBAT, lalu jalan cair lagi.
var macet := false
## Jalan depan kampus terendam: tidak ada yang bisa lewat.
var banjir := false
const SUMBAT := {1: 2420.0, -1: 330.0}  ## koordinat halte pertama
const BANJIR := {1: -110.0, -1: 480.0}  ## tepi genangan dari tiap arah
const RUAS_MACET := 1700.0
var _ombak := 0.0

## Tiap lajur terurut dari yang paling depan.
var lajur: Array[Array] = []

var _induk: Node3D

## `armada` = id bus yang dimiliki, `arah` = baris yang didatangi masing-masing (Keadaan.arah_bus).
func siapkan(induk: Node3D = null, armada: Array = [], arah: Array = []) -> void:
	_induk = induk
	for i in LAJUR.size():
		var l: Dictionary = LAJUR[i]
		var isi: Array[Kendaraan] = []
		var bus := _jatah(i, armada, arah)
		var semua: Array = l["isi"].duplicate()
		for n in bus.size():
			semua.insert(mini(n * 3, semua.size()), "bus:" + str(bus[n]))
		var s: float = Lahan.LEBAR_DUNIA + LUAR[l["arah"]] - randf_range(100, 500)
		var jarak: float = (Lahan.LEBAR_DUNIA + LUAR[1] + LUAR[-1]) / semua.size()  # merata, supaya jalan tidak kosong lama
		for jenis: String in semua:
			var k := _kendaraan(jenis, l)
			k.s = s
			s -= jarak * randf_range(0.7, 1.3)
			isi.append(k)
		lajur.append(isi)

## Bus di lajur ini; yang mogok (arah 0) tidak jalan. Tanpa `arah`, bus bergiliran ke timur dan ke barat.
static func _jatah(i: int, armada: Array, arah: Array) -> Array:
	var h := []
	for n in armada.size():
		if i == LAJUR_BUS.get(arah[n] if n < arah.size() else (1 if n % 2 == 0 else -1) * (2 if di_bawah(armada[n]) else 1), -1):
			h.append(armada[n])
	return h

## Bus yang dijual hilang, bus baru masuk dari belakang antrean.
func atur_bus(armada: Array, arah: Array = []) -> void:
	for i: int in LAJUR_BUS.values():
		var perlu := _jatah(i, armada, arah)
		for k: Kendaraan in lajur[i].duplicate():
			if k.jenis == "bus":
				if k.model in perlu:
					perlu.erase(k.model)
				else:
					lajur[i].erase(k)
					k.gambar.queue_free()
		for id: String in perlu:
			var k := _kendaraan("bus:" + id, LAJUR[i])
			_ke_belakang(k, lajur[i], LUAR[-LAJUR[i]["arah"]])
			lajur[i].append(k)

func _ke_belakang(k: Kendaraan, isi: Array, luar: float) -> void:
	k.s = minf(-luar, isi[-1].s - isi[-1].panjang / 2 - k.panjang / 2 - randf_range(120, 420))
	k.henti = -1.0
	k.ke = 0

func _kendaraan(jenis: String, l: Dictionary) -> Kendaraan:
	var k := Kendaraan.new()
	k.jenis = jenis.get_slice(":", 0)
	k.model = jenis.get_slice(":", 1)
	k.lewat = "mobil" if k.model == "mikro" else k.jenis
	k.panjang = PANJANG_BUS.get(k.model, PANJANG[k.jenis])
	k.laju = l["laju"]
	if _induk:
		k.gambar = _gambar(k, l)
		_induk.add_child(k.gambar)
	_beri_rute(k, l["arah"])
	return k

static func _rute(kecil: bool, arah: int, pukul: float, hari_libur: bool) -> Array:
	return rute_jalan("%s_%s" % ["kecil" if kecil else "besar", "timur" if arah > 0 else "barat"], pukul, hari_libur)

func _beri_rute(k: Kendaraan, arah: int) -> void:
	if k.jenis != "bus":
		return
	var ada := _rute(di_bawah(k.model), arah, jam, libur)
	_giliran += 1
	k.rute = ada[_giliran % ada.size()]
	if k.gambar:
		k.gambar.tujuan(k.rute)

## Rute yang beroperasi pada jam dan hari itu. Rute malam melewati tengah malam: [22, 5].
static func rute_jalan(kunci: String, pukul: float, hari_libur: bool) -> Array:
	return DataGame.ambil("rute")["pengumuman"][kunci].filter(func(r: Dictionary) -> bool:
		var j: Array = r.get("jam", [0, 24])
		var buka: bool = pukul >= j[0] and pukul < j[1] if j[0] < j[1] else pukul >= j[0] or pukul < j[1]
		return buka and r.get("hari", "libur" if hari_libur else "kerja") == ("libur" if hari_libur else "kerja"))

## Isi papan halte: [rute, menit game sampai tiba], yang terdekat dulu. 0 = sedang berhenti, -1 = busnya belum di jalan.
func jadwal(di: String) -> Array:
	var h := []
	var per_menit: float = DataGame.nilai("ekonomi", "waktu/detik_per_jam") / 60.0
	for arah: int in [1, -1] if Keadaan.utama(di) else [1 if di == "utara" else -1]:
		var tiba := {}
		var kecil := not Keadaan.utama(di)
		for k: Kendaraan in lajur[LAJUR_BUS[arah * (2 if kecil else 1)]]:
			if k.jenis != "bus":
				continue
			for x: Array in _pemberhentian(k, arah):
				if x[1] == di and x[0] - k.s > -6:
					var menit := 0 if k.henti > 0 and k.di == di else maxi(1, ceili((x[0] - k.s) / LAJUR[LAJUR_BUS[arah]]["laju"] / per_menit))
					tiba[k.rute] = mini(menit, tiba.get(k.rute, 999))
		for r: Dictionary in _rute(kecil, arah, jam, libur):
			tiba[r] = tiba.get(r, -1)
		for r: Dictionary in tiba:
			h.append([r, tiba[r]])
	h.sort_custom(func(a: Array, b: Array) -> bool: return (a[1] if a[1] >= 0 else 999) < (b[1] if b[1] >= 0 else 999))
	return h

func _gambar(k: Kendaraan, l: Dictionary) -> Armada:
	var g: Armada
	match k.jenis:
		"bus": g = Armada.bus(k.model)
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
	if (i != 2 and i != 3) or x < PINDAH.x - 300:
		# Semua disetel ulang: kendaraan daur ulang masih membawa tinggi dan arah dari jalan layang.
		g.position = Vector3(x, 0, LAJUR[i]["y"]) / Lahan.METER
		g.rotation = Vector3(0, 0.0 if LAJUR[i]["arah"] > 0 else PI, 0)
		return
	var p: float = k.panjang * 0.35
	var titik := func(px: float) -> Vector3:
		return Vector3(px / Lahan.METER, Lahan.tinggi_layang(px) if k.lewat == "bus" else 0.0, y_di(k.lewat, i, px) / Lahan.METER)
	var a: Vector3 = titik.call(x - p)
	var b: Vector3 = titik.call(x + p)
	var arah := (b - a).normalized()
	var timur: bool = LAJUR[i]["arah"] > 0
	g.position = (a + b) / 2
	g.rotation = Vector3(0, atan2(-arah.z, arah.x) + (0.0 if timur else PI), asin(arah.y) * (1 if timur else -1))

## Halte di sepanjang lajur ini, urut dari yang pertama dilewati: [jarak s, id halte].
func _pemberhentian(k: Kendaraan, arah: int) -> Array:
	var h := []
	if di_bawah(k.model):
		h.append([HENTI_BAWAH[arah], "utara" if arah > 0 else "selatan"])
	else:
		h.append([HALTE_X, "utama1"])
		h.append([Lahan.CERMIN.x - HALTE_X, "utama2"])
		if arah < 0:
			h.reverse()
	return h.filter(func(x: Array) -> bool: return x[1] in buka).map(func(x: Array) -> Array: return [x_dari(x[0], arah) - PINTU.get(k.model, 0.0), x[1]])

## [id halte, kunci Antrean.baris] yang busnya sedang berhenti, atau kosong. Halte utama didahulukan.
func bus_di_halte() -> Array:
	for t: String in ["utama1", "utama2", "utara", "selatan"]:
		for sisi: int in ([1, -1] if Keadaan.utama(t) else [2 if t == "utara" else -2]):
			if not bus_berhenti(sisi, t).is_empty():
				return [t, sisi]
	return []

## [id bus, sisa detik] bus yang sedang membuka pintu untuk baris ini, atau kosong.
func bus_berhenti(sisi: int, di := "") -> Array:
	if di == "":
		di = {2: "utara", -2: "selatan"}.get(sisi, "utama1")
	for k: Kendaraan in lajur[LAJUR_BUS[-sisi if di == "utama2" else sisi]]:
		if k.jenis == "bus" and k.henti > 0 and k.di == di:
			return [k.model, k.henti]
	return []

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

## Tidak ada badan kendaraan di zebra cross halte, sisi utara atau selatan.
func zebra_kosong(utara: bool) -> bool:
	for i: int in ([0, 1, 2] if utara else [3, 4, 5]):
		for k: Kendaraan in lajur[i]:
			if absf(x_dari(k.s, LAJUR[i]["arah"]) - Lahan.ZEBRA.get_center().x) < (k.panjang + Lahan.ZEBRA.size.x) / 2 + 17:  # moncong yang sudah lewat garis henti
				return false
	return true

static func _kotak(k: Kendaraan) -> AABB:
	var u := Vector3(k.panjang / Lahan.METER, 3.4 if k.jenis == "bus" else 1.9, LEBAR[k.lewat] / Lahan.METER)
	return AABB(k.gambar.position - Vector3(u.x / 2, 0, u.z / 2), u)

## Badan kendaraan yang menempati titik ini.
func di_titik(p: Vector2) -> Kendaraan:
	for i in LAJUR.size():
		for k: Kendaraan in lajur[i]:
			if _kena(k, i, p):
				return k
	return null

func _kena(k: Kendaraan, i: int, p: Vector2) -> bool:
	return absf(p.y - y_di(k.lewat, i, p.x)) < LEBAR[k.lewat] / 2 + BADAN and absf(p.x - x_dari(k.s, LAJUR[i]["arah"])) < k.panjang / 2 + BADAN

static func y_di(jenis: String, i: int, x: float) -> float:
	var y: float = LAJUR[i]["y"]
	if i != 2 and i != 3:
		return y
	return lerpf(y, TENGAH + GESER[jenis] * (-1 if i == 2 else 1), smoothstep(PINDAH.x, PINDAH.y, x))

static func di_bawah(model: String) -> bool:
	return PANJANG_BUS.has(model)

static func x_dari(s: float, arah: int) -> float:
	return s if arah > 0 else Lahan.LEBAR_DUNIA - s

## `penyeberang` = orang lain di zebra cross yang juga ditunggu kendaraan.
func maju(delta: float, raka: Vector2, penyeberang: Array[Vector2] = []) -> void:
	var liar := Lahan.menyeberang_liar(raka)
	var di_aspal := Lahan.tinggi(raka) == 0.0
	var korban_dari: Kendaraan = null
	_ombak += delta
	for i in LAJUR.size():
		var arah: int = LAJUR[i]["arah"]
		var isi := lajur[i]
		# Raka di zebra cross menghentikan sisi jalan yang sedang ia lewati, sejak selangkah sebelum turun.
		var garis: Array[float] = []
		for z: Rect2 in [Lahan.ZEBRA, Lahan.ZEBRA_KAMPUS]:
			if ([raka] + penyeberang).any(func(o: Vector2) -> bool: return z.has_point(o) and (o.y < 745 if arah > 0 else o.y > 905)):
				garis.append(x_dari(z.position.x if arah > 0 else z.end.x, arah) - 24)
		if banjir:
			garis.append(x_dari(BANJIR[arah], arah))
		var sumbat := x_dari(Lahan.CERMIN.x - SUMBAT[-arah] if "utama2" in buka else SUMBAT[arah], arah)
		var mulut := x_dari(Lahan.ZEBRA.position.x if arah > 0 else Lahan.ZEBRA.end.x, arah) - 24
		for n in isi.size():
			var k: Kendaraan = isi[n]
			var depan: float = k.s + k.panjang / 2
			var ruang := INF
			if n > 0:
				ruang = isi[n - 1].s - isi[n - 1].panjang / 2 - depan - 26
			for g in garis:
				if depan <= g + 6:
					ruang = minf(ruang, g - depan)
			# Kalau di seberang belum ada tempat, tidak berhenti di atas zebra cross.
			if n > 0 and depan <= mulut + 6 and isi[n - 1].laju < 40 and isi[n - 1].s - isi[n - 1].panjang / 2 < mulut + Lahan.ZEBRA.size.x + 48 + k.panjang:
				ruang = minf(ruang, mulut - depan)
			if k.jenis == "bus":
				var singgah := _pemberhentian(k, arah)
				while k.ke < singgah.size() and k.henti <= 0 and k.s > singgah[k.ke][0] + 2:  # sudah lewat
					k.ke += 1
				if k.ke < singgah.size():
					var halte: float = singgah[k.ke][0]
					ruang = minf(ruang, halte - k.s)
					if halte - k.s < 6:
						if k.henti < 0:
							k.di = singgah[k.ke][1]
							k.henti = LAMA_BERHENTI
							bus_tiba.emit(k, arah, k.di)
						else:
							k.henti -= delta
							if k.henti <= 0:
								k.henti = -1.0
								k.ke += 1
			var tuju: float = LAJUR[i]["laju"]
			if macet and depan > sumbat - RUAS_MACET and depan < sumbat:
				# Gelombang berhenti menjalar ke belakang, jadi tidak ada titik berhenti yang tetap; zebra cross tetap dikosongkan.
				var di_zebra := depan > mulut + 6 and depan - k.panjang < mulut + Lahan.ZEBRA.size.x + 48
				tuju = DataGame.nilai("jalanan", "macet/laju_motor" if k.jenis == "motor" else "macet/laju_mobil") / 3.6 * Lahan.METER * (1.0 if di_zebra else maxf(sin(k.s / 110 + _ombak * 0.9 + i * 2), 0.0))
			var ke_raka := x_dari(raka.x, arah) - BADAN - depan
			k.jeda_marah -= delta
			if di_aspal and ke_raka > -k.panjang - BADAN * 2:
				if liar and ke_raka > 0 and ke_raka < 420 and (raka.y < 800) == (arah > 0) and k.jeda_marah <= 0:
					k.jeda_marah = randf_range(3.0, 5.0)
					marah.emit(k)
				if ke_raka < 420 and absf(raka.y - y_di(k.lewat, i, raka.x)) < LEBAR[k.lewat] / 2 + BADAN:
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
				if k.jenis == "bus":
					k.gambar.buka_pintu(k.henti > 0.9, delta)
				k.gambar.jalan(maju_s / Lahan.METER, k.laju / Lahan.METER, delta)
		if isi[0].s > Lahan.LEBAR_DUNIA + LUAR[arah]:
			var k: Kendaraan = isi.pop_front()
			_ke_belakang(k, isi, LUAR[-arah])
			_beri_rute(k, arah)
			isi.append(k)
		for k: Kendaraan in isi:
			if k.gambar:
				_letakkan(k, i, x_dari(k.s, arah))
	if korban_dari:
		menabrak.emit(korban_dari)
