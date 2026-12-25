extends Node3D
## Adegan utama: gerak manager, kamera, tokoh, masalah di halte, dan alur hari.
## Logika tetap memakai peta 2D dalam piksel (`posisi`); tampilan 3D mengikutinya.

const LAJU := 190.0  ## lari; jalan biasa sekitar separuhnya, lihat Hud.arah_jalan
const JARAK_KAMERA := 4.8

var keadaan: Keadaan
var tamu := Tamu.new()
var pejalan := Pejalan.new()
var antrean := Antrean.new()
var preman := Preman.new()
var _tamu_tampil: Array[Orang] = []
var _tamu_jalan: Array = []  ## keliling tiap tamu, bentuknya sama dengan Halte._patroli
## Dua sisi peron saja, supaya selalu dekat pintu bus saat pulang.
static var RUTE_TAMU: Array[Vector2] = Halte.KELILING.slice(1, 7)
var _tamu_kini := ""  ## tamu yang sedang tampil; yang sama tidak dipasang ulang
var _acak := RandomNumberGenerator.new()
var posisi := Vector2.ZERO
## Putaran dan kemiringan kamera, diatur pemain.
var putar := 0.0
var miring := deg_to_rad(10)
var ikut_belok := true
var _pandang := Vector3.ZERO
var _jarak := JARAK_KAMERA
var _sejak_putar := 9.0
var _guncang := 0.0
var _toast_jeda := 0.0
var _kursi := -1  ## kursi warkop yang diduduki, -1 = berdiri
var _perlu_ratna := ""  ## dialog Bu Ratna berikutnya; kosong = ia tidak datang
var _baru_jadi := ""
var _puas_puncak := 0.0
var _ratna_nanti := 0.0  ## paling cepat menegur soal kepuasan lagi
var _ditawari := false  ## Bu Ratna sudah muncul hari ini
var _celaka := false  ## dari tertabrak sampai selesai diomeli Pak Dirman
## Masalah yang menunggu diurus, ditambah "batas" dalam menit sejak hari 0. Kosong = aman.
## shortcut: tidak ikut disimpan, jadi keluar dari game menghapus masalah; simpan kalau pemain mulai memanfaatkannya.
var _masalah: Dictionary = {}
var _masalah_nanti := 0.0
var _seru := Perakit.tulis("!", 0.5, 1.0, Color("ff5a36"))

@onready var kota: Kota = $Kota
@onready var lalin: Lalin = $Lalin
@onready var kamera: Camera3D = $Kamera
@onready var benda: Node3D = $Benda
@onready var hud: Hud = $Hud
@onready var suara: Suara = $Suara
var jalanan: SuaraKota
var _hujan_tuju := 0.0
var _banjir := 0.0
var _hujan_ganti := 0.0  ## detik main sampai cuaca berubah
var raka: Orang
var _igram_sampai := 0.0
var ratna := Orang.new("ratna")
var dirman := Orang.new("dirman", "", Orang.DUDUK_KURSI, 0.5)

## Kota dibangun sebelum _ready di sini, jadi simpanannya harus sudah terbaca.
func _enter_tree() -> void:
	var lama := Simpanan.muat()
	keadaan = Keadaan.new() if Simpanan.mulai_baru or lama == null else lama
	if Simpanan.mulai_baru and not Simpanan.tokoh_baru.is_empty():
		keadaan.tokoh = Simpanan.tokoh_baru
	Simpanan.mulai_baru = false
	DataGame.pemain = {"pemain": keadaan.tokoh["nama"], "sapa": DataGame.ambil("tokoh")["kelamin"][keadaan.tokoh["kelamin"]][2]}
	Lahan.kedua = keadaan.halte_ke == 2
	Lahan.tingkat = keadaan.level_halte
	($Kota as Kota).mutu_lama = keadaan.mutu_lama  # `kota` baru terisi saat _ready

func _ready() -> void:
	raka = Orang.pemain(keadaan.tokoh)
	_igram_sampai = keadaan.sekarang()
	hud.potret_pemain(keadaan.tokoh)
	lalin.siapkan(benda, keadaan.armada)
	lalin.marah.connect(_dimarahi)
	lalin.menabrak.connect(_tertabrak)
	antrean.keadaan = keadaan
	antrean.lalin = lalin
	antrean.transform = Lahan.pose()
	preman.transform = Lahan.pose()
	benda.add_child(antrean)
	benda.add_child(preman)
	benda.add_child(pejalan)
	pejalan.siapkan(keadaan.posisi.x)
	jalanan = SuaraKota.new(lalin)
	add_child(jalanan)
	jalanan.ramai_di(Kota.di(Lahan.LEHA.x, Lahan.LEHA.y, 1.5), -14)
	jalanan.ramai_di(Kota.di(3290, 70, 1.5), -15)
	jalanan.ramai_di(Lahan.pose() * Kota.di(Lalin.HALTE_X, 825, 2.0), -17)
	hud.bicara.connect(suara.main.bind("tik", -20))
	_taruh(Orang.new("leha", "ngobrol"), Lahan.LEHA)
	_taruh(dirman, Lahan.dirman())
	_taruh(ratna, Lahan.ke_halte(Lahan.RATNA))
	ratna.visible = not keadaan.sudah_mulai
	_puas_puncak = keadaan.kepuasan
	# Simpanan dari peta lama bisa menunjuk tempat yang sekarang bukan jalan.
	posisi = keadaan.posisi if Lahan.bisa_diinjak(keadaan.posisi, []) else Lahan.ZEBRA.get_center()
	_taruh(raka, posisi)
	if posisi.y < 600:  # dari trotoar utara, pandangan dibuka ke jalan dan halte
		putar = PI
		raka.rotation.y = 0.0
	_seru.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_seru.no_depth_test = true
	benda.add_child(_seru)
	_atur_kamera(1.0)
	hud.keluar.connect(_ke_menu)
	hud.minta_cp.connect(_game_cp)
	hud.minta_kelola.connect(_kelola.bind(0))
	hud.minta_hp.connect(_buka_hp)
	kota.set_jam(keadaan.menit / 60.0)
	_acak.randomize()
	_jadwalkan_masalah()
	_susun_tamu()
	_segarkan()
	if Kota.ringan():
		add_child(TiraiMuat.new(self))
	if not keadaan.sudah_mulai:
		hud.toast("Jam %s. Hari pertama jadi manager. Bu Ratna nunggu di halte." % keadaan.jam_teks() if keadaan.halte_ke == 1 else "Halte kedua, depan kantor. Bu Ratna nunggu di median, dekat zebra cross.")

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

