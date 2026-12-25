extends Node
## Screen flow: splash > menu > mode > (room) > fighters > arena > loading > match > victory > rematch/menu
var layer := CanvasLayer.new(); var screen: Control; var mv: MatchView; var pause_layer: CanvasLayer; var setup := {"size": 1, "second": 0, "teams": [[], []], "arena": "sansad"}; var toast_l: Label; var where := ""; var name_online := false

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "--server" in args: _dedicated(args); return
	add_child(layer); process_mode = Node.PROCESS_MODE_ALWAYS; get_tree().set_auto_accept_quit(false); get_tree().root.theme = UI.theme(); get_tree().quit_on_go_back = false
	var tl := CanvasLayer.new(); tl.layer = 50; add_child(tl); toast_l = UI.label("", 26, UI.PAPER, false, 800); toast_l.set_anchors_preset(Control.PRESET_CENTER_TOP); toast_l.grow_horizontal = 2; toast_l.offset_top = 24; toast_l.add_theme_stylebox_override("normal", UI.sb(UI.RED, .1, 6, 3, UI.INK, 26)); toast_l.modulate.a = 0; toast_l.mouse_filter = Control.MOUSE_FILTER_IGNORE; tl.add_child(toast_l)
	Net.error.connect(toast); Net.room.connect(_on_room); Net.started.connect(_on_started); Net.left.connect(func(): if where in ["lobby", "match"]: online()); Net.state.connect(_on_net)
	for a in args: if a.begins_with("--smoke"): _smoke(a.get_slice("=", 1)); return
	splash()

