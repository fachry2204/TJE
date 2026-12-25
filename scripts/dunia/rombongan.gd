class_name Rombongan
extends Node3D
## Bu Ratna dan dua pengawalnya: berjalan di trotoar dan zebra cross ke halte, menunggu manager, lalu pulang lewat jalan yang sama.

const LAJU := 62.0  ## piksel per detik
const JAUH := 1500.0  ## muncul sejauh ini dari halte, di luar pandangan

var p: Vector2
var menunggu := false  ## sudah sampai, belum bicara
var _orang: Array[Orang] = [Orang.new("ratna"), Orang.new("pengawal1"), Orang.new("pengawal2")]
var _di: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _arah := Vector2.RIGHT
var _rute: Array[Vector2] = []
var _ke := 0
var _pulang := false

func _init() -> void:
	for o in _orang:
		add_child(o)
	visible = false

## Dari ujung trotoar `x` sampai tempat berdiri di halte `id`.
static func jalan(id: String, x: float) -> Array[Vector2]:
	match id:
		"utara": return [Vector2(x, 350), Vector2(1610, 350)]
		"selatan": return [Vector2(x, 1281), Vector2(Lalin.henti_bawah(-2) + 160, 1281)]
	return [Vector2(x, 350), Vector2(2065, 350), Vector2(2065, 775), Vector2(1968, 827) if id == "utama1" else Vector2(2162, 827)]

func datang(id: String, pemain: Vector2) -> void:
	var tuju := jalan(id, 0)[1].x
	_mulai(jalan(id, tuju + (JAUH if pemain.x < tuju else -JAUH)))

func tunggu_di(id: String) -> void:
	_mulai(jalan(id, 3000))
	_ke = _rute.size()
	p = _rute[-1]
	_di = [p, p + Vector2(34, -20), p + Vector2(34, 20)]
	menunggu = true

func _mulai(rute: Array[Vector2]) -> void:
	_rute = rute
	_ke = 1
	p = rute[0]
	_arah = (rute[1] - p).normalized()
	_di = [p, _tempat(1), _tempat(2)]
	_pulang = false
	menunggu = false
	visible = true

func pulang() -> void:
	_rute.reverse()
	_ke = 1
	_pulang = true

func hilang() -> void:
	visible = false
	menunggu = false

## Pengawal di belakang kiri dan kanan.
func _tempat(i: int) -> Vector2:
	return p - _arah * 34 + _arah.orthogonal() * (20 if i == 1 else -20)

static func _aspal(t: Vector2) -> bool:
	return Lahan.ZEBRA.has_point(t) and (t.y < 730 or t.y > 925) and t.y > 435 and t.y < 1215

## Yang harus ditunggu kendaraan, termasuk selangkah sebelum turun dari trotoar.
func menyeberang() -> Array[Vector2]:
	var h: Array[Vector2] = []
	if visible:
		h.assign(_di.filter(_aspal))
		if _ke < _rute.size() and _aspal(p.move_toward(_rute[_ke], 30)):
			h.append(p.move_toward(_rute[_ke], 30))
	return h

func maju(delta: float, pemain: Vector2, lalin: Lalin) -> void:
	if not visible:
		return
	if _ke < _rute.size():
		var kini := p.move_toward(_rute[_ke], LAJU * delta)
		if _aspal(p) or not _aspal(kini) or lalin.zebra_kosong(kini.y < Lahan.TENGAH_JALAN):
			_arah = _arah.lerp((_rute[_ke] - p).normalized(), minf(delta * 5, 1)).normalized()
			p = kini
		if p == _rute[_ke]:
			_ke += 1
			if _ke == _rute.size():
				visible = not _pulang
				menunggu = not _pulang
	for i in 3:
		var dulu := _di[i]
		_di[i] = p if i == 0 else dulu.move_toward(_tempat(i), LAJU * 1.35 * delta) if _ke < _rute.size() else dulu
		var o := _orang[i]
		o.position = Kota.di(_di[i].x, _di[i].y, Lahan.tinggi(_di[i]))
		var gerak := _di[i] - dulu
		o.langkah(gerak.length() / Lahan.METER, delta)
		var hadap := gerak if gerak.length() > 0.05 else pemain - _di[i] if _ke >= _rute.size() and pemain.distance_to(p) < 250 else Vector2.ZERO
		if hadap != Vector2.ZERO:
			o.rotation.y = lerp_angle(o.rotation.y, atan2(hadap.x, hadap.y), minf(delta * 7, 1))
