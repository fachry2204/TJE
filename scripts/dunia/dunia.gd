extends Node3D
## Adegan utama: gerak manager, kamera, tokoh, masalah di halte, dan alur hari.
## Logika tetap memakai peta 2D dalam piksel (`posisi`); tampilan 3D mengikutinya.

const LAJU := 190.0  ## lari; jalan biasa sekitar separuhnya, lihat Hud.arah_jalan
const JARAK_KAMERA := 4.8

var keadaan: Keadaan
var tamu := Tamu.new()
var pejalan := Pejalan.new()
var antrean: Dictionary = {}  ## id halte: Antrean
var _tunda: Dictionary = {}  ## id halte: detik yang belum dijalankan; halte yang jauh dihitung bergiliran supaya ringan
var _dekat_halte := "utara"  ## halte terdekat dari pemain, yang angkanya tampil di layar
var _halangan: Array[Rect2] = []
var _sudah_diajak: Dictionary = {}  ## nama tokoh: kapan terakhir menambah rating sosial
var preman := Preman.new()
var _tamu_tampil: Array[Orang] = []
var _tamu_jalan: Array = []  ## keliling tiap tamu, bentuknya sama dengan Halte._patroli
## Dua sisi peron saja, supaya selalu dekat pintu bus saat pulang.
static var RUTE_TAMU: Array[Vector2] = Halte.KELILING.slice(1, 7)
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
var _papan_jeda := 0.0
var _toast_jeda := 0.0
var _kursi := -1  ## kursi warkop yang diduduki, -1 = berdiri
var _kunjungan := ""  ## yang sedang dijalani Bu Ratna, lihat Keadaan.kunjungan_berikut()
var _chat_nanti := 0.0  ## detik sampai kabar berikutnya, supaya tidak menutup toast sebelumnya
var _puas_puncak := 0.0
var _ratna_nanti := 0.0  ## paling cepat menegur soal kepuasan lagi
var _level_lama := 1
var _celaka := false  ## dari tertabrak sampai selesai diomeli Pak Dirman
## Masalah yang menunggu diurus, ditambah "batas" dalam menit sejak hari 0. Kosong = aman.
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
var rombongan := Rombongan.new(["ratna", "pengawal1", "pengawal2"])
var arak := Rombongan.new()  ## Tamu Istimewa yang sedang jalan kaki ke halte berikutnya
var dirman := Orang.new("dirman", "", Orang.DUDUK_KURSI, 0.5)

## Kota dibangun sebelum _ready di sini, jadi simpanannya harus sudah terbaca.
func _enter_tree() -> void:
	var lama := Simpanan.muat()
	keadaan = Keadaan.new() if Simpanan.mulai_baru or lama == null else lama
	if Simpanan.mulai_baru and not Simpanan.tokoh_baru.is_empty():
		keadaan.tokoh = Simpanan.tokoh_baru
	Simpanan.mulai_baru = false
	DataGame.pemain = {"pemain": keadaan.tokoh["nama"], "sapa": DataGame.ambil("tokoh")["kelamin"][keadaan.tokoh["kelamin"]][2]}
	Lahan.kedua = false

func _ready() -> void:
	get_tree().auto_accept_quit = false
	raka = Orang.pemain(keadaan.tokoh)
	_igram_sampai = keadaan.sekarang()
	hud.potret_pemain(keadaan.tokoh)
	lalin.buka = keadaan.buka()
	_jam_jalan()
	lalin.siapkan(benda, keadaan.armada, keadaan.arah_bus())
	lalin.marah.connect(_dimarahi)
	lalin.menabrak.connect(_tertabrak)
	for id: String in Keadaan.URUTAN:
		var an := Antrean.new(id)
		an.keadaan = keadaan
		an.lalin = lalin
		_di(id)
		an.transform = Lahan.pose()
		antrean[id] = an
		_tunda[id] = 0.0
		benda.add_child(an)
	_kembali()
	benda.add_child(preman)
	benda.add_child(pejalan)
	pejalan.siapkan(keadaan.posisi.x)
	jalanan = SuaraKota.new(lalin, kota)
	add_child(jalanan)
	jalanan.ramai_di(Kota.di(Lahan.LEHA.x, Lahan.LEHA.y, 1.5), -14)
	jalanan.ramai_di(Kota.di(3290, 70, 1.5), -15)
	jalanan.ramai_di(Kota.di(Lalin.HALTE_X, 825, 2.0), -17)
	hud.bicara.connect(suara.main.bind("tik", -20))
	_taruh(Orang.new("leha", "ngobrol"), Lahan.LEHA)
	_taruh(dirman, Lahan.dirman())
	benda.add_child(rombongan)
	benda.add_child(arak)
	if not keadaan.sudah_mulai:
		rombongan.tunggu_di("utara")
	_puas_puncak = keadaan.puas_rata()
	# Simpanan dari peta lama bisa menunjuk tempat yang sekarang bukan jalan.
	posisi = keadaan.posisi if Lahan.bisa_diinjak(keadaan.posisi, []) else Lahan.ZEBRA.get_center()
	_taruh(raka, posisi)
	_level_lama = keadaan.level
	if posisi.y < 600:  # dari trotoar utara, pandangan dibuka ke jalan dan halte
		putar = PI
		raka.rotation.y = 0.0
	_seru.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_seru.no_depth_test = true
	benda.add_child(_seru)
	_atur_kamera(1.0)
	hud.keluar.connect(_ke_menu)
	hud.minta_cp.connect(_game_cp)
	hud.minta_hp.connect(_buka_hp)
	AudioServer.set_bus_volume_db(0, linear_to_db(keadaan.suara))
	kota.set_jam(keadaan.menit / 60.0)
	_acak.randomize()
	_masalah = keadaan.masalah
	_masalah_nanti = keadaan.masalah_nanti
	if _masalah_nanti < 0:
		_jadwalkan_masalah()
	_segarkan()
	_susun_tamu()
	for id: String in keadaan.buka():
		_isi_antrean(id, true)
	_kembali()
	if Kota.ringan():
		add_child(TiraiMuat.new(self))
	if Simpanan.cadangan:
		hud.toast("Simpanan rusak. Cadangan terakhir berhasil dimuat.")
	elif not keadaan.sudah_mulai:
		hud.toast("Geser kiri untuk jalan, geser kanan untuk kamera. Ikuti panah ke Bu Ratna." if OS.has_feature("mobile")
			else "WASD untuk jalan, Q/E untuk kamera. Ikuti panah ke Bu Ratna.")