## self-check for exported builds: `-- --smoke=C:/shot.png` plays a 2 v 2 computer match, prints measurements and quits
func _smoke(out: String) -> void:
	_load({"teams": [["CHAR_01", "CHAR_04"], ["CHAR_06", "CHAR_09"]], "arena": "rally", "humans": {}, "level": 2})
	while mv == null: await get_tree().process_frame
	while mv.sim.phase != FightSim.Ph.FIGHT: await get_tree().process_frame
	var t := Time.get_ticks_msec(); var n := 0; var worst := 0.0; var dc := 0.0
	while Time.get_ticks_msec() - t < 8000: var d := Time.get_ticks_usec(); await get_tree().process_frame; worst = maxf(worst, (Time.get_ticks_usec() - d) / 1000.0); n += 1; dc = maxf(dc, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	if out != "": await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(out)
	print("SMOKE os=%s gpu=%s fps=%.1f worst_ms=%.1f draw_calls=%d tris=%d video_mem_mb=%.0f ram_mb=%.0f" % [OS.get_name(), RenderingServer.get_video_adapter_name(), n / 8.0, worst, dc, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0]); get_tree().quit()

func _dedicated(args: PackedStringArray) -> void:
	var o := {"port": "24680", "data-dir": "", "cert": "", "key": ""}
	for a in args: for k in o: if a.begins_with("--%s=" % k): o[k] = a.substr(k.length() + 3)
	var s := RoomServer.new(); add_child(s); var e := s.start(int(o.port), o["data-dir"], o.cert, o.key)
	if e != OK: printerr("server could not start on port %s (error %d)" % [o.port, e]); get_tree().quit(1); return
	Engine.max_fps = 60; print("Battle Bakait room server listening on UDP %s%s" % [o.port, " with DTLS" if o.cert != "" else " (no DTLS: LAN or VPN use only)"])

func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST: Cfg.save(); Net.close(); get_tree().quit()
	elif w == NOTIFICATION_WM_GO_BACK_REQUEST: _back()
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and not e.is_echo(): _back()
	elif e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START and where == "match" and mv: mv.toggle_pause()
	elif e is InputEventKey and e.pressed and e.physical_keycode == KEY_F11: Cfg.put("fullscreen", not Cfg.d.fullscreen)
func _back() -> void:
	match where:
		"match": if mv: mv.toggle_pause()
		"menu": confirm_quit()
		"splash": menu()
		"mode", "settings", "help", "credits": menu()
		"select": menu() if screen.get_meta("step", 0) == 0 else screen.get_meta("undo").call()
		"arena": select()
		"online": Net.close(); menu()
		"lobby": Net.quit_room()

func toast(t: String) -> void:
	toast_l.text = t; toast_l.modulate.a = 1; var tw := create_tween(); tw.tween_interval(2.4); tw.tween_property(toast_l, "modulate:a", 0.0, .4)

func _screen(n: String, a := UI.RED, b := Color("b51a34")) -> Control:
	where = n; var old := screen; screen = Control.new(); screen.name = n; screen.theme = UI.theme(); UI.full(screen); layer.add_child(screen); var r := UI.Rays.new(); r.a = a; r.b = b; UI.full(r); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; screen.add_child(r)
	if old: old.queue_free()
	screen.modulate.a = 0; create_tween().tween_property(screen, "modulate:a", 1.0, .16); return screen
func _title(p: Control, s := 120) -> void:
	var t := UI.label(Cfg.title_hi(), s, UI.GOLD, true); t.horizontal_alignment = 1; t.add_theme_constant_override("outline_size", int(s * .22)); p.add_child(t)
func _head(t: String, back: Callable) -> MarginContainer:
	var m := UI.safe(screen, 26); var v := UI.vb(14); v.name = "v"; m.add_child(v); var h := UI.hb(20); v.add_child(h); h.add_child(UI.button("वापस", back, 20)); var l := UI.label(t, 50, UI.PAPER, true); h.add_child(l); return m
func _drop_match() -> void:
	if pause_layer: pause_layer.queue_free(); pause_layer = null
	if mv: mv.queue_free(); mv = null

# ---------------------------------------------------------------- splash and menu
func splash() -> void:
	_screen("splash", UI.INK, Color("24142f")); var c := CenterContainer.new(); UI.full(c); screen.add_child(c); var v := UI.vb(10); c.add_child(v); _title(v, 170); var s := UI.label(Cfg.title() + " | देसी अखाड़ा", 28, UI.PAPER, false, 800); s.horizontal_alignment = 1; v.add_child(s)
	var d := UI.label("यह एक काल्पनिक राजनीतिक व्यंग्य वाला आर्केड गेम है। घटनाएँ, संवाद और शक्तियाँ मनगढ़ंत हैं।\nकिसी व्यक्ति या दल से इसका कोई संबंध या समर्थन नहीं है।", 19, Color("cbb8d4")); d.horizontal_alignment = 1; v.add_child(d)
	v.scale = Vector2.ONE; Snd.say("sys_title"); await get_tree().create_timer(3.2).timeout
	if where == "splash": menu()

func menu() -> void:
	_drop_match(); if Net.wanted: Net.close()
	_screen("menu"); Snd.play_music("menu"); Snd.ambience(false)
	var a: String = GameData.roster[randi() % 5].id; var b: String = GameData.roster[5 + randi() % 5].id
	for k in 2: var p := Preview.new(); p.flip = k == 1; p.set_anchors_preset(Control.PRESET_FULL_RECT); p.anchor_left = -.02 if k == 0 else .62; p.anchor_right = .38 if k == 0 else 1.02; p.anchor_top = .16; screen.add_child(p); p.show_id(a if k == 0 else b)
	var m := UI.safe(screen, 20); m.mouse_filter = Control.MOUSE_FILTER_IGNORE; var v := UI.vb(12); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; m.add_child(v); _title(v, 128); var s := UI.label(Cfg.title(), 26, UI.PAPER, false, 800); s.horizontal_alignment = 1; v.add_child(s)
	var col := UI.vb(14); col.size_flags_horizontal = 4; v.add_child(col); var first := UI.button("दंगल शुरू करें", mode, 32, 380); col.add_child(first); col.add_child(UI.button("प्राइवेट रूम", online, 26, 380)); col.add_child(UI.button("दाँव-पेच सीखें", help, 26, 380))
	var h := UI.hb(14); h.alignment = BoxContainer.ALIGNMENT_CENTER; col.add_child(h); h.add_child(UI.button("सेटिंग्स", settings, 22)); h.add_child(UI.button("जानकारी", credits, 22)); h.add_child(UI.button("बाहर", confirm_quit, 22)); first.grab_focus()

func confirm_quit() -> void: _ask("अखाड़ा छोड़कर जा रहे हैं?", "हाँ, बाहर", func(): Cfg.save(); get_tree().quit())
func _ask(t: String, yes: String, f: Callable) -> void:
	var o := ColorRect.new(); o.color = Color(0, 0, 0, .6); UI.full(o); screen.add_child(o); var c := CenterContainer.new(); UI.full(c); o.add_child(c); var p := PanelContainer.new(); c.add_child(p); var v := UI.vb(20); p.add_child(v); v.add_child(UI.label(t, 30, UI.PAPER, false, 800)); var h := UI.hb(18); h.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(h); h.add_child(UI.button(yes, f, 24)); var n := UI.button("नहीं, रुकते हैं", func(): o.queue_free(), 24); h.add_child(n); n.grab_focus()

# ---------------------------------------------------------------- local match setup
func mode() -> void:
	_screen("mode", UI.SAFF, Color("f07810")); Snd.play_music("select"); var m := _head("मुकाबला चुनिए", menu); var v: VBoxContainer = m.get_node("v"); var h := UI.hb(30); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.size_flags_vertical = 6; v.add_child(h)
	var go := func(n):
		setup.size = n
		if n == 1 and setup.second == 1: setup.second = 0
		select()
	for n in [1, 2]:
		var b := UI.button("%d बनाम %d\n%s" % [n, n, "सीधी टक्कर" if n == 1 else "जोड़ी नंबर वन (हर टीम में 2)"], go.bind(n), 34, 420); b.custom_minimum_size.y = 230; h.add_child(b); if n == 1: b.grab_focus()
	var g := UI.hb(20); g.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(g); g.add_child(UI.label("मुश्किल:", 24, UI.INK, false, 800)); _choice(g, ["आसान", "ठीक-ठाक", "बकैत"], Cfg.d.difficulty, func(i): Cfg.put("difficulty", i))
	if not OS.has_feature("mobile") or Input.get_connected_joypads().size() > 0:
		var g2 := UI.hb(20); g2.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(g2); g2.add_child(UI.label("दूसरा खिलाड़ी:", 24, UI.INK, false, 800)); _choice(g2, ["कोई नहीं", "साथी (2 बनाम 2)", "विरोधी"], setup.second, func(i): setup.second = i)

func _choice(p: Control, opts: Array, now: int, f: Callable) -> void:
	var bs := []; var g := ButtonGroup.new()
	for i in opts.size(): var b := Button.new(); b.text = opts[i]; b.toggle_mode = true; b.button_group = g; b.button_pressed = i == now; b.add_theme_font_size_override("font_size", 20); b.pressed.connect(func(): Snd.sfx("ui_move"); f.call(i)); p.add_child(b); bs.append(b)

func select() -> void:
	_screen("select", UI.NAVY, Color("352d7a")); Snd.play_music("select"); Snd.say("sys_select", true); setup.teams = [[], []]; var n: int = setup.size; var m := _head("पहलवान चुनिए", _back); var v: VBoxContainer = m.get_node("v"); var step := [0]; screen.set_meta("step", 0)
	var mid := UI.hb(14); mid.size_flags_vertical = 3; v.add_child(mid); var pv := []; var info := []
	var slot_names := ["आपका पहलवान", "आपका साथी", "विरोधी", "विरोधी का साथी"] if n == 2 else ["आपका पहलवान", "विरोधी"]
	var grid := GridContainer.new(); grid.columns = 5; grid.add_theme_constant_override("h_separation", 10); grid.add_theme_constant_override("v_separation", 10)
	for t in 2:
		var c := UI.vb(2); c.size_flags_horizontal = 3; var p := Preview.new(); p.flip = t == 1; p.size_flags_vertical = 3; c.add_child(p); var l := UI.label("", 24, UI.PAPER, false, 800); l.horizontal_alignment = 1; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.y = 104; c.add_child(l); pv.append(p); info.append(l)
		if t == 1: var gc := UI.vb(12); gc.alignment = BoxContainer.ALIGNMENT_CENTER; mid.add_child(gc); var who := UI.label("", 30, UI.GOLD, false, 800); who.horizontal_alignment = 1; who.name = "who"; gc.add_child(who); gc.add_child(grid); var rb := UI.button("जो भी आ जाए (रैंडम)", func(): _pick_random(), 20); rb.size_flags_horizontal = 4; gc.add_child(rb); screen.set_meta("who", who)
		mid.add_child(c)
	var team_of := func(s): return 0 if s < n else 1
	var refresh := func(): screen.get_meta("who").text = slot_names[mini(step[0], slot_names.size() - 1)]; screen.get_meta("who").add_theme_color_override("font_color", UI.TEAM[team_of.call(step[0])].lightened(.25)); screen.set_meta("step", step[0])
	var show := func(id):
		if step[0] >= n * 2: return
		var t2: int = team_of.call(step[0]); var r := GameData.fighter(id); pv[t2].show_id(id); info[t2].text = "%s\n%s | %s" % [r.hindi, GameData.powers[id][0].name, GameData.powers[id][1].name]
	var pick := func(id):
		if step[0] >= n * 2: return
		show.call(id); var t3: int = team_of.call(step[0]); setup.teams[t3].append(id); pv[t3].cheer(); Snd.sfx("p_charge", 1.3, -6); step[0] += 1; refresh.call()
		if step[0] == n * 2:
			await get_tree().create_timer(.7).timeout
			if where == "select": arena()
	screen.set_meta("pick", pick); screen.set_meta("undo", func(): step[0] -= 1; setup.teams[team_of.call(step[0])].pop_back(); refresh.call())
	for r in GameData.roster:
		var b := Button.new(); b.custom_minimum_size = Vector2(122, 150); var s := UI.sb(Color(r.color).darkened(.15), 0, 8, 4, UI.INK, 0); var h: StyleBoxFlat = s.duplicate(); h.border_color = UI.GOLD; h.bg_color = Color(r.color).lightened(.2)
		for k in ["normal", "pressed", "disabled"]: b.add_theme_stylebox_override(k, s)
		b.add_theme_stylebox_override("hover", h); b.add_theme_stylebox_override("focus", h); b.clip_contents = true
		var i := TextureRect.new(); i.texture = UI.portrait(r.id); i.expand_mode = 1; i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; i.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.full(i); i.offset_left = 4; i.offset_right = -4; i.offset_top = 4; i.offset_bottom = -30; b.add_child(i)
		var l2 := UI.label(r.call, 16, UI.PAPER, false, 800); l2.horizontal_alignment = 1; l2.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); l2.offset_top = -30; l2.offset_bottom = -4; l2.offset_left = 4; l2.offset_right = -4; l2.vertical_alignment = 1; l2.add_theme_stylebox_override("normal", UI.sb(UI.INK, 0, 0, 0, UI.INK, 2)); l2.clip_text = true; b.add_child(l2)
		b.mouse_entered.connect(show.bind(r.id)); b.focus_entered.connect(func(): Snd.sfx("ui_move", 1, -8); show.call(r.id)); b.pressed.connect(pick.bind(r.id)); grid.add_child(b)
	refresh.call(); grid.get_child(0).grab_focus()
