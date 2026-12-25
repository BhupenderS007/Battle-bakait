class_name Hud
extends CanvasLayer
## In-match interface. Reads the sim, never changes it.
var sim: FightSim; var root: Control; var cards := []; var clock: Label; var pips := []; var center: Label; var sub: Label; var subbox: PanelContainer; var combo := []; var hint: Label; var touch: TouchPad; var mine: Array = []; var power_boxes := []; var t_sub := 0.0; var net: Label; var pause_b: Button; var names := []
signal pause_pressed

class Bar:
	extends Control
	var v := 1.0; var lag := 1.0; var m := 0.0; var flip := false; var col := Color.ORANGE; var small := false; var ready_ := false; var tt := 0.0
	func _process(d: float) -> void: lag = maxf(v, lag - d * .45) if lag > v else v; tt += d; queue_redraw()
	func _sk(x0: float, x1: float, y: float, h: float, c: Color) -> void:
		if x1 - x0 < .5: return
		var s := h * .35; var a := x0; var b := x1
		if flip: a = size.x - x1; b = size.x - x0; s = -s
		draw_colored_polygon(PackedVector2Array([Vector2(a + s, y), Vector2(b + s, y), Vector2(b, y + h), Vector2(a, y + h)]), c)
	func _draw() -> void:
		var h := size.y * .56; _sk(-3, size.x + 3, -3, h + 6, Color("c9c2b4")); _sk(-1.5, size.x + 1.5, -1.5, h + 3, Color("15131a")); _sk(0, size.x, 0, h, Color("3a0d10")); _sk(0, size.x * lag, 0, h, Color("d8341e"))
		var c := Color("f2a81c").lerp(Color("8fd21e"), smoothstep(.3, .8, v)) if v > .28 else Color("ff2d1a").lerp(Color("ffb080"), .5 + .5 * sin(tt * 12)); _sk(0, size.x * v, 0, h, c.darkened(.28)); _sk(0, size.x * v, 0, h * .55, c); _sk(0, size.x * v, h * .06, h * .16, c.lightened(.45))
		var my := h + 7; var mh := size.y * .15; _sk(-1.5, size.x * .6 + 1.5, my - 1.5, mh + 3, Color("15131a")); _sk(0, size.x * .6 * m, my, mh, Color("4a8cff") if not ready_ else Color("fff0a0"))

class Pips: ## rounds won, drawn as stars so no font has to supply them
	extends Control
	var won := 0; var need := 2; var right := false
	func _draw() -> void:
		for k in need:
			var c := Vector2(size.x - 16 - k * 30 if right else 16.0 + k * 30, 13); var p := PackedVector2Array(); var o := PackedVector2Array()
			for i in 10: var d := Vector2.from_angle(-PI / 2 + i * PI / 5) * (1.0 if i % 2 == 0 else .48); p.append(c + d * 10); o.append(c + d * 14)
			draw_colored_polygon(o, UI.INK); draw_colored_polygon(p, UI.GOLD if k < won else Color("7a6a86"))