func _taruh(n: Node3D, p: Vector2) -> void:
	n.position = Kota.di(p.x, p.y, Lahan.tinggi(p))
	benda.add_child(n)

func _notification(apa: int) -> void:
	if apa == NOTIFICATION_WM_CLOSE_REQUEST:
		if _simpan():
			get_tree().quit()
	elif apa == NOTIFICATION_APPLICATION_PAUSED:
		_simpan()
	elif apa == NOTIFICATION_WM_GO_BACK_REQUEST and hud:
		hud.jeda()

func _simpan() -> bool:
	if keadaan == null:
		return false
	keadaan.posisi = posisi
	keadaan.masalah = _masalah
	keadaan.masalah_nanti = _masalah_nanti
	if not Simpanan.simpan(keadaan):
		if hud:
			hud.toast("Gagal menyimpan. Cek ruang penyimpanan.")

		return false
	return true

func _exit_tree() -> void:
	get_tree().auto_accept_quit = true

func _ke_menu() -> void:
	if not _simpan():
		hud._tutup()
		await hud.laporan("Gagal menyimpan", [["Ruang penyimpanan", "Cek lalu coba lagi"]], "Kembali")
		return
	get_tree().change_scene_to_file("res://scenes/ui/menu.tscn")

## Semua yang dipanggil setelah ini membaca halte `id`. Wajib ditutup dengan _kembali().
func _di(id: String) -> void:
	keadaan.di(id)
	Lahan.kedua = id == "utama2"

func _kembali() -> void:
	_di(_dekat_halte)
	Lahan.kedua = false

## Jarak dalam meter dari titik peta ke halte `id`; 0 = di dalamnya.
static func jarak_halte(id: String, p: Vector2) -> float:
	var q := (Lahan.CERMIN - p if id == "utama2" else p) / Lahan.METER
	if Keadaan.utama(id):
		return q.distance_to(q.clamp(Vector2(Halte.X0, Halte.Z0), Vector2(Halte.X1, Halte.Z1)))
	var t := Antrean.pintu(2 if id == "utara" else -2)
	return q.distance_to(q.clamp(t + Vector2(-2.3, -1.0), t + Vector2(6.4, 1.0)))

# ---------- Putaran utama ----------

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_toast_jeda -= delta
	_guncang = move_toward(_guncang, 0.0, delta * 26.0)
	kamera.h_offset = randf_range(-1, 1) * _guncang * 0.02
	kamera.v_offset = randf_range(-1, 1) * _guncang * 0.02
	_urus_hujan(delta)
	jalanan.perbarui(delta, raka.position + Vector3(0, 1.5, 0), fmod(keadaan.menit / 60.0, 24.0))
	var kini: String = keadaan.buka().reduce(func(a: String, b: String) -> String: return b if jarak_halte(b, posisi) < jarak_halte(a, posisi) else a)
	if kini != _dekat_halte:
		_dekat_halte = kini
		_kembali()
	jalanan.dekat = kini
	_jam_jalan()
	_papan_jeda -= delta
	if _papan_jeda < 0:
		_papan_jeda = 0.5
		for w: PapanLed in get_tree().get_nodes_in_group("papan_led"):
			if w.global_position.distance_to(raka.position) < 30:
				w.segarkan(lalin.jadwal(w.di), keadaan.menit, keadaan.hari, jalanan.hujan > 0)
	jalanan.pusat = Kota.di(Lahan.CERMIN.x - Halte.TENGAH * Lahan.METER if kini == "utama2" else Halte.TENGAH * Lahan.METER, 827, 4) if Keadaan.utama(kini) else Kota.di(Antrean.pintu(2 if kini == "utara" else -2).x * Lahan.METER, 390 if kini == "utara" else 1260, 3)
	# Musik latar mengalah kalau musik halte terdengar, supaya dua lagu tidak bertabrakan.
	var musik := jarak_halte(kini, posisi) if keadaan.hidup("musik") else INF
	# Selama Tamu Istimewa di halte, lagunya sendiri yang diputar, punya musik halte atau tidak.
	# Terdengar dari trotoar sekitarnya, dan ikut berjalan waktu mereka pindah halte.
	var jarak_tamu := INF if tamu.hadir.is_empty() else maxf(posisi.distance_to(arak.p) / Lahan.METER - 5, 0) if tamu.jalan else jarak_halte(tamu.di, posisi)
	var lagu_tamu := jarak_tamu < SuaraKota.JANGKAU_TAMU
	var ada_musik := jalanan.putar_lagu(delta, jarak_tamu if lagu_tamu else musik, jarak_halte(kini, posisi), "musik_tamu" if lagu_tamu else "musik_halte")
	kota.kontrakan.maju(delta, posisi)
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
	var jadi := keadaan.cek_semua_proyek()
	if not jadi.is_empty():
		suara.main("uang")
		hud.toast("%s selesai!" % ", ".join(jadi.map(func(j: Array) -> String: return j[0])))
		_kabari_ratna(jadi)
		_segarkan()
		_simpan()
	if keadaan.level > _level_lama:
		_level_lama = keadaan.level
		suara.main("bagus", -6)
		hud.toast("Naik ke Level %d!" % keadaan.level)
	_urus_rusak()
	kota.set_jam(keadaan.menit / 60.0)
	_urus_macet()
	var menyeberang: Array[Vector2] = []
	for id: String in keadaan.buka():
		_di(id)
		for p in (kota.halte[id] as Halte).pramusapa:
			menyeberang.append(Vector2(p.gambar.global_position.x, p.gambar.global_position.z) * Lahan.METER)
		menyeberang.append_array(antrean[id].menyeberang())
	_kembali()
	menyeberang.append_array(rombongan.menyeberang())
	menyeberang.append_array(arak.menyeberang())
	if preman.gambar.visible:
		menyeberang.append(Vector2(preman.gambar.global_position.x, preman.gambar.global_position.z) * Lahan.METER)
	lalin.maju(delta, posisi, menyeberang)
	if _celaka:
		return
	pejalan.maju(delta, posisi, kamera.position, jalanan.hujan)
	_urus_antrean(delta)
	_urus_tamu(delta)
	_urus_ratna(delta)
	if hud.sibuk():
		return
	_urus_masalah()
	_urus_preman(delta)
	_jalan(hud.arah_jalan().rotated(-putar), delta)
	Kerumunan.maju(get_tree().get_nodes_in_group("berdiri"), raka.position, delta)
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
	hud.atur_antrean(keadaan.buka().map(func(id: String) -> Array: return [keadaan.nama_tempat(id), keadaan.tempat[id]["menunggu"], antrean[id].hitung_suasana(), id == _dekat_halte]))
	hud.atur_berita(_kejadian())
	hud.atur_tombol(dekat != "")
	if dekat != "" and hud.interaksi_ditekan():
		_interaksi(dekat)

