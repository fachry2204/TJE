class_name DataGame
## Membaca semua file di data/. Nama merek hanya keluar lewat teks().

static var _isi: Dictionary = {}

static func ambil(nama: String) -> Dictionary:
	if not _isi.has(nama):
		_isi[nama] = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % nama))
	return _isi[nama]

static func teks(mentah: String, tambahan: Dictionary = {}) -> String:
	var merek: Dictionary = ambil("merek")
	return mentah.format(merek["profil"][merek["aktif"]]).format(tambahan)

static func rupiah(nilai: int) -> String:
	var angka := str(absi(nilai))
	var hasil := ""
	while angka.length() > 3:
		hasil = "." + angka.right(3) + hasil
		angka = angka.left(-3)
	return ("-Rp" if nilai < 0 else "Rp") + angka + hasil
