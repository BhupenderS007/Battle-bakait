extends SceneTree
## Contact sheet of every animation. usage: -s res://tools/pose_sheet.gd -- CHAR_01 out.png
func _init(): go.call_deferred()
func go():
	var a = OS.get_cmdline_user_args(); var FV = load("res://scripts/view/fighter_view.gd"); var w = Node3D.new(); root.add_child(w)
	var c = Camera3D.new(); c.projection = 1; c.size = 9.4; w.add_child(c); c.position = Vector3(8.2, 5.2, 20); c.rotation_degrees.x = -7
	var l = DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, 25, 0); w.add_child(l); var e = WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color("88a0b8"); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color.WHITE; e.environment.ambient_light_energy = .6; w.add_child(e)
	var v = FV.new().setup(a[0]); var names = Array(v.ap.get_animation_list()); v.queue_free(); names.sort(); print(names.size(), names); var i = 0
	for n in names:
		if n == "RESET" or n.ends_with("_m"): continue
		v = FV.new().setup(a[0]); w.add_child(v); v.position = Vector3((i % 10) * 1.85, 7.2 - (i / 10) * 2.15, 0); v.model.rotation.y = .95; v.ap.play(n); var L = v.ap.current_animation_length; v.ap.seek(1.6 if AnimLib.PHASED.has(n) else L * (.95 if n in ["down", "sit", "sit_down", "win"] else .45), true)
		var t = Label3D.new(); t.text = n; t.pixel_size = .008; t.position = Vector3(0, -.12, .6); v.add_child(t); i += 1
	for k in 6: await process_frame
	root.get_texture().get_image().save_png(a[1]); quit()
