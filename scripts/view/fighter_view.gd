class_name FighterView
extends Node3D
## Draws one fighter from sim state. Owns no game rules.
const DIR := "res://assets/characters/%s/"
const HD := ["CHAR_04"] ## fighters whose clothes are separate layers and may swing
## half width, front, back of the trunk around the chest bone: hands stay outside it
const TRUNK := {"CHAR_01": Vector3(.181, .171, -.150), "CHAR_02": Vector3(.205, .178, -.175), "CHAR_03": Vector3(.212, .180, -.167), "CHAR_05": Vector3(.208, .166, -.156), "CHAR_06": Vector3(.190, .165, -.163), "CHAR_07": Vector3(.188, .177, -.166), "CHAR_08": Vector3(.200, .145, -.162), "CHAR_09": Vector3(.194, .118, -.186), "CHAR_10": Vector3(.188, .153, -.154)}
var id := ""; var model: Node3D; var sk: Skeleton3D; var ap: AnimationPlayer
var mats := []; var faces := {}; var face_now := ""; var cur := ""; var flash := 0.0; var glow := 0.0; var glow_col := Color("ffd9a0")
var props := {}; var sockets := {}; var yaw := 0.0; var spin := 0.0; var hit_alt := false; var mir := false; var shadow: MeshInstance3D; var scooter: Node3D; var stars: Node3D; var vortex: Node3D
var head_mat: ShaderMaterial
var fall := 0; var last_st := -1; var hit_h := "mid"; var air_n := 1.0; var flip := 0.0; var body_mat: ShaderMaterial; var cloth := false; var rag: Ragdoll; var last_from := Vector3.ZERO; var sway := Vector3.ZERO; var sway_v := Vector3.ZERO; var last_c := Vector3.INF; var jolt := Vector3.ZERO; var jolt_v := Vector3.ZERO; var tremble := 0.0; var trail: MeshInstance3D; var pts := []; var kin := 0.0; var bone := {}

func setup(id_: String) -> FighterView:
	id = id_; var d := DIR % id; model = load(d + id + ".glb").instantiate(); add_child(model); sk = model.find_children("*", "Skeleton3D", true, false)[0]
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var mt := ShaderMaterial.new(); mt.shader = load("res://assets/shaders/fighter.gdshader"); mt.set_shader_parameter("tex", load(d + ("body.webp" if m.name.begins_with("Body") else "face_neutral.webp")))
		if m.name.begins_with("Body"): mt.set_shader_parameter("detail", load(d + "body_d.webp")); body_mat = mt; cloth = id in HD; mt.set_shader_parameter("cloth", cloth)
		else: mt.set_shader_parameter("head", true)
		m.material_override = mt; mats.append(mt); m.extra_cull_margin = 2.0
		if not m.name.begins_with("Body"): head_mat = mt
	for f in ["neutral", "angry", "happy", "hurt"]: faces[f] = load(d + "face_%s.webp" % f)
	ap = AnimationPlayer.new(); sk.get_parent().add_child(ap); ap.root_node = ap.get_path_to(sk.get_parent()); ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	ap.add_animation_library("", AnimLib.library(id, sk, GameData.fighter(id).stance))
	for b in AnimLib.BONES: bone[b] = sk.find_bone(b)
	trail = MeshInstance3D.new(); trail.mesh = ImmediateMesh.new(); trail.top_level = true; trail.cast_shadow = 0; var tm := StandardMaterial3D.new(); tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; tm.vertex_color_use_as_albedo = true; tm.cull_mode = BaseMaterial3D.CULL_DISABLED; trail.material_override = tm; add_child(trail)
	for h in ["hand_r", "hand_l"]:
		var b := BoneAttachment3D.new(); b.bone_name = h; sk.add_child(b); sockets[h] = b
	shadow = MeshInstance3D.new(); shadow.mesh = PlaneMesh.new(); shadow.mesh.size = Vector2(1.3, 1.0); var sm := Fx.bmat(Color(0, 0, 0, .55), "soft", false); sm.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED; shadow.material_override = sm; shadow.cast_shadow = 0; add_child(shadow); shadow.position.y = .015
	return self

