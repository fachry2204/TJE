class_name TiraiMuat
extends CanvasLayer
## Menutup layar selagi kota dimunculkan sedikit demi sedikit. Tanpa ini kartu grafis menyiapkan
## semua bahan dalam satu gambar dan browser terlihat macet.

const LANGKAH := 40
const KIAT := ["Tahan Shift untuk berlari. Hati-hati, energi ikut berkurang.", "Jam 06.30-09.00 dan 16.30-19.00 jalanan macet. Siapkan bus lebih banyak.", "Hujan deras bikin depan kampus banjir dan bus terlambat.", "Penumpang marah? Kirim pramusapa atau ajak bicara sendiri.", "Halte yang lengkap membuka slot pegawai baru.", "Punya HP? Unggah foto halte ke IGRAM supaya makin ramai."]

var _isi: Array = []  ## [benda, lapisan asli]

static func layar(maju: float) -> Control:
	var l := ColorRect.new()
	l.color = Gaya.HITAM
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if DataGame.ambil("merek")["aktif"] == "asli":  # nama halte asli terbaca di gambar ini
		var g := TextureRect.new()
		g.texture = load("res://aset/gambar/muat.jpg")
		g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		g.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.add_child(g)
	var gelap := TextureRect.new()
	var gr := GradientTexture2D.new()
	gr.gradient = Gradient.new()
	gr.gradient.colors = PackedColorArray([Color(0.05, 0.05, 0.05, 0.15), Color(0.05, 0.05, 0.05, 0.92)])
	gr.fill_from = Vector2(0, 0.45)
	gr.fill_to = Vector2(0, 1)
	gelap.texture = gr
	gelap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gelap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.add_child(gelap)
	var kolom := VBoxContainer.new()
	kolom.add_theme_constant_override("separation", 8)
	kolom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 34)
	kolom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	kolom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var teks := Gaya.tulisan("Menyiapkan kota...", 18, Gaya.KREM, true)
	teks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kolom.add_child(teks)
	var bar := ProgressBar.new()
	bar.name = "Bar"
	bar.max_value = 1.0
	bar.step = 0.0
	bar.value = maju
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(460, 8)
	bar.add_theme_stylebox_override("background", Gaya.kotak(Color("3a3431"), 4, 0))
	bar.add_theme_stylebox_override("fill", Gaya.kotak(Gaya.ORANYE, 4, 0))
	kolom.add_child(bar)
	var kiat := Gaya.tulisan(KIAT[int(Time.get_unix_time_from_system() / 60) % KIAT.size()], 13)  # sama di layar sebelum dan sesudah ganti adegan
	kiat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kolom.add_child(kiat)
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
