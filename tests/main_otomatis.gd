extends SceneTree
## Robot yang jadi manager lewat tombol sungguhan: serah terima, bangun, rekrut, beli bus, tidur, masuk halte.
## xvfb-run godot --path . -s tests/main_otomatis.gd -- FOLDER_HASIL satu|dua
## "satu" = awal permainan sampai semua bangunan jadi, "dua" = empat halte yang sudah lengkap. Bisa dijalankan bersamaan.

var d: Node3D
var folder := ""
var _tekan: Dictionary = {}

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	folder = a[0] if a.size() else "user://"
	var bagian := a[1] if a.size() > 1 else "satu"
	DataGame.jalur_cp = "user://robot_cp_%s.json" % bagian
	Simpanan.jalur = "user://robot_%s.json" % bagian
	DirAccess.remove_absolute(Simpanan.jalur)
	(_satu if bagian == "satu" else _dua).call_deferred()
	create_timer(600).timeout.connect(func() -> void: _salah("kehabisan waktu"))

func _salah(apa: String) -> void:
	printerr("ROBOT GAGAL: " + apa)
	await foto("gagal")
	await selesai(1)

func selesai(kode := 0) -> void:
	if current_scene:
		current_scene.queue_free()
	await process_frame
	await process_frame
	quit(kode)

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
		if d.hud.sibuk():  # Bu Ratna datang sendiri
			for k: Key in [KEY_A, KEY_D, KEY_S, KEY_W, KEY_SHIFT]: tombol(k, false)
			await obrolan()
			mulai = Time.get_ticks_msec()
		var s: Vector2 = p - d.posisi
		tombol(KEY_SHIFT, s.length() > 40)
		tombol(KEY_D, s.x > 3); tombol(KEY_A, s.x < -3); tombol(KEY_S, s.y > 3); tombol(KEY_W, s.y < -3)
		Input.flush_buffered_events()  # jangan lanjut satu langkah lagi dengan tombol frame sebelumnya
		await process_frame
		if Time.get_ticks_msec() - mulai > 30000:
			var q: Vector2 = d.posisi + (p - d.posisi).limit_length(4)
			var blok: Array = d._halangan.filter(func(r: Rect2) -> bool: return r.has_point(q))
			await _salah("tersangkut di %s menuju %s, pijakan %s, terjal %s, kendaraan %s, halangan %s, FPS %d" % [d.posisi, p, Lahan.bisa_diinjak(q, []), Lahan.terjal(d.posisi, q), d.lalin.di_titik(q) != null, blok, Engine.get_frames_per_second()])
			return
	for k: Key in [KEY_A, KEY_D, KEY_S, KEY_W, KEY_SHIFT]:
		tombol(k, false)
	Input.flush_buffered_events()
	await process_frame

func obrolan(nama_foto := "") -> void:
	await jeda(0.3)
	if nama_foto != "":
		await ketuk(KEY_F)
		await foto(nama_foto)
	while is_instance_valid(d) and d.hud.sibuk():  # pindah halte membangun Dunia baru
		await ketuk(KEY_F if d.hud._jendela == null else KEY_ENTER)

## Menekan tombol di jendela yang terbuka.
func klik(teks: String) -> void:
	await jeda(0.15)
	if d.hud._jendela == null:
		await _salah("tidak ada jendela untuk tombol %s, hari %d, dekat: %s, dialog: %s" % [teks, d.keadaan.hari, d._yang_dekat(), d.hud._dialog_aktif])
		return
	for b: Button in d.hud._jendela.find_children("*", "Button", true, false):
		if b.text.begins_with(teks) and not b.disabled:
			b.pressed.emit()
			await jeda(0.15)
			return
	await _salah("tombol tidak ada: %s, yang ada: %s" % [teks, d.hud._jendela.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)])

func hadapi_preman() -> void:
	await jeda(0.3); await obrolan()
	while d.hud._jendela == null and not d.keadaan.preman.is_empty(): await ketuk(KEY_F)

