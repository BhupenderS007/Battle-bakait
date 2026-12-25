extends SceneTree
func _init(): go.call_deferred()
func go():
	for a in root.get_node("GameData").arenas:
		var n = load("res://scripts/view/arena.gd").new().setup(a.id); root.add_child(n); var c = Camera3D.new(); c.fov = 46; root.add_child(c); c.position = Vector3(1.5, 3.0, 9.5); c.look_at(Vector3(0, 2.0, -5)); c.current = true
		for i in 8: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_webp("res://assets/arenas/%s.webp" % a.id, true, .82); n.free(); c.free()
	quit()
