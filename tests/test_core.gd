extends SceneTree
## Headless rules tests: godot --headless --path . -s tests/test_core.gd
var fails := 0; var n := 0
var GD
const I := {LEFT=1, RIGHT=2, UP=4, DOWN=8, LIGHT=16, HEAVY=32, BLOCK=64, JUMP=128, DODGE=256, CROUCH=512, THROW=1024, P1=2048, P2=4096}
func ok(c: bool, m: String) -> void:
	n += 1
	if not c: fails += 1; print("  FAIL ", m)
var Sim; var AI
func _initialize() -> void:
	await process_frame
	GD = root.get_node("GameData"); Sim = load("res://scripts/core/fight_sim.gd"); AI = load("res://scripts/core/ai.gd")
	for m in ["data", "teams", "combat", "powers", "edge", "matches"]:
		var f := fails; var done = call("t_" + m); ok(done == true, m + " crashed before finishing"); print(m, ": ", "ok" if fails == f else "FAILED")
	print("%d checks, %d failures" % [n, fails]); quit(1 if fails else 0)
func duel(a := "CHAR_01", b := "CHAR_05", gap := 0.9):
	var s = Sim.new(); s.setup([[a], [b]]); s.phase = 2; s.take_events()
	s.fs[0].p = Vector2(-gap / 2, 0); s.fs[1].p = Vector2(gap / 2, 0); return s
func run(s, k: int, a := 0, b := 0) -> void:
	for i in k: s.step([a if i == 0 or a < 16 or a in [64, 512, 576] else 0, b if i == 0 or b < 16 or b in [64, 512, 576] else 0])
func t_data() -> bool:
	ok(GD.roster.size() == 10, "ten fighters")
	var names := {"CHAR_01":"Arvind Kejriwal","CHAR_02":"Mamata Banerjee","CHAR_03":"Narendra Modi","CHAR_04":"Rahul Gandhi","CHAR_05":"Amit Shah","CHAR_06":"Yogi Adityanath","CHAR_07":"Lalu Prasad Yadav","CHAR_08":"Rekha Gupta","CHAR_09":"Nirmala Sitharaman","CHAR_10":"Shashi Tharoor"}
	var ids := {}; var i := 0
	for r in GD.roster:
		i += 1; ok(r.id == "CHAR_%02d" % i and names[r.id] == r.name, "id/name " + r.id)
		ok(GD.powers[r.id].size() == 2, "exactly two powers " + r.id)
		for p in GD.powers[r.id]:
			ok(not ids.has(p.id), "unique power " + p.id); ids[p.id] = 1
			for k in ["name","latin","desc","counter","type","startup","active","recovery","damage","cost","cooldown","anim","fx","sfx"]: ok(p.has(k), p.id + " has " + k)
			ok(p.cooldown > 0 and p.cost >= 30 and p.damage * p.get("hits", p.get("count", 1)) <= 30, p.id + " balance limits")
			ok(ResourceLoader.exists("res://assets/audio/sfx/%s.ogg" % p.sfx), p.id + " sfx")
		for k in ["body", "face_neutral", "face_angry", "face_happy", "face_hurt", "portrait"]: ok(ResourceLoader.exists("res://assets/characters/%s/%s.webp" % [r.id, k]), r.id + k)
		for k in ["intro_", "win_", "chant_"]: ok(ResourceLoader.exists("res://assets/audio/voice/%s%s.ogg" % [k, r.id]), "voice " + k + r.id)
	ok(ids.size() == 20, "twenty powers")
	return true