## Jarak dalam meter ke peron; 0 = di dalamnya.
static func _ke_peron(p: Vector2) -> float:
	p /= Lahan.METER
	return p.distance_to(p.clamp(Vector2(Halte.X0, Halte.Z0), Vector2(Halte.X1, Halte.Z1)))

# ---------- Putaran utama ----------

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_toast_jeda -= delta
	_guncang = move_toward(_guncang, 0.0, delta * 26.0)
	kamera.h_offset = randf_range(-1, 1) * _guncang * 0.02
	kamera.v_offset = randf_range(-1, 1) * _guncang * 0.02
	_urus_hujan(delta)
	jalanan.perbarui(delta, raka.position + Vector3(0, 1.5, 0), fmod(keadaan.menit / 60.0, 24.0))
	# Musik latar mengalah kalau musik halte terdengar, supaya dua lagu tidak bertabrakan.
	var ada_musik := jalanan.putar_lagu(delta, minf(_ke_peron(Lahan.ke_halte(posisi)) if "musik" in kota.halte.dekor else INF, _ke_peron(posisi) if kota.halte_lama else INF), _ke_peron(Lahan.ke_halte(posisi)))
	suara.musik.volume_db = move_toward(suara.musik.volume_db, -70.0 if ada_musik else -19.0, delta * 30)
	if _celaka:
		if not hud.sibuk():
			_atur_kamera(delta)
		return
	if hud.sibuk():
		if _kursi < 0:
			raka.langkah(0.0, delta)
		return
	if keadaan.maju_waktu(delta):
		_tutup_buku()
		return
	if keadaan.igram.maju(_igram_sampai, keadaan.sekarang()) > 0 and keadaan.igram.belum_dibaca == 1:
		hud.toast("IGRAM: ada komentar baru.")
	_igram_sampai = keadaan.sekarang()
	var jadi := keadaan.cek_proyek()
	if jadi != "":
		suara.main("uang")
		hud.toast("%s selesai! Kamu naik ke Level %d." % [jadi, keadaan.level()])
		_baru_jadi = jadi
		_perlu_ratna = "ratna_jadi_%d" % randi_range(1, 3)
		_segarkan()
		_simpan()
	kota.set_jam(keadaan.menit / 60.0)
	_urus_macet()
	var menyeberang: Array[Vector2] = []
	for p in kota.halte.pramusapa:
		menyeberang.append(Vector2(p.gambar.global_position.x, p.gambar.global_position.z) * Lahan.METER)
	if preman.gambar.visible:
		menyeberang.append(Vector2(preman.gambar.global_position.x, preman.gambar.global_position.z) * Lahan.METER)
	menyeberang.append_array(antrean.menyeberang())
	lalin.maju(delta, posisi, menyeberang)
	if _celaka:
		return
	pejalan.maju(delta, posisi, kamera.position, jalanan.hujan)
	antrean.maju(delta, {1: lalin.bus_berhenti(1), -1: lalin.bus_berhenti(-1), 2: lalin.bus_berhenti(2), -2: lalin.bus_berhenti(-2)}, antrean.to_local(raka.position), keadaan, jalanan.hujan)
	for p in kota.halte.pramusapa:
		p.maju(delta, antrean)
	if keadaan.sudah_mulai:
		keadaan.ubah_puas(antrean.puas)
	antrean.puas = 0.0
	_urus_tamu(delta)
	_urus_ratna(delta)
	if hud.sibuk():
		return
	_urus_masalah()
	_urus_preman(delta)
	_jalan(hud.arah_jalan().rotated(-putar), delta)
	_atur_kamera(delta)
	if hud.memotret:
		if hud.arah_jalan() == Vector2.ZERO:  # menghadap kamera
			raka.rotation.y = lerp_angle(raka.rotation.y, putar, minf(delta * 8, 1))
		hud.perbarui(keadaan, "Jepret", Vector3.INF, kamera)
		hud.atur_target("Mode foto. Geser untuk memutar, Esc untuk batal")
		hud.atur_tombol(true)
		if hud.interaksi_ditekan():
			_jepret()
		return
	var dekat := _yang_dekat()
	var target := _target()
	hud.atur_target(target[0])
	hud.perbarui(keadaan, _petunjuk(dekat), target[1], kamera)
	hud.atur_antrean(keadaan.menunggu, antrean.hitung_suasana())
	hud.atur_tombol(dekat != "")
	if dekat != "" and hud.interaksi_ditekan():
		_interaksi(dekat)

## Hujan lewat sesekali. Kalau deras, jalan depan kampus terendam dan baru surut setelah reda.
func _urus_hujan(delta: float) -> void:
	if _hujan_ganti <= 0:
		_hujan_ganti = _acak.randf_range(240, 540)
	_hujan_ganti -= delta
	if _hujan_ganti <= 0:
		_hujan_tuju = 0.0 if _hujan_tuju > 0 else _acak.randf_range(0.5, 1.0)
		_hujan_ganti = _acak.randf_range(60, 140) if _hujan_tuju > 0 else 0.0
	jalanan.hujan = move_toward(jalanan.hujan, _hujan_tuju, delta * 0.2)
	kota.mendung = jalanan.hujan
	var deras := jalanan.hujan >= DataGame.nilai("jalanan", "banjir/deras")
	_banjir = move_toward(_banjir, float(deras), delta / DataGame.nilai("jalanan", "banjir/detik_naik" if deras else "banjir/detik_surut"))
	kota.banjir = _banjir
	kota.becek(delta)

