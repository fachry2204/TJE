extends SceneTree
## Memotret wajah tokoh 3D untuk kotak dialog.
## xvfb-run -a godot --path . --audio-driver Dummy -s alat/potret.gd

func _initialize() -> void:
	_main.call_deferred()

func _main() -> void:
	root.size = Vector2i(720, 720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var w := WorldEnvironment.new()
	w.environment = Environment.new()
	w.environment.background_mode = Environment.BG_COLOR
	w.environment.background_color = Color("5f7f8c")
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	w.environment.ambient_light_color = Color("dfe8f0")
	w.environment.ambient_light_energy = 0.3
	w.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	root.add_child(w)
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.6, 0.6, 0)
	l.light_energy = 0.7
	l.shadow_enabled = true
	root.add_child(l)
	var k := Camera3D.new()
	k.fov = 17
	root.add_child(k)
	for n: String in ["raka", "dirman", "leha", "ratna"]:
		var o := Orang.new(n)
		root.add_child(o)
		for i in 5:
			await process_frame
		var t := o._tulang
		o._main.active = false
		t.reset_bone_poses()
		await process_frame
		var kepala := t.global_transform * t.get_bone_global_pose(t.find_bone("Head")).origin + Vector3(0, 0.06, 0)
		k.look_at_from_position(kepala + Vector3(0.28, 0.04, 1.35), kepala)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var g := root.get_texture().get_image()
		g.resize(360, 360, Image.INTERPOLATE_LANCZOS)
		g.save_png("res://aset/gambar/potret_%s.png" % n)
		o.free()
	quit()