func _pick_random() -> void: screen.get_meta("pick").call(GameData.roster[randi() % GameData.roster.size()].id)

func arena() -> void:
	_screen("arena", UI.TEAL, Color("0e8f8a")); var m := _head("अखाड़ा चुनिए", select); var v: VBoxContainer = m.get_node("v"); var h := GridContainer.new(); h.columns = 4; h.add_theme_constant_override("v_separation", 8); h.add_theme_constant_override("h_separation", 18); h.size_flags_vertical = 6; h.size_flags_horizontal = 4; v.add_child(h)
	for a in GameData.arenas:
		var c := UI.vb(10); h.add_child(c); var t := TextureRect.new(); t.texture = load("res://assets/arenas/%s.webp" % a.id) if ResourceLoader.exists("res://assets/arenas/%s.webp" % a.id) else null; t.custom_minimum_size = Vector2(250, 128); t.expand_mode = 1; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; c.add_child(t); var b := UI.button(a.name, func(): setup.arena = a.id; fight(), 24); c.add_child(b); var l := UI.label(a.desc, 18, UI.INK, false, 700); l.horizontal_alignment = 1; c.add_child(l); if a == GameData.arenas[0]: b.grab_focus()

func fight() -> void:
	var hum := {0: {"player": 0, "dev": _dev(0)}}
	if setup.second == 1 and setup.size == 2: hum[1] = {"player": 1, "dev": _dev(1)}
	elif setup.second == 2: hum[int(setup.size)] = {"player": 1, "dev": _dev(1)}
	_load({"teams": setup.teams.duplicate(true), "arena": setup.arena, "humans": hum})