## Macet di jam berangkat dan pulang kerja, atau karena banjir. Bus ikut tertahan, jadi penumpang makin lama menunggu.
func _urus_macet() -> void:
	var jam := keadaan.menit / 60.0
	var macet: bool = (DataGame.ambil("jalanan")["macet"]["jam"] as Array).any(func(j: Array) -> bool: return jam >= j[0] and jam < j[1])
	if macet and not lalin.macet:
		hud.toast("Jam %s kerja, jalan mulai macet. Bus bakal telat." % ("berangkat" if jam < 12 else "pulang"))
	var banjir := _banjir > (0.25 if lalin.banjir else 0.5)
	if banjir != lalin.banjir:
		hud.toast("Banjir di depan kampus! Mobil nggak bisa lewat, macet parah." if banjir else "Banjir surut. Jalan depan kampus sudah bisa dilewati.")
	lalin.macet = macet
	lalin.banjir = banjir
	antrean.macet = macet
	antrean.banjir = banjir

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
	var gerak := arah * laju * delta
	var awal := posisi
	var terjepit := not Lahan.bisa_diinjak(awal, kota.halte.halangan)
	for sumbu: Vector2 in [Vector2(gerak.x, 0), Vector2(0, gerak.y)]:
		var tuju := posisi + sumbu
		if not terjepit and Lahan.terjal(posisi, tuju):
			continue
		if lalin.di_titik(tuju) and not lalin.di_titik(posisi):
			continue
		if Lahan.bisa_diinjak(tuju, kota.halte.halangan) or (terjepit and Lahan.bisa_diinjak(tuju, [])):
			posisi = tuju
	if _toast_jeda < 0 and Lahan.menyeberang_liar(posisi) and not Lahan.menyeberang_liar(awal):
		hud.toast("Awas ketabrak! Yang aman lewat zebra cross.")
		_toast_jeda = 20.0
	var pindah := posisi - awal
	if arah.length() > 0.6 and pindah != Vector2.ZERO:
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

## Kamera di belakang bahu pemain. Maju mendekat kalau ada gedung atau halte di belakangnya.
func _atur_kamera(delta: float) -> void:
	var g := hud.ambil_geser()
	_sejak_putar = 0.0 if g != Vector2.ZERO else _sejak_putar + delta
	putar -= g.x * 0.005
	# Jalan ke samping ikut membelokkan kamera, seperti game kota terbuka. Berhenti ikut saat pemain memutar sendiri.
	if ikut_belok and _sejak_putar > 0.8 and not hud.sibuk():
		putar -= hud.arah_jalan().x * delta * 0.9
	putar = wrapf(putar, -PI, PI)
	miring = clampf(miring + g.y * 0.004, deg_to_rad(-25), deg_to_rad(62))
	_pandang = _pandang.lerp(raka.position + Vector3(0, 1.55, 0), minf(delta * 11, 1))
	var arah := Vector3(sin(putar) * cos(miring), sin(miring), cos(putar) * cos(miring))
	var bebas := 0.9
	var bahu := arah.cross(Vector3.UP).normalized() * -0.35
	var badan := lalin.badan_dekat(_pandang)
	while bebas < JARAK_KAMERA:
		var titik := _pandang + bahu + arah * (bebas + 0.35)
		if Kota.tertutup(titik, _pandang) or badan.any(func(b: AABB) -> bool: return b.has_point(titik)):
			break
		bebas += 0.15
	_jarak = bebas if bebas < _jarak else lerpf(_jarak, bebas, minf(delta * 4, 1))
	kamera.look_at_from_position(_pandang + arah * _jarak + bahu, _pandang + bahu)
	lalin.buka_pandangan(kamera.position)

# ---------- Menyeberang sembarangan ----------

func _dimarahi(k: Lalin.Kendaraan) -> void:
	jalanan.klakson(k)
	var t := Perakit.ucapan((DataGame.ambil("jalanan")["teriak"][k.jenis] as Array).pick_random(), Color("ffd23c"))
	t.position.y = 3.6 if k.jenis == "bus" else 2.3
	k.gambar.add_child(t)
	if not kamera.is_position_in_frustum(t.global_position):  # sopirnya di luar layar
		hud.toast("%s: \"%s\"" % [{"motor": "Pengendara motor", "mobil": "Sopir mobil", "bus": "Sopir bus"}[k.jenis], t.text])
	get_tree().create_timer(2.2).timeout.connect(t.queue_free)

func _tertabrak(k: Lalin.Kendaraan) -> void:
	_celaka = true
	var biaya := int(DataGame.nilai("jalanan", "biaya_rs/" + k.jenis))
	# Dicatat dan disimpan sebelum adegan, supaya keluar dari game tidak menghapus tagihan.
	keadaan.bayar(biaya)
	posisi = Lahan.dirman() + Vector2(44, 10)
	_simpan()
	raka.kaku()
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
	raka.berdiri()
	_pandang = raka.position
	putar = deg_to_rad(125)
	miring = miring_lama
	_atur_kamera(1.0)
	await _dialog("dirman_tabrak_%d" % randi_range(1, 3), {"biaya": DataGame.rupiah(biaya), "penabrak": k.jenis})
	_perlu_ratna = "ratna_celaka"
	_celaka = false

# ---------- Tokoh dan alur ----------

