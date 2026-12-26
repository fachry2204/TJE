extends SceneTree
## godot --headless --path . -s tests/jalankan.gd

var gagal := 0

func cek(syarat: bool, nama: String) -> void:
	print(("  ok     " if syarat else "  GAGAL  ") + nama)
	if not syarat:
		gagal += 1

## Ada jalan kaki dari a ke b, dilangkahkan per 10 piksel.
func _nyambung(a: Vector2, b: Vector2) -> bool:
	var antre: Array[Vector2i] = [Vector2i(a / 10)]
	var pernah := {antre[0]: true}
	while not antre.is_empty():
		var p: Vector2i = antre.pop_back()
		if (Vector2(p) * 10).distance_to(b) < 15:
			return true
		for s: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q := p + s
			if not pernah.has(q) and (Vector2(q) * 10).distance_to(b) < 700 and Lahan.bisa_diinjak(Vector2(q) * 10, []):
				pernah[q] = true
				antre.append(q)
	return false

func lewat(k: Keadaan, jam: float) -> void:
	for i in int(jam * 6):
		k.jalankan(10)
		k.cek_proyek()

## Keadaan yang sudah berjalan dengan satu halte pada tahap tertentu.
func di_halte(id: String, tahap: int, fasilitas := []) -> Keadaan:
	var k := Keadaan.new()
	k.sudah_mulai = true
	k.di(id)
	k.level_halte = tahap
	k.dekor = fasilitas
	return k

func rampungkan(k: Keadaan) -> void:
	k.proyek["selesai"] = 0.0
	k.cek_proyek()

func _initialize() -> void:
	_jalankan.call_deferred()