func _dev(p: int) -> int: ## with one pad and two people, the pad goes to player 2
	var j := Input.get_connected_joypads(); if setup.second > 0 and j.size() == 1: return j[0] if p == 1 else -1
	return j[p] if p < j.size() else -1

func _load(c: Dictionary) -> void:
	_drop_match(); _screen("loading", UI.INK, Color("24142f")); var cc := CenterContainer.new(); UI.full(cc); screen.add_child(cc); var v := UI.vb(20); cc.add_child(v); var h := UI.hb(40); h.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(h)
	for t in 2:
		if t == 1: h.add_child(UI.label("बनाम", 80, UI.RED, true))
		for id in c.teams[t]: var b := UI.vb(4); var i := TextureRect.new(); i.texture = UI.portrait(id); i.custom_minimum_size = Vector2(210, 240); i.expand_mode = 1; i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; i.flip_h = t == 1; b.add_child(i); var l := UI.label(GameData.fighter(id).hindi, 24, UI.TEAM[t].lightened(.3), false, 800); l.horizontal_alignment = 1; b.add_child(l); h.add_child(b)
	var tip := UI.label(GameData.dialogue.loading[randi() % GameData.dialogue.loading.size()], 26, UI.PAPER); tip.horizontal_alignment = 1; v.add_child(tip)
	await get_tree().create_timer(.55 if c.get("online", false) else 1.1).timeout
	mv = MatchView.new(); add_child(mv); var e := mv.setup(c)
	if e != "": toast(e); mv.queue_free(); mv = null; menu(); return
	mv.finished.connect(_match_out); where = "match"; screen.queue_free(); screen = null

