class_name Tokoh
## Dandanan tokoh utama. Pilihannya di data/tokoh.json; yang disimpan hanya nama dan nomor pilihan.

const PANJANG_NAMA := 14

static func bawaan() -> Dictionary:
	return rapikan({})

## Kunci hilang memakai bawaan, nomor di luar daftar dipotong, dan nama hanya berisi huruf, angka, spasi.
static func rapikan(d: Dictionary) -> Dictionary:
	var t: Dictionary = DataGame.ambil("tokoh")
	var h := {}
	for k: String in t["bawaan"]:
		if k != "nama":
			h[k] = clampi(int(d.get(k, t["bawaan"][k])), 0, 1)
	for k: String in ["baju", "warna_rambut", "kulit", "warna_baju", "warna_celana", "sepatu", "kaus"]:
		h[k] = clampi(int(d.get(k, t["bawaan"][k])), 0, t[k].size() - 1)
	h["rambut"] = clampi(int(d.get("rambut", t["bawaan"]["rambut"])), 0, t["rambut"][h["kelamin"]].size() - 1)
	h["nama"] = rapikan_nama(str(d.get("nama", "")))
	if h["nama"] == "":
		h["nama"] = t["bawaan"]["nama"]
	return h

static func rapikan_nama(mentah: String) -> String:
	var n := ""
	for c in mentah:
		if c == " " or c == "'" or c.is_valid_int() or c.to_lower() != c.to_upper():
			n += c
	return n.strip_edges().left(PANJANG_NAMA).strip_edges()

static func model(d: Dictionary) -> String:
	var t: Dictionary = DataGame.ambil("tokoh")
	return "pemain_%s_%s" % [t["kelamin"][d["kelamin"]][1], t["baju"][d["baju"]][1]]

static func acak(nama: String) -> Dictionary:
	var t: Dictionary = DataGame.ambil("tokoh")
	var d := {"nama": nama, "kelamin": randi() % 2, "rambut": randi() % 6, "rompi": randi() % 2, "helm": randi() % 2, "kacamata": int(randf() < 0.3)}
	for k: String in ["baju", "warna_rambut", "kulit", "warna_baju", "warna_celana"]:
		d[k] = randi() % t[k].size()
	return rapikan(d)
