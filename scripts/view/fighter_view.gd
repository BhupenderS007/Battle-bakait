class_name FighterView
extends Node3D
## Draws one fighter from sim state. Owns no game rules.
const DIR := "res://assets/characters/%s/"
var id := ""; var model: Node3D; var sk: Skeleton3D; var ap: AnimationPlayer
var mats := []; var faces := {}; var face_now := ""; var cur := ""; var flash := 0.0; var glow := 0.0; var glow_col := Color("ffd9a0")
var props := {}; var sockets := {}; var yaw := 0.0; var spin := 0.0; var hit_alt := false; var mir := false; var shadow: MeshInstance3D; var scooter: Node3D; var stars: Node3D; var vortex: Node3D
var head_mat: ShaderMaterial

func setup(id_: String) -> FighterView:
	id = id_; var d := DIR % id; model = load(d + id + ".glb").instantiate(); add_child(model); sk = model.find_children("*", "Skeleton3D", true, false)[0]
	var ol := ShaderMaterial.new(); ol.shader = load("res://assets/shaders/outline.gdshader")
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var mt := ShaderMaterial.new(); mt.shader = load("res://assets/shaders/fighter.gdshader"); mt.set_shader_parameter("tex", load(d + ("body.webp" if m.name.begins_with("Body") else "face_neutral.webp")))
		if Fx.quality > 0: mt.next_pass = ol
		m.material_override = mt; mats.append(mt); m.extra_cull_margin = 2.0
		if not m.name.begins_with("Body"): head_mat = mt
	for f in ["neutral", "angry", "happy", "hurt"]: faces[f] = load(d + "face_%s.webp" % f)
	ap = AnimationPlayer.new(); sk.get_parent().add_child(ap); ap.root_node = ap.get_path_to(sk.get_parent()); ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	ap.add_animation_library("", AnimLib.library(id, sk, GameData.fighter(id).stance))
	for h in ["hand_r", "hand_l"]:
		var b := BoneAttachment3D.new(); b.bone_name = h; sk.add_child(b); sockets[h] = b
	shadow = MeshInstance3D.new(); shadow.mesh = PlaneMesh.new(); shadow.mesh.size = Vector2(1.3, 1.0); var sm := Fx.bmat(Color(0, 0, 0, .55), "soft", false); sm.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED; shadow.material_override = sm; shadow.cast_shadow = 0; add_child(shadow); shadow.position.y = .015
	return self

func set_face(f: String) -> void:
	if f == face_now: return
	face_now = f
	head_mat.set_shader_parameter("tex", faces[f])

func play(a: String, blend := .1, speed := 1.0) -> void:
	var full := a + ("_m" if mir else "")
	if cur == full: return
	cur = full; ap.play(full, blend, speed)

func show_prop(p: String) -> void:
	for k in props: props[k].visible = k == p
	if p == "" or p == "scooter": return
	if not props.has(p):
		var n := Props.make(p); props[p] = n; sockets.hand_r.add_child(n); n.position = Vector3(-.01, -.09, .02)
	var hand: Node3D = sockets.hand_l if mir else sockets.hand_r
	if props[p].get_parent() != hand: props[p].reparent(hand, false)
	props[p].visible = true

## phase time for an attack: 0..1 startup, 1..2 active, 2..3 recovery
static func phase(f: float, s: float, a: float, r: float) -> float:
	if f < s: return f / s
	if f < s + a: return 1 + (f - s) / a
	return minf(3, 2 + (f - s - a) / r)