## Yang orangnya bisa terlihat dihitung tiap gambar supaya jalannya mulus; yang lain bergiliran tiap tiga gambar.
func _jam_jalan() -> void:
	lalin.jam = fmod(keadaan.menit / 60.0, 24.0)
	lalin.libur = (keadaan.hari - 1) % 7 >= 5 or keadaan.faktor_libur() != 1.0

func _urus_antrean(delta: float) -> void:
	var buka := keadaan.buka()
	for i in buka.size():
		var id: String = buka[i]
		var an: Antrean = antrean[id]
		_tunda[id] += delta
		if id != _dekat_halte and not an.orang.any(func(p: Antrean.Penumpang) -> bool: return p.gambar.visible and p.gambar.global_position.distance_squared_to(raka.position) < 1300) and (Engine.get_process_frames() + i) % 3 != 0:
			continue
		var lama: float = _tunda[id]
		_tunda[id] = 0.0
		_di(id)
		_isi_antrean(id)
		an.porsi = 1.0 / buka.size()
		an.macet = lalin.macet
		an.banjir = lalin.banjir
		var bus := {-2: lalin.bus_berhenti(-2)}
		for s: int in an.baris:
			bus[s] = lalin.bus_berhenti(s, id)
		an.maju(lama, bus, an.to_local(raka.position), keadaan, jalanan.hujan)
		for p in (kota.halte[id] as Halte).pramusapa:
			p.maju(lama, an)
		if keadaan.sudah_mulai:
			keadaan.ubah_puas(an.puas)
		an.puas = 0.0
	_kembali()

## Orang yang tampil di halte ini. Di browser dan HP, halte yang jauh cukup diwakili beberapa orang.
func _isi_antrean(id: String, langsung := false) -> void:
	_di(id)
	var di_jalan := 4 if Kota.ringan() else 8  # yang sedang berjalan ke dan dari halte
	var ada_tamu := tamu.ada_di(id)
	var dasar := 1 if Kota.ringan() and id != _dekat_halte and not ada_tamu else int(keadaan.tingkat()["penumpang"])
	var jumlah := (tamu.penumpang(dasar) if ada_tamu else dasar) + di_jalan
	if langsung:
		antrean[id].atur_jumlah(jumlah, dasar + di_jalan, int(keadaan.menunggu))
	else:
		antrean[id].sesuaikan(jumlah, dasar + di_jalan)

## Semua yang sedang terjadi, untuk tulisan berjalan di atas layar. Hilang sendiri begitu kejadiannya selesai.
func _kejadian() -> Array[String]:
	var h: Array[String] = []
	if keadaan.belum_dibaca() > 0:
		h.append("CHAT BARU dari kantor pusat, buka HP (H)")
	if not tamu.hadir.is_empty():
		h.append("TAMU ISTIMEWA: %s sedang %s %s" % [tamu.nama(tamu.hadir), "jalan kaki ke" if tamu.jalan else "di", keadaan.nama_tempat(tamu.di)])
	elif not tamu.menunggu_bus(keadaan.menit).is_empty():
		h.append("TAMU ISTIMEWA: %s sedang di jalan, datang naik bus berikutnya" % tamu.nama(tamu.menunggu_bus(keadaan.menit)))
	if not keadaan.preman.is_empty():
		h.append("PREMAN menghadang di zebra cross, minta %s" % DataGame.rupiah(int(keadaan.preman["minta"])))
	if lalin.banjir:
		h.append("BANJIR di depan kampus, jalan tidak bisa dilewati")
	if lalin.macet:
		h.append("MACET jam kerja, bus terlambat")
	if jalanan.hujan > 0.25:
		h.append("HUJAN %s, penumpang cari tempat teduh" % ("DERAS" if jalanan.hujan > 0.7 else "turun"))
	if not _masalah.is_empty():
		h.append("MASALAH: %s di %s" % [_masalah["judul"], keadaan.nama_tempat(_masalah["di"])])
	for x: Dictionary in keadaan.rusak:
		h.append("RUSAK: %s%s, %s" % [x["judul"], "" if x["di"] == "" else " di " + keadaan.nama_tempat(x["di"]), "sedang diperbaiki" if float(x["sampai"]) > 0 else "panggil montir lewat HP"])
	if keadaan.nunggak():
		h.append("SEWA kontrakan menunggak")
	return h

