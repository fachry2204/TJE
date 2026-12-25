extends Node3D
## Adegan utama: gerak Raka, kamera, tokoh, dan alur Tahap 1.
## Logika tetap memakai peta 2D dalam piksel (`posisi`); tampilan 3D mengikutinya.

const LAJU := 190.0  ## lari; jalan biasa sekitar separuhnya, lihat Hud.arah_jalan
const GAMBAR := "res://aset/gambar/%s.png"
const JARAK_KAMERA := 4.8

var keadaan: Keadaan
var tamu := Tamu.new()
var pejalan := Pejalan.new()
var _tamu_tampil: Array[Orang] = []
var _acak := RandomNumberGenerator.new()
var halangan: Array[Rect2] = []
var posisi := Vector2.ZERO
## Putaran dan kemiringan kamera, diatur pemain.
var putar := 0.0
var miring := deg_to_rad(10)
var ikut_belok := true
var _pandang := Vector3.ZERO
var _jarak := JARAK_KAMERA
var _sejak_putar := 9.0
var _guncang := 0.0
var _tahan_lama := false
var _toast_jeda := 0.0
var _kursi := -1  ## kursi warkop yang diduduki, -1 = berdiri
var _celaka := false  ## dari tertabrak sampai selesai diomeli Pak Dirman
var _terpasang := Node3D.new()
var _patok_kerja: MeshInstance3D
var _pagar_kerja: MeshInstance3D

@onready var kota: Kota = $Kota
@onready var lalin: Lalin = $Lalin
@onready var kamera: Camera3D = $Kamera
@onready var benda: Node3D = $Benda
@onready var kerja: Pekerjaan = $Pekerjaan
@onready var hud: Hud = $Hud
@onready var suara: Suara = $Suara
var jalanan: SuaraKota
var _hujan_tuju := 0.0
var _hujan_ganti := 0.0  ## detik main sampai cuaca berubah
var raka: Orang
var ratna := Orang.new("ratna")
var _palu := _buat_palu()
var _meteran := _buat_meteran()

func _ready() -> void:
	var lama := Simpanan.muat()
	keadaan = Keadaan.new() if Simpanan.mulai_baru or lama == null else lama
	if Simpanan.mulai_baru and not Simpanan.tokoh_baru.is_empty():
		keadaan.tokoh = Simpanan.tokoh_baru
	Simpanan.mulai_baru = false
	DataGame.pemain = {"pemain": keadaan.tokoh["nama"], "sapa": DataGame.ambil("tokoh")["kelamin"][keadaan.tokoh["kelamin"]][2]}
	raka = Orang.pemain(keadaan.tokoh)
	hud.potret_pemain(keadaan.tokoh)
	kerja.keadaan = keadaan
	lalin.siapkan(benda)
	lalin.marah.connect(_dimarahi)
	lalin.menabrak.connect(_tertabrak)
	benda.add_child(pejalan)
	pejalan.siapkan(keadaan.posisi.x)
	jalanan = SuaraKota.new(lalin)
	add_child(jalanan)
	jalanan.ramai_di(Kota.di(Lahan.LEHA.x, Lahan.LEHA.y, 1.5), -14)
	jalanan.ramai_di(Kota.di(3290, 150, 1.5), -15)
	jalanan.ramai_di(Kota.di(Lalin.HALTE_X, 825, 2.0), -17)
	hud.bicara.connect(suara.main.bind("tik", -20))
	_taruh(Orang.new("leha", "ngobrol"), Lahan.LEHA)
	_taruh(Orang.new("dirman", "", Orang.DUDUK_KURSI, 0.5), Lahan.DIRMAN)
	_taruh(ratna, Lahan.RATNA)
	# Simpanan dari peta lama bisa menunjuk tempat yang sekarang bukan jalan.
	posisi = keadaan.posisi if Lahan.bisa_diinjak(keadaan.posisi, []) else Lahan.ZEBRA.get_center()
	_taruh(raka, posisi)
	if posisi.y < 600:  # dari trotoar utara, pandangan dibuka ke jalan dan halte
		putar = PI
		raka.rotation.y = 0.0
	for alat: MeshInstance3D in [_palu, _meteran]:
		raka.alat.add_child(alat)
	_patok_kerja = _buat_patok()
	_pagar_kerja = _buat_seng(7.5)
	benda.add_child(_patok_kerja)
	benda.add_child(_pagar_kerja)
	benda.add_child(_terpasang)
	_atur_kamera(1.0)
	kerja.dinilai.connect(_dinilai)
	kerja.bunyi.connect(func(n: String) -> void: suara.main(n, -12))
	kerja.pilih_rambu.connect(_pilih_rambu)
	kerja.terpukul.connect(_terpukul)
	hud.keluar.connect(_ke_menu)
	hud.minta_cp.connect(_game_cp)
	_bangun_ulang()
	_segarkan()
	kota.set_jam(keadaan.menit / 60.0)
	_acak.randomize()
	_susun_tamu()
	if Kota.ringan():
		add_child(TiraiMuat.new(self))
	if not keadaan.sudah_mulai:
		hud.toast("Jam %s. Pak Dirman nunggu di median, dekat zebra cross." % keadaan.jam_teks())

