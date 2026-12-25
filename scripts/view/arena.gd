class_name Arena
extends Node3D
## Original low-poly stages built in code and merged per material to keep draw calls low.
var id := ""; var crowd_mats := []; var energy := .3; var chair: Node3D
const SKIN := ["8a5a3a","a8714a","6e452c","c08a60"]

## finished sets with textures: sun direction, sun colour and strength, ambient colour and strength, fog colour, start, end, sky yaw, sky strength
const SETS := {
	"sansad": [Vector3(.30,.86,.46), "ffdfb0", 1.25, "9aa2ba", .44, "3a2c22", 24, 70, 0.0, 1.0],
	"rally": [Vector3(-.55,.62,.60), "ffd29a", 1.55, "9cabc8", .48, "c7b9a8", 26, 120, 2.5, 1.1],
	"mela": [Vector3(.52,.62,.58), "ffbe84", 1.25, "8e8cb8", .50, "7d6a80", 28, 110, .9, .85],
	"akhara": [Vector3(.42,.80,.42), "ffe6c8", 1.35, "8c96b0", .42, "2a2622", 20, 62, 0.0, 1.0],
	"rooftop": [Vector3(-.45,.74,.52), "c8d8ff", 1.05, "7c8ac0", .56, "1a2745", 26, 120, 1.6, .55]}
const GROUND := {"akhara": "86a0a2", "rally": "9c9590", "mela": "a89c94"}
var moving := {}; var clock := 0.0; var beat := 0.0

func setup(id_: String) -> Arena:
	id = id_; var A := GameData.arena(id); var we := WorldEnvironment.new(); var e := Environment.new(); add_child(we)
	if SETS.has(id): _dress(e); we.environment = e; return self
	var dk := .42 if id != "studio" else 0.0
	var sky := Sky.new(); var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(A.sky[1]).darkened(dk); sm.sky_horizon_color = Color(A.sky[0]).darkened(dk); sm.ground_horizon_color = Color(A.sky[0]).darkened(dk); sm.ground_bottom_color = Color(A.floor).darkened(.4); sm.sun_angle_max = 12; sky.sky_material = sm; sky.radiance_size = Sky.RADIANCE_SIZE_32; sky.process_mode = Sky.PROCESS_MODE_QUALITY
	e.background_mode = Environment.BG_SKY; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(A.sky[0]).lerp(Color.WHITE, .82); e.ambient_light_energy = .50 - dk * .5; _look(e)
	if id != "studio": e.fog_enabled = true; e.fog_light_color = Color(A.sky[0]).darkened(dk); e.fog_density = .008
	we.environment = e
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-48, 28, 0); sun.light_color = Color(A.sun).lerp(Color.WHITE, .6); sun.light_energy = .72 - dk * .7; sun.light_cull_mask = 1; sun.shadow_enabled = Fx.quality > 0; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 22; add_child(sun); _stage_lights(Vector3(.4,.8,.5))
	var st := Node3D.new(); add_child(st)
	call("_" + id, st, A); _merge(st)
	if id != "studio": _grey(st)
	return self