func _match_out(a: String) -> void:
	match a:
		"pause": _pause()
		"resume": if pause_layer: pause_layer.queue_free(); pause_layer = null
		"rematch":
			if mv.online: Net.send({"t": "lobby"}); _drop_match(); lobby()
			else: _load(mv.cfg)
		"select": _drop_match(); select()
		"menu": menu()

func _pause() -> void:
	pause_layer = CanvasLayer.new(); pause_layer.layer = 20; add_child(pause_layer); var o := ColorRect.new(); o.color = Color(.08, .03, .12, .72); o.theme = UI.theme(); UI.full(o); pause_layer.add_child(o); var c := CenterContainer.new(); UI.full(c); o.add_child(c); var v := UI.vb(14); c.add_child(v); var l := UI.label("चाय ब्रेक", 90, UI.GOLD, true); l.horizontal_alignment = 1; v.add_child(l)
	var first := UI.button("वापस अखाड़े में", mv.toggle_pause, 28, 380); v.add_child(first)
	if not mv.online: v.add_child(UI.button("मुकाबला फिर से", func(): _load(mv.cfg), 24, 380))
	_volumes(v); v.add_child(UI.button("मेन मेन्यू", menu, 24, 380)); first.grab_focus()

# ---------------------------------------------------------------- settings, help, credits
func _slider(p: Control, t: String, k: String, lo := 0.0, hi := 1.0) -> void:
	var h := UI.hb(16); var l := UI.label(t, 22); l.custom_minimum_size.x = 190; h.add_child(l); var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = .05; s.value = Cfg.d[k]; s.custom_minimum_size = Vector2(300, 34); s.size_flags_vertical = 4; s.value_changed.connect(func(x): Cfg.put(k, x); Snd.sfx("hit_light")); h.add_child(s); p.add_child(h)
func _volumes(p: Control) -> void:
	for a in [["संगीत", "music"], ["साउंड इफ़ेक्ट", "sfx"], ["आवाज़", "voice"], ["भीड़", "crowd"]]: _slider(p, a[0], a[1])
func _check(p: Control, t: String, k: String) -> void:
	var c := CheckButton.new(); c.text = t; c.button_pressed = Cfg.d[k]; c.toggled.connect(func(x): Cfg.put(k, x)); p.add_child(c)
