class_name Arena
extends Node3D
## Original low-poly stages built in code and merged per material to keep draw calls low.
var id := ""; var crowd_mats := []; var energy := .3; var chair: Node3D
const CLOTHES := ["f08a2c","ffffff","2e9e5b","e8315a","3a6fd0","f2c230","8a4ac0","f4e9d2","20a0a8","c9462a"]
const SKIN := ["8a5a3a","a8714a","6e452c","c08a60"]

func setup(id_: String) -> Arena:
	id = id_; var A := GameData.arena(id); var we := WorldEnvironment.new(); var e := Environment.new(); var sky := Sky.new(); var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(A.sky[1]); sm.sky_horizon_color = Color(A.sky[0]); sm.ground_horizon_color = Color(A.sky[0]); sm.ground_bottom_color = Color(A.floor).darkened(.4); sm.sun_angle_max = 12; sky.sky_material = sm; sky.radiance_size = Sky.RADIANCE_SIZE_32; sky.process_mode = Sky.PROCESS_MODE_QUALITY
	e.background_mode = Environment.BG_SKY; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(A.sky[0]).lerp(Color.WHITE, .82); e.ambient_light_energy = .46; e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	if id != "studio": e.fog_enabled = true; e.fog_light_color = Color(A.sky[0]).lerp(Color.WHITE, .2); e.fog_density = .008
	we.environment = e; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-48, 28, 0); sun.light_color = Color(A.sun).lerp(Color.WHITE, .6); sun.light_energy = .72; sun.shadow_enabled = Fx.quality > 0; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 22; add_child(sun)
	var st := Node3D.new(); add_child(st)
	call("_" + id, st, A); _merge(st); return self

func _floor(st: Node3D, c: Color, edge: Color) -> void:
	Mk.box(st, Vector3(70, .4, 60), c.darkened(.18), Vector3(0, -.42, -8)); Mk.box(st, Vector3(15.6, .3, 6.8), c, Vector3(0, -.15, 0))
	for z in [-3.4, 3.4]: Mk.box(st, Vector3(15.8, .34, .16), edge, Vector3(0, -.13, z))
	for x in [-7.85, 7.85]: Mk.box(st, Vector3(.16, .34, 6.9), edge, Vector3(x, -.13, 0))
	for i in 13: Mk.box(st, Vector3(.03, .006, 6.6), c.darkened(.12), Vector3(-7.2 + i * 1.2, .001, 0))

func _banner(p: Vector3, t: String, w: float, bg: Color, fg: Color, px := 90) -> void:
	Mk.box(self, Vector3(w, 1.0, .06), bg, p); var l := Mk.label(self, t, px, fg, p + Vector3(0, 0, .05), false); l.outline_modulate = bg.darkened(.6)

func _sansad(st: Node3D, A: Dictionary) -> void:
	_floor(st, Color("b98d62"), Color("7a4a2a")); var sand := Color("d8b98a"); var dark := Color("a9835a")
	# circular colonnaded hall (fictional)
	for i in 30:
		var a := PI + PI * (i + .5) / 30; var r := 15.0; var p := Vector3(cos(a) * r, 0, sin(a) * r * .8 - 5); Mk.cyl(st, .34, .30, 5.2, sand, p + Vector3(0, 2.6, 0), Vector3.ZERO, 10); Mk.box(st, Vector3(.95, .3, .95), dark, p + Vector3(0, .1, 0)); Mk.box(st, Vector3(1.9, .7, 1.0), sand, p + Vector3(0, 5.5, 0), Vector3(0, -rad_to_deg(a) + 90, 0))
	for i in 24:
		var a2 := PI + PI * (i + .5) / 24; Mk.box(st, Vector3(2.4, 5.4, .3), Color("c09a6a"), Vector3(cos(a2) * 17, 2.6, sin(a2) * 17 * .8 - 5), Vector3(0, -rad_to_deg(a2) + 90, 0))
	Mk.cyl(st, 6.2, 6.2, 1.5, sand, Vector3(0, 6.6, -17), Vector3.ZERO, 32); Mk.ball(st, 5.4, Color("c9a26e"), Vector3(0, 7.2, -17), Vector3(1, .62, 1), 28); Mk.cyl(st, .08, .05, 3, Color("8a6a40"), Vector3(0, 11.6, -17)); 
	for k in 3: Mk.box(st, Vector3(1.5, .32, .04), [Color("ff9a2e"), Color("ffffff"), Color("2e9e5b")][k], Vector3(.8, 12.8 - k * .32, -17))
	for r2 in 3: # desks
		for i in 13:
			var a3 := PI + PI * (i + 1) / 14.0; Mk.box(st, Vector3(1.5, .62 + r2 * .3, .5), Color("6b3a20"), Vector3(cos(a3) * (9.4 + r2 * 1.5), .3 + r2 * .15, sin(a3) * (6.4 + r2 * 1.2) - 1.2), Vector3(0, -rad_to_deg(a3) + 90, 0))
	_crowd(150, func(i, n): var a4 := PI + PI * (fposmod(i * .618, 1.0) * .96 + .02); var r: float = 10.0 + (i % 3) * 1.5; return Vector3(cos(a4) * r, .55 + (i % 3) * .3, sin(a4) * r * .72 - 1.2))
	_banner(Vector3(-5.2, 3.6, -13.0), "सियासी दंगल", 7, Color("7a1e28"), Color("ffd15a"), 150)