func _jalankan() -> void:
	Simpanan.jalur = "user://tes_simpanan_%d.json" % OS.get_process_id()
	DataGame.jalur_cp = "user://tes_cp.json"
	DirAccess.remove_absolute(DataGame.jalur_cp)

	print("Skrip")
	for f in ["dunia", "logika", "ui"]:
		for n in DirAccess.get_files_at("res://scripts/" + f):
			if n.ends_with(".gd"):
				var skrip := load("res://scripts/%s/%s" % [f, n]) as GDScript
				cek(skrip != null and skrip.can_instantiate(), "%s/%s terbaca" % [f, n])

	print("Tokoh")
	var tk := Tokoh.rapikan({"nama": "  {judul}<Sari>  panjang sekali ", "kelamin": 9, "rambut": -4, "baju": 99, "kulit": 99})
	cek(tk["nama"] == "judulSari  pan" and tk["kelamin"] == 1 and tk["rambut"] == 0 and tk["baju"] == 2 and tk["kulit"] == 4, "nama dibersihkan, pilihan di luar daftar dipotong")
	cek(Tokoh.rapikan({"nama": "?!"})["nama"] == "Raka", "nama kosong memakai Raka")
	for g in 2:
		var tinggi_kepala: Array[float] = []
		for b in 3:
			var p_tokoh := Tokoh.rapikan({"kelamin": g, "baju": b, "rambut": 5})
			var jalur := "res://aset/model/%s.glb" % Tokoh.model(p_tokoh)
			cek(ResourceLoader.exists(jalur), "model ada: " + Tokoh.model(p_tokoh))
			var model: Node3D = (load(jalur) as PackedScene).instantiate()
			var kulit: MeshInstance3D = model.find_children("kulit", "MeshInstance3D", true, false)[0]
			tinggi_kepala.append(kulit.get_aabb().end.y)
			if b == 0:
				cek(model.find_children("sablon", "MeshInstance3D", true, false).size() == 1, "kaus tokoh %d masih mendukung sablon" % g)
			model.free()
		cek(is_equal_approx(tinggi_kepala.min(), tinggi_kepala.max()), "tokoh %d: tinggi kepala sama di ketiga setelan" % g)
	for id: String in ["kantor1", "kantor2", "sd1", "ratna", "leha"]:
		var npc: Node3D = (load("res://aset/model/%s.glb" % id) as PackedScene).instantiate()
		var mata := npc.find_child("mata", true, false) as MeshInstance3D
		var kepala := npc.find_child("kepala", true, false) as MeshInstance3D
		cek(mata != null and mata.get_aabb().size.y < 0.052, "NPC %s: proporsi mata hasil revisi" % id)
		cek(kepala != null and kepala.find_blend_shape_by_name("senyum") >= 0 and kepala.find_blend_shape_by_name("buka") >= 0, "NPC %s: ekspresi tetap tersedia" % id)
		npc.free()
	var k_tokoh := Keadaan.new()
	k_tokoh.tokoh = tk
	cek(Keadaan.dari_kamus(JSON.parse_string(JSON.stringify(k_tokoh.ke_kamus()))).tokoh == tk, "dandanan ikut tersimpan")
	cek(Keadaan.dari_kamus({"tokoh": 5}).tokoh == Tokoh.bawaan(), "simpanan lama memakai Raka")

	print("Empat halte")
	var k := Keadaan.new()
	cek(k.buka() == ["utara"] and k.level_halte == 1 and k.kas == 15000000 and k.armada == ["kecil", "kecil"], "awal: satu tiang bus stop, 15 juta, dua bus kecil gratis")
	lewat(k, 3)
	cek(k.kas == 15000000 and k.penumpang_hari == 0, "sebelum serah terima halte belum jalan")
	k.sudah_mulai = true
	cek(not k.bangun("bangku") and not k.bangun("ngawur"), "fasilitas yang belum waktunya ditolak")
	k.di("selatan")
	cek(not k.bangun("tingkat") and k.syarat_buka().size() == 1 and k.saran()[0] == "utara", "Halte Pinggir 2 menunggu Halte Pinggir 1")
	k.di("utara")
	cek(k.bangun("tingkat") and k.kas == 13500000 and k.level_halte == 1 and not k.bangun("sampah"), "paving dipesan: uang keluar, belum jadi, tukang satu pekerjaan dulu")
	lewat(k, 3.5)
	cek(k.level_halte == 1 and k.porsi_jadi() > 0.8, "3,5 jam: belum jadi")
	lewat(k, 1)
	cek(k.level_halte == 2 and k.proyek.is_empty() and k.level == 1 and is_equal_approx(k.xp, 8.0 + k.total_penumpang * 0.05), "4 jam: paving jadi, level tidak langsung naik, hanya 8 persen")
	k.kas = 0
	cek(not k.bangun("tingkat") and not k.beli_bus("mikro") and k.kas == 0, "uang kurang: tidak bisa bangun atau beli bus")
	k.kas = 1000000000
	k.di("selatan")
	cek(k.bangun("tingkat"), "Halte Pinggir 2 boleh dibuka")
	k.di("utara")
	cek(k.bangun("tingkat"), "tiap halte punya pembangunannya sendiri, bisa bersamaan")
	k.di("utama1")
	cek(not k.bangun("tingkat") and k.syarat_buka().size() == 2, "Halte Utama 1 menunggu dua halte pinggir")
	var urut := []
	var malam := 0
	while not k.saran().is_empty() and malam < 60:
		var s := k.saran()
		k.di(s[0]); k.bangun("tingkat"); k._lewati(1260); k.tidur(); malam += 1
		for j: Array in k.selesai_malam: urut.append(j[1])
		k.selesai_malam.clear()
		for id: String in k.buka():
			if not id in urut: urut.append(id)
	cek(urut.filter(func(x: String) -> bool: return x in Keadaan.URUTAN) == Keadaan.URUTAN and "halte" in urut, "halte buka berurutan: pinggir 1, pinggir 2, utama 1, utama 2")
	cek(k.tiap(func() -> int: return k.level_halte) == [5, 5, 7, 7], "semua bangunan jadi dalam %d malam" % malam)
	cek(k.level > 1 and k.level < 10, "seluruh bangunan jadi: baru Level %d" % k.level)
	for id: String in Keadaan.URUTAN:
		k.di(id)
		for d: Dictionary in k.jenis()["dekor"]:
			k.bangun(d["id"]); rampungkan(k)
			cek(d["id"] in k.dekor and (not d.has("komentar") or not d["komentar"].is_empty()), "%s: %s terpasang" % [id, d["id"]]) if not d["id"] in k.dekor else null
		cek(k.lengkap() and k.dekor_tersedia().is_empty() and not k.bangun("tingkat"), "%s: semua fasilitas terpasang, bangunan mentok" % id)

	print("Level")
	var kx := Keadaan.new(); kx.sudah_mulai = true
	kx.naik(100)
	cek(kx.level == 1 and is_equal_approx(kx.xp, 5.0), "seratus penumpang naik bus: 5 persen")
	kx.ngobrol()
	cek(is_equal_approx(kx.xp, 5.5) and kx.rating() > 1.4, "ngobrol: level dan rating sosial naik")
	kx.tambah_xp(95)
	cek(kx.level == 2 and is_equal_approx(kx.xp, 0.5) and kx.nilai_xp(10) < 10, "lewat 100 persen naik level, sisanya terbawa, level berikutnya lebih lama")
	for n in 200: kx.ngobrol()
	cek(kx.rating() == 5.0, "rating sosial mentok lima bintang")
	var sepi := Keadaan.new(); sepi.sosial = 0
	var kenal := Keadaan.new(); kenal.sosial = 100
	cek(kenal.permintaan() > sepi.permintaan(), "rating sosial tinggi: penumpang lebih ramai")
	sepi.tempat["selatan"]["level"] = 1; kenal.sosial = 0
	cek(sepi.permintaan() > kenal.permintaan(), "halte lain buka: halte ini ikut ramai")

	print("Upgrade fasilitas")
	var ku := di_halte("utama1", 7, ["kipas", "mesin"]); ku.kas = 1000000000; ku.armada = ["byd", "byd", "byd"]
	var lama := [ku.xp, ku.sasaran_puas(), ku.permintaan(), ku._per_orang(), ku.kas]
	cek(ku.mutu_dekor("kipas") == 1 and ku.mutu_dekor("musik") == 0 and ku.bangun("kipas") and ku.nama_proyek() == "Kipas angin Lv 2" and lama[4] - ku.kas == 5000000, "Lv 2 lebih mahal 25 persen")
	rampungkan(ku)
	cek(ku.mutu_dekor("kipas") == 2 and is_equal_approx(ku.xp, 3) and ku.dekor.size() == 2 and ku.sasaran_puas() > lama[1] and ku.permintaan() > lama[2], "Lv 2: persen level, kepuasan, dan penumpang naik")
	for n in 12:
		if ku.bangun("kipas"): rampungkan(ku)
	cek(ku.mutu_dekor("kipas") == 10 and not ku.bangun("kipas") and ku.pekerjaan("kipas").is_empty(), "berhenti di Lv 10")
	ku.bangun("mesin"); rampungkan(ku)
	cek(ku._per_orang() > lama[3], "mesin yang di-upgrade menghasilkan lebih banyak")
	var ku2 := Keadaan.dari_kamus(JSON.parse_string(JSON.stringify(ku.ke_kamus())))
	ku2.di("utama1")
	cek(ku2.mutu_dekor("kipas") == 10 and ku2.level == ku.level and is_equal_approx(ku2.xp, ku.xp), "upgrade dan level tersimpan")
	ku.di("utama2"); ku.level_halte = 7
	cek(ku.dekor.is_empty() and ku.harga(ku.jenis()["tingkat"][1]) == 10000000, "Halte Utama 2 punya fasilitas sendiri, harganya dua kali")

	print("Biaya dan kerusakan")
	var kb := di_halte("utara", 2, ["sampah"])
	var b1 := kb.biaya_halte()
	kb.dekor.append("wifi")
	var b2 := kb.biaya_halte()
	cek(b1["Listrik"] > 0 and b1["Kebersihan"] > 0 and b1["Internet"] == 0 and b2["Internet"] > 0 and b2["Listrik"] > b1["Listrik"], "listrik, kebersihan, dan internet mengikuti halte dan fasilitasnya")
	cek(["Listrik", "Kebersihan", "Internet", "Gaji pegawai", "Bahan bakar bus", "Gaji supir"].all(func(n: String) -> bool: return kb.biaya_semua().has(n)), "semua jenis biaya tercatat")
	var acak_rusak := RandomNumberGenerator.new(); acak_rusak.seed = 2
	cek(kb.cek_rusak(acak_rusak).is_empty(), "tidak langsung rusak di awal")
	kb.hari += 9
	cek(not kb.cek_rusak(acak_rusak).is_empty() and kb.rusak.size() == 1, "kerusakan datang sendiri")
	kb.rusak.clear()
	var puas_utuh := kb.sasaran_puas()
	var rk := kb.bikin_rusak("fasilitas", acak_rusak)
	cek(not kb.hidup(rk["apa"]) and kb.sasaran_puas() < puas_utuh, "fasilitas rusak: tidak berfungsi, kepuasan turun")
	var rb := kb.bikin_rusak("bus", acak_rusak)
	cek(kb.arah_bus().count(0) == 1 and kb.bikin_rusak("bus", acak_rusak).is_empty(), "bus rusak berhenti jalan, satu bus selalu tersisa")
	kb.kas = 0
	cek(not kb.perbaiki(rb), "uang kurang: montir tidak datang")
	kb.kas = 10000000
	cek(kb.perbaiki(rb) and kb.kas == 10000000 - int(rb["biaya"]) and not kb.perbaiki(rb) and kb.cek_perbaikan().is_empty(), "montir dibayar sekali, belum langsung beres")
	kb.menit += float(rb["jam"]) * 60 + 1
	cek(kb.cek_perbaikan() == [rb["judul"]] and kb.arah_bus().count(0) == 0 and kb.rusak == [rk], "selesai diperbaiki: bus jalan lagi")
	kb.hari = 10; var kas_rawat := kb.kas; var tagih := kb.perawatan_halte() + kb.servis_armada(); var harian: int = kb.biaya_semua().values().reduce(func(a: int, b: int) -> int: return a + b)
	kb._lewati(1260)
	var lr := kb.tidur()
	cek(tagih > 0 and kb.kas == kas_rawat + int(lr["masuk"]) - harian - tagih and kb.riwayat.size() == 1, "malam hari ke-10: biaya harian ditambah perawatan bulanan")

	var kf := di_halte("utama1", 5, ["makanan"]); kf.naik(10)
	cek(is_equal_approx(kf.masuk_hari, 150000 * 1.12), "mesin makanan menambah pemasukan")

	var kc := di_halte("utama1", 2)
	cek(not kc.percepat(), "tidak ada proyek: tidak bisa dipercepat")
	kc.bangun("tingkat")
	var kas_lembur := kc.kas
	cek(kc.percepat() and kc.kas == kas_lembur - 1200000 and is_equal_approx(float(kc.proyek["selesai"]) - kc.sekarang(), 360), "lembur: bayar 15%, 12 jam jadi 6 jam")
	for i in 4: kc.percepat()
	cek(kc.cek_proyek() == "Rangka dan atap" and kc.level_halte == 3, "lembur berkali-kali: langsung jadi")
	kc.bangun("sampah"); kc.kas = 0
	cek(not kc.percepat() and kc.kas == 0, "uang kurang: tidak bisa lembur")

	print("Bus")
	k = Keadaan.new(); k.sudah_mulai = true; k.kas = 200000000
	cek(not k.beli_bus("diesel") and k.beli_bus("kecil") and k.kapasitas() == 60, "Halte Utama belum ada: hanya bus kecil")
	k.di("utama1"); k.level_halte = 6; k.beli_bus("diesel"); k.menit = 7 * 60
	cek(k.permintaan() > k.kapasitas() and k.per_jam() == k.kapasitas(), "penumpang yang terangkut dibatasi bus")
	var kering := k.sasaran_puas()
	cek(k.beli_bus("diesel") and k.beli_bus("byd") and k.beli_bus("byd") and k.sasaran_puas() == kering + 8, "bus besar setelah ada peron, bus tidak penuh lagi")
	for n in 15:
		k.beli_bus("mikro")
	cek(k.armada.size() == 12, "armada paling banyak 12")
	cek(k.arah_bus().all(func(a: int) -> bool: return a != -2), "Halte Pinggir 2 belum buka: tidak ada bus ke sana")
	var kas_bus := k.kas
	cek(k.jual_bus("byd") and k.kas == kas_bus + 14000000 and k.jual_bus("byd") and not k.jual_bus("byd"), "bus dijual separuh harga")
	while k.jual_bus(k.armada[0]): pass
	cek(k.armada.size() == 1, "bus terakhir tidak bisa dijual")

	print("Pegawai")
	k = di_halte("utama1", 1); k.menit = 8 * 60; k.armada = ["byd", "byd"]; k.kepuasan = 90
	var jab: Array = DataGame.ambil("halte")["pegawai"]["jabatan"]
	cek(jab.map(func(x: Dictionary) -> String: return x["nama"]) == ["Pramusapa", "Petugas Loket", "Security", "Cleaning Service"], "empat jabatan")
	cek(jab.all(func(x: Dictionary) -> bool: return x["model"].all(func(m: String) -> bool: return ResourceLoader.exists("res://aset/model/%s.glb" % m))), "model pegawai ada")
	var calon := k.pelamar(jab[1])
	cek(calon.size() == 3 and calon == k.pelamar(jab[1]), "tiga pelamar, tetap sepanjang hari")
	var ramai_tanpa := k.per_jam(); var puas_tanpa := k.sasaran_puas()
	cek(k.rekrut(calon[0]) and k.per_jam() > ramai_tanpa and k.pelamar(jab[1]).size() == 2, "petugas loket: penumpang terlayani lebih banyak")
	cek(not k.rekrut(k.pelamar(jab[0])[0]) and not k.rekrut(k.pelamar(jab[1])[0]) and k.batas_pegawai("cleaning") == 0, "awal: hanya satu penjual tiket")
	k.level_halte = 2
	cek(k.batas_pegawai("cleaning") == 0 and k.syarat_pegawai(2).size() == 2, "halte naik tapi fasilitas belum lengkap: belum boleh tambah")
	k.dekor = ["sampah", "air"]
	cek(k.batas_pegawai("cleaning") == 1 and k.batas_pegawai("security") == 0 and k.batas_pegawai("loket") == 1, "fasilitas lengkap: cleaning service terbuka")
	k.level_halte = 1; k.dekor = []
	k.pegawai.append(k.pelamar(jab[0])[0])
	cek(k.sasaran_puas() > puas_tanpa, "pramusapa: kepuasan naik")
	k.level_halte = 7
	k.dekor = DataGame.ambil("halte")["dekor"].map(func(x: Dictionary) -> String: return x["id"])
	cek(jab.all(func(x: Dictionary) -> bool: return k.batas_pegawai(x["id"]) == 2), "halte lengkap: dua orang per jabatan")
	k.rekrut(k.pelamar(jab[1])[0])
	cek(not k.rekrut(k.pelamar(jab[1])[0]), "paling banyak dua per jabatan")
	var kas_pegawai := k.kas; var gaji := k.gaji(k.pegawai[0])
	k.pecat(k.pegawai[0])
	cek(k.pegawai.size() == 2 and k.kas == kas_pegawai - gaji, "dipecat: gaji hari ini dibayar")
	k.dekor = []; k.level_halte = 1
	k.pegawai.clear(); k.kebersihan = 80; lewat(k, 6); var kotor := k.kebersihan
	k.kebersihan = 80; k.pegawai.append(k.pelamar(jab[3]).reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return a if a["bintang"] >= b["bintang"] else b)); lewat(k, 6)
	cek(kotor < 60 and k.kebersihan > kotor, "cleaning service menjaga kebersihan")

	print("Kontrakan dan hari")
	k = Keadaan.new()
	cek(k.jam_teks() == "05.10", "hari pertama mulai 05.10")
	k.maju_waktu(45)
	cek(k.jam_teks() == "06.10", "45 detik = 1 jam")
	k.menit = 21 * 60 + 59
	cek(not k.maju_waktu(0.1) and k.maju_waktu(1.0), "22.00 tutup buku")
	k.menit = 15 * 60; k.sudah_mulai = true; k.energi = 10
	k.rebahan()
	cek(k.jam_teks() == "17.00" and k.energi == 50, "rebahan 2 jam")
	k.pegawai.append(k.pelamar(jab[2])[0])
	var kas_malam := k.kas
	k.menit = 1259
	cek(k.tidur().is_empty() and k.hari == 1 and k.menit == 1259, "20.59: tidur ditolak")
	k.menit = 1260
	cek(k.boleh_tidur(), "21.00: boleh tidur")
	var lap := k.tidur()
	cek(k.hari == 2 and k.jam_teks() == "05.00" and k.energi == 100, "tidur: bangun jam 05.00, energi penuh")
	cek(lap["penumpang"] > 0 and lap["biaya"]["Gaji pegawai"] == k.gaji_harian() and k.kas < kas_malam + lap["masuk"] and k.penumpang_hari == 0, "laporan malam: penumpang, pemasukan, gaji")
	k.hari = 8; k.menit = 1260
	cek(k.nunggak() and k.tidur()["hari"] == 8 and k.energi == 60, "sewa habis hari 7: tidur di tenda, bangun capek")
	var kas_sewa := k.kas
	cek(k.bayar_sewa() and not k.nunggak() and k.kas == kas_sewa - 350000 and k.sewa_sampai == 14, "sewa seminggu dibayar")
	for d: Dictionary in DataGame.ambil("halte")["masalah"]["daftar"]:
		if not jab.any(func(x: Dictionary) -> bool: return x["id"] == d["jabatan"]) or d["opsi"].any(func(o: Array) -> bool: return o.size() != 4):
			cek(false, "masalah tidak lengkap: " + d["judul"])

	print("Energi")
	k = Keadaan.new()
	k.pakai_energi(500)
	cek(k.energi == 0, "energi tidak minus")
	var kas_awal := k.kas
	cek(k.beli(["Nasi goreng", 20000.0, 50.0]) and k.energi == 50 and k.kas == kas_awal - 20000, "beli makan: energi naik, kas turun")
	k.kas = 1000
	cek(not k.beli(["Nasi goreng", 20000.0, 50.0]) and k.kas == 1000, "uang kurang tidak bisa beli")
	cek(Keadaan.dari_kamus(k.ke_kamus()).energi == 50 and Keadaan.dari_kamus({}).energi == 100, "energi tersimpan, simpanan lama penuh")

	print("Kalender, armada, dan simpanan")
	var tanggal := Kalender.tanggal(1)
	cek(tanggal.year == 2026 and tanggal.month == 1 and tanggal.day == 5 and tanggal.weekday == 1, "hari 1: Senin 5 Januari 2026")
	cek(Kalender.jumlah_hari(2028, 2) == 29 and Kalender.jumlah_hari(2100, 2) == 28, "kalender: tahun kabisat")
	var sepi_libur := 0
	var ramai_libur := 0
	for hari in range(1, 730):
		var t := Kalender.tanggal(hari)
		if not Kalender.libur(t).is_empty():
			sepi_libur += int(Kalender.faktor(t) < 1.0)
			ramai_libur += int(Kalender.faktor(t) > 1.0)
	cek(sepi_libur > 0 and ramai_libur > 0 and not Kalender.libur(Kalender.tanggal(12)).is_empty(), "libur nasional punya hari sepi dan ramai")
	var tr := Keadaan.new()
	tr.hari = 12
	var p_libur := tr.permintaan(8)
	var f_libur := tr.faktor_libur()
	tr.hari = 11
	cek(is_equal_approx(p_libur, tr.permintaan(8) * f_libur), "permintaan penumpang mengikuti kalender")
	var armada_uji := Keadaan.new()
	var acak_armada := RandomNumberGenerator.new()
	acak_armada.seed = 42
	armada_uji.bikin_rusak("bus", acak_armada)
	cek(armada_uji.jual_bus("kecil") and armada_uji.arah_bus() == [2] and armada_uji.rusak.is_empty(), "armada: jual bus rusak tanpa mematikan layanan")
	armada_uji.armada.append("kecil")
	armada_uji.bikin_rusak("bus", acak_armada)
	armada_uji.armada.append("mikro")
	armada_uji.bikin_rusak("bus", acak_armada)
	cek(armada_uji.arah_bus().count(0) == 2, "armada: kerusakan baru selalu menimpa bus yang masih jalan")
	armada_uji.tempat["utama1"]["level"] = 2
	cek(armada_uji.tanpa_layanan() == "utama1" and armada_uji.kirim_misi() and armada_uji.misi == "armada/utama1", "misi Armada untuk peron tanpa layanan")
	var album_1 := Igram.new()
	var album_2 := Igram.new()
	cek(album_1.jalur_foto(1) != album_2.jalur_foto(1) and Igram.dari_kamus(album_1.ke_kamus()).jalur_foto(1) == album_1.jalur_foto(1), "IGRAM: foto beda permainan tidak bertabrakan")
	for d: Dictionary in [{"posisi": []}, {"posisi": [1]}, {"armada": null}, {"hari": "abc"}]:
		cek(not Simpanan.valid(d), "simpan rusak ditolak: " + str(d))
	print("Simpanan")
	k = Keadaan.new(); k.sudah_mulai = true; k.bangun("tingkat"); k.rekrut(k.pelamar(jab[1])[0]); k.beli_bus("kecil"); k.dekor = ["sampah"]; k.maju_waktu(100); k.bikin_rusak("halte", RandomNumberGenerator.new()); k.suara = 0.5; k.ngobrol(); k.posisi = Vector2(1200, 700); k.pernah_ngopi = true
	cek(Simpanan.simpan(k), "tersimpan")
	cek(JSON.parse_string(JSON.stringify(Simpanan.muat().ke_kamus())) == JSON.parse_string(JSON.stringify(k.ke_kamus())), "simpan lalu muat = sama")
	cek(not FileAccess.file_exists(Simpanan.jalur + ".tmp"), "file sementara tidak tertinggal")
	for isi: String in ["{rusak", "[]", "{\"versi\":99,\"keadaan\":{}}"]:
		var f := FileAccess.open(Simpanan.jalur, FileAccess.WRITE); f.store_string(isi); f.close()
		cek(Simpanan.muat() == null, "simpanan tidak sah ditolak: " + isi)
	var g := FileAccess.open(Simpanan.jalur, FileAccess.WRITE); g.store_string("{\"versi\":1,\"keadaan\":{\"kas\":7}}"); g.close()
	cek(Simpanan.muat().kas == 7 and Simpanan.muat().hari == 1, "kunci yang hilang memakai nilai awal")
	cek(Simpanan.simpan(k), "cadangan simpanan dibuat")
	var rusak_berkas := FileAccess.open(Simpanan.jalur, FileAccess.WRITE)
	rusak_berkas.store_string("{rusak")
	rusak_berkas.close()
	var pulih_bak := Simpanan.muat()
	cek(pulih_bak != null and pulih_bak.kas == 7 and Simpanan.cadangan, "simpan rusak pulih dari cadangan")
	DirAccess.remove_absolute(Simpanan.jalur + ".bak")
	var tua := Keadaan.dari_kamus({"kas": 16000000, "hari": 3, "level_halte": 1, "lulus": true, "nilai": {"patok": [90]}, "posisi": [2250, 825], "tokoh": tk})
	cek(tua.kas == 16000000 and tua.hari == 3 and tua.tokoh == tk and not tua.sudah_mulai and not tua.nunggak(), "simpanan cerita lama tetap bisa dipakai")
	var rusak := Keadaan.dari_kamus({"sudah_mulai": true, "level_halte": 99, "dekor": ["x", 5, "sampah"], "armada": ["x"], "proyek": {"apa": "tingkat"}})
	rusak.di("utama1")
	cek(rusak.level_halte == 7 and rusak.dekor == ["sampah", "gate", "neon"] and rusak.armada == ["kecil", "kecil"] and rusak.proyek.is_empty(), "isi simpanan yang aneh dibuang")
	var pindah := Keadaan.dari_kamus({"sudah_mulai": true, "level_halte": 5, "dekor": ["sampah", "bangku"], "mutu": {"bangku": 3}, "armada": ["kecil", "byd"], "pegawai": [k.pelamar(jab[1])[0]]})
	pindah.di("utama1")
	cek(pindah.level_halte == 5 and pindah.mutu_dekor("bangku") == 7 and pindah.pegawai.size() == 1 and pindah.buka().has("utara") and pindah.level > 1, "simpanan satu halte pindah ke Halte Utama 1, tidak ada yang hilang")
	var aneh := Keadaan.dari_kamus({"tempat": {"utara": 5, "utama1": {"level": 99, "dekor": [3], "proyek": {"apa": "x", "selesai": 1}}}, "rusak": [1, {"judul": "x"}], "riwayat": ["x"], "xp": -5})
	cek(aneh.buka().has("utara") and aneh.rusak.is_empty() and aneh.xp >= 0 and aneh.tempat["utama1"]["proyek"].is_empty(), "isi empat halte yang aneh dibuang")
	DirAccess.remove_absolute(Simpanan.jalur)

	print("Tamu Istimewa")
	var r := RandomNumberGenerator.new(); r.seed = 3
	var tm := Tamu.new()
	var ada := 0; var bersama := 0; var bentrok := false
	for n in 400:
		tm.susun(2, r)
		ada += tm.jadwal.size()
	cek(ada == 0, "level kurang: tidak ada tamu")
	for n in 400:
		tm.susun(3, r)
		for i in tm.jadwal.size():
			var j: Dictionary = tm.jadwal[i]
			bersama += int((j["siapa"] as Array).size() == 5)
			ada += int((j["siapa"] as Array).size() == 1)
			bentrok = bentrok or j["menit"] < 7 * 60 or j["menit"] > 20 * 60 or (i > 0 and j["menit"] - tm.jadwal[i - 1]["menit"] < 60)
	cek(ada > 300 and bersama > 15 and bersama < 100, "biasanya sendiri-sendiri, sesekali bersamaan")
	cek(not bentrok, "tamu yang datang sendiri tidak saling bertemu")
	tm.panggil([1], 600)
	cek(tm.menunggu_bus(600) == [1] and tm.penumpang(4) == 4, "sebelum bus datang penumpang tetap")
	tm.turun(600)
	cek(tm.pengali() == 2 and tm.penumpang(4) == 8, "satu tamu: penumpang 2x")
	cek(not tm.waktunya_pulang(659) and tm.waktunya_pulang(660) and not tm.lanjut(660), "satu halte: pulang setelah 60 menit")
	tm.panggil([1], 600); tm.di = "selatan"; tm.turun(600, ["utara", "selatan", "utama1"])
	var urutan := [tm.di]
	while tm.lanjut(700): tm.pindah(); urutan.append(tm.di); tm.tiba(700)
	cek(urutan == ["selatan", "utama1", "utara"] and tm.ada_di("utara") and tm.waktunya_pulang(760), "tamu mampir ke semua halte yang buka, lalu pulang")
	tm.di = "utama1"
	tm.panggil(tm.semua(), 700); tm.turun(700)
	cek(tm.pengali() == 10 and tm.penumpang(4) == 40, "bersamaan: penumpang 10x")

	print("Game CP")
	for b: Dictionary in DataGame.ambil("cp")["bagian"]:
		for a: Array in b["isi"]:
			var v := DataGame.nilai(b["berkas"], a[0])
			if v < a[2] or v > a[3]:
				cek(false, "nilai bawaan di luar batas: " + str(a[0]))
	for t: Dictionary in DataGame.ambil("cp")["tabel"]:
		for d: Dictionary in DataGame._telusur(DataGame.ambil("halte"), str(t["daftar"]).split("/")):
			for c: Array in t["kolom"]:
				if not d.has(c[0]) and d.get("nama") != "Lahan median": cek(false, "angka bolong: %s %s" % [d["nama"], c[0]])
	DataGame.atur("halte", "dekor/gate/naik", 100); DataGame.atur("halte", "pinggir/tingkat/1/biaya", 6000000)
	DataGame._isi.erase("halte")
	k = di_halte("utama1", 5, ["gate"])
	var harga_gate := k.harga(k.pekerjaan("gate"))
	k.di("utara")
	cek(harga_gate == 16000000 and k.pekerjaan("tingkat")["biaya"] == 6000000, "harga upgrade dan bangunan diatur dari Game CP")
	DataGame.kembalikan()
	cek(DataGame.nilai("halte", "dekor/gate/naik") == 25, "harga kembali ke bawaan")
	var halaman := PanelCp.new(null)
	for i in halaman._halaman.size(): halaman._buka(i)
	cek(halaman._halaman.size() == 17, "Game CP: semua halaman terbuka dari menu")
	halaman.free()
	k = Keadaan.new()
	DataGame.atur("ekonomi", "waktu/jam_tutup", 23)
	k.menit = 23 * 60
	cek(k.maju_waktu(0.1), "angka CP langsung berlaku")
	DataGame._isi.erase("ekonomi")
	cek(DataGame.nilai("ekonomi", "waktu/jam_tutup") == 23, "angka CP tersimpan")
	DataGame.kembalikan()
	cek(DataGame.nilai("ekonomi", "waktu/jam_tutup") == 22 and not FileAccess.file_exists(DataGame.jalur_cp), "kembali ke bawaan")

	print("Jalan kaki")
	cek(Lahan.bisa_diinjak(Vector2(2060, 520), []), "zebra cross bisa dilewati")
	cek(Lahan.bisa_diinjak(Vector2(2600, 520), []) and Lahan.menyeberang_liar(Vector2(2600, 520)) and not Lahan.menyeberang_liar(Vector2(2060, 520)), "aspal di luar zebra bisa, tapi dihitung liar")
	cek(range(700, 960, 4).all(func(y: int) -> bool: return Lahan.bisa_diinjak(Vector2(2900, y), [])), "dari median bisa turun ke kedua sisi jalan")
	cek(not Lahan.bisa_diinjak(Vector2(1735, 300), []), "warung tidak bisa ditembus")
	var geser := Perakit.new()
	geser.ubah = Transform3D(Basis.IDENTITY, Vector3(5, 0, 0))
	geser.bola(Vector3.ZERO, Vector3.ONE, Color.WHITE)
	cek(geser.mesh().get_aabb().get_center().is_equal_approx(Vector3(5, 0, 0)), "bola ikut bergeser bersama bendanya")
	cek(Lahan.JAJAN.values().all(func(p: Vector2) -> bool: return Lahan.bisa_diinjak(p, [])) and Lahan.MEJA.all(func(p: Vector2) -> bool: return Lahan.bisa_diinjak(p + Lahan.KURSI, [])), "semua penjual dan kursi warkop bisa didatangi")
	cek(not Lahan.bisa_diinjak(Lahan.PARKIR[0], []), "mobil parkir tidak bisa ditembus")

	for t in range(1, 8):
		Lahan.tingkat = t
		var titik := [Vector2(1650, 780)]
		var sudah := {}
		while not titik.is_empty():  # telusuri dari ujung ramp
			var p: Vector2 = titik.pop_back()
			for arah: Vector2 in [Vector2(8, 0), Vector2(-8, 0), Vector2(0, 8), Vector2(0, -8)]:
				if not sudah.has(p + arah) and p.x + arah.x < 1700 and absf(Lahan.tinggi(p + arah) - Lahan.tinggi(p)) < 0.2 and Lahan.bisa_diinjak(p + arah, []):
					sudah[p + arah] = true
					titik.append(p + arah)
		cek(sudah.keys().any(func(p: Vector2) -> bool: return p.x < 420) and (t == 1 or Lahan.tinggi(Vector2(800, 830)) == Halte.LANTAI), "tingkat %d: manager bisa masuk sampai ujung halte" % t)
	Lahan.tingkat = 1
	var tingkat_semula := Lahan.tingkat
	Lahan.tingkat = 1
	var dekat_dirman := Lahan.bisa_diinjak(Lahan.dirman() + Vector2(0, 35), []) and not Lahan.bisa_diinjak(Lahan.dirman(), []) and Lahan.dirman().x < 2010
	Lahan.tingkat = 2
	cek(dekat_dirman and Lahan.bisa_diinjak(Lahan.dirman() + Vector2(0, 35), []) and Lahan.bisa_diinjak(Vector2(1812, 815), []) and Lahan.dirman().x > 2120, "ramp jadi: Pak Dirman pindah ke seberang zebra cross, tempat lamanya kosong")
	Lahan.tingkat = tingkat_semula
	var hp_uji := PanelHp.new(di_halte("utama1", 7, ["gate", "kipas"]))
	for m: Array in PanelHp.MENU: hp_uji.buka(m[0])
	cek(hp_uji._menu == "setting", "HP: semua menu terbuka")
	for id: String in PanelHp.KONTAK:
		hp_uji._kontak = id; hp_uji.buka("chat")
		hp_uji._tanya_dirman() if id == "dirman" else hp_uji._k.kirim_misi(true); hp_uji.buka("chat")
	cek(hp_uji._k.chat.size() >= 3 and hp_uji._k.belum_dibaca() == 0, "HP: chat Bu Ratna dan Pak Dirman terbuka dan terbaca")
	hp_uji.free()
	cek(Lahan.bisa_diinjak(Lahan.KONTRAKAN, []) and Lahan.bisa_diinjak(Lahan.RATNA, []) and Lahan.bisa_diinjak(Keadaan.new().posisi, []), "kontrakan dan Bu Ratna bisa didatangi")
	cek(_nyambung(Vector2(1570, 350), Lahan.KASUR), "bisa jalan dari trotoar sampai kasur")
	Lahan.digembok = true
	cek(_nyambung(Vector2(1570, 350), Lahan.KONTRAKAN) and not _nyambung(Vector2(1570, 350), Lahan.KASUR), "nunggak: kontrakan digembok")
	Lahan.digembok = false

	print("Kantor pusat")
	var pusat1 := Keadaan.new(); pusat1.sudah_mulai = true; pusat1.kas = 900000000
	cek(pusat1.kirim_misi() and not pusat1.kirim_misi() and pusat1.belum_dibaca() == 1 and pusat1.kunjungan_berikut() == "", "misi baru dikirim sekali")
	pusat1.tempat["utara"]["level"] = 3; pusat1.di("selatan"); var bisa_kp := pusat1.bangun("tingkat")
	cek(bisa_kp and pusat1.kunjungan_berikut() == "mulai/selatan" and pusat1.kirim_misi(), "Bu Ratna datang waktu halte baru dibangun, misi ikut maju")
	pusat1.kunjungan.append("mulai/selatan"); pusat1.tempat["utara"]["level"] = 5
	cek(pusat1.kunjungan_berikut() == "selesai/utara", "Bu Ratna datang waktu satu halte selesai semua")
	var pusat2 := Keadaan.dari_kamus(JSON.parse_string(JSON.stringify(pusat1.ke_kamus())))
	cek(pusat2.chat == pusat1.chat and pusat2.belum_dibaca() == 2 and pusat2.misi == pusat1.misi and pusat2.kunjungan == pusat1.kunjungan, "chat, misi, dan kunjungan tersimpan")
	var kamus_lama := di_halte("utama1", 7).ke_kamus(); for kunci: String in ["chat", "chat_baru", "misi", "kunjungan"]: kamus_lama.erase(kunci)
	var pusat3 := Keadaan.dari_kamus(kamus_lama); pusat3.di("utama1")
	cek(pusat3.mutu_dekor("neon") == 5 and pusat3.pekerjaan("neon").is_empty() and pusat3.kunjungan_berikut() == "", "simpanan lama: papan nama tetap ada, sudah Lv 5")
	for id: String in Keadaan.URUTAN:
		for x: float in [150.0, 3900.0]:
			var jln := Rombongan.jalan(id, x)
			for i in jln.size() - 1:
				var samping := (jln[i + 1] - jln[i]).normalized().orthogonal() * 20
				for t in 60:
					for s: Vector2 in [Vector2.ZERO, samping, -samping]:
						var q := jln[i].lerp(jln[i + 1], t / 60.0) + s
						if not Lahan.bisa_diinjak(q, []): cek(false, "jalan Bu Ratna ke %s menembus sesuatu di %s" % [id, q])

	Lahan.tingkat = 7; Lahan.kedua = true; Lahan.tingkat = 7; Lahan.kedua = false
	for dari: String in Keadaan.URUTAN:
		for tuju: String in Keadaan.URUTAN:
			if dari == tuju: continue
			var jln := Rombongan.antar(dari, tuju)
			for i in jln.size() - 1:
				for t in 60:
					var q := jln[i].lerp(jln[i + 1], t / 60.0)
					if not Lahan.bisa_diinjak(q, []): cek(false, "jalan tamu %s ke %s menembus sesuatu di %s" % [dari, tuju, q])
					if absf(Lahan.tinggi(q) - Lahan.tinggi(jln[i].lerp(jln[i + 1], (t + 1) / 60.0))) > 0.35: cek(false, "jalan tamu %s ke %s melompat di %s" % [dari, tuju, q])
	Lahan.tingkat = 1; Lahan.kedua = true; Lahan.tingkat = 1; Lahan.kedua = false

	print("Pengumuman")
	var kode := func(kunci: String, pukul: float, hl: bool) -> Array: return Lalin.rute_jalan(kunci, pukul, hl).map(func(rt: Dictionary) -> String: return rt["kode"])
	cek(kode.call("besar_timur", 8, false) == ["13", "13B", "L13E"] and kode.call("besar_timur", 8, true) == ["13", "13B", "13E"], "L13E hari kerja, 13E akhir pekan")
	cek(kode.call("besar_barat", 23, false) == ["M13"] and kode.call("besar_barat", 3, true) == ["M13"] and kode.call("kecil_timur", 3, true) == ["JAK32", "JAK51"], "malam hanya M13")
	var umum: Dictionary = DataGame.ambil("rute")["pengumuman"]
	for kunci: String in umum:
		for rt: Dictionary in umum[kunci]:
			if not ResourceLoader.exists("res://aset/suara/umum_%s_%s.ogg" % [rt["kode"].to_lower(), kunci.get_slice("_", 1)]): cek(false, "suara pengumuman tidak ada: %s %s" % [kunci, rt["kode"]])

	print("Papan LED")
	var ll := Lalin.new(); ll.buka = ["utara", "selatan", "utama1"]; ll.siapkan(null, ["kecil", "diesel"], [2, 1])
	var bus_ll: Array = ll.lajur.map(func(l: Array) -> Array: return l.filter(func(v: Lalin.Kendaraan) -> bool: return v.jenis == "bus"))
	var bk: Lalin.Kendaraan = bus_ll[0][0]; var bb: Lalin.Kendaraan = bus_ll[2][0]
	cek(bk.rute["kode"].begins_with("JAK") and bb.rute["kode"].contains("13"), "bus kecil rute JAK, bus besar rute 13")
	bk.s = ll._pemberhentian(bk, 1)[0][0] - 1000
	var masih: Array = ll.jadwal("utara")[0]; bk.s += 800
	var hampir: Array = ll.jadwal("utara")[0]; bk.s += 200; bk.henti = 5.0; bk.di = "utara"
	cek(masih[0] == bk.rute and masih[1] > hampir[1] and hampir[1] > 0 and ll.jadwal("utara")[0][1] == 0 and ll.jadwal("utara")[1][1] == -1, "papan menghitung mundur sampai bus tiba")
	cek(ll.jadwal("selatan").all(func(j: Array) -> bool: return j[1] == -1) and ll.jadwal("utama1").size() == 6, "papan hanya memuat bus yang ke halte itu")
	ll.free()
	var led := PapanLed._tulisan("13", 60, false); var led2 := PapanLed._tulisan("13 TEGAL MAMPANG VIA CIPULIR", 60, false)
	cek(led.get_width() == 60 and led2.get_width() > 60 and led.get_image().get_data().count(255) > 60 * 16 * 1, "tulisan LED tergambar, yang panjang berjalan")

	print("Kerumunan")
	for searah: bool in [false, true]:
		var o1 := Orang.new("kantor1"); var o2 := Orang.new("kantor2")
		var dekat := INF
		o1.arah = Vector2(1.5, 0); o2.arah = Vector2(0.7 if searah else -1.5, 0)
		for n in 240:
			o1.dulu = Vector2(-3 + n * 0.025, 0)
			o2.dulu = Vector2(-1.5 + n * 0.012 if searah else 3 - n * 0.025, 0)
			var ke_mana := [Kerumunan.tujuan(o1, [o1, o2]), Kerumunan.tujuan(o2, [o1, o2])]
			o1.geser = o1.geser.move_toward(ke_mana[0], Kerumunan.LAJU / 60); o2.geser = o2.geser.move_toward(ke_mana[1], Kerumunan.LAJU / 60)
			dekat = minf(dekat, (o1.dulu + o1.geser).distance_to(o2.dulu + o2.geser))
		cek(dekat > 0.45, "%s: tidak saling tembus (paling dekat %.2f m)" % ["menyalip" if searah else "berpapasan", dekat])
		o1.free(); o2.free()

	print("Lalu lintas")
	seed(7)
	var lalin := Lalin.new()
	lalin.siapkan(null, ["kecil", "diesel", "byd", "kecil"], [2, 1, -1, -2])
	var tabrak := false
	var lewat := false
	var berhenti := 0
	for n in 60 * 120:
		var di_zebra := n > 60 * 60 and n < 60 * 80
		var dulu := lalin.lajur.map(func(l: Array) -> Array: return l.map(func(v: Lalin.Kendaraan) -> float: return v.s)) if di_zebra else []
		lalin.maju(1 / 60.0, Vector2(2060, 520) if di_zebra else Vector2.ZERO)
		for i in 6:
			for j in range(1, lalin.lajur[i].size()):
				var a: Lalin.Kendaraan = lalin.lajur[i][j - 1]
				var b: Lalin.Kendaraan = lalin.lajur[i][j]
				tabrak = tabrak or a.s - b.s < (a.panjang + b.panjang) / 2
			if di_zebra and i < 3:
				for j in lalin.lajur[i].size():
					var v: Lalin.Kendaraan = lalin.lajur[i][j]
					var moncong: float = v.s + v.panjang / 2
					if moncong > Lahan.ZEBRA.position.x and dulu[i].any(func(s: float) -> bool: return s + v.panjang / 2 <= Lahan.ZEBRA.position.x - 24 and absf(s - v.s) < 6):
						lewat = true
			berhenti += lalin.lajur[i].filter(func(v: Lalin.Kendaraan) -> bool: return v.jenis == "bus" and v.henti > 0).size()
	cek(not tabrak, "kendaraan tidak saling tembus")
	cek(not lewat, "kendaraan menunggu saat Raka di zebra cross")
	cek(berhenti > 0, "bus berhenti di halte")
	var kejadian := {"marah": 0, "motor": 0, "mobil": 0, "bus": 0}
	lalin.marah.connect(func(_v: Lalin.Kendaraan) -> void: kejadian["marah"] += 1)
	lalin.menabrak.connect(func(v: Lalin.Kendaraan) -> void: kejadian[v.jenis] += 1)
	for n in 60 * 30:
		lalin.maju(1 / 60.0, Vector2(2060, [510, 582, 665, 990, 1072, 1145][n / 300]))
	cek(kejadian.values().max() == 0, "di zebra cross tidak dimarahi dan tidak tertabrak")
	for y: float in [510.0, 582.0, 665.0]:
		for n in 60 * 20:
			var dulu_tabrak: int = kejadian["motor"] + kejadian["mobil"] + kejadian["bus"]
			lalin.maju(1 / 60.0, Vector2(2900, y))
			if kejadian["motor"] + kejadian["mobil"] + kejadian["bus"] > dulu_tabrak:
				break
	cek(kejadian["marah"] >= 3 and kejadian["motor"] == 1 and kejadian["mobil"] + kejadian["bus"] == 2, "diam di aspal: diklakson, lalu tertabrak motor dan mobil")
	cek(DataGame.nilai("jalanan", "biaya_rs/mobil") == 1000000 and DataGame.nilai("jalanan", "biaya_rs/motor") == 500000, "biaya rumah sakit: mobil 1 juta, motor 500 ribu")

	Lahan.tingkat = 1
	cek([500, 900, 1300, 1600].all(func(x: int) -> bool: return range(440, 1210, 3).all(func(y: int) -> bool: return Lahan.bisa_diinjak(Vector2(x, y), []))), "dari halte awal bisa langsung menyeberang ke dua sisi")

	cek(Hud.bagi_suasana(24, {"senang": 5, "biasa": 3, "marah": 1}) == [24, 13, 8, 3] and Hud.bagi_suasana(5, {"senang": 0, "biasa": 0, "marah": 0}) == [5, 5, 0, 0] and Hud.bagi_suasana(1, {"senang": 0, "biasa": 1, "marah": 1}) == [1, 0, 0, 1], "panel penumpang: senang, biasa, dan marah selalu pas dengan jumlahnya")

	print("Macet dan banjir")
	var arus := {}
	for apa: String in ["lancar", "macet", "banjir"]:
		seed(7)
		var lj := Lalin.new()
		lj.siapkan(null, ["byd", "byd"])
		for n in 60 * 60: lj.maju(1 / 60.0, Vector2.ZERO)
		lj.macet = apa == "macet"
		lj.banjir = apa == "banjir"
		var laju_rata := 0.0
		var tembus := false
		var di_banjir := 0
		var diam := {}
		var diam_lama := 0
		for n in 60 * 120:
			lj.maju(1 / 60.0, Vector2.ZERO)
			for i in 6:
				for j in lj.lajur[i].size():
					var v: Lalin.Kendaraan = lj.lajur[i][j]
					laju_rata += v.laju / 400000
					diam[v] = diam.get(v, 0) + 1 if v.laju < 3 else 0
					diam_lama = maxi(diam_lama, diam[v])
					if j > 0: tembus = tembus or lj.lajur[i][j - 1].s - v.s < (lj.lajur[i][j - 1].panjang + v.panjang) / 2
					var xk := Lalin.x_dari(v.s, Lalin.LAJUR[i]["arah"])
					if n > 60 * 25 and xk > -60 and xk < 430: di_banjir += 1
		arus[apa] = laju_rata
		if apa == "macet": cek(diam_lama < 60 * 15, "macet merayap, tidak ada yang diam lama di satu titik (paling lama %d detik)" % (diam_lama / 60))
		cek(not tembus and (di_banjir == 0) == (apa == "banjir"), "%s: kendaraan tidak saling tembus%s" % [apa, ", tidak ada yang lewat genangan" if apa == "banjir" else ""])
		lj.free()
	cek(arus["macet"] < arus["lancar"] * 0.75 and arus["banjir"] < arus["macet"], "jam kerja jalan melambat, banjir macet parah")
	for dua: bool in [false, true]:
		seed(7)
		Lahan.kedua = dua
		Lahan.tingkat = 7
		var lz := Lalin.new()
		lz.siapkan(null, ["byd", "byd"], [1, -1])
		var az := Antrean.new("utama2" if dua else "utama1")
		root.add_child(az)
		az.keadaan = di_halte(az.id, 7)
		az.lalin = lz
		az._data = az._data.duplicate()
		az._data["ojek"] = 1.0
		az.keadaan.armada = ["byd", "byd"]
		az.keadaan.sudah_mulai = true
		az.atur_jumlah(16, 16)
		var ketabrak := 0
		var sampai := 0
		var jalan_bebas := 0.0
		var ojek := false
		for n in 60 * 150:
			az.keadaan.menunggu = 12
			lz.maju(1 / 60.0, Vector2.ZERO, az.menyeberang())
			az.maju(1 / 60.0, {}, Vector3.ZERO, az.keadaan, 1.0)
			ojek = ojek or az._ojek != null
			jalan_bebas += 1.0 if az.menyeberang().is_empty() else 0.0
			for p in az.orang:
				var zp := Vector2(p.gambar.position.x, p.gambar.position.z)
				if p.keadaan == "antre" and p != az._diantar and Antrean._di_zebra(zp) and lz.di_titik(Lahan.ke_halte(zp * Lahan.METER)): ketabrak += 1
		sampai = az.baris[1].filter(func(p: Antrean.Penumpang) -> bool: return p.jalur.is_empty()).size() + az.baris[-1].filter(func(p: Antrean.Penumpang) -> bool: return p.jalur.is_empty()).size()
		cek(ketabrak == 0 and sampai >= 8 and jalan_bebas > 60 * 60 and ojek != dua, "halte %d: penumpang menyeberang bergiliran tanpa ditabrak dan sampai di peron, ojek hanya ke halte pertama (%d, %d, %d)" % [2 if dua else 1, ketabrak, sampai, jalan_bebas / 60])
		var kiri := az.orang.map(func(p: Antrean.Penumpang) -> int: return p.gambar._gaya_hujan)
		cek(kiri.all(func(g: int) -> bool: return g != 1), "halte %d: payung ditutup di bawah atap" % (2 if dua else 1)) if az.orang.all(func(p: Antrean.Penumpang) -> bool: return p.keadaan == "luar" or p.jalur.is_empty()) else null
		az.queue_free()
		lz.free()
	Lahan.tingkat = 3
	var teduh_uji := Antrean.new("utama1")
	cek([Vector2(42, 21.7), Vector2(42, 19.4), Vector2(Halte.X1 - 3, 21), Vector2(52, 21)].all(teduh_uji._teduh) and not teduh_uji._teduh(Vector2(60, 21)), "jalur keluar, ramp, peron, dan zebra tengah semuanya beratap")
	teduh_uji.free()
	Lahan.kedua = false
	Lahan.tingkat = 1

	print("Antrean")
	for t: int in [2, 7]:
		Lahan.tingkat = t
		var an := Antrean.new("utama1")
		root.add_child(an)
		an.lalin = Lalin.new()
		an.lalin.siapkan()
		for l in an.lalin.lajur: l.clear()
		an._acak.seed = 3
		an.atur_jumlah(20, 12)
		var ka := di_halte("utama1", t)
		ka.armada = ["byd", "byd"]
		an.keadaan = ka
		var barat := -1
		ka.sudah_mulai = true
		ka.menunggu = 12
		var naik := {}
		var curang := false
		var turun := false
		var melayang := false
		var hilang_di_halte := false
		var lewat_zebra := false
		var tampak := {}
		for n in 60 * 130:
			var w := n / 60.0
			# Bus tiap 40 detik, pintu terbuka 7,5 detik, hanya ke timur; sisi barat dibiarkan menunggu.
			var buka := fmod(w, 40.0)
			var dulu_hari := ka.penumpang_hari
			ka.menit = 9 * 60
			ka.maju_waktu(1 / 60.0)
			curang = curang or ka.penumpang_hari != dulu_hari
			an.maju(1 / 60.0, {1: ["byd", 7.5 - buka] if buka < 7.5 else []}, Vector3(19, 0, 20), ka, 0.0)
			for p in an.orang:
				if p.keadaan == "naik":
					naik[p] = true
			curang = curang or (ka.penumpang_hari > dulu_hari and not an.orang.any(func(p: Antrean.Penumpang) -> bool: return p.keadaan == "naik"))
			for p in an.orang:
				turun = turun or p.keadaan == "pulang"
				melayang = melayang or p.gambar.visible and (p.gambar.position.y > 1.11 or absf(p.gambar.position.y - Antrean._tinggi(p.sisi, Vector2(p.gambar.position.x, p.gambar.position.z))) > 0.4)
				var gp := p.gambar.position
				if n > 0 and tampak.has(p) and tampak[p][0] != p.gambar.visible and tampak[p][1] != "naik" and not (p.gambar.visible and p.keadaan == "pulang"):
					hilang_di_halte = hilang_di_halte or absf(gp.z - 20.7) < 9
				lewat_zebra = lewat_zebra or Antrean._di_zebra(Vector2(gp.x, gp.z))
				tampak[p] = [p.gambar.visible, p.keadaan]
		cek(naik.size() >= 5 and turun, "tingkat %d: penumpang antre, naik satu-satu, dan ada yang turun" % t)
		cek(an.baris[barat].size() > 0 and an.baris[barat].all(func(p: Antrean.Penumpang) -> bool: return p.keadaan == "antre") and an.baris[barat].any(func(p: Antrean.Penumpang) -> bool: return p.marah), "tingkat %d: yang kelamaan menunggu jadi marah" % t)
		cek(not curang and ka.penumpang_hari >= 5 and ka.masuk_hari == ka.penumpang_hari * 15000, "tingkat %d: penumpang dan uang bertambah hanya saat ada yang naik" % t)
		cek(absi(an.jumlah_antre() - int(ka.menunggu)) <= 2 or an.jumlah_antre() >= 9, "tingkat %d: antrean di layar sama dengan angka Menunggu" % t)
		cek(not hilang_di_halte and lewat_zebra, "tingkat %d: penumpang jalan kaki lewat zebra cross, tidak muncul atau hilang di halte" % t)
		cek(not melayang and an.orang.size() == 20, "tingkat %d: kaki penumpang di lantai, jumlahnya tetap" % t)
		an.atur_jumlah(40, 12)
		an.atur_jumlah(3, 12)
		cek(an.orang.size() == 3 and an.baris[1].size() + an.baris[-1].size() <= 3, "tingkat %d: jumlah penumpang bisa naik turun" % t)
		var wajah := an.orang[0]
		wajah.tunggu = 2; var w1 := an.suasana(wajah); wajah.tunggu = 30; var w2 := an.suasana(wajah); wajah.tunggu = 60
		cek([w1, w2, an.suasana(wajah)] == ["senang", "biasa", "marah"], "tingkat %d: wajah senang, biasa, lalu marah" % t)
		wajah.keadaan = "luar"; an._antre(wajah); wajah.tunggu = 60
		var asal := Vector3(500, 0, 500)
		var semula := wajah.gambar.position
		wajah.gambar.position = asal + Vector3(0, 0, -1.5)
		cek(an.terdekat(asal, PI) == wajah and Antrean.jarak_hadap(asal, PI, wajah.gambar.position) < Antrean.jarak_hadap(asal, PI, asal + Vector3(0, 0, 1)), "tingkat %d: F memilih orang yang dihadapi, bukan yang di belakang" % t)
		wajah.gambar.position = semula
		var boleh := an.pertanyaan(wajah).has("maaf")
		var kata := an.sapaan(wajah) + an.pamitan()
		for q: String in an.pertanyaan(wajah):
			kata += an.jawaban(wajah, q)
		cek(boleh and an.suasana(wajah) == "biasa" and not an.pertanyaan(wajah).has("maaf") and wajah.nama != "" and kata.all(func(b: Dictionary) -> bool: return b["teks"] != "" and not DataGame.teks(b["teks"]).contains("{")), "tingkat %d: bisa ngobrol sama penumpang, yang marah reda setelah dimintai maaf" % t)
		cek(an.tema(99, ka, 0) == "marah" and an.tema(30, ka, 0) == "kesal", "tingkat %d: ucapan ikut lama menunggu" % t)
		an.atur_jumlah(8, 12, 8)
		ka.menunggu = 8
		var pr := Pramusapa.new(Orang.new("pramusapa1"), 0)
		root.add_child(pr.gambar)
		var rumah := pr.gambar.position
		# Pilih antrean tetap agar tes patroli tidak bergantung pada kapan penumpang acak tiba.
		var antre_uji := Antrean.new("utama1")
		root.add_child(antre_uji)
		antre_uji.atur_jumlah(2, 12, 2)
		for i in 2:
			var p: Antrean.Penumpang = antre_uji.orang[i]
			p.keadaan = "antre"
			p.jalur.clear()
			p.gambar.position = Antrean.titik(Vector2(16.0 - 2.0 * i, 20.0))
			p.tunggu = 0
			p.dilayani = false
		var dilayani := {}
		var jauh := 0.0
		var pulang := false
		var jatuh := false
		for n in 60 * 100:
			pr.maju(1 / 60.0, antre_uji)
			if pr.melayani and pr._jalur.is_empty():
				dilayani[pr.melayani] = pr.gambar.position.distance_to(pr.melayani.gambar.position)
			jauh = maxf(jauh, pr.gambar.position.distance_to(rumah))
			pulang = pulang or not dilayani.is_empty() and pr.gambar.position.distance_to(rumah) < 0.1
			jatuh = jatuh or pr.gambar.position.y < 0 or pr.gambar.position.y > 1.1
		cek(dilayani.size() >= 2 and dilayani.values().max() < Pramusapa.SEKITAR and jauh > 3 and pulang and not jatuh, "tingkat %d: pramusapa keliling melayani lalu kembali ke pintu masuk (%d, %s)" % [t, dilayani.size(), pulang])
		pr._lepas()
		pr._jalur.clear()
		pr._bicara = 0
		pr.gambar.position = rumah
		antre_uji.free()
		var antre_tamu := Antrean.new("utama1")
		root.add_child(antre_tamu)
		antre_tamu.lalin = an.lalin
		antre_tamu.keadaan = ka
		antre_tamu.atur_jumlah(8, 12, 8)
		for i in 8:
			var p: Antrean.Penumpang = antre_tamu.orang[i]
			p.gambar.position = Antrean.titik(Vector2(17.0 + 0.1 * i, 20.5))
			p.jalur.clear()
			p.tunggu = 60
		antre_tamu.tamu = ["Uji"]
		antre_tamu.maju(1 / 60.0, {1: [], -1: []}, Vector3.ZERO, ka, 0.0)
		cek(antre_tamu.hitung_suasana()["marah"] == 0 and antre_tamu.hitung_suasana()["senang"] >= 5 and antre_tamu.pertanyaan(antre_tamu.orang[0]).has("tamu"), "tingkat %d: ada tamu istimewa, semua penumpang langsung senang" % t)
		for u: Variant in antre_tamu._data["ucapan"]["tamu"] + antre_tamu._data["obrolan"]["tamu"]:
			for kal: String in (u if u is Array else [u]):
				if antre_tamu._sebut_tamu(kal).contains("{"): cek(false, "ucapan tamu bolong: " + kal)
		antre_tamu.tamu = []
		for p in antre_tamu.orang: p.tunggu = 60
		var laju := 0.0
		for n in 60 * 60:
			var dulu := pr.gambar.position
			if antre_tamu.hitung_suasana()["marah"] == 0: break
			pr.maju(1 / 60.0, antre_tamu)
			laju = maxf(laju, dulu.distance_to(pr.gambar.position) * 60)
		cek(antre_tamu.hitung_suasana()["marah"] == 0 and laju > 3, "tingkat %d: pramusapa lari menenangkan yang marah" % t)
		antre_tamu.free()
		pr.gambar.queue_free()
		cek(an._dilayani() == [1, -1], "tingkat %d: halte utama hanya untuk bus besar" % t)
		an.lalin.free()
		an.queue_free()
	cek([1, -1].all(func(a: int) -> bool: return Lahan.bisa_diinjak(Antrean.pintu(a * 2) * Lahan.METER, []) and Lahan.tinggi(Antrean.pintu(a * 2) * Lahan.METER) < 0.3), "bus stop kecil ada di trotoar")
	cek(Lahan.terjal(Vector2(1400, 780), Vector2(1400, 830)) and Lahan.terjal(Vector2(1310, 890), Vector2(1345, 890)) and range(1310, 1420, 5).all(func(x: int) -> bool: return not Lahan.terjal(Vector2(x, 842), Vector2(x + 5, 842)) and Lahan.bisa_diinjak(Vector2(x, 842), [])) and range(1310, 1690, 5).all(func(x: int) -> bool: return not Lahan.terjal(Vector2(x, 776), Vector2(x + 5, 776))), "ramp dan tangga bisa dilewati, tapi tidak bisa jatuh dari sisinya")
	for s: int in [1, -1, 2, -2]:
		cek(range(2, 80).all(func(x: int) -> bool: return absf(x - Antrean.pintu(s).x) < 1 or [8.9, 32.2].all(func(z: float) -> bool: return Antrean._tinggi(s, Vector2(x, z)) < 0.2)), "jalur %d: tidak ada yang terbang di trotoar" % s)
	for t: Array in [[2, 0], [5, 0], [7, 1], [7, 3]]:
		Lahan.tingkat = t[0]; Lahan.gate = t[1]
		var ramai := Antrean.new("utama1"); root.add_child(ramai)
		var kr := di_halte("utama1", t[0]); kr.menunggu = 14.0; kr.armada = ["byd", "byd"]; kr.sudah_mulai = true
		ramai.keadaan = kr; ramai.lalin = Lalin.new(); ramai.lalin.siapkan()
		for l in ramai.lalin.lajur: l.clear()
		ramai.atur_jumlah(24, 24, 0)
		var tempel := 0; var sampel := 0
		for n in 60 * 100:
			kr.menunggu = 14.0
			ramai.maju(1 / 60.0, {1: [], -1: []}, Vector3.ZERO, kr, 0.0)
			if n % 30 == 0:
				for i in ramai.orang.size():
					for j in i:
						var a := ramai.orang[i]; var b := ramai.orang[j]
						if a.keadaan != "luar" and b.keadaan != "luar" and a.gambar.visible and b.gambar.visible and a.arah.dot(b.arah) > 0.3:
							sampel += 1
							if a.gambar.position.distance_to(b.gambar.position) < 0.35: tempel += 1
		var sampai: int = ramai.orang.filter(func(o: Antrean.Penumpang) -> bool: return o.keadaan == "antre" and o.jalur.is_empty()).size()
		cek(sampel > 200 and tempel < sampel * 0.03 and sampai >= 10, "tingkat %s: penumpang tidak jalan menempel (%d dari %d), %d sampai" % [t, tempel, sampel, sampai])
		ramai.lalin.free(); ramai.queue_free()
		for s: int in [1, -1]:
			var masuk: Array = [Antrean.MASUK] + Antrean.jalan_masuk(s, 1 if t[1] > 1 else 0)
			var keluar := Antrean.jalan_keluar(s)
			for ruas: Array in [masuk, keluar]:
				for i in ruas.size() - 1:
					for n in 40:
						var q: Vector2 = (ruas[i] as Vector2).lerp(ruas[i + 1], n / 40.0) * Lahan.METER
						if not Lahan.bisa_diinjak(q, []) or Lahan.terjal(q, (ruas[i] as Vector2).lerp(ruas[i + 1], (n + 1) / 40.0) * Lahan.METER): cek(false, "jalur penumpang tingkat %s menabrak di %s" % [t, q])
	Lahan.gate = 0
	Lahan.tingkat = 1

	cek(DataGame.ambil("makanan")["penjual"].values().all(func(p: Dictionary) -> bool: return p["menu"].all(func(m: Array) -> bool: return ResourceLoader.exists(Hud.gambar_menu(m[0])))), "semua menu punya gambar")

	print("Preman")
	var ap := RandomNumberGenerator.new()
	ap.seed = 5
	var kp := Keadaan.new()
	kp.menit = 9 * 60
	cek(not kp.cek_preman(ap) and kp.preman_nanti < 0, "sebelum halte jalan preman tidak datang")
	kp.sudah_mulai = true
	cek(not kp.cek_preman(ap) and kp.preman_nanti >= kp.sekarang() + 8 * 60 and kp.preman_nanti <= kp.sekarang() + 30 * 60, "jadwal datangnya acak")
	var minta := []
	for i in 300:
		kp.preman_nanti = 0
		kp.preman = {}
		kp.cek_preman(ap)
		minta.append(int(kp.preman["minta"]))
	cek(minta.min() >= 25000 and minta.max() <= 500000 and minta.min() < 60000 and minta.max() > 460000, "minta Rp25 ribu sampai Rp500 ribu, acak")
	kp.kas = 1000
	cek(not kp.bayar_preman(ap) and kp.kas == 1000 and not kp.preman.is_empty(), "uang kurang: dia belum pergi")
	kp.kas = 1000000
	var harga := int(kp.preman["minta"])
	cek(kp.bayar_preman(ap) and kp.kas == 1000000 - harga and kp.preman.is_empty() and kp.kacau == 0, "dibayar: langsung pergi")
	cek(kp.peluang_usir() == 0, "tanpa security tidak bisa mengusir")
	for i in 4:
		kp.pegawai.append({"nama": "P%d" % i, "jabatan": "security", "bintang": 5, "gaji": 1})
	cek(kp.peluang_usir() > 0.9, "security bagus: hampir pasti terusir")
	var pr := Preman.new()
	root.add_child(pr)
	var bunyi := []
	for ditolak: bool in [false, true]:
		kp.preman = {"minta": 25000, "mulai": kp.sekarang(), "ditolak": ditolak}
		for i in 900: pr.maju(0.1, kp, Vector3.ZERO)
		bunyi.append(pr._suara.stream == SuaraKota.ambil(["preman_datang", "preman_ditolak"][int(ditolak)]))
	cek(bunyi == [true, true], "suara preman: akamsi1 waktu datang, akamsi2 kalau tidak dilayani")
	pr.free()
	kp.preman = {}
	kp.preman_nanti = 0; kp.menunggu = 40
	cek(kp.cek_preman(ap) and not kp.cek_preman(ap), "preman datang satu kali")
	kp.jalankan(101, true)
	cek(kp.preman["ditolak"], "didiamkan terlalu lama = ditolak")
	kp.jalankan(75, true)
	cek(kp.pegawai_bertahan().size() in [1, 2, 3] and kp.menunggu > 0 and not kp.preman_bosan(ap), "pegawai dan penumpang pergi sedikit-sedikit")
	var ulang := Keadaan.dari_kamus(JSON.parse_string(JSON.stringify(kp.ke_kamus())))
	cek(ulang.kacau == kp.kacau and ulang.preman["ditolak"] and ulang.menunggu == kp.menunggu, "preman ikut tersimpan")
	kp.jalankan(80, true)
	cek(kp.pegawai_bertahan().is_empty() and kp.menunggu == 0 and kp.permintaan() == 0 and kp.pegawai.size() == 4, "akhirnya halte kosong, pegawai tidak dipecat")
	cek(kp.preman_bosan(ap) and kp.preman.is_empty(), "halte kosong: preman pergi")
	kp.jalankan(61, true); kp.jalankan(10, true)
	cek(kp.kacau == 0 and kp.pegawai_bertahan().size() == 4 and kp.menunggu > 0, "sejam kemudian halte pulih")

	print("Seragam")
	for j: Dictionary in DataGame.ambil("halte")["pegawai"]["jabatan"]:
		cek(j["model"].all(func(m: String) -> bool: return ResourceLoader.exists("res://aset/model/%s.glb" % m)) and j["perempuan"].all(func(n: String) -> bool: return n in j["calon"]) and j["calon"].all(func(n: String) -> bool: return not n.begins_with("Bu ") or n in j["perempuan"]), "seragam dan jenis kelamin " + j["nama"])

	print("Suara jalanan")
	var ojek := range(Armada.MOTOR.size()).map(func(n: int) -> Armada: return Armada.motor(n))
	cek(ojek.filter(func(o: Armada) -> bool: return o.menawar).size() == 2 and SuaraKota.ambil("ojek") != null, "ojek kosong menawarkan diri, yang membonceng penumpang tidak")
	for o: Armada in ojek:
		o.free()
	var tahu := Armada.tahu_bulat()
	cek(tahu.find_children("*", "AudioStreamPlayer3D", true, false).size() == 1 and SuaraKota.ambil("tahu_bulat", true).loop, "mobil Tahu Bulat membawa pengeras suara")
	tahu.free()

	print("Jalan layang")
	var rapat := false
	var nyangkut := false
	for x in range(int(Lahan.RUNCING.x), int(Lahan.LAYANG) + 1200, 20):
		var bus_y := Lalin.y_di("bus", 2, x)
		rapat = rapat or Lalin.y_di("mobil", 2, x) - 36 < 582 + 17 or Lalin.y_di("mobil", 3, x) + 36 > 1072 - 17 or Lalin.y_di("bus", 3, x) - bus_y < 100
		nyangkut = nyangkut or Lahan.TENGAH_JALAN - Lahan.setengah_median(x) < bus_y + 50 or (x >= Lahan.LAYANG and (bus_y - 50 < Lahan.LAYANG_Y.x + 12 or Lalin.y_di("mobil", 2, x) + 36 > Lahan.LAYANG_Y.x))
	cek(not rapat and not nyangkut, "bus masuk jalan layang, mobil menepi, tidak saling serempet")
	var bus := Lalin.Kendaraan.new()
	bus.jenis = "bus"
	bus.lewat = "bus"
	bus.panjang = 480
	bus.gambar = Armada.bus("byd")
	lalin._letakkan(bus, 2, Lahan.LAYANG + 1500)
	var di_atas := bus.gambar.position.y
	lalin._letakkan(bus, 2, -2000)
	cek(di_atas > 1.5 and bus.gambar.position.y == 0 and is_equal_approx(bus.gambar.position.z, 665 / Lahan.METER) and bus.gambar.rotation == Vector3.ZERO, "bus dari jalan layang turun lagi saat dipakai ulang")
	cek(Lalin._kotak(bus).has_point(bus.gambar.position + Vector3(5, 2, 1)) and not Lalin._kotak(bus).has_point(bus.gambar.position + Vector3(0, 2, 2)), "kamera mengenali badan bus")
	bus.gambar.free()
	var induk := Node3D.new()
	var lb := Lalin.new()
	lb.siapkan(induk, ["kecil", "kecil"])
	lb.atur_bus(["kecil", "byd", "diesel"])
	var angkot := lb._kendaraan("bus:mikro", Lalin.LAJUR[2])
	lb._letakkan(angkot, 2, Lahan.LAYANG + 1500)
	cek(angkot.gambar.position.y == 0 and angkot.gambar.position.z * Lahan.METER + 36 < Lahan.LAYANG_Y.x, "angkot tidak naik jalan layang")
	cek(Lahan.tinggi(Vector2(2250, 740)) > 0 and Lahan.tinggi(Vector2(3700, 740)) > 0 and Lahan.tinggi(Vector2(4700, 740)) == 0 and Lahan.tinggi(Vector2(4700, 827)) > 0 and Lahan.tinggi(Vector2(5000, 827)) > 0 and Lahan.tinggi(Vector2(5000, 850)) == 0, "median meruncing jadi separator")
	cek(Lahan.tinggi(Vector2(200, 827)) == 0 and Lahan.tinggi(Vector2(-300, 827)) > 0 and Lahan.tinggi(Vector2(344, 740)) > 0 and range(440, 1210, 3).all(func(y: int) -> bool: return Lahan.bisa_diinjak(Vector2(225, y), []) and not Lahan.menyeberang_liar(Vector2(225, y))), "zebra depan kampus bisa dilewati sampai seberang")
	cek([0, 2, 3, 5].map(func(i: int) -> Array: return lb.lajur[i].filter(func(v: Lalin.Kendaraan) -> bool: return v.jenis == "bus").map(func(v: Lalin.Kendaraan) -> String: return v.model)) == [["kecil"], ["diesel"], ["byd"], []], "bus di jalan sama dengan armada, bus kecil di lajur kiri")
	lb.free(); induk.free()
	lalin.free()
	cek(Lahan.tinggi_layang(Lahan.LAYANG - 100) == 0 and Lahan.tinggi_layang(Lahan.LAYANG + 1200) > 1.5, "jalan layang menanjak setelah ruko")

	print("Pejalan kaki")
	var pj := Pejalan.new()
	pj.siapkan(1570)
	var di_trotoar := true
	var terdekat := INF
	for n in 60 * 90:
		pj.maju(1 / 60.0, Vector2(1570, 345), Vector3(1e6, 0, 0))
		for o in pj.orang:
			di_trotoar = di_trotoar and o.p.y >= Pejalan.TROTOAR[o.sisi][0] and o.p.y <= Pejalan.TROTOAR[o.sisi][1] and o.p.x > -200 and o.p.x < 4200
			terdekat = minf(terdekat, o.p.distance_to(Vector2(1570, 345)))
	cek(di_trotoar, "pejalan kaki tetap di trotoar")
	cek(terdekat > 15, "pejalan kaki minggir dari pemain (%.0f px)" % terdekat)
	for jenis: String in ["sd", "smp", "sma", "bocah", "mahasiswa", "kantor", "fans"]:
		cek(Pejalan.KELOMPOK.any(func(g: Array) -> bool: return str(g[0]).begins_with(jenis)), "ada " + jenis)
	pj.free()

	print("Toko dan IGRAM")
	var kt := Keadaan.new()
	kt.kas = 20000000
	var isi_toko: Dictionary = DataGame.ambil("toko")
	var titik_toko := true
	for t: String in isi_toko:
		titik_toko = titik_toko and Lahan.bisa_diinjak(Lahan.kasir(t), []) and _nyambung(Lahan.pintu(t) + Vector2(0, 80), Lahan.kasir(t)) and Lahan.di_ruang(Lahan.kasir(t)) == t
		for b: Dictionary in isi_toko[t]["barang"]:
			if b["id"] == "hp_awal": continue  # sudah punya dari awal
			var kas_toko := kt.kas
			kt.kas = int(b["harga"]) - 1
			var ditolak := not kt.beli_barang(b)
			kt.kas = kas_toko + int(b["harga"])
			cek(ditolak and kt.beli_barang(b) and kt.kas == kas_toko and kt.beli_barang(b) and kt.kas == kas_toko and (not b.has("pakai") or kt.sedang_dipakai(b)), "beli lalu pakai: " + b["nama"])
	cek(titik_toko and kt.level_hp() == 4 and Keadaan.new().level_hp() == 1 and kt.kamera_hp() > Keadaan.new().kamera_hp(), "semua toko bisa didatangi, HP terbaik yang dipakai, dari awal sudah punya HP")
	var acak_ig := RandomNumberGenerator.new()
	acak_ig.seed = 4
	for tanda: String in DataGame.ambil("igram")["caption"]:
		var sebut := {"tamu": "Uji"} if tanda == "tamu" else {}
		var kap := kt.igram.caption([tanda], sebut, acak_ig)
		kt.igram.unggah(kt, [tanda], kap, sebut, acak_ig)
		cek(not (kap + JSON.stringify(kt.igram.posting[0]["komentar"]).replace("{\"", "")).contains("{") and kt.igram.posting[0]["komentar"].size() >= 3, "foto %s: caption dan komentarnya terisi" % tanda)
	var kini_ig := kt.sekarang()
	cek(kt.igram.pengikut == 0 and kt.igram.komentar(kt.igram.posting[0], kini_ig).is_empty(), "komentar tidak langsung datang")
	cek(kt.igram.maju(kini_ig, kini_ig + 400) > 20 and kt.igram.pengikut > 50 and kt.igram.maju(kini_ig + 400, kini_ig + 800) == 0, "pengikut dan komentar bertambah, tidak dihitung dua kali")
	var ikut := kt.igram.pengikut
	var km: Dictionary = kt.igram.posting[0]["komentar"][0]
	kt.igram.balas(km, acak_ig)
	kt.igram.balas(km, acak_ig)
	cek(km["balas"] != "" and kt.igram.pengikut > ikut and kt.igram.pengikut <= ikut + 3, "komentar dibalas sekali saja")
	for n in 20: kt.igram.unggah(kt, ["jalan"], "x", {}, acak_ig)
	var pulih := Keadaan.dari_kamus(JSON.parse_string(JSON.stringify(kt.ke_kamus())))
	cek(kt.igram.posting.size() == 12 and pulih.igram.pengikut == kt.igram.pengikut and pulih.igram.posting.size() == 12 and pulih.barang == kt.barang and pulih.tokoh == kt.tokoh, "barang dan IGRAM ikut tersimpan")
	cek(Igram.dari_kamus("rusak").posting.is_empty() and Igram.dari_kamus({"posting": [1, {"id": 1}]}).posting.is_empty(), "simpanan IGRAM yang rusak dibuang")
	for m: String in ["mikro", "kecil", "diesel", "byd", "sag_merah"]:
		var bis := Armada.bus(m)
		var tutup_x: Vector3 = bis._pintu[0].position + bis._pintu[0].rotation
		for n in 30: bis.buka_pintu(true, 0.05)
		var terbuka: bool = (bis._pintu[0].position + bis._pintu[0].rotation).distance_to(tutup_x) > 0.7
		for n in 30: bis.buka_pintu(false, 0.05)
		cek(terbuka and (bis._pintu[0].position + bis._pintu[0].rotation).distance_to(tutup_x) < 0.01, "pintu %s membuka lalu menutup" % m)
		bis.free()

	for ke: Array in [[false, 1], [false, 7], [true, 1], [true, 7]]:
		Lahan.kedua = ke[0]; Lahan.tingkat = ke[1]
		for q: Vector2 in [Vector2(-60, -39), Vector2(60, -39), Vector2(-60, 33), Vector2(60, 33), Vector2(-126, 89), Vector2(-34, 89)]:
			var di := Lahan.dirman() + q
			if q.y > 80 or Lahan.tenda_ada(): cek(absf(di.y - Lahan.TENGAH_JALAN) < Lahan.setengah_median(di.x) and not Lahan.ZEBRA.has_point(di), "tenda Pak Dirman tidak di jalan %s %s" % [ke, di])
	Lahan.kedua = false; Lahan.tingkat = 1
	print("Halte Utama 2")
	Lahan.tingkat = 7
	Lahan.kedua = true
	for t: int in [1, 2, 7]:
		Lahan.tingkat = t
		var titik := [Vector2(2470, 875)]
		var sudah := {}
		while not titik.is_empty():
			var p: Vector2 = titik.pop_back()
			for arah: Vector2 in [Vector2(8, 0), Vector2(-8, 0), Vector2(0, 8), Vector2(0, -8)]:
				if not sudah.has(p + arah) and p.x + arah.x > 2430 and p.x + arah.x < 3800 and absf(Lahan.tinggi(p + arah) - Lahan.tinggi(p)) < 0.2 and Lahan.bisa_diinjak(p + arah, []):
					sudah[p + arah] = true
					titik.append(p + arah)
		cek(sudah.keys().any(func(p: Vector2) -> bool: return p.x > 3700) and (t == 1 or Lahan.tinggi(Vector2(3300, 830)) == Halte.LANTAI) and Lahan.tinggi(Vector2(800, 830)) == Halte.LANTAI, "halte kedua tingkat %d: bisa masuk sampai ujung, halte pertama tetap berdiri" % t)
		cek((t >= 2 or Lahan.bisa_diinjak(Lahan.dirman() + Vector2(0, 30), [])) and Lahan.tenda_ada() == (t < 2) and Lahan.bisa_diinjak(Preman.titik(), []), "halte kedua tingkat %d: Pak Dirman dan preman bisa didatangi" % t)
	var ld := Lalin.new()
	ld.siapkan(null, ["byd", "byd", "kecil", "kecil"], [1, -1, 2, -2])
	ld.buka = Keadaan.URUTAN
	Lahan.kedua = false
	var singgah := {}
	for n in 60 * 300:
		ld.maju(1 / 60.0, Vector2.ZERO)
		for id: String in Keadaan.URUTAN:
			for sisi: int in {"utara": [2], "selatan": [-2]}.get(id, [1, -1]):
				if not ld.bus_berhenti(sisi, id).is_empty(): singgah["%s %d" % [id, sisi]] = true
	cek(singgah.size() == 6, "satu bus singgah di semua halte yang dilewatinya: %s" % ", ".join(singgah.keys()))
	ld.free()
	Lahan.kedua = false
	Lahan.tingkat = 1

	print("Pinggir jalan dan pejalan")
	for id: String in ["utara", "selatan"]:
		var kpg := di_halte(id, 5); kpg.armada = ["kecil", "mikro", "kecil", "mikro"]; kpg.tempat["selatan"]["level"] = 5
		var ap2 := Antrean.new(id); root.add_child(ap2); ap2.keadaan = kpg
		ap2.lalin = Lalin.new(); ap2.lalin.siapkan()
		for l in ap2.lalin.lajur: l.clear()
		ap2.atur_jumlah(8, 8, 0)
		var s: int = kpg.baris()[0]
		var naik_p := {}
		for n in 60 * 100:
			kpg.menunggu = 8
			var w := fmod(n / 60.0, 30.0)
			ap2.maju(1 / 60.0, {s: ["kecil", 7.5 - w] if w < 7.5 else []}, Vector3.ZERO, kpg, 0.0)
			for p in ap2.orang:
				if p.keadaan == "naik": naik_p[p] = true
		cek(naik_p.size() >= 3 and kpg._t["orang"] > 0 and ap2.baris.keys() == [s] and not ap2._tujuan(s).is_empty(), "%s: penumpang antre dan naik di bus stop-nya sendiri (%d orang)" % [id, naik_p.size()])
		ap2.lalin.free(); ap2.queue_free()
	for kel: Array in Pejalan.KELOMPOK:
		for m: String in kel:
			if not ResourceLoader.exists("res://aset/model/%s.glb" % m) or Pejalan.obrolan(m).is_empty(): cek(false, "pejalan tidak lengkap: " + m)
	for jenis_p: String in DataGame.ambil("pejalan"):
		for o: Array in DataGame.ambil("pejalan")[jenis_p]:
			for b: Dictionary in o:
				if DataGame.teks(b["teks"]).contains("{"): cek(false, "ucapan pejalan bolong: " + b["teks"])

	print("Merek dan dialog")
	var semua := ""
	var bab: Dictionary = DataGame.ambil("dialog/bab1")
	for id: String in bab:
		if id == "tokoh":
			continue
		for b: Dictionary in bab[id]:
			semua += DataGame.teks(b["teks"], {"proyek": "x", "kapan": "x", "puas": "x", "modal": "x", "sewa": "x", "biaya": "x", "penabrak": "x", "jadi": "x", "level": "x", "kurang": "x", "banyak": "x", "tempat": "x", "misi": "x", "harga": "x", "jam": "x", "bus": "x", "jumlah": "x"})
			cek(bab["tokoh"].has(b["siapa"]), "tokoh dikenal di " + id) if not bab["tokoh"].has(b["siapa"]) else null
	cek(not semua.contains("{"), "tidak ada penanda yang belum terisi")
	var profil: Dictionary = DataGame.ambil("merek")["profil"]
	var asli: Dictionary = profil["asli"]
	cek(asli.keys() == profil["aman"].keys(), "dua profil punya kunci yang sama")
	for sisi: String in DataGame.ambil("gedung"):
		for b: Dictionary in DataGame.ambil("gedung")[sisi]:
			if b.get("papan", {}).has("kunci") and not asli.has(b["papan"]["kunci"]):
				cek(false, "papan tanpa nama: " + str(b["papan"]["kunci"]))
	DataGame.ambil("merek")["aktif"] = "aman"
	var bocor := JSON.stringify(profil["aman"])
	for id: String in bab:
		if id != "tokoh":
			for b: Dictionary in bab[id]:
				bocor += DataGame.teks(b["teks"])
	for folder: String in ["scripts/logika", "scripts/dunia", "scripts/ui", "scenes/ui", "scenes/dunia", "data", "data/dialog"]:
		for nama in DirAccess.get_files_at("res://" + folder):
			if nama != "merek.json":
				bocor += FileAccess.get_file_as_string("res://%s/%s" % [folder, nama])
	for kunci: String in asli:
		# Nama tamu pendek dan bisa muncul di dalam kata lain, jadi dicari sebagai teks utuh.
		var kata: String = '"%s"' % asli[kunci] if kunci.begins_with("tamu_") else str(asli[kunci])
		cek(not bocor.to_lower().contains(kata.to_lower()), "nama asli tidak bocor: " + kata)
	cek(not bocor.to_lower().contains("masiv") and not bocor.to_lower().contains("soundfresh"), "nama band dan studio tidak bocor")
	cek(DataGame.rupiah(15000000) == "Rp15.000.000" and DataGame.rupiah(-500) == "-Rp500", "format rupiah")

	print("\n%s" % ("SEMUA LULUS" if gagal == 0 else "%d TES GAGAL" % gagal))
	await process_frame
	await process_frame
	Node.print_orphan_nodes()
	quit(1 if gagal else 0)
