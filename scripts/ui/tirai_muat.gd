class_name TiraiMuat
extends CanvasLayer
## Menutup layar selagi kota dimunculkan sedikit demi sedikit. Tanpa ini kartu grafis menyiapkan
## semua bahan dalam satu gambar dan browser terlihat macet.

const LANGKAH := 40

var _isi: Array = []  ## [benda, lapisan asli]

static func layar(maju: float) -> Control:
	var l := ColorRect.new()
	l.color = Gaya.HITAM
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var kolom := VBoxContainer.new()
	kolom.add_theme_constant_override("separation", 16)
	kolom.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	kolom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	kolom.grow_vertical = Control.GROW_DIRECTION_BOTH
	var teks := Gaya.tulisan("Menyiapkan kota...", 30, Gaya.KREM, true)
	teks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kolom.add_child(teks)
	var bar := ProgressBar.new()
	bar.name = "Bar"
	bar.max_value = 1.0
	bar.step = 0.0
	bar.value = maju
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(460, 14)
	bar.add_theme_stylebox_override("background", Gaya.kotak(Color("3a3431"), 7, 0))
	bar.add_theme_stylebox_override("fill", Gaya.kotak(Gaya.ORANYE, 7, 0))
	kolom.add_child(bar)
	kolom.name = "Kolom"
	l.add_child(kolom)
	return l

func _init(dunia: Node) -> void:
	layer = 100
	process_mode = PROCESS_MODE_ALWAYS
	add_child(layar(0.2))
	for n: VisualInstance3D in dunia.find_children("*", "VisualInstance3D", true, false):
		if n is GeometryInstance3D:
			_isi.append([n, n.layers])
			n.layers = 0

func _ready() -> void:
	await get_tree().process_frame  # Dunia sempat menempatkan kamera dulu
	get_tree().paused = true
	var bar: ProgressBar = get_child(0).get_node("Kolom/Bar")
	for i in LANGKAH:
		for j in range(_isi.size() * i / LANGKAH, _isi.size() * (i + 1) / LANGKAH):
			if is_instance_valid(_isi[j][0]):
				_isi[j][0].layers = _isi[j][1]
		bar.value = lerpf(0.2, 1.0, (i + 1.0) / LANGKAH)
		await get_tree().process_frame
	get_tree().paused = false
	queue_free()
