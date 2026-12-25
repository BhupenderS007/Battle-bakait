extends SceneTree
## Walks the real screens by pressing the real buttons. godot --headless --path . -s tests/test_ui.gd
var m; var n = 0; var bad = 0; var Cfg
func _init(): go.call_deferred()
func ok(c, t): n += 1; print(("ok   " if c else "FAIL ") + t); if not c: bad += 1
func wait(k = 3): for i in k: await process_frame
func until(f, s = 10.0):
	var t = Time.get_ticks_msec(); while not f.call(): 
		if Time.get_ticks_msec() - t > s * 1000: return false
		await process_frame
	return true
func buttons(r): return r.find_children("*", "BaseButton", true, false).filter(func(b): return b.is_visible_in_tree() and not b.is_queued_for_deletion())
func press(txt, r = null):
	for b in buttons(r if r else m.screen): if b is Button and b.text.begins_with(txt): b.pressed.emit(); await wait(); return true
	print("     no button ", txt); return false
func key(k, down): var e = InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; Input.parse_input_event(e)
func touch(i, p, down): var e = InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = down; Input.parse_input_event(e)
func fits(name): # nothing visible may leave the screen, except inside scroll areas
	var R = root.get_visible_rect().grow(1); var out = []
	for c in m.screen.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree() or c is SubViewportContainer: continue
		if not (c is Label or c is BaseButton or c is LineEdit): continue
		var p = c.get_parent(); var sc = false
		while p and p != m.screen: sc = sc or p is ScrollContainer; p = p.get_parent()
		if not sc and not R.encloses(c.get_global_rect()): out.append("%s %s" % [c.text if "text" in c else c.name, c.get_global_rect()])
	ok(out.is_empty(), "%s fits %s %s" % [name, root.get_visible_rect().size, out])
