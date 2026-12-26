class_name DataGame
## Membaca semua file di data/. Nama merek hanya keluar lewat teks().
## Perubahan dari Game CP disimpan terpisah di `jalur_cp`, jadi file asli tidak pernah berubah.

static var _isi: Dictionary = {}
static var jalur_cp := "user://cp.json"

static func _asli(nama: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % nama))

static func cp_aktif() -> bool:
	return cp_aktif_berkas() and ambil("cp")["aktif"]

static func ambil(nama: String) -> Dictionary:
	if not _isi.has(nama):
		_isi[nama] = _asli(nama)
		if nama == "merek" and OS.has_feature("editor") and FileAccess.file_exists("res://data/pribadi/asli.json"):
			_isi[nama]["profil"]["asli"] = _asli("pribadi/asli")
			_isi[nama]["aktif"] = "asli"
		var ubahan: Dictionary = _ubahan().get(nama, {})
		for jalan: String in ubahan:
			_taruh(_isi[nama], jalan, float(ubahan[jalan]))
	return _isi[nama]

static func cp_aktif_berkas() -> bool:
	return OS.has_feature("editor") and FileAccess.file_exists("res://data/cp.json")

static func _ubahan() -> Dictionary:
	if not cp_aktif_berkas():
		return {}
	var j := JSON.new()
	if not FileAccess.file_exists(jalur_cp) or j.parse(FileAccess.get_file_as_string(jalur_cp)) != OK or not j.data is Dictionary:
		return {}
	return j.data

## `jalan` memakai garis miring, misalnya "waktu/jam_buka". Hanya kunci angka yang sudah ada yang diganti.
static func _taruh(d: Dictionary, jalan: String, nilai_baru: float) -> void:
	var p := jalan.split("/")
	var wadah: Variant = _telusur(d, p.slice(0, -1))
	if wadah is Dictionary and (wadah.get(p[-1]) is float or wadah.get(p[-1]) is int):
		wadah[p[-1]] = nilai_baru

## Isi daftar dicari lewat "id"-nya, atau nomor urutnya kalau tidak ber-id: "dekor/gate/biaya2", "tingkat/3/biaya". null = tidak ada.
static func _telusur(v: Variant, p: PackedStringArray) -> Variant:
	for k in p:
		if v is Array:
			var isi: Array = v.filter(func(x: Variant) -> bool: return x is Dictionary and x.get("id") == k)
			v = isi[0] if not isi.is_empty() else v[int(k)] if k.is_valid_int() and int(k) < v.size() else null
		else:
			v = v.get(k) if v is Dictionary else null
	return v

static func nilai(nama: String, jalan: String) -> float:
	return _telusur(ambil(nama), jalan.split("/"))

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
			var v: Variant = _telusur(asli, jalan.split("/"))
			if v != null:
				_taruh(ambil(nama), jalan, v)
	if FileAccess.file_exists(jalur_cp):
		DirAccess.remove_absolute(jalur_cp)

## Nama dan sapaan tokoh utama untuk {pemain} dan {sapa}; diisi saat permainan dimulai.
static var pemain := {"pemain": "Raka", "sapa": "Mas"}

static func teks(mentah: String, tambahan: Dictionary = {}) -> String:
	var merek: Dictionary = ambil("merek")
	return mentah.format(merek["profil"][merek["aktif"]]).format(tambahan).format(pemain)

static func rupiah(nilai: int) -> String:
	var angka := str(absi(nilai))
	var hasil := ""
	while angka.length() > 3:
		hasil = "." + angka.right(3) + hasil
		angka = angka.left(-3)
	return ("-Rp" if nilai < 0 else "Rp") + angka + hasil
