extends SceneTree
## Robot yang jadi manager lewat tombol sungguhan: serah terima, bangun, rekrut, beli bus, tidur, masuk halte.
## xvfb-run godot --path . -s tests/main_otomatis.gd -- FOLDER_HASIL

var d: Node3D
var folder := ""
var _tekan: Dictionary = {}

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	folder = a[0] if a.size() else "user://"
	DataGame.jalur_cp = "user://robot_cp.json"
	Simpanan.jalur = "user://robot.json"
	DirAccess.remove_absolute(Simpanan.jalur)
	_main.call_deferred()
	create_timer(600).timeout.connect(func() -> void: _salah("kehabisan waktu"))

func _salah(apa: String) -> void:
	printerr("ROBOT GAGAL: " + apa)
	await foto("gagal")
	quit(1)

func tombol(k: Key, turun: bool) -> void:
	if _tekan.get(k, false) == turun:
		return
	_tekan[k] = turun
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = turun
	Input.parse_input_event(e)

func ketuk(k: Key) -> void:
	tombol(k, true)
	await jeda(0.05)
	tombol(k, false)
	await jeda(0.05)

func jeda(s: float) -> void:
	await create_timer(s).timeout

func foto(nama: String) -> void:
	if DisplayServer.get_name() == "headless": return  # tanpa layar: alurnya saja yang diuji
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(nama + ".png"))
	print("foto ", nama)

func ke(p: Vector2, dekat := 7.0) -> void:
	var mulai := Time.get_ticks_msec()
	d.ikut_belok = false
	d.putar = 0.0
	d.keadaan.energi = 100.0  # robot tidak jajan; energi diuji di jalankan.gd
	while d.posisi.distance_to(p) > dekat:
		var s: Vector2 = p - d.posisi
		tombol(KEY_SHIFT, s.length() > 40)
		tombol(KEY_D, s.x > 3); tombol(KEY_A, s.x < -3); tombol(KEY_S, s.y > 3); tombol(KEY_W, s.y < -3)
		await process_frame
		if Time.get_ticks_msec() - mulai > 30000:
			_salah("tersangkut di %s menuju %s" % [d.posisi, p])
			return
	for k: Key in [KEY_A, KEY_D, KEY_S, KEY_W, KEY_SHIFT]:
		tombol(k, false)
	await process_frame

func obrolan(nama_foto := "") -> void:
	await jeda(0.3)
	if nama_foto != "":
		await ketuk(KEY_F)
		await foto(nama_foto)
	while d.hud.sibuk():
		await ketuk(KEY_F if d.hud._jendela == null else KEY_ENTER)

## Menekan tombol di jendela yang terbuka.
func klik(teks: String) -> void:
	await jeda(0.15)
	for b: Button in d.hud._jendela.find_children("*", "Button", true, false):
		if b.text.begins_with(teks) and not b.disabled:
			b.pressed.emit()
			await jeda(0.15)
			return
	await _salah("tombol tidak ada: " + teks)

func ke_peron() -> void:
	await ke(Vector2(1650, 776)); await ke(Vector2(1300, 785)); await ke(Vector2(1190, 787)); await ke(Vector2(1080, 865))

func ke_rumah() -> void:
	if d.posisi.x < 1330:
		await ke(Vector2(1190, 787)); await ke(Vector2(1300, 785)); await ke(Vector2(1650, 776))
	await ke(Vector2(1650, 740)); await ke(Vector2(2060, 740)); await ke(Vector2(2060, 412)); await ke(Vector2(1570, 412)); await ke(Vector2(1570, 250))

func tidur() -> void:
	var hari: int = d.keadaan.hari
	await ketuk(KEY_F); await klik("Tidur"); await jeda(0.2); await foto("tutup_buku_%d" % hari); await obrolan()
	if d.keadaan.hari != hari + 1: await _salah("hari tidak berganti")

