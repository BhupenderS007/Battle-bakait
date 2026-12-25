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
	add_child(q); q.position = p; q.emitting = true; live += 1
	get_tree().create_timer(life + .1).timeout.connect(func(): live -= 1; q.queue_free())

func flash(p: Vector3, c: Color, size := 1.2, life := .16, tex := "star") -> void:
	var m := MeshInstance3D.new(); m.mesh = QuadMesh.new(); m.mesh.size = Vector2.ONE * size; var mt := bmat(c, tex); mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; mt.billboard_keep_scale = true; mt.no_depth_test = true; m.material_override = mt; m.cast_shadow = 0; add_child(m); m.position = p; m.scale = Vector3.ONE * .4
	var t := create_tween(); t.tween_property(m, "scale", Vector3.ONE, life * .4); t.tween_property(mt, "albedo_color:a", 0.0, life * .6); t.tween_callback(m.queue_free)

func ring(p: Vector3, c: Color, r: float, life := .45) -> void:
	var m := MeshInstance3D.new(); m.mesh = PlaneMesh.new(); m.mesh.size = Vector2(2, 2); var mt := bmat(c, "ring"); m.material_override = mt; m.cast_shadow = 0; add_child(m); m.position = p + Vector3(0, .04, 0); m.scale = Vector3.ONE * .2
	var t := create_tween(); t.set_parallel(); t.tween_property(m, "scale", Vector3.ONE * r * 1.2, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); t.tween_property(mt, "albedo_color:a", 0.0, life); t.chain().tween_callback(m.queue_free)

func word(p: Vector3, s: String, c: Color, px := 84) -> void:
	var l := Mk.label(self, s, px, c, p); l.no_depth_test = true; l.scale = Vector3.ONE * .3; l.cast_shadow = 0
	var t := create_tween(); t.tween_property(l, "scale", Vector3.ONE * 1.15, .08); t.tween_property(l, "scale", Vector3.ONE, .06); t.tween_property(l, "position", p + Vector3(0, .45, 0), .38); t.parallel().tween_property(l, "modulate:a", 0.0, .38); t.parallel().tween_property(l, "outline_modulate:a", 0.0, .38); t.tween_callback(l.queue_free)

func petals(center: Vector3, on := true) -> Array:
	var out := []
	for c in [Color("ff8a1e"), Color("ffc21a"), Color("e8315a")]:
		var q := CPUParticles3D.new(); q.mesh = QuadMesh.new(); q.mesh.size = Vector2(.10, .10); q.material_override = bmat(c, "petal", false); q.amount = [28, 60, 90][quality]; q.lifetime = 4.0; q.preprocess = .6; q.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; q.emission_box_extents = Vector3(2.6, .3, 1.8); q.direction = Vector3.DOWN; q.spread = 30; q.initial_velocity_min = .3; q.initial_velocity_max = .9; q.gravity = Vector3(0, -.55, 0); q.angular_velocity_min = -160; q.angular_velocity_max = 160; q.angle_max = 360; q.scale_amount_min = .6; q.scale_amount_max = 1.3; q.cast_shadow = 0; q.emitting = on
		add_child(q); q.position = center + Vector3(0, 3.6, 0); out.append(q)
	return out
