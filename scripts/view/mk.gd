class_name Mk
extends RefCounted
## Small mesh helpers shared by props, arenas and effects.
static var _m := {}
static func mat(c: Color, em := 0.0, un := false) -> StandardMaterial3D:
	var k := [c, em, un]
	if _m.has(k): return _m[k]
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = .85; m.metallic_specular = .15
	if em > 0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = em
	if un: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if c.a < 1: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_m[k] = m; return m
static func add(p: Node3D, mesh: Mesh, m: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = mesh; n.material_override = m; n.position = pos; n.rotation_degrees = rot; n.scale = sc; p.add_child(n); return n
static func box(p: Node3D, s: Vector3, c, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new(); b.size = s; return add(p, b, c if c is Material else mat(c), pos, rot)
static func cyl(p: Node3D, r0: float, r1: float, h: float, c, pos := Vector3.ZERO, rot := Vector3.ZERO, seg := 14) -> MeshInstance3D:
	var b := CylinderMesh.new(); b.top_radius = r1; b.bottom_radius = r0; b.height = h; b.radial_segments = seg; b.rings = 1; return add(p, b, c if c is Material else mat(c), pos, rot)
static func ball(p: Node3D, r: float, c, pos := Vector3.ZERO, sc := Vector3.ONE, seg := 14) -> MeshInstance3D:
	var b := SphereMesh.new(); b.radius = r; b.height = r * 2; b.radial_segments = seg; b.rings = seg / 2; return add(p, b, c if c is Material else mat(c), pos, Vector3.ZERO, sc)
static func ring(p: Node3D, r0: float, r1: float, c, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := TorusMesh.new(); b.inner_radius = r0; b.outer_radius = r1; b.rings = 28; b.ring_segments = 8; return add(p, b, c if c is Material else mat(c), pos, rot)
static func label(p: Node3D, t: String, px: int, c: Color, pos := Vector3.ZERO, bill := true, modak := true) -> Label3D:
	var l := Label3D.new(); l.text = t; l.font = load("res://assets/fonts/Modak.ttf" if modak else "res://assets/fonts/Baloo2.ttf"); l.font_size = px; l.modulate = c; l.outline_size = px / 5; l.outline_modulate = Color(.08, .03, .1)
	l.pixel_size = .004; l.position = pos; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED if bill else BaseMaterial3D.BILLBOARD_DISABLED; p.add_child(l); return l
static func shadow_off(n: Node) -> void:
	for x in n.find_children("*", "GeometryInstance3D", true, false): x.cast_shadow = 0
	if n is GeometryInstance3D: n.cast_shadow = 0