func ke_peron() -> void:
	await ke(Vector2(1650, 776))
	await ke(Vector2(1300, 785))
	await ke(Vector2(1190, 787))
	await ke(Vector2(1090, 787), 6.0)
	await ke(Vector2(1080, 865))

func turun_peron() -> void:
	await ke(Vector2(1085, 787), 6.0)
	await ke(Vector2(1190, 787))
	await ke(Vector2(1300, 785))
	await ke(Vector2(1300, 774))
	await ke(Vector2(1650, 774))

func ke_rumah() -> void:
	if d.posisi.x < 1330:
		await turun_peron()
	await ke(Vector2(1650, 740)); await ke(Vector2(2060, 740)); await ke(Vector2(2060, 350)); await ke(Vector2(1570, 350)); await ke(Vector2(1575, -120)); await ke(Vector2(1610, -140)); await ke(Vector2(1610, -220)); await ke(Vector2(1560, -290))

func tidur() -> void:
	var hari: int = d.keadaan.hari
	d.keadaan._lewati(21 * 60)
	if d.keadaan.sewa_sampai <= hari:
		await ketuk(KEY_F); await klik("Bayar sewa")
		if d.keadaan.sewa_sampai <= hari:
			await _salah("kontrakan belum dibayar sebelum habis")
			return
	await ketuk(KEY_F); await klik("Tidur"); await jeda(0.2); await foto("tutup_buku_%d" % hari); await obrolan(); await jeda(0.2)
	if d.hud.sibuk(): await foto("ratna_jadi_%d" % hari)
	await obrolan()
	if d.keadaan.hari != hari + 1: await _salah("hari tidak berganti")

func mulai() -> void:
	change_scene_to_file("res://scenes/ui/menu.tscn")
	await jeda(1.0); await foto("01_menu")
	current_scene._mulai(true); await jeda(1.0)
	d = current_scene
	while paused: await process_frame
	d.keadaan.rusak_nanti = 1e12

