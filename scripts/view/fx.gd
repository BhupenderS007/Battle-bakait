class_name Fx
extends Node3D
## Short-lived, capped effects. quality 0 low, 1 medium, 2 high.
static var quality := 1
static var _tex := {}
var live := 0

static func dot(kind := "soft") -> Texture2D:
	if _tex.has(kind): return _tex[kind]
	var im := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var p := Vector2(x - 31.5, y - 31.5) / 32.0; var r := p.length(); var a := 0.0
			match kind:
				"soft": a = clampf(1.0 - r, 0, 1); a *= a
				"star": var an := absf(fposmod(p.angle() / TAU * 8.0, 1.0) - .5) * 2.0; a = clampf((lerpf(.28, 1.0, pow(an, 2.2)) - r) * 7.0, 0, 1)
				"petal": a = clampf((1.0 - (p * Vector2(1.7, 1)).length()) * 6.0, 0, 1)
				"ring": a = clampf(1.0 - absf(r - .82) * 9.0, 0, 1)
			im.set_pixel(x, y, Color(1, 1, 1, a))
	im.generate_mipmaps(); _tex[kind] = ImageTexture.create_from_image(im); return _tex[kind]

static func bmat(c: Color, tex := "soft", addv := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture = dot(tex); m.albedo_color = c; m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES if tex != "ring" else BaseMaterial3D.BILLBOARD_DISABLED; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.no_depth_test = false
	if addv: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m

func burst(p: Vector3, c: Color, n := 14, speed := 4.0, size := .14, life := .4, grav := -6.0, tex := "soft", addv := true) -> void:
	if live > 24: return
	var q := CPUParticles3D.new(); q.mesh = QuadMesh.new(); q.mesh.size = Vector2(size, size); q.material_override = bmat(c, tex, addv); q.amount = maxi(3, int(n * [0.45, 1.0, 1.4][quality])); q.one_shot = true; q.explosiveness = .95; q.lifetime = life; q.direction = Vector3.UP; q.spread = 180; q.initial_velocity_min = speed * .4; q.initial_velocity_max = speed; q.gravity = Vector3(0, grav, 0); q.angular_velocity_min = -300; q.angular_velocity_max = 300
	var cv := Curve.new(); cv.add_point(Vector2(0, 1)); cv.add_point(Vector2(1, 0)); q.scale_amount_curve = cv; q.cast_shadow = 0
	q.position = p; add_child(q); q.emitting = true; live += 1
	get_tree().create_timer(life + .1).timeout.connect(func(): live -= 1; q.queue_free())

func flash(p: Vector3, c: Color, size := 1.2, life := .16, tex := "star") -> void:
	var m := MeshInstance3D.new(); m.mesh = QuadMesh.new(); m.mesh.size = Vector2.ONE * size; var mt := bmat(c, tex); mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; mt.billboard_keep_scale = true; mt.no_depth_test = true; m.material_override = mt; m.cast_shadow = 0; add_child(m); m.position = p; m.scale = Vector3.ONE * .4
	var t := create_tween(); t.tween_property(m, "scale", Vector3.ONE, life * .4); t.tween_property(mt, "albedo_color:a", 0.0, life * .6); t.tween_callback(m.queue_free)

## metal-bright streaks thrown along the blow, a white-hot core and a puff of dust
func spark(p: Vector3, dir: Vector3, power: float, c := Color("ff9a3a")) -> void:
	if live > 24: return
	for k in 2:
		var q := CPUParticles3D.new(); q.mesh = QuadMesh.new(); q.mesh.size = Vector2(.016 if k == 0 else .009, .34 if k == 0 else .2) * (.7 + power * .6); var m := bmat((c if k == 0 else Color("fff2d0")) * 2.2, "soft"); m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED; q.material_override = m; q.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
		q.amount = int((10 + 16 * power) * [.5, 1.0, 1.5][quality]); q.one_shot = true; q.explosiveness = 1.0; q.lifetime = .22 + .14 * power; q.direction = (dir + Vector3(0, .35, 0)).normalized(); q.spread = 62 if k == 0 else 120; q.initial_velocity_min = 2.0; q.initial_velocity_max = 5.0 + 5.0 * power; q.gravity = Vector3(0, -9, 0); q.damping_min = 6; q.damping_max = 12; q.cast_shadow = 0
		var cv := Curve.new(); cv.add_point(Vector2(0, 1)); cv.add_point(Vector2(1, 0)); q.scale_amount_curve = cv; q.position = p; add_child(q); q.emitting = true; live += 1; get_tree().create_timer(.5).timeout.connect(func(): live -= 1; q.queue_free())
	flash(p, Color("ffe2b0"), .42 + .34 * power, .09, "soft"); flash(p, c, .9 + .8 * power, .14, "soft")
	if quality > 0: var l := OmniLight3D.new(); l.light_color = c; l.light_energy = 3.0 + 4.0 * power; l.omni_range = 3.2; add_child(l); l.position = p + Vector3(0, 0, .5); var t := create_tween(); t.tween_property(l, "light_energy", 0.0, .16); t.tween_callback(l.queue_free)

func ring(p: Vector3, c: Color, r: float, life := .45) -> void:
	var m := MeshInstance3D.new(); m.mesh = PlaneMesh.new(); m.mesh.size = Vector2(2, 2); var mt := bmat(c, "ring"); m.material_override = mt; m.cast_shadow = 0; add_child(m); m.position = p + Vector3(0, .04, 0); m.scale = Vector3.ONE * .2
	var t := create_tween(); t.set_parallel(); t.tween_property(m, "scale", Vector3.ONE * r * 1.2, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); t.tween_property(mt, "albedo_color:a", 0.0, life); t.chain().tween_callback(m.queue_free)

func petals(center: Vector3, on := true) -> Array:
	var out := []
	for c in [Color("ff8a1e"), Color("ffc21a"), Color("e8315a")]:
		var q := CPUParticles3D.new(); q.mesh = QuadMesh.new(); q.mesh.size = Vector2(.10, .10); q.material_override = bmat(c, "petal", false); q.amount = [28, 60, 90][quality]; q.lifetime = 4.0; q.preprocess = .6; q.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; q.emission_box_extents = Vector3(2.6, .3, 1.8); q.direction = Vector3.DOWN; q.spread = 30; q.initial_velocity_min = .3; q.initial_velocity_max = .9; q.gravity = Vector3(0, -.55, 0); q.angular_velocity_min = -160; q.angular_velocity_max = 160; q.angle_max = 360; q.scale_amount_min = .6; q.scale_amount_max = 1.3; q.cast_shadow = 0; q.emitting = on
		q.position = center + Vector3(0, 3.6, 0); add_child(q); out.append(q)
	return out

## fiery ball at the point of contact: swells, drifts up and dies over half a second
func fire(p: Vector3, power: float, c := Color("ff5a1a")) -> void:
	if live > 24: return
	var q := CPUParticles3D.new(); q.mesh = QuadMesh.new(); q.mesh.size = Vector2.ONE * (.16 + .16 * power); q.material_override = bmat(Color.WHITE, "soft"); q.amount = int((14 + 22 * power) * [.5, 1.0, 1.4][quality]); q.one_shot = true; q.explosiveness = .92; q.lifetime = .42 + .14 * power
	q.direction = Vector3.UP; q.spread = 180; q.initial_velocity_min = .3; q.initial_velocity_max = 1.1 + 1.5 * power; q.damping_min = 3.0; q.damping_max = 4.5; q.gravity = Vector3(0, 1.6, 0); q.cast_shadow = 0
	var cv := Curve.new(); cv.add_point(Vector2(0, .5)); cv.add_point(Vector2(.3, 1)); cv.add_point(Vector2(1, .15)); q.scale_amount_curve = cv
	var gr := Gradient.new(); gr.set_color(0, Color(1, .95, .7, .9)); gr.add_point(.25, Color(c, .75)); gr.set_color(gr.get_point_count() - 1, Color(c.darkened(.6), 0)); q.color_ramp = gr
	q.position = p; add_child(q); q.emitting = true; live += 1; get_tree().create_timer(.8).timeout.connect(func(): live -= 1; q.queue_free())

## floor breaks into slabs under a hard fall: real bodies that jump, tumble and come to rest
func crack(p: Vector3, c := Color("4a2a1e")) -> void:
	if live > 24: return
	var h := Node3D.new(); h.position = p * Vector3(1, 0, 1); add_child(h); live += 1
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = .95; var nz := FastNoiseLite.new(); nz.seed = randi(); nz.frequency = .9
	var n: int = [7, 14, 20][quality]
	for i in n:
		var a := TAU * i / float(n) + randf() * .5; var r := randf_range(.18, .62); var big := i % 3 == 0; var sz := Vector3(randf_range(.18, .34), .055, randf_range(.14, .26)) if big else Vector3.ONE * randf_range(.03, .08)
		var b := RigidBody3D.new(); b.mass = 1.6 if big else .25; b.collision_layer = 0; b.collision_mask = Ragdoll.FLOOR; b.angular_damp = 1.2
		var g := MeshInstance3D.new(); g.mesh = _slab(sz, nz, i * 7.0); g.material_override = m; b.add_child(g); var k := CollisionShape3D.new(); k.shape = BoxShape3D.new(); k.shape.size = sz; b.add_child(k)
		b.position = Vector3(cos(a) * r, .04 + sz.y * .5, sin(a) * r * .8); b.rotation = Vector3(0, -a, 0); h.add_child(b)
		b.linear_velocity = Vector3(cos(a), 0, sin(a)) * randf_range(.3, 1.4) * (1.0 if big else 1.8) + Vector3(0, randf_range(1.2, 2.4) * (1.0 if big else 1.6), 0); b.angular_velocity = Vector3(randf_range(-5, 5), randf_range(-3, 3), randf_range(-5, 5))
	var t := create_tween(); t.tween_interval(1.5); t.tween_property(h, "position:y", -.35, .5); t.tween_callback(func(): live -= 1; h.queue_free())
	get_tree().create_timer(1.5).timeout.connect(func():
		if is_instance_valid(h):
			for b in h.get_children(): b.freeze = true)

static func _slab(sz: Vector3, nz: FastNoiseLite, off: float) -> ArrayMesh: ## a box with noise-broken edges
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1); var top := []; var bot := []
	for i in 7:
		var a := TAU * i / 7.0; var k := .5 + nz.get_noise_2d(cos(a) * 2 + off, sin(a) * 2) * .35; top.append(Vector3(cos(a) * sz.x * k, sz.y * .5, sin(a) * sz.z * k)); bot.append(top[-1] * Vector3(.86, -1, .86))
	for i in 7:
		var j := (i + 1) % 7
		for v in [Vector3(0, sz.y * .5, 0), top[i], top[j], top[i], bot[i], top[j], top[j], bot[i], bot[j], Vector3(0, -sz.y * .5, 0), bot[j], bot[i]]: st.add_vertex(v)
	st.generate_normals(); return st.commit()
