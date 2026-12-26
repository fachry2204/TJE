class_name Kalender
## Hari 1 tetap Senin seperti jadwal lama. Tanggal diambil dari nomor hari, tanpa jam sistem.
const AWAL := 1767571200  # 5 Januari 2026, 00.00 UTC
const HARI := ["Minggu", "Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu"]
const BULAN := ["Januari", "Februari", "Maret", "April", "Mei", "Juni", "Juli", "Agustus", "September", "Oktober", "November", "Desember"]

static func tanggal(hari: int) -> Dictionary:
	return Time.get_date_dict_from_unix_time(AWAL + (hari - 1) * 86400)

static func jumlah_hari(tahun: int, bulan: int) -> int:
	if bulan == 2:
		return 29 if tahun % 4 == 0 and (tahun % 100 != 0 or tahun % 400 == 0) else 28
	return 30 if bulan in [4, 6, 9, 11] else 31

static func libur(t: Dictionary) -> String:
	var d: Dictionary = DataGame.ambil("kalender")
	var md := "%02d-%02d" % [t.month, t.day]
	return d["tetap"].get(md, d["tanggal"].get("%04d-%s" % [t.year, md], ""))

## Angka simulasi, bukan ramalan lalu lintas. Hasil tidak berubah saat simpanan dibuka lagi.
static func faktor(t: Dictionary) -> float:
	if libur(t).is_empty():
		return 1.0
	var d: Dictionary = DataGame.ambil("kalender")
	var ramai := hash("%04d-%02d-%02d" % [t.year, t.month, t.day]) % 2 == 0
	return float(d["ramai" if ramai else "sepi"])
