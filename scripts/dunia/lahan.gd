class_name Lahan
## Ukuran dunia dan aturan tempat berpijak. 1 meter = 40 piksel.

const METER := 40.0
const LEBAR_DUNIA := 4000.0
const AWAL := Vector2(2280, 645)
const DIRMAN := Vector2(1812, 690)
const LEHA := Vector2(1865, 392)
const RATNA := Vector2(2085, 700)
const BAHAN := Vector2(1732, 768)
const ZEBRA := Rect2(2010, 440, 110, 530)

const JALUR: Array[Rect2] = [
	Rect2(20, 380, 3960, 52), Rect2(2500, 352, 920, 80), Rect2(1522, 215, 96, 175), Rect2(2010, 420, 110, 200),
	Rect2(1650, 614, 1910, 178), Rect2(2010, 788, 110, 200), Rect2(20, 975, 3960, 52), Rect2(2210, 1020, 180, 120)]
const HALANGAN: Array[Rect2] = [Rect2(1632, 364, 208, 32), Rect2(1782, 678, 60, 22), Rect2(1677, 764, 112, 16)]

static func ukuran() -> Vector2:
	var t: Dictionary = DataGame.ambil("tahap")["tahap_1"]
	return Vector2(float(t["panjang_m"]), float(t["lebar_m"])) * METER

static func bisa_diinjak(p: Vector2, tambahan: Array[Rect2]) -> bool:
	for r in HALANGAN + tambahan:
		if r.has_point(p):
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
