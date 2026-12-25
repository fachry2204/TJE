class_name Lahan
## Ukuran dunia dan aturan tempat berpijak. 1 meter = 40 piksel.

const METER := 40.0
const LEBAR_DUNIA := 4000.0
const AWAL := Vector2(2280, 770)
const DIRMAN := Vector2(1812, 815)
const LEHA := Vector2(1865, 376)
const RATNA := Vector2(2085, 825)
const BAHAN := Vector2(1732, 893)
const ZEBRA := Rect2(2010, 440, 110, 775)

## Jalan layang khusus busway di timur deret ruko: median habis di MEDIAN_HABIS, tanjakan mulai di LAYANG.
const MEDIAN_HABIS := 3560.0
const LAYANG := 4000.0
const LAYANG_Y := Vector2(690, 965)

const JALUR: Array[Rect2] = [
	Rect2(20, 435, 3960, 295), Rect2(20, 925, 3960, 290), Rect2(3570, 725, 410, 205),  # aspal: boleh diseberangi di mana saja, risikonya di Lalin
	Rect2(20, 385, 3960, 50), Rect2(2500, 330, 1480, 60), Rect2(2712, 72, 926, 260), Rect2(1522, 215, 96, 175), Rect2(2010, 420, 110, 330),
	Rect2(1650, 742, 1910, 170), Rect2(2010, 900, 110, 320), Rect2(20, 1214, 3960, 66), Rect2(2210, 1270, 180, 120)]
## Halaman ruko yang mundur, dari toko roti sampai jus buah: [x, y] mobil parkir dan meja warkop.
const PARKIR: Array[Vector2] = [Vector2(2765, 195), Vector2(2865, 195), Vector2(2965, 195), Vector2(3065, 195), Vector2(3520, 195), Vector2(3605, 195)]
const MEJA: Array[Vector2] = [Vector2(3226, 170), Vector2(3290, 170), Vector2(3354, 170)]
const KURSI := Vector2(0, 27)  ## dari meja; pemain duduk di sini, menghadap warkop
const JAJAN := {"warkop": Vector2(3290, 82), "bubur": Vector2(960, 385), "esteh": Vector2(1290, 385), "gorengan": Vector2(1410, 385)}
const HALANGAN: Array[Rect2] = [Rect2(1782, 803, 60, 22), Rect2(1677, 889, 112, 16)]

static func ukuran() -> Vector2:
	var t: Dictionary = DataGame.ambil("tahap")["tahap_1"]
	return Vector2(float(t["panjang_m"]), float(t["lebar_m"])) * METER

## Trotoar dan median 15 cm di atas aspal.
static func tinggi(p: Vector2) -> float:
	return 0.0 if (p.y > 450 and p.y < 730) or (p.y > 925 and p.y < 1205) or (p.x > MEDIAN_HABIS and p.y > 450 and p.y < 1205) else 0.15

## Tinggi jalan layang dalam meter: melengkung halus 20 m, lalu menanjak tetap 8 persen.
static func tinggi_layang(x: float) -> float:
	var d := maxf(x - LAYANG, 0.0) / METER
	return 0.002 * d * d if d < 20.0 else 0.8 + 0.08 * (d - 20.0)

## Di aspal, di luar zebra cross.
static func menyeberang_liar(p: Vector2) -> bool:
	return tinggi(p) == 0.0 and not ZEBRA.has_point(p)

static func bisa_diinjak(p: Vector2, tambahan: Array[Rect2]) -> bool:
	for r in HALANGAN + tambahan:
		if r.has_point(p):
			return false
	for m in PARKIR:
		if absf(p.x - m.x) < 46 and absf(p.y - m.y) < 96:
			return false
	for m in MEJA:
		if absf(p.x - m.x) < 18 and absf(p.y - m.y) < 14:
			return false
	for r in JALUR:
		if r.has_point(p):
			return true
	return false

static func titik(langkah: String) -> Array[Vector2]:
	var u := ukuran()
	var hasil: Array[Vector2] = []
	match langkah:
		"meteran":
			hasil = [AWAL + Vector2(0, u.y), AWAL + u]
		"patok":
			for y: float in [0.0, u.y]:
				for x: float in [0.0, u.x / 2, u.x]:
					hasil.append(AWAL + Vector2(x, y))
		"pagar":
			for y: float in [0.0, u.y]:
				for i in 4:
					hasil.append(AWAL + Vector2(u.x / 8 * (2 * i + 1), y))
			hasil.append(AWAL + Vector2(0, u.y / 2))
		"rambu":
			for r: Dictionary in DataGame.ambil("tahap")["tahap_1"]["rambu"]:
				hasil.append(Vector2(r["x"], r["y"]))
	return hasil

static func kotak_pagar(indeks: int) -> Rect2:
	var u := ukuran()
	var p: Vector2 = titik("pagar")[indeks]
	if indeks == 8:
		return Rect2(p.x - 7, p.y - u.y / 2, 14, u.y)
	return Rect2(p.x - u.x / 8, p.y - 8, u.x / 4, 14)