func _yang_dekat() -> String:
	if _kursi >= 0:
		return "warkop"
	var calon := {"dirman": Lahan.dirman(), "leha": Lahan.LEHA, "kontrakan": Lahan.KONTRAKAN}
	calon.merge(Lahan.JAJAN)
	for t: String in Lahan.TOKO:
		var pintu: Vector2 = Lahan.TOKO[t]
		if pintu.y < 100:  # tokonya mundur di belakang tempat parkir, jadi terasa dari seluruh jalur ke pintunya
			pintu.y = clampf(posisi.y, pintu.y, 200)
		calon["toko_" + t] = pintu
	for i in Lahan.MEJA.size():
		calon["kursi%d" % i] = Lahan.MEJA[i] + Lahan.KURSI
	if not _masalah.is_empty():
		calon["masalah"] = _masalah["titik"]
	if preman.sudah_sampai():
		calon["preman"] = Preman.titik()
	var hasil := ""
	var jarak := INF
	for nama: String in calon:
		var c: Vector2 = calon[nama]
		if posisi.distance_to(c) >= 74.0:
			continue
		var d := Antrean.jarak_hadap(raka.position, raka.rotation.y, Kota.di(c.x, c.y, 0))
		if nama == "preman":  # penumpang lalu-lalang di sekitarnya, tapi dia yang harus dihadapi
			return nama
		if nama == "masalah":  # sering di tengah antrean, tapi lebih mendesak
			d *= 0.4
		if d < jarak:
			jarak = d
			hasil = nama
	var p := _penumpang_dekat() if keadaan.sudah_mulai else null
	if p and Antrean.jarak_hadap(raka.position, raka.rotation.y, p.gambar.global_position) < jarak:
		return "penumpang"
	return hasil

func _penumpang_dekat() -> Antrean.Penumpang:
	return antrean.terdekat(antrean.to_local(raka.position), raka.rotation.y - antrean.rotation.y)

func _petunjuk(dekat: String) -> String:
	match dekat:
		"dirman": return "Ngobrol sama Pak Dirman"
		"leha": return "Ngobrol sama Mpok Leha"
		"warkop": return "Pesan makan atau minum" + ("  (jalan untuk berdiri)" if _kursi >= 0 else "")
		"bubur", "esteh", "gorengan": return "Beli " + str(DataGame.ambil("makanan")["penjual"][dekat]["judul"]).to_lower()
		"kontrakan": return "Buka gembok: bayar sewa dulu" if keadaan.nunggak() else "Masuk kontrakan"
		"masalah": return "Urus: " + str(_masalah["judul"])
		"penumpang": return "Ngobrol sama penumpang"
		"preman": return "Hadapi preman"
	if dekat.begins_with("toko_"):
		return "Belanja di " + DataGame.teks(DataGame.ambil("toko")[dekat.trim_prefix("toko_")]["judul"])
	return "Duduk" if dekat.begins_with("kursi") else ""

## Satu hal yang paling perlu dikerjakan sekarang: [tulisan, titik panah].
func _target() -> Array:
	var ke := func(p: Vector2) -> Vector3: return Kota.di(p.x, p.y, Lahan.tinggi(p) + 2.1)
	if not keadaan.sudah_mulai:
		return ["Temui Bu Ratna di halte", ke.call(Lahan.ke_halte(Lahan.RATNA))]
	if not keadaan.preman.is_empty():
		return ["Preman nongkrong. Penumpang takut lewat!" if keadaan.preman["ditolak"] else "Preman minta %s di zebra cross" % DataGame.rupiah(int(keadaan.preman["minta"])), ke.call(Preman.titik())]
	if not _masalah.is_empty():
		return ["Di halte: " + str(_masalah["judul"]), ke.call(_masalah["titik"])]
	if keadaan.nunggak():
		return ["Sewa nunggak. Bayar di kontrakan", ke.call(Lahan.KONTRAKAN)]
	if keadaan.menit >= 20.5 * 60:
		return ["Sudah malam. Pulang ke kontrakan", ke.call(Lahan.KONTRAKAN)]
	var t := keadaan.tingkat_berikut()
	if keadaan.proyek.is_empty() and not t.is_empty() and keadaan.kas >= keadaan.harga(t):
		return ["Suruh Pak Dirman: " + str(t["nama"]), ke.call(Lahan.dirman())]
	if keadaan.pegawai.is_empty():
		return ["Rekrut pegawai lewat Kelola (M)", Vector3.INF]
	if not keadaan.proyek.is_empty():
		return ["%s jadi %s" % [keadaan.nama_proyek(), keadaan.kapan_jadi()], Vector3.INF]
	if keadaan.permintaan() > keadaan.kapasitas():
		return ["Busnya kepenuhan. Tambah bus lewat Kelola (M)", Vector3.INF]
	if not t.is_empty():
		return ["Kumpulkan %s buat %s" % [DataGame.rupiah(keadaan.harga(t)), str(t["nama"]).to_lower()], Vector3.INF]
	if keadaan.halte_ke == 1:
		if keadaan.lengkap():
			return ["Halte 1 lengkap. Besok Bu Ratna datang lagi soal halte kedua", Vector3.INF]
		return ["Pasang %d fasilitas lagi, lalu buka halte kedua" % (DataGame.ambil("halte")["dekor"].size() - keadaan.dekor.size()), Vector3.INF]
	return ["Jaga kepuasan penumpang", Vector3.INF]

## Menyamakan halte, pegawai, dan papan proyek dengan keadaan sekarang.
func _segarkan() -> void:
	kota.halte.bangun(keadaan.level_halte, keadaan.dekor.filter(func(id: String) -> bool: return keadaan.level_halte >= int(keadaan.info_dekor(id)["tingkat"])), keadaan.mutu)
	dirman.position = Kota.di(Lahan.dirman().x, Lahan.dirman().y, 0.15)
	kota.bengkel.position = dirman.position
	kota.halte.atur_pegawai(keadaan.pegawai_bertahan())
	lalin.atur_bus(keadaan.armada)
	kota.halte.tandai_proyek("" if keadaan.proyek.is_empty() else "SEDANG DIBANGUN\n%s\nJadi %s" % [keadaan.nama_proyek(), keadaan.kapan_jadi()])
	_tampilkan_tamu()
	# Halte yang berubah tidak boleh mengurung pemain di dalam dinding baru.
	if not Lahan.bisa_diinjak(posisi, kota.halte.halangan):
		posisi = Lahan.ke_halte(Vector2(1650, 840))
		raka.position = Kota.di(posisi.x, posisi.y, Lahan.tinggi(posisi))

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

