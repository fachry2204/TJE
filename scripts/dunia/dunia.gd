extends Node2D
## Adegan utama: gerak Raka, tokoh, cahaya, dan alur Tahap 1.

const LAJU := 210.0
const GAMBAR := "res://aset/gambar/%s.png"
## [jam, warna siang-malam, terang lampu]
const LANGIT := [[5.0, Color(0.44, 0.47, 0.70), 1.0], [5.7, Color(0.82, 0.68, 0.68), 0.6], [6.4, Color(1.0, 0.86, 0.69), 0.0], [8.5, Color(1.0, 0.97, 0.90), 0.0], [12.0, Color(1, 1, 1), 0.0], [15.5, Color(1.0, 0.95, 0.85), 0.0], [17.3, Color(1.0, 0.74, 0.52), 0.1], [18.4, Color(0.60, 0.48, 0.63), 0.8], [19.5, Color(0.37, 0.39, 0.60), 1.0], [22.0, Color(0.29, 0.32, 0.54), 1.0]]

var keadaan: Keadaan
var halangan: Array[Rect2] = []
var _fase := 0.0
var _arah := "depan"
var _ayun := 0.0
var _guncang := 0.0
var _tahan_lama := false
var _toast_jeda := 0.0
var _terpasang: Node2D
var _patok_kerja: Sprite2D
var _pagar_kerja: Sprite2D

@onready var lalin: Lalin = $Lalin
@onready var kamera: Camera2D = $Kamera
@onready var benda: Node2D = $Benda
@onready var kerja: Pekerjaan = $Pekerjaan
@onready var gelap: ColorRect = $Gelap
@onready var cahaya: Sprite2D = $Cahaya
@onready var hud: Hud = $Hud
@onready var suara: Suara = $Suara
var raka := Sprite2D.new()
var alat_tangan := Sprite2D.new()
var ratna: Sprite2D

func _ready() -> void:
	var lama := Simpanan.muat()
	keadaan = Keadaan.new() if Simpanan.mulai_baru or lama == null else lama
	Simpanan.mulai_baru = false
	kerja.keadaan = keadaan
	benda.add_child(Latar.halte())
	_pasang("lorong", Vector2(1822, 632), 114).scale = Vector2.ONE / 1.5
	lalin.siapkan(benda)
	_pasang("warung", Vector2(1735, 390), 172)
	_pasang("leha", Lahan.LEHA, 120)
	_pasang("tenda", Vector2(1810, 684), 128)
	_pasang("dirman", Lahan.DIRMAN + Vector2(0, 8), 120)
	_pasang("bahan", Lahan.BAHAN + Vector2(0, 10), 74)
	ratna = _pasang("ratna", Lahan.RATNA, 120)
	raka.texture = load(GAMBAR % "raka")
	raka.hframes = 7
	raka.vframes = 3
	raka.scale = Vector2(0.5, 0.5)
	raka.offset = Vector2(0, -56 * 2)
	# Simpanan dari peta lama bisa menunjuk tempat yang sekarang bukan jalan.
	raka.position = keadaan.posisi if Lahan.bisa_diinjak(keadaan.posisi, []) else Lahan.ZEBRA.get_center()
	benda.add_child(raka)
	alat_tangan.offset = Vector2(0, -50)
	raka.add_child(alat_tangan)
	_patok_kerja = _pasang("patok", Vector2.ZERO, 62)
	_pagar_kerja = _pasang("seng", Vector2.ZERO, 66)
	_terpasang = Node2D.new()
	_terpasang.y_sort_enabled = true
	benda.add_child(_terpasang)
	kamera.position = _pusat_kamera()
	kamera.reset_smoothing()
	kerja.dinilai.connect(_dinilai)
	kerja.bunyi.connect(func(n: String) -> void: suara.main(n, -12))
	kerja.pilih_rambu.connect(_pilih_rambu)
	kerja.terpukul.connect(_terpukul)
	hud.keluar.connect(_ke_menu)
	_bangun_ulang()
	_segarkan()
	_warnai()
	if not keadaan.sudah_mulai:
		hud.toast("Jam %s. Pak Dirman nunggu di median, dekat zebra cross." % keadaan.jam_teks())