## Bus mogok, ban bocor, lampu korslet. Beres sendiri kalau montirnya sudah dibayar lewat HP.
func _urus_rusak() -> void:
	var baru := keadaan.cek_rusak(_acak)
	if not baru.is_empty():
		suara.main("jelek", -8)
		hud.toast("%s! Perbaiki lewat HP, menu Keuangan." % baru["judul"])
		_segarkan()
	var beres := keadaan.cek_perbaikan()
	if not beres.is_empty():
		suara.main("bagus", -8)
		hud.toast("Sudah diperbaiki: %s" % ", ".join(beres))
		_segarkan()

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
	var macet: bool = not lalin.libur and (DataGame.ambil("jalanan")["macet"]["jam"] as Array).any(func(j: Array) -> bool: return jam >= j[0] and jam < j[1])
	if macet and not lalin.macet:
		hud.toast("Jam %s kerja, jalan mulai macet. Bus bakal telat." % ("berangkat" if jam < 12 else "pulang"))
	var banjir := _banjir > (0.25 if lalin.banjir else 0.5)
	if banjir != lalin.banjir:
		hud.toast("Banjir di depan kampus! Mobil nggak bisa lewat, macet parah." if banjir else "Banjir surut. Jalan depan kampus sudah bisa dilewati.")
	lalin.macet = macet
	lalin.banjir = banjir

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
	var terjepit := not Lahan.bisa_diinjak(awal, _halangan)
	for sumbu: Vector2 in [Vector2(gerak.x, 0), Vector2(0, gerak.y)]:
		var tuju := posisi + sumbu
		if not terjepit and Lahan.terjal(posisi, tuju):
			continue
		if lalin.di_titik(tuju) and not lalin.di_titik(posisi):
			continue
		if Lahan.bisa_diinjak(tuju, _halangan) or (terjepit and Lahan.bisa_diinjak(tuju, [])):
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
	var t := Ucapan.new((DataGame.ambil("jalanan")["teriak"][k.jenis] as Array).pick_random(), Color("ffd23c"))
	t.position.y = 3.6 if k.jenis == "bus" else 2.3
	k.gambar.add_child(t)
	if not kamera.is_position_in_frustum(t.global_position):  # sopirnya di luar layar
		hud.toast("%s: \"%s\"" % [{"motor": "Pengendara motor", "mobil": "Sopir mobil", "bus": "Sopir bus"}[k.jenis], t.teks])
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
	_celaka = false
	await _dialog("ratna_celaka")

# ---------- Tokoh dan alur ----------

func _yang_dekat() -> String:
	if _kursi >= 0:
		return "warkop"
	var calon := {"leha": Lahan.LEHA}
	if keadaan.nunggak():
		calon["kontrakan"] = Lahan.KONTRAKAN
	if Lahan.tenda_ada():
		calon["dirman"] = Lahan.dirman()
	calon.merge(Lahan.JAJAN)
	var ruang := Lahan.di_ruang(posisi)
	if ruang not in ["", "kontrakan"]:
		return "toko_" + ruang
	if ruang == "kontrakan":
		return ruang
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
	if p:
		var d := Antrean.jarak_hadap(raka.position, raka.rotation.y, p.gambar.global_position)
		if d < jarak:
			jarak = d
			hasil = "penumpang"
	var j := pejalan.terdekat(raka.position, raka.rotation.y)
	if j and Antrean.jarak_hadap(raka.position, raka.rotation.y, j.gambar.position) < jarak:
		return "pejalan"
	return hasil

## Hanya halte terdekat yang antreannya bisa diajak bicara.
func _penumpang_dekat() -> Antrean.Penumpang:
	var an: Antrean = antrean[_dekat_halte]
	return an.terdekat(an.to_local(raka.position), raka.rotation.y - an.rotation.y)

func _petunjuk(dekat: String) -> String:
	match dekat:
		"dirman": return "Ngobrol sama Pak Dirman"
		"leha": return "Ngobrol sama Mpok Leha"
		"warkop": return "Pesan makan atau minum" + ("  (jalan untuk berdiri)" if _kursi >= 0 else "")
		"bubur", "esteh", "gorengan": return "Beli " + str(DataGame.ambil("makanan")["penjual"][dekat]["judul"]).to_lower()
		"kontrakan": return "Buka gembok: bayar sewa dulu" if keadaan.nunggak() else "Tidur sampai pagi" if keadaan.boleh_tidur() else "Istirahat • Tidur mulai 21.00"
		"masalah": return "Urus: " + str(_masalah["judul"])
		"penumpang": return "Ngobrol sama penumpang"
		"pejalan": return "Ngobrol"
		"preman": return "Hadapi preman"
	if dekat.begins_with("toko_"):
		return "Belanja di " + DataGame.teks(DataGame.ambil("toko")[dekat.trim_prefix("toko_")]["judul"])
	return "Duduk" if dekat.begins_with("kursi") else ""

## Satu hal yang paling perlu dikerjakan sekarang: [tulisan, titik panah].
func _target() -> Array:
	var ke := func(p: Vector2) -> Vector3: return Kota.di(p.x, p.y, Lahan.tinggi(p) + 2.1)
	if not keadaan.sudah_mulai:
		return ["Temui Bu Ratna di tiang bus stop", ke.call(Lahan.RATNA)]
	if not keadaan.preman.is_empty():
		return ["Preman nongkrong. Penumpang takut lewat!" if keadaan.preman["ditolak"] else "Preman minta %s di zebra cross" % DataGame.rupiah(int(keadaan.preman["minta"])), ke.call(Preman.titik())]
	if not _masalah.is_empty():
		return ["%s: %s" % [keadaan.nama_tempat(_masalah["di"]), _masalah["judul"]], ke.call(_masalah["titik"])]
	if rombongan.menunggu:
		return ["Bu Ratna nunggu di %s" % keadaan.nama_tempat(_kunjungan.get_slice("/", 1)), ke.call(rombongan.p)]
	if keadaan.nunggak():
		return ["Sewa nunggak. Bayar di kontrakan", ke.call(Lahan.KONTRAKAN)]
	if keadaan.menit >= 20.5 * 60:
		return ["Sudah malam. Pulang ke kontrakan", ke.call(Lahan.KONTRAKAN)]
	if keadaan.rusak.any(func(x: Dictionary) -> bool: return float(x["sampai"]) == 0):
		return ["Ada yang rusak. Panggil montir lewat HP", Vector3.INF]
	for id: String in keadaan.buka():
		_di(id)
		var kosong := keadaan.kapasitas() == 0
		_kembali()
		if kosong:
			return ["Beli bus buat %s lewat HP, menu Armada" % keadaan.nama_tempat(id), Vector3.INF]
	var s := keadaan.saran()
	if not s.is_empty():
		var t: Dictionary = s[1]
		_di(s[0])
		var nama: String = "Bangun " + keadaan.nama_tempat() if keadaan.level_halte == 0 else "%s: %s" % [keadaan.nama_tempat(), str(t["nama"]).to_lower()]
		var harga := keadaan.harga(t)
		var kerja := "" if keadaan.proyek.is_empty() else "%s: %s jadi %s" % [keadaan.nama_tempat(), keadaan.nama_proyek(), keadaan.kapan_jadi()]
		_kembali()
		if kerja != "":
			return [kerja, Vector3.INF]
		if keadaan.kas >= harga:
			return [nama, ke.call(Lahan.dirman())] if Lahan.tenda_ada() else [nama + ". Chat Pak Dirman", Vector3.INF]
		if keadaan.tiap(func() -> bool: return keadaan.pegawai.is_empty()).all(func(x: bool) -> bool: return x):
			return ["Rekrut pegawai lewat HP", Vector3.INF]
		return ["Kumpulkan %s buat %s" % [DataGame.rupiah(harga), nama.to_lower()], Vector3.INF]
	for id: String in keadaan.buka():
		_di(id)
		var penuh := keadaan.permintaan() > keadaan.kapasitas()
		_kembali()
		if penuh:
			return ["Bus di %s kepenuhan. Tambah lewat HP" % keadaan.nama_tempat(id), Vector3.INF]
	return ["Naikkan fasilitas sampai Lv %d" % Keadaan.MUTU_MAKS, Vector3.INF]