func _belanja(toko: String) -> void:
	var t: Dictionary = DataGame.ambil("toko")[toko]
	var semula := keadaan.tokoh
	var tanpa_hp := keadaan.kamera_hp() == 0
	await hud.toko(DataGame.teks(t["judul"]), t["barang"], keadaan)
	if keadaan.tokoh != semula:
		var baru := Orang.pemain(keadaan.tokoh)
		baru.transform = raka.transform
		raka.queue_free()
		raka = baru
		benda.add_child(raka)
		hud.potret_pemain(keadaan.tokoh)
	if tanpa_hp and keadaan.kamera_hp() > 0:
		hud.toast("Punya HP! Tekan H untuk buka IGRAM.")

# ---------- HP dan IGRAM ----------

func _buka_hp() -> void:
	if hud.sibuk() or _celaka or _kursi >= 0:
		return
	if keadaan.kamera_hp() == 0:
		hud.toast("Belum punya HP. Beli di Toko HP Sinyal, dekat zebra cross.")
		return
	hud.memotret = await hud.igram(keadaan)
	_simpan()

## Yang terlihat di foto, paling menarik di depan.
func _tanda_foto() -> Array:
	var h := []
	var di_halte := _ke_peron(Lahan.ke_halte(posisi)) < 6
	for t: Array in [["tamu", di_halte and not tamu.hadir.is_empty()], ["merch", int(keadaan.tokoh["kaus"]) > 0], ["hujan", jalanan.hujan > 0.3], ["malam", keadaan.menit > 18.5 * 60], ["bus", di_halte and lalin.bus_di_halte() != 0], ["halte", di_halte], ["jalan", true]]:
		if t[1]:
			h.append(t[0])
	return h

func _jepret() -> void:
	var tanda := _tanda_foto()
	hud.memotret = false
	hud.visible = false
	await get_tree().process_frame
	var gambar := Image.create(8, 8, false, Image.FORMAT_RGB8)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var layar := get_viewport().get_texture().get_image()
		gambar = layar.get_region(Rect2i(Hud.kotak_foto(layar.get_size())))
		gambar.resize(384, 384, Image.INTERPOLATE_LANCZOS)
	hud.visible = true
	suara.main("ambil")
	var sebut := {"tamu": tamu.hadir[0]} if "tamu" in tanda else {}
	var teks := await hud.unggah(gambar, keadaan.igram.caption.bind(tanda, sebut, _acak))
	if teks == "":
		return
	if gambar.save_jpg(Igram.jalur_foto(keadaan.igram.id_baru()), 0.85) != OK:
		hud.toast("Fotonya gagal disimpan. Cek ruang penyimpanan.")
		return
	keadaan.igram.unggah(keadaan, tanda, teks, sebut, _acak)
	hud.toast("Terunggah! Tunggu komentar masuk.")
	_simpan()

func _duduk_di(i: int) -> void:
	_kursi = i
	posisi = Lahan.MEJA[i] + Lahan.KURSI
	raka.position = Kota.di(posisi.x, posisi.y, 0.15)
	raka.rotation.y = PI
	raka.duduk(0.5)

func _interaksi(siapa: String) -> void:
	suara.main("ambil", -12)
	match siapa:
		"leha":
			await _dialog("leha_nunggak" if keadaan.nunggak() else ("leha_lagi" if keadaan.pernah_ngopi else "leha_awal"), {"sewa": DataGame.rupiah(int(DataGame.nilai("halte", "sewa_mingguan")))})
			keadaan.pernah_ngopi = true
			await _jajan("leha")
		"warkop", "bubur", "esteh", "gorengan": await _jajan(siapa)
		"kursi0", "kursi1", "kursi2": _duduk_di(int(siapa[-1]))
		"toko_baju", "toko_sepatu", "toko_hp", "toko_merch": await _belanja(siapa.trim_prefix("toko_"))
		"dirman": await _temui_dirman()
		"kontrakan": await _kontrakan()
		"masalah": await _urus()
		"preman": await _hadapi_preman()
		"penumpang":
			await _ngobrol(_penumpang_dekat())
			return
	_segarkan()
	_simpan()

## Waktu berhenti selama mengobrol, jadi penumpangnya tidak keburu naik bus.
func _ngobrol(p: Antrean.Penumpang) -> void:
	var ke_raka := raka.position - p.gambar.global_position
	p.gambar.global_rotation.y = atan2(ke_raka.x, ke_raka.z)
	raka.rotation.y = p.gambar.global_rotation.y + PI
	p.hadap = 4.0
	var foto := PanggungTokoh.new({"model": p.model}, true)
	add_child(foto)
	var lawan := [p.nama, foto.get_texture()]
	await hud.dialog(antrean.sapaan(p), {}, lawan)
	while true:
		var tanya := antrean.pertanyaan(p)
		var i := await hud.pilih(p.nama, "Mau bilang apa?", tanya.values() + ["Udah, makasih ya."])
		if i >= tanya.size():
			break
		await hud.dialog(antrean.jawaban(p, tanya.keys()[i]), {}, lawan)
	await hud.dialog(antrean.pamitan(), {}, lawan)
	foto.queue_free()

## Bu Ratna muncul di depan manager begitu halte pertama lengkap. Ditunda = besok ia datang lagi.
func _tawarkan_halte_dua() -> void:
	suara.main("uang")
	await _ratna_bicara("ratna_rampung")
	if await hud.pilih("Halte kedua", "Halte 1 dipegang asisten dan menyetor tiap malam. Bus dan pegawainya tetap di sana.", ["Pindah ke halte kedua", "Nanti dulu"]) == 1:
		return
	keadaan.buka_halte_dua()
	posisi = Vector2(2065, 370)
	_simpan()
	# Kota dibangun ulang dengan halte pertama yang sudah jadi di sebelah barat.
	hud.add_child(TiraiMuat.layar(0.05))
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().reload_current_scene()

# ---------- Bu Ratna ----------

