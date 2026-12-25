extends SceneTree
## Plays an AI match through the real screens and saves pictures.
## -- teams=CHAR_01+CHAR_02/CHAR_03 arena=rally out=dir/prefix at=60,200 (sim frames) vic=1,3,6
func _init(): go.call_deferred()
func grab(p): ## drawing is off between pictures, software rendering is slow
	RenderingServer.render_loop_enabled = true; await process_frame; await RenderingServer.frame_post_draw; RenderingServer.render_loop_enabled = false; root.get_texture().get_image().save_jpg(p, .9)
func go():
	var o = {"teams": "CHAR_01/CHAR_03", "arena": "sansad", "out": "/tmp/m", "at": "100", "vic": "", "touch": "", "human": ""}
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var cfg = root.get_node("Cfg"); if o.touch != "": cfg.d.touch = 1
	RenderingServer.render_loop_enabled = false
	var main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); await process_frame
	var t = []; for s in o.teams.split("/"): t.append(Array(s.split("+")))
	main._load({"teams": t, "arena": o.arena, "humans": {0: {"player": 0, "dev": -1}} if o.human != "" else {}, "level": 2}); while main.mv == null: await process_frame
	var mv = main.mv; mv.demo = true; var f = 0; var n = 0; var want = Array(o.at.split(",")).map(func(x): return int(x)); var pw = {}; print("fighters ", mv.views.size())
	while want.size() and mv.vic < 0:
		await physics_frame; f += 1
		if f >= want[0]:
			await grab("%s_%d.jpg" % [o.out, want[0]]); want.pop_front()
	if o.vic != "":
		mv.fast = 40; var g = 0
		while mv.vic < 0 and g < 40000: await physics_frame; g += 1
		print("won ", mv.sim.fs[mv.sim.featured].id, " score ", mv.sim.score)
		for v in o.vic.split(","):
			while mv.vic < float(v): await process_frame
			await grab("%s_v%s.jpg" % [o.out, v])
	quit()
