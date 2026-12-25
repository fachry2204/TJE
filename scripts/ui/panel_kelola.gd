class_name PanelKelola
extends VBoxContainer
## Meja kerja manager: bangunan, dekorasi, bus, pegawai, dan laporan. Mengubah Keadaan langsung; Dunia menyamakan tampilannya setelah ditutup.

const TAB := ["Bangun", "Fasilitas", "Bus", "Pegawai", "Laporan"]
const REDUP := Color("cfc3ae")

var _k: Keadaan
var _tab := 0
var _gulung := ScrollContainer.new()
var _isi: VBoxContainer
var _kepala := Gaya.tulisan("", 15, Color("ffc21c"), true)
var _tombol_tab: Array[Button] = []

func _init(k: Keadaan, tab: int) -> void:
	_k = k
	add_theme_constant_override("separation", 8)
	var baris := HBoxContainer.new()
	baris.add_theme_constant_override("separation", 8)
	for i in TAB.size():
		var b := Gaya.tombol(TAB[i], false)
		b.custom_minimum_size = Vector2(96, 32)
		b.pressed.connect(func() -> void: _buka(i))
		baris.add_child(b)
		_tombol_tab.append(b)
	add_child(baris)
	add_child(_kepala)
	_gulung.custom_minimum_size.y = 300
	_gulung.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_gulung)
	_buka(tab)

func _buka(tab: int) -> void:
	var tetap := _gulung.scroll_vertical if tab == _tab else 0
	_tab = tab
	for i in TAB.size():
		_tombol_tab[i].modulate = Color.WHITE if i == tab else Color(1, 1, 1, 0.55)
	if _isi:
		_gulung.remove_child(_isi)
		_isi.queue_free()
	_isi = VBoxContainer.new()
	_isi.size_flags_horizontal = SIZE_EXPAND_FILL
	_isi.add_theme_constant_override("separation", 5)
	_gulung.add_child(_isi)
	_kepala.text = "Level %d      Kas %s      Kepuasan %d%%" % [_k.level(), DataGame.rupiah(_k.kas), roundi(_k.kepuasan)]
	if not _k.proyek.is_empty():
		_kepala.text += "      Pak Dirman: %s, %d%%, jadi %s" % [_k.nama_proyek(), roundi(_k.porsi_jadi() * 100), _k.kapan_jadi()]
	match tab:
		0: _bangun()
		1: _dekorasi()
		2: _bus()
		3: _pegawai()
		4: _laporan()
	_gulung.set_deferred("scroll_vertical", tetap)

func _judul(teks: String, ket := "") -> void:
	_isi.add_child(Gaya.tulisan(teks, 16, Gaya.ORANYE, true))
	if ket != "":
		_isi.add_child(Gaya.tulisan(ket, 13, REDUP))

## `aksi` kosong = hanya keterangan di kanan.
func _baris(nama: String, ket: String, tombol: String, bisa := false, aksi := Callable()) -> void:
	var kotak := PanelContainer.new()
	kotak.add_theme_stylebox_override("panel", Gaya.kotak(Color("322d2a"), 6, 7))
	var h := HBoxContainer.new()
	var kiri := VBoxContainer.new()
	kiri.size_flags_horizontal = SIZE_EXPAND_FILL
	kiri.alignment = BoxContainer.ALIGNMENT_CENTER
	kiri.add_child(Gaya.tulisan(nama, 15, Gaya.KREM, true))
	if ket != "":
		var l := Gaya.tulisan(ket, 13, REDUP)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		kiri.add_child(l)
	h.add_child(kiri)
	if aksi.is_valid():
		var b := Gaya.tombol(tombol, bisa)
		b.custom_minimum_size = Vector2(140, 32)
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		b.disabled = not bisa
		b.pressed.connect(aksi)
		h.add_child(b)
	elif tombol != "":
		h.add_child(Gaya.tulisan(tombol, 14, Color("ffc21c"), true))
	kotak.add_child(h)
	_isi.add_child(kotak)

func _bisa_pesan(d: Dictionary) -> bool:
	return _k.proyek.is_empty() and _k.kas >= _k.harga(d)