## Bu Ratna hanya datang kalau ada perlunya: serah terima, bangunan jadi, kepuasan turun, atau manager kecelakaan.
func _urus_ratna(delta: float) -> void:
	if ratna.visible and keadaan.sudah_mulai:  # selesai bicara: berjalan pergi lalu hilang
		var arah := Vector3(sin(ratna.rotation.y), 0, cos(ratna.rotation.y)) * 1.3 * delta
		ratna.position += arah
		ratna.langkah(arah.length(), delta)
		if ratna.position.distance_to(raka.position) > 7:
			ratna.visible = false
	if hud.memotret or _kursi >= 0:
		return
	if not keadaan.sudah_mulai:
		if posisi.distance_to(Lahan.ke_halte(Lahan.RATNA)) < 90:
			await _dialog("ratna_awal" if keadaan.halte_ke == 1 else "ratna_dua", {"modal": DataGame.rupiah(keadaan.kas), "setoran": DataGame.rupiah(keadaan.setoran)})
			keadaan.sudah_mulai = true
			ratna.rotation.y += PI
			suara.main("uang")
			_simpan()
		return
	_puas_puncak = maxf(_puas_puncak, keadaan.kepuasan)
	if keadaan.kepuasan < _puas_puncak - 10 and keadaan.sekarang() > _ratna_nanti:
		_perlu_ratna = "ratna_turun"
	if keadaan.halte_ke == 1 and keadaan.lengkap() and not _ditawari:
		_ditawari = true
		_perlu_ratna = ""
		_tawarkan_halte_dua()
	elif _perlu_ratna != "":
		var id := _perlu_ratna
		_perlu_ratna = ""
		_ratna_bicara(id)

## Berdiri di depan manager dan langsung bicara. `{jadi}` = bangunan yang baru selesai.
func _ratna_bicara(id: String) -> void:
	_puas_puncak = keadaan.kepuasan
	_ratna_nanti = keadaan.sekarang() + 180
	ratna.visible = true
	ratna.position = raka.position + Vector3(sin(raka.rotation.y), 0, cos(raka.rotation.y)) * 1.3
	ratna.rotation.y = raka.rotation.y + PI
	raka.langkah(0.0, 0.0)
	await _dialog(id, {"puas": roundi(keadaan.kepuasan), "jadi": _baru_jadi, "level": keadaan.level(), "kurang": (keadaan.kekurangan() + ["Penumpangnya nunggu kelamaan."])[0]})
	ratna.rotation.y = raka.rotation.y + PI / 2  # menyamping dulu, supaya tidak menembus manager

func _temui_dirman() -> void:
	if not keadaan.sudah_mulai:
		hud.toast("Pak Dirman: \"Bu Ratna nyariin tuh, di halte.\"")
		return
	if not keadaan.proyek.is_empty():
		await _dialog("dirman_sibuk", _info_proyek())
		return
	if keadaan.lengkap() and DataGame.ambil("halte")["dekor"].all(func(d: Dictionary) -> bool: return keadaan.pekerjaan(d["id"]).is_empty()):
		await _dialog("dirman_kosong")
		return
	await _dialog("dirman_awal" if keadaan.level_halte == 1 and keadaan.dekor.is_empty() else "dirman_nganggur")
	await hud.kelola(keadaan, 0)
	if not keadaan.proyek.is_empty():
		_segarkan()
		await _dialog("dirman_mulai", _info_proyek())

func _info_proyek() -> Dictionary:
	return {"proyek": keadaan.nama_proyek(), "kapan": keadaan.kapan_jadi()}

func _kelola(tab: int) -> void:
	if hud.sibuk() or _celaka:
		return
	if not keadaan.sudah_mulai:
		hud.toast("Temui Bu Ratna dulu di halte.")
		return
	await hud.kelola(keadaan, tab)
	_segarkan()
	_simpan()

func _kontrakan() -> void:
	var sewa := DataGame.rupiah(int(DataGame.nilai("halte", "sewa_mingguan")))
	var nunggak := keadaan.nunggak()
	var cerita := "Digembok Mpok Leha. Bayar %s, langsung dibuka." % sewa if nunggak else "Kasur, kipas, dan galon. Sewa %s per minggu, lunas sampai hari %d." % [sewa, keadaan.sewa_sampai]
	var pilihan := ["Bayar sewa seminggu"] if nunggak else ["Tidur sampai besok pagi", "Rebahan 2 jam", "Bayar sewa seminggu"]
	var i := await hud.pilih("Kontrakan", cerita, pilihan + ["Nanti dulu"])
	match pilihan[i] if i < pilihan.size() else "":
		"Tidur sampai besok pagi": await _tutup_buku()
		"Rebahan 2 jam":
			keadaan.rebahan()
			hud.toast("Bangun jam %s. Badan enteng lagi." % keadaan.jam_teks())
		"Bayar sewa seminggu":
			if keadaan.bayar_sewa():
				suara.main("uang")
				hud.toast("Sewa lunas sampai hari %d." % keadaan.sewa_sampai)
			else:
				hud.toast("Uangnya kurang." if keadaan.kas < int(DataGame.nilai("halte", "sewa_mingguan")) else "Sudah dibayar jauh ke depan. Simpan dulu uangnya.")

## Tidur, atau ketiduran jam tutup. Pagi berikutnya bangun di kontrakan; kalau nunggak, di tenda Pak Dirman.
func _tutup_buku() -> void:
	var proyek := keadaan.nama_proyek()
	var di_tenda := keadaan.nunggak()
	var l := keadaan.tidur()
	_masalah = {}
	_ditawari = false
	_jadwalkan_masalah()
	if _kursi >= 0:
		_kursi = -1
		raka.berdiri()
	posisi = Lahan.dirman() + Vector2(44, 10) if di_tenda else Lahan.KONTRAKAN + Vector2(0, 20)
	raka.position = Kota.di(posisi.x, posisi.y, Lahan.tinggi(posisi))
	_pandang = raka.position
	raka.rotation.y = 0.0
	putar = PI
	_atur_kamera(1.0)
	_susun_tamu()
	_segarkan()
	_simpan()
	var baris := [["Penumpang", str(l["penumpang"])], ["Pemasukan", DataGame.rupiah(l["masuk"])], ["Gaji pegawai", DataGame.rupiah(-l["gaji"])], ["Belanja", DataGame.rupiah(-l["keluar"])]] + ([["Setoran Halte 1", DataGame.rupiah(l["setoran"])]] if l["setoran"] > 0 else []) + [["Level kamu", str(keadaan.level())], ["Kas", DataGame.rupiah(l["kas"])], ["Kepuasan", "%d%%" % l["puas"]]]
	if proyek != "" and keadaan.proyek.is_empty():
		baris.append(["Selesai dibangun", proyek])
		_baru_jadi = proyek
		_perlu_ratna = "ratna_jadi_%d" % randi_range(1, 3)
	if keadaan.sewa_sampai - keadaan.hari <= 1:
		baris.append(["Sewa kontrakan", "Nunggak, tidur di tenda" if di_tenda else "Habis hari %d" % keadaan.sewa_sampai])
	await hud.laporan("Tutup buku hari %d" % l["hari"], baris, "Lanjut hari %d" % keadaan.hari)
	kota.set_jam(keadaan.menit / 60.0)

