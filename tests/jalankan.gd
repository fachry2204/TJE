extends SceneTree
## godot --headless --path . -s tests/jalankan.gd

var gagal := 0

func cek(syarat: bool, nama: String) -> void:
	print(("  ok     " if syarat else "  GAGAL  ") + nama)
	if not syarat:
		gagal += 1

func isi_semua(k: Keadaan, skor: Dictionary) -> void:
	for l in Keadaan.LANGKAH:
		for i in k.nilai[l].size():
			k.catat(l, i, skor[l])

func _init() -> void:
	Simpanan.jalur = "user://tes_simpanan.json"
	DataGame.jalur_cp = "user://tes_cp.json"
	DirAccess.remove_absolute(DataGame.jalur_cp)
	var rata90 := {"meteran": 90.0, "patok": 90.0, "pagar": 90.0, "rambu": 90.0}

	print("Skrip")
	for f in ["dunia", "logika", "ui"]:
		for n in DirAccess.get_files_at("res://scripts/" + f):
			if n.ends_with(".gd"):
				var skrip := load("res://scripts/%s/%s" % [f, n]) as GDScript
				cek(skrip != null and skrip.can_instantiate(), "%s/%s terbaca" % [f, n])

	print("Kualitas")
	cek(Keadaan.hasil(59) == "gagal", "59 gagal")
	cek(Keadaan.hasil(60) == "lulus", "60 lulus")
	cek(Keadaan.hasil(79) == "lulus", "79 lulus tanpa bonus")
	cek(Keadaan.hasil(80) == "bagus", "80 dapat bonus")
	cek(Keadaan.hitung_kualitas(100, 100, 100) == 100, "semua sempurna = 100")
	cek(Keadaan.hitung_kualitas(50, 80, 70) == 61, "bobot 60/25/15")

	print("Tokoh")
	var tk := Tokoh.rapikan({"nama": "  {judul}<Sari>  panjang sekali ", "kelamin": 9, "rambut": -4, "baju": 99, "kulit": 99})
	cek(tk["nama"] == "judulSari  pan" and tk["kelamin"] == 1 and tk["rambut"] == 0 and tk["baju"] == 2 and tk["kulit"] == 4, "nama dibersihkan, pilihan di luar daftar dipotong")
	cek(Tokoh.rapikan({"nama": "?!"})["nama"] == "Raka", "nama kosong memakai Raka")
	for g in 2:
		for b in 3:
			var p_tokoh := Tokoh.rapikan({"kelamin": g, "baju": b, "rambut": 5})
			cek(ResourceLoader.exists("res://aset/model/%s.glb" % Tokoh.model(p_tokoh)), "model ada: " + Tokoh.model(p_tokoh))
	var k_tokoh := Keadaan.new()
	k_tokoh.tokoh = tk
	cek(Keadaan.dari_kamus(JSON.parse_string(JSON.stringify(k_tokoh.ke_kamus()))).tokoh == tk, "dandanan ikut tersimpan")
	cek(Keadaan.dari_kamus({"tokoh": 5}).tokoh == Tokoh.bawaan(), "simpanan lama memakai Raka")

	print("Alur Tahap 1")
	var k := Keadaan.new()
	cek(k.langkah() == "temui" and k.kas == 15000000, "awal: temui Pak Dirman, kas 15 juta")
	k.mulai_proyek(); k.mulai_proyek()
	cek(k.kas == 13000000, "uang muka 3 juta masuk, bahan 5 juta keluar, sekali saja")
	cek(not k.catat("pagar", 0, 90), "langkah tidak bisa dilompati")
	cek(k.inspeksi().is_empty(), "inspeksi belum bisa sebelum selesai")
	isi_semua(k, rata90)
	cek(k.langkah() == "lapor", "semua langkah selesai: lapor")
	var h := k.inspeksi()
	cek(h["hasil"] == "bagus" and k.kas == 16000000 and k.reputasi == 5, "lulus bagus: sisa dana cair dan reputasi naik")
	cek(k.inspeksi().is_empty() and k.kas == 16000000, "dana tidak cair dua kali")

	print("Energi")
	k = Keadaan.new(); k.mulai_proyek(); k.catat("meteran", 0, 90)
	cek(k.energi == 97, "tiap pekerjaan mengurangi energi")
	k.pakai_energi(500)
	cek(k.energi == 0, "energi tidak minus")
	var kas_awal := k.kas
	cek(k.beli(["Nasi goreng", 20000.0, 50.0]) and k.energi == 50 and k.kas == kas_awal - 20000, "beli makan: energi naik, kas turun")
	k.kas = 1000
	cek(not k.beli(["Nasi goreng", 20000.0, 50.0]) and k.kas == 1000, "uang kurang tidak bisa beli")
	cek(Keadaan.dari_kamus(k.ke_kamus()).energi == 50 and Keadaan.dari_kamus({}).energi == 100, "energi tersimpan, simpanan lama penuh")
	k.ganti_hari()
	cek(k.energi == 100, "tidur mengisi energi")

	print("Gagal inspeksi")
	k = Keadaan.new(); k.mulai_proyek()
	isi_semua(k, {"meteran": 50.0, "patok": 10.0, "pagar": 40.0, "rambu": 25.0})
	h = k.inspeksi()
	cek(h["hasil"] == "gagal" and h["ulang"] == "patok" and k.kas == 13000000, "bagian terburuk dibongkar, dana ditahan")
	cek(k.langkah() == "patok", "kembali ke langkah patok")
	isi_semua(k, {"meteran": 0.0, "patok": 100.0, "pagar": 0.0, "rambu": 0.0})
	cek(k.langkah() == "lapor" and k.inspeksi()["hasil"] == "lulus", "setelah diulang bisa lulus")

	print("Waktu")
	k = Keadaan.new()
	cek(k.jam_teks() == "05.10", "hari pertama mulai 05.10")
	k.maju_waktu(45)
	cek(k.jam_teks() == "06.10", "45 detik = 1 jam")
	k.menit = 21 * 60 + 59
	cek(not k.maju_waktu(0.1) and k.maju_waktu(1.0), "22.00 tutup buku")
	k.ganti_hari()
	cek(k.hari == 2 and k.jam_teks() == "05.00", "hari baru mulai 05.00")

	print("Simpanan")
	k = Keadaan.new(); k.mulai_proyek(); k.catat("meteran", 0, 87.5); k.maju_waktu(100); k.posisi = Vector2(1200, 700); k.pernah_ngopi = true
	cek(Simpanan.simpan(k), "tersimpan")
	cek(JSON.stringify(Simpanan.muat().ke_kamus()) == JSON.stringify(k.ke_kamus()), "simpan lalu muat = sama")
	cek(not FileAccess.file_exists(Simpanan.jalur + ".tmp"), "file sementara tidak tertinggal")
	for isi: String in ["{rusak", "[]", "{\"versi\":99,\"keadaan\":{}}"]:
		var f := FileAccess.open(Simpanan.jalur, FileAccess.WRITE); f.store_string(isi); f.close()
		cek(Simpanan.muat() == null, "simpanan tidak sah ditolak: " + isi)
	var g := FileAccess.open(Simpanan.jalur, FileAccess.WRITE); g.store_string("{\"versi\":1,\"keadaan\":{\"kas\":7}}"); g.close()
	cek(Simpanan.muat().kas == 7 and Simpanan.muat().hari == 1, "kunci yang hilang memakai nilai awal")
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
			bentrok = bentrok or j["menit"] < 7 * 60 or j["menit"] > 20 * 60 or (i > 0 and j["menit"] - tm.jadwal[i - 1]["menit"] < 90)
	cek(ada > 300 and bersama > 15 and bersama < 100, "biasanya sendiri-sendiri, sesekali bersamaan")
	cek(not bentrok, "tamu yang datang sendiri tidak saling bertemu")
	tm.panggil([1], 600)
	cek(tm.menunggu_bus(600) == [1] and tm.penumpang() == 4, "sebelum bus datang penumpang tetap")
	tm.turun(600)
	cek(tm.pengali() == 2 and tm.penumpang() == 8, "satu tamu: penumpang 2x")
	cek(not tm.waktunya_pulang(689) and tm.waktunya_pulang(690), "pulang setelah 90 menit")
	tm.panggil(tm.semua(), 700); tm.turun(700)
	cek(tm.pengali() == 10 and tm.penumpang() == 40, "bersamaan: penumpang 10x")

	print("Game CP")
	for b: Dictionary in DataGame.ambil("cp")["bagian"]:
		for a: Array in b["isi"]:
			var v := DataGame.nilai(b["berkas"], a[0])
			if v < a[2] or v > a[3]:
				cek(false, "nilai bawaan di luar batas: " + str(a[0]))
	k = Keadaan.new()
	DataGame.atur("ekonomi", "waktu/jam_tutup", 20)
	k.menit = 20 * 60
	cek(k.maju_waktu(0.1), "angka CP langsung berlaku")
	DataGame._isi.erase("ekonomi")
	cek(DataGame.nilai("ekonomi", "waktu/jam_tutup") == 20, "angka CP tersimpan")
	DataGame.kembalikan()
	cek(DataGame.nilai("ekonomi", "waktu/jam_tutup") == 22 and not FileAccess.file_exists(DataGame.jalur_cp), "kembali ke bawaan")

	print("Jalan kaki")
	cek(Lahan.bisa_diinjak(Vector2(2060, 520), []), "zebra cross bisa dilewati")
	cek(Lahan.bisa_diinjak(Vector2(2600, 520), []) and Lahan.menyeberang_liar(Vector2(2600, 520)) and not Lahan.menyeberang_liar(Vector2(2060, 520)), "aspal di luar zebra bisa, tapi dihitung liar")
	cek(range(700, 960, 4).all(func(y: int) -> bool: return Lahan.bisa_diinjak(Vector2(2900, y), [])), "dari median bisa turun ke kedua sisi jalan")
	cek(not Lahan.bisa_diinjak(Vector2(1735, 380), []), "warung tidak bisa ditembus")
	cek(Lahan.JAJAN.values().all(func(p: Vector2) -> bool: return Lahan.bisa_diinjak(p, [])) and Lahan.MEJA.all(func(p: Vector2) -> bool: return Lahan.bisa_diinjak(p + Lahan.KURSI, [])), "semua penjual dan kursi warkop bisa didatangi")
	cek(not Lahan.bisa_diinjak(Lahan.PARKIR[0], []), "mobil parkir tidak bisa ditembus")

	print("Lalu lintas")
	seed(7)
	var lalin := Lalin.new()
	lalin.siapkan()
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
				tabrak = tabrak or a.s - b.s < (Lalin.PANJANG[a.jenis] + Lalin.PANJANG[b.jenis]) / 2
			if di_zebra and i < 3:
				for j in lalin.lajur[i].size():
					var v: Lalin.Kendaraan = lalin.lajur[i][j]
					var moncong: float = v.s + Lalin.PANJANG[v.jenis] / 2
					if moncong > Lahan.ZEBRA.position.x and dulu[i].any(func(s: float) -> bool: return s + Lalin.PANJANG[v.jenis] / 2 <= Lahan.ZEBRA.position.x - 24 and absf(s - v.s) < 6):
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

	print("Jalan layang")
	var rapat := false
	var nyangkut := false
	for x in range(int(Lahan.MEDIAN_HABIS) - 260, int(Lahan.LAYANG) + 1200, 20):
		var bus_y := Lalin.y_di("bus", 2, x)
		rapat = rapat or Lalin.y_di("mobil", 2, x) - 36 < 582 + 17 or Lalin.y_di("mobil", 3, x) + 36 > 1072 - 17 or Lalin.y_di("bus", 3, x) - bus_y < 100
		nyangkut = nyangkut or (x >= Lahan.LAYANG and (bus_y - 50 < Lahan.LAYANG_Y.x + 12 or Lalin.y_di("mobil", 2, x) + 36 > Lahan.LAYANG_Y.x))
	cek(not rapat and not nyangkut, "bus masuk jalan layang, mobil menepi, tidak saling serempet")
	var bus := Lalin.Kendaraan.new()
	bus.jenis = "bus"
	bus.gambar = Armada.bus("byd")
	lalin._letakkan(bus, 2, Lahan.LAYANG + 1500)
	var di_atas := bus.gambar.position.y
	lalin._letakkan(bus, 2, -2000)
	cek(di_atas > 1.5 and bus.gambar.position.y == 0 and is_equal_approx(bus.gambar.position.z, 665 / Lahan.METER) and bus.gambar.rotation == Vector3.ZERO, "bus dari jalan layang turun lagi saat dipakai ulang")
	cek(Lalin._kotak(bus).has_point(bus.gambar.position + Vector3(5, 2, 1)) and not Lalin._kotak(bus).has_point(bus.gambar.position + Vector3(0, 2, 2)), "kamera mengenali badan bus")
	bus.gambar.free()
	lalin.free()
	cek(Lahan.tinggi_layang(Lahan.LAYANG - 100) == 0 and Lahan.tinggi_layang(Lahan.LAYANG + 1200) > 1.5 and Lahan.tinggi(Vector2(Lahan.LAYANG - 200, 830)) == 0, "jalan layang menanjak setelah ruko")

	print("Pejalan kaki")
	var pj := Pejalan.new()
	pj.siapkan(1570)
	var di_trotoar := true
	var terdekat := INF
	for n in 60 * 90:
		pj.maju(1 / 60.0, Vector2(1570, 410), Vector3(1e6, 0, 0))
		for o in pj.orang:
			di_trotoar = di_trotoar and o.p.y >= Pejalan.TROTOAR[o.sisi][0] and o.p.y <= Pejalan.TROTOAR[o.sisi][1] and o.p.x > -200 and o.p.x < 4200
			terdekat = minf(terdekat, o.p.distance_to(Vector2(1570, 410)))
	cek(di_trotoar, "pejalan kaki tetap di trotoar")
	cek(terdekat > 15, "pejalan kaki minggir dari pemain (%.0f px)" % terdekat)
	for jenis: String in ["sd", "smp", "sma", "bocah", "mahasiswa", "kantor", "fans"]:
		cek(Pejalan.KELOMPOK.any(func(g: Array) -> bool: return str(g[0]).begins_with(jenis)), "ada " + jenis)
	pj.free()

	print("Merek dan dialog")
	var semua := ""
	var bab: Dictionary = DataGame.ambil("dialog/bab1")
	for id: String in bab:
		if id == "tokoh":
			continue
		for b: Dictionary in bab[id]:
			semua += DataGame.teks(b["teks"], {"ulang": "x", "biaya": "x", "penabrak": "x"})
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
	quit(1 if gagal else 0)
