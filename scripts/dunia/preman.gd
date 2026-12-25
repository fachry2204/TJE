class_name Preman
extends Node3D
## Tampilan preman: jalan dari ramp ke halte, menggertak, lalu pergi. Aturannya di Keadaan (`preman` dan `kacau`).

const TEMPAT := Vector2(26.6, 21.1)  ## x, z tempat dia berdiri

var gambar := Orang.new("preman", "ngobrol")
var _data: Dictionary = DataGame.ambil("preman")
var _jalur: Array[Vector2] = []
var _hadir := false
var _bicara := 0.0
var _ucapan: Label3D
var _suara := SuaraKota._pemutar(14.0)
var _rekaman := ""  ## rekaman terakhir sejak dia datang
var _ulang := 0.0

func _init() -> void:
	add_child(gambar)
	gambar.add_child(_suara)
	_suara.position.y = 1.6
	gambar.visible = false

## Titik dalam piksel peta, untuk interaksi dan panah.
static func titik() -> Vector2:
	return TEMPAT * Lahan.METER

func sudah_sampai() -> bool:
	return _hadir and _jalur.is_empty()

func maju(delta: float, k: Keadaan, pemain: Vector3) -> void:
	var ada := not k.preman.is_empty()
	if ada and not _hadir:
		_jalur = Antrean.jalan_masuk(1)
		_jalur.append(TEMPAT)
		gambar.position = Antrean.titik(Antrean.MASUK)
		gambar.visible = true
		_rekaman = ""
	elif _hadir and not ada:
		_jalur = Antrean.jalan_masuk(1)
		_jalur.reverse()
		_jalur.append(Antrean.MASUK)
	_hadir = ada
	if not gambar.visible:
		return
	var dulu := Vector2(gambar.position.x, gambar.position.z)
	var kini := dulu
	if not _jalur.is_empty():
		kini = dulu.move_toward(_jalur[0], 1.4 * delta)
		if kini == _jalur[0]:
			_jalur.pop_front()
			if _jalur.is_empty() and not ada:
				gambar.visible = false
	var geser := kini - dulu
	var p := Antrean.titik(kini)
	gambar.position = Vector3(p.x, lerpf(gambar.position.y, p.y, minf(delta * 12, 1)), p.z)
	gambar.langkah(geser.length(), delta)
	var hadap := geser if geser.length() > 0.0001 else Vector2(pemain.x, pemain.z) - kini
	gambar.rotation.y = lerp_angle(gambar.rotation.y, atan2(hadap.x, hadap.y), minf(delta * 6, 1))
	_bicara -= delta
	_ulang -= delta
	if not sudah_sampai():
		return
	var rekaman := "preman_ditolak" if k.preman["ditolak"] else "preman_datang"
	if rekaman != _rekaman or (k.preman["ditolak"] and _ulang <= 0):
		_rekaman = rekaman
		_ulang = randf_range(20, 35)
		_suara.stream = SuaraKota.ambil(rekaman)
		_suara.play()
		_bicara = _suara.stream.get_length()  # tulisannya menunggu suaranya selesai
	elif _bicara <= 0:
		ucap("nongkrong_teks" if k.preman["ditolak"] else "minta_teks")

func ucap(jenis: String) -> void:
	_bicara = randf_range(5, 9)
	_suara.stop()
	if is_instance_valid(_ucapan):
		_ucapan.queue_free()
	_ucapan = Perakit.ucapan((_data[jenis] as Array).pick_random(), Color("ff7a5c"))
	_ucapan.position.y = 2.1
	gambar.add_child(_ucapan)
	_ucapan.create_tween().tween_callback(_ucapan.queue_free).set_delay(3.8)