# ---------- Masalah di halte ----------

func _jadwalkan_masalah() -> void:
	var j: Array = DataGame.ambil("halte")["masalah"]["jeda_menit"]
	_masalah_nanti = keadaan.sekarang() + _acak.randf_range(j[0], j[1])

## Pegawai yang tugasnya cocok sering membereskan sendiri. Sisanya menunggu manager sampai batas waktu.
func _urus_masalah() -> void:
	_seru.visible = not _masalah.is_empty()
	if not keadaan.sudah_mulai:
		_jadwalkan_masalah()
		return
	var d: Dictionary = DataGame.ambil("halte")["masalah"]
	if not _masalah.is_empty():
		var t: Vector2 = _masalah["titik"]
		_seru.position = Kota.di(t.x, t.y, Lahan.tinggi(t) + 1.9 + sin(keadaan.menit * 3) * 0.08)
		if keadaan.sekarang() > float(_masalah["batas"]):
			hud.toast("%s dibiarkan. Penumpang kesal." % _masalah["judul"])
			keadaan.ubah_puas(float(d["puas_dibiarkan"]))
			suara.main("jelek", -10)
			_masalah = {}
			_jadwalkan_masalah()
		return
	if keadaan.sekarang() < _masalah_nanti or keadaan.menit > 20.5 * 60:
		return
	var m: Dictionary = (d["daftar"] as Array).pick_random()
	var ahli := keadaan.bintang(m["jabatan"])
	_jadwalkan_masalah()
	if ahli > 0 and _acak.randf() < 0.5 + ahli * 0.08:
		var p: Dictionary = keadaan.pegawai.filter(func(x: Dictionary) -> bool: return x["jabatan"] == m["jabatan"])[0]
		hud.toast("%s: beres sama %s." % [m["judul"], p["nama"]])
		keadaan.ubah_puas(2)
		return
	_masalah = m.duplicate()
	_masalah["batas"] = keadaan.sekarang() + float(d["batas_menit"])
	_masalah["titik"] = Lahan.ke_halte(Vector2(_acak.randf_range(700, 1080), 850))
	suara.main("jelek", -14)
	hud.toast("Ada masalah di halte: %s." % m["judul"])

func _urus() -> void:
	var opsi: Array = _masalah["opsi"]
	var i := await hud.pilih(_masalah["judul"], _masalah["cerita"], opsi.map(func(o: Array) -> String: return str(o[0]) + ("  (%s)" % DataGame.rupiah(int(o[2])) if o[2] > 0 else "")) + ["Nanti dulu"])
	if i >= opsi.size():
		return
	var o: Array = opsi[i]
	keadaan.bayar(int(o[2]))
	keadaan.ubah_puas(float(o[1]))
	if _masalah["jabatan"] == "cleaning" and o[1] > 0:
		keadaan.kebersihan = minf(keadaan.kebersihan + 25, 100)
	suara.main("bagus" if o[1] > 0 else "jelek", -8)
	hud.toast("%s  Kepuasan %+d" % [o[3], int(o[1])])
	_masalah = {}
	_jadwalkan_masalah()

# ---------- Preman ----------

func _urus_preman(delta: float) -> void:
	if keadaan.cek_preman(_acak):
		suara.main("jelek", -8)
		hud.toast("Ada preman menghadang di zebra cross. Minta %s!" % DataGame.rupiah(int(keadaan.preman["minta"])))
	if keadaan.preman_bosan(_acak):
		preman.ucap("bosan_teks")
		hud.toast("Halte kosong. Preman bosan lalu pergi. Pegawai dan penumpang mulai balik.")
	kota.halte.atur_pegawai(keadaan.pegawai_bertahan())
	preman.maju(delta, keadaan, preman.to_local(raka.position))

func _hadapi_preman() -> void:
	var minta := int(keadaan.preman["minta"])
	var ditolak: bool = keadaan.preman["ditolak"]
	var cerita := "\"Gue masih di sini, Bang. %s, baru gue cabut.\" Pegawai mulai kabur, penumpang nggak berani antre." if ditolak else "\"Uang keamanan, Bang. %s aja. Kalau nggak, gue tungguin nih halte.\""
	var opsi := ["bayar"]
	var teks := ["Bayar %s" % DataGame.rupiah(minta)]
	if keadaan.bintang("security") > 0:
		opsi.append("usir")
		teks.append("Suruh security mengusir  (peluang %d%%)" % roundi(keadaan.peluang_usir() * 100))
	if not ditolak:
		opsi.append("tolak")
		teks.append("Tolak")
	var i := await hud.pilih("Preman", cerita % DataGame.rupiah(minta), teks + ["Nanti dulu"])
	match opsi[i] if i < opsi.size() else "":
		"bayar":
			if keadaan.bayar_preman(_acak):
				suara.main("uang")
				preman.ucap("pergi_teks")
				hud.toast("Preman pergi bawa %s." % DataGame.rupiah(minta))
			else:
				hud.toast("Uangnya kurang.")
		"usir":
			if keadaan.usir_preman(_acak):
				suara.main("bagus", -8)
				preman.ucap("usir_teks")
				jalanan.sekali(raka, "penumpang_sorak", 0.0)  # penumpang di sekitar manager bersorak
				hud.toast("Security berhasil mengusir preman. Penumpang tepuk tangan!")
			else:
				suara.main("jelek", -8)
				hud.toast("Security kalah gertak. Premannya malah nongkrong.")
		"tolak":
			keadaan.tolak_preman()
			hud.toast("Preman nongkrong di halte. Pegawai dan penumpang satu-satu pergi.")

