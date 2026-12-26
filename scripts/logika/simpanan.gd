class_name Simpanan
## Simpan dan muat. Ditulis ke file sementara dulu, baru ganti nama.

const VERSI := 1
static var jalur := "user://simpanan.json"
## Diisi menu: false = lanjutkan simpanan, true = mulai dari awal.
static var mulai_baru := false
## Dandanan dari layar Buat Tokoh untuk permainan baru.
static var tokoh_baru: Dictionary = {}

static var cadangan := false

static func simpan(k: Keadaan) -> bool:
	var sementara := jalur + ".tmp"
	var f := FileAccess.open(sementara, FileAccess.WRITE)
	if f == null:
		return false
	var isi := JSON.stringify({"versi": VERSI, "keadaan": k.ke_kamus()})
	f.store_string(isi)
	f.flush()
	var sukses := f.get_error() == OK
	f.close()
	if not sukses or FileAccess.get_file_as_string(sementara) != isi:
		return false
	# Salin hanya data yang bisa dibaca. Salinan lama tetap utuh saat pemulihan.
	if _baca(jalur) != null:
		if DirAccess.copy_absolute(jalur, jalur + ".bak.tmp") != OK or DirAccess.rename_absolute(jalur + ".bak.tmp", jalur + ".bak") != OK:
			return false
	if DirAccess.rename_absolute(sementara, jalur) != OK:
		return false
	cadangan = false
	return true

static func ada() -> bool:
	return muat() != null

static func muat() -> Keadaan:
	var k := _baca(jalur)
	cadangan = false
	if k == null:
		k = _baca(jalur + ".bak")
		cadangan = k != null
	return k

## null kalau tidak ada, rusak, atau dibuat versi game yang lebih baru.
static func _baca(file: String) -> Keadaan:
	if not FileAccess.file_exists(file):
		return null
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(file)) != OK or not j.data is Dictionary:
		return null
	var d: Dictionary = j.data
	if not angka(d.get("versi")) or d.get("versi") != VERSI or not d.get("keadaan") is Dictionary:
		return null
	var isi: Dictionary = d["keadaan"]
	if isi.is_empty() or not valid(isi):
		return null
	return Keadaan.dari_kamus(isi)

static func angka(x: Variant) -> bool:
	return (x is float or x is int) and is_finite(float(x))

static func valid(d: Dictionary) -> bool:
	for nama in ["hari", "menit", "kas", "energi", "sewa_sampai", "level", "xp", "sosial", "suara", "penumpang_hari", "total_penumpang", "keluar_hari", "masuk_hari", "rusak_nanti", "preman_nanti", "masalah_nanti", "kacau"]:
		if d.has(nama) and not angka(d[nama]):
			return false
	if d.get("hari", 1) < 1 or d.get("hari", 1) > 2900000 or floor(d.get("hari", 1)) != d.get("hari", 1) or d.get("menit", 0) < 0 or d.get("menit", 0) > 1440:
		return false
	var p: Variant = d.get("posisi", [0, 0])
	if not p is Array or p.size() != 2 or not angka(p[0]) or not angka(p[1]):
		return false
	for nama in ["armada", "barang", "riwayat", "chat", "kunjungan", "rusak", "dekor", "pegawai"]:
		if d.has(nama) and not d[nama] is Array:
			return false
	for nama in ["tempat", "chat_baru", "masalah"]:
		if d.has(nama) and not d[nama] is Dictionary:
			return false
	var masalah: Dictionary = d.get("masalah", {})
	if not masalah.is_empty():
		var titik: Variant = masalah.get("titik")
		if not angka(masalah.get("batas")) or not titik is Array or titik.size() != 2 or not angka(titik[0]) or not angka(titik[1]):
			return false
	var bus_sah: Array = DataGame.ambil("halte")["bus"].map(func(b: Dictionary) -> String: return b["id"])
	for bus: Variant in d.get("armada", []):
		if not bus is String or not bus in bus_sah:
			return false
	for id: String in d.get("tempat", {}):
		var h: Variant = d["tempat"][id]
		if not h is Dictionary or not h.get("pegawai", []) is Array or not h.get("dekor", []) is Array:
			return false
		for n in ["level", "kepuasan", "kebersihan", "menunggu", "orang", "masuk"]:
			if h.has(n) and not angka(h[n]):
				return false
		for pegawai: Variant in h.get("pegawai", []):
			if not pegawai is Dictionary or not pegawai.has_all(["nama", "jabatan", "bintang"]) or not angka(pegawai["bintang"]):
				return false
	return true
