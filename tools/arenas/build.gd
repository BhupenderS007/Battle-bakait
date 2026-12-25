extends SceneTree
## Needs a display (xvfb-run is fine): headless Godot does not keep crowd data.
## Builds assets/arenas/<id>.scn from convert.py output. -- <conv dir> [id ...]
var blob: PackedByteArray
func _init(): go.call_deferred()
func f32(r) -> PackedFloat32Array: return blob.slice(r[0], r[0] + r[1]).to_float32_array()
func v3(r) -> PackedVector3Array:
	var a = f32(r); var o = PackedVector3Array(); o.resize(a.size() / 3)
	for i in o.size(): o[i] = Vector3(a[i * 3], a[i * 3 + 1], a[i * 3 + 2])
	return o
func go():
	var a = OS.get_cmdline_user_args(); var ids = a.slice(1) if a.size() > 1 else ["akhara", "mela", "rally", "rooftop", "sansad"]
	for id in ids:
		blob = FileAccess.get_file_as_bytes(a[0] + "/" + id + ".bin"); var j = JSON.parse_string(FileAccess.get_file_as_string(a[0] + "/" + id + ".json")); var top = Node3D.new(); top.name = id; var parts = {}
		for c in j.chunks:
			var ar = []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v3(c.p); ar[Mesh.ARRAY_NORMAL] = v3(c.n); var u = f32(c.u); var uv = PackedVector2Array(); uv.resize(u.size() / 2)
			for i in uv.size(): uv[i] = Vector2(u[i * 2], u[i * 2 + 1])
			var k = f32(c.c); var cl = PackedColorArray(); cl.resize(k.size() / 3)
			for i in cl.size(): cl[i] = Color(k[i * 3], k[i * 3 + 1], k[i * 3 + 2])
			ar[Mesh.ARRAY_TEX_UV] = uv; ar[Mesh.ARRAY_COLOR] = cl; ar[Mesh.ARRAY_INDEX] = blob.slice(c.i[0], c.i[0] + c.i[1]).to_int32_array(); var m: Material = StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = maxf(.45, c.rough); m.metallic = minf(.35, c.metal); m.metallic_specular = .3
			if c.map != "": m.albedo_texture = load("res://assets/arenas/tex/" + c.map)
			if c.nrm != "":
				m.normal_enabled = true; m.normal_texture = load("res://assets/arenas/tex/" + c.nrm); m.normal_scale = .9
				var st = SurfaceTool.new(); st.create_from_arrays(ar); st.generate_tangents(); ar = st.commit_to_arrays()
			if c.basic: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			if c.cut: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = .45
			elif c.tr: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.render_priority = 1
			if c.two or c.cut: m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if not parts.has(c.node): var n = MeshInstance3D.new(); n.name = c.node; n.mesh = ArrayMesh.new(); n.position = Vector3(c.o[0], c.o[1], c.o[2]); top.add_child(n); n.owner = top; parts[c.node] = n
			if c.node == "city": m = ShaderMaterial.new(); m.shader = load("res://assets/shaders/city.gdshader")
			var ms = parts[c.node].mesh; ms.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); ms.surface_set_material(ms.get_surface_count() - 1, m)
		if j.shafts.size():
			var ar = []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v3(j.shafts[0]); var u = f32(j.shafts[1]); var uv = PackedVector2Array()
			for i in u.size() / 2: uv.append(Vector2(u[i * 2], u[i * 2 + 1]))
			ar[Mesh.ARRAY_TEX_UV] = uv; ar[Mesh.ARRAY_INDEX] = blob.slice(j.shafts[2][0], j.shafts[2][0] + j.shafts[2][1]).to_int32_array(); var n = MeshInstance3D.new(); n.name = "shafts"; n.mesh = ArrayMesh.new(); n.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); var sm = ShaderMaterial.new(); sm.shader = load("res://assets/shaders/shaft.gdshader"); n.material_override = sm; n.cast_shadow = 0; top.add_child(n); n.owner = top
		var ci = 0
		for c in j.crowd:
			var ar = []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v3(c.p); ar[Mesh.ARRAY_NORMAL] = v3(c.n); var k = f32(c.k); var uv = PackedVector2Array()
			for x in k: uv.append(Vector2(x, 0))
			ar[Mesh.ARRAY_TEX_UV] = uv; ar[Mesh.ARRAY_CUSTOM0] = f32(c.b); ar[Mesh.ARRAY_INDEX] = blob.slice(c.i[0], c.i[0] + c.i[1]).to_int32_array(); var me = ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			var mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = me; mm.instance_count = c.count; var t = f32(c.t); var ct = f32(c.ct); var cs = f32(c.cs); var order = range(int(c.count)); seed(5); order.shuffle()
			for i in int(c.count):
				var o = order[i] * 16; mm.set_instance_transform(i, Transform3D(Vector3(t[o], t[o + 1], t[o + 2]), Vector3(t[o + 4], t[o + 5], t[o + 6]), Vector3(t[o + 8], t[o + 9], t[o + 10]), Vector3(t[o + 12], t[o + 13], t[o + 14]))); var q = order[i]; mm.set_instance_color(i, Color(ct[q * 3], ct[q * 3 + 1], ct[q * 3 + 2])); mm.set_instance_custom_data(i, Color(cs[q * 4], cs[q * 4 + 1], cs[q * 4 + 2], cs[q * 4 + 3]))
			var n = MultiMeshInstance3D.new(); n.name = "crowd%d" % ci; ci += 1; n.multimesh = mm; n.cast_shadow = 0; var sh = ShaderMaterial.new(); sh.shader = load("res://assets/shaders/people.gdshader"); n.material_override = sh; top.add_child(n); n.owner = top
		for x in j.flames: var n = Marker3D.new(); n.name = "flame%d" % ci; ci += 1; n.position = Vector3(x[0], x[1], x[2]); top.add_child(n); n.owner = top
		var ps = PackedScene.new(); ps.pack(top); var p = "res://assets/arenas/%s.scn" % id; print(id, " ", ResourceSaver.save(ps, p, ResourceSaver.FLAG_COMPRESS), " ", FileAccess.get_file_as_bytes(p).size() / 1024, " KB")
	quit()