func _alasan(d: Dictionary) -> String:
	if not _k.proyek.is_empty():
		return "  Pak Dirman masih sibuk."
	return "" if _k.kas >= _k.harga(d) else "  Uangnya belum cukup."

func _pesan(apa: String) -> void:
	_k.bangun(apa)
	_buka(_tab)

## Baris paling atas selama Pak Dirman bekerja.
func _lembur() -> void:
	if _k.proyek.is_empty():
		return
	var sisa := maxi(0, ceili(float(_k.proyek["selesai"]) - _k.sekarang()))
	var ket := "Selesai begitu jendela ini ditutup." if sisa == 0 else "Sisa %d jam %d menit. Bayar tukang lembur: sisa waktunya %s." % [sisa / 60, sisa % 60, "tinggal separuh" if sisa > 60 else "habis, langsung jadi"]
	_baris("Percepat: " + _k.nama_proyek(), ket, "Percepat %s" % DataGame.rupiah(_k.biaya_lembur()), sisa > 0 and _k.kas >= _k.biaya_lembur(), func() -> void:
		_k.percepat()
		_buka(_tab))

func _bangun() -> void:
	_lembur()
	var semua: Array = DataGame.ambil("halte")["tingkat"]
	for i in range(1, semua.size()):
		var t: Dictionary = semua[i]
		var ket := "%s   %d jam kerja" % [DataGame.rupiah(_k.harga(t)), int(t["jam"])]
		if _k.level_halte > i:
			_baris(t["nama"], "", "Sudah jadi")
		elif _k.level_halte == i and _k.proyek.get("apa", "") == "tingkat":
			_baris(t["nama"], ket, "Jadi " + _k.kapan_jadi())
		elif _k.level_halte == i:
			_baris(t["nama"], ket + "." + _alasan(t), "Suruh bangun", _bisa_pesan(t), _pesan.bind("tingkat"))
		else:
			_baris(t["nama"], ket, "Nanti, berurutan")

	_fasilitas("bangun")

func _dekorasi() -> void:
	_lembur()
	_fasilitas("")

## Fasilitas untuk satu tab: dipasang dulu, lalu bisa dinaikkan sampai Lv 3.
func _fasilitas(tab: String) -> void:
	for d: Dictionary in DataGame.ambil("halte")["dekor"].filter(func(x: Dictionary) -> bool: return x.get("tab", "") == tab):
		var lv := _k.mutu_dekor(d["id"])
		var p := _k.pekerjaan(d["id"])
		var nama: String = d["nama"] + ("   Lv %d dari %d" % [lv, Keadaan.MUTU_MAKS] if lv > 0 else "")
		if p.is_empty():
			_baris(nama, "", "Paling bagus")
			continue
		var puas := float(d["puas"]) * (1.0 if lv == 0 else DataGame.nilai("halte", "mutu/puas"))
		var ket := "%s   %d jam kerja   Kepuasan +%s" % [DataGame.rupiah(_k.harga(p)), int(d["jam"]), String.num(puas, 1)]
		if d.has("tambah_hasil"):
			ket += "   Pemasukan +%d%%" % roundi(float(d["tambah_hasil"]) * 100)
		if d.has("ket"):
			ket = "%s.\n%s" % [d["ket"][lv], ket]
		if _k.proyek.get("apa", "") == d["id"]:
			_baris(nama, ket, "Jadi " + _k.kapan_jadi())
		elif _k.level_halte < int(d["tingkat"]):
			_baris(nama, ket, "Butuh %s" % str(DataGame.ambil("halte")["tingkat"][int(d["tingkat"]) - 1]["nama"]).to_lower())
		else:
			_baris(nama, ket + "." + _alasan(p), "Suruh pasang" if lv == 0 else "Upgrade ke Lv %d" % (lv + 1), _bisa_pesan(p), _pesan.bind(d["id"]))