func set_face(f: String) -> void:
	if f == face_now: return
	face_now = f
	head_mat.set_shader_parameter("tex", faces[f])

func stage() -> FighterView: ## in a match: own lights, own skin depth
	for m in mats: m.set_shader_parameter("stage", true)
	_own(self); return self

func _own(n: Node) -> void: ## lit by the fighters' lights
	for g in n.find_children("*", "VisualInstance3D", true, false) + [n]:
		if g is VisualInstance3D and not g is Light3D: g.layers = 2

func play(a: String, blend := .1, speed := 1.0) -> void:
	var full := a + ("_m" if mir else "")
	if cur == full: return
	cur = full; ap.play(full, blend, speed)

func show_prop(p: String) -> void:
	for k in props: props[k].visible = k == p
	if p == "" or p == "scooter": return
	if not props.has(p):
		var n := Props.make(p); _own(n); props[p] = n; sockets.hand_r.add_child(n); n.position = Vector3(-.01, -.09, .02)
	var hand: Node3D = sockets.hand_l if mir else sockets.hand_r
	if props[p].get_parent() != hand: props[p].reparent(hand, false)
	props[p].visible = true

## phase time for an attack: 0..1 startup, 1..2 active, 2..3 recovery
static func phase(f: float, s: float, a: float, r: float) -> float:
	if f < s: return f / s
	if f < s + a: return 1 + (f - s) / a
	return minf(3, 2 + (f - s - a) / r)

