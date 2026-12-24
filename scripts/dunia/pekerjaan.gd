class_name Pekerjaan
extends MeshInstance3D
## Aksi tangan pemain di Tahap 1. Garis di tanah berupa mesh; ukurannya digambar di `atas`, di atas kepala Raka.

signal dinilai(langkah: String, indeks: int, skor: float, teks: String)
signal bunyi(nama: String)
signal pilih_rambu(indeks: int)
signal terpukul(indeks: int)

const JANGKAU := 52.0
const ORANYE := Color("ff8a2b")
const HIJAU := Color("7ddc5a")
const MERAH := Color("ff5340")

var keadaan: Keadaan
var alat := ""
var dekat := -1
var sedang := false
## Batas kecepatan jalan Raka saat menarik meteran; 0 = bebas.
var batas_laju := 0.0
var arah_tarik := Vector2.ZERO
var pukulan_ke := 0
var tegangan := 0.0

var atas := Node2D.new()
var _garis := ImmediateMesh.new()
var _aturan: Dictionary = DataGame.ambil("tahap")["tahap_1"]
var _raka := Vector2.ZERO
var _waktu := 0.0
var _skor_pukul := 0.0
var _panjang := 0.0
var _meter_terakhir := 0

func _ready() -> void:
	mesh = _garis
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	var m := Perakit.bahan()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = m
	atas.draw.connect(_gambar_atas)
	var lapis := CanvasLayer.new()
	lapis.layer = 0
	lapis.add_child(atas)
	add_child(lapis)

func _ruas(a: Vector2, b: Vector2, lebar: float, warna: Color, y := 0.17) -> void:
	var g := (b - a).normalized().orthogonal() * lebar / 2
	_garis.surface_set_color(warna)
	for p: Vector2 in [a + g, b + g, b - g, a + g, b - g, a - g]:
		_garis.surface_add_vertex(Vector3(p.x / Lahan.METER, y, p.y / Lahan.METER))

func _putus(a: Vector2, b: Vector2, warna: Color) -> void:
	var n := int(a.distance_to(b) / 28)
	for i in n:
		_ruas(a.lerp(b, float(i) / n), a.lerp(b, (i + 0.55) / n), 4, warna)

func jarum() -> float:
	var laju: Array = _aturan["patok"]["kecepatan_jarum"]
	return sin(_waktu * float(laju[mini(pukulan_ke, laju.size() - 1)]))

func sasaran_meter(i: int) -> float:
	return float(_aturan["panjang_m"] if i == 0 else _aturan["lebar_m"])

func selisih_meter() -> float:
	return _panjang - sasaran_meter(maxi(dekat, 0))

func batal() -> void:
	sedang = false
	batas_laju = 0.0
	tegangan = 0.0
	arah_tarik = Vector2.ZERO

func proses(delta: float, raka: Vector2, tahan: bool, baru: bool) -> void:
	_waktu += delta
	_raka = raka
	var l := keadaan.langkah()
	if alat != l:
		batal()
		dekat = -1
	else:
		if not sedang:
			var baru_dekat := _cari_dekat(l)
			if baru_dekat != dekat:
				dekat = baru_dekat
				pukulan_ke = 0
				_skor_pukul = 0.0
		if dekat >= 0:
			match l:
				"meteran": _meteran(tahan, baru)
				"patok": _patok(baru)
				"pagar": _pagar(delta, tahan, baru)
				"rambu":
					if baru: pilih_rambu.emit(dekat)
	_gambar_tanah()
	atas.queue_redraw()

func _cari_dekat(l: String) -> int:
	var hasil := -1
	var jarak := JANGKAU
	var t := Lahan.titik(l)
	for i in t.size():
		if keadaan.nilai[l][i] != Keadaan.BELUM:
			continue
		# Pagar panjang, jadi jaraknya dihitung ke seluruh ruasnya.
		var p := _raka.clamp(Lahan.kotak_pagar(i).position, Lahan.kotak_pagar(i).end) if l == "pagar" else t[i]
		var d := _raka.distance_to(p)
		if d < jarak:
			jarak = d
			hasil = i
	return hasil

