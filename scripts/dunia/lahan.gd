class_name Lahan
## Ukuran dunia dan aturan tempat berpijak. 1 meter = 40 piksel.

const METER := 40.0
const LEBAR_DUNIA := 4000.0
const KONTRAKAN := Vector2(1610, -146)  ## depan pintu, di ujung gang
const KASUR := Vector2(1530, -302)  ## samping ranjang; bangun tidur di sini
const JENDELA := -0.95  ## letak jendela kontrakan dari tengah mukanya, meter
## Ruangan yang bisa dimasuki. asal = tengah muka bangunan di peta; w, d, pintu, dan isi (perabot) dalam meter, y negatif = ke dalam.
const RUANG := {
	"kontrakan": {"asal": Vector2(1570, -160), "w": 5.2, "d": 5.4, "pintu": 1.0, "isi": [Rect2(-2.6, -5.4, 2.3, 1.35), Rect2(-2.6, -4.05, 0.6, 2.8), Rect2(1.25, -5.4, 1.35, 0.72), Rect2(2.05, -2.1, 0.55, 1.6)]},
	"baju": {"asal": Vector2(1180, 240), "w": 6.0, "d": 6.4, "pintu": 0.0, "isi": [Rect2(-3.0, -6.4, 0.75, 6.0), Rect2(2.25, -4.7, 0.75, 4.3), Rect2(-1.75, -3.55, 1.3, 1.3)]},
	"sepatu": {"asal": Vector2(2160, 240), "w": 4.5, "d": 6.4, "pintu": 0.0, "isi": [Rect2(-2.25, -4.6, 0.62, 3.7), Rect2(1.7, -4.6, 0.55, 3.7), Rect2(-1.15, -3.6, 0.6, 1.4)]},
	"hp": {"asal": Vector2(2380, 240), "w": 5.5, "d": 6.4, "pintu": 1.5, "isi": [Rect2(-2.75, -4.6, 0.7, 3.8), Rect2(2.1, -4.6, 0.65, 3.8), Rect2(-1.75, -3.1, 1.7, 0.8)]},
	"merch": {"asal": Vector2(3115, -20), "w": 3.75, "d": 6.4, "pintu": 0.25, "isi": [Rect2(-1.87, -4.7, 0.62, 4.4), Rect2(1.25, -4.7, 0.62, 3.6)]}}
static var digembok := false  ## sewa nunggak: pintu kontrakan tidak bisa dilewati
const LEHA := Vector2(1865, 296)
const LOKET := Vector2(1912, 824)  ## meja tiket sementara, sampai loket di dalam halte jadi
const RATNA := Vector2(1590, 392)  ## di trotoar, samping Halte Pinggir 1
## Tingkat dan level gate tiap halte utama, diisi Halte.bangun(). Kunci: false = Halte Utama 1, true = Halte Utama 2.
static var _tingkat := {false: 1, true: 1}
static var _gate := {false: 0, true: 0}
## Halte Utama 2 sama persis dengan yang pertama, diputar 180 derajat terhadap tengah zebra cross.
## Benda halte dan penumpangnya memakai koordinat halte pertama, lalu dipindah lewat pose() atau ke_halte().
## Hanya true selama Halte Utama 2 sedang dihitung; yang memasangnya wajib mengembalikan ke false.
static var kedua := false
static var tingkat: int:
	get: return _tingkat[kedua]
	set(v): _tingkat[kedua] = v
static var gate: int:
	get: return _gate[kedua]
	set(v): _gate[kedua] = v
const CERMIN := Vector2(4130, 1655)

## Titik peta menjadi titik halte yang sedang dikelola, dan sebaliknya.
static func ke_halte(p: Vector2) -> Vector2:
	return CERMIN - p if kedua else p

static func pose() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI), Vector3(103.25, 0, 41.375)) if kedua else Transform3D.IDENTITY

## Peron Halte Utama 2 jadi: tenda dan Pak Dirman pulang, tinggal materialnya sampai semua halte lengkap.
static func tenda_ada() -> bool:
	return _tingkat[true] < 2

static var bahan_ada := true

## Tenda dan material Pak Dirman pindah kalau ramp halte utama mulai lewat di situ, supaya jalan ke halte tidak sempit.
static func dirman() -> Vector2:
	if _tingkat[false] < 2:
		return Vector2(1812, 815)
	return Vector2(2330, 815) if _tingkat[true] < 2 else Vector2(1935, 832)

