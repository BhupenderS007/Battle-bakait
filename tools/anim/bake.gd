extends SceneTree
## Bakes every fighter's motion set to assets/anim/CHAR_xx.res. usage: -s res://tools/anim/bake.gd [-- CHAR_01 ...]
func _init(): go.call_deferred()
func go():
	var M = load("res://scripts/view/motion.gd"); var ids = OS.get_cmdline_user_args()
	if ids.is_empty(): for i in 10: ids.append("CHAR_%02d" % (i + 1))
	for id in ids:
		var m = load("res://assets/characters/%s/%s.glb" % [id, id]).instantiate(); var sk = m.find_children("*", "Skeleton3D", true, false)[0]
		var t = Time.get_ticks_msec(); var lib = M.build(id, sk); var p = "res://assets/anim/%s.res" % id; var e = ResourceSaver.save(lib, p, ResourceSaver.FLAG_COMPRESS)
		print(id, " ", lib.get_animation_list().size(), " clips, ", Time.get_ticks_msec() - t, " ms, ", FileAccess.get_file_as_bytes(p).size() / 1024, " KB, err ", e); m.free()
	quit()