func _satu() -> void:
	await mulai()
	await ke(Vector2(1570, 282))
	await ke(Vector2(1570, 350)); await ke(Vector2(1862, 338)); await ketuk(KEY_F); await obrolan("02_mpok_leha")
	await ke(Vector2(1640, 375)); await jeda(0.3); await obrolan()
	await foto("04_bu_ratna")
	if not d.keadaan.sudah_mulai: await _salah("belum serah terima")
	d.keadaan.kepuasan += 30.0; await jeda(0.1); d.keadaan.kepuasan -= 15.0; await jeda(0.2)
	if not d.keadaan.chat.any(func(c: Dictionary) -> bool: return "kepuasan turun" in c["teks"]) and not d.hud.sibuk(): await _salah("Bu Ratna tidak menegur waktu kepuasan turun")
	await foto("04_ratna_turun"); await obrolan(); await jeda(6.0)
	d._ratna_nanti = 1e12  # selebihnya robot tidak mau diganggu soal kepuasan
	d._masalah_nanti = 0.0; await jeda(0.2)
	if d._masalah.is_empty(): await _salah("masalah tidak muncul")
	await ke(d._masalah["titik"] + Vector2(8, 0)); await ketuk(KEY_F); await foto("05_masalah")
	var puas: float = d.keadaan.kepuasan
	await ketuk(KEY_ENTER); await jeda(0.2)
	if not d._masalah.is_empty() or d.keadaan.kepuasan <= puas: await _salah("masalah tidak beres")
	for n in 200:
		if d._yang_dekat() == "penumpang": break
		var antre: Array = d.antrean["utara"].orang.filter(func(p: Antrean.Penumpang) -> bool: return p.keadaan == "antre" and p.jalur.is_empty())
		if antre.is_empty(): await jeda(0.3)
		else: await ke(Vector2(antre[0].gambar.position.x, antre[0].gambar.position.z) * 40, 45.0)
	await ketuk(KEY_F); await jeda(0.3)
	while d.hud._jendela == null: await ketuk(KEY_F)
	await klik("Menurut kamu"); await ketuk(KEY_F); await foto("05b_penumpang")
	while d.hud._jendela == null: await ketuk(KEY_F)
	var bintang: float = d.keadaan.sosial
	await klik("Udah, makasih"); await obrolan(); await jeda(0.2)
	if d.keadaan.sosial <= bintang or d.keadaan.xp <= 0: await _salah("ngobrol tidak menambah rating sosial dan level")
	await ke(Vector2(2060, 350)); await ke(Vector2(2060, 850)); await ke(Vector2(1812, 850)); await ketuk(KEY_F)
	await jeda(0.3)
	while d.hud._jendela == null: await ketuk(KEY_F)
	await foto("06_bangunan"); await klik("Bangun")
	var selesai: float = d.keadaan.proyek["selesai"]
	await klik("Percepat"); await foto("06b_percepat"); await klik("Tutup"); await obrolan()
	if d.keadaan.proyek.is_empty(): await _salah("proyek tidak jalan")
	if d.keadaan.proyek["selesai"] >= selesai: await _salah("lembur tidak mempercepat")
	await ketuk(KEY_H); await jeda(0.2); await foto("07_hp"); await klik("Pekerja")
	await klik("Rekrut"); await klik("Berhentikan"); await klik("Rekrut"); await foto("07_pekerja")
	await klik("Kembali"); await klik("Armada"); await klik("Rp4.000.000"); await foto("07_armada"); await klik("Tutup")
	if d.keadaan.pegawai.size() != 1 or d.keadaan.armada.size() != 3 or d.lalin.lajur.reduce(func(a: int, l: Array) -> int: return a + l.filter(func(v: Lalin.Kendaraan) -> bool: return v.jenis == "bus").size(), 0) != 3: await _salah("pegawai atau bus tidak cocok")
	d._perintah_cp("rusak"); await jeda(0.3)
	if d.keadaan.rusak.is_empty() or not d.hud._berita.visible: await _salah("kerusakan tidak tampil di tulisan berjalan")
	await jeda(5.0); await foto("07_berita")
	await ketuk(KEY_H); await klik("Keuangan"); await klik("Rp"); await foto("07_keuangan"); await klik("Tutup")
	d.keadaan._lewati(d.keadaan.menit + 600); await jeda(0.3)
	if not d.keadaan.rusak.is_empty(): await _salah("montir tidak selesai")
	await ke_rumah(); await foto("08_kontrakan"); await tidur()
	if d.keadaan.tempat["utara"]["level"] != 2: await _salah("paving belum jadi")
	var urut := []
	var diesel: Dictionary = d.keadaan.info_bus("diesel")
	while not d.keadaan.saran().is_empty():
		await jeda(0.3); await obrolan()
		var tuju: Array = d.keadaan.saran()
		var perlu: int = d.keadaan.buka().filter(Keadaan.utama).size()
		if d.keadaan.armada.count("diesel") < perlu and d.keadaan.kas >= int(diesel["biaya"]):
			await ketuk(KEY_H); await klik("Armada"); await klik(DataGame.rupiah(int(diesel["biaya"]))); await klik("Tutup")
			if d.keadaan.armada.count("diesel") != perlu: await _salah("bus besar belum terbeli")
		elif d.keadaan.tempat[tuju[0]]["proyek"].is_empty():
			d._di(tuju[0])
			var biaya: int = d.keadaan.harga(tuju[1])
			d._kembali()
			if d.keadaan.kas >= biaya:
				await ketuk(KEY_M); await klik(d.keadaan.nama_tempat(tuju[0]).trim_prefix("Halte ")); await klik("Bangun"); await klik("Tutup")
				if d.keadaan.tempat[tuju[0]]["proyek"].is_empty(): await _salah("tidak bisa membangun %s" % tuju[0])
		await tidur()
		for id: String in d.keadaan.buka():
			if not id in urut: urut.append(id)
		if d.keadaan.hari > 60:
			await _salah("halte tidak selesai-selesai, kas %d, tujuan %s" % [d.keadaan.kas, tuju[0]])
			return
		await jeda(0.1)
	if urut != Keadaan.URUTAN: await _salah("urutan halte salah: %s" % [urut])
	if d.keadaan.tiap(d.keadaan.kapasitas).has(0.0): await _salah("halte terbuka belum terlayani")
	d._simpan()
	var k := Simpanan.muat()
	if k == null or k.buka().size() != 4 or k.level != d.keadaan.level: await _salah("simpanan tidak cocok")
	print("ROBOT SATU TAMAT. hari: %d, level: %d, kas: %s" % [k.hari, k.level, DataGame.rupiah(k.kas)])
	await selesai()

