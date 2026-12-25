class_name MatchView
extends Node3D
## Runs or mirrors a match, drives fighters, camera, effects, audio and the victory cinematic.
signal finished(action: String)
var sim := FightSim.new(); var views: Array[FighterView] = []; var arena: Arena; var fx: Fx; var hud: Hud; var cam: Camera3D; var cfg := {}
var ais := {}; var humans: Array = []; var online := false; var shake := 0.0; var hitstop := 0; var zoom_t := 0.0; var zoom_i := -1; var shots := {}; var cam_p := Vector3(0, 1.7, 7); var cam_l := Vector3(0, 1.1, 0); var vic := -1.0; var seat := Vector3.ZERO; var win_i := -1; var steps := {}; var over: Control; var paused := false; var last_sent := -1; var got := 0; var demo := false; var fast := 1; var rings := []; var orbit := 0.0; var punch := 0.0

## cfg: teams, arena, humans: {fighter index: {player, dev}}, level, online, you, names
func setup(c: Dictionary) -> String:
	cfg = c; online = c.get("online", false); var err := sim.setup(c.teams)
	if err != "": return err
	if online: humans = [c.you]
	else: humans = c.get("humans", {}).keys()
	for i in sim.fs.size(): if not online and not i in humans: ais[i] = FightAI.new(c.get("level", Cfg.d.difficulty))
	arena = Arena.new().setup(c.arena); add_child(arena); add_child(Ragdoll.floor_body()); fx = Fx.new(); add_child(fx)
	cam = Camera3D.new(); cam.fov = 34; cam.near = .1; cam.far = 90; add_child(cam); cam.current = true; arena.fill(cam)
	for i in sim.fs.size():
		var v := FighterView.new().setup(sim.fs[i].id).stage(); add_child(v); views.append(v); v.glow_col = Color(GameData.powers[sim.fs[i].id][0].color); v.position = Vector3(sim.fs[i].p.x, 0, sim.fs[i].p.y); v.yaw = atan2(sim.fs[i].face.x, sim.fs[i].face.y)
		var r := MeshInstance3D.new(); r.mesh = PlaneMesh.new(); r.mesh.size = Vector2(1.15, 1.15); r.material_override = Fx.bmat(Color(UI.TEAM[sim.fs[i].team], .85), "ring", false); r.cast_shadow = 0; add_child(r); rings.append(r)
		var tag := ""
		if online: tag = c.get("names", {}).get(i, "")
		elif i in humans: tag = "P%d" % (c.humans[i].player + 1)
		if tag != "": var l := Mk.label(v, tag, 48, UI.TEAM[sim.fs[i].team].lightened(.35), Vector3(0, 2.16, 0), true, false); l.no_depth_test = true; l.name = "tag"
	hud = Hud.new(); add_child(hud); hud.setup(sim, humans, online); hud.pause_pressed.connect(toggle_pause)
	if online: Net.snap.connect(_on_snap); Net.evs.connect(_events); Net.state.connect(_net_state)
	Snd.play_music("fight1" if c.arena in ["sansad", "rally", "akhara"] else "fight2"); Snd.ambience(true); _camera(1.0); return ""

func _exit_tree() -> void: Snd.ambience(false); Snd.hush(); Engine.time_scale = 1.0
func _on_snap(s: Dictionary) -> void: sim.apply_snapshot(s); got = 0
func _net_state(s: String) -> void:
	if s == "reconnecting": hud.shout("कनेक्शन टूटा...\nफिर जोड़ रहे हैं", UI.PAPER, 60, 2.0)
	elif s == "off": finished.emit("menu")

func _bits(i: int) -> int:
	if ais.has(i): return ais[i].decide(sim, i)
	var h: Dictionary = cfg.humans[i]; return Cfg.read(h.player, h.dev, hud.touch.bits if hud.touch and h.player == 0 else 0, humans.size() == 1)