func _meteran(tahan: bool, baru: bool) -> void:
	var awal := Lahan.titik("meteran")[dekat]
	if not sedang:
		if baru:
			sedang = true
			_panjang = 0.0
			_meter_terakhir = 0
			arah_tarik = Vector2.RIGHT if dekat == 0 else Vector2.UP
			batas_laju = float(_aturan["meteran"]["kecepatan_tarik"])
			bunyi.emit("ambil")
		return
	_panjang = maxf((_raka - awal).dot(arah_tarik) / Lahan.METER, 0.0)
	if int(_panjang * 2) != _meter_terakhir:
		_meter_terakhir = int(_panjang * 2)
		bunyi.emit("tik")
	if tahan:
		return
	var i := dekat
	var target := sasaran_meter(i)
	batal()
	if _panjang < target * 0.5:
		dinilai.emit("meteran", i, Keadaan.BELUM, "Kependekan, meterannya kegulung lagi")
		return
	var beda := absf(_panjang - target)
	var skor := 100.0 * (1.0 - clampf((beda - float(_aturan["meteran"]["toleransi_m"])) / float(_aturan["meteran"]["batas_m"]), 0, 1))
	dinilai.emit("meteran", i, skor, "Pas!" if skor >= 99 else "Meleset %d cm" % roundi(beda * 100))

func _patok(baru: bool) -> void:
	if not baru:
		return
	var n := absf(jarum())
	_skor_pukul += 100.0 * (1.0 - clampf((n - float(_aturan["patok"]["zona"])) / 0.86, 0, 1))
	pukulan_ke += 1
	terpukul.emit(dekat)
	if pukulan_ke >= int(_aturan["patok"]["pukulan"]):
		var skor := _skor_pukul / pukulan_ke
		var i := dekat
		pukulan_ke = 0
		_skor_pukul = 0.0
		dinilai.emit("patok", i, skor, "Tegak!" if skor >= 90 else ("Lumayan" if skor >= 65 else "Miring"))

func _pagar(delta: float, tahan: bool, baru: bool) -> void:
	if not sedang:
		if baru:
			sedang = true
			tegangan = 0.0
			batas_laju = 1.0
			bunyi.emit("ambil")
		return
	tegangan += delta / float(_aturan["pagar"]["detik_penuh"])
	if tahan and tegangan < 1.0:
		return
	var beda := absf(minf(tegangan, 1.0) - float(_aturan["pagar"]["sasaran"]))
	var longgar := tegangan < float(_aturan["pagar"]["sasaran"])
	var i := dekat
	var skor := 100.0 * (1.0 - clampf((beda - float(_aturan["pagar"]["zona"])) / 0.4, 0, 1))
	batal()
	dinilai.emit("pagar", i, skor, "Kencang!" if skor >= 95 else ("Kendor" if longgar else "Kekencangan"))

func _gambar_tanah() -> void:
	_garis.clear_surfaces()
	var u := Lahan.ukuran()
	var a := Lahan.AWAL
	_garis.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_ruas(a, a + Vector2(0.1, 0), 0.1, Color.TRANSPARENT)  # supaya mesh tidak pernah kosong
	# Garis kapur muncul setelah sisi itu diukur.
	var kapur := Color(1, 1, 1, 0.8)
	if keadaan.nilai["meteran"][0] != Keadaan.BELUM:
		for y: float in [0.0, u.y]:
			_putus(a + Vector2(0, y), a + Vector2(u.x, y), kapur)
	if keadaan.nilai["meteran"][1] != Keadaan.BELUM:
		for x: float in [0.0, u.x]:
			_putus(a + Vector2(x, 0), a + Vector2(x, u.y), kapur)
	var l := keadaan.langkah()
	if l in Keadaan.LANGKAH and alat == l:
		var t := Lahan.titik(l)
		for i in t.size():
			if keadaan.nilai[l][i] != Keadaan.BELUM or (l == "meteran" and i == 1 and keadaan.nilai[l][0] == Keadaan.BELUM):
				continue
			var besar := 17.0 + 3.0 * sin(_waktu * 4.0 + i)
			var w := HIJAU if i == dekat else ORANYE
			for k in 28:
				var p := t[i] + Vector2.from_angle(TAU * k / 28) * besar
				var q := t[i] + Vector2.from_angle(TAU * (k + 1) / 28) * besar
				_ruas(p, q, 4, w, 0.19)
				_ruas(t[i], t[i] + Vector2.from_angle(TAU * k / 28) * besar, besar * 0.23, Color(w, 0.22), 0.18)
	if sedang and l == "meteran":
		var awal := Lahan.titik("meteran")[dekat]
		_ruas(awal, awal + arah_tarik * maxf(_panjang * Lahan.METER, 1), 6, Color("ffd21f"), 0.2)
		var tegak := arah_tarik.orthogonal()
		for m in int(_panjang * 2) + 1:
			var p := awal + arah_tarik * m * Lahan.METER * 0.5
			_ruas(p - tegak * 3, p + tegak * (3 if m % 2 == 0 else 0), 1.5, Color("1c1c1c"), 0.21)
	_garis.surface_end()