func _main() -> void:
	change_scene_to_file("res://scenes/ui/menu.tscn")
	await jeda(1.0); await foto("01_menu")
	current_scene._mulai(true); await jeda(1.0)
	d = current_scene
	while paused: await process_frame
	await ke(Vector2(1570, 412)); await ke(Vector2(1862, 418)); await ketuk(KEY_F); await obrolan("02_mpok_leha")
	await ke(Vector2(2060, 418)); await ke(Vector2(2060, 800)); await ke(Vector2(1995, 872))
	await ketuk(KEY_F); await obrolan("04_bu_ratna")
	if not d.keadaan.sudah_mulai: await _salah("belum serah terima")
	await ke(Vector2(1920, 885)); await foto("03_konter"); await ke(Vector2(1640, 850)); await ke(Vector2(1560, 850))
	d._masalah_nanti = 0.0; await jeda(0.2)
	if d._masalah.is_empty(): await _salah("masalah tidak muncul")
	await ke(d._masalah["titik"] + Vector2(20, 0)); await ketuk(KEY_F); await foto("05_masalah")
	var puas: float = d.keadaan.kepuasan
	await ketuk(KEY_ENTER); await jeda(0.2)
	if not d._masalah.is_empty() or d.keadaan.kepuasan <= puas: await _salah("masalah tidak beres")
	await ke(Vector2(1000, 850))
	for n in 200:
		if d._yang_dekat() == "penumpang": break
		var antre: Array = d.antrean.orang.filter(func(p: Antrean.Penumpang) -> bool: return p.keadaan == "antre" and p.jalur.is_empty())
		if antre.is_empty(): await jeda(0.3)
		else: await ke(Vector2(antre[0].gambar.position.x, antre[0].gambar.position.z) * 40, 45.0)
	await ketuk(KEY_F); await jeda(0.3)
	while d.hud._jendela == null: await ketuk(KEY_F)
	await klik("Menurut kamu"); await ketuk(KEY_F); await foto("05b_penumpang")
	while d.hud._jendela == null: await ketuk(KEY_F)
	await klik("Udah, makasih"); await obrolan()
	await ke(Vector2(1300, 850)); await ke(Vector2(1700, 850)); await ke(Vector2(1812, 850)); await ketuk(KEY_F)
	await jeda(0.3)
	while d.hud._jendela == null: await ketuk(KEY_F)
	await foto("06_kelola"); await klik("Suruh bangun")
	var selesai: float = d.keadaan.proyek["selesai"]
	await klik("Percepat"); await foto("06b_percepat"); await klik("Tutup"); await obrolan()
	if d.keadaan.proyek["selesai"] >= selesai: await _salah("lembur tidak mempercepat")
	if d.keadaan.proyek.is_empty(): await _salah("proyek tidak jalan")
	await ketuk(KEY_M)
	await klik("Pegawai")
	for n in 2: await klik("Rekrut")
	await klik("Berhentikan"); await foto("07_pegawai")
	await klik("Bus"); await klik("Beli Rp4"); await klik("Tutup")
	if d.keadaan.pegawai.size() != 1 or d.keadaan.armada.size() != 3 or d.lalin.lajur[2].filter(func(v: Lalin.Kendaraan) -> bool: return v.jenis == "bus").size() != 2: await _salah("pegawai atau bus tidak cocok")
	await ke_rumah(); await foto("08_kontrakan"); await tidur()
	if d.keadaan.level_halte != 2: await _salah("peron belum jadi")
	d.keadaan.kas += 200000000  # robot dibayari supaya semua tingkat sempat dilihat
	while not d.keadaan.tingkat_berikut().is_empty():
		if d.keadaan.nunggak():
			await ketuk(KEY_F); await klik("Bayar sewa")
		if d.keadaan.proyek.is_empty():
			await ketuk(KEY_M); await klik("Suruh bangun"); await klik("Tutup")
		await tidur()
		if d.keadaan.hari > 30: await _salah("halte tidak selesai-selesai")
		await jeda(0.2)
	for id: String in ["bangku", "tanaman", "poster", "kipas", "mesin", "cctv", "sampah", "pemandu", "air", "wifi", "kanopi", "musik", "makanan", "gate"]:
		d.keadaan.dekor.append(id)
	d._segarkan()
	d.keadaan.pegawai.append_array([{"nama": "Uji", "jabatan": "security", "bintang": 1, "gaji": 0}, {"nama": "Uji2", "jabatan": "cleaning", "bintang": 1, "gaji": 0}])
	d._segarkan()
	var rute: Array = Halte.KELILING + Pramusapa.KELILING
	for i in rute.size() - 1:
		for t in 20:
			var q: Vector2 = (rute[i] as Vector2).lerp(rute[i + 1], t / 20.0) * Lahan.METER
			if i != Halte.KELILING.size() - 1 and not Lahan.bisa_diinjak(q, d.kota.halte.halangan): await _salah("rute keliling menabrak di %s" % q)
	var asal: Array = d.kota.halte._patroli.map(func(r: Array) -> Vector3: return r[0].position)
	await jeda(8.0)
	for i in asal.size():
		if d.kota.halte._patroli[i][0].position.distance_to(asal[i]) < 1.0: await _salah("petugas tidak keliling")
	if asal.size() < 2: await _salah("tidak ada yang keliling")
	d.keadaan.pegawai.pop_back(); d.keadaan.pegawai.pop_back(); d._segarkan()
	d.keadaan.menit = 9 * 60.0
	d._masalah_nanti = 1e9
	await ke(Vector2(1570, 412)); await ke(Vector2(2060, 412)); await ke(Vector2(2060, 740)); await ke_peron()
	if Lahan.tinggi(d.posisi) != Halte.LANTAI or absf(d.raka.position.y - Halte.LANTAI) > 0.1: await _salah("tidak di atas peron")
	await foto("09_dalam_halte")
	d.keadaan.preman_nanti = 0.0
	for n in 200:
		if d.preman.sudah_sampai(): break
		await jeda(0.3)
	await ke(Preman.titik() + Vector2(30, 0)); await ketuk(KEY_F); await foto("09_preman"); await klik("Tolak")
	if not d.keadaan.preman.get("ditolak", false): await _salah("preman tidak bisa ditolak")
	var kas_preman: int = d.keadaan.kas
	await ketuk(KEY_F); await klik("Bayar Rp")
	if not d.keadaan.preman.is_empty() or d.keadaan.kas >= kas_preman: await _salah("preman tidak bisa dibayar")
	var asli: Array = d.keadaan.pegawai
	d.keadaan.pegawai = [{"nama": "Uji", "jabatan": "security", "bintang": 9, "gaji": 0}]
	d.keadaan.preman_nanti = 0.0
	for n in 200:
		if d.preman.sudah_sampai(): break
		await jeda(0.3)
	for n in 20:
		if d.keadaan.preman.is_empty(): break
		await ketuk(KEY_F); await klik("Suruh security")
	if not d.raka.get_children().any(func(a: Node) -> bool: return a is AudioStreamPlayer3D and a.playing): await _salah("penumpang tidak bersorak waktu preman diusir")
	d.keadaan.pegawai = asli
	d._perintah_cp("semua")
	for n in 300:
		if not d.tamu.hadir.is_empty(): break
		await jeda(0.3)
	if d._tamu_jalan.size() != 5: await _salah("tamu tidak turun")
	var mula: Array = d._tamu_jalan.map(func(r: Array) -> Vector3: return r[0].position)
	await jeda(10.0); await foto("09_tamu")
	for i in 5:
		if d._tamu_jalan[i][0].position.distance_to(mula[i]) < 1.0: await _salah("tamu tidak keliling")
	if d.antrean.hitung_suasana()["marah"] > 0: await _salah("masih ada yang marah waktu tamu datang")
	d.tamu._pulang = 0.0
	for n in 300:
		if d.tamu.hadir.is_empty(): break
		await jeda(0.3)
	if not d._tamu_tampil.is_empty(): await _salah("tamu tidak pulang")
	for w: Array in [[12, "siang"], [17.5, "sore"], [20, "malam"]]:
		d.keadaan.menit = w[0] * 60.0
		await jeda(0.5); await foto("10_" + w[1])
	d.keadaan.menit = 1319.5  # ketiduran di halte: bangun di kontrakan
	await jeda(1.0); await obrolan()
	if d.posisi.distance_to(Lahan.KONTRAKAN) > 40 and not d.keadaan.nunggak(): await _salah("tidak pulang ke kontrakan")
	d.hud.jeda(); await jeda(0.2); d.hud.keluar.emit(); await jeda(0.6); await foto("11_menu_lanjut")
	var k := Simpanan.muat()
	if k == null or k.level_halte != 7 or k.dekor.size() != 14: await _salah("simpanan tidak cocok")
	print("ROBOT TAMAT. hari: %d, kas: %s" % [k.hari, DataGame.rupiah(k.kas)])
	quit()