func _taruh(n: Node3D, p: Vector2) -> void:
	n.position = Kota.di(p.x, p.y, Lahan.tinggi(p))
	benda.add_child(n)

func _notification(apa: int) -> void:
	if apa == NOTIFICATION_WM_CLOSE_REQUEST or apa == NOTIFICATION_APPLICATION_PAUSED:
		_simpan()
	elif apa == NOTIFICATION_WM_GO_BACK_REQUEST and hud:
		hud.jeda()

func _simpan() -> void:
	if keadaan == null:
		return
	keadaan.posisi = posisi
	if not Simpanan.simpan(keadaan):
		hud.toast("Gagal menyimpan. Cek ruang penyimpanan.")

func _ke_menu() -> void:
	_simpan()
	get_tree().change_scene_to_file("res://scenes/ui/menu.tscn")

# ---------- Putaran utama ----------

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_toast_jeda -= delta
	_guncang = move_toward(_guncang, 0.0, delta * 26.0)
	kamera.h_offset = randf_range(-1, 1) * _guncang * 0.02
	kamera.v_offset = randf_range(-1, 1) * _guncang * 0.02
	_urus_hujan(delta)
	jalanan.perbarui(delta, raka.position + Vector3(0, 1.5, 0), fmod(keadaan.menit / 60.0, 24.0))
	if _celaka:
		if not hud.sibuk():
			_atur_kamera(delta)
		return
	var tahan := hud.alat_ditahan() and not hud.sibuk()
	if hud.sibuk():
		if _kursi < 0:
			raka.langkah(0.0, delta)
		kerja.batal()
		_tahan_lama = hud.alat_ditahan()
		_pratinjau()
		return
	if keadaan.maju_waktu(delta):
		_tutup_buku()
		return
	kota.set_jam(keadaan.menit / 60.0)
	lalin.maju(delta, posisi)
	if _celaka:
		return
	pejalan.maju(delta, posisi, kamera.position)
	_urus_tamu(delta)
	_jalan(hud.arah_jalan().rotated(-putar), delta)
	_atur_kamera(delta)
	var baru := tahan and not _tahan_lama
	if baru and keadaan.energi <= 0 and kerja.dekat >= 0 and not kerja.sedang:
		baru = false
		hud.toast("Lemes, nggak kuat kerja. Makan dulu di warung atau warkop.")
	kerja.proses(delta, posisi, tahan, baru)
	_tahan_lama = tahan
	_pratinjau()
	var dekat := _yang_dekat()
	hud.perbarui(keadaan, _petunjuk(dekat), _arah_target(), kamera)
	hud.atur_tombol(dekat != "", kerja.dekat >= 0)
	if dekat != "" and hud.interaksi_ditekan():
		_interaksi(dekat)

## Hujan lewat sesekali. Baru suasana; pengaruhnya ke penumpang dan banjir dikerjakan di M3.
func _urus_hujan(delta: float) -> void:
	if _hujan_ganti <= 0:
		_hujan_ganti = _acak.randf_range(240, 540)
	_hujan_ganti -= delta
	if _hujan_ganti <= 0:
		_hujan_tuju = 0.0 if _hujan_tuju > 0 else _acak.randf_range(0.5, 1.0)
		_hujan_ganti = _acak.randf_range(60, 140) if _hujan_tuju > 0 else 0.0
	jalanan.hujan = move_toward(jalanan.hujan, _hujan_tuju, delta * 0.2)
	kota.mendung = jalanan.hujan