func _physics_process(_dt: float) -> void:
	if paused and not online: return
	if online:
		var b := Cfg.read(0, 0 if Input.get_connected_joypads().size() else -1, hud.touch.bits if hud.touch else 0, true) if not paused else 0
		if b != last_sent: Net.send_input(b); last_sent = b
		got += 1
		if got > 2 and got < 20: for x in sim.fs: x.f += 1
		return
	if vic >= 0: return
	for k in fast:
		if hitstop > 0: hitstop -= 1; continue
		var inp := []
		for i in sim.fs.size(): inp.append(_bits(i))
		sim.step(inp); _events(sim.take_events())

func _process(dt: float) -> void:
	if paused and not online: return
	if vic >= 0: _victory(dt); return
	var vdt := dt if hitstop <= 0 else dt * .15
	for i in views.size(): views[i].sync(sim.fs[i], sim, vdt); rings[i].position = Vector3(views[i].position.x, .02, views[i].position.z); rings[i].visible = sim.fs[i].hp > 0 and sim.fs.size() > 2; if_tag(i)
	_draw_shots(dt); _camera(dt)
	if online: hud.net.text = "पिंग %d ms" % Net.ping
func if_tag(i: int) -> void:
	var t := views[i].get_node_or_null("tag")
	if t: t.position.y = 2.16 if sim.fs[i].hp > 0 and sim.fs[i].st != FightSim.St.DOWN else 1.0

func _draw_shots(dt: float) -> void:
	var live := {}
	for s in sim.shots:
		live[s.id] = true
		if not shots.has(s.id): var q: Dictionary = GameData.powers[sim.fs[s.o].id][s.k]; var n := Props.shot(q.fx, s.n, Color(q.color)); add_child(n); n.position = Vector3(s.p.x, s.y, s.p.y); shots[s.id] = n; if q.fx == "words": n.get_child(0).position.y = [0.0, .34, -.30][int(s.n) % 3]
		var m: Node3D = shots[s.id]; m.position = m.position.lerp(Vector3(s.p.x, s.y, s.p.y), 1 - exp(-dt * 40)); m.rotation.y = atan2(s.v.x, s.v.y)
		if GameData.powers[sim.fs[s.o].id][s.k].fx in ["kulhad", "coin", "grape"]: m.rotation.x += dt * 9
	for k in shots.keys(): if not live.has(k): shots[k].queue_free(); shots.erase(k)

