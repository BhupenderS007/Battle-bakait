extends SceneTree
## Studio picture of fighters. -- out=file.png chars=CHAR_01,CHAR_02 clip=idle t=.3 yaw=25 view=full|face
func _init(): go.call_deferred()
func go():
	var o = {"out": "/tmp/s.png", "chars": "CHAR_04", "clip": "idle", "t": ".3", "yaw": "25", "view": "full", "gap": "1.0", "face": "neutral", "pose": ""}
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	root.get_node("Cfg"); load("res://scripts/view/fx.gd").quality = 2; var w = Node3D.new(); root.add_child(w); root.msaa_3d = Viewport.MSAA_4X
	var we = WorldEnvironment.new(); var e = Environment.new(); e.background_mode = 1; e.background_color = Color("0c0d10"); e.ambient_light_source = 2; e.ambient_light_color = Color("a8b0c4"); e.ambient_light_energy = .22; e.tonemap_mode = 4; e.tonemap_exposure = 1.15; e.adjustment_enabled = true; e.adjustment_saturation = 1.28; e.adjustment_contrast = 1.16; e.ssao_enabled = true; e.ssao_radius = .5; e.ssao_intensity = 2.5; we.environment = e; w.add_child(we)
	for L in [[Vector3(-34, 52, 0), "fff6ea", 1.5, true], [Vector3(-12, -122, 0), "e2e8ff", 1.3, false], [Vector3(-16, 148, 0), "ffd9b0", 1.7, false], [Vector3(-8, -30, 0), "f0ece6", .40, false]]:
		var l = DirectionalLight3D.new(); l.rotation_degrees = L[0]; l.light_color = Color(L[1]); l.light_energy = L[2]; l.shadow_enabled = L[3]; l.directional_shadow_mode = 0; l.directional_shadow_max_distance = 8; w.add_child(l)
	var g = MeshInstance3D.new(); g.mesh = PlaneMesh.new(); g.mesh.size = Vector2(40, 40); var gm = StandardMaterial3D.new(); gm.albedo_color = Color("050506"); gm.roughness = .6; gm.metallic_specular = .15; g.material_override = gm; w.add_child(g)
	var cs = o.chars.split(","); var ts = o.t.split(","); var ys = o.yaw.split(","); var cl = o.clip.split(","); var n = maxi(cs.size(), maxi(ts.size(), maxi(ys.size(), cl.size()))); var gap = float(o.gap)
	for i in n:
		var v = load("res://scripts/view/fighter_view.gd").new().setup(cs[i % cs.size()]); w.add_child(v); v.position.x = (i - (n - 1) / 2.0) * gap; v.model.rotation_degrees.y = float(ys[i % ys.size()]); v.shadow.visible = false
		v.ap.play(cl[i % cl.size()]); v.ap.seek(float(ts[i % ts.size()]), true); v.ap.advance(0); v.set_face(o.face)
		if o.pose == "hero": hero(v)
	var c = Camera3D.new(); w.add_child(c); c.fov = 6.0 if o.view == "face" else 24.0; var asp = root.size.x / float(root.size.y); var face = o.view == "face"; var hh = .42 if face else 2.05; var ww = n * gap / asp; var need = maxf(hh, ww if not face else hh); var dist = need / (2 * tan(deg_to_rad(c.fov / 2))); c.position = Vector3(0, 1.56 if face else 1.05, dist); c.look_at(Vector3(0, 1.56 if face else .93, 0)); c.current = true
	if face: # follow the head bone
		var k = w.find_children("*", "Skeleton3D", true, false)[0]; var hp = k.global_transform * k.get_bone_global_pose(k.find_bone("head")).origin; c.position = hp + Vector3(0, .13, dist); c.look_at(hp + Vector3(0, .13, 0))
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(o.out); quit()

func hero(v): ## planted, chest open, one fist up
	var k: Skeleton3D = v.sk; k.reset_bone_poses()
	var P = {"thigh_l": Vector3(-.26, .30, .13), "shin_l": Vector3(.30, 0, 0), "foot_l": Vector3(-.05, 0, -.10), "thigh_r": Vector3(.08, -.30, -.17), "shin_r": Vector3(.16, 0, 0), "foot_r": Vector3(-.2, 0, .14), "spine": Vector3(.05, .10, 0), "chest": Vector3(-.06, .12, 0), "neck": Vector3(.10, -.08, 0), "head": Vector3(.10, -.12, .03), "upper_arm_r": Vector3(.18, 0, -.30), "lower_arm_r": Vector3(-.55, 0, .12), "upper_arm_l": Vector3(-.50, 0, .16), "lower_arm_l": Vector3(-1.95, 0, -.42)}
	for b in P: k.set_bone_pose_rotation(k.find_bone(b), Quaternion.from_euler(P[b]))
	k.force_update_all_bone_transforms(); v.position.y -= minf(k.get_bone_global_pose(k.find_bone("foot_l")).origin.y, k.get_bone_global_pose(k.find_bone("foot_r")).origin.y) - .086