func _dua() -> void:
	await mulai()
	d._perintah_cp("rampung"); d._ratna_nanti = 1e12; d._masalah_nanti = 1e12
	d.keadaan.kas = 200000000; d.keadaan.armada = ["byd", "byd", "kecil", "mikro"]
	d.keadaan.di("utama1")
	d.keadaan.pegawai.append_array([{"nama": "Uji", "jabatan": "security", "bintang": 1, "gaji": 0}, {"nama": "Uji2", "jabatan": "cleaning", "bintang": 1, "gaji": 0}])
	d._segarkan()
	var rute: Array = Halte.KELILING + Pramusapa.KELILING
	for i in rute.size() - 1:
		for t in 20:
			var q: Vector2 = (rute[i] as Vector2).lerp(rute[i + 1], t / 20.0) * Lahan.METER
			if i != Halte.KELILING.size() - 1 and not Lahan.bisa_diinjak(q, d._halangan): await _salah("rute keliling menabrak di %s" % q)
	for lv: int in [1, 3]:
		if lv == 3: d._perintah_cp("mutu"); d._segarkan()
		for r: Array in [Antrean.jalan_masuk(-1, 1 if lv > 1 else 0), Antrean.jalan_keluar(1), Antrean.jalan_keluar(-1)]:
			for i in r.size() - 1:
				for t in 20:
					var q: Vector2 = (r[i] as Vector2).lerp(r[i + 1], t / 20.0) * Lahan.METER
					if not Lahan.bisa_diinjak(q, d._halangan): await _salah("jalur penumpang Lv %d menabrak di %s" % [lv, q])
	var asal: Array = d.kota.halte["utama1"]._patroli.map(func(r: Array) -> Vector3: return r[0].position)
	await jeda(8.0)
	for i in asal.size():
		if d.kota.halte["utama1"]._patroli[i][0].position.distance_to(asal[i]) < 1.0: await _salah("petugas tidak keliling")
	if asal.size() < 2: await _salah("tidak ada yang keliling")
	d.keadaan.tempat["utama1"]["pegawai"].clear(); d._segarkan()
	d.keadaan.menit = 9 * 60.0
	d._masalah_nanti = 1e9
	d.keadaan.preman = {}
	d.keadaan.preman_nanti = 1e12
	await ke(Vector2(1570, 282))
	await ke(Vector2(1570, 350)); await ke(Vector2(2160, 325)); await ke(Vector2(2160, 190)); await ke(Lahan.kasir("sepatu")); await ketuk(KEY_F); await jeda(0.3)
	var kas_toko: int = d.keadaan.kas
	await klik("Beli"); await foto("12_sepatu")
	if d.hud._kas.text != DataGame.rupiah(kas_toko - 250000): await _salah("kas di layar tidak langsung berkurang")
	await klik("Udah, cukup")
	await ke(Vector2(2160, 190)); await ke(Vector2(2160, 325)); await ke(Vector2(2440, 325)); await ke(Lahan.kasir("hp")); await ketuk(KEY_F); await jeda(0.3); await klik("Beli"); await foto("12_hp"); await klik("Udah, cukup"); await ke(Vector2(2440, 190)); await ke(Vector2(2440, 325))
	await ketuk(KEY_H); await klik("IGRAM"); await klik("Buat akun"); await klik("Ambil foto"); await jeda(0.6); await foto("12_mode_foto"); await ketuk(KEY_F); await jeda(0.5)
	await foto("12_unggah"); await klik("Unggah"); await jeda(0.2)
	d.keadaan.menit += 200; await jeda(0.3)
	if d.keadaan.igram.posting.size() != 1 or d.keadaan.igram.belum_dibaca < 3: await _salah("foto atau komentar IGRAM tidak masuk")
	await ketuk(KEY_H); await klik("IGRAM"); await jeda(0.2); await klik("Balas semua"); await foto("12_igram"); await klik("Tutup")
	await ke(Vector2(2060, 350)); await ke(Vector2(2060, 740)); await ke_peron()
	if Lahan.tinggi(d.posisi) != Halte.LANTAI or absf(d.raka.position.y - Halte.LANTAI) > 0.1: await _salah("tidak di atas peron")
	await foto("09_dalam_halte")
	d.keadaan.preman_nanti = 0.0
	for n in 200:
		if d.preman.sudah_sampai(): break
		await jeda(0.3)
	await turun_peron(); await ke(Vector2(1950, 776)); await ke(Preman.titik() + Vector2(-45, 0)); await foto("09_preman_kayu"); await hadapi_preman(); await foto("09_preman"); await klik("Tolak")
	if not d.keadaan.preman.get("ditolak", false): await _salah("preman tidak bisa ditolak")
	var kas_preman: int = d.keadaan.kas
	await hadapi_preman(); await klik("Bayar Rp")
	if not d.keadaan.preman.is_empty() or d.keadaan.kas >= kas_preman: await _salah("preman tidak bisa dibayar")
	await ke(Preman.titik() + Vector2(-45, 0))
	for id: String in Keadaan.URUTAN: d.keadaan.tempat[id]["pegawai"] = [{"nama": "Uji", "jabatan": "security", "bintang": 9, "gaji": 0}]
	d.keadaan.preman_nanti = 0.0
	for n in 200:
		if d.preman.sudah_sampai(): break
		await jeda(0.3)
	for n in 20:
		if d.keadaan.preman.is_empty(): break
		await hadapi_preman()
		if not d.keadaan.preman.is_empty(): await klik("Suruh security")
	if not d.raka.get_children().any(func(a: Node) -> bool: return a is AudioStreamPlayer3D and a.playing): await _salah("penumpang tidak bersorak waktu preman diusir")
	for id: String in Keadaan.URUTAN: d.keadaan.tempat[id]["pegawai"] = []
	await ke_peron()
	d._perintah_cp("semua")
	for n in 300:
		if not d.tamu.hadir.is_empty(): break
		await jeda(0.3)
	if d._tamu_jalan.size() != 5: await _salah("tamu tidak turun")
	var mula: Array = d._tamu_jalan.map(func(r: Array) -> Vector3: return r[0].position)
	await jeda(10.0); await foto("09_tamu")
	for i in 5:
		if d._tamu_jalan[i][0].position.distance_to(mula[i]) < 1.0: await _salah("tamu tidak keliling")
	if d.antrean[d.tamu.di].hitung_suasana()["marah"] > 0: await _salah("masih ada yang marah waktu tamu datang")
	var kini: Vector2 = d.posisi
	d.posisi = Antrean.pintu(d.tamu.sisi) * Lahan.METER if d.tamu.di != "utama2" else Lahan.CERMIN - Antrean.pintu(d.tamu.sisi) * Lahan.METER
	await jeda(4.0)
	if d.jalanan._judul != "musik_tamu" or not d.jalanan._lagu.playing: await _salah("lagu tamu tidak diputar")
	d.posisi = kini
	var turun_di: String = d.tamu.di
	d.tamu._pulang = 0.0
	for n in 400:
		if d.tamu.di != turun_di and not d.tamu.jalan: break
		await jeda(0.3)
	if d.tamu.di == turun_di or d.tamu.jalan or d._tamu_jalan.size() != 5: await _salah("tamu tidak pindah halte")
	await foto("09_tamu_pindah")
	d.tamu.sisa.clear()
	d.tamu._pulang = 0.0
	for n in 300:
		if d.tamu.hadir.is_empty(): break
		await jeda(0.3)
	if not d._tamu_tampil.is_empty(): await _salah("tamu tidak pulang")
	await jeda(5.0)
	if d.jalanan._lagu.stream and d.jalanan._judul == "musik_tamu" and d.jalanan._lagu.volume_db > -50: await _salah("lagu tamu masih terdengar setelah tamu pulang")
	for w: Array in [[12, "siang"], [17.5, "sore"], [20, "malam"]]:
		d.keadaan.menit = w[0] * 60.0
		await jeda(0.5); await foto("10_" + w[1])
	await turun_peron(); await ke(Vector2(2065, 760)); await ke(Vector2(2065, 885)); await ke(Vector2(2230, 885))
	d.keadaan.tempat["utama2"]["menunggu"] = 14
	for p: Vector2 in [Vector2(2480, 879), Vector2(2830, 870), Vector2(2940, 868), Vector2(3050, 868), Vector2(3050, 790)]: await ke(p)
	if Lahan.tinggi(d.posisi) != Halte.LANTAI or absf(d.raka.position.y - Halte.LANTAI) > 0.1: await _salah("tidak di atas peron kedua")
	await foto("13_dalam_halte_dua")
	if d._dekat_halte != "utama2" or d.keadaan.aktif != "utama2": await _salah("layar tidak pindah ke halte kedua")
	var naik: float = d.keadaan.tempat["utama2"]["orang"]
	for n in 300:
		if d.keadaan.tempat["utama2"]["orang"] > naik + 1: break
		await jeda(0.3)
	if d.keadaan.tempat["utama2"]["orang"] <= naik + 1: await _salah("penumpang halte kedua tidak naik bus")
	await foto("13_naik_dua")
	if not d.jalanan._lagu.playing or d.jalanan._lagu.volume_db < -17: await _salah("musik halte tidak terdengar di dalam")
	d.jalanan.dekat = "utama1"; d.jalanan._pengumuman.stop(); d.jalanan._umumkan(d.lalin.lajur[2].filter(func(v: Lalin.Kendaraan) -> bool: return v.jenis == "bus")[0], 1, "utama1")
	if not d.jalanan._pengumuman.stream.resource_path.contains("aset/suara/umum_"): await _salah("rute tidak diumumkan")
	d.jalanan._pengumuman.stop(); d.jalanan._pengumuman.finished.emit()
	if not d.jalanan._pengumuman.stream.resource_path.ends_with("umum_halte.ogg"): await _salah("pengumuman halte tidak menyusul")
	d.jalanan._pengumuman.volume_db = 0.0
	for n in 60: d.jalanan.putar_lagu(0.05, 3.0, 3.0)
	if d.jalanan._lagu.volume_db > -50 or d.jalanan._pengumuman.volume_db > -50: await _salah("musik atau pengumuman terdengar di luar halte")
	for t: Vector3 in [Vector3(Halte.X1 - 4, 2.5, 21), Vector3(42, 2, 19.4), Vector3(42, 2, 21.7), Halte.TENGAH_ZEBRA + Vector3(0, 2, 0), Halte._balik(Vector3(42, 2, 21.7))]:
		if not d.kota.atap_dekat(t, 1.0).any(func(k: AABB) -> bool: return k.has_point(t)): await _salah("hujan tembus atap di %s" % t)
	d.hud.jeda(); await jeda(0.2); d.hud.keluar.emit(); await jeda(0.6); await foto("11_menu_lanjut")
	var k := Simpanan.muat()
	if k == null or k.buka().size() != 4 or k.tempat["utama2"]["level"] != 7: await _salah("simpanan tidak cocok")
	print("ROBOT DUA TAMAT. hari: %d, kas: %s" % [k.hari, DataGame.rupiah(k.kas)])
	await selesai()
