extends SceneTree
## Tangkapan layar cepat di tempat-tempat penting, tanpa memainkan game.
## xvfb-run -a godot --path . --audio-driver Dummy -s tests/foto.gd -- FOLDER [nama nama ...]

## [nama, x, y, jam, putar kamera, miring kamera] dalam derajat
const TEMPAT := [["warung", 1862, 418, 6.5, 0, 37], ["zebra", 2060, 640, 8, 0, 37], ["kantor", 3260, 360, 10, 0, 14], ["kantor_malam", 3260, 400, 19.5, 0, 16], ["halte", 1000, 420, 9, 180, 14],
	["halte_selatan", 900, 1240, 9, 0, 20], ["kampus", 330, 400, 9, 0, 16], ["apartemen", 2300, 1240, 9, 180, 8], ["showroom", 950, 1240, 9, 180, 12], ["median", 2500, 830, 12, 25, 25], ["sore", 2060, 830, 17.5, -50, 18], ["malam", 1700, 850, 20, -60, 20]]

func _initialize() -> void:
	_main.call_deferred()

func _main() -> void:
	var a := OS.get_cmdline_user_args()
	Simpanan.jalur = "user://foto_%d.json" % OS.get_process_id()
	Simpanan.mulai_baru = true
	seed(5)
	change_scene_to_file("res://scenes/dunia/dunia.tscn")
	await create_timer(0.5).timeout
	var d := current_scene
	for t: Array in TEMPAT:
		if a.size() > 1 and not t[0] in a:
			continue
		d.posisi = Vector2(t[1], t[2])
		d.keadaan.menit = t[3] * 60.0
		d.putar = deg_to_rad(t[4])
		d.miring = deg_to_rad(maxf(t[5], 12))
		for i in 30:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(a[0].path_join(t[0] + ".png"))
		print(t[0], "  gambar: ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "  segitiga: ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	DirAccess.remove_absolute(Simpanan.jalur)
	quit()