func _rally(st: Node3D, A: Dictionary) -> void:
	_floor(st, Color(A.floor), Color("d9d0c0"))
	Mk.box(st, Vector3(16, 1.4, 4), Color("8a5a34"), Vector3(0, .3, -11)); Mk.box(st, Vector3(16.4, 5.6, .3), Color("f4efe4"), Vector3(0, 3.8, -13)); Mk.box(st, Vector3(16.4, .5, .4), Color("ff8a1e"), Vector3(0, 6.6, -12.95)); Mk.box(st, Vector3(16.4, .5, .4), Color("2e9e5b"), Vector3(0, 1.2, -12.9))
	for s in [-1, 1]:
		for k in 3: Mk.box(st, Vector3(1.5, 1.2, 1.1), Color("23252c"), Vector3(s * 10.2, .5 + k * 1.24, -9.5)); Mk.cyl(st, .42, .42, .1, Color("50545e"), Vector3(s * 10.2, .5 + k * 1.24, -8.9), Vector3(90, 0, 0))
		for k in 4: Mk.cyl(st, .06, .06, 6.5, Color("7a5a3a"), Vector3(s * (8 + k * 3.4), 3, -6 - k * 2.2))
	for r in 3: # bunting
		for i in 34:
			var t := i / 33.0; Mk.box(st, Vector3(.34, .42, .03), Color(CLOTHES[(i + r * 3) % CLOTHES.size()]), Vector3(lerpf(-15, 15, t), 6.4 + r * .5 - sin(t * PI) * 1.4, -6.5 - r * 2), Vector3(0, 0, 45))
	_crowd(210, func(i, n): var x := (fposmod(i * .618, 1.0) - .5) * 32; var zz: float = -5.0 - (i % 4) * 1.05; return Vector3(x, -.25, zz))
	_banner(Vector3(-4.6, 3.35, -12.7), "महा-बकैती रैली", 9, Color("c9302a"), Color("ffffff"), 170)