func _jalan(arah: Vector2, delta: float) -> void:
	var laju := LAJU
	if _kursi >= 0:
		if arah == Vector2.ZERO:
			if keadaan.energi < DataGame.nilai("makanan", "energi/batas_duduk"):
				keadaan.pakai_energi(-DataGame.nilai("makanan", "energi/per_detik_duduk") * delta)
			return
		_kursi = -1
		raka.berdiri()
	if keadaan.energi <= 0:
		arah = arah.limit_length(0.5)
	if kerja.batas_laju > 0:
		laju = kerja.batas_laju if kerja.arah_tarik != Vector2.ZERO else 0.0
		if kerja.arah_tarik != Vector2.ZERO:
			arah = kerja.arah_tarik * arah.dot(kerja.arah_tarik)
	var gerak := arah * laju * delta
	var awal := posisi
	var terjepit := not Lahan.bisa_diinjak(awal, halangan)
	for sumbu: Vector2 in [Vector2(gerak.x, 0), Vector2(0, gerak.y)]:
		var tuju := posisi + sumbu
		if lalin.di_titik(tuju) and not lalin.di_titik(posisi):
			continue
		if Lahan.bisa_diinjak(tuju, halangan) or (terjepit and Lahan.bisa_diinjak(tuju, [])):
			posisi = tuju
	if _toast_jeda < 0 and Lahan.menyeberang_liar(posisi) and not Lahan.menyeberang_liar(awal):
		hud.toast("Awas ketabrak! Yang aman lewat zebra cross.")
		_toast_jeda = 20.0
	var pindah := posisi - awal
	if arah.length() > 0.6 and pindah != Vector2.ZERO and kerja.batas_laju <= 0:
		var sebelum := keadaan.energi
		keadaan.pakai_energi(DataGame.nilai("makanan", "energi/per_detik_lari") * delta)
		var batas := DataGame.nilai("makanan", "energi/peringatan")
		if sebelum > batas and keadaan.energi <= batas:
			hud.toast("Energi tinggal dikit. Cari makan atau minum dulu.")
		elif sebelum > 0 and keadaan.energi <= 0:
			hud.toast("Ngos-ngosan, nggak kuat lari lagi. Makan dulu.")
	var tuju := Kota.di(posisi.x, posisi.y, lerpf(raka.position.y, Lahan.tinggi(posisi), minf(delta * 14, 1)))
	raka.position = tuju
	if pindah.length() > 0.2:
		raka.rotation.y = lerp_angle(raka.rotation.y, atan2(pindah.x, pindah.y), minf(delta * 14, 1))
	if raka.langkah(pindah.length() / Lahan.METER, delta):
		suara.main("langkah", -24)
	_palu.visible = kerja.alat in ["patok", "pagar", "rambu"]
	_meteran.visible = kerja.alat == "meteran"

## Kamera di belakang bahu Raka. Maju mendekat kalau ada gedung atau halte di belakangnya.
func _atur_kamera(delta: float) -> void:
	var g := hud.ambil_geser()
	_sejak_putar = 0.0 if g != Vector2.ZERO else _sejak_putar + delta
	putar -= g.x * 0.005
	# Jalan ke samping ikut membelokkan kamera, seperti game kota terbuka. Berhenti ikut saat pemain memutar sendiri.
	if ikut_belok and _sejak_putar > 0.8 and not hud.sibuk():
		putar -= hud.arah_jalan().x * delta * 0.9
	putar = wrapf(putar, -PI, PI)
	miring = clampf(miring + g.y * 0.004, deg_to_rad(-6), deg_to_rad(62))
	_pandang = _pandang.lerp(raka.position + Vector3(0, 1.55, 0), minf(delta * 11, 1))
	var arah := Vector3(sin(putar) * cos(miring), sin(miring), cos(putar) * cos(miring))
	var bebas := 0.9
	var bahu := arah.cross(Vector3.UP).normalized() * -0.35
	var badan := lalin.badan_dekat(_pandang)
	while bebas < JARAK_KAMERA:
		var titik := _pandang + bahu + arah * (bebas + 0.35)
		if Kota.tertutup(titik) or badan.any(func(b: AABB) -> bool: return b.has_point(titik)):
			break
		bebas += 0.15
	_jarak = bebas if bebas < _jarak else lerpf(_jarak, bebas, minf(delta * 4, 1))
	kamera.look_at_from_position(_pandang + arah * _jarak + bahu, _pandang + bahu)
	lalin.buka_pandangan(kamera.position)