func _camera(dt: float) -> void:
	var lo := Vector2(99, 99); var hi := -lo; var n := 0
	for x in sim.fs:
		if x.hp <= 0 and sim.phase == FightSim.Ph.FIGHT: continue
		lo = lo.min(x.p); hi = hi.max(x.p); n += 1
	if n == 0: return
	var c := (lo + hi) / 2; var spread := maxf(hi.x - lo.x, 1.6); var asp := get_viewport().get_visible_rect().size.aspect(); var dist := clampf((spread + 1.75) / (2 * tan(deg_to_rad(cam.fov / 2)) * asp), 4.35, 11.5) + (hi.y - lo.y) * .2
	var turn := 0.0; var up := 0.0 # one on one: swing round so the pair stays side-on; follow launches upward
	for x in sim.fs: up = maxf(up, x.y if x.y < 1.0 else 1.0 + (x.y - 1.0) * .45)
	if n == 2 and sim.fs.size() == 2: var d := sim.fs[1].p - sim.fs[0].p; d *= signf(d.x) if d.x != 0 else 1.0; turn = clampf(atan2(d.y, maxf(d.x, .01)), -.42, .42) * smoothstep(.3, 1.0, d.length())
	dist += minf(up, 1.6) * 1.9; orbit = lerpf(orbit, turn, 1 - exp(-dt * 3.0))
	var tp := Vector3(c.x - sin(orbit) * dist, (.92 if sim.fs.size() == 2 else 2.0) + dist * .055 + up * .50, c.y + cos(orbit) * dist); var tl := Vector3(c.x, 1.04 + up * .66, c.y)
	if sim.phase == FightSim.Ph.INTRO and sim.round_no == 1:
		var k := clampf(sim.pf / float(sim.B.intro_frames), 0, 1); var t := 0 if k < .5 else 1; var who := _first(t); var kk := fposmod(k * 2, 1.0) if k < 1 else 1.0; var f := views[who].position; var sd := 1 if t == 0 else -1; tp = f + Vector3(sd * (2.1 - kk * .5), 1.5, 2.5 - kk * .3); tl = f + Vector3(sd * .15, 1.28, 0)
		if sim.pf < 3 or absi(sim.pf - int(sim.B.intro_frames) / 2) < 2: cam_p = tp; cam_l = tl
	elif sim.phase == FightSim.Ph.INTRO and sim.pf < 3: orbit = turn; cam_p = tp; cam_l = tl # a new round cuts straight back to the side view
	elif zoom_t > 0:
		zoom_t -= dt; var z := views[zoom_i].position; tp = tp.lerp(z + Vector3(signf(sim.fs[zoom_i].face.x) * .9, 1.5, 3.3), .55); tl = tl.lerp(z + Vector3(0, 1.2, 0), .55)
	elif sim.phase != FightSim.Ph.FIGHT or sim.fs.size() == 2: # knock-out: keep the falling body and the winner in frame, from low down
		for i in views.size():
			if views[i].rag == null or not views[i].rag.on or sim.fs[i].hp > 0: continue
			var h: Vector3 = views[i].rag.bodies.hips.global_position; var o := Vector3(c.x, 0, c.y)
			if sim.fs.size() == 2: var q := views[1 - i].position; o = Vector3(q.x, 0, q.z)
			var flat := h * Vector3(1, 0, 1); var mid := flat.lerp(o, .42); var ln := flat - o; var side := Vector3(-ln.z, 0, ln.x) if ln.length() > .3 else Vector3(0, 0, 1); side *= -1.0 if side.z < 0 else 1.0; side = side.normalized(); if side.z < .4: side = Vector3(signf(side.x) * .917, 0, .4)
			var far := clampf((ln.length() + 2.6) / (2 * tan(deg_to_rad(cam.fov / 2)) * asp), 4.4, 9.0)
			tp = mid + side * far + Vector3(0, .75 + far * .06, 0); tl = Vector3(mid.x, .78 + h.y * .25, mid.z); break
	var w := 1 - exp(-dt * (11.0 if up > .4 else 7.0)); cam_p = cam_p.lerp(tp, w); cam_l = cam_l.lerp(tl, w); shake = maxf(0, shake - dt * 1.6); var s := shake * shake * (.22 if Cfg.d.shake else 0.0); cam.position = cam_p + Vector3(randf_range(-s, s), randf_range(-s, s), 0); cam.look_at(cam_l); punch = maxf(0, punch - dt * 5.0); cam.fov = 34.0 - punch * 1.6
func _first(t: int) -> int:
	for i in sim.fs.size(): if sim.fs[i].team == t: return i
	return 0

