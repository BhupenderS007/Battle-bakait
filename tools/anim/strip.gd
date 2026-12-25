extends SceneTree
## Frame strips to judge motion. -- CHAR_01 out.jpg clip,clip,... [frames] [yaw]
func _init(): go.call_deferred()
func go():
	var a = OS.get_cmdline_user_args(); var FV = load("res://scripts/view/fighter_view.gd"); var w = Node3D.new(); root.add_child(w); var cl = a[2].split(","); var N = int(a[3]) if a.size() > 3 else 10; var yaw = float(a[4]) if a.size() > 4 else 1.25
	var sz = root.size; var c = Camera3D.new(); c.projection = 1; c.size = cl.size() * 2.15; w.add_child(c); c.position = Vector3((N - 1) * .75, cl.size() * 1.075 - .15, 20)
	var l = DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, 25, 0); w.add_child(l); var e = WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color("88a0b8"); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color.WHITE; e.environment.ambient_light_energy = .6; w.add_child(e)
	for r in cl.size():
		for i in N:
			var v = FV.new().setup(a[0]); w.add_child(v); v.position = Vector3(i * 1.5, (cl.size() - 1 - r) * 2.15, 0); v.model.rotation.y = yaw; v.ap.play(cl[r]); v.ap.seek(v.ap.current_animation_length * i / (N - 1.0) * .999, true)
	for k in 4: await process_frame
	root.get_texture().get_image().save_jpg(a[1], .9); quit()