# ---------- Menyeberang sembarangan ----------

func _dimarahi(k: Lalin.Kendaraan) -> void:
	jalanan.klakson(k)
	var t := Label3D.new()
	t.text = (DataGame.ambil("jalanan")["teriak"][k.jenis] as Array).pick_random()
	t.font = Gaya.TEBAL
	t.font_size = 44
	t.outline_size = 14
	t.pixel_size = 0.0045
	t.modulate = Color("ffd23c")
	t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	t.no_depth_test = true
	t.position.y = 3.6 if k.jenis == "bus" else 2.3
	k.gambar.add_child(t)
	if not kamera.is_position_in_frustum(t.global_position):  # sopirnya di luar layar
		hud.toast("%s: \"%s\"" % [{"motor": "Pengendara motor", "mobil": "Sopir mobil", "bus": "Sopir bus"}[k.jenis], t.text])
	get_tree().create_timer(2.2).timeout.connect(t.queue_free)

func _tertabrak(k: Lalin.Kendaraan) -> void:
	_celaka = true
	kerja.batal()
	var biaya := int(DataGame.nilai("jalanan", "biaya_rs/" + k.jenis))
	# Dicatat dan disimpan sebelum adegan, supaya keluar dari game tidak menghapus tagihan.
	keadaan.kas -= biaya
	posisi = Lahan.DIRMAN + Vector2(44, 10)
	_simpan()
	jalanan.klakson(k)
	suara.main("pukul", 0)
	suara.main("jelek", -4)
	_guncang = 14.0
	var miring_lama := miring
	miring = deg_to_rad(48)
	var lempar := Vector3(Lalin.LAJUR[lalin.lajur.find_custom(func(l: Array) -> bool: return k in l)]["arah"] * 1.6, 0, 0)
	var t := create_tween().set_parallel()
	t.tween_property(raka, "position", Vector3(raka.position.x + lempar.x, 0.12, raka.position.z), 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(raka, "rotation:x", -PI / 2, 0.4)
	await get_tree().create_timer(1.6).timeout
	while hud.sibuk():
		await get_tree().process_frame
	await hud.laporan("Masuk rumah sakit", [["Ditabrak", k.jenis.capitalize()], ["Biaya berobat", DataGame.rupiah(-biaya)], ["Sisa kas", DataGame.rupiah(keadaan.kas)]], "Pulang")
	raka.position = Kota.di(posisi.x, posisi.y, Lahan.tinggi(posisi))
	raka.rotation = Vector3(0, -PI / 2, 0)
	_pandang = raka.position
	putar = deg_to_rad(125)
	miring = miring_lama
	_atur_kamera(1.0)
	await _dialog("dirman_tabrak_%d" % randi_range(1, 3), {"biaya": DataGame.rupiah(biaya), "penabrak": k.jenis})
	_celaka = false

# ---------- Tokoh dan alur ----------

func _yang_dekat() -> String:
	if kerja.sedang:
		return ""
	var l := keadaan.langkah()
	if _kursi >= 0:
		return "warkop"
	var calon := {"dirman": Lahan.DIRMAN, "leha": Lahan.LEHA}
	calon.merge(Lahan.JAJAN)
	for i in Lahan.MEJA.size():
		calon["kursi%d" % i] = Lahan.MEJA[i] + Lahan.KURSI
	if ratna.visible:
		calon["ratna"] = Lahan.RATNA
	if l in Keadaan.LANGKAH and kerja.alat != l:
		calon["bahan"] = Lahan.BAHAN
	var hasil := ""
	var jarak := 74.0
	for nama: String in calon:
		var d := posisi.distance_to(calon[nama])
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
		"warkop": return "Pesan makan atau minum" + ("  (jalan untuk berdiri)" if _kursi >= 0 else "")
		"bubur", "esteh", "gorengan": return "Beli " + str(DataGame.ambil("makanan")["penjual"][dekat]["judul"]).to_lower()
		"bahan": return "Ambil " + str(_info(keadaan.langkah())["alat"]).to_lower()
	return "Duduk" if dekat.begins_with("kursi") else ""

func _petunjuk_alat() -> String:
	match kerja.alat:
		"meteran": return "Tahan, jalan, lepas pas angkanya cocok"
		"patok": return "Pukul pas jarum di hijau"
		"pagar": return "Tahan, lepas di garis hijau"
		"rambu": return "Pasang rambu di titik ini"
	return ""

func _arah_target() -> Vector3:
	var l := keadaan.langkah()
	if l == "temui":
		return Kota.di(Lahan.DIRMAN.x, Lahan.DIRMAN.y, 2.0)
	if l == "lapor":
		return Kota.di(Lahan.RATNA.x, Lahan.RATNA.y, 2.4)
	if l == "selesai":
		return Vector3.INF
	if kerja.alat != l:
		return Kota.di(Lahan.BAHAN.x, Lahan.BAHAN.y, 1.3)
	if kerja.sedang or kerja.dekat >= 0:
		return Vector3.INF
	var hasil := Vector2.INF
	var t := Lahan.titik(l)
	for i in t.size():
		if keadaan.nilai[l][i] == Keadaan.BELUM and posisi.distance_to(t[i]) < posisi.distance_to(hasil):
			hasil = t[i]
			if l == "meteran":
				break
	return Kota.di(hasil.x, hasil.y, 0.9)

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

func _jajan(penjual: String) -> void:
	var d: Dictionary = DataGame.ambil("makanan")["penjual"][penjual]
	while true:
		var i := await hud.jajan(DataGame.teks(d["judul"]), d["menu"], keadaan)
		if i < 0:
			return
		if keadaan.beli(d["menu"][i]):
			suara.main("uang", -12)
			hud.toast("%s. Energi %d/100" % [d["menu"][i][0], roundi(keadaan.energi)])

func _duduk_di(i: int) -> void:
	_kursi = i
	posisi = Lahan.MEJA[i] + Lahan.KURSI
	raka.position = Kota.di(posisi.x, posisi.y, 0.15)
	raka.rotation.y = PI
	raka.duduk(0.5)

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
			await _jajan("leha")
		"warkop", "bubur", "esteh", "gorengan": await _jajan(siapa)
		"kursi0", "kursi1", "kursi2": _duduk_di(int(siapa[-1]))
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
	_susun_tamu()
	await hud.laporan("Tutup buku hari %d" % (keadaan.hari - 1), [["Kas", DataGame.rupiah(keadaan.kas)], ["Reputasi", str(keadaan.reputasi)], ["Tahap 1", "Lulus" if keadaan.lulus else "Belum selesai"]], "Tidur, lanjut besok")
	kota.set_jam(keadaan.menit / 60.0)

# ---------- Tamu Istimewa ----------

## shortcut: jadwal tidak ikut disimpan, jadi memuat ulang di hari yang sama mengundi ulang; simpan kalau tamu mulai memberi uang.
func _susun_tamu() -> void:
	tamu.susun(keadaan.level_halte, _acak)
	while not tamu.jadwal.is_empty() and float(tamu.jadwal[0]["menit"]) < keadaan.menit:
		tamu.jadwal.pop_front()
	_tampilkan_tamu()

func _tampilkan_tamu() -> void:
	for o in _tamu_tampil:
		o.queue_free()
	_tamu_tampil.clear()
	for i in tamu.hadir.size():
		var o := Orang.new(DataGame.ambil("tamu")["tokoh"][tamu.hadir[i]]["model"], "tunggu")
		o.position = Vector3(Lalin.HALTE_X / Lahan.METER + (i - 2) * 0.5, Kota.LANTAI + 0.02, 18.75 if tamu.dari_utara else 22.6)
		o.rotation.y = 0.0 if tamu.dari_utara else PI
		benda.add_child(o)
		_tamu_tampil.append(o)
	var dasar := int(DataGame.nilai("tamu", "penumpang_dasar"))
	kota.atur_penumpang(tamu.penumpang(), dasar)

func _urus_tamu(delta: float) -> void:
	# Tamu masuk dari pintu bus ke tengah halte, lalu menyapa.
	for i in _tamu_tampil.size():
		var tuju := Vector3(Lalin.HALTE_X / Lahan.METER + (i - (_tamu_tampil.size() - 1) / 2.0) * 1.1, Kota.LANTAI + 0.02, 20.7)
		var o := _tamu_tampil[i]
		var dulu := o.position
		o.position = dulu.move_toward(tuju, 1.25 * delta)
		if o.langkah(dulu.distance_to(o.position), delta) or o.position != dulu:
			o.rotation.y = lerp_angle(o.rotation.y, atan2(tuju.x - dulu.x, tuju.z - dulu.z), minf(delta * 8, 1))
	if tamu.waktunya_pulang(keadaan.menit) and lalin.bus_di_halte() != 0:
		hud.toast("%s naik bus lagi. Halte kembali biasa." % tamu.nama(tamu.hadir))
		tamu.hadir.clear()
		_tampilkan_tamu()
	var siapa := tamu.menunggu_bus(keadaan.menit)
	if not siapa.is_empty() and lalin.bus_di_halte() != 0:
		tamu.dari_utara = lalin.bus_di_halte() > 0
		tamu.turun(keadaan.menit)
		_tampilkan_tamu()
		suara.main("uang")
		hud.toast("%s turun dari bus di halte. Penumpang %dx lipat!" % [tamu.nama(siapa), tamu.pengali()])

func _game_cp() -> void:
	if hud.sibuk():
		return
	kerja.batal()
	await hud.game_cp(keadaan, _perintah_cp)
	if tamu.hadir.is_empty() and tamu.jadwal.is_empty():
		_susun_tamu()
	else:
		_tampilkan_tamu()
	_simpan()

func _perintah_cp(apa: String) -> void:
	match apa:
		"satu": tamu.panggil([_acak.randi() % tamu.semua().size()], keadaan.menit)
		"semua": tamu.panggil(tamu.semua(), keadaan.menit)
		"jam": keadaan.menit += 60
		"hujan":
			_hujan_tuju = 0.0 if _hujan_tuju > 0 else 1.0
			_hujan_ganti = 120.0

# ---------- Hasil kerja ----------

func _dinilai(l: String, indeks: int, skor: float, teks: String) -> void:
	var titik := Lahan.titik(l)[indeks]
	if skor == Keadaan.BELUM:
		suara.main("jelek", -10)
		hud.toast(teks)
		return
	var usai := keadaan.catat(l, indeks, skor)
	var w := Pekerjaan.HIJAU if skor >= 80 else (Color("ffc93c") if skor >= 60 else Pekerjaan.MERAH)
	_apung("%s  %d" % [teks, roundi(skor)], w)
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
		while hud.sibuk() or _celaka:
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
	raka.ayun_palu()
	_guncang = 3.0
	suara.main("pukul", -4)
	_debu(Lahan.titik("patok")[indeks])

## Bagian yang sedang dikerjakan: patok turun tiap pukulan, seng terangkat selama ditahan.
func _pratinjau() -> void:
	var l := kerja.alat
	_patok_kerja.visible = l == "patok" and kerja.dekat >= 0
	_pagar_kerja.visible = l == "pagar" and kerja.sedang and kerja.dekat >= 0 and kerja.dekat < 8
	if _patok_kerja.visible:
		var t := Lahan.titik(l)[kerja.dekat]
		_patok_kerja.position = Kota.di(t.x, t.y, 0.55 - 0.2 * kerja.pukulan_ke)
		_patok_kerja.rotation.z = -kerja.jarum() * 0.22
	if _pagar_kerja.visible:
		var t := Lahan.titik(l)[kerja.dekat]
		_pagar_kerja.position = Kota.di(t.x, t.y, 0.15)
		_pagar_kerja.scale.y = clampf(kerja.tegangan / 0.74, 0.08, 1.1)

func _buat_patok() -> MeshInstance3D:
	var p := Perakit.new()
	p.kotak(Vector3.ZERO, Vector3(0.11, 0.95, 0.11), Color("c79257"))
	p.kotak(Vector3(0, 0.72, 0), Vector3(0.12, 0.15, 0.12), Color("e0401f"))
	return p.jadi()

func _buat_palu() -> MeshInstance3D:
	var p := Perakit.new()
	p.batang(Vector3(0, 0.08, -0.08), Vector3(0, 0.08, 0.26), 0.034, Color("a87443"), 10)
	p.kotak(Vector3(0, 0.0, 0.26), Vector3(0.05, 0.15, 0.05), Color("5d666b"))
	return p.jadi()

func _buat_meteran() -> MeshInstance3D:
	var p := Perakit.new()
	p.silinder(Vector3(-0.025, 0.1, 0.04), Vector3(0.025, 0.1, 0.04), 0.06, 0.06, Color("f5bd1f"), 20)
	p.silinder(Vector3(-0.028, 0.1, 0.04), Vector3(0.028, 0.1, 0.04), 0.03, 0.03, Color("2a2a2a"), 14)
	return p.jadi()

func _buat_seng(panjang: float) -> MeshInstance3D:
	var p := Perakit.new()
	var h := panjang / 2
	var u := panjang / 7.5
	for z: float in [1.0, -1.0]:
		p.segi4(Vector3(-h * z, 2.0, 0.04 * z), Vector3(h * z, 2.0, 0.04 * z), Vector3(h * z, 0, 0.04 * z), Vector3(-h * z, 0, 0.04 * z), Color.WHITE, Rect2(0, 0, u, 1))
	p.segi4(Vector3(-h, 2.0, -0.04), Vector3(h, 2.0, -0.04), Vector3(h, 2.0, 0.04), Vector3(-h, 2.0, 0.04), Color.WHITE, Rect2(0, 0.06, u, 0.02))
	return p.jadi(Kota._gambar("seng"))

func _buat_rambu(jenis: String) -> Node3D:
	var n := Node3D.new()
	var p := Perakit.new()
	for s: float in [-0.25, 0.25]:
		p.batang(Vector3(s, 0, 0.22), Vector3(s * 0.7, 1.35, 0), 0.05, Color("8b9296"))
		p.batang(Vector3(s, 0, -0.22), Vector3(s * 0.7, 1.35, 0), 0.05, Color("8b9296"))
	n.add_child(p.jadi())
	for putaran: float in [0.0, PI]:
		var s := Sprite3D.new()
		s.texture = load(GAMBAR % ("rambu_" + jenis))
		s.region_enabled = true
		s.region_rect = Rect2(0, 0, 160, 154)
		s.pixel_size = 0.0068
		s.shaded = true
		s.double_sided = false
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		s.position = Vector3(0, 1.3, 0.05 if putaran == 0 else -0.05)
		s.rotation.y = putaran
		n.add_child(s)
	return n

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
			var miring_kerja := (100.0 - n) / 100.0 * (1.0 if i % 2 else -1.0)
			if l == "pagar":
				halangan.append(Lahan.kotak_pagar(i))
			var s: Node3D
			match l:
				"patok": s = _buat_patok()
				"pagar": s = _buat_seng(7.5 if i < 8 else u.y / Lahan.METER)
				_: s = _buat_rambu(_jenis_terpasang(i, n))
			s.position = Kota.di(t[i].x, t[i].y, -0.05 if l == "patok" else 0.15)
			if l == "pagar" and i == 8:
				s.rotation.y = PI / 2
			s.rotation.z = miring_kerja * ({"patok": 0.5, "pagar": 0.05, "rambu": 0.25}[l] as float)
			_terpasang.add_child(s)

## Skor hanya menyimpan benar atau salah, jadi rambu yang salah ditampilkan sebagai jenis berikutnya.
func _jenis_terpasang(indeks: int, skor: float) -> String:
	var t: Dictionary = DataGame.ambil("tahap")["tahap_1"]
	var benar: String = t["rambu"][indeks]["benar"]
	var semua: Array = t["jenis_rambu"].keys()
	return benar if skor >= 100.0 else str(semua[(semua.find(benar) + 1) % semua.size()])

func _apung(teks: String, warna: Color) -> void:
	var l := Gaya.tulisan(teks, 26, warna, true)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.07, 0.07))
	l.add_theme_constant_override("outline_size", 8)
	l.size = Vector2(300, 34)
	l.position = kamera.unproject_position(raka.position + Vector3(0, 2.5, 0)) - Vector2(150, 17)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(l)
	var t := create_tween()
	t.tween_property(l, "position:y", l.position.y - 46, 1.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.8)
	t.tween_callback(l.queue_free)

func _debu(p2: Vector2) -> void:
	var p := CPUParticles3D.new()
	p.position = Kota.di(p2.x, p2.y, 0.25)
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 14
	p.lifetime = 0.55
	p.direction = Vector3.UP
	p.spread = 70
	p.gravity = Vector3(0, -4, 0)
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.4
	var b := Perakit.new()
	b.bola(Vector3.ZERO, Vector3(0.07, 0.07, 0.07), Color("b89a6e"), 4, 6)
	p.mesh = b.mesh()
	p.emitting = true
	p.finished.connect(p.queue_free)
	add_child(p)