const ZEBRA := Rect2(2010, 440, 110, 775)
const ZEBRA_KAMPUS := Rect2(170, 440, 110, 775)
## Simpang depan kampus: median terbuka dari BUKAAN.x sampai ujung halte yang membulat di BUKAAN.y.
const BUKAAN := Vector2(-80, 295)
const UJUNG_BULAT := 50.0

## Median tetap lebar sampai x RUNCING.x (lahan halte berikutnya), lalu meruncing seperti segitiga menjadi separator beton sampai kaki jalan layang.
const TENGAH_JALAN := 827.5
const RUNCING := Vector2(3720, 4820)
const PEMISAH := 15.0  ## setengah lebar separator
## Jalan layang khusus busway di timur deret ruko: tanjakan mulai di LAYANG.
const LAYANG := 6000.0
const LAYANG_Y := Vector2(690, 965)

const JALUR: Array[Rect2] = [
	Rect2(20, 435, 3960, 295), Rect2(20, 925, 3960, 290),  # aspal: boleh diseberangi di mana saja, risikonya di Lalin
	Rect2(20, 305, 3960, 130), Rect2(2500, 250, 1480, 60), Rect2(2712, -8, 926, 260), Rect2(1522, -100, 96, 410), Rect2(1482, -152, 176, 60), Rect2(2010, 420, 110, 330),
	Rect2(1650, 725, 2330, 205), Rect2(20, 725, 332, 205), Rect2(2010, 900, 110, 320), Rect2(20, 1214, 3960, 106), Rect2(2210, 1270, 180, 160)]
## Bagian halte yang bisa diinjak: masih rata tanah, atau sudah berperon dengan ramp.
const HALTE_BAWAH: Array[Rect2] = [Rect2(345, 728, 1330, 199)]  # sampai bibir aspal, supaya bisa menyeberang langsung
const HALTE_PERON: Array[Rect2] = [Rect2(1320, 812, 340, 60), Rect2(378, 750, 952, 154), Rect2(1320, 748, 340, 52), Rect2(1340, 818, 335, 109), Rect2(1632, 728, 43, 199)]
## Halaman ruko yang mundur, dari toko roti sampai jus buah: [x, y] mobil parkir dan meja warkop.
const PARKIR: Array[Vector2] = [Vector2(2765, 115), Vector2(2865, 115), Vector2(2965, 115), Vector2(3065, 115), Vector2(3520, 115), Vector2(3605, 115)]
const MEJA: Array[Vector2] = [Vector2(3226, 90), Vector2(3290, 90), Vector2(3354, 90)]
const KURSI := Vector2(0, 27)  ## dari meja; pemain duduk di sini, menghadap warkop
const JAJAN := {"warkop": Vector2(3290, 2), "bubur": Vector2(960, 305), "esteh": Vector2(1290, 305), "gorengan": Vector2(1410, 305)}
const HALANGAN: Array[Rect2] = [Rect2(306, 772, 46, 110)]
const BENGKEL: Array[Rect2] = [Rect2(-30, -12, 60, 22), Rect2(-135, 65, 112, 24)]  ## kursi dan tumpukan bahan, dari titik dirman()

## Tengah meja kasir toko, meter dari tengah mukanya.
static func kasir_lokal(w: float, d: float) -> Vector2:
	return Vector2(w / 2 - 1.2, -d + 1.45)

## Titik berdiri di depan kasir.
static func kasir(toko: String) -> Vector2:
	return RUANG[toko]["asal"] + (kasir_lokal(RUANG[toko]["w"], RUANG[toko]["d"]) + Vector2(0, 0.75)) * METER

static func pintu(ruang: String) -> Vector2:
	return RUANG[ruang]["asal"] + Vector2(RUANG[ruang]["pintu"], 0) * METER

## Nama ruangan tempat titik itu berada, "" kalau di luar.
static func di_ruang(p: Vector2) -> String:
	for n: String in RUANG:
		var r: Dictionary = RUANG[n]
		var q: Vector2 = (p - r["asal"]) / METER
		if absf(q.x) < r["w"] / 2 and q.y < 0 and q.y > -r["d"]:
			return n
	return ""