func settings(tab := 0) -> void:
	_screen("settings", UI.NAVY, Color("352d7a")); var m := _head("सेटिंग्स", menu); var v: VBoxContainer = m.get_node("v"); var h := UI.hb(12); v.add_child(h); _choice(h, ["आवाज़", "ग्राफ़िक्स और गेम", "कंट्रोल"], tab, settings); var sc := ScrollContainer.new(); sc.size_flags_vertical = 3; v.add_child(sc); var p := PanelContainer.new(); p.size_flags_horizontal = 3; sc.add_child(p); var b := UI.vb(14); p.add_child(b)
	match tab:
		0: _volumes(b); _check(b, "सबटाइटल दिखाएँ", "subtitles")
		1:
			var g := UI.hb(12); g.add_child(UI.label("ग्राफ़िक्स:", 22)); _choice(g, ["हल्का", "संतुलित", "बढ़िया"], Cfg.d.quality, func(i): Cfg.put("quality", i)); b.add_child(g); var g2 := UI.hb(12); g2.add_child(UI.label("गेम का नाम:", 22)); _choice(g2, GameData.TITLES, Cfg.d.title, func(i): Cfg.put("title", i)); b.add_child(g2); _check(b, "कैमरा झटका", "shake")
			if OS.has_feature("pc"): _check(b, "फ़ुलस्क्रीन (F11)", "fullscreen")
		2:
			var g3 := UI.hb(12); g3.add_child(UI.label("स्क्रीन बटन:", 22)); _choice(g3, ["अपने आप", "बंद", "चालू"], int(Cfg.d.touch) + 1, func(i): Cfg.put("touch", i - 1)); b.add_child(g3); _slider(b, "बटन का आकार", "touch_scale", .7, 1.3); _slider(b, "बटन की चमक", "touch_alpha", .3, 1.0)
			b.add_child(UI.label("कीबोर्ड: बटन दबाइए, फिर नई की दबाइए।", 20, UI.GOLD)); var gr := GridContainer.new(); gr.columns = 3; gr.add_theme_constant_override("h_separation", 26); gr.add_theme_constant_override("v_separation", 8); b.add_child(gr); for t in ["", "खिलाड़ी 1", "खिलाड़ी 2"]: gr.add_child(UI.label(t, 22, UI.PAPER, false, 800))
			for a in Cfg.ACTIONS:
				gr.add_child(UI.label(Cfg.LABELS[a], 22)); for pl in 2: var kb := UI.button(OS.get_keycode_string(Cfg.keys[pl][a]), func(): pass, 19, 200); kb.pressed.connect(_rebind.bind(kb, pl, a)); gr.add_child(kb)
			b.add_child(UI.button("पुराने बटन वापस लाएँ", func(): Cfg.keys = [Cfg.DEF1.duplicate(), Cfg.DEF2.duplicate()]; Cfg.save(); settings(2), 20))
var _wait_key := []
func _rebind(b: Button, p: int, a: String) -> void: b.text = "की दबाइए..."; _wait_key = [b, p, a]
func _input(e: InputEvent) -> void:
	if _wait_key.size() and e is InputEventKey and e.pressed:
		get_viewport().set_input_as_handled(); var w := _wait_key; _wait_key = []
		if not is_instance_valid(w[0]): return
		var code: int = e.physical_keycode
		if code != KEY_ESCAPE:
			for pl in 2: for a in Cfg.ACTIONS: if Cfg.keys[pl][a] == code: Cfg.keys[pl][a] = Cfg.keys[w[1]][w[2]] # swap, so nothing ends up unbound or doubled
			Cfg.keys[w[1]][w[2]] = code; Cfg.save()
		settings(2)

func help() -> void:
	_screen("help", UI.TEAL, Color("0e8f8a")); var m := _head("दाँव-पेच", menu); var v: VBoxContainer = m.get_node("v"); var sc := ScrollContainer.new(); sc.size_flags_vertical = 3; v.add_child(sc); var p := PanelContainer.new(); p.size_flags_horizontal = 3; sc.add_child(p); var b := UI.vb(12); p.add_child(b); var K := func(a): return OS.get_keycode_string(Cfg.keys[0][a])
	for l in ["चलना: %s %s, गहराई में: %s %s" % [K.call("left"), K.call("right"), K.call("up"), K.call("down")], "हल्का वार %s  |  भारी वार %s  |  ब्लॉक %s  |  जंप %s" % [K.call("light"), K.call("heavy"), K.call("block"), K.call("jump")], "डॉज %s  |  झुकना %s  |  पटकनी %s  |  सुपरपावर %s और %s" % [K.call("dodge"), K.call("crouch"), K.call("throw"), K.call("p1"), K.call("p2")], "कॉम्बो: हल्का, हल्का, हल्का। या हल्का, हल्का, भारी।  झुककर हल्का = पैर पर वार।  झुककर भारी = अपरकट।", "नीचे के वार झुककर ब्लॉक कीजिए। पटकनी ब्लॉक से नहीं रुकती: कूदिए या डॉज कीजिए।", "वार करने और खाने से मीटर भरता है। मीटर से सुपरपावर चलती है।"]: var t := UI.label(l, 22); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.add_child(t)
	for r in GameData.roster:
		var h := UI.hb(16); b.add_child(h); var i := TextureRect.new(); i.texture = UI.portrait(r.id); i.custom_minimum_size = Vector2(110, 120); i.expand_mode = 1; i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; h.add_child(i); var c := UI.vb(2); c.size_flags_horizontal = 3; h.add_child(c); c.add_child(UI.label("%s  (%s)" % [r.hindi, r.tag], 26, UI.GOLD, false, 800))
		for q in GameData.powers[r.id]: var t2 := UI.label("%s: %s  तोड़: %s" % [q.name, q.desc, q.counter], 19); t2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; c.add_child(t2)
