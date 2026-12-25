class_name TouchPad
extends Control
## Multi-touch joystick and buttons. bits holds the current input.
var bits := 0; var stick := -1; var origin := Vector2.ZERO; var knob := Vector2.ZERO; var held := {}; var btn := []; var fighter: FightSim.Fighter; var id := ""; var R := 118.0; var pad := [0.0, 0.0, 0.0]
func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE; UI.full(self); resized.connect(_layout); _layout()
func _layout() -> void:
	var s: float = Cfg.d.touch_scale; R = 92 * s; var I := FightSim.In; pad = [30.0, 30.0, 26.0]
	if OS.has_feature("mobile"):
		var a := DisplayServer.get_display_safe_area(); var w := DisplayServer.window_get_size(); var k := size.x / maxf(1, w.x); pad = [30 + maxf(0, a.position.x) * k, 30 + maxf(0, w.x - a.end.x) * k, 26 + maxf(0, w.y - a.end.y) * k]
	var e := Vector2(size.x - pad[1], size.y - pad[2]); var r := 50.0 * s
	btn = [[e + Vector2(-190, -62) * s, r * 1.1, I.LIGHT, "वार", UI.SAFF], [e + Vector2(-72, -118) * s, r * 1.1, I.HEAVY, "भारी", UI.RED], [e + Vector2(-318, -58) * s, r, I.BLOCK, "ब्लॉक", Color("2f6fd0")], [e + Vector2(-208, -186) * s, r, I.JUMP, "जंप", UI.TEAL],
		[e + Vector2(-86, -248) * s, r * .98, I.P1, "P1", Color("8a3ad0")], [e + Vector2(-200, -306) * s, r * .98, I.P2, "P2", Color("8a3ad0")], [e + Vector2(-322, -172) * s, r * .74, I.DODGE, "डॉज", Color("4a5568")], [e + Vector2(-60, -14) * s, r * .66, I.THROW, "पटक", Color("4a5568")], [e + Vector2(-426, -40) * s, r * .74, I.CROUCH, "झुक", Color("4a5568")]]
	btn[7][0] = e + Vector2(-60, -18) * s; origin = Vector2(pad[0] + R * 1.25, size.y - pad[2] - R * 1.2); queue_redraw()
func _input(ev: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if ev is InputEventScreenTouch:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * ev.position
		if ev.pressed: 
			if p.x < size.x * .42 and p.y > size.y * .3 and stick < 0: stick = ev.index; _move(p)
			else: _hit(ev.index, p)
		else:
			held.erase(ev.index)
			if ev.index == stick: stick = -1; knob = Vector2.ZERO
		_calc()
	elif ev is InputEventScreenDrag:
		var p2: Vector2 = get_global_transform_with_canvas().affine_inverse() * ev.position
		if ev.index == stick: _move(p2)
		else: _hit(ev.index, p2)
		_calc()
func _move(p: Vector2) -> void: knob = (p - origin).limit_length(R)
func _hit(i: int, p: Vector2) -> void:
	held.erase(i); var best := 1e9
	for k in btn.size():
		var d: float = p.distance_to(btn[k][0]) / btn[k][1]
		if d < 1.25 and d < best: best = d; held[i] = k
func _calc() -> void:
	bits = 0; var v := knob / R
	if v.length() > .28:
		var a := v.angle(); if absf(cos(a)) > .38: bits |= FightSim.In.RIGHT if v.x > 0 else FightSim.In.LEFT
		if absf(sin(a)) > .5: bits |= FightSim.In.DOWN if v.y > 0 else FightSim.In.UP
	for i in held: bits |= btn[held[i]][2]
	queue_redraw()
func _process(_d: float) -> void: queue_redraw()
func release() -> void: held.clear(); stick = -1; knob = Vector2.ZERO; bits = 0
func _draw() -> void:
	var al: float = Cfg.d.touch_alpha; draw_circle(origin, R * 1.1, Color(0, 0, 0, .28 * al)); draw_arc(origin, R * 1.1, 0, TAU, 48, Color(1, 1, 1, .5 * al), 3, true); draw_circle(origin + knob, R * .45, Color(UI.GOLD, .85 * al))
	var f := UI.body(800)
	for k in btn.size():
		var b: Array = btn[k]; var on := k in held.values(); var c: Color = b[4]; var ready_ := 1.0
		if fighter and (k == 4 or k == 5):
			var q: Dictionary = GameData.powers[fighter.id][k - 4]; ready_ = minf(clampf(fighter.meter / q.cost, 0, 1), 1.0 - float(fighter.cd[k - 4]) / q.cooldown); c = c if ready_ >= 1 else Color("4a4060")
		draw_circle(b[0], b[1] * (.92 if on else 1.0), Color(c.lightened(.35) if on else c, al)); draw_arc(b[0], b[1], 0, TAU, 40, Color(1, 1, 1, al * .9), 3, true)
		if ready_ < 1: draw_arc(b[0], b[1] - 5, -PI / 2, -PI / 2 + TAU * ready_, 32, Color(UI.GOLD, al), 6, true)
		var fs := int(b[1] * .52); var w := f.get_string_size(b[3], HORIZONTAL_ALIGNMENT_LEFT, -1, fs); draw_string(f, b[0] + Vector2(-w.x / 2, fs * .34), b[3], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, minf(1, al + .2)))
