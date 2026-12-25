class_name Tamu
extends RefCounted
## Jadwal Tamu Istimewa. Datang sendiri-sendiri naik bus, sesekali bersamaan. Tanpa tampilan.

## Tiap isi: {"menit": float, "siapa": Array[int]}, urut waktu.
var jadwal: Array[Dictionary] = []
var hadir: Array[int] = []
var di := "utama1"  ## halte tempat mereka turun
var sisi := 1  ## kunci Antrean.baris dari bus yang mengantar
var _pulang := 0.0
var _data: Dictionary = DataGame.ambil("tamu")

## Dipanggil tiap pagi. Halte yang levelnya belum cukup tidak didatangi.
func susun(level: int, r: RandomNumberGenerator) -> void:
	jadwal.clear()
	hadir.clear()
	if level < int(_data["level_minimal"]):
		return
	var kelompok: Array = []
	if r.randf() < float(_data["peluang_bersamaan"]):
		kelompok.append(semua())
	else:
		for i in semua():
			if r.randf() < float(_data["peluang_per_tamu"]):
				kelompok.insert(r.randi_range(0, kelompok.size()), [i])
	# Hari dibagi rata per kedatangan, jadi dua tamu yang datang sendiri tidak pernah bertemu.
	var mulai := float(_data["jam_mulai"]) * 60
	var petak := (float(_data["jam_akhir"]) * 60 - mulai) / maxi(kelompok.size(), 1)
	for i in kelompok.size():
		jadwal.append({"menit": mulai + i * petak + r.randf() * maxf(petak - float(_data["lama_menit"]), 0), "siapa": kelompok[i]})

func semua() -> Array:
	return range((_data["tokoh"] as Array).size())

## Tamu yang waktunya tiba tetapi belum naik bus. Kosong kalau belum ada.
func menunggu_bus(menit: float) -> Array:
	return jadwal[0]["siapa"] if hadir.is_empty() and not jadwal.is_empty() and menit >= float(jadwal[0]["menit"]) else []

func turun(menit: float) -> void:
	hadir.assign(jadwal.pop_front()["siapa"])
	_pulang = menit + float(_data["lama_menit"])

func waktunya_pulang(menit: float) -> bool:
	return not hadir.is_empty() and menit >= _pulang

## Dipakai tombol uji Game CP: tamu datang dengan bus berikutnya.
func panggil(siapa: Array, menit: float) -> void:
	hadir.clear()
	jadwal.push_front({"menit": menit, "siapa": siapa})

func pengali() -> int:
	if hadir.is_empty():
		return 1
	return int(_data["pengali_sendiri"] if hadir.size() == 1 else _data["pengali_bersamaan"])

func penumpang(dasar: int) -> int:
	return mini(dasar * pengali(), int(_data["penumpang_maksimal"]))

func nama(siapa: Array) -> String:
	return ", ".join(siapa.map(func(i: int) -> String: return DataGame.teks(_data["tokoh"][i]["nama"])))
