class_name Preman
extends Node3D
## Tampilan preman: menyeberang dari toko ke median zebra cross, menghadang penumpang, lalu pergi. Aturannya di Keadaan (`preman` dan `kacau`).

const TEMPAT := Vector2(52.2, 20.4)  ## x, z tempat dia berdiri, tepat di jalan masuk halte
const JALUR: Array[Vector2] = [Vector2(52.2, 9.9), TEMPAT]
const MUNCUL := Vector2(57.5, 9.0)

var gambar := Orang.new("preman", "ngobrol")
var _data: Dictionary = DataGame.ambil("preman")
var _jalur: Array[Vector2] = []
var _hadir := false
var _bicara := 0.0
var _ucapan: Label3D
var _suara := SuaraKota._pemutar(26.0)  # paling keras di antara suara orang
var _rekaman := ""  ## rekaman terakhir sejak dia datang
var _ulang := 0.0

func _init() -> void:
	add_child(gambar)
	gambar.add_child(_suara)
	_suara.position.y = 1.6
	_suara.volume_db = 5
	_suara.max_db = 6
	var kayu := Perakit.new()
	kayu.silinder(Vector3(-0.04, 0.09, -0.1), Vector3(0.28, -0.16, 0.6), 0.02, 0.036, Color("8a5a2e"), 10)
	kayu.silinder(Vector3(-0.04, 0.09, -0.1), Vector3(0.05, 0.02, 0.1), 0.027, 0.027, Color("2a2320"), 10)
	gambar.alat.add_child(kayu.jadi())
	gambar.visible = false

## Titik dalam piksel peta, untuk interaksi dan panah.
static func titik() -> Vector2:
	return Lahan.ke_halte(TEMPAT * Lahan.METER)

func sudah_sampai() -> bool:
	return _hadir and _jalur.is_empty()

func maju(delta: float, k: Keadaan, pemain: Vector3) -> void:
	var ada := not k.preman.is_empty()
	if ada and not _hadir:
		_jalur = JALUR.duplicate()
		gambar.position = Antrean.titik(MUNCUL)
		gambar.visible = true
		_rekaman = ""
	elif _hadir and not ada:
		_jalur = [JALUR[0], MUNCUL]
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