func _chaupal(st: Node3D, A: Dictionary) -> void:
	_floor(st, Color("a87a50"), Color("6e4526"))
	Mk.cyl(st, 1.1, .7, 5.2, Color("5a3a24"), Vector3(-6.5, 2.4, -9), Vector3(0, 0, 4), 10); Mk.cyl(st, 3.2, 3.0, .9, Color("c9b8a0"), Vector3(-6.5, .1, -9), Vector3.ZERO, 20)
	for i in 14: Mk.ball(st, 2.0 + (i % 3) * .5, Color("3f7a3a").lightened((i % 4) * .05), Vector3(-6.5 + cos(i * 2.4) * 3.6, 5.8 + (i % 4) * .7, -9 + sin(i * 2.4) * 2.6), Vector3(1, .72, 1), 8)
	for i in 12: Mk.cyl(st, .03, .03, 2.4 + (i % 3) * .5, Color("6e4a2c"), Vector3(-6.5 + cos(i * 1.7) * 3.2, 3.6, -9 + sin(i * 1.7) * 2.2), Vector3.ZERO, 5)
	# tea stall
	Mk.box(st, Vector3(4.4, 1.0, 1.2), Color("2f6fa0"), Vector3(4.5, .3, -7.5)); Mk.box(st, Vector3(4.8, .12, 2.6), Color("d8c08a"), Vector3(4.5, 3.4, -8), Vector3(8, 0, 0))
	for s in [-1, 1]: Mk.cyl(st, .06, .06, 3.4, Color("7a5a3a"), Vector3(4.5 + s * 2.2, 1.6, -7)); Mk.cyl(st, .06, .06, 3.8, Color("7a5a3a"), Vector3(4.5 + s * 2.2, 1.8, -9))
	Mk.cyl(st, .32, .38, .5, Color("b8bcc4"), Vector3(3.6, 1.05, -7.5)); Mk.cyl(st, .24, .28, .4, Color("9a7432"), Vector3(4.6, 1.0, -7.5))
	for i in 9: Mk.cyl(st, .05, .07, .13, Color("b4683a"), Vector3(5.3 + (i % 3) * .2, .87, -7.7 + (i / 3) * .18), Vector3.ZERO, 8)
	for h in [[-14, -14, 4.5], [0, -17, 5.5], [13, -14, 5]]:
		Mk.box(st, Vector3(h[2], 2.8, 3.6), Color("c98a5a"), Vector3(h[0], 1.2, h[1])); Mk.box(st, Vector3(h[2] + .8, .2, 2.9), Color("8a4a2a"), Vector3(h[0], 3.0, h[1] + 1.0), Vector3(28, 0, 0)); Mk.box(st, Vector3(h[2] + .8, .2, 2.9), Color("7a3f24"), Vector3(h[0], 3.0, h[1] - 1.0), Vector3(-28, 0, 0)); Mk.box(st, Vector3(1, 1.8, .1), Color("3a6a8a"), Vector3(h[0], .7, h[1] + 1.82))
	_crowd(90, func(i, n): var x := (fposmod(i * .618, 1.0) - .5) * 26; return Vector3(x, -.25, -4.7 - (i % 3) * .95 - absf(x) * .05))
	_banner(Vector3(4.5, 2.75, -6.85), "बकैत टी स्टॉल", 4.0, Color("e8a51e"), Color("7a1e18"), 105)

func _studio(st: Node3D, A: Dictionary) -> void:
	_floor(st, Color("3a3f86"), Color("e8315a"))
	for i in 9:
		var a := PI + PI * (i + .5) / 9; var p := Vector3(cos(a) * 11, 3.0, sin(a) * 8 - 2); Mk.box(st, Vector3(3.5, 5.0, .2), Mk.mat([Color("2a2f7a"), Color("7a1e48"), Color("1e5a7a")][i % 3], .55), p, Vector3(0, -rad_to_deg(a) + 90, 0)); Mk.box(st, Vector3(3.6, .12, .3), Mk.mat(Color("ff4a7a"), 1.6), p + Vector3(0, 2.6, 0), Vector3(0, -rad_to_deg(a) + 90, 0))
	Mk.box(st, Vector3(26, .4, 12), Color("12142a"), Vector3(0, 7.4, -4))
	for i in 8: Mk.cyl(st, .22, .3, .5, Color("2a2c3a"), Vector3(-9 + i * 2.6, 6.9, -3), Vector3(20, 0, 0)); Mk.cyl(st, .27, .27, .04, Mk.mat(Color("fff2c8"), 3.0), Vector3(-9 + i * 2.6, 6.64, -2.9), Vector3(20, 0, 0))
	for s in [-1, 1]: Mk.box(st, Vector3(3.2, 1.1, 1.0), Mk.mat(Color("3a4ad0"), .4), Vector3(s * 5.4, .35, -5.4), Vector3(0, -s * 16, 0)); Mk.box(st, Vector3(3.4, .1, 1.2), Color("e8ecff"), Vector3(s * 5.4, .95, -5.4), Vector3(0, -s * 16, 0))
	_crowd(70, func(i, n): var x := (fposmod(i * .618, 1.0) - .5) * 20; return Vector3(x, -.1 + (i % 2) * .4, -6.8 - (i % 2) * .8))
	_banner(Vector3(0, 3.5, -9.0), "ब्रेकिंग: अखाड़ा गरम है!", 9.4, Color("c9202a"), Color("ffffff"), 130)