func setup(s: FightSim, humans: Array, online := false) -> Hud:
	sim = s; mine = humans; root = Control.new(); root.theme = UI.theme(); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(root); UI.full(root)
	var sm := UI.safe(root, 18); sm.mouse_filter = Control.MOUSE_FILTER_IGNORE; var top := UI.hb(18); top.size_flags_vertical = 0; top.mouse_filter = Control.MOUSE_FILTER_IGNORE; sm.add_child(top)
	for t in 2:
		var col := UI.vb(6); col.size_flags_horizontal = 3; col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if t == 1:
			var mid := UI.vb(0); mid.custom_minimum_size.x = 110; mid.mouse_filter = Control.MOUSE_FILTER_IGNORE; clock = UI.label("60", 58, UI.GOLD, true); clock.horizontal_alignment = 1; mid.add_child(clock); pause_b = UI.button("रुकिए", func(): pause_pressed.emit(), 18); pause_b.focus_mode = 0; pause_b.size_flags_horizontal = 4; mid.add_child(pause_b); top.add_child(mid)
		top.add_child(col); var two := sim.team_size(t) > 1
		for i in sim.fs.size():
			var x := sim.fs[i]
			if x.team != t: continue
			var row := UI.hb(8); row.mouse_filter = Control.MOUSE_FILTER_IGNORE; col.add_child(row); var pf := Panel.new(); pf.custom_minimum_size = Vector2(52, 52) if two else Vector2(78, 78); pf.clip_contents = true; pf.add_theme_stylebox_override("panel", UI.sb(Color(GameData.fighter(x.id).color).darkened(.2), 0, 8, 3, UI.TEAM[t])); var tr := TextureRect.new(); tr.texture = UI.portrait(x.id); tr.expand_mode = 1; tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; tr.flip_h = t == 1; UI.full(tr); pf.add_child(tr)
			var b := Bar.new(); b.flip = t == 1; b.col = UI.TEAM[t]; b.custom_minimum_size = Vector2(80, 24 if two else 34); b.size_flags_horizontal = 3; var bx := UI.vb(2); bx.size_flags_horizontal = 3; bx.mouse_filter = Control.MOUSE_FILTER_IGNORE; var nm := UI.label(GameData.fighter(x.id).hindi + (" (आप)" if i in humans and humans.size() == 1 else ""), 18 if two else 23, UI.PAPER, false, 800); nm.add_theme_constant_override("outline_size", 7); nm.add_theme_color_override("font_outline_color", UI.INK); nm.horizontal_alignment = 0 if t == 0 else 2; bx.add_child(nm); bx.add_child(b)
			if t == 0: row.add_child(pf); row.add_child(bx)
			else: row.add_child(bx); row.add_child(pf)
			cards.append([i, b, pf])
		var pr := Pips.new(); pr.right = t == 0; pr.need = int(GameData.balance.rounds_to_win); pr.custom_minimum_size.y = 26; pr.mouse_filter = Control.MOUSE_FILTER_IGNORE; col.add_child(pr); pips.append(pr)
	for t in 2:
		var c := UI.label("", 50, UI.GOLD, true); c.set_anchors_preset(Control.PRESET_CENTER_LEFT if t == 0 else Control.PRESET_CENTER_RIGHT); c.offset_left = 50 if t == 0 else -350; c.offset_right = 350 if t == 0 else -50; c.offset_top = -150; c.horizontal_alignment = 0 if t == 0 else 2; root.add_child(c); combo.append(c)
	for t in 2:
		var nl := UI.label("", 30, UI.PAPER, false, 800); nl.set_anchors_preset(Control.PRESET_CENTER_LEFT if t == 0 else Control.PRESET_CENTER_RIGHT); nl.offset_left = 50 if t == 0 else -450; nl.offset_right = 450 if t == 0 else -50; nl.offset_top = -78; nl.horizontal_alignment = 0 if t == 0 else 2; nl.add_theme_constant_override("outline_size", 9); nl.add_theme_color_override("font_outline_color", Color("15131a")); nl.modulate.a = 0; root.add_child(nl); names.append(nl)
	center = UI.label("", 120, UI.GOLD, false, 800); center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); center.horizontal_alignment = 1; center.vertical_alignment = 1; center.offset_bottom = -60; center.mouse_filter = Control.MOUSE_FILTER_IGNORE; center.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; root.add_child(center); center.resized.connect(func(): center.pivot_offset = center.size / 2)
	subbox = PanelContainer.new(); subbox.add_theme_stylebox_override("panel", UI.sb(Color(UI.INK, .82), 0, 8, 0, UI.INK, 22)); subbox.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); subbox.grow_horizontal = 2; subbox.grow_vertical = 0; subbox.offset_bottom = -34; sub = UI.label("", 26, UI.PAPER, false, 700); subbox.add_child(sub); subbox.visible = false; subbox.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(subbox)
	net = UI.label("", 16, UI.PAPER); net.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); net.offset_top = -30; net.offset_left = 14; root.add_child(net)
	if Cfg.use_touch() and humans.size() > 0: touch = TouchPad.new(); touch.fighter = sim.fs[humans[0]]; root.add_child(touch); subbox.offset_bottom = -8; subbox.offset_top = 0
	else: _power_boxes(humans)
	Snd.subtitle.connect(_on_sub); return self

