class_name DataGame
## Membaca semua file di data/. Nama merek hanya keluar lewat teks().
## Perubahan dari Game CP disimpan terpisah di `jalur_cp`, jadi file asli tidak pernah berubah.

static var _isi: Dictionary = {}
static var jalur_cp := "user://cp.json"

static func _asli(nama: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % nama))

static func ambil(nama: String) -> Dictionary:
	if not _isi.has(nama):
		_isi[nama] = _asli(nama)
		var ubahan: Dictionary = _ubahan().get(nama, {})
		for jalan: String in ubahan:
			_taruh(_isi[nama], jalan, float(ubahan[jalan]))
	return _isi[nama]

static func _ubahan() -> Dictionary:
	var j := JSON.new()
	if not FileAccess.file_exists(jalur_cp) or j.parse(FileAccess.get_file_as_string(jalur_cp)) != OK or not j.data is Dictionary:
		return {}
	return j.data

## `jalan` memakai garis miring, misalnya "waktu/jam_buka". Hanya kunci angka yang sudah ada yang diganti.
static func _taruh(d: Dictionary, jalan: String, nilai_baru: float) -> void:
	var p := jalan.split("/")
	for i in p.size() - 1:
		d = d.get(p[i], {})
	if d.get(p[-1]) is float or d.get(p[-1]) is int:
		d[p[-1]] = nilai_baru

static func nilai(nama: String, jalan: String) -> float:
	var d: Variant = ambil(nama)
	for k in jalan.split("/"):
		d = d[k]
	return d

static func atur(nama: String, jalan: String, nilai_baru: float) -> void:
	_taruh(ambil(nama), jalan, nilai_baru)
	var u := _ubahan()
	var bagian: Dictionary = u.get_or_add(nama, {})
	bagian[jalan] = nilai_baru
	var f := FileAccess.open(jalur_cp + ".tmp", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(u))
		f.close()
		DirAccess.rename_absolute(jalur_cp + ".tmp", jalur_cp)

## Mengembalikan semua angka ke bawaan game, di kamus yang sama supaya langsung terasa.
static func kembalikan() -> void:
	var u := _ubahan()
	for nama: String in u:
		var asli := _asli(nama)
		for jalan: String in u[nama]:
			var v: Variant = asli
			for k in jalan.split("/"):
				v = v[k]
			_taruh(ambil(nama), jalan, v)
	if FileAccess.file_exists(jalur_cp):
		DirAccess.remove_absolute(jalur_cp)

## Nama dan sapaan tokoh utama untuk {pemain} dan {sapa}; diisi saat permainan dimulai.
static var pemain := {"pemain": "Raka", "sapa": "Mas"}

static func teks(mentah: String, tambahan: Dictionary = {}) -> String:
	var merek: Dictionary = ambil("merek")
	if Lahan.kedua:
		mentah = mentah.replace("{halte}", "{halte_dua}")
	return mentah.format(merek["profil"][merek["aktif"]]).format(tambahan).format(pemain)

static func rupiah(nilai: int) -> String:
	var angka := str(absi(nilai))
	var hasil := ""
	while angka.length() > 3:
		hasil = "." + angka.right(3) + hasil
		angka = angka.left(-3)
	return ("-Rp" if nilai < 0 else "Rp") + angka + hasil
