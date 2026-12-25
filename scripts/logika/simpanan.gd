class_name Simpanan
## Simpan dan muat. Ditulis ke file sementara dulu, baru ganti nama.

const VERSI := 1
static var jalur := "user://simpanan.json"
## Diisi menu: false = lanjutkan simpanan, true = mulai dari awal.
static var mulai_baru := false
## Dandanan dari layar Buat Tokoh untuk permainan baru.
static var tokoh_baru: Dictionary = {}

static func simpan(k: Keadaan) -> bool:
	var sementara := jalur + ".tmp"
	var f := FileAccess.open(sementara, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"versi": VERSI, "keadaan": k.ke_kamus()}))
	f.close()
	if f.get_error() != OK and f.get_error() != ERR_FILE_EOF:
		return false
	return DirAccess.rename_absolute(sementara, jalur) == OK

static func ada() -> bool:
	return muat() != null

## null kalau tidak ada, rusak, atau dibuat versi game yang lebih baru.
static func muat() -> Keadaan:
	if not FileAccess.file_exists(jalur):
		return null
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(jalur)) != OK or not j.data is Dictionary:
		return null
	var d: Dictionary = j.data
	if int(d.get("versi", 0)) < 1 or int(d["versi"]) > VERSI or not d.get("keadaan") is Dictionary:
		return null
	return Keadaan.dari_kamus(d["keadaan"])