func _events(ev: Array) -> void:
	for e in ev:
		match e.t:
			"intro": _intro()
			"round": Snd.hush(); hud.shout("राउंड %d" % e.n, UI.GOLD, 130, .7); Snd.say("sys_round%d" % clampi(e.n, 1, 5), true); arena.set_energy(.35)
			"fight": hud.shout("शुरू हो जा!", UI.SAFF, 130, .4); Snd.say("sys_fight", true)
			"swing": Snd.sfx("whoosh", 1.2 if e.m.begins_with("light") else .85, -8)
			"jump": Snd.sfx("jump", 1, -8)
			"dodge": Snd.sfx("dodge", 1, -4); fx.burst(views[e.i].position + Vector3(0, .1, 0), Color(.8, .7, .5, .5), 6, 1.6, .3, .35, 0, "soft", false)
			"land":
				Snd.sfx("fall" if e.hard else "land", 1, 0 if e.hard else -6); fx.burst(views[e.i].position + Vector3(0, .08, 0), Color(.8, .7, .55, .5), 12 if e.hard else 5, 2.2, .3, .45, -1, "soft", false); shake = maxf(shake, .6 if e.hard else 0.0)
				if e.hard: fx.crack(views[e.i].position)
			"deny": if e.i in humans: Snd.sfx("deny", 1, -8)
			"power": _power_start(e)
			"active": _power_active(e)
			"burst": var q0: Dictionary = GameData.powers[sim.fs[e.i].id][e.k]; fx.ring(views[e.i].position, Color(q0.color), q0.radius); fx.burst(views[e.i].position + Vector3(0, 1.2, 0), Color(q0.color), 26, 5, .2, .5, 0); Snd.sfx("p_quake", 1.4); shake = .7
			"shot": Snd.sfx("pop", 1.0 + e.n * .06)
			"pop": var q1: Dictionary = GameData.powers[sim.fs[e.o].id][e.k]; var p1 := Vector3(e.x, e.y, e.z); fx.burst(p1, Color(q1.color), 12 if q1.has("splash") else 6, 3, .15, .35); if_splash(q1, p1)
			"hit": _hit(e)
			"throw": Snd.sfx("throw"); shake = .8; hud.move_name(sim.fs[e.i].team, "पटकनी")
			"tech": Snd.sfx("block"); hud.move_name(sim.fs[e.j].team, "छुड़ा लिया")
			"block": Snd.sfx("block"); var bp := _contact(e.i, e.j); fx.spark(bp, (views[e.i].position - views[e.j].position).normalized(), .12, Color("5aa0ff")); hitstop = 4; shake = maxf(shake, .22)
			"armor": Snd.sfx("block", .7); fx.flash(_contact(e.i, e.j), Color("ffd060"), 1.2, .2)
			"dizzy": Snd.sfx("dizzy"); Snd.cheer("crowd_ooh", -5)
			"ko": Snd.sfx("ko"); shake = 1.0; hitstop = 9; Snd.cheer("crowd_cheer", -4); arena.set_energy(.8); fx.flash(views[e.i].position + Vector3(0, 1.2, .2), Color("fff0c0"), 2.2, .25, "soft"); punch = 1.6
			"round_end": _round_end(e)
			"match_end": _begin_victory(e.f)
func if_splash(q: Dictionary, p: Vector3) -> void:
	if q.has("splash"): fx.ring(p * Vector3(1, 0, 1), Color(q.color), q.splash); Snd.sfx("p_slam", 1.2); fx.burst(p, Color(1, 1, 1, .4), 10, 1.5, .5, .8, 1.5, "soft", false)

func _intro() -> void:
	var a := sim.fs[_first(0)].id; var b := sim.fs[_first(1)].id; Snd.say("intro_" + a, true); var k := 0
	for v in views: v.set_face("happy")
	get_tree().create_timer(sim.B.intro_frames / 120.0).timeout.connect(func(): if is_inside_tree() and sim.phase == FightSim.Ph.INTRO: Snd.say("intro_" + b, true))

func _contact(i: int, j: int) -> Vector3:
	var a := views[i].position; var b := views[j].position; return a.lerp(b, .72) + Vector3(0, 1.15, .25)
func _hit(e: Dictionary) -> void:
	var p := _contact(e.i, e.j); p.y = views[e.j].position.y + {"high": 1.48, "mid": 1.14, "low": .32}.get(e.get("h", "mid"), 1.14); var big: bool = e.big; var to := (views[e.j].position - views[e.i].position).normalized(); views[e.j].hit(views[e.i].position, 1.35 if big else .8, e.get("h", "mid")); Snd.sfx("hit_heavy" if big else "hit_light")
	fx.spark(p, to, 1.0 if big else (.6 if e.ctr else .3), Color("ff8a2a") if big else Color("ffb45a")); fx.burst(p, Color(.75, .7, .62, .28), 6 if big else 3, 1.4, .34, .4, .4, "soft", false); fx.fire(p + Vector3(0, .05, 0), 1.0 if big else .35, Color("ff4a14") if big else Color("ff7a2a")); hitstop = 11 if big else (8 if e.ctr else 5); shake = maxf(shake, .75 if big else .32); punch = maxf(punch, 1.0 if big else .35)
	if e.c == 4: Snd.say("sys_combo")
	if big: Snd.cheer("crowd_ooh", -10)

