class_name Orang
extends Node3D
## Tokoh 3D sederhana. Menghadap +z. Tangan dan kaki berayun saat jalan.

const RAKA := {"kulit": Color("b97f56"), "baju": Color("26272b"), "rompi": Color("f26a1b"), "celana": Color("3e5878"), "sepatu": Color("ece8df"), "rambut": Color("1d1715"), "helm": Color("f5bd1f")}
const DIRMAN := {"kulit": Color("a56e48"), "baju": Color("5d7f96"), "celana": Color("6a5d4b"), "sepatu": Color("3a2a20"), "rambut": Color("a9a59d"), "helm": Color("f0eee6"), "kumis": Color("a9a59d"), "duduk": true}
const LEHA := {"kulit": Color("c08a60"), "baju": Color("a8325a"), "celana": Color("8b2a4d"), "sepatu": Color("c9a04a"), "jilbab": Color("e9a03a"), "celemek": Color("f1e8d2"), "rok": true, "gemuk": 1.15}
const RATNA := {"kulit": Color("cf9c74"), "baju": Color("e8e6df"), "rompi": Color("b9d532"), "celana": Color("2d3440"), "sepatu": Color("1e1e20"), "rambut": Color("2a1b15"), "helm": Color("f4f4f1"), "papan": true}

var fase := 0.0
var tangan: Array[Node3D] = []
var kaki: Array[Node3D] = []

static func sembarang(r: RandomNumberGenerator) -> Dictionary:
	var pilih := func(a: Array) -> Color: return Color(str(a[r.randi() % a.size()]))
	var o := {"kulit": pilih.call(["8a5a3c", "a06a45", "b97f56", "c89468"]), "baju": pilih.call(["6f8fb0", "1f2024", "e9e6de", "8a2f2a", "3f7d5a", "c9a24a", "56606a"]),
		"celana": pilih.call(["2b2d33", "3b4a63", "b89a6a", "4a4540"]), "sepatu": pilih.call(["1e1e20", "ece8df", "5a3a22"]), "rambut": Color("1d1715")}
	if r.randf() < 0.35:
		o["jilbab"] = pilih.call(["c77f9a", "4a6a8a", "2b2d33", "d8c8a8"])
		o["rok"] = r.randf() < 0.5
	return o

