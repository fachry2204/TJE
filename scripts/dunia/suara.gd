class_name Suara
extends Node
## Efek suara dibuat saat game mulai. Musik latar berasal dari alat/musik.py.

const LAJU := 22050
var _bunyi: Dictionary = {}
var _bicara := AudioStreamPlayer.new()
var _pemutar: Array[AudioStreamPlayer] = []

func _ready() -> void:
	# nama: [frekuensi awal, frekuensi akhir, detik, porsi desis]
	var resep := {"langkah": [120, 70, 0.06, 0.8], "pukul": [320, 90, 0.16, 0.35], "seng": [540, 260, 0.35, 0.45], "ambil": [420, 640, 0.09, 0.0], "tik": [1500, 1400, 0.02, 0.3], "bagus": [660, 990, 0.28, 0.0], "jelek": [230, 130, 0.3, 0.1], "uang": [990, 1480, 0.4, 0.0]}
	for nama: String in resep:
		_bunyi[nama] = _buat(resep[nama])
	var musik := AudioStreamPlayer.new()
	var lagu: AudioStreamOggVorbis = preload("res://aset/suara/latar.ogg")
	lagu.loop = true
	musik.stream = lagu
	musik.volume_db = -19
	musik.autoplay = true
	add_child(musik)
	_bicara.volume_db = -11
	add_child(_bicara)
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pemutar.append(p)

func _buat(r: Array) -> AudioStreamWAV:
	var jumlah := int(LAJU * float(r[2]))
	var data := PackedByteArray()
	data.resize(jumlah * 2)
	var fase := 0.0
	for i in jumlah:
		var t := float(i) / jumlah
		fase += TAU * lerpf(r[0], r[1], t) / LAJU
		var s := (sin(fase) + 0.3 * sin(fase * 2.76)) * (1.0 - float(r[3])) + randf_range(-1, 1) * float(r[3])
		data.encode_s16(i * 2, int(clampf(s * pow(1.0 - t, 2.2) * minf(i / 40.0, 1.0) * 0.5, -1, 1) * 32000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = LAJU
	w.data = data
	return w

## Bunyi orang bicara tanpa kata, satu nada untuk tiap tokoh.
func bicara(siapa: String, kelamin_pemain: int) -> void:
	var pria := siapa == "dirman" or (siapa == "raka" and kelamin_pemain == 0)
	_bicara.stream = SuaraKota.ambil("bicara_%s%d" % ["pria" if pria else "wanita", randi_range(1, 3)])
	_bicara.pitch_scale = {"dirman": 0.86, "leha": 0.93, "ratna": 1.06}.get(siapa, 1.05) * randf_range(0.97, 1.03)
	_bicara.play()

func main(nama: String, volume_db: float = -6.0) -> void:
	for p in _pemutar:
		if not p.playing:
			p.stream = _bunyi[nama]
			p.volume_db = volume_db
			p.pitch_scale = randf_range(0.94, 1.06)
			p.play()
			return