func credits() -> void:
	_screen("credits", UI.INK, Color("24142f")); var m := _head("जानकारी", menu); var l := UI.label("%s v%s\n\nकाल्पनिक राजनीतिक व्यंग्य। संवाद उद्घोषक के हैं, किसी असली व्यक्ति के कथन नहीं।\nकिसी व्यक्ति, दल या संस्था से संबंध या समर्थन का दावा नहीं।\n\nउद्घोषक और भीड़: कंप्यूटर से बनी अस्थायी आवाज़ें। संगीत और साउंड इफ़ेक्ट: इसी गेम के लिए मौलिक।\nइंजन: Godot %s (MIT)   फ़ॉन्ट: Baloo 2, Modak (SIL OFL)" % [Cfg.title(), ProjectSettings.get_setting("application/config/version"), Engine.get_version_info().string], 23); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; m.get_node("v").add_child(l)

# ---------------------------------------------------------------- private rooms
func online() -> void:
	_drop_match(); _screen("online", UI.SAFF, Color("f07810")); Snd.play_music("select"); var m := _head("प्राइवेट रूम", func(): Net.close(); menu()); var v: VBoxContainer = m.get_node("v"); var h := UI.hb(24); h.size_flags_vertical = 3; v.add_child(h)
	var field := _field
	var a := PanelContainer.new(); a.size_flags_horizontal = 3; h.add_child(a); var av := UI.vb(12); a.add_child(av); av.add_child(UI.label("1. सर्वर से जुड़िए", 28, UI.GOLD, false, 800)); field.call(av, "आपका नाम", "name"); field.call(av, "सर्वर का पता", "server", "192.168.1.5"); field.call(av, "पोर्ट", "port"); av.add_child(UI.button("जुड़िए", func(): Net.join_server(Cfg.d.server, int(Cfg.d.port), Cfg.d.name), 22))
	av.add_child(UI.button("इसी डिवाइस पर होस्ट कीजिए (LAN)", _host, 22)); var st := UI.label(_net_text(), 20); st.name = "st"; st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; av.add_child(st); screen.set_meta("st", st)
	var c := PanelContainer.new(); c.size_flags_horizontal = 3; h.add_child(c); var cv := UI.vb(14); c.add_child(cv); cv.add_child(UI.label("2. कमरा बनाइए या कोड डालिए", 28, UI.GOLD, false, 800)); var need := []
	for n in [1, 2]: var b := UI.button("नया कमरा: %d बनाम %d" % [n, n], func(): Net.send({"t": "create", "size": n}), 24); cv.add_child(b); need.append(b)
	var code: LineEdit = field.call(cv, "कमरे का कोड", "", "ABC234"); code.max_length = 6; var j := UI.button("कमरे में जाइए", func(): Net.send({"t": "join", "code": code.text}), 24); cv.add_child(j); need.append(j); code.text_submitted.connect(func(_x): Net.send({"t": "join", "code": code.text})); screen.set_meta("need", need); _on_net("on" if Net.up else "off")
func _field(p: Control, t: String, k: String, ph := "") -> LineEdit:
	var r := UI.hb(12); var l := UI.label(t, 20); l.custom_minimum_size.x = 130; r.add_child(l); var e := LineEdit.new(); e.text = str(Cfg.d[k]) if k != "" else ""; e.placeholder_text = ph; e.size_flags_horizontal = 3; e.custom_minimum_size = Vector2(220, 46); e.max_length = 64; r.add_child(e); p.add_child(r)
	if k != "": e.text_changed.connect(func(x): Cfg.d[k] = int(x) if k == "port" else x; Cfg.save())
	return e
func _host() -> void:
	var e := Net.host_lan(int(Cfg.d.port))
	if e != "": toast(e)
	else: Net.join_server("127.0.0.1", int(Cfg.d.port), Cfg.d.name)
func _net_text() -> String:
	if not Net.up: return "जुड़े नहीं हैं।"
	return "जुड़ गए।" + (" दोस्त यह पता डालें: %s (पोर्ट %d)" % [", ".join(Net.lan_ips()), int(Cfg.d.port)] if Net.server else "")
func _on_net(s: String) -> void:
	if where == "online" and screen.has_meta("need"):
		for b in screen.get_meta("need"): b.disabled = not Net.up
		screen.get_meta("st").text = "जुड़ रहे हैं..." if s in ["connecting", "reconnecting"] else _net_text()
	elif where == "lobby" and s == "off": online()

