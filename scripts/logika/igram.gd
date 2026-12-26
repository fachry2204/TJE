class_name Igram
extends RefCounted
## Akun IGRAM pemain: foto, pengikut, dan komentar. Suka, pengikut, dan komentar datang bertahap mengikuti jam game.

var akun := false
var pengikut := 0
var belum_dibaca := 0
## Terbaru di depan. Tiap isi: {"id", "caption", "menit", "suka", "tambah", "sudah", "komentar": [{"nama", "teks", "jenis", "menit", "balas"}]}.
var posting: Array = []
var _d: Dictionary = DataGame.ambil("igram")

## Slot lama tetap bisa membuka foto dengan nama lama. Tes dan permainan baru memakai id terpisah.
var album := Crypto.new().generate_random_bytes(12).hex_encode()

func jalur_foto(id: int) -> String:
	return "user://igram_%s%d.jpg" % [album + "_" if album != "" else "", id]

static func nama_akun(tokoh: Dictionary) -> String:
	return "@%s.halte" % str(tokoh["nama"]).to_lower().replace(" ", "").replace("'", "")

func id_baru() -> int:
	return int(posting[0]["id"]) + 1 if posting.size() else 1

## `tanda` = yang terlihat di foto, paling menarik di depan, misalnya ["tamu", "halte"].
func caption(tanda: Array, tambahan: Dictionary, r: RandomNumberGenerator) -> String:
	return DataGame.teks(_pilih(_d["caption"][tanda[0]], r), tambahan)

func unggah(k: Keadaan, tanda: Array, teks: String, tambahan: Dictionary, r: RandomNumberGenerator) -> void:
	var kini := k.sekarang()
	var hari_ini := posting.filter(func(p: Dictionary) -> bool: return int(float(p["menit"]) / Keadaan.HARI) == k.hari).size()
	var ramai := k.kamera_hp() * (0.6 + 0.6 * k.kepuasan / 100.0) * pow(0.7, hari_ini) * (3.0 if "tamu" in tanda else 1.0) * (1.3 if "merch" in tanda else 1.0)
	var tambah := roundi((12 + 3 * k.level_halte + pengikut * 0.06) * ramai * r.randf_range(0.8, 1.25))
	var komentar := []
	var nama: Array = _d["nama"].duplicate()
	for i in clampi(3 + roundi(ramai * 1.5), 3, 8):
		var jenis: String = "topik" if i < 2 else ["puji", "puji", "tanya", "keluh" if k.kepuasan < 70 else "puji"][r.randi() % 4]
		var isi: Array = _d["komentar"][tanda[0] if jenis == "topik" else jenis]
		komentar.append({"nama": nama.pop_at(r.randi() % nama.size()), "teks": DataGame.teks(isi[i % isi.size()] if jenis == "topik" else _pilih(isi, r), tambahan), "jenis": jenis, "menit": kini + 4 + i * i * r.randf_range(2, 6), "balas": ""})
	posting.push_front({"id": id_baru(), "caption": teks, "menit": kini, "suka": roundi(tambah * r.randf_range(2.0, 3.2)), "tambah": tambah, "sudah": 0, "komentar": komentar})
	while posting.size() > int(_d["maksimal"]):
		DirAccess.remove_absolute(jalur_foto(int(posting.pop_back()["id"])))

func porsi(p: Dictionary, kini: float) -> float:
	return clampf((kini - float(p["menit"])) / float(_d["lama_menit"]), 0, 1)

func suka(p: Dictionary, kini: float) -> int:
	return ceili(int(p["suka"]) * sqrt(porsi(p, kini)))

func komentar(p: Dictionary, kini: float) -> Array:
	return p["komentar"].filter(func(c: Dictionary) -> bool: return float(c["menit"]) <= kini)

## Mengembalikan jumlah komentar yang baru masuk sejak `dulu`.
func maju(dulu: float, kini: float) -> int:
	var baru := 0
	for p: Dictionary in posting:
		var kini_tambah := int(int(p["tambah"]) * porsi(p, kini))
		pengikut += kini_tambah - int(p["sudah"])
		p["sudah"] = kini_tambah
		baru += p["komentar"].filter(func(c: Dictionary) -> bool: return float(c["menit"]) > dulu and float(c["menit"]) <= kini).size()
	belum_dibaca += baru
	return baru

## Kalimat balasannya dipilih sesuai isi komentar. Keluhan yang dijawab paling banyak menambah pengikut.
func balas(c: Dictionary, r: RandomNumberGenerator) -> void:
	if c["balas"] != "":
		return
	c["balas"] = _pilih(_d["balas"][c["jenis"]], r)
	pengikut += 3 if c["jenis"] == "keluh" else 1

func _pilih(dari: Array, r: RandomNumberGenerator) -> String:
	return dari[r.randi() % dari.size()]

func ke_kamus() -> Dictionary:
	return {"album": album, "akun": akun, "pengikut": pengikut, "belum_dibaca": belum_dibaca, "posting": posting.duplicate(true)}

static func dari_kamus(d: Variant) -> Igram:
	var g := Igram.new()
	if not d is Dictionary:
		return g
	var slot := str(d.get("album", ""))
	if slot.is_empty() or (slot.length() == 24 and slot.is_valid_hex_number()):
		g.album = slot
	g.akun = bool(d.get("akun", false))
	g.pengikut = maxi(int(d.get("pengikut", 0)), 0)
	g.belum_dibaca = maxi(int(d.get("belum_dibaca", 0)), 0)
	var p: Variant = d.get("posting", [])
	if p is Array:
		g.posting = p.filter(func(x: Variant) -> bool: return x is Dictionary and x.has_all(["id", "caption", "menit", "suka", "tambah", "sudah", "komentar"]) and x["komentar"] is Array and x["komentar"].all(func(c: Variant) -> bool: return c is Dictionary and c.has_all(["nama", "teks", "jenis", "menit", "balas"]) and g._d["balas"].has(c["jenis"])))
	return g