func sync(x: FightSim.Fighter, sim: FightSim, dt: float) -> void:
	var S := FightSim.St; var tgt := Vector3(x.p.x, x.y, x.p.y)
	position = position.lerp(tgt, 1.0 - exp(-dt * 38.0)) if position.distance_to(tgt) < 1.5 else tgt
	var want := atan2(x.face.x, x.face.y); var cheat := .30 if x.st in FightSim.FREE else (.12 if x.st == S.ATTACK or x.st == S.POWER else .2)
	want -= signf(x.face.x) * cheat; yaw = lerp_angle(yaw, want, 1.0 - exp(-dt * 16.0)); spin = 0.0; glow = lerpf(glow, 0, dt * 5)
	var prop := ""; var fc := "neutral"; var manual := -1.0; var a := "idle"; var bl := .10; var sp := 1.0; var extra := Vector3.ZERO
	match x.st:
		S.IDLE: a = "idle"; bl = .14
		S.WALK:
			var f := Vector2(x.v.x, x.v.y).dot(x.face); a = "side" if absf(x.v.y) > absf(x.v.x) else ("walk_f" if f > 0 else "walk_b"); sp = 1.35; bl = .12
		S.CROUCH: a = "crouch"
		S.BLOCK: a = "block_low" if x.guard_low else "block"; bl = .05; fc = "angry"
		S.BLOCKSTUN: a = "blockstun"; bl = .03; fc = "angry"
		S.JUMP: a = "airkick" if x.move == "air" else "jump"
		S.ATTACK: a = sim.moves[x.move].anim; fc = "angry"
		S.POWER: a = sim.powers[x.id][x.pw].anim; fc = "angry"; prop = sim.powers[x.id][x.pw].prop
		S.HITSTUN: a = "hit_b" if hit_alt else "hit"; bl = .03; fc = "hurt"
		S.AIRHIT: a = "airhit"; bl = .06; fc = "hurt"
		S.THROWN: a = "thrown"; bl = .05; fc = "hurt"
		S.DOWN, S.KO: a = "down"; bl = .08; fc = "hurt"
		S.GETUP: a = "getup"
		S.DODGE: a = "dodge"; bl = .04; sp = 1.1
		S.DIZZY: a = "dizzy"; fc = "hurt"
		S.WIN: a = "win"; fc = "happy"
	if sim.phase == FightSim.Ph.INTRO and sim.round_no == 1: a = "intro"; fc = "happy"
	if x.st == S.ATTACK or (x.st == S.JUMP and x.move == "air"):
		var m: Dictionary = sim.moves[x.move]; manual = phase(x.f - (x.dur if x.move == "air" else 0), m.startup, m.active, m.recovery); bl = .04
	elif x.st == S.POWER:
		var q: Dictionary = sim.powers[x.id][x.pw]; manual = phase(x.f, q.startup, q.active, q.recovery); bl = .05; glow = 1.0 if manual < 2 else .3
		if a == "spin" and manual > .9 and manual < 2.2: spin = (x.f - q.startup) * .42
		if a == "meditate": extra.y = .45 * smoothstep(.3, 1.0, manual) * (1 - smoothstep(1.9, 2.4, manual))
	var base := cur.trim_suffix("_m"); if x.st in FightSim.FREE or base != a: mir = x.face.x < 0
	if a != base or mir != cur.ends_with("_m") or (x.f <= 1 and x.st in [S.HITSTUN, S.ATTACK]): cur = ""; play(a, bl, sp)
	if manual >= 0:
		ap.advance(0); ap.seek(minf(manual, ap.current_animation_length), true) if ap.current_animation != "" else null
	else: ap.advance(dt)
	model.rotation.y = yaw + spin; model.position = extra
	if x.st == S.KO or x.st == S.DOWN: model.position.y = .02
	_special(x, sim, prop, manual)
	set_face(fc); shadow.position.y = .015 - x.y; shadow.scale = Vector3.ONE * clampf(1.0 - x.y * .3, .4, 1)
	flash = maxf(0, flash - dt * 6)
	for m in mats: m.set_shader_parameter("flash", flash * .32); m.set_shader_parameter("glow", glow); m.set_shader_parameter("rim_color", glow_col)

func _special(x: FightSim.Fighter, sim: FightSim, prop: String, ph: float) -> void:
	if prop == "scarf" and (ph < .85 or ph > 2.35): prop = ""
	show_prop(prop)
	if prop == "scarf": 
		var s: Node3D = props.scarf; var r := clampf((ph - .85) / .15, 0, 1) if ph < 2 else 1 - clampf((ph - 2) / .35, 0, 1); s.global_basis = Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(1, 1, maxf(.05, r)))
	if prop == "broom" and cur.begins_with("spin") and props.has("broom"): props.broom.global_basis = Basis(Vector3.UP, model.rotation.y - PI / 2)
	if prop in ["ledger", "dictionary"] and cur.trim_suffix("_m") in ["book", "slam"]: props[prop].global_position = (sockets.hand_r.global_position + sockets.hand_l.global_position) * .5 + Vector3(0, .05, 0); props[prop].global_basis = Basis(Vector3.UP, yaw)
	var ride := prop == "scooter" and ph > .5 and ph < 2.5
	if ride and scooter == null: scooter = Props.make("scooter"); model.add_child(scooter)
	if scooter: scooter.visible = ride
	if ride: model.position.y += .16; scooter.position.y = -.16
	var dz := x.st == FightSim.St.DIZZY
	if dz and stars == null:
		stars = Node3D.new(); add_child(stars)
		for i in 4: var sp := Sprite3D.new(); sp.texture = Fx.dot("star"); sp.pixel_size = .0032; sp.modulate = Color("ffe14a"); sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED; sp.position = Vector3(cos(i * TAU / 4) * .28, 0, sin(i * TAU / 4) * .28); stars.add_child(sp)
	if stars: stars.visible = dz; stars.position = Vector3(0, 1.98, 0); stars.rotation.y += .12
	var wet: bool = x.st == FightSim.St.POWER and sim.powers[x.id][x.pw].fx == "water" and ph > .8 and ph < 2.2
	if wet and vortex == null:
		vortex = Node3D.new(); add_child(vortex)
		for i in 7: Mk.ring(vortex, .38 + i * .12, .46 + i * .125, Mk.mat(Color(.45, .8, 1, .5), .9), Vector3(sin(i) * .06, .12 + i * .26, cos(i) * .06), Vector3(8 * sin(i * 2.0), 0, 8 * cos(i * 2.0)))
		Mk.shadow_off(vortex)
	if vortex: vortex.visible = wet; vortex.rotation.y -= .35