func _gambar_atas() -> void:
	if keadaan == null or dekat < 0 or alat != keadaan.langkah():
		return
	var pusat := get_viewport().get_camera_3d().unproject_position(Vector3(_raka.x, 0, _raka.y) / Lahan.METER + Vector3(0, 2.35, 0))
	var huruf: Font = preload("res://aset/font/Barlow-ExtraBold.ttf")
	match alat:
		"meteran":
			if sedang:
				var beda := absf(selisih_meter())
				var w := HIJAU if beda <= 0.1 else (Color("ffd21f") if beda < 1.0 else Color.WHITE)
				_panel(Rect2(pusat - Vector2(76, 30), Vector2(152, 52)))
				atas.draw_string(huruf, pusat + Vector2(-76, -3), "%.2f m" % _panjang, HORIZONTAL_ALIGNMENT_CENTER, 152, 26, w)
				atas.draw_string(huruf, pusat + Vector2(-76, 15), "target %.2f m" % sasaran_meter(dekat), HORIZONTAL_ALIGNMENT_CENTER, 152, 13, Color(1, 1, 1, 0.8))
		"patok":
			_panel(Rect2(pusat - Vector2(92, 26), Vector2(184, 48)))
			var lebar := 160.0
			var kiri := pusat + Vector2(-80, -8)
			atas.draw_rect(Rect2(kiri, Vector2(lebar, 12)), MERAH)
			atas.draw_rect(Rect2(kiri + Vector2(lebar * 0.25, 0), Vector2(lebar * 0.5, 12)), Color("ffc93c"))
			var z := float(_aturan["patok"]["zona"])
			atas.draw_rect(Rect2(pusat + Vector2(-80 * z, -8), Vector2(160 * z, 12)), HIJAU)
			var x := pusat.x + jarum() * 80
			atas.draw_rect(Rect2(x - 3, pusat.y - 15, 6, 26), Color.WHITE)
			for i in 3:
				atas.draw_circle(pusat + Vector2(-14 + i * 14, 15), 4, ORANYE if i < pukulan_ke else Color(1, 1, 1, 0.35), true, -1, true)
		"pagar":
			if sedang:
				_panel(Rect2(pusat - Vector2(92, 18), Vector2(184, 34)))
				var kiri := pusat + Vector2(-80, -8)
				atas.draw_rect(Rect2(kiri, Vector2(160, 14)), Color(1, 1, 1, 0.22))
				atas.draw_rect(Rect2(kiri, Vector2(160 * minf(tegangan, 1), 14)), ORANYE)
				var s := float(_aturan["pagar"]["sasaran"])
				var z := float(_aturan["pagar"]["zona"])
				atas.draw_rect(Rect2(kiri + Vector2(160 * (s - z), -4), Vector2(320 * z, 22)), Color(HIJAU, 0.75))

func _panel(r: Rect2) -> void:
	atas.draw_rect(r, Color(0.09, 0.085, 0.08, 0.88))
	atas.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 3), Vector2(r.size.x, 3)), ORANYE)
