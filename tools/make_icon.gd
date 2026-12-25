extends SceneTree
func _init(): go.call_deferred()
func shot(size, layers, path):
	root.size = Vector2i(size, size); root.content_scale_size = Vector2i(size, size); var c = Control.new(); root.add_child(c); c.set_anchors_and_offsets_preset(15); root.transparent_bg = not ("bg" in layers)
	if "bg" in layers: var r = load("res://scripts/ui/ui.gd").Rays.new(); r.center = Vector2(.5, .55); r.set_anchors_and_offsets_preset(15); c.add_child(r); r.set_process(false)
	if "fg" in layers:
		var k = size * (1.0 if "bg" in layers else .68); for t in [["बकैत", .40, .09], ["बैटल", .17, -.30]]:
			var l = load("res://scripts/ui/ui.gd").label(t[0], int(k * t[1]), Color("ffcf3a") if t[1] > .3 else Color("fff1d6"), true); l.add_theme_constant_override("outline_size", int(k * .10 * (1 if t[1] > .3 else .6))); l.horizontal_alignment = 1; l.vertical_alignment = 1; l.set_anchors_and_offsets_preset(15); l.offset_top = k * t[2] * 2; l.rotation = -.10; l.pivot_offset = Vector2(size, size) / 2; c.add_child(l)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().get_region(Rect2i(0, 0, size, size)).save_png(path); c.free()
func go():
	await shot(512, ["bg", "fg"], "res://assets/icon/icon.png"); await shot(432, ["bg"], "res://assets/icon/bg.png"); await shot(432, ["fg"], "res://assets/icon/fg.png"); quit()