## Menyamakan halte, pegawai, bus, dan papan proyek dengan keadaan sekarang.
func _segarkan() -> void:
	for id: String in Keadaan.URUTAN:
		_di(id)
		var h: Halte = kota.halte[id]
		h.bangun(maxi(keadaan.level_halte, int(Keadaan.utama(id))), keadaan.dekor.filter(func(d: String) -> bool: return keadaan.level_halte >= int(keadaan.info_dekor(d)["tingkat"])), keadaan.mutu)
		h.atur_pegawai(keadaan.pegawai_bertahan())
		h.tandai_proyek("" if keadaan.proyek.is_empty() else "SEDANG DIBANGUN\n%s\nJadi %s" % [keadaan.nama_proyek(), keadaan.kapan_jadi()])
	_kembali()
	_halangan = kota.halangan()
	Lahan.digembok = keadaan.nunggak()
	dirman.position = Kota.di(Lahan.dirman().x, Lahan.dirman().y, 0.15)
	kota.bengkel.position = dirman.position
	Lahan.bahan_ada = not keadaan.bangunan_lengkap()
	kota.bahan_bangunan.visible = Lahan.bahan_ada
	dirman.visible = Lahan.tenda_ada()
	kota.tenda.visible = dirman.visible
	lalin.buka = keadaan.buka()
	lalin.atur_bus(keadaan.armada, keadaan.arah_bus())
	# Halte yang berubah tidak boleh mengurung pemain di dalam dinding baru.
	if not Lahan.bisa_diinjak(posisi, _halangan):
		posisi = Vector2(1650, 840)
		raka.position = Kota.di(posisi.x, posisi.y, Lahan.tinggi(posisi))

## Omongan Bu Ratna selalu tercatat juga di chat.
func _dialog(id: String, tambahan: Dictionary = {}) -> void:
	if id.begins_with("ratna"):
		keadaan.kirim_chat("ratna", id, tambahan, false)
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
	var hp_lama := keadaan.level_hp()
	await hud.toko(DataGame.teks(t["judul"]), t["barang"], keadaan)
	if keadaan.tokoh != semula:
		var baru := Orang.pemain(keadaan.tokoh)
		baru.transform = raka.transform
		raka.queue_free()
		raka = baru
		benda.add_child(raka)
		hud.potret_pemain(keadaan.tokoh)
	if keadaan.level_hp() > hp_lama:
		hud.toast("HP baru! Kameranya lebih bagus, foto IGRAM lebih banyak disukai.")

# ---------- HP dan IGRAM ----------

## `menu` = halaman yang langsung dibuka; kosong = layar depan HP.
func _buka_hp(menu := "") -> void:
	if hud.sibuk() or _celaka or _kursi >= 0:
		return
	if not keadaan.sudah_mulai:
		hud.toast("Temui Bu Ratna dulu di tiang bus stop.")
		return
	var apa := await hud.hp(keadaan, menu)
	_kembali()
	_segarkan()
	_simpan()
	match apa:
		"foto": hud.memotret = true
		"cp": _game_cp()
		"keluar": _ke_menu()

## Yang terlihat di foto, paling menarik di depan.
func _tanda_foto() -> Array:
	var h := []
	var di_halte := jarak_halte(_dekat_halte, posisi) < 6
	for t: Array in [["tamu", di_halte and tamu.ada_di(_dekat_halte)], ["merch", int(keadaan.tokoh["kaus"]) > 0], ["hujan", jalanan.hujan > 0.3], ["malam", keadaan.menit > 18.5 * 60], ["bus", di_halte and not lalin.bus_di_halte().is_empty()], ["halte", di_halte], ["jalan", true]]:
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
	if gambar.save_jpg(keadaan.igram.jalur_foto(keadaan.igram.id_baru()), 0.85) != OK:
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
	if siapa in ["leha", "dirman"]:
		_tambah_rating(siapa)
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
		"pejalan":
			await _ngobrol_pejalan(pejalan.terdekat(raka.position, raka.rotation.y))
			return
	_segarkan()
	_simpan()

## Tiap orang yang diajak bicara menambah rating sosial. Tokoh tetap dihitung lagi setelah dua jam.
func _tambah_rating(nama := "") -> void:
	if nama != "":
		if keadaan.sekarang() - float(_sudah_diajak.get(nama, -INF)) < 120:
			return
		_sudah_diajak[nama] = keadaan.sekarang()
	keadaan.ngobrol()
	hud.toast("Rating sosial naik jadi %s bintang" % String.num(keadaan.rating(), 1))

func _hadapkan(o: Orang) -> void:
	var ke_raka := raka.position - o.global_position
	o.global_rotation.y = atan2(ke_raka.x, ke_raka.z)
	raka.rotation.y = o.global_rotation.y + PI

func _ngobrol_pejalan(o: Pejalan.Orangnya) -> void:
	_hadapkan(o.gambar)
	o.gambar.langkah(0.0, 0.1)
	var foto := PanggungTokoh.new({"model": o.model}, true)
	add_child(foto)
	await hud.dialog(Pejalan.obrolan(o.model), {}, [{"kantor": "Pegawai kantor", "mahasiswa": "Mahasiswa", "bocah": "Bocah", "ojol": "Tukang ojek", "fans": "Penggemar", "sd": "Anak SD", "smp": "Anak SMP", "sma": "Anak SMA"}.get(o.model.rstrip("0123456789"), "Warga"), foto.get_texture()])
	foto.queue_free()
	if not o.diajak:
		o.diajak = true
		_tambah_rating()

