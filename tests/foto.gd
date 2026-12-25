extends SceneTree
## Tangkapan layar cepat di tempat-tempat penting, tanpa memainkan game.
## xvfb-run -a godot --path . --audio-driver Dummy -s tests/foto.gd -- FOLDER [nama nama ...]

## [nama, x, y, jam, putar kamera, miring kamera] dalam derajat
const TEMPAT := [["warung", 1840, 420, 6.8, 0, 8], ["zebra", 2060, 640, 9, 40, 8], ["kantor", 3290, 760, 10, 0, 0], ["kantor_malam", 3290, 760, 19.5, 0, 0], ["halte", 1040, 425, 9, 150, 6],
	["halte_selatan", 900, 1240, 9, 20, 8], ["kampus", 330, 420, 9, 0, 0], ["apartemen", 2300, 1240, 9, 200, -4], ["showroom", 950, 1240, 9, 180, 4], ["median", 2300, 830, 12, 70, 10], ["sore", 2060, 830, 17.3, -65, 7], ["mobil", 1500, 425, 9.5, 125, 3], ["malam", 1700, 420, 20, -70, 7],
	["layang", 3840, 425, 9.5, -115, 5], ["layang_selatan", 3800, 1240, 9.5, -65, 9]]

func _initialize() -> void:
	_main.call_deferred()

func _main() -> void:
	var a := OS.get_cmdline_user_args()
	DataGame.jalur_cp = "user://foto_cp.json"
	Simpanan.jalur = "user://foto_%d.json" % OS.get_process_id()
	Simpanan.mulai_baru = true
	seed(5)
	change_scene_to_file("res://scenes/dunia/dunia.tscn")
	await create_timer(0.5).timeout
	var d := current_scene
	d.hud._toast.visible = false
	for t: Array in TEMPAT:
		if a.size() > 1 and not t[0] in a:
			continue
		d.posisi = Vector2(t[1], t[2])
		d.keadaan.menit = t[3] * 60.0
		d.putar = deg_to_rad(t[4])
		d.miring = deg_to_rad(t[5])
		for i in 14:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(a[0].path_join(t[0] + ".png"))
		print(t[0], "  gambar: ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "  segitiga: ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	DirAccess.remove_absolute(Simpanan.jalur)
	quit()