func sync(x: FightSim.Fighter, sim: FightSim, dt: float) -> void:
	if rag and rag.on:
		if x.hp <= 0 and x.st in [FightSim.St.AIRHIT, FightSim.St.KO]:
			var hp: Vector3 = rag.bodies.hips.global_position; shadow.global_position = Vector3(hp.x, .015, hp.z); shadow.scale = Vector3.ONE * clampf(1.2 - hp.y * .4, .4, 1); flash = maxf(0, flash - dt * 6)
			for m in mats: m.set_shader_parameter("flash", flash * .16); m.set_shader_parameter("glow", 0.0)
			trail.mesh.clear_surfaces(); _sway(dt); return
		rag.stop(); shadow.position = Vector3(0, .015, 0); cur = ""
	elif x.hp <= 0 and x.st in [FightSim.St.AIRHIT, FightSim.St.KO] and is_inside_tree(): # the last blow hands the body to physics
		if rag == null: rag = Ragdoll.new().setup(sk)
		show_prop(""); set_face("hurt"); if stars: stars.visible = false
		var away := (position - last_from) * Vector3(1, 0, 1); away = away.normalized() if away.length() > .01 else Vector3(-x.face.x, 0, -x.face.y)
		rag.start(away * 2.6 + Vector3(0, clampf(x.vy * .55, 2.4, 4.2), 0), away.cross(Vector3.UP) * -2.6); return
	var S := FightSim.St; var h: float = x.y if x.y < 1.2 else 1.2 + (x.y - 1.2) * .7; var tgt := Vector3(x.p.x, h, x.p.y) # tall launches are drawn lower so they stay in frame
	position = position.lerp(tgt, 1.0 - exp(-dt * 38.0)) if position.distance_to(tgt) < 1.5 else tgt
	var want := atan2(x.face.x, x.face.y); var cheat := .30 if x.st in FightSim.FREE else (.12 if x.st == S.ATTACK or x.st == S.POWER else .2)
	want -= signf(x.face.x) * cheat; yaw = lerp_angle(yaw, want, 1.0 - exp(-dt * 16.0)); spin = 0.0; glow = lerpf(glow, 0, dt * 5)
	var prop := ""; var fc := "neutral"; var manual := -1.0; var a := "idle"; var bl := .10; var sp := 1.0; var extra := Vector3.ZERO
	if x.st == S.AIRHIT and last_st != S.AIRHIT: fall = (x.combo + x.f + int(absf(x.p.x) * 10)) % (2 if id in ["CHAR_02", "CHAR_06", "CHAR_08", "CHAR_09"] else 3) # long skirts skip the tumble; back fall, face fall or tumble
	last_st = x.st
	match x.st:
		S.IDLE: a = "idle"; bl = .14
		S.WALK: # playback follows ground speed, one cycle is .80 m
			var f := Vector2(x.v.x, x.v.y).dot(x.face); a = "side" if absf(x.v.y) > absf(x.v.x) else ("walk_f" if f > 0 else "walk_b"); sp = x.v.length() / .80 if a != "side" else 1.0; bl = .12
		S.CROUCH: a = "crouch"
		S.BLOCK: a = "block_low" if x.guard_low else "block"; bl = .05; fc = "angry"
		S.BLOCKSTUN: a = "blockstun"; bl = .03; fc = "angry"
		S.JUMP: a = "airkick" if x.move == "air" else "jump"
		S.ATTACK: a = sim.moves[x.move].anim; fc = "angry"
		S.POWER: a = sim.powers[x.id][x.pw].anim; fc = "angry"; prop = sim.powers[x.id][x.pw].prop
		S.HITSTUN: a = {"high": "hit", "mid": "hit_b", "low": "hit_low"}[hit_h] + ("_2" if hit_alt else ""); bl = .03; fc = "hurt"; sp = .46 / maxf(.2, x.dur / 60.0)
		S.AIRHIT: # progress follows the arc, so the body meets the floor as the arc ends
			a = "airhit" + ["", "_2", "_3"][fall]; bl = .06; fc = "hurt"; var g: float = sim.B.gravity; var left := (x.vy + sqrt(maxf(0, x.vy * x.vy + 2 * g * maxf(0, x.y)))) / g * 60.0; manual = clampf(x.f / maxf(1.0, x.f + left), 0, 1)
		S.THROWN: a = "thrown"; bl = .05; fc = "hurt"
		S.DOWN, S.KO: a = "down" + ["", "_2", "_3"][fall]; bl = .08; fc = "hurt"
		S.GETUP: a = "getup_2" if fall == 1 else "getup"; bl = .10; manual = clampf(x.f / float(sim.B.getup_frames), 0, 1)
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
	elif x.st == S.WALK: ap.speed_scale = 1.0; ap.play(cur, -1, sp)
	if manual >= 0:
		kin += dt; ap.advance(dt); if ap.current_animation != "": ap.seek(minf(manual, ap.current_animation_length - .0005), true)
	else: ap.advance(dt)
	model.rotation = Vector3(0, yaw + spin, 0); model.position = extra
	flip = clampf(x.vy / 9.0, 0, 1) if x.st == S.AIRHIT and x.f <= 2 and x.vy > 4.0 else (flip if x.st == S.AIRHIT else 0.0)
	if flip > 0 and manual >= 0: # a launch throws the legs over the head, then the body comes round to land flat
		var a0 := -flip * 1.9 * smoothstep(0, .28, manual) * (1 - smoothstep(.45, .95, manual)); var piv := Vector3(0, .95, 0); var bs := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, a0); model.basis = bs; model.position += piv - bs * piv
	var limb := ""
	if x.st == S.ATTACK or (x.st == S.JUMP and x.move == "air"): limb = Motion.LIMB.get(Motion.SET[id].get(a, "@" + a), "")
	elif x.st == S.POWER and a in ["whip", "swing", "palm", "lob"]: limb = "r"
	if mir and limb != "": limb = {"l": "r", "r": "l", "L": "R", "R": "L"}[limb]
	if x.st == S.ATTACK and x.hit_ok and limb != "" and x.target >= 0: _reach(limb, sim.fs[x.target], sim.moves[x.move].height, smoothstep(.8, 1.05, manual) * (1 - smoothstep(2.05, 2.5, manual)))
	if TRUNK.has(id) and x.st != S.KO and x.st != S.DOWN: _clear()
	_react(dt, x); _trail(limb if manual > .45 and manual < 2.35 else "", dt)
	if x.st == S.KO or x.st == S.DOWN: model.position.y = .02
	_special(x, sim, prop, manual); _sway(dt)
	set_face(fc); shadow.position.y = .015 - h; shadow.scale = Vector3.ONE * clampf(1.0 - x.y * .3, .4, 1)
	flash = maxf(0, flash - dt * 6)
	for m in mats: m.set_shader_parameter("flash", flash * .16); m.set_shader_parameter("glow", glow); m.set_shader_parameter("rim_color", glow_col)

