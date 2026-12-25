class_name Pejalan
extends Node3D
## Orang lalu-lalang di dua trotoar: anak sekolah, mahasiswa, pekerja kantor, warga, dan penggemar berkaus band.

const KELOMPOK := [["kantor3", "kantor4"], ["sma1", "sma2"], ["ojol2"], ["kantor5", "kantor6"], ["sd1", "sd2"], ["fans3", "fans5"], ["mahasiswa1", "mahasiswa2"], ["kantor2", "kantor1"], ["bocah1", "kantor2", "bocah2"], ["fans1", "fans4"], ["smp1", "smp2"], ["fans2"], ["kantor5"], ["warga3", "warga5"]]
## [tepi trotoar, tepi trotoar, jalur ke timur, jalur ke barat] dalam piksel.
const TROTOAR := [[309.0, 392.0, 322.0, 350.0], [1258.0, 1322.0, 1268.0, 1294.0]]
const UJUNG := 150.0  ## jarak di luar batas main tempat orang muncul lagi
const HINDAR := 26.0

class Orangnya:
	var gambar: Orang
	var model := ""
	var diajak := false  ## sudah diajak ngobrol; berlaku lagi setelah ia muncul sebagai orang baru
	var p: Vector2
	var jalur: float
	var sisi: int
	var arah: float
	var laju: float
	var gaya := randi() % 5  ## saat hujan: 0 kehujanan dan bergegas, 1-3 payung, 4 jas hujan

var orang: Array[Orangnya] = []

func siapkan(sekitar: float) -> void:
	var n := 8 if Kota.ringan() else KELOMPOK.size()
	for i in n:
		var sisi := i % 2
		var arah := 1.0 if i % 4 < 2 else -1.0
		var laju := randf_range(44, 60)
		# Tersebar rata sepanjang jalan, kelompok pertama di dekat pemain.
		var x := fposmod(sekitar + (i / 2 + 0.25) * Lahan.LEBAR_DUNIA / (n / 2) * (1 if sisi == 0 else -1), Lahan.LEBAR_DUNIA)
		for j in KELOMPOK[i].size():
			var o := Orangnya.new()
			o.sisi = sisi
			o.arah = arah
			o.laju = laju
			o.jalur = TROTOAR[sisi][2 if arah > 0 else 3] + j * 8
			o.p = Vector2(x - j * 38 * arah, o.jalur)
			o.model = KELOMPOK[i][j]
			o.gambar = Orang.new(o.model)
			o.gambar.rotation.y = PI / 2 * arah
			add_child(o.gambar)
			orang.append(o)

func maju(delta: float, raka: Vector2, kamera: Vector3, hujan := 0.0) -> void:
	for o in orang:
		var dulu := o.p
		o.p.x += o.arah * o.laju * (2.4 if hujan > 0.25 and o.gaya == 0 else 1.0) * delta
		if o.p.x * o.arah > (Lahan.LEBAR_DUNIA + UJUNG if o.arah > 0 else UJUNG):
			o.p.x = -UJUNG if o.arah > 0 else Lahan.LEBAR_DUNIA + UJUNG
			dulu = o.p
			o.diajak = false
		var tepi: Array = TROTOAR[o.sisi]
		var tuju := o.jalur
		var depan := (raka.x - o.p.x) * o.arah
		if depan > -20 and depan < 90 and absf(raka.y - o.jalur) < HINDAR:  # minggir di sisi yang lebih lega
			tuju = clampf(raka.y + (HINDAR if raka.y - tepi[0] < tepi[1] - raka.y else -HINDAR), tepi[0], tepi[1])
		o.p.y = move_toward(o.p.y, tuju, 32 * delta)
		o.gambar.position = Kota.di(o.p.x, o.p.y, 0.15)
		var gerak := o.p - dulu
		if gerak != Vector2.ZERO:
			o.gambar.rotation.y = lerp_angle(o.gambar.rotation.y, atan2(gerak.x, gerak.y), minf(delta * 8, 1))
		o.gambar.hujan(0 if hujan <= 0.25 else 2 if o.gaya == 4 else mini(o.gaya, 1))
		if o.gambar.position.distance_to(kamera) < 34.0:  # lebih jauh dari ini orangnya tidak digambar
			o.gambar.langkah(gerak.length() / Lahan.METER, delta)

func terdekat(dari: Vector3, hadap: float) -> Orangnya:
	var hasil: Orangnya = null
	var jarak := INF
	for o in orang:
		var d := Antrean.jarak_hadap(dari, hadap, o.gambar.position)
		if o.gambar.position.distance_to(dari) < 1.8 and d < jarak:
			jarak = d
			hasil = o
	return hasil

## Obrolan singkat sesuai siapa orangnya.
static func obrolan(model: String) -> Array:
	var d := DataGame.ambil("pejalan")
	var jenis := model.rstrip("0123456789")
	return (d["sekolah"] if jenis in ["sd", "smp", "sma"] else d.get(jenis, d["warga"])).pick_random()
