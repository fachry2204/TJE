extends SceneTree
## Robot yang memainkan Tahap 1 lewat tombol sungguhan, sambil mengambil tangkapan layar.
## xvfb-run godot --path . -s tests/main_otomatis.gd -- FOLDER_HASIL [ceroboh]

var d: Node3D
var folder := ""
var ceroboh := false
var gagal := false
var _tekan: Dictionary = {}

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	folder = a[0] if a.size() else "user://"
	ceroboh = "ceroboh" in a
	DataGame.jalur_cp = "user://robot_cp.json"
	Simpanan.jalur = "user://robot_%s.json" % ("ceroboh" if ceroboh else "rapi")
	DirAccess.remove_absolute(Simpanan.jalur)
	_main.call_deferred()
	create_timer(1500).timeout.connect(func() -> void: _salah("kehabisan waktu"))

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

func kerjakan(l: String) -> void:
	await ke(Vector2(1764, 875)); await ketuk(KEY_F)
	if d.kerja.alat != l: _salah("alat bukan " + l)
	await ke(Vector2(2230, 877))
	var t := Lahan.titik(l)
	for i in t.size():
		if d.keadaan.nilai[l][i] != Keadaan.BELUM: continue
		match l:
			"meteran":
				await ke(t[i] + Vector2(0, 4 if i == 0 else 0), 5)
				tombol(KEY_SPACE, true); await process_frame; await process_frame
				var arah := KEY_D if i == 0 else KEY_W
				tombol(arah, true)
				var difoto := false
				while d.kerja.selisih_meter() < (-0.04 if not ceroboh else 0.6):
					if not difoto and d.kerja.selisih_meter() > -14 and i == 0:
						difoto = true; await foto("03_meteran")
					await process_frame
				tombol(arah, false); tombol(KEY_SPACE, false); await process_frame
			"patok":
				await ke(t[i] + Vector2(-24 if i % 3 else 24, 10))
				for n in 3:
					await jeda(0.22)
					while not ceroboh and absf(d.kerja.jarum()) > 0.13: await process_frame
					if i == 3 and n == 1: await foto("04_patok")
					while not ceroboh and absf(d.kerja.jarum()) > 0.13: await process_frame
					while ceroboh and absf(d.kerja.jarum()) < 0.95: await process_frame
					await ketuk(KEY_SPACE)
			"pagar":
				if i == 4: await ke(Vector2(2250, 757)); await ke(Vector2(2250, 909))
				if i == 8: await ke(Vector2(2250, 909))
				await ke(t[i] + (Vector2(-26, 0) if i == 8 else Vector2(0, -20 if i < 4 else 18)))
				tombol(KEY_SPACE, true)
				while d.kerja.tegangan < (0.72 if not ceroboh else 0.2):
					await process_frame
				if i == 5: await foto("05_pagar")
				tombol(KEY_SPACE, false)
			"rambu":
				if i == 1: await ke(Vector2(2250, 770)); await ke(Vector2(2250, 909))
				if i == 2: await ke(Vector2(3520, 909))
				await ke(t[i] + Vector2(-20, 0)); await ketuk(KEY_SPACE); await jeda(0.2)
				if i == 0: await foto("06_rambu")
				if ceroboh: await ketuk(KEY_RIGHT)
				for n in i: await ketuk(KEY_RIGHT)
				await ketuk(KEY_ENTER)
		await jeda(0.15)
	await jeda(1.2)
	await obrolan("07_pak_dirman_" + l if l == "pagar" else "")

func _main() -> void:
	change_scene_to_file("res://scenes/ui/menu.tscn")
	await jeda(1.0); await foto("01_menu")
	current_scene._mulai(true); await jeda(1.0)
	d = current_scene
	await ke(Vector2(1570, 412)); await ke(Vector2(1862, 418)); await foto("02_pagi_warung")
	await ketuk(KEY_F); await obrolan("02b_mpok_leha")
	await ke(Vector2(2060, 418)); await ke(Vector2(2060, 815)); await ke(Vector2(1867, 830))
	await ketuk(KEY_F); await obrolan("02c_pak_dirman")
	if d.keadaan.langkah() != "meteran": _salah("proyek belum mulai")
	var putaran := 0
	while d.keadaan.langkah() != "selesai":
		for l in Keadaan.LANGKAH:
			if d.keadaan.langkah() == l:
				await kerjakan(l)
				await ke(Vector2(2250, d.posisi.y)) if d.posisi.y > 895 or d.posisi.y < 770 else await ke(Vector2(3520, 909))
				await ke(Vector2(2250, 909) if d.posisi.y > 825 else Vector2(2250, 757))
				await ke(Vector2(2250, 865))
		if d.keadaan.langkah() != "lapor": _salah("macet di " + d.keadaan.langkah())
		await ke(Vector2(2110, 865)); await ke(Vector2(2095, 850)); await ketuk(KEY_F)
		await jeda(0.3)
		while d.hud._jendela == null: await ketuk(KEY_F)
		await jeda(0.2); await foto("08_inspeksi_%d" % putaran)
		print("kualitas ", d.keadaan.kualitas, " nilai ", d.keadaan.nilai)
		await obrolan()
		ceroboh = false
		putaran += 1
		if putaran > 4: _salah("tidak pernah lulus")
	await ke(Vector2(2250, 825)); await ke(Vector2(2250, 909)); await ke(Vector2(3150, 909))
	d.keadaan.menit = 9 * 60.0
	await ke(Vector2(2250, 909)); await ke(Vector2(2250, 825)); await ke(Vector2(2060, 825)); await ke(Vector2(2060, 540)); await foto("08b_nyeberang")
	await ke(Vector2(2060, 416)); await ke(Vector2(3180, 416)); await jeda(1.0); await foto("08c_kantor")
	d.miring = deg_to_rad(14); await jeda(0.3); await foto("08c2_kantor_dekat"); d.miring = deg_to_rad(37)
	await ke(Vector2(900, 416)); await jeda(1.0); await foto("08d_halte_barat")
	await ke(Vector2(300, 416)); await jeda(1.0); await foto("08e_kampus")
	await ke(Vector2(2060, 416)); await ke(Vector2(2060, 1245)); await ke(Vector2(2300, 1245)); await jeda(1.0); await foto("08f_selatan")
	d.putar = PI; d.miring = deg_to_rad(12); await jeda(0.3); await foto("08f2_apartemen"); d.putar = 0.0; d.miring = deg_to_rad(37)
	await ke(Vector2(900, 1245)); await jeda(1.0); await foto("08g_showroom")
	await ke(Vector2(2060, 1245)); await ke(Vector2(2060, 825)); await ke(Vector2(2250, 825)); await ke(Vector2(2250, 909)); await ke(Vector2(2900, 909))
	for w: Array in [[12, "siang"], [17.5, "sore"], [20, "malam"]]:
		d.keadaan.menit = w[0] * 60.0
		await jeda(0.6); await foto("09_" + w[1])
	d.keadaan.menit = 1319.5
	await jeda(1.0); await foto("10_tutup_buku"); await ketuk(KEY_ENTER)
	if d.keadaan.hari != 2: _salah("hari tidak berganti")
	d.hud.jeda(); await jeda(0.2); d.hud.keluar.emit(); await jeda(0.6); await foto("11_menu_lanjut")
	var k := Simpanan.muat()
	if k == null or not k.lulus or k.hari != 2: _salah("simpanan tidak cocok")
	print("ROBOT TAMAT. putaran inspeksi: %d, kas: %s" % [putaran, DataGame.rupiah(k.kas)])
	quit()