## a blow lands on the body it hit: the striking limb bends its last centimetres to the target
func _reach(limb: String, t: FightSim.Fighter, h: String, w: float) -> void:
	if w <= .01: return
	var foot := limb in ["L", "R"]; var s := limb.to_lower(); var n: Array = ["thigh_", "shin_", "foot_"] if foot else ["upper_arm_", "lower_arm_", "hand_"]; var A: int = bone[n[0] + s]; var B: int = bone[n[1] + s]; var C: int = bone[n[2] + s]
	var hy: float = {"high": 1.52, "mid": 1.18, "low": .30}.get(h, 1.2); var goal := sk.to_local(Vector3(t.p.x, t.y + hy, t.p.y) + (global_position - Vector3(t.p.x, global_position.y, t.p.y)).normalized() * .16)
	var ga := sk.get_bone_global_pose(A); var gb := sk.get_bone_global_pose(B); var gc := sk.get_bone_global_pose(C); var d := goal - gc.origin; _bend(A, B, C, gc.origin + d.limit_length(.26) * w, foot)

func _bend(A: int, B: int, C: int, goal: Vector3, foot: bool) -> void:
	var ga := sk.get_bone_global_pose(A); var gb := sk.get_bone_global_pose(B); var gc := sk.get_bone_global_pose(C)
	var mid := gb.origin - ga.origin.lerp(gc.origin, .5); var r := AnimLib._ik(ga.origin, goal, sk.get_bone_rest(B).origin, sk.get_bone_rest(C).origin, mid if mid.length() > .02 else Vector3(0, -1, 0), Vector3(0, 0, 1 if foot else -1))
	var pa := sk.get_bone_global_pose(sk.get_bone_parent(A)).basis; sk.set_bone_pose_rotation(A, (pa.inverse() * r[0]).get_rotation_quaternion()); sk.set_bone_pose_rotation(B, (r[0].inverse() * r[1]).get_rotation_quaternion()); sk.set_bone_pose_rotation(C, (r[1].inverse() * gc.basis).get_rotation_quaternion())

func _clear() -> void: ## fists rest on the clothes, never inside a broad chest or belly
	var c := sk.get_bone_global_pose(bone.chest); var inv := c.affine_inverse(); var q: Vector3 = TRUNK[id]
	for s in ["l", "r"]:
		var C: int = bone["hand_" + s]; var g := sk.get_bone_global_pose(C); var fist := g * Vector3(0, -.06, 0); var p := inv * fist
		if p.y > .16 or p.y < -.5: continue
		var cz := (q.y + q.z) * .5; var ax := q.x + .06; var az := (q.y - q.z) * .5 + .085; var e := Vector2(p.x / ax, (p.z - cz) / az); var n := e.length()
		if n >= 1.0: continue
		if n < .05 or e.y < .25: e = Vector2(e.x, maxf(e.y, .6)) # always out to the front
		e = e.normalized(); var o := Vector3(e.x * ax, p.y, cz + e.y * az); _bend(bone["upper_arm_" + s], bone["lower_arm_" + s], C, g.origin + c.basis * (o - p), false)

func hit(from: Vector3, power: float, height: String) -> void: ## called by the match when this fighter is struck
	last_from = from; hit_h = height if height in ["high", "mid", "low"] else "mid"; hit_alt = not hit_alt; flash = 1.0; tremble = power
	var d := (position - from).normalized(); var l := Basis(Vector3.UP, yaw).inverse() * d; jolt_v += Vector3(l.z * 9.0, 7.0 if hit_alt else -7.0, -l.x * 6.0) * power