func _power_start(e: Dictionary) -> void:
	var q: Dictionary = GameData.powers[sim.fs[e.i].id][e.k]; zoom_t = .55; zoom_i = e.i; Snd.sfx("p_charge", 1, -3); Snd.say("power_%s_%d" % [sim.fs[e.i].id, e.k + 1], true); fx.ring(views[e.i].position, Color(q.color), 1.3, .35); hud.move_name(sim.fs[e.i].team, q.name)
	fx.burst(views[e.i].position + Vector3(0, 1, 0), Color(q.color), 14, 2.4, .16, .5, 2.0); views[e.i].glow_col = Color(q.color)
func _power_active(e: Dictionary) -> void:
	var x := sim.fs[e.i]; var q: Dictionary = GameData.powers[x.id][e.k]; var c := Color(q.color); var p := views[e.i].position; var f := Vector3(x.face.x, 0, x.face.y); Snd.sfx(q.sfx)
	match q.fx:
		"shockwave": fx.ring(p, c, q.radius, .5); fx.ring(p, Color("fff0d0"), q.radius * .6, .35); fx.burst(p + Vector3(0, .1, 0), Color(.6, .45, .3, .8), 26, 6, .3, .6, -8, "soft", false); shake = 1.1
		"stars": fx.flash(p + Vector3(0, 2.0, .2), c, 2.4, .35); fx.ring(p, c, q.radius); fx.burst(p + Vector3(0, 1.7, 0), c, 18, 5, .28, .6, -3, "star")
		"dust_ring": fx.ring(p, c, q.radius, .6); fx.burst(p + Vector3(0, .3, 0), Color(.85, .7, .45, .6), 24, 4, .4, .7, 0, "soft", false)
		"water": fx.ring(p, c, q.radius, .6); fx.burst(p + Vector3(0, .6, 0), Color(.6, .85, 1, .8), 30, 5, .14, .7, -8)
		"beam":
			var b := MeshInstance3D.new(); b.mesh = CylinderMesh.new(); b.mesh.top_radius = .20; b.mesh.bottom_radius = .13; b.mesh.height = q.reach; var bm := ShaderMaterial.new(); bm.shader = load("res://assets/shaders/beam.gdshader"); b.material_override = bm;
			for pg in 3: fx.burst(p + Vector3(0, 1.25, 0) + f * (.8 + pg * .9), Color(1, .9, .55), 7, 2.6, .12, .5, -1)
			b.cast_shadow = 0; add_child(b); b.position = p + Vector3(0, 1.25, 0) + f * (q.reach / 2 + .4); b.look_at(b.position + f, Vector3.UP); b.rotate_object_local(Vector3.RIGHT, -PI / 2); var t := create_tween(); t.tween_property(b, "scale", Vector3(1.5, 1, 1.5), .08); t.tween_property(b, "scale", Vector3(.01, 1, .01), .22); t.tween_callback(b.queue_free); shake = .6
		"scarf", "energy", "glow", "pages", "spark": fx.flash(p + f * .8 + Vector3(0, 1.2, .1), c, 1.1, .2); fx.burst(p + f * .9 + Vector3(0, 1.2, 0), c, 18, 4, .18, .45, -2)
		"electric", "speed", "chess": fx.burst(p + Vector3(0, .7, 0), c, 22, 4, .16, .5, 0)
		_: fx.flash(p + f * .6 + Vector3(0, 1.2, .1), c, 1.2, .2)

func _round_end(e: Dictionary) -> void:
	var t: int = e.team; var s := "K.O.\nचित!" if e.why == "ko" else "समय समाप्त!"
	if t < 0: s = "बराबरी!"; Snd.say("sys_draw", true)
	else: Snd.say("sys_ko" if e.why == "ko" else "sys_timeup", true)
	hud.shout(s, UI.RED if t >= 0 else UI.PAPER, 130, 1.4); Engine.time_scale = .35 if e.why == "ko" and not demo else 1.0; get_tree().create_timer(.7, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)

func toggle_pause() -> void:
	if vic >= 0: return
	paused = not paused; if_touch_release(); finished.emit("pause" if paused else "resume")