func t_teams() -> bool:
	ok(GD.validate_teams([["CHAR_01"], ["CHAR_02"]]) == "", "1v1"); ok(GD.validate_teams([["CHAR_01", "CHAR_02"], ["CHAR_03", "CHAR_04"]]) == "", "2v2")
	for bad in [[["CHAR_01","CHAR_02","CHAR_03"],["CHAR_04","CHAR_05","CHAR_06"]], [["CHAR_01","CHAR_02"],["CHAR_03"]], [[],["CHAR_01"]], [["CHAR_01"]], [["CHAR_01"],["CHAR_99"]], [["CHAR_01"],["CHAR_02"],["CHAR_03"]]]:
		ok(GD.validate_teams(bad) != "", "reject " + str(bad)); ok(Sim.new().setup(bad) != "", "sim rejects " + str(bad))
	GD.apply_overrides({"balance": {"max_team_size": 5}}); ok(GD.balance.max_team_size == 2 and GD.validate_teams([["CHAR_01","CHAR_02","CHAR_03"],["CHAR_04","CHAR_05","CHAR_06"]]) != "", "override cannot lift team limit"); GD.apply_overrides({})
	return true
func t_combat() -> bool:
	var s = duel(); run(s, 12, I.LIGHT); ok(s.fs[1].hp < s.fs[1].hp_max, "light hits")
	s = duel("CHAR_01", "CHAR_05", 3.5); run(s, 20, I.LIGHT); ok(s.fs[1].hp == s.fs[1].hp_max, "out of range misses")
	s = duel(); run(s, 14, I.LIGHT, I.BLOCK); ok(s.fs[1].hp == s.fs[1].hp_max and s.fs[1].st == Sim.St.BLOCKSTUN, "block stops light")
	s = duel(); run(s, 18, I.CROUCH | I.LIGHT, I.BLOCK); ok(s.fs[1].hp < s.fs[1].hp_max, "low beats standing block")
	s = duel(); run(s, 18, I.CROUCH | I.LIGHT, I.BLOCK | I.CROUCH); ok(s.fs[1].hp == s.fs[1].hp_max, "crouch block stops low")
	s = duel(); run(s, 12, I.LIGHT, I.CROUCH); ok(s.fs[1].hp == s.fs[1].hp_max, "crouch ducks high")
	s = duel(); run(s, 14, I.THROW, I.BLOCK); ok(s.fs[1].hp < s.fs[1].hp_max, "throw beats block")
	s = duel(); run(s, 80, I.HEAVY); ok(s.fs[1].st in [Sim.St.DOWN, Sim.St.GETUP, Sim.St.IDLE] and s.fs[1].hp < s.fs[1].hp_max, "heavy knocks down then recovers")
	s = duel(); s.step([I.LIGHT, I.DODGE]); run(s, 10); ok(s.fs[1].hp == s.fs[1].hp_max, "dodge evades")
	s = duel(); for i in 90: s.step([I.LIGHT if i % 6 == 0 else 0, 0])
	ok(s.fs[0].dealt >= 14, "chain combo %.1f" % s.fs[0].dealt)
	s = duel(); s.fs[1].st = Sim.St.HITSTUN; s.fs[1].dur = 40; s.step([0, I.HEAVY]); ok(s.fs[1].st == Sim.St.HITSTUN, "no attack out of hitstun")
	s = duel(); run(s, 60, I.JUMP); ok(s.fs[0].y == 0 and s.fs[0].st == Sim.St.IDLE, "jump lands")
	s = duel("CHAR_01", "CHAR_05", 12); run(s, 600, I.LEFT); ok(s.fs[0].p.x >= -s.B.arena_x - .001, "arena boundary")
	return true