## Waktu berhenti selama mengobrol, jadi penumpangnya tidak keburu naik bus.
func _ngobrol(p: Antrean.Penumpang) -> void:
	var an: Antrean = antrean[_dekat_halte]
	_hadapkan(p.gambar)
	p.hadap = 4.0
	var foto := PanggungTokoh.new({"model": p.model}, true)
	add_child(foto)
	var lawan := [p.nama, foto.get_texture()]
	await hud.dialog(an.sapaan(p), {}, lawan)
	while true:
		var tanya := an.pertanyaan(p)
		var i := await hud.pilih(p.nama, "Mau bilang apa?", tanya.values() + ["Udah, makasih ya."])
		if i >= tanya.size():
			break
		await hud.dialog(an.jawaban(p, tanya.keys()[i]), {}, lawan)
	await hud.dialog(an.pamitan(), {}, lawan)
	foto.queue_free()
	if not p.diajak:
		p.diajak = true
		_tambah_rating()

# ---------- Bu Ratna ----------

## Sehari-hari lewat chat di HP. Datang sendiri hanya waktu halte baru mulai dibangun dan waktu satu halte selesai semua.
## Darurat (kecelakaan, kepuasan jatuh) langsung muncul dialognya.
func _urus_ratna(delta: float) -> void:
	rombongan.maju(delta, posisi, lalin)
	if hud.memotret or _kursi >= 0:
		return
	if rombongan.menunggu and posisi.distance_to(rombongan.p) < 90:
		raka.langkah(0.0, 0.0)
		rombongan.menunggu = false
		if keadaan.sudah_mulai:
			await _dialog("ratna_" + _kunjungan.get_slice("/", 0), {"tempat": keadaan.nama_tempat(_kunjungan.get_slice("/", 1))})
			_selesai_kunjungan()
		else:
			await _dialog("ratna_awal", {"modal": DataGame.rupiah(keadaan.kas)})
			keadaan.sudah_mulai = true
			suara.main("uang")
			_tambah_rating("ratna")
			_chat_nanti = 4.0
		rombongan.pulang()
		_simpan()
		return
	if not keadaan.sudah_mulai:
		return
	var puas := keadaan.puas_rata()
	_puas_puncak = maxf(_puas_puncak, puas)
	if puas < _puas_puncak - 10 and keadaan.sekarang() > _ratna_nanti:
		_puas_puncak = puas
		_ratna_nanti = keadaan.sekarang() + 180
		var isi := {"puas": roundi(puas), "kurang": (keadaan.kekurangan() + ["Penumpangnya nunggu kelamaan."])[0]}
		if puas < 25:
			await _dialog("ratna_turun", isi)
		else:
			_kabar_ratna("ratna_turun", isi)
		return
	_chat_nanti -= delta
	if _chat_nanti > 0:
		return
	if keadaan.kirim_misi():
		_kabar_ratna()
	elif _kunjungan == "" and not rombongan.visible and keadaan.kunjungan_berikut() != "":
		_kunjungan = keadaan.kunjungan_berikut()
		var id := _kunjungan.get_slice("/", 1)
		rombongan.datang(id, posisi)
		_kabar_ratna("ratna_otw", {"tempat": keadaan.nama_tempat(id)})

func _selesai_kunjungan() -> void:
	keadaan.kunjungan.append(_kunjungan)
	_kunjungan = ""

## Pesan baru di HP; `id` kosong = pesannya sudah dikirim.
func _kabar_ratna(id := "", isi := {}) -> void:
	if id != "":
		keadaan.kirim_chat("ratna", id, isi)
	_chat_nanti = 4.0
	suara.main("ambil", -6)
	hud.toast("Chat baru dari Bu Ratna. Buka HP (H).")

## Yang dikabari hanya bangunan atau halte baru, bukan tiap fasilitas.
func _kabari_ratna(jadi: Array) -> void:
	_chat_nanti = 4.0
	for j: Array in jadi:
		if j[1] in ["halte", "tingkat"]:
			keadaan.kirim_chat("ratna", "ratna_halte" if j[1] == "halte" else "ratna_jadi_%d" % randi_range(1, 3), {"puas": roundi(keadaan.puas_rata()), "jadi": j[0], "level": keadaan.level, "banyak": keadaan.buka().size()})

func _temui_dirman() -> void:
	if not keadaan.sudah_mulai:
		hud.toast("Pak Dirman: \"Bu Ratna nyariin tuh, di halte.\"")
		return
	var kerja := func() -> Array: return keadaan.URUTAN.filter(func(id: String) -> bool: return not keadaan.tempat[id]["proyek"].is_empty())
	var dulu: Array = kerja.call()
	if not dulu.is_empty():
		_di(dulu[0])
		var info := keadaan.info_kerja()
		_kembali()
		await _dialog("dirman_sibuk", info)
	elif keadaan.saran().is_empty() and keadaan.tiap(func() -> bool: return keadaan.jenis()["dekor"].all(func(d: Dictionary) -> bool: return keadaan.pekerjaan(d["id"]).is_empty())).all(func(x: bool) -> bool: return x):
		await _dialog("dirman_kosong")
		return
	else:
		await _dialog("dirman_awal" if keadaan.level == 1 and keadaan.xp < 5 else "dirman_nganggur")
	await hud.hp(keadaan, "bangunan")
	_segarkan()
	var baru: Array = kerja.call().filter(func(id: String) -> bool: return not id in dulu)
	if not baru.is_empty():
		_di(baru[0])
		var info := keadaan.info_kerja()
		_kembali()
		await _dialog("dirman_mulai", info)