func _init(r: Dictionary = RAKA) -> void:
	var g: float = r.get("gemuk", 1.0)
	var kulit: Color = r["kulit"]
	var b := Perakit.new()
	var duduk: bool = r.get("duduk", false)
	var y := 0.52 if duduk else 0.84  # tinggi pinggul
	b.silinder(Vector3(0, y - 0.05, 0), Vector3(0, y + 0.3, 0), 0.15 * g, 0.19 * g, r["baju"])
	b.silinder(Vector3(0, y + 0.3, 0), Vector3(0, y + 0.53, 0), 0.19 * g, 0.12 * g, r["baju"])
	b.kotak(Vector3(0, y - 0.1, 0), Vector3(0.3 * g, 0.12, 0.2 * g), r["celana"])
	if r.has("rompi"):
		b.silinder(Vector3(0, y - 0.02, 0), Vector3(0, y + 0.31, 0), 0.17 * g, 0.205 * g, r["rompi"])
		b.silinder(Vector3(0, y + 0.31, 0), Vector3(0, y + 0.5, 0), 0.205 * g, 0.15 * g, r["rompi"])
		b.silinder(Vector3(0, y + 0.1, 0), Vector3(0, y + 0.16, 0), 0.19 * g, 0.195 * g, Color("f4f1df"))
		b.kotak(Vector3(0, y + 0.18, 0.165 * g), Vector3(0.05, 0.28, 0.06), r["baju"])
		for s: float in [-1, 1]:
			b.kotak(Vector3(0.09 * s * g, y + 0.16, 0.15 * g), Vector3(0.035, 0.26, 0.08), Color("f4f1df"))
	if r.has("celemek"):
		b.kotak(Vector3(0, y - 0.42, 0.19 * g), Vector3(0.3, 0.78, 0.05), r["celemek"])
	if r.get("rok", false):
		b.silinder(Vector3(0, 0.12, 0), Vector3(0, y + 0.02, 0), 0.26 * g, 0.16 * g, r["celana"])
	# kepala
	var k := Vector3(0, y + 0.74, 0)
	b.silinder(k - Vector3(0, 0.26, 0), k - Vector3(0, 0.08, 0), 0.06, 0.06, kulit, 8)
	b.bola(k, Vector3(0.135, 0.165, 0.14), kulit, 8, 12)
	for s: float in [-1, 1]:
		b.bola(k + Vector3(0.05 * s, 0.02, 0.127), Vector3(0.02, 0.022, 0.012), Color("20120c"), 4, 6)
		b.kotak(k + Vector3(0.05 * s, 0.055, 0.128), Vector3(0.05, 0.012, 0.012), r.get("rambut", Color("2a1b15")))
	b.bola(k + Vector3(0, -0.02, 0.14), Vector3(0.018, 0.025, 0.02), kulit.darkened(0.08), 4, 6)
	b.kotak(k + Vector3(0, -0.075, 0.122), Vector3(0.05, 0.012, 0.012), Color("7a3a2a"))
	if r.has("kumis"):
		b.kotak(k + Vector3(0, -0.055, 0.128), Vector3(0.075, 0.018, 0.016), r["kumis"])
	if r.has("jilbab"):
		b.bola(k + Vector3(0, 0.02, -0.025), Vector3(0.165, 0.19, 0.155), r["jilbab"], 8, 12)
		b.silinder(k - Vector3(0, 0.36, 0), k - Vector3(0, 0.08, 0), 0.23 * g, 0.13, r["jilbab"])
	elif r.has("rambut"):
		b.bola(k + Vector3(0, 0.035, -0.025), Vector3(0.15, 0.155, 0.145), r["rambut"], 8, 12)
	if r.has("helm"):
		b.bola(k + Vector3(0, 0.07, -0.01), Vector3(0.175, 0.16, 0.185), r["helm"], 8, 12)
		b.kotak(k + Vector3(0, 0.055, 0.16), Vector3(0.24, 0.025, 0.12), r["helm"])
	if r.get("papan", false):
		b.kotak(Vector3(0.05, y + 0.12, 0.3), Vector3(0.26, 0.34, 0.02), Color("7a5230"), Basis(Vector3.RIGHT, -0.7))
		b.kotak(Vector3(0.05, y + 0.15, 0.31), Vector3(0.21, 0.28, 0.02), Color("fbfaf4"), Basis(Vector3.RIGHT, -0.7))
	if duduk:
		b.silinder(Vector3(0, 0, -0.02), Vector3(0, 0.42, -0.02), 0.2, 0.16, Color("c93a2c"))
		for s: float in [-1, 1]:
			b.batang(Vector3(0.09 * s, 0.47, 0), Vector3(0.12 * s, 0.47, 0.4), 0.15, r["celana"], 8)
			b.batang(Vector3(0.12 * s, 0.5, 0.4), Vector3(0.12 * s, 0.08, 0.42), 0.13, r["celana"], 8)
			b.kotak(Vector3(0.12 * s, 0, 0.47), Vector3(0.11, 0.09, 0.26), r["sepatu"])
	add_child(b.jadi())
	for s: float in [-1, 1]:
		var t := Node3D.new()
		t.position = Vector3(0.21 * s * g, y + 0.46, 0)
		var m := Perakit.new()
		m.silinder(Vector3.ZERO, Vector3(0.04 * s, -0.22, 0), 0.062, 0.058, r["baju"], 8)
		m.silinder(Vector3(0.04 * s, -0.22, 0), Vector3(0.05 * s, -0.48, 0.05), 0.045, 0.036, kulit, 8)
		m.bola(Vector3(0.05 * s, -0.52, 0.055), Vector3(0.048, 0.055, 0.048), kulit, 5, 8)
		t.add_child(m.jadi())
		t.rotation.x = -0.75 if duduk or (r.get("papan", false) and s > 0) else 0.0
		tangan.append(t)
		add_child(t)
		if duduk:
			continue
		var c := Node3D.new()
		c.position = Vector3(0.085 * s * g, y - 0.04, 0)
		var n := Perakit.new()
		n.silinder(Vector3.ZERO, Vector3(0, -0.72, 0), 0.085, 0.062, r["celana"], 8)
		n.kotak(Vector3(0, -0.8, 0.045), Vector3(0.11, 0.1, 0.27), r["sepatu"])
		c.add_child(n.jadi())
		kaki.append(c)
		add_child(c)

## `jarak` = meter yang ditempuh bingkai ini; 0 = diam. Mengembalikan true tepat saat kaki menapak.
func langkah(jarak: float, delta: float) -> bool:
	var lama := int(fase / PI)
	if jarak > 0.0:
		fase += jarak * 4.3
	var ayun := sin(fase) * 0.62 if jarak > 0.0 else 0.0
	for i in kaki.size():
		var s := 1.0 if i == 0 else -1.0
		kaki[i].rotation.x = lerpf(kaki[i].rotation.x, ayun * s, minf(delta * 16, 1))
		tangan[i].rotation.x = lerpf(tangan[i].rotation.x, -ayun * s * 0.8, minf(delta * 16, 1))
	return jarak > 0.0 and int(fase / PI) != lama