func _dress(e: Environment) -> void:
	var L: Array = SETS[id]; e.background_mode = Environment.BG_COLOR; e.background_color = Color(L[5]); var sp := "res://assets/arenas/sky/%s.webp" % id
	if ResourceLoader.exists(sp): var sky := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = load(sp); pm.energy_multiplier = L[9]; sky.sky_material = pm; sky.radiance_size = Sky.RADIANCE_SIZE_32; e.sky = sky; e.background_mode = Environment.BG_SKY; e.sky_rotation = Vector3(0, L[8], 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(L[3]); e.ambient_light_energy = L[4]; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED; _look(e)
	e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_DEPTH; e.fog_light_color = Color(L[5]); e.fog_depth_begin = 7.0; e.fog_depth_end = L[7] * .8; e.fog_depth_curve = .8; e.fog_sky_affect = 0.0
	var sun := DirectionalLight3D.new(); add_child(sun); sun.look_at_from_position(L[0] * 10, Vector3.ZERO); sun.light_color = Color(L[1]).lerp(Color.WHITE, .45); sun.light_energy = L[2] * (.55 if id == "rooftop" else .82); sun.light_cull_mask = 1; sun.shadow_enabled = Fx.quality > 0; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 26; sun.shadow_blur = 1.0
	_stage_lights(L[0])
	var st: Node3D = load("res://assets/arenas/%s.scn" % id).instantiate(); add_child(st)
	for n in st.get_children(): _calm(n)
	if GROUND.has(id): # calm the toy-bright floor colours
		for n in st.get_children():
			if not (n is MeshInstance3D and n.name == "static"): continue
			for k in n.mesh.get_surface_count():
				var m: Material = n.mesh.surface_get_material(k)
				if m is StandardMaterial3D and m.normal_enabled: m.albedo_color = Color(GROUND[id])
	for n in st.get_children():
		var k := String(n.name)
		if k.begins_with("crowd"): n.multimesh = n.multimesh.duplicate(); n.multimesh.visible_instance_count = int(n.multimesh.instance_count * [.5, .85, 1.0][Fx.quality]); n.custom_aabb = AABB(Vector3(-30, -1, -30), Vector3(60, 12, 60)); crowd_mats.append(n.material_override)
		elif k.begins_with("flame"):
			var q := MeshInstance3D.new(); q.mesh = QuadMesh.new(); q.mesh.size = Vector2(.9, 1.3); var fm := ShaderMaterial.new(); fm.shader = load("res://assets/shaders/flame.gdshader"); q.material_override = fm; q.cast_shadow = 0; q.position = n.position + Vector3(0, .1, 0); add_child(q)
			if Fx.quality > 0: var o := OmniLight3D.new(); o.light_color = Color("ff7a2a"); o.light_energy = 2.0; o.omni_range = 8; o.position = n.position; add_child(o); moving[o] = "fire"
		elif k == "cab":
			for i in 12:
				var c: Node3D = n if i == 0 else n.duplicate(); moving[c] = ["cab", i, n.position]
				if i > 0: st.add_child(c)
		elif k not in ["static", "shafts", "city"]: moving[n] = [k, 0, n.position]
	if Fx.quality == 0 and st.has_node("shafts"): st.get_node("shafts").visible = false

## fighters are on layer 2 with their own lights, so they read the same in every arena
func _stage_lights(d: Vector3) -> void:
	var k := DirectionalLight3D.new(); add_child(k); k.look_at_from_position(Vector3(d.x, maxf(d.y * .85, .5), absf(d.z) + .25) * 10, Vector3.ZERO); k.light_color = Color("fff0de"); k.light_energy = {"akhara": 3.1, "rooftop": 3.0, "rally": 2.5}.get(id, 2.3) * (.84 if rich() else 1.0); k.light_cull_mask = 2; k.shadow_caster_mask = 2; k.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	k.shadow_enabled = Fx.quality > 0 and rich(); # a second shadowed sun makes the mobile renderer draw additive effects again
	k.shadow_caster_mask = 2; k.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; k.directional_shadow_max_distance = 14; k.shadow_blur = 1.2
	for r in [[Vector3(-signf(d.x) * .9, .55, -.75), "bcd4ff", 2.8 if id in ["rooftop", "akhara"] else 2.0], [Vector3(signf(d.x) * .8, .40, -.85), "ffd9b0", 1.0]]:
		if Fx.quality == 0 and r[1] != "bcd4ff": continue
		var l := DirectionalLight3D.new(); add_child(l); l.look_at_from_position(r[0] * 10, Vector3.ZERO); l.light_color = Color(r[1]); l.light_energy = r[2]; l.light_specular = .5; l.light_cull_mask = 2; l.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
func _calm(n: Node) -> void: ## scenery steps back: less colour and light than the fighters
	if not (n is MeshInstance3D and n.mesh): return
	for k in n.mesh.get_surface_count():
		var m: Material = n.mesh.surface_get_material(k)
		if not (m is StandardMaterial3D) or m.emission_enabled or m.shading_mode == 0 or m.transparency != 0 or m.blend_mode != 0: continue
		var c := Color.WHITE
		if m.albedo_texture: var im: Image = m.albedo_texture.get_image(); if im: im = im.duplicate(); if im.is_compressed(): im.decompress(); im.resize(1, 1, Image.INTERPOLATE_LANCZOS); var a := im.get_pixel(0, 0); var g := maxf(a.get_luminance(), .05); c = Color.WHITE.lerp(Color(g / maxf(a.r, .04), g / maxf(a.g, .04), g / maxf(a.b, .04)), .55)
		m.albedo_color = Color(c.r * .86, c.g * .86, c.b * .86)

func _grey(st: Node) -> void: ## same step back for arenas built from code: vertex and plain colours lose half their strength
	var done := {}
	for n in st.find_children("*", "GeometryInstance3D", true, false):
		var ms := [n.material_override]
		if n is MeshInstance3D and n.mesh:
			for k in n.mesh.get_surface_count(): ms.append(n.mesh.surface_get_material(k))
		for m in ms:
			if not (m is StandardMaterial3D) or done.has(m) or m.emission_enabled or m.shading_mode == 0 or m.transparency != 0: continue
			done[m] = true; var g: float = m.albedo_color.get_luminance(); m.albedo_color = m.albedo_color.lerp(Color(g, g, g), .45).darkened(.22)

static func rich() -> bool: return RenderingServer.get_current_rendering_method() == "forward_plus"
func fill(cam: Camera3D) -> void: ## a soft light that travels with the camera, so faces stay readable
	var l := DirectionalLight3D.new(); l.light_energy = .42 if id != "rooftop" else .5; l.light_color = Color("fff2e4"); l.light_specular = .25; l.rotation_degrees = Vector3(-14, 16, 0); l.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; l.light_cull_mask = 2; cam.add_child(l)
func _look(e: Environment) -> void: ## film-like grade; contact shadows and bloom where the renderer has them
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.12; e.adjustment_enabled = true; e.adjustment_saturation = 1.0; e.adjustment_contrast = 1.10
	if rich() and Fx.quality > 0:
		e.ssao_enabled = true; e.ssao_radius = .7; e.ssao_intensity = 3.2; e.ssao_power = 1.6; e.ssao_light_affect = .25
		e.glow_enabled = true; e.glow_intensity = .55; e.glow_bloom = .04; e.glow_hdr_threshold = 1.05; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE

func _process(dt: float) -> void:
	clock += dt
	for n in moving:
		var d = moving[n]
		if d is String: n.light_energy = 1.7 + sin(clock * 11) * .25 + sin(clock * 23) * .2; continue
		match d[0]:
			"wheel": n.rotation.z = clock * .12
			"cab": var a: float = d[1] / 12.0 * TAU + clock * .12; n.position = d[2] + Vector3(cos(a), sin(a), 0) * 8.2; n.rotation.z = sin(clock * 1.4 + d[1]) * .08
			"carousel": n.rotation.y = clock * .35
			"float0", "float1": n.position.y = d[2].y + sin(clock * .4 + d[2].x) * .5; n.rotation.y = clock * .08
			_: n.rotation.z = clock * (.6 if d[0] == "gear1" else -.45)

func _floor(st: Node3D, c: Color, edge: Color) -> void:
	Mk.box(st, Vector3(70, .4, 60), c.darkened(.18), Vector3(0, -.42, -8)); Mk.box(st, Vector3(15.6, .3, 6.8), c, Vector3(0, -.15, 0))
	for z in [-3.4, 3.4]: Mk.box(st, Vector3(15.8, .34, .16), edge, Vector3(0, -.13, z))
	for x in [-7.85, 7.85]: Mk.box(st, Vector3(.16, .34, 6.9), edge, Vector3(x, -.13, 0))
	var g := MeshInstance3D.new(); g.mesh = PlaneMesh.new(); g.mesh.size = Vector2(15.6, 6.8); var m := StandardMaterial3D.new(); var t: String = "1ee62afcec" if id == "chaupal" else "44cd9b9502"; m.albedo_texture = load("res://assets/arenas/tex/%s.webp" % t); m.normal_enabled = true; m.normal_texture = load("res://assets/arenas/tex/%s.webp" % ("0812e7ef74" if id == "chaupal" else "5ca025c1da")); m.albedo_color = c.lerp(Color.WHITE, .45); m.uv1_scale = Vector3(5, 2.2, 1); m.roughness = .9; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; g.material_override = m; g.position.y = .004; add_child(g)
	for i in 13: Mk.box(st, Vector3(.03, .006, 6.6), c.darkened(.12), Vector3(-7.2 + i * 1.2, .001, 0))

func _banner(p: Vector3, t: String, w: float, bg: Color, fg: Color, px := 90) -> void:
	Mk.box(self, Vector3(w, 1.0, .06), bg, p); var l := Mk.label(self, t, px, fg, p + Vector3(0, 0, .05), false); l.outline_modulate = bg.darkened(.6)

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

func _crowd(n: int, f: Callable) -> void:
	var src: Node3D = load("res://assets/arenas/rally.scn").instantiate(); n = int(n * [.4, .7, 1.0][Fx.quality])
	for k in 2:
		var from: MultiMesh = src.get_node("crowd%d" % k).multimesh; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = from.mesh; mm.instance_count = (n + 1 - k) / 2
		for i in mm.instance_count: var q := i % from.instance_count; var p: Vector3 = f.call(i * 2 + k, n); mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -p.x * .05).scaled(Vector3.ONE * (.94 + (i * 7 % 10) * .012)), p)); mm.set_instance_color(i, from.get_instance_color(q)); mm.set_instance_custom_data(i, from.get_instance_custom_data(q))
		var m := MultiMeshInstance3D.new(); m.multimesh = mm; m.cast_shadow = 0; m.custom_aabb = AABB(Vector3(-30, -1, -30), Vector3(60, 12, 60)); var sh := ShaderMaterial.new(); sh.shader = load("res://assets/shaders/people.gdshader"); m.material_override = sh; crowd_mats.append(sh); add_child(m)
	src.free()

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