func _pasang(nama: String, posisi: Vector2, kaki: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(GAMBAR % nama)
	s.scale = Vector2(0.5, 0.5)
	s.centered = false
	s.offset = Vector2(-s.texture.get_width() / 2.0, -kaki * 2)
	s.position = posisi
	benda.add_child(s)
	return s

func _notification(apa: int) -> void:
	if apa == NOTIFICATION_WM_CLOSE_REQUEST or apa == NOTIFICATION_APPLICATION_PAUSED:
		_simpan()
	elif apa == NOTIFICATION_WM_GO_BACK_REQUEST and hud:
		hud.jeda()

func _simpan() -> void:
	if keadaan == null:
		return
	keadaan.posisi = raka.position
	if not Simpanan.simpan(keadaan):
		hud.toast("Gagal menyimpan. Cek ruang penyimpanan.")

func _ke_menu() -> void:
	_simpan()
	get_tree().change_scene_to_file("res://scenes/ui/menu.tscn")

# ---------- Putaran utama ----------

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_toast_jeda -= delta
	_ayun = move_toward(_ayun, 0.0, delta * 5.0)
	_guncang = move_toward(_guncang, 0.0, delta * 26.0)
	kamera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _guncang
	var tahan := hud.alat_ditahan() and not hud.sibuk()
	if hud.sibuk():
		_animasi(Vector2.ZERO, delta)
		kerja.batal()
		_tahan_lama = hud.alat_ditahan()
		_pratinjau()
		return
	if keadaan.maju_waktu(delta):
		_tutup_buku()
		return
	_warnai()
	lalin.maju(delta, raka.position)
	_jalan(hud.arah_jalan(), delta)
	kerja.proses(delta, raka.position, tahan, tahan and not _tahan_lama)
	_tahan_lama = tahan
	_pratinjau()
	var dekat := _yang_dekat()
	hud.perbarui(keadaan, _petunjuk(dekat), _arah_target(), kamera)
	hud.atur_tombol(dekat != "", kerja.dekat >= 0)
	if dekat != "" and hud.interaksi_ditekan():
		_interaksi(dekat)

func _jalan(arah: Vector2, delta: float) -> void:
	var laju := LAJU
	if kerja.batas_laju > 0:
		laju = kerja.batas_laju if kerja.arah_tarik != Vector2.ZERO else 0.0
		if kerja.arah_tarik != Vector2.ZERO:
			arah = kerja.arah_tarik * arah.dot(kerja.arah_tarik)
	var gerak := arah * laju * delta
	var awal := raka.position
	var terjepit := not Lahan.bisa_diinjak(awal, halangan)
	for sumbu: Vector2 in [Vector2(gerak.x, 0), Vector2(0, gerak.y)]:
		var tuju := raka.position + sumbu
		if Lahan.bisa_diinjak(tuju, halangan) or (terjepit and Lahan.bisa_diinjak(tuju, [])):
			raka.position = tuju
	if gerak.length() > 0.5 and raka.position == awal and _toast_jeda < 0 and kerja.arah_tarik == Vector2.ZERO:
		if _di_tepi_jalan(awal, arah):
			hud.toast("Jangan motong jalan. Lewat zebra cross.")
			_toast_jeda = 5.0
	kamera.position = _pusat_kamera()
	_animasi(raka.position - awal, delta)

## Di utara dan median kamera naik ke arah ruko; di selatan turun ke arah apartemen.
func _pusat_kamera() -> Vector2:
	return raka.position + Vector2(0, lerpf(-125, 210, smoothstep(860, 1000, raka.position.y)))

func _di_tepi_jalan(p: Vector2, arah: Vector2) -> bool:
	var q := p + arah.normalized() * 30
	return (q.y > 432 and q.y < 614) or (q.y > 792 and q.y < 975)

func _animasi(gerak: Vector2, delta: float) -> void:
	if gerak.length() > 0.2:
		if absf(gerak.x) >= absf(gerak.y):
			_arah = "samping"
			raka.flip_h = gerak.x < 0
		else:
			_arah = "depan" if gerak.y > 0 else "belakang"
		var lama := int(_fase * 2)
		_fase += gerak.length() / 62.0
		if int(_fase * 2) != lama:
			suara.main("langkah", -24)
	else:
		_fase = 0.0
	var kolom := 0 if _fase == 0.0 else 1 + int(fposmod(_fase, 1.0) * 6)
	raka.frame = ["depan", "samping", "belakang"].find(_arah) * 7 + kolom
	raka.flip_h = raka.flip_h and _arah == "samping"
	# Alat di tangan, digambar pada skala Raka (2x).
	var gambar: Variant = {"meteran": "meteran", "patok": "palu", "pagar": "palu", "rambu": "palu"}.get(kerja.alat)
	alat_tangan.visible = gambar != null and _arah != "belakang"
	if gambar != null:
		alat_tangan.texture = load(GAMBAR % gambar)
		var sisi := -1.0 if raka.flip_h else 1.0
		alat_tangan.offset = Vector2.ZERO if gambar == "meteran" else Vector2(0, -44)
		alat_tangan.position = Vector2(34 * sisi, -62)
		alat_tangan.rotation = (0.35 + sin(_ayun * PI) * 1.5) * sisi
		alat_tangan.flip_h = sisi < 0

func _warnai() -> void:
	var jam := keadaan.menit / 60.0
	for i in LANGIT.size() - 1:
		if jam <= float(LANGIT[i + 1][0]):
			var t := clampf(inverse_lerp(float(LANGIT[i][0]), float(LANGIT[i + 1][0]), jam), 0, 1)
			gelap.color = (LANGIT[i][1] as Color).lerp(LANGIT[i + 1][1], t)
			cahaya.modulate.a = lerpf(LANGIT[i][2], LANGIT[i + 1][2], t)
			return

# ---------- Tokoh dan alur ----------

func _yang_dekat() -> String:
	if kerja.sedang:
		return ""
	var l := keadaan.langkah()
	var calon := {"dirman": Lahan.DIRMAN, "leha": Lahan.LEHA}
	if ratna.visible:
		calon["ratna"] = Lahan.RATNA
	if l in Keadaan.LANGKAH and kerja.alat != l:
		calon["bahan"] = Lahan.BAHAN
	var hasil := ""
	var jarak := 74.0
	for nama: String in calon:
		var d := raka.position.distance_to(calon[nama])
		if d < jarak:
			jarak = d
			hasil = nama
	return hasil

func _info(l: String) -> Dictionary:
	for d: Dictionary in DataGame.ambil("tahap")["tahap_1"]["langkah"]:
		if d["id"] == l:
			return d
	return {}

func _petunjuk(dekat: String) -> String:
	match dekat:
		"dirman": return "Ngobrol sama Pak Dirman"
		"leha": return "Ngobrol sama Mpok Leha"
		"ratna": return "Temui Bu Ratna"
		"bahan": return "Ambil " + str(_info(keadaan.langkah())["alat"]).to_lower()
	return ""

func _petunjuk_alat() -> String:
	match kerja.alat:
		"meteran": return "Tahan, jalan, lepas pas angkanya cocok"
		"patok": return "Pukul pas jarum di hijau"
		"pagar": return "Tahan, lepas di garis hijau"
		"rambu": return "Pasang rambu di titik ini"
	return ""

func _arah_target() -> Vector2:
	var l := keadaan.langkah()
	if l == "temui":
		return Lahan.DIRMAN + Vector2(0, -95)
	if l == "lapor":
		return Lahan.RATNA + Vector2(0, -105)
	if l == "selesai":
		return Vector2.INF
	if kerja.alat != l:
		return Lahan.BAHAN + Vector2(0, -75)
	if kerja.sedang or kerja.dekat >= 0:
		return Vector2.INF
	var hasil := Vector2.INF
	var t := Lahan.titik(l)
	for i in t.size():
		if keadaan.nilai[l][i] == Keadaan.BELUM and raka.position.distance_to(t[i]) < raka.position.distance_to(hasil):
			hasil = t[i]
			if l == "meteran":
				break
	return hasil + Vector2(0, -34)

func _segarkan() -> void:
	var l := keadaan.langkah()
	ratna.visible = l == "lapor" or l == "selesai"
	var target := "Temui Pak Dirman di median"
	if l == "lapor":
		target = "Lapor ke Bu Ratna di zebra cross"
	elif l == "selesai":
		target = "Tahap 1 beres. Kamu bebas keliling"
	elif l != "temui":
		var d := _info(l)
		if kerja.alat != l:
			target = "Ambil %s di tumpukan bahan" % str(d["alat"]).to_lower()
		else:
			target = "%s (%d/%d)" % [d["target"], d["jumlah"] - keadaan.nilai[l].count(Keadaan.BELUM), d["jumlah"]]
	hud.atur_target(target, _petunjuk_alat())

func _dialog(id: String, tambahan: Dictionary = {}) -> void:
	await hud.dialog(DataGame.ambil("dialog/bab1")[id], tambahan)

func _interaksi(siapa: String) -> void:
	var l := keadaan.langkah()
	suara.main("ambil", -12)
	match siapa:
		"bahan":
			kerja.alat = l
			hud.toast(str(_info(l)["alat"]) + " di tangan. Cari titik oranye.")
		"leha":
			await _dialog("leha_selesai" if l == "selesai" else ("leha_lagi" if keadaan.pernah_ngopi else "leha_awal"))
			keadaan.pernah_ngopi = true
		"dirman":
			if l == "temui":
				await _dialog("dirman_awal")
				keadaan.mulai_proyek()
				suara.main("uang")
				hud.toast("Uang muka +%s, bahan -%s" % [DataGame.rupiah(keadaan.uang_muka()), DataGame.rupiah(keadaan.biaya_bahan())])
			else:
				await _dialog("dirman_" + l)
		"ratna":
			if l == "lapor":
				await _inspeksi()
			else:
				await _dialog("ratna_selesai")
	_segarkan()
	_simpan()

func _inspeksi() -> void:
	await _dialog("ratna_periksa")
	var h := keadaan.inspeksi()
	_simpan()
	var gagal: bool = h["hasil"] == "gagal"
	suara.main("jelek" if gagal else "uang")
	var baris := []
	for l in Keadaan.LANGKAH:
		baris.append([str(_info(l)["nama"]), "Bongkar" if l == h["ulang"] else str(roundi(keadaan.rata(l)))])
	baris.append(["Kualitas tahap", str(h["kualitas"])])
	if not gagal:
		baris.append(["Sisa dana cair", "+" + DataGame.rupiah(keadaan.pelunasan())])
		if h["hasil"] == "bagus":
			baris.append(["Reputasi", "+%d" % int(DataGame.ambil("ekonomi")["bonus_reputasi"])])
	kerja.alat = ""
	_bangun_ulang()
	await hud.laporan("Belum lulus" if gagal else ("Lulus, rapi" if h["hasil"] == "bagus" else "Lulus"), baris, "Oke")
	await _dialog("ratna_" + str(h["hasil"]), {"ulang": str(_info(h["ulang"])["nama"]).to_lower() if gagal else ""})
	await _dialog("dirman_gagal" if gagal else "dirman_selesai")

func _tutup_buku() -> void:
	kerja.batal()
	keadaan.ganti_hari()
	_simpan()
	await hud.laporan("Tutup buku hari %d" % (keadaan.hari - 1), [["Kas", DataGame.rupiah(keadaan.kas)], ["Reputasi", str(keadaan.reputasi)], ["Tahap 1", "Lulus" if keadaan.lulus else "Belum selesai"]], "Tidur, lanjut besok")
	_warnai()

# ---------- Hasil kerja ----------

func _dinilai(l: String, indeks: int, skor: float, teks: String) -> void:
	var titik := Lahan.titik(l)[indeks]
	if skor == Keadaan.BELUM:
		suara.main("jelek", -10)
		hud.toast(teks)
		return
	var usai := keadaan.catat(l, indeks, skor)
	var w := Pekerjaan.HIJAU if skor >= 80 else (Color("ffc93c") if skor >= 60 else Pekerjaan.MERAH)
	_apung("%s  %d" % [teks, roundi(skor)], raka.position + Vector2(0, -130), w)
	suara.main("seng" if l == "pagar" else ("bagus" if skor >= 80 else "jelek"), -8)
	if l != "meteran":
		_debu(titik)
	_guncang = 4.0 if l == "pagar" else 2.0
	_bangun_ulang()
	if usai:
		kerja.alat = ""
	_segarkan()
	_simpan()
	if usai:
		await get_tree().create_timer(0.9).timeout
		# Pemain bisa saja sudah membuka jendela lain selama jeda ini.
		while hud.sibuk():
			await get_tree().process_frame
		await _dialog("usai_%s_%s" % [l, "bagus" if keadaan.rata(l) >= 80 else "jelek"])

func _pilih_rambu(indeks: int) -> void:
	var t: Dictionary = DataGame.ambil("tahap")["tahap_1"]
	var data: Dictionary = t["rambu"][indeks]
	var jenis: Dictionary = t["jenis_rambu"]
	var pilih: String = await hud.pilih(data["tempat"], jenis)
	if pilih == "":
		return
	var benar: bool = pilih == data["benar"]
	_dinilai("rambu", indeks, 100.0 if benar else float(t["nilai_rambu_salah"]), "Cocok!" if benar else "Salah tempat")

func _terpukul(indeks: int) -> void:
	_ayun = 1.0
	_guncang = 3.0
	suara.main("pukul", -4)
	_debu(Lahan.titik("patok")[indeks])

## Bagian yang sedang dikerjakan: patok turun tiap pukulan, seng terangkat selama ditahan.
func _pratinjau() -> void:
	var l := kerja.alat
	_patok_kerja.visible = l == "patok" and kerja.dekat >= 0
	_pagar_kerja.visible = l == "pagar" and kerja.sedang and kerja.dekat >= 0 and kerja.dekat < 8
	if _patok_kerja.visible:
		_patok_kerja.position = Lahan.titik(l)[kerja.dekat]
		_patok_kerja.offset.y = -(124 - 22 * kerja.pukulan_ke)
		_patok_kerja.rotation = kerja.jarum() * 0.22
	if _pagar_kerja.visible:
		_pagar_kerja.position = Lahan.titik(l)[kerja.dekat]
		_pagar_kerja.scale.y = 0.5 * clampf(kerja.tegangan / 0.74, 0.08, 1.1)

func _bangun_ulang() -> void:
	for n in _terpasang.get_children():
		n.queue_free()
	halangan.clear()
	var u := Lahan.ukuran()
	for l: String in ["patok", "pagar", "rambu"]:
		var t := Lahan.titik(l)
		for i in t.size():
			var n: float = keadaan.nilai[l][i]
			if n == Keadaan.BELUM:
				continue
			var miring := (100.0 - n) / 100.0 * (1.0 if i % 2 else -1.0)
			if l == "pagar":
				halangan.append(Lahan.kotak_pagar(i))
			if l == "pagar" and i == 8:
				var p := Polygon2D.new()
				p.position = Lahan.AWAL + Vector2(0, u.y + 1)
				p.polygon = PackedVector2Array([Vector2(-4, 0), Vector2(4, 0), Vector2(4, -u.y - 62), Vector2(-4, -u.y - 62)])
				p.color = Color("245f78")
				_terpasang.add_child(p)
				continue
			var s := _pasang({"patok": "patok", "pagar": "seng"}.get(l, ""), t[i], 66) if l != "rambu" else _pasang("rambu_" + _jenis_terpasang(i, n), t[i], 106)
			s.reparent(_terpasang, false)
			if l == "patok":
				s.region_enabled = true
				s.region_rect = Rect2(0, 0, 40, 72)
				s.offset.y = -72
				s.rotation = miring * 0.5
			elif l == "pagar":
				s.rotation = miring * 0.07
			else:
				s.scale = Vector2(0.42, 0.42)
				s.rotation = miring * 0.25

## Skor hanya menyimpan benar atau salah, jadi rambu yang salah ditampilkan sebagai jenis berikutnya.
func _jenis_terpasang(indeks: int, skor: float) -> String:
	var t: Dictionary = DataGame.ambil("tahap")["tahap_1"]
	var benar: String = t["rambu"][indeks]["benar"]
	var semua: Array = t["jenis_rambu"].keys()
	return benar if skor >= 100.0 else str(semua[(semua.find(benar) + 1) % semua.size()])

func _apung(teks: String, posisi: Vector2, warna: Color) -> void:
	var l := Label.new()
	l.text = teks
	l.add_theme_font_override("font", preload("res://aset/font/Barlow-ExtraBold.ttf"))
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", warna)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.07, 0.07))
	l.add_theme_constant_override("outline_size", 8)
	l.z_index = 110
	l.size = Vector2(300, 34)
	l.position = posisi - Vector2(150, 17)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	var t := create_tween()
	t.tween_property(l, "position:y", l.position.y - 46, 1.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.8)
	t.tween_callback(l.queue_free)

func _debu(posisi: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = posisi
	p.z_index = 40
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 14
	p.lifetime = 0.55
	p.direction = Vector2.UP
	p.spread = 70
	p.gravity = Vector2(0, 160)
	p.initial_velocity_min = 30
	p.initial_velocity_max = 95
	p.scale_amount_min = 2
	p.scale_amount_max = 5
	p.color = Color(0.72, 0.6, 0.43, 0.8)
	p.emitting = true
	p.finished.connect(p.queue_free)
	add_child(p)
