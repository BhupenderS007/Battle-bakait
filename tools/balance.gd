extends SceneTree
## Win rates from computer-vs-computer matches, both sides. -- part=0 of=4 rounds=3
func _init(): go.call_deferred()
func go():
	var o = {"part": "0", "of": "1", "rounds": "2"}; for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var R = root.get_node("GameData").roster; var k = 0
	for s in int(o.rounds): for i in 10: for j in 10:
		if i == j: continue
		k += 1
		if k % int(o.of) != int(o.part): continue
		var m = load("res://scripts/core/fight_sim.gd").new(); m.setup([[R[i].id], [R[j].id]]); var A = load("res://scripts/core/ai.gd"); var a = A.new(2, k * 7 + 1); var b = A.new(2, k * 13 + 5); var g = 0
		while m.phase != 4 and g < 60000: m.step([a.decide(m, 0), b.decide(m, 1)]); m.take_events(); g += 1
		print("W %d %d %d %d" % [i, j, m.winner, g])
	quit()