func t_powers() -> bool:
	for r in GD.roster:
		for k in 2:
			var q: Dictionary = GD.powers[r.id][k]; var other := "CHAR_05" if r.id != "CHAR_05" else "CHAR_04"
			var gap: float = {"melee": 1.2, "projectile": 2.6, "dash": 1.8, "aoe": 1.2, "stance": 1.4}[q.type]
			var s = duel(r.id, other, gap); s.fs[0].meter = 100; s.fs[0].hp = 80; s.fs[1].meter = 50; var b: int = I.P1 << k
			s.step([b, 0]); ok(s.fs[0].st == Sim.St.POWER and is_equal_approx(s.fs[0].meter, 100 - q.cost), q.id + " starts and costs meter")
			for i in 160: s.step([0, 0])
			var dmg: float = s.fs[1].hp_max - s.fs[1].hp
			ok(dmg > 0 and dmg < s.fs[1].hp_max * .3, "%s damages, no auto-win (%.1f)" % [q.id, dmg]); ok(s.fs[0].st != Sim.St.POWER, q.id + " ends")
			ok(s.fs[0].cd[k] > 0, q.id + " cooldown"); s.fs[0].meter = 100; s.step([b, 0]); ok(s.fs[0].st != Sim.St.POWER, q.id + " blocked by cooldown")
			s = duel(r.id, other, gap); s.fs[0].meter = 5; s.step([b, 0]); ok(s.fs[0].st != Sim.St.POWER, q.id + " needs meter")
			if not q.get("unblockable", false):
				s = duel(r.id, other, gap); s.fs[0].meter = 100; s.step([b, 64]); for i in 160: s.step([0, 64])
				ok(s.fs[1].hp_max - s.fs[1].hp < dmg * .5, q.id + " can be blocked")
	return true
func t_edge() -> bool:
	# infinite check: hammer every button for 20 s against a passive target; no combo may exceed the cap window
	for r in GD.roster:
		var s = duel(r.id, "CHAR_05"); var worst := 0; var rng := RandomNumberGenerator.new(); rng.seed = hash(r.id); var maxd := 0.0
		for i in 1200:
			s.fs[0].meter = 100; s.fs[1].hp = s.fs[1].hp_max; s.phase = 2; s.time = 60; s.step([[16, 32, 2, 0, 2048, 4096, 528, 544][rng.randi() % 8], 0]); worst = maxi(worst, s.fs[1].combo); maxd = maxf(maxd, s.fs[1].combo_dmg)
		ok(worst <= 12 and maxd < s.fs[1].hp_max * .7, "%s combo cap (%d hits, %.0f dmg)" % [r.id, worst, maxd])
	var s = duel(); s.fs[0].hp = 5; s.fs[1].hp = 5; s.step([I.LIGHT, I.LIGHT]); for i in 30: s.step([0, 0])
	ok(s.phase != 2, "round ends on ko"); s = duel(); s.time = .01; s.fs[0].hp = 50; s.step([0, 0]); ok(s.round_winner == 1, "timeout goes to higher health")
	s = duel(); s.time = .01; s.fs[0].hp = s.fs[0].hp_max; s.step([0, 0]); ok(s.round_winner == -1 and s.score == [0, 0], "equal health is a draw")
	var a = duel(); run(a, 9, I.LIGHT); var b = Sim.new(); b.setup([["CHAR_01"], ["CHAR_05"]]); b.apply_snapshot(bytes_to_var(var_to_bytes(a.snapshot()))); ok(b.fs[1].hp == a.fs[1].hp and b.fs[0].st == a.fs[0].st, "snapshot round trip")
	return true
func t_matches() -> bool:
	var wins := {}; var len_ := 0; var cnt := 0; var ids := []
	for r in GD.roster: ids.append(r.id); wins[r.id] = 0
	for g in 60:
		var two := g >= 45; var t: Array = [[ids[g % 10]], [ids[(g + 1 + g / 10) % 10]]]
		if two: t = [[ids[g % 10], ids[(g + 3) % 10]], [ids[(g + 5) % 10], ids[(g + 8) % 10]]]
		var s = Sim.new(); ok(s.setup(t) == "", "setup"); var ais := []
		for i in s.fs.size(): ais.append(AI.new(2, g * 10 + i + 1))
		var guard := 0
		while s.phase != 4 and guard < 60 * 420:
			var inp := []; for i in s.fs.size(): inp.append(ais[i].decide(s, i))
			s.step(inp); s.take_events(); guard += 1
		ok(s.phase == 4 and s.winner >= 0 and s.fs[s.featured].team == s.winner, "match %d finishes with a real winner" % g)
		if not two: len_ += guard; cnt += 1; wins[s.fs[s.featured].id] += 1
	print("  avg 1v1 length %.0f s, wins %s" % [len_ / 60.0 / cnt, wins])
	return true