# ---------- Tamu Istimewa ----------

## shortcut: jadwal tidak ikut disimpan, jadi memuat ulang di hari yang sama mengundi ulang; simpan kalau tamu mulai memberi uang.
func _susun_tamu() -> void:
	tamu.susun(keadaan.level_halte, _acak)
	while not tamu.jadwal.is_empty() and float(tamu.jadwal[0]["menit"]) < keadaan.menit:
		tamu.jadwal.pop_front()
	_tampilkan_tamu()

func _tampilkan_tamu() -> void:
	var dasar := int(keadaan.tingkat()["penumpang"])
	keadaan.pengali_tamu = tamu.pengali()
	antrean.tamu = tamu.hadir.map(func(i: int) -> String: return tamu.nama([i]))
	var di_jalan := 4 if Kota.ringan() else 8  # yang sedang berjalan ke dan dari halte
	antrean.atur_jumlah(tamu.penumpang(dasar) + di_jalan, dasar + di_jalan, int(keadaan.menunggu))
	var kini := str(keadaan.level_halte, tamu.hadir)
	if kini == _tamu_kini:
		return
	_tamu_kini = kini
	for o in _tamu_tampil:
		o.queue_free()
	_tamu_tampil.clear()
	_tamu_jalan.clear()
	for i in tamu.hadir.size():
		var o := Orang.new(DataGame.ambil("tamu")["tokoh"][tamu.hadir[i]]["model"], "ngobrol")
		o.position = Antrean.titik(Antrean.pintu(tamu.sisi) + Vector2((i - 2) * 0.5, 0))
		o.rotation.y = PI if Antrean.ke_bus(tamu.sisi) > 0 else 0.0
		antrean.add_child(o)
		_tamu_tampil.append(o)
		_tamu_jalan.append([o, (i + (4 if tamu.sisi == -1 else 1)) % RUTE_TAMU.size(), 1.1, 0.0])

## Yang datang naik bus besar berkeliling peron; kalau halte baru punya bus kecil, tamunya di trotoar bersama penumpang.
func _rute_tamu() -> Array[Vector2]:
	if absi(tamu.sisi) == 1:
		return RUTE_TAMU
	var r: Array[Vector2] = []
	for t: Vector2 in [Vector2(-1.5, 1.5), Vector2(3, 1.5), Vector2(7.5, 1.5), Vector2(7.5, 2.3), Vector2(3, 2.3), Vector2(-1.5, 2.3)]:
		r.append(Antrean.pintu(tamu.sisi) + Vector2(t.x, -t.y * Antrean.ke_bus(tamu.sisi)))
	return r

func _urus_tamu(delta: float) -> void:
	# Tamu berkeliling peron dan berhenti menyapa penumpang terdekat. Waktunya pulang: semua berjalan ke pintu dan menunggu bus.
	var pulang := tamu.waktunya_pulang(keadaan.menit)
	var pintu: Array[Vector2] = [Antrean.pintu(tamu.sisi) + Vector2(0.9, 0)]
	var siap := true
	for r: Array in _tamu_jalan:
		var o: Orang = r[0]
		if pulang:
			r[1] = 0
			r[3] = 0.0
			Halte.keliling(r, delta, pintu)
			siap = siap and Vector2(o.position.x, o.position.z).distance_to(pintu[0]) < 0.3
			continue
		Halte.keliling(r, delta, _rute_tamu())
		if r[3] > 0:
			var teman := antrean.terdekat(o.position, o.rotation.y, 4.0)
			if teman:
				teman.gambar.rotation.y = lerp_angle(teman.gambar.rotation.y, atan2(o.position.x - teman.gambar.position.x, o.position.z - teman.gambar.position.z), minf(delta * 14, 1))
				o.rotation.y = lerp_angle(o.rotation.y, atan2(teman.gambar.position.x - o.position.x, teman.gambar.position.z - o.position.z), minf(delta * 9, 1))
	if pulang and siap and (lalin.bus_di_halte() == tamu.sisi or not tamu.sisi in antrean._dilayani()):
		hud.toast("%s naik bus lagi. Halte kembali biasa." % tamu.nama(tamu.hadir))
		tamu.hadir.clear()
		_tampilkan_tamu()
	var siapa := tamu.menunggu_bus(keadaan.menit)
	if not siapa.is_empty() and lalin.bus_di_halte() != 0:
		tamu.sisi = lalin.bus_di_halte()
		tamu.turun(keadaan.menit)
		_tampilkan_tamu()
		suara.main("uang")
		hud.toast("%s turun dari bus di halte. Penumpang %dx lipat dan semuanya senang!" % [tamu.nama(siapa), tamu.pengali()])

func _game_cp() -> void:
	if hud.sibuk():
		return
	await hud.game_cp(keadaan, _perintah_cp)
	if tamu.hadir.is_empty() and tamu.jadwal.is_empty():
		_susun_tamu()
	_segarkan()
	_simpan()

func _perintah_cp(apa: String) -> void:
	match apa:
		"satu": tamu.panggil([_acak.randi() % tamu.semua().size()], keadaan.menit)
		"semua": tamu.panggil(tamu.semua(), keadaan.menit)
		"jam": keadaan.jalankan(60)
		"rampung":
			keadaan.sudah_mulai = true
			keadaan.proyek = {}
			keadaan.level_halte = DataGame.ambil("halte")["tingkat"].size()
			keadaan.dekor = DataGame.ambil("halte")["dekor"].map(func(d: Dictionary) -> String: return d["id"])
		"mutu":
			for id: String in keadaan.dekor:
				keadaan.mutu[id] = Keadaan.MUTU_MAKS
		"preman": keadaan.preman_nanti = 0
		"hujan":
			_hujan_tuju = 0.0 if _hujan_tuju > 0 else 1.0
			_hujan_ganti = 120.0
