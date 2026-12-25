extends SceneTree
## Saves a picture of every menu screen. -- out=prefix touch=1
func _init(): go.call_deferred()
var o = {"out": "/tmp/u", "touch": ""}
func grab(n): 
	for i in 14: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s_%s.jpg" % [o.out, n], .9)
func go():
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var N = root.get_node("Net"); var cfg = root.get_node("Cfg"); if o.touch != "": cfg.d.touch = 1
	var m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	await grab("splash"); m.menu(); await grab("menu"); m.mode(); await grab("mode"); m.setup.size = 2; m.select(); m.screen.get_meta("pick").call("CHAR_02"); m.screen.get_meta("pick").call("CHAR_09"); m.screen.get_meta("pick").call("CHAR_05"); await grab("select"); m.arena(); await grab("arena")
	m.settings(2); await grab("set2"); m.settings(1); await grab("set1"); m.help(); await grab("help"); m.credits(); await grab("credits")
	m.online(); cfg.d.port = 25990 + int(o.get("k", "0")); m._host(); while not N.up: await process_frame
	await grab("online"); N.send({"t": "create", "size": 2}); while m.where != "lobby": await process_frame
	await grab("lobby"); N.close(); await process_frame; m.setup.teams = [["CHAR_01"], ["CHAR_10"]]; m._load({"teams": m.setup.teams, "arena": "chaupal", "humans": {0: {"player": 0, "dev": -1}}}); await grab("load")
	while m.mv == null: await process_frame
	for i in 330: await physics_frame
	await grab("fight"); m.mv.toggle_pause(); await grab("pause"); quit()