func _person() -> ArrayMesh: ## about 170 triangles; UV.x marks 0 cloth, 1 skin, 2 hair
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tube := func(rings: Array, part: float, n: int): # rings: [centre, radius x, radius z]
		for r in rings.size() - 1:
			for k in n:
				var q := []
				for c in [[r, k], [r + 1, k], [r + 1, k + 1], [r, k + 1]]:
					var a: float = TAU * c[1] / n; var g: Array = rings[c[0]]; q.append([g[0] + Vector3(cos(a) * g[1], 0, sin(a) * g[2]), Vector3(cos(a), .15, sin(a)).normalized()])
				for t in [0, 1, 2, 0, 2, 3]: s.set_normal(q[t][1]); s.set_uv(Vector2(part, 0)); s.add_vertex(q[t][0])
	tube.call([[Vector3(0, 0, 0), .19, .14], [Vector3(0, .5, 0), .17, .12], [Vector3(0, .92, 0), .22, .13], [Vector3(0, 1.04, 0), .06, .06]], 0.0, 7)
	tube.call([[Vector3(0, 1.0, 0), .05, .05], [Vector3(0, 1.10, 0), .10, .10], [Vector3(0, 1.22, 0), .105, .11], [Vector3(0, 1.30, 0), .09, .09]], 1.0, 7)
	tube.call([[Vector3(0, 1.19, -.02), .115, .115], [Vector3(0, 1.31, -.01), .11, .115], [Vector3(0, 1.36, 0), .01, .01]], 2.0, 7)
	for d in [-1, 1]: tube.call([[Vector3(d * .20, .93, 0), .06, .06], [Vector3(d * .30, 1.15, .04), .045, .045]], 0.0, 5); tube.call([[Vector3(d * .30, 1.14, .04), .038, .038], [Vector3(d * .27, 1.42, .05), .035, .035], [Vector3(d * .27, 1.50, .05), .01, .01]], 1.0, 5)
	return s.commit()

func _crowd(n: int, f: Callable) -> void:
	n = int(n * [.4, .8, 1.0][Fx.quality]); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = _person(); mm.instance_count = n
	for i in n:
		var p: Vector3 = f.call(i, n); var j := Vector3(sin(i * 7.1) * .2, 0, cos(i * 3.7) * .15); var b := Basis(Vector3.UP, atan2(-p.x, 3.0 - p.z)).scaled(Vector3.ONE * (1.0 + .14 * sin(i * 5.3))); mm.set_instance_transform(i, Transform3D(b, p + j)); mm.set_instance_color(i, Color(CLOTHES[(i * 7 + i / 3) % CLOTHES.size()])); mm.set_instance_custom_data(i, Color(fposmod(i * .37, 1), fposmod(i * .71, 1), 0, 0))
	var m := MultiMeshInstance3D.new(); m.multimesh = mm; var sh := ShaderMaterial.new(); sh.shader = load("res://assets/shaders/crowd.gdshader"); m.material_override = sh; m.cast_shadow = 0; m.custom_aabb = AABB(Vector3(-40, -2, -30), Vector3(80, 12, 60)); add_child(m); crowd_mats.append(sh)

func set_energy(e: float) -> void:
	energy = e
	for m in crowd_mats: m.set_shader_parameter("energy", e)

func _merge(st: Node3D) -> void:
	var by := {}
	for m in st.find_children("*", "MeshInstance3D", true, false):
		if not by.has(m.material_override): by[m.material_override] = SurfaceTool.new(); by[m.material_override].begin(Mesh.PRIMITIVE_TRIANGLES)
		by[m.material_override].append_from(m.mesh, 0, m.transform)
	for k in by: var r := MeshInstance3D.new(); r.mesh = by[k].commit(); r.material_override = k; add_child(r)
	st.queue_free()

func dais(p: Vector3) -> void: ## victory platform with the chair
	var d := Node3D.new(); add_child(d); d.position = p
	for i in 3: Mk.box(d, Vector3(3.4 - i * .55, .16, 2.4 - i * .4), Color("b0202e") if i % 2 == 0 else Color("e0b040"), Vector3(0, .08 + i * .16, -.1 * i))
	chair = Props.chair(); d.add_child(chair); chair.position = Vector3(0, .48, -.2)
	for s in [-1, 1]: Mk.cyl(d, .06, .06, 2.5, Color("e0b040"), Vector3(s * 1.9, 1.25, -.4)); Mk.ball(d, .13, Color("ff8a1e"), Vector3(s * 1.9, 2.55, -.4))
	for i in 33: var t := i / 32.0; Mk.ball(d, .062, Color("ff8a1e") if i % 2 else Color("ffc21a"), Vector3(lerpf(-1.9, 1.9, t), 2.55 - sin(t * PI) * .30, -.5), Vector3.ONE, 8)