func go():
	Cfg = root.get_node("Cfg"); var S = [Vector2i(1280, 720), Vector2i(1600, 720), Vector2i(1024, 768)]; m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await wait(); ok(m.where == "splash", "splash opens first"); ok(await until(func(): return m.where == "menu"), "menu follows by itself")
	for t in 2: # both titles
		Cfg.put("title", t); m.menu(); await wait(); ok(m.screen.find_children("*", "Label", true, false).any(func(l): return l.text == ["बैटल बकैत", "सियासी दंगल"][t]), "title %d shows" % t)
	Cfg.put("title", 0); m.menu(); await wait()
	await press("सेटिंग्स"); ok(m.where == "settings", "settings opens"); await press("कंट्रोल"); var kb = buttons(m.screen).filter(func(b): return b is Button and b.text == "J")[0]; kb.pressed.emit(); key(KEY_G, true); key(KEY_G, false); await wait(); ok(Cfg.keys[0].light == KEY_G, "a key can be changed"); buttons(m.screen).filter(func(b): return b is Button and b.text == "K")[0].pressed.emit(); key(KEY_G, true); key(KEY_G, false); await wait(); ok(Cfg.keys[0].heavy == KEY_G and Cfg.keys[0].light == KEY_K, "a key in use is swapped, never doubled"); await press("पुराने"); ok(Cfg.keys[0].light == KEY_J, "default keys come back")
	await press("आवाज़"); var sl = m.screen.find_children("*", "HSlider", true, false); ok(sl.size() == 4, "four volume sliders"); sl[0].value = .0; ok(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "music slider mutes music"); sl[0].value = .7; await press("वापस"); ok(m.where == "menu", "back returns to menu")
	await press("दाँव"); ok(m.where == "help", "moves screen opens"); m._back(); await wait(); await press("जानकारी"); ok(m.where == "credits", "credits opens"); m._back(); await wait(); await press("बाहर"); ok(await press("नहीं"), "exit asks first")
	await press("दंगल"); await press("2 बनाम 2"); ok(m.where == "select", "2 v 2 select opens"); for c in ["CHAR_01", "CHAR_02"]: m.screen.get_meta("pick").call(c)
	m._back(); ok(m.setup.teams[0].size() == 1, "back undoes a pick"); for c in ["CHAR_02", "CHAR_03", "CHAR_04", "CHAR_05", "CHAR_06"]: m.screen.get_meta("pick").call(c)
	ok(m.setup.teams[0].size() == 2 and m.setup.teams[1].size() == 2, "extra picks are ignored, two per team"); ok(await until(func(): return m.where == "arena"), "arena screen follows"); await press("चुनावी"); ok(await until(func(): return m.where == "match"), "2 v 2 match loads"); ok(m.mv.sim.fs.size() == 4 and m.mv.humans == [0] and m.mv.ais.size() == 3, "one person and three computer fighters"); m.menu(); await wait()
	for s in S: # screen fit
		root.size = s; await wait(4); for q in [["menu", m.menu], ["mode", m.mode], ["select", m.select], ["arena", m.arena], ["settings", m.settings], ["credits", m.credits], ["online", m.online]]: q[1].call(); await wait(4); await fits(q[0])
	root.size = S[0]; m.mode(); await wait(); await press("1 बनाम 1"); for c in ["CHAR_08", "CHAR_09"]: m.screen.get_meta("pick").call(c)
	await until(func(): return m.where == "arena"); Cfg.d.touch = 1; await press("संसद"); await until(func(): return m.where == "match"); var mv = m.mv; ok(mv.hud.touch != null, "touch controls show"); mv.ais.clear(); mv.cfg.humans[1] = {"player": 1, "dev": -1}
	mv.fast = 8; ok(await until(func(): return mv.sim.phase == 2), "countdown leads to the fight"); mv.fast = 1; var tp = mv.hud.touch; var x = mv.sim.fs[0]; var x0 = x.p.x; key(KEY_D, true); for i in 20: await physics_frame
	key(KEY_D, false); ok(x.p.x > x0 + .3, "keyboard moves the fighter"); x0 = x.p.x; touch(0, tp.origin + Vector2(-80, 0), true); for i in 20: await physics_frame
	touch(0, tp.origin, false); ok(x.p.x < x0 - .2, "touch joystick moves the fighter"); for i in 6: await physics_frame
	var names = {0: "light", 1: "heavy", 2: "block", 3: "jump", 6: "dodge", 8: "crouch"}; var want = {0: 5, 1: 5, 2: 3, 3: 4, 6: 11, 8: 2}; var St = load("res://scripts/core/fight_sim.gd").St
	for b in names:
		await until(func(): return x.st == St.IDLE and x.dodge_cd <= 0 if "dodge_cd" in x else x.st == St.IDLE, 3); touch(1, tp.btn[b][0], true); var seen = {}; for i in 6: await physics_frame; seen[x.st] = true
		touch(1, tp.btn[b][0], false); var need = {0: St.ATTACK, 1: St.ATTACK, 2: St.BLOCK, 3: St.JUMP, 6: St.DODGE, 8: St.CROUCH}[b]; ok(seen.has(need), "touch button " + names[b])
	await until(func(): return x.st == St.IDLE, 3); touch(2, tp.origin + Vector2(80, 0), true); touch(3, tp.btn[2][0], true); await wait(); ok(tp.bits & 2 and tp.bits & 64, "two fingers at once"); touch(2, Vector2.ZERO, false); touch(3, Vector2.ZERO, false)
	for k in 2:
		await until(func(): return x.st == St.IDLE, 5); x.meter = 100; x.cd = [0, 0] if x.cd is Array else x.cd; touch(1, tp.btn[4 + k][0], true); await until(func(): return x.st == St.POWER, 1); ok(x.st == St.POWER and x.pw == k, "touch button P%d" % (k + 1)); touch(1, tp.btn[4 + k][0], false); await until(func(): return x.st == St.IDLE, 6)
	mv.toggle_pause(); var f = mv.sim.time; for i in 20: await physics_frame
	ok(mv.sim.time == f and m.pause_layer != null, "pause stops the match"); ok(await press("वापस", m.pause_layer) and m.pause_layer == null, "resume works"); mv.sim.fs[1].hp = 0.1; mv.ais[0] = load("res://scripts/core/ai.gd").new(2, 1); mv.demo = true; mv.fast = 6
	ok(await until(func(): return mv.sim.score[0] + mv.sim.score[1] == 1, 15), "a round ends"); mv.ais[1] = load("res://scripts/core/ai.gd").new(0, 2); mv.fast = 40; ok(await until(func(): return mv.vic >= 0, 15), "the match ends in the victory scene"); ok(mv.arena.chair != null, "the chair is there"); mv.vic = maxf(mv.vic, 3.6)
	ok(await until(func(): return mv.vic > 6.8, 12), "cinematic plays"); var v = mv.views[mv.win_i]; ok(mv.sim.fs[mv.win_i].team == mv.sim.winner, "the seated fighter is on the winning team"); ok(v.cur == "sit" and v.position.distance_to(mv.arena.chair.global_position) < .5, "the winner sits on the chair"); ok(root.get_node("Snd").crowd.stream.resource_path.ends_with("chant_%s.ogg" % v.id), "the crowd chants this winner's name"); ok(mv.steps.size() == 5, "petals, cheer, card, chant and buttons all ran"); ok(mv.over.find_children("*", "Label", true, false).any(func(l): return l.text == root.get_node("GameData").fighter(v.id).hindi), "the card names the winner")
	var old = mv.get_instance_id(); ok(await press("फिर से", mv.over), "rematch pressed"); mv = null; v = null; ok(await until(func(): return m.where == "match" and m.mv != null and m.mv.get_instance_id() != old, 8) and m.mv.cfg.teams == [["CHAR_08"], ["CHAR_09"]], "rematch starts with the same fighters"); m._match_out("menu"); await wait(); ok(m.where == "menu" and m.mv == null, "menu from the match"); Cfg.d.touch = -1; Cfg.save(); print("\n%d checks, %d failures" % [n, bad]); quit(1 if bad else 0)