func _bus() -> void:
	var batas := int(DataGame.nilai("halte", "armada/maksimal"))
	_judul("Armada  (%d dari %d)" % [_k.armada.size(), batas], "Yang mau naik jam ini: %d orang. Bus sanggup angkut: %d orang per jam." % [roundi(_k.permintaan()), roundi(_k.kapasitas())])
	for b: Dictionary in DataGame.ambil("halte")["bus"]:
		var punya := _k.armada.count(b["id"])
		if punya > 0:
			_baris("%s x%d" % [DataGame.teks(b["nama"]), punya], "Angkut %d orang per jam tiap bus" % int(b["kapasitas"]), "Jual %s" % DataGame.rupiah(_k.harga_jual(b["id"])), _k.armada.size() > 1, func() -> void:
				_k.jual_bus(b["id"])
				_buka(_tab))
	_judul("Beli bus")
	for b: Dictionary in DataGame.ambil("halte")["bus"]:
		var ket := "%s %d orang per jam." % [b["ket"], int(b["kapasitas"])]
		if _k.level_halte < int(b["tingkat"]):
			_baris(DataGame.teks(b["nama"]), ket, "Butuh %s" % str(DataGame.ambil("halte")["tingkat"][int(b["tingkat"]) - 1]["nama"]).to_lower())
		else:
			_baris(DataGame.teks(b["nama"]), ket, "Beli %s" % DataGame.rupiah(int(b["biaya"])), _k.kas >= int(b["biaya"]) and _k.armada.size() < batas, func() -> void:
				_k.beli_bus(b["id"])
				_buka(_tab))

func _pegawai() -> void:
	var urutan: Array = DataGame.ambil("halte")["pegawai"]["urutan"]
	var jabatan: Array = DataGame.ambil("halte")["pegawai"]["jabatan"].duplicate()
	jabatan.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return urutan.find(a["id"]) < urutan.find(b["id"]))
	for i in range(1, urutan.size()):
		var kurang := _k.syarat_pegawai(i + 1)
		if not kurang.is_empty():
			var j: Dictionary = jabatan.filter(func(x: Dictionary) -> bool: return x["id"] == urutan[i])[0]
			_baris("Pegawai berikutnya: " + _k.nama_jabatan(j), "Selesaikan dulu: " + ", ".join(kurang) + ".", "")
			break
	for j: Dictionary in jabatan:
		var batas := _k.batas_pegawai(j["id"])
		_judul(_k.nama_jabatan(j) + ("  (%d dari %d)" % [_k.jumlah_pegawai(j["id"]), batas] if batas > 0 else "  (belum terbuka)"), j["tugas"])
		for p: Dictionary in _k.pegawai.filter(func(x: Dictionary) -> bool: return x["jabatan"] == j["id"]):
			_baris(p["nama"], "Keahlian %d/5   Gaji %s per hari. Kalau diberhentikan, gaji hari ini tetap dibayar." % [int(p["bintang"]), DataGame.rupiah(int(p["gaji"]))], "Berhentikan", true, func() -> void:
				_k.pecat(p)
				_buka(_tab))
		if _k.jumlah_pegawai(j["id"]) < batas:
			for p: Dictionary in _k.pelamar(j):
				_baris(p["nama"], "Pelamar   Keahlian %d/5   Gaji %s per hari" % [int(p["bintang"]), DataGame.rupiah(int(p["gaji"]))], "Rekrut", _k.kas >= int(p["gaji"]), func() -> void:
					_k.rekrut(p)
					_buka(_tab))

func _laporan() -> void:
	_judul("Hari ini")
	for b: Array in [["Penumpang", str(int(_k.penumpang_hari))], ["Pemasukan", DataGame.rupiah(int(_k.masuk_hari))], ["Pengeluaran", DataGame.rupiah(_k.keluar_hari)], ["Gaji pegawai, dibayar malam", DataGame.rupiah(_k.gaji_harian())], ["Kebersihan", "%d%%" % roundi(_k.kebersihan)], ["Sewa kontrakan", "Nunggak" if _k.nunggak() else "Lunas sampai hari %d" % _k.sewa_sampai]]:
		_baris(b[0], "", b[1])
	if _k.setoran > 0:
		_baris("Setoran Halte 1, masuk tiap malam", "", DataGame.rupiah(_k.setoran))
	_judul("Yang masih kurang")
	var kurang := _k.kekurangan()
	for t in kurang:
		_baris(t, "", "")
	if kurang.is_empty():
		_baris("Nggak ada. Haltenya sudah lengkap.", "", "")
