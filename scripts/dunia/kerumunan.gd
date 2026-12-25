class_name Kerumunan
## Supaya orang tidak saling tembus: yang berpapasan atau menyalip bergeser ke samping.
## Yang digeser hanya gambarnya, jadi antrean dan jalurnya tidak bisa macet karenanya.

const LEBAR := 0.56  ## jarak samping minimal
const PANJANG := 0.62  ## sedekat ini di depan atau belakang harus sudah bergeser penuh
const ANCANG := 1.7  ## mulai bergeser waktu berpapasan
const PALING := 0.5
const LAJU := 1.1  ## meter per detik

static func maju(orang: Array[Node], pusat: Vector3, delta: float) -> void:
	var o: Array[Orang] = []
	for n: Orang in orang:
		var g := n.global_position
		var kini := Vector2(g.x, g.z)
		var pindah := kini - n.dulu
		n.dulu = kini
		n.setinggi = g.y
		if g.distance_to(pusat) > 16.0 or not n.is_visible_in_tree() or pindah.length() > 0.5:
			n.arah = Vector2.ZERO
			n.geser_ke(Vector2.ZERO)
			continue
		n.arah = n.arah.lerp(pindah / delta, minf(delta * 8, 1))
		o.append(n)
	for a in o:
		a.geser_ke(a.geser.move_toward(tujuan(a, o), LAJU * delta))

static func tujuan(a: Orang, o: Array[Orang]) -> Vector2:
	var t := Vector2.ZERO
	for b in o:
		if a != b:
			t += _hindari(a, b)
	return t.limit_length(PALING)

static func _hindari(a: Orang, b: Orang) -> Vector2:
	var s := b.dulu - a.dulu
	if s.length_squared() > ANCANG * ANCANG or absf(a.setinggi - b.setinggi) > 0.6:
		return Vector2.ZERO
	var a_jalan := a.arah.length() > 0.2
	var b_jalan := b.arah.length() > 0.2
	if not a_jalan:
		# Sama-sama berdiri: saling menjauh. Kalau yang satu berjalan, dia yang mengalah.
		return Vector2.ZERO if b_jalan or s.length() >= LEBAR else -s.normalized() * (LEBAR - s.length()) / 2
	var maju_a := a.arah.normalized()
	var kanan := maju_a.orthogonal()
	var depan := absf(s.dot(maju_a))
	var samping := s.dot(kanan)
	var searah := b_jalan and maju_a.dot(b.arah.normalized()) > 0.3
	var perlu := (LEBAR - absf(samping)) * (1.0 if depan < PANJANG else 0.0 if searah else clampf((ANCANG - depan) / (ANCANG - PANJANG), 0, 1))
	if perlu <= 0:
		return Vector2.ZERO
	# Segaris: yang berpapasan sama-sama ke sisi yang sama, yang searah dibagi dua sisi.
	var sisi := -signf(samping) if absf(samping) > 0.04 else 1.0 if not searah or a.get_instance_id() < b.get_instance_id() else -1.0
	return kanan * sisi * perlu * (0.5 if b_jalan else 1.0)
