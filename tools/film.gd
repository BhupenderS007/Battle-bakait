extends SceneTree
## Films an AI match through the real screens at a fixed 30 pictures a second.
## -- teams=CHAR_01/CHAR_03 arena=rally out=dir/prefix from=300 n=60 every=2 size=...  vic=1 films the victory scene
func _init(): go.call_deferred()
func go():
	var o = {"teams": "CHAR_01/CHAR_03", "arena": "sansad", "out": "/tmp/m", "from": "300", "n": "60", "vic": "", "seed": "1", "hud": "1"}
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	seed(int(o.seed)); RenderingServer.render_loop_enabled = false
	var main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); await process_frame
	var t = []; for s in o.teams.split("/"): t.append(Array(s.split("+")))
	main._load({"teams": t, "arena": o.arena, "humans": {}, "level": 2}); while main.mv == null: await process_frame
	var mv = main.mv; mv.demo = true; mv.set_process(false); mv.set_physics_process(false); var f = 0
	if o.vic != "":
		mv.fast = 60; var g = 0
		while mv.vic < 0 and g < 4000: mv._physics_process(1 / 60.0); g += 1
	while f < int(o.from): # skip ahead, letting tweens run too
		if f % 4 == 0: await process_frame
		if o.vic == "": mv._physics_process(1 / 60.0)
		mv._process(1 / 60.0); f += 1
	if o.has("ko"): # skip to the knock-out
		mv.fast = 1; var g = 0
		while g < 30000 and not mv.sim.fs.any(func(x): return x.hp <= 0): mv._physics_process(1 / 60.0); g += 1; if g % 40 == 0: mv._process(1 / 60.0)
	RenderingServer.render_loop_enabled = true
	for i in int(o.n):
		for k in 2:
			if o.vic == "": mv._physics_process(1 / 60.0)
			mv._process(1 / 60.0)
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s_%04d.jpg" % [o.out, i], .92)
		if o.has("mask"): # same picture without the fighters, for tools/contrast.py
			for v in mv.views: v.visible = false
			await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s_%04d_b.png" % [o.out, i])
			for v in mv.views: v.visible = true
	quit()
