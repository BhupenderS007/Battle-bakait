extends Node
## Autoload "Snd": every sound goes through named events, so replacing a file replaces the sound.
## Drop real recordings in as assets/audio/voice/<same name>.ogg to replace the synthetic placeholders.
signal subtitle(text: String, secs: float)
var music: AudioStreamPlayer; var voice: AudioStreamPlayer; var crowd: AudioStreamPlayer; var pool: Array[AudioStreamPlayer] = []; var cur := ""; var queue: Array = []; var last := {}
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	music = _mk("Music"); voice = _mk("Voice"); crowd = _mk("Crowd")
	for i in 12: pool.append(_mk("SFX"))
	voice.finished.connect(_next)
func _mk(b: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new(); p.bus = b; add_child(p); return p
func _st(p: String) -> AudioStream:
	return load(p) if ResourceLoader.exists(p) else null
func play_music(n: String) -> void:
	if cur == n: return
	cur = n; var s := _st("res://assets/audio/music/%s.ogg" % n)
	if s: s.loop = true; music.stream = s; music.play()
	else: music.stop()
func sfx(n: String, pitch := 1.0, vol := 0.0) -> void:
	var now := Time.get_ticks_msec()
	if now - int(last.get(n, -999)) < 35: return
	last[n] = now; var s := _st("res://assets/audio/sfx/%s.ogg" % n)
	if s == null: return
	var best := pool[0]
	for p in pool:
		if not p.playing: best = p; break
	best.stream = s; best.pitch_scale = pitch * randf_range(.95, 1.05); best.volume_db = vol; best.play()
func ambience(on: bool, vol := -8.0) -> void:
	if on:
		var s := _st("res://assets/audio/sfx/crowd_loop.ogg"); s.loop = true; crowd.stream = s; crowd.volume_db = vol; crowd.play()
	else: crowd.stop()
func cheer(n := "crowd_cheer", vol := -2.0) -> void:
	var p := pool[pool.size() - 1]; p.bus = "Crowd"; p.stream = _st("res://assets/audio/sfx/%s.ogg" % n); p.pitch_scale = 1; p.volume_db = vol; p.play()
func chant(id: String) -> float:
	var s := _st("res://assets/audio/voice/chant_%s.ogg" % id); crowd.stream = s
	if s: s.loop = true; crowd.volume_db = 1.0; crowd.play(); return s.get_length()
	return 2.0
## say("sys_fight") etc. now = cut the current line
func say(key: String, now := false) -> void:
	if now: queue.clear(); voice.stop()
	if queue.size() > 2: return
	queue.append(key)
	if not voice.playing: _next()
func _next() -> void:
	if queue.is_empty(): return
	var k: String = queue.pop_front(); var s := _st("res://assets/audio/voice/%s.ogg" % k); var t := text(k)
	if s: voice.stream = s; voice.play()
	if t != "": subtitle.emit(t, maxf(1.2, s.get_length() if s else 1.5))
	if s == null: get_tree().create_timer(.1).timeout.connect(_next)
func text(k: String) -> String:
	if k.begins_with("sys_"): return GameData.dialogue.system.get(k.substr(4), "")
	if k.begins_with("intro_"): return GameData.dialogue.intro.get(k.substr(6), "")
	if k.begins_with("win_"): return GameData.dialogue.win.get(k.substr(4), "")
	if k.begins_with("power_"): return GameData.powers[k.substr(6, 7)][int(k.substr(14)) - 1].name + "!"
	return ""
func hush() -> void: queue.clear(); voice.stop()