func _react(dt: float, x: FightSim.Fighter) -> void: ## springy follow-through on spine, neck and head; the face itself never bends
	var t := minf(dt, .03); jolt_v += (-jolt * 190.0 - jolt_v * 13.0) * t; jolt += jolt_v * t; jolt = jolt.clamp(Vector3.ONE * -.4, Vector3.ONE * .4); tremble = maxf(0, tremble - dt * 4)
	if tremble > 0 and x.st in [FightSim.St.HITSTUN, FightSim.St.AIRHIT, FightSim.St.BLOCKSTUN]: model.position.x += sin(Time.get_ticks_msec() * .11) * .028 * tremble
	if jolt.length() < .002: return
	for k in [["spine", .30], ["chest", .35], ["neck", .5], ["head", .5]]: var i: int = bone[k[0]]; sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion.from_euler(jolt * k[1]))

func _sway(dt: float) -> void: ## loose cloth follows the body late, then swings past and settles
	if not cloth or dt <= 0: return
	var c := sk.global_transform * sk.get_bone_global_pose(bone.spine).origin; var v := Vector3.ZERO if last_c == Vector3.INF else (c - last_c) / dt; last_c = c
	var want := (sk.global_basis.inverse() * -v.limit_length(6.0)) * .026; want.y = maxf(want.y, -.01); var t := minf(dt, .03)
	sway_v += ((want - sway) * 210.0 - sway_v * 13.0) * t; sway = (sway + sway_v * t).limit_length(.08); body_mat.set_shader_parameter("sway", sway)

func _trail(limb: String, dt: float) -> void:
	if Fx.quality == 0: return
	for q in pts: q[2] -= dt * 7.5
	while pts.size() and pts[-1][2] <= 0: pts.pop_back()
	if limb != "":
		var foot := limb in ["L", "R"]; var s := limb.to_lower(); var e := sk.global_transform * sk.get_bone_global_pose(bone[("foot_" if foot else "hand_") + s]); var m := sk.global_transform * sk.get_bone_global_pose(bone[("shin_" if foot else "lower_arm_") + s]); var dir := (e.origin - m.origin).normalized(); pts.push_front([e.origin + dir * .08, e.origin - dir * .03, 1.0])
		if pts.size() > 16: pts.pop_back()
	var im: ImmediateMesh = trail.mesh; im.clear_surfaces()
	if pts.size() < 3: return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for q in pts: var c := glow_col.lerp(Color.WHITE, .55); im.surface_set_color(Color(c.r, c.g, c.b, q[2] * q[2] * .30)); im.surface_add_vertex(q[0]); im.surface_set_color(Color(c.r, c.g, c.b, 0)); im.surface_add_vertex(q[1])
	im.surface_end()

func _special(x: FightSim.Fighter, sim: FightSim, prop: String, ph: float) -> void:
	if prop == "scarf" and (ph < .85 or ph > 2.35): prop = ""
	show_prop(prop)
	if prop == "scarf": 
		var s: Node3D = props.scarf; var r := clampf((ph - .85) / .15, 0, 1) if ph < 2 else 1 - clampf((ph - 2) / .35, 0, 1); s.global_basis = Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(1, 1, maxf(.05, r)))
	if prop == "broom" and cur.begins_with("spin") and props.has("broom"): props.broom.global_basis = Basis(Vector3.UP, model.rotation.y - PI / 2)
	if prop in ["ledger", "dictionary"] and cur.trim_suffix("_m") in ["book", "slam"]: props[prop].global_position = (sockets.hand_r.global_position + sockets.hand_l.global_position) * .5 + Vector3(0, .05, 0); props[prop].global_basis = Basis(Vector3.UP, yaw)
	var ride := prop == "scooter" and ph > .5 and ph < 2.5
	if ride and scooter == null: scooter = Props.make("scooter"); _own(scooter); model.add_child(scooter)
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
