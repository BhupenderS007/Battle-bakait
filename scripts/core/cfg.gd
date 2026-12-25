extends Node
## Autoload "Cfg": player settings, saved to user://settings.cfg
signal changed
const PATH := "user://settings.cfg"
const ACTIONS := ["left","right","up","down","light","heavy","block","jump","dodge","crouch","throw","p1","p2"]
const LABELS := {"left":"बाएँ","right":"दाएँ","up":"अंदर","down":"बाहर","light":"हल्का वार","heavy":"भारी वार","block":"ब्लॉक","jump":"जंप","dodge":"डॉज","crouch":"झुकना","throw":"पटकनी","p1":"सुपरपावर 1","p2":"सुपरपावर 2"}
const DEF1 := {"left":KEY_A,"right":KEY_D,"up":KEY_W,"down":KEY_S,"light":KEY_J,"heavy":KEY_K,"block":KEY_L,"jump":KEY_SPACE,"dodge":KEY_SHIFT,"crouch":KEY_C,"throw":KEY_I,"p1":KEY_U,"p2":KEY_O}
const DEF2 := {"left":KEY_LEFT,"right":KEY_RIGHT,"up":KEY_UP,"down":KEY_DOWN,"light":KEY_KP_1,"heavy":KEY_KP_2,"block":KEY_KP_3,"jump":KEY_KP_0,"dodge":KEY_KP_ENTER,"crouch":KEY_KP_PERIOD,"throw":KEY_KP_6,"p1":KEY_KP_4,"p2":KEY_KP_5}
var d := {"music": .7, "sfx": .85, "voice": 1.0, "crowd": .7, "quality": 1, "title": 0, "difficulty": 1, "touch_scale": 1.0, "touch_alpha": .75, "touch": -1, "subtitles": true, "shake": true, "fullscreen": false, "name": "बकैत", "server": "127.0.0.1", "port": 24680}
var keys := [DEF1.duplicate(), DEF2.duplicate()]

func _ready() -> void:
	d.quality = 1 if OS.has_feature("mobile") else 2
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		for k in d: d[k] = c.get_value("s", k, d[k])
		for i in 2: for a in ACTIONS: keys[i][a] = c.get_value("k%d" % i, a, keys[i][a])
	for b in ["Music", "SFX", "Voice", "Crowd"]:
		if AudioServer.get_bus_index(b) < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b); AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	apply()

func put(k: String, v) -> void:
	d[k] = v; apply(); save()

func save() -> void:
	var c := ConfigFile.new()
	for k in d: c.set_value("s", k, d[k])
	for i in 2: for a in ACTIONS: c.set_value("k%d" % i, a, keys[i][a])
	c.save(PATH)

func apply() -> void:
	for p in [["Music", "music"], ["SFX", "sfx"], ["Voice", "voice"], ["Crowd", "crowd"]]:
		var i := AudioServer.get_bus_index(p[0]); AudioServer.set_bus_volume_db(i, linear_to_db(maxf(.0001, d[p[1]] * float(GameData.balance.get("audio_trim", {}).get(p[1], 1.0))))); AudioServer.set_bus_mute(i, d[p[1]] <= .001)
	Fx.quality = int(d.quality)
	if is_inside_tree():
		get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][d.quality]; get_viewport().scaling_3d_scale = [.65, .85, 1.0][d.quality] if use_touch() else [.8, 1.0, 1.0][d.quality]
	if OS.has_feature("pc") and DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if d.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN) != bool(d.fullscreen): DisplayServer.window_set_mode(want)
	changed.emit()

func use_touch() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") if int(d.touch) < 0 else int(d.touch) == 1

func title() -> String: return GameData.TITLES[int(d.title)]
func title_hi() -> String: return GameData.TITLES_HI[int(d.title)]

## input bits for one local player. dev: joypad index or -1; touch adds the on-screen pad.
func read(player: int, dev := -1, touch := 0, shared := false) -> int:
	var o := touch; var I := FightSim.In; var k: Dictionary = keys[player]
	var bits := {"left":I.LEFT,"right":I.RIGHT,"up":I.UP,"down":I.DOWN,"light":I.LIGHT,"heavy":I.HEAVY,"block":I.BLOCK,"jump":I.JUMP,"dodge":I.DODGE,"crouch":I.CROUCH,"throw":I.THROW,"p1":I.P1,"p2":I.P2}
	for a in ACTIONS:
		if Input.is_physical_key_pressed(k[a]): o |= bits[a]
	if shared: # single player: second key set also works for movement
		for a in ["left","right","up","down"]: if Input.is_physical_key_pressed(keys[1][a]): o |= bits[a]
	if dev >= 0:
		var x := Input.get_joy_axis(dev, JOY_AXIS_LEFT_X); var y := Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y)
		if x < -.4: o |= I.LEFT
		if x > .4: o |= I.RIGHT
		if y < -.5: o |= I.UP
		if y > .5: o |= I.DOWN
		for b in [[JOY_BUTTON_DPAD_LEFT, I.LEFT], [JOY_BUTTON_DPAD_RIGHT, I.RIGHT], [JOY_BUTTON_DPAD_UP, I.JUMP], [JOY_BUTTON_DPAD_DOWN, I.CROUCH], [JOY_BUTTON_X, I.LIGHT], [JOY_BUTTON_Y, I.HEAVY], [JOY_BUTTON_A, I.JUMP], [JOY_BUTTON_B, I.DODGE], [JOY_BUTTON_LEFT_SHOULDER, I.THROW], [JOY_BUTTON_RIGHT_SHOULDER, I.BLOCK]]:
			if Input.is_joy_button_pressed(dev, b[0]): o |= b[1]
		if Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_LEFT) > .5: o |= I.P1
		if Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_RIGHT) > .5: o |= I.P2
	return o