func _on_room(d: Dictionary) -> void:
	if where in ["online", "lobby"] and d.state == "lobby": lobby()
	elif where == "match" and mv and mv.online and d.state == "lobby" and mv.vic >= 0: _drop_match(); lobby()
func lobby() -> void:
	var d := Net.info
	if d.is_empty(): online(); return
	var keep: bool = where == "lobby"; _screen("lobby", UI.TEAL, Color("0e8f8a")); if keep: screen.modulate.a = 1
	var me: Dictionary = d.players[d.you]; var m := _head("कमरा: " + d.code, func(): Net.quit_room()); var v: VBoxContainer = m.get_node("v"); var top: HBoxContainer = v.get_child(0); top.add_child(UI.button("न्योता कॉपी करें", func(): DisplayServer.clipboard_set("%s में आओ! कमरा कोड: %s  सर्वर: %s  पोर्ट: %d" % [Cfg.title(), d.code, (Net.lan_ips() + ["?"])[0] if Net.server else Cfg.d.server, int(Cfg.d.port)]); toast("न्योता कॉपी हो गया"), 18))
	var h := UI.hb(20); v.add_child(h)
	for t in 2:
		var p := PanelContainer.new(); p.size_flags_horizontal = 3; p.add_theme_stylebox_override("panel", UI.sb(Color(UI.INK, .9), 0, 10, 4, UI.TEAM[t], 18)); h.add_child(p); var b := UI.vb(8); p.add_child(b); var th := UI.hb(12); b.add_child(th); th.add_child(UI.label("टीम %d" % (t + 1), 28, UI.TEAM[t].lightened(.2), false, 800)); if me.team != t: th.add_child(UI.button("इस टीम में आइए", func(): Net.send({"t": "seat", "team": t}), 16))
		var c := 0
		for x in d.players:
			if x.team != t: continue
			c += 1; var r := UI.hb(12); b.add_child(r); var i := TextureRect.new(); i.texture = UI.portrait(x.ch); i.custom_minimum_size = Vector2(80, 84); i.expand_mode = 1; i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; r.add_child(i); r.add_child(UI.label("%s%s\n%s  %s" % [x.name, " (होस्ट)" if x.host else "", GameData.fighter(x.ch).hindi, "तैयार!" if x.ready else ("इंतज़ार..." if x.on else "कनेक्शन टूटा")], 20, UI.PAPER, false, 700))
		for k in int(d.size) - c: b.add_child(UI.label("खाली जगह" + (": बॉट खेलेगा" if d.bots else ""), 20, Color("b7a6c4")))
	var g := UI.hb(6); g.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(g)
	for r2 in GameData.roster: var b2 := Button.new(); b2.icon = UI.portrait(r2.id); b2.expand_icon = true; b2.custom_minimum_size = Vector2(84, 92); b2.tooltip_text = r2.hindi; b2.add_theme_stylebox_override("normal", UI.sb(Color(r2.color), 0, 6, 4, UI.GOLD if me.ch == r2.id else UI.INK, 4)); b2.pressed.connect(func(): Net.send({"t": "pick", "ch": r2.id})); g.add_child(b2)
	var f := HFlowContainer.new(); f.alignment = FlowContainer.ALIGNMENT_CENTER; f.add_theme_constant_override("h_separation", 12); f.add_theme_constant_override("v_separation", 8); v.add_child(f)
	if me.host:
		var ar := []; var now := 0
		for i2 in GameData.arenas.size(): ar.append(GameData.arenas[i2].name)
		for i2 in GameData.arenas.size(): if GameData.arenas[i2].id == d.arena: now = i2
		_choice(f, ar, now, func(i3): Net.send({"t": "opt", "arena": GameData.arenas[i3].id}))
	var f2 := UI.hb(18); f2.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(f2); f2.add_child(UI.button("तैयार नहीं" if me.ready else "मैं तैयार हूँ", func(): Net.send({"t": "ready", "on": not me.ready}), 24))
	if me.host: f2.add_child(UI.button("बॉट: " + ("चालू" if d.bots else "बंद"), func(): Net.send({"t": "opt", "bots": not d.bots}), 24)); f2.add_child(UI.button("मुकाबला शुरू", func(): Net.send({"t": "start"}), 26))
func _on_started(d: Dictionary) -> void:
	if where == "match" and mv and mv.online: return # reconnected into the running match
	_load({"teams": d.teams, "arena": d.arena, "online": true, "you": d.you, "names": d.names})