func _kontrakan() -> void:
	var sewa := DataGame.rupiah(int(DataGame.nilai("halte", "sewa_mingguan")))
	var nunggak := keadaan.nunggak()
	var cerita := "Digembok Mpok Leha. Bayar %s, langsung dibuka." % sewa if nunggak else "Kasur, kipas, dan galon. Sewa %s per minggu, lunas sampai hari %d." % [sewa, keadaan.sewa_sampai]
	var pilihan := ["Bayar sewa seminggu"]
	if not nunggak:
		if keadaan.boleh_tidur():
			pilihan.push_front("Tidur sampai besok pagi")
		else:
			cerita += "\nBisa tidur mulai pukul 21.00. Sekarang %s." % keadaan.jam_teks()
			if not keadaan.sudah_rebahan:
				pilihan.push_front("Rebahan sampai 21.00" if keadaan.menit > 19 * 60 else "Rebahan 2 jam")
	var i := await hud.pilih("Kontrakan", cerita, pilihan + ["Nanti dulu"])
	match pilihan[i] if i < pilihan.size() else "":
		"Tidur sampai besok pagi": await _tutup_buku()
		"Rebahan 2 jam", "Rebahan sampai 21.00":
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
	if not keadaan.boleh_tidur():
		return
	var di_tenda := keadaan.hari + 1 > keadaan.sewa_sampai
	if not _masalah.is_empty():
		_di(_masalah["di"])
		keadaan.ubah_puas(float(DataGame.nilai("halte", "masalah/puas_dibiarkan")))
		_kembali()
	keadaan.selesai_malam.clear()
	var l := keadaan.tidur()
	if _kunjungan != "":  # tidak sempat ditemui: kabarnya lewat chat
		_kabar_ratna("ratna_" + _kunjungan.get_slice("/", 0), {"tempat": keadaan.nama_tempat(_kunjungan.get_slice("/", 1))})
		_selesai_kunjungan()
	rombongan.hilang()
	_masalah = {}
	_jadwalkan_masalah()
	if _kursi >= 0:
		_kursi = -1
		raka.berdiri()
	posisi = Lahan.dirman() + Vector2(44, 10) if di_tenda else Lahan.KASUR
	raka.position = Kota.di(posisi.x, posisi.y, Lahan.tinggi(posisi))
	_pandang = raka.position
	raka.rotation.y = 0.0
	putar = PI
	_atur_kamera(1.0)
	_segarkan()
	_susun_tamu()
	_simpan()
	_level_lama = keadaan.level
	var baris := [["Penumpang", str(l["penumpang"])], ["Pemasukan", DataGame.rupiah(l["masuk"])]]
	for n: String in l["biaya"]:
		if l["biaya"][n] > 0:
			baris.append([n, DataGame.rupiah(-l["biaya"][n])])
	baris.append_array([["Belanja", DataGame.rupiah(-l["keluar"])], ["Sisa kas", DataGame.rupiah(l["kas"])], ["Level", "%d  (%d%%)" % [keadaan.level, int(keadaan.xp)]]])
	if not keadaan.selesai_malam.is_empty():
		baris.append(["Selesai dibangun", ", ".join(keadaan.selesai_malam.map(func(j: Array) -> String: return j[0]))])
		_kabari_ratna(keadaan.selesai_malam)
	if keadaan.sewa_sampai - keadaan.hari <= 1:
		baris.append(["Sewa kontrakan", "Nunggak, tidur di dekat proyek" if di_tenda else "Habis hari %d" % keadaan.sewa_sampai])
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
			_di(_masalah["di"])
			keadaan.ubah_puas(float(d["puas_dibiarkan"]))
			_kembali()
			suara.main("jelek", -10)
			_masalah = {}
			_jadwalkan_masalah()
		return
	if keadaan.sekarang() < _masalah_nanti or keadaan.menit > 20.5 * 60:
		return
	var m: Dictionary = (d["daftar"] as Array).pick_random()
	var di: String = keadaan.buka().pick_random()
	_di(di)
	var ahli := keadaan.bintang(m["jabatan"])
	_jadwalkan_masalah()
	if ahli > 0 and _acak.randf() < 0.5 + ahli * 0.08:
		var p: Dictionary = keadaan.pegawai.filter(func(x: Dictionary) -> bool: return x["jabatan"] == m["jabatan"])[0]
		hud.toast("%s di %s: beres sama %s." % [m["judul"], keadaan.nama_tempat(), p["nama"]])
		keadaan.ubah_puas(2)
		_kembali()
		return
	_masalah = m.duplicate()
	_masalah["batas"] = keadaan.sekarang() + float(d["batas_menit"])
	_masalah["di"] = di
	_masalah["titik"] = Lahan.ke_halte(Vector2(_acak.randf_range(700, 1080), 850)) if Keadaan.utama(di) else Vector2(Antrean.pintu(2).x * Lahan.METER + _acak.randf_range(-60, 200), 372 if di == "utara" else 1282)
	_kembali()
	suara.main("jelek", -14)
	hud.toast("Ada masalah di %s: %s." % [keadaan.nama_tempat(di), m["judul"]])

func _urus() -> void:
	var opsi: Array = _masalah["opsi"]
	var i := await hud.pilih(_masalah["judul"], _masalah["cerita"], opsi.map(func(o: Array) -> String: return str(o[0]) + ("  (%s)" % DataGame.rupiah(int(o[2])) if o[2] > 0 else "")) + ["Nanti dulu"])
	if i >= opsi.size():
		return
	var o: Array = opsi[i]
	keadaan.bayar(int(o[2]))
	_di(_masalah["di"])
	keadaan.ubah_puas(float(o[1]))
	if _masalah["jabatan"] == "cleaning" and o[1] > 0:
		keadaan.kebersihan = minf(keadaan.kebersihan + 25, 100)
	_kembali()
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
	for id: String in keadaan.buka():
		_di(id)
		kota.halte[id].atur_pegawai(keadaan.pegawai_bertahan())
	_kembali()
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
	tamu.susun(keadaan.tahap_tertinggi(), _acak)
	while not tamu.jadwal.is_empty() and float(tamu.jadwal[0]["menit"]) < keadaan.menit:
		tamu.jadwal.pop_front()
	_tampilkan_tamu()

## Halte yang sedang didatangi tamu ramai dan senang; yang lain biasa.
func _ramaikan() -> void:
	for id: String in Keadaan.URUTAN:
		var di_sini := tamu.ada_di(id)
		keadaan.tempat[id]["pengali"] = tamu.pengali() if di_sini else 1
		antrean[id].tamu = tamu.hadir.map(func(i: int) -> String: return tamu.nama([i])) if di_sini else []