static func _lantai_ruang(p: Vector2) -> bool:
	for n: String in RUANG:
		var r: Dictionary = RUANG[n]
		var q: Vector2 = (p - r["asal"]) / METER
		if absf(q.x - r["pintu"]) < 0.36 and q.y > -0.7 and q.y < 1.7:
			return not (digembok and n == "kontrakan" and q.y < 0.2)
		if absf(q.x) < r["w"] / 2 - 0.25 and q.y < -0.5 and q.y > 0.3 - r["d"]:
			var k := kasir_lokal(r["w"], r["d"])
			if n != "kontrakan" and q.y < k.y + 0.5 and q.x > k.x - 1.15:
				return false
			return not (r["isi"] as Array).any(func(h: Rect2) -> bool: return h.grow(0.15).has_point(q))
	return false

## Trotoar dan median 15 cm di atas aspal.
static func tinggi(p: Vector2) -> float:
	var t := _tinggi_peron(p, _tingkat[false])
	if t < 0:
		t = _tinggi_peron(CERMIN - p, _tingkat[true])
	if t >= 0:
		return t
	return 0.0 if p.y > 450 and p.y < 1205 and absf(p.y - TENGAH_JALAN) > setengah_median(p.x) else 0.15

## -1 = bukan di peron atau ramp.
static func _tinggi_peron(p: Vector2, tingkat_ini: int) -> float:
	if tingkat_ini >= 2 and p.y > 736 and p.y < 920 and p.x > Halte.X0 * METER and p.x < Halte.RAMP * METER and (p.x < Halte.X1 * METER or p.y < 809):
		return lerpf(Halte.LANTAI, 0.17, clampf((p.x / METER - Halte.X1 - 1.4) / (Halte.RAMP - Halte.X1 - 1.4), 0, 1))
	if tingkat_ini >= 2 and p.y > 812 and p.y < 872 and p.x >= Halte.X1 * METER and p.x < Halte.TANGGA * METER:
		return lerpf(Halte.LANTAI, 0.15, (p.x / METER - Halte.X1) / (Halte.TANGGA - Halte.X1))
	return -1.0

## Beda tinggi yang tidak bisa dilangkahi: tepi peron dan sisi ramp.
static func terjal(dari: Vector2, ke: Vector2) -> bool:
	return absf(tinggi(ke) - tinggi(dari)) > 0.3

static func setengah_median(x: float) -> float:
	if x > LAYANG or (x > BUKAAN.x and x < BUKAAN.y):
		return 0.0
	if x <= BUKAAN.x:
		return 26.0
	if x < BUKAAN.y + UJUNG_BULAT:
		return 97.5 * sqrt(1.0 - pow((BUKAAN.y + UJUNG_BULAT - x) / UJUNG_BULAT, 2))
	return lerpf(97.5, PEMISAH, clampf(inverse_lerp(RUNCING.x, RUNCING.y, x), 0, 1))

## Tinggi jalan layang dalam meter: melengkung halus 20 m, lalu menanjak tetap 8 persen.
static func tinggi_layang(x: float) -> float:
	var d := maxf(x - LAYANG, 0.0) / METER
	return 0.002 * d * d if d < 20.0 else 0.8 + 0.08 * (d - 20.0)

## Di aspal, di luar zebra cross.
static func menyeberang_liar(p: Vector2) -> bool:
	return tinggi(p) == 0.0 and not ZEBRA.has_point(p) and not ZEBRA_KAMPUS.has_point(p)

static func bisa_diinjak(p: Vector2, tambahan: Array[Rect2]) -> bool:
	for r in HALANGAN + tambahan:
		if r.has_point(p):
			return false
	if (tenda_ada() and BENGKEL[0].has_point(p - dirman())) or (bahan_ada and BENGKEL[1].has_point(p - dirman())):
		return false
	for m in PARKIR:
		if absf(p.x - m.x) < 46 and absf(p.y - m.y) < 96:
			return false
	for m in MEJA:
		if absf(p.x - m.x) < 18 and absf(p.y - m.y) < 14:
			return false
	for dua: bool in [false, true]:
		var q := CERMIN - p if dua else p
		if HALTE_BAWAH[0].has_point(q):
			return _tingkat[dua] < 2 or HALTE_PERON.any(func(r: Rect2) -> bool: return r.has_point(q))
	for r: Rect2 in JALUR:
		if r.has_point(p):
			return true
	return p.y < 310 and _lantai_ruang(p)