func if_touch_release() -> void: if hud.touch: hud.touch.release()
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT and hud and OS.has_feature("mobile") and not paused and vic < 0: toggle_pause()

# ---------------------------------------------------------------- victory cinematic
func _begin_victory(f: int) -> void:
	if vic >= 0: return
	win_i = f; vic = 0.0; Engine.time_scale = 1.0; seat = Vector3(0, 0, -.7); if hud.touch: hud.touch.visible = false
	arena.dais(seat); hud.root.visible = false
	for k in shots: shots[k].queue_free()
	shots.clear(); var mate := 0
	for i in views.size():
		rings[i].visible = false; var tg := views[i].get_node_or_null("tag"); if tg: tg.visible = false
		views[i].mir = false; views[i].show_prop(""); views[i].spin = 0; views[i].model.position = Vector3.ZERO; views[i].flash = 0
		for m in views[i].mats: m.set_shader_parameter("flash", 0.0); m.set_shader_parameter("glow", 0.0)
		for sp in [views[i].stars, views[i].vortex, views[i].scooter]: if sp: sp.visible = false
		if i == win_i: views[i].position = Vector3(-3.6, 0, 1.1)
		elif sim.fs[i].team == sim.winner: views[i].position = Vector3(2.35, 0, -.2); views[i].model.rotation.y = -.35; views[i].set_face("happy"); mate = i
		else: views[i].visible = false
	Snd.play_music("victory"); Snd.cheer("crowd_cheer", 0); arena.set_energy(1.0); var ov := ColorRect.new(); ov.color = Color(1, .95, .8, 1); UI.full(ov); var cl := CanvasLayer.new(); cl.layer = 5; add_child(cl); cl.add_child(ov); ov.mouse_filter = Control.MOUSE_FILTER_IGNORE; create_tween().tween_property(ov, "color:a", 0.0, .6)

func _victory(dt: float) -> void:
	vic += dt; var v := views[win_i]; var front := seat + Vector3(0, 0, 1.55); var sit := seat + Vector3(0, .50, -.10); var id := sim.fs[win_i].id
	for i in views.size():
		if i != win_i and views[i].visible: views[i].play("win"); views[i].ap.advance(dt)
	v.set_face("happy")
	if vic < 2.1: # walk to the chair
		var t := vic / 2.1; v.position = Vector3(-3.6, 0, 1.1).lerp(front, t); var d := front - Vector3(-3.6, 0, 1.1); v.model.rotation.y = atan2(d.x, d.z); v.play("stroll", .1, 1.0)
	elif vic < 3.0: # climb and turn to the crowd
		var t2 := (vic - 2.1) / .9; var top := seat + Vector3(0, .50, .42); v.position = front.lerp(top, t2); v.position.y = lerpf(0, .50, smoothstep(.1, .8, t2)); v.model.rotation.y = lerp_angle(PI if t2 < .55 else PI, 0.0, smoothstep(.55, 1.0, t2)); v.play("stroll", .1, 1.0)
	else:
		var t3 := clampf((vic - 3.0) / .7, 0, 1); v.position = (seat + Vector3(0, .50, .42)).lerp(sit, t3); v.model.rotation.y = 0
		if vic < 3.7: v.play("sit_down", .12)
		else: v.play("sit", .3)
	v.ap.advance(dt)
	_once("walk", 0.0, func(): Snd.say("sys_teamwin" if sim.team_size(sim.winner) > 1 else "sys_chair", true))
	_once("sit", 3.65, func(): Snd.sfx("land"); fx.petals(seat); Snd.sfx("petals"); Snd.cheer("crowd_cheer", 1); Snd.say("win_" + id, true); shake = .4)
	_once("card", 4.3, _victory_card)
	_once("chant", 6.0, func(): Snd.chant(id); _chant_signs(id))
	_once("btn", 6.6, _victory_buttons)
	var tp: Vector3; var tl: Vector3
	if vic < 2.4: tp = v.position + Vector3(1.4, 1.5, 3.6); tl = v.position + Vector3(.25, 1.1, 0)
	elif vic < 5.2: var k := smoothstep(2.4, 5.0, vic); tp = seat + Vector3(lerpf(1.6, .5, k), lerpf(1.7, 1.55, k), lerpf(4.6, 4.3, k)); tl = seat + Vector3(0, lerpf(1.25, 1.75, k), 0)
	else: var a := sin((vic - 5.2) * .22) * .24; tp = seat + Vector3(sin(a) * 6.6, 2.0, cos(a) * 6.6); tl = seat + Vector3(0, 1.95, 0)
	if vic < .05: cam_p = tp; cam_l = tl
	var w := 1 - exp(-dt * 3.2); cam_p = cam_p.lerp(tp, w); cam_l = cam_l.lerp(tl, w); cam.position = cam_p; cam.look_at(cam_l); punch = maxf(0, punch - dt * 5.0); cam.fov = 34.0 - punch * 1.6