func _tampilkan_tamu() -> void:
	_ramaikan()
	arak.hilang()
	for o in _tamu_tampil:
		o.queue_free()
	_tamu_tampil.clear()
	_tamu_jalan.clear()
	if tamu.hadir.is_empty():
		return
	_di(tamu.di)
	for i in tamu.hadir.size():
		var o := Orang.new(DataGame.ambil("tamu")["tokoh"][tamu.hadir[i]]["model"], "ngobrol")
		o.position = Antrean.titik(Antrean.pintu(tamu.sisi) + Vector2((i - 2) * 0.5, 0))
		o.rotation.y = PI if Antrean.ke_bus(tamu.sisi) > 0 else 0.0
		antrean[tamu.di].add_child(o)
		_tamu_tampil.append(o)
		_tamu_jalan.append([o, (i + (4 if tamu.sisi == -1 else 1)) % RUTE_TAMU.size(), 1.1, 0.0])
	_kembali()

## Yang datang naik bus besar berkeliling peron; kalau halte baru punya bus kecil, tamunya di trotoar bersama penumpang.
func _rute_tamu() -> Array[Vector2]:
	if absi(tamu.sisi) == 1:
		return RUTE_TAMU
	var r: Array[Vector2] = []
	for t: Vector2 in [Vector2(-1.5, 1.5), Vector2(3, 1.5), Vector2(7.5, 1.5), Vector2(7.5, 2.3), Vector2(3, 2.3), Vector2(-1.5, 2.3)]:
		r.append(Antrean.pintu(tamu.sisi) + Vector2(t.x, -t.y * Antrean.ke_bus(tamu.sisi)))
	return r

func _pindah_tamu() -> void:
	var dari := tamu.di
	tamu.pindah()
	_tamu_jalan.clear()
	arak.iringi(_tamu_tampil, Rombongan.antar(dari, tamu.di))
	_ramaikan()
	hud.toast("%s jalan kaki ke %s." % [tamu.nama(tamu.hadir), keadaan.nama_tempat(tamu.di)])

func _tamu_tiba() -> void:
	arak.hilang()
	tamu.tiba(keadaan.menit)
	_di(tamu.di)
	tamu.sisi = antrean[tamu.di]._dilayani().pick_random()
	var rute := _rute_tamu()
	for o in _tamu_tampil:
		o.reparent(antrean[tamu.di])
		var p := Vector2(o.position.x, o.position.z)
		var ke: int = range(rute.size()).reduce(func(a: int, b: int) -> int: return b if rute[b].distance_to(p) < rute[a].distance_to(p) else a)
		_tamu_jalan.append([o, (ke + _tamu_jalan.size()) % rute.size(), 1.1, 0.0])
	_kembali()
	_ramaikan()
	hud.toast("%s sampai di %s. Penumpang %dx lipat dan semuanya senang!" % [tamu.nama(tamu.hadir), keadaan.nama_tempat(tamu.di), tamu.pengali()])

func _urus_tamu(delta: float) -> void:
	if tamu.jalan:
		arak.maju(delta, posisi, lalin)
		if arak.menunggu:
			_tamu_tiba()
		return
	if tamu.waktunya_pulang(keadaan.menit) and tamu.lanjut(keadaan.menit):
		_pindah_tamu()
		return
	# Tamu berkeliling peron dan berhenti menyapa penumpang terdekat. Waktunya pulang: semua berjalan ke pintu dan menunggu bus.
	var pulang := tamu.waktunya_pulang(keadaan.menit)
	var pintu: Array[Vector2] = [Antrean.pintu(tamu.sisi) + Vector2(0.9, 0)]
	var siap := true
	var an: Antrean = antrean[tamu.di]
	_di(tamu.di)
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
			var teman := an.terdekat(o.position, o.rotation.y, 4.0)
			if teman:
				teman.gambar.rotation.y = lerp_angle(teman.gambar.rotation.y, atan2(o.position.x - teman.gambar.position.x, o.position.z - teman.gambar.position.z), minf(delta * 14, 1))
				o.rotation.y = lerp_angle(o.rotation.y, atan2(teman.gambar.position.x - o.position.x, teman.gambar.position.z - o.position.z), minf(delta * 9, 1))
	# Halte yang tidak didatangi bus: langsung pulang, daripada menunggu selamanya.
	var boleh := not lalin.bus_berhenti(tamu.sisi, tamu.di).is_empty() or not tamu.sisi in keadaan.arah_bus()
	_kembali()
	if pulang and siap and boleh:
		hud.toast("%s naik bus lagi. Halte kembali biasa." % tamu.nama(tamu.hadir))
		tamu.hadir.clear()
		_tampilkan_tamu()
	var siapa := tamu.menunggu_bus(keadaan.menit)
	var bus := lalin.bus_di_halte()
	if not siapa.is_empty() and not bus.is_empty():
		tamu.di = bus[0]
		tamu.sisi = bus[1]
		tamu.turun(keadaan.menit, keadaan.buka())
		_tampilkan_tamu()
		suara.main("uang")
		hud.toast("%s turun di %s. Penumpang %dx lipat dan semuanya senang!" % [tamu.nama(siapa), keadaan.nama_tempat(tamu.di), tamu.pengali()])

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
		"satu":
			tamu.panggil([_acak.randi() % tamu.semua().size()], keadaan.menit)
			_tampilkan_tamu()
		"semua":
			tamu.panggil(tamu.semua(), keadaan.menit)
			_tampilkan_tamu()
		"jam": keadaan.jalankan(60)
		"rampung":
			keadaan.sudah_mulai = true
			for id: String in Keadaan.URUTAN:
				keadaan.di(id)
				keadaan.proyek = {}
				keadaan.level_halte = keadaan.jenis()["tingkat"].size()
				keadaan.dekor = keadaan.jenis()["dekor"].map(func(d: Dictionary) -> String: return d["id"])
			keadaan.lewati_kunjungan()
			rombongan.hilang()
			_kunjungan = ""
		"mutu":
			for id: String in Keadaan.URUTAN:
				keadaan.di(id)
				for d: String in keadaan.dekor:
					keadaan.mutu[d] = keadaan.maks(d)
		"rusak": keadaan.bikin_rusak(["bus", "fasilitas", "halte"].pick_random(), _acak)
		"preman": keadaan.preman_nanti = 0
		"hujan":
			_hujan_tuju = 0.0 if _hujan_tuju > 0 else 1.0
			_hujan_ganti = 120.0