func _power_boxes(h: Array) -> void:
	for n in mini(2, h.size()):
		var x := sim.fs[h[n]]; var bx := UI.vb(6); bx.set_anchors_preset(Control.PRESET_BOTTOM_LEFT if x.team == 0 else Control.PRESET_BOTTOM_RIGHT); bx.grow_vertical = 0; bx.grow_horizontal = 1 if x.team == 0 else 0; bx.offset_left = 20; bx.offset_right = -20; bx.offset_bottom = -24; if x.team == 0: bx.offset_right = 340
		root.add_child(bx)
		for k in 2:
			var q: Dictionary = GameData.powers[x.id][k]; var l := UI.label("", 19, UI.PAPER, false, 700); var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", UI.sb(Color(UI.INK, .75), .1, 5, 2, Color("b06aff"), 12)); pc.add_child(l); bx.add_child(pc); power_boxes.append([x, k, l, pc, "[%s] %s" % [OS.get_keycode_string(Cfg.keys[n]["p%d" % (k + 1)]), q.name]])

func move_name(t: int, n: String) -> void: ## name of a power or throw, at that side's edge of the screen
	var l: Label = names[t]; l.text = n; l.modulate.a = 1; var tw := create_tween(); tw.tween_interval(1.0); tw.tween_property(l, "modulate:a", 0.0, .3)

func _on_sub(t: String, s: float) -> void:
	if not Cfg.d.subtitles or not is_inside_tree(): return
	sub.text = t; subbox.visible = true; t_sub = s

func shout(t: String, c := UI.GOLD, s := 120, hold := .8) -> void:
	center.text = t; center.add_theme_color_override("font_color", c); center.add_theme_font_size_override("font_size", s); center.add_theme_constant_override("outline_size", s / 7); center.modulate.a = 1; center.scale = Vector2.ONE * 1.7; center.pivot_offset = center.size / 2
	var tw := create_tween(); tw.tween_property(center, "scale", Vector2.ONE, .14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_interval(hold); tw.tween_property(center, "modulate:a", 0.0, .25)

func _process(d: float) -> void:
	if sim == null: return
	clock.text = str(ceili(sim.time)); clock.add_theme_color_override("font_color", UI.GOLD if sim.time > 10 else Color("ff4a4a"))
	for c in cards:
		var x := sim.fs[c[0]]; c[1].v = maxf(0, x.hp / x.hp_max); c[1].m = x.meter / 100.0; c[1].ready_ = sim.can_power(x, 0) or sim.can_power(x, 1); c[2].modulate = Color.WHITE if x.hp > 0 else Color(.4, .4, .45)
	for t in 2:
		if pips[t].won != sim.score[t]: pips[t].won = sim.score[t]; pips[t].queue_redraw()
		var best := 0; var dm := 0.0
		for x in sim.fs: if x.team != t and x.combo > best: best = x.combo; dm = x.combo_dmg
		combo[t].text = "%d हिट!  %d" % [best, dm] if best >= 2 else ""
	for p in power_boxes:
		var x2: FightSim.Fighter = p[0]; var ok := sim.can_power(x2, p[1]); p[2].text = p[4] + ("" if x2.cd[p[1]] <= 0 else "  %ds" % ceili(x2.cd[p[1]] / 60.0)); p[3].modulate = Color.WHITE if ok else Color(.62, .6, .68, .8)
	t_sub -= d
	if t_sub <= 0: subbox.visible = false