func _once(k: String, t: float, f: Callable) -> void:
	if vic >= t and not steps.has(k): steps[k] = true; f.call()
func _chant_signs(id: String) -> void: ## the crowd shows what it is chanting
	var s: String = GameData.dialogue.chant[id]
	for i in 6: var l := Mk.label(self, s, 76, [UI.GOLD, UI.PAPER, UI.SAFF][i % 3], Vector3(-6.5 + i * 2.6, 2.6 + (i % 2) * .5, -5.2)); l.cast_shadow = 0; var t := create_tween().set_loops(); t.tween_property(l, "position:y", l.position.y + .35, .24 + i * .012).set_trans(Tween.TRANS_SINE); t.tween_property(l, "position:y", l.position.y, .24 + i * .012).set_trans(Tween.TRANS_SINE)
func _victory_card() -> void:
	var cl := CanvasLayer.new(); cl.layer = 4; add_child(cl); over = Control.new(); over.theme = UI.theme(); cl.add_child(over); UI.full(over); over.mouse_filter = Control.MOUSE_FILTER_IGNORE; var r := GameData.fighter(sim.fs[win_i].id); var two := sim.team_size(sim.winner) > 1
	var m := UI.safe(over, 22); m.mouse_filter = Control.MOUSE_FILTER_IGNORE; var b := UI.vb(-6); b.mouse_filter = Control.MOUSE_FILTER_IGNORE; m.add_child(b); var n := UI.label(r.hindi, 84, UI.GOLD, true); n.horizontal_alignment = 1; b.add_child(n); var w := UI.label(GameData.dialogue.win[r.id], 32, UI.PAPER, false, 800); w.horizontal_alignment = 1; w.add_theme_constant_override("outline_size", 10); w.add_theme_color_override("font_outline_color", UI.INK); b.add_child(w)
	var names := []
	for x in sim.fs: if x.team == sim.winner: names.append(GameData.fighter(x.id).hindi)
	var s := "%d - %d से मुकाबला जीता" % [sim.score[sim.winner], sim.score[1 - sim.winner]]
	if two: s = "विजेता टीम: " + " + ".join(names) + "   |   " + s + "   |   सबसे ज़्यादा डैमेज: " + r.hindi
	var res := UI.label(s, 24, UI.PAPER, false, 700); res.name = "result"; res.horizontal_alignment = 1; res.add_theme_constant_override("outline_size", 8); res.add_theme_color_override("font_outline_color", UI.INK); b.add_child(res); over.modulate.a = 0; create_tween().tween_property(over, "modulate:a", 1.0, .3)
func _victory_buttons() -> void:
	var h := UI.hb(18); h.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); h.grow_horizontal = 2; h.grow_vertical = 0; h.offset_bottom = -30; over.add_child(h); var first := UI.button("फिर से दंगल" if not online else "लॉबी में वापस", func(): finished.emit("rematch"), 26); h.add_child(first)
	if not online: h.add_child(UI.button("पहलवान बदलें", func(): finished.emit("select"), 26))
	h.add_child(UI.button("मेन मेन्यू", func(): finished.emit("menu"), 26)); first.grab_focus()
