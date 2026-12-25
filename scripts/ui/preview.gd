class_name Preview
extends SubViewportContainer
## Turning 3D model used on the selection and lobby screens. Holds one fighter at a time.
var vp := SubViewport.new(); var v: FighterView; var id := ""; var t := 0.0; var lock_pose := 0.0; var flip := false
func _init() -> void:
	stretch = true; mouse_filter = MOUSE_FILTER_IGNORE; add_child(vp); vp.transparent_bg = true; vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_2X
	var c := Camera3D.new(); c.fov = 26; vp.add_child(c); c.position = Vector3(0, 1.15, 4.3); c.rotation_degrees.x = -3; var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-35, 30, 0); vp.add_child(l); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_CLEAR_COLOR; e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color.WHITE; e.environment.ambient_light_energy = .6; vp.add_child(e)
func show_id(i: String) -> void:
	if i == id: return
	id = i
	if v: v.queue_free(); v = null
	if i != "": v = FighterView.new().setup(i); vp.add_child(v); v.play("idle", 0); t = 0
func cheer() -> void: lock_pose = 1.4
func _process(d: float) -> void:
	if v == null: return
	t += d; lock_pose = maxf(0, lock_pose - d); v.play("win" if lock_pose > 0 else "idle", .15); v.set_face("happy" if lock_pose > 0 else "neutral"); v.ap.advance(d); v.model.rotation.y = (.5 if not flip else -.5) + sin(t * .7) * .35
