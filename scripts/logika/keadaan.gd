class_name Keadaan
extends RefCounted
## Seluruh keadaan permainan: waktu, kas, mutu, dan urutan kerja Tahap 1. Tanpa tampilan.

const LANGKAH: Array[String] = ["meteran", "patok", "pagar", "rambu"]
const BELUM := -1.0

var hari := 1
var menit := 0.0
var kas := 0
var reputasi := 0
var energi := 100.0  ## 0 = tidak bisa lari dan kerja
## Naik satu tiap tahap lulus. Bisa diatur dari Game CP.
var level_halte := 1
var sudah_mulai := false
var lulus := false
var kualitas := 0
var pernah_ngopi := false
var posisi := Vector2(1570, 250)
var nilai: Dictionary = {}
var tokoh: Dictionary = Tokoh.bawaan()

var _eko: Dictionary = DataGame.ambil("ekonomi")

func _init() -> void:
	menit = _eko["waktu"]["mulai_hari_pertama_menit"]
	kas = int(_eko["modal_awal"])
	for l: Dictionary in DataGame.ambil("tahap")["tahap_1"]["langkah"]:
		nilai[l["id"]] = _kosong(int(l["jumlah"]))

func _kosong(jumlah: int) -> Array:
	var a := []
	a.resize(jumlah)
	a.fill(BELUM)
	return a

## Langkah aktif dihitung dari pekerjaan yang belum selesai, jadi tidak bisa tidak sinkron.
func langkah() -> String:
	if not sudah_mulai:
		return "temui"
	for l in LANGKAH:
		if nilai[l].has(BELUM):
			return l
	return "selesai" if lulus else "lapor"

func maju_waktu(detik: float) -> bool:
	menit += detik * 60.0 / float(_eko["waktu"]["detik_per_jam"])
	return menit >= float(_eko["waktu"]["jam_tutup"]) * 60.0

func ganti_hari() -> void:
	hari += 1
	menit = float(_eko["waktu"]["jam_buka"]) * 60.0
	energi = 100.0

func pakai_energi(banyak: float) -> void:
	energi = clampf(energi - banyak, 0.0, 100.0)

## `menu` = [nama, harga, energi]. Mengembalikan false kalau uangnya kurang.
func beli(menu: Array) -> bool:
	if kas < int(menu[1]):
		return false
	kas -= int(menu[1])
	pakai_energi(-float(menu[2]))
	return true

func jam_teks() -> String:
	return "%02d.%02d" % [int(menit) / 60, int(menit) % 60]

func biaya_bahan() -> int:
	return int(DataGame.ambil("tahap")["tahap"][0]["bahan"])

func uang_muka() -> int:
	return roundi(biaya_bahan() * float(_eko["pengali_kontrak"]) * float(_eko["porsi_uang_muka"]))

func pelunasan() -> int:
	return roundi(biaya_bahan() * float(_eko["pengali_kontrak"])) - uang_muka()

func mulai_proyek() -> void:
	if sudah_mulai:
		return
	sudah_mulai = true
	kas += uang_muka() - biaya_bahan()

## Mengembalikan true kalau langkah ini baru saja selesai.
func catat(l: String, indeks: int, skor: float) -> bool:
	if l != langkah() or nilai[l][indeks] != BELUM:
		return false
	nilai[l][indeks] = clampf(skor, 0.0, 100.0)
	pakai_energi(DataGame.nilai("makanan", "energi/per_kerja"))
	return not nilai[l].has(BELUM)

func rata(l: String) -> float:
	var jumlah := 0.0
	for n: float in nilai[l]:
		jumlah += maxf(n, 0.0)
	return jumlah / nilai[l].size()

func ketelitian() -> float:
	var jumlah := 0.0
	for l in LANGKAH:
		jumlah += rata(l)
	return jumlah / LANGKAH.size()

static func hitung_kualitas(teliti: float, bahan: float, tukang: float) -> int:
	var b: Dictionary = DataGame.ambil("ekonomi")["bobot_kualitas"]
	return roundi(teliti * float(b["ketelitian"]) + bahan * float(b["bahan"]) + tukang * float(b["tukang"]))

static func hasil(mutu: int) -> String:
	var e: Dictionary = DataGame.ambil("ekonomi")
	if mutu < int(e["batas_lulus"]):
		return "gagal"
	return "bagus" if mutu >= int(e["batas_bonus"]) else "lulus"

## Hasil: "gagal" (langkah terburuk dibongkar), "lulus", atau "bagus".
func inspeksi() -> Dictionary:
	if langkah() != "lapor":
		return {}
	kualitas = hitung_kualitas(ketelitian(), float(_eko["mutu_bahan_standar"]), float(_eko["keahlian_tukang_awal"]))
	var h := {"hasil": hasil(kualitas), "kualitas": kualitas, "ulang": ""}
	if h["hasil"] == "gagal":
		var terburuk: String = LANGKAH[0]
		for l in LANGKAH:
			if rata(l) < rata(terburuk):
				terburuk = l
		nilai[terburuk] = _kosong(nilai[terburuk].size())
		h["ulang"] = terburuk
		return h
	lulus = true
	level_halte += 1
	kas += pelunasan()
	if h["hasil"] == "bagus":
		reputasi += int(_eko["bonus_reputasi"])
	return h

func ke_kamus() -> Dictionary:
	return {"hari": hari, "menit": menit, "kas": kas, "reputasi": reputasi, "energi": energi, "level_halte": level_halte, "sudah_mulai": sudah_mulai, "lulus": lulus, "kualitas": kualitas, "pernah_ngopi": pernah_ngopi, "posisi": [posisi.x, posisi.y], "nilai": nilai.duplicate(true), "tokoh": tokoh.duplicate()}

## Kunci yang tidak ada di simpanan lama memakai nilai awal.
static func dari_kamus(d: Dictionary) -> Keadaan:
	var k := Keadaan.new()
	k.hari = int(d.get("hari", k.hari))
	k.menit = float(d.get("menit", k.menit))
	k.kas = int(d.get("kas", k.kas))
	k.reputasi = int(d.get("reputasi", 0))
	k.energi = clampf(float(d.get("energi", 100.0)), 0.0, 100.0)
	k.sudah_mulai = bool(d.get("sudah_mulai", false))
	k.lulus = bool(d.get("lulus", false))
	k.level_halte = maxi(int(d.get("level_halte", 2 if k.lulus else 1)), 1)
	k.kualitas = int(d.get("kualitas", 0))
	k.pernah_ngopi = bool(d.get("pernah_ngopi", false))
	var p: Array = d.get("posisi", [k.posisi.x, k.posisi.y])
	k.posisi = Vector2(p[0], p[1])
	k.tokoh = Tokoh.rapikan(d["tokoh"] if d.get("tokoh") is Dictionary else {})
	var n: Dictionary = d.get("nilai", {})
	for l in LANGKAH:
		if n.has(l) and n[l].size() == k.nilai[l].size():
			k.nilai[l] = n[l].map(func(x: Variant) -> float: return float(x))
	return k
