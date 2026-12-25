class_name Ragdoll
extends RefCounted
## Knock-out fall driven by Jolt. Looks only: the match rules never read it.
## Bodies sit on layer 6 and touch only the arena floor and each other's non-neighbours.
const LAYER := 32; const FLOOR := 64
## bone: [tip bone or length, radius, mass, joint, swing or lower limit, twist or upper limit]
const PARTS := {
	"hips": ["spine", .135, 13.0, "none", 0, 0], "spine": ["chest", .130, 9.0, "cone", 22, 14], "chest": ["neck", .150, 14.0, "cone", 20, 14],
	"head": [.17, .095, 5.0, "cone", 34, 30],
	"upper_arm_l": ["lower_arm_l", .055, 2.6, "cone", 80, 40], "lower_arm_l": ["hand_l", .045, 2.0, "hinge", -140, 0],
	"upper_arm_r": ["lower_arm_r", .055, 2.6, "cone", 80, 40], "lower_arm_r": ["hand_r", .045, 2.0, "hinge", -140, 0],
	"thigh_l": ["shin_l", .080, 8.0, "cone", 55, 18], "shin_l": ["foot_l", .058, 4.0, "hinge", 0, 135],
	"thigh_r": ["shin_r", .080, 8.0, "cone", 55, 18], "shin_r": ["foot_r", .058, 4.0, "hinge", 0, 135]}
var sk: Skeleton3D; var sim: PhysicalBoneSimulator3D; var on := false; var bodies := {}

static func floor_body() -> StaticBody3D: ## the arena floor, for bodies and debris
	var s := StaticBody3D.new(); s.collision_layer = FLOOR; s.collision_mask = 0; var c := CollisionShape3D.new(); c.shape = WorldBoundaryShape3D.new(); s.add_child(c); var m := PhysicsMaterial.new(); m.friction = .9; m.bounce = .08; s.physics_material_override = m; return s

func setup(skel: Skeleton3D) -> Ragdoll:
	sk = skel; sim = PhysicalBoneSimulator3D.new(); sim.name = "Ragdoll"; sk.add_child(sim)
	for b in PARTS:
		var p: Array = PARTS[b]; var dir := Vector3(0, p[0], 0) if p[0] is float else sk.get_bone_rest(sk.find_bone(p[0])).origin; var n := dir.length(); var y := dir / n
		var x := Vector3.RIGHT if absf(y.x) < .8 else Vector3.BACK; x = (x - y * x.dot(y)).normalized(); var off := Transform3D(Basis(x, y, x.cross(y)), dir * .5)
		var q := PhysicalBone3D.new(); q.name = "P_" + b; q.bone_name = b; q.mass = p[2]; q.friction = .9; q.bounce = .05; q.linear_damp = .15; q.angular_damp = 2.2; q.collision_layer = LAYER; q.collision_mask = FLOOR; q.can_sleep = true
		var c := CollisionShape3D.new(); c.shape = CapsuleShape3D.new(); c.shape.radius = p[1]; c.shape.height = maxf(n + p[1] * .6, p[1] * 2.05); q.add_child(c); sim.add_child(q); q.body_offset = off
		var w := Basis(y, x.cross(y).cross(y), x.cross(y)) # cone: x runs along the limb
		if p[3] == "cone": q.joint_type = PhysicalBone3D.JOINT_TYPE_CONE; q.set("joint_constraints/swing_span", float(p[4])); q.set("joint_constraints/twist_span", float(p[5]))
		elif p[3] == "hinge": # turns about the body's left-right line
			q.joint_type = PhysicalBone3D.JOINT_TYPE_HINGE; w = Basis(y, Vector3.RIGHT.cross(y).normalized(), Vector3.RIGHT); w = w.orthonormalized(); q.set("joint_constraints/angular_limit_enabled", true); q.set("joint_constraints/angular_limit_lower", float(p[4])); q.set("joint_constraints/angular_limit_upper", float(p[5]))
		if w.determinant() < 0: w.y = -w.y
		q.joint_offset = off.affine_inverse() * Transform3D(w, Vector3.ZERO); bodies[b] = q
	sim.active = false; return self

func start(push: Vector3, spin: Vector3) -> void: ## leaves the current pose with the blow's speed
	if on: return
	on = true; sim.active = true; sim.physical_bones_start_simulation()
	var c: Vector3 = bodies.hips.global_position
	for b in bodies: var q: PhysicalBone3D = bodies[b]; q.linear_velocity = push + spin.cross(q.global_position - c); q.angular_velocity = spin

func stop() -> void:
	if not on: return
	on = false; sim.physical_bones_stop_simulation(); sim.active = false
