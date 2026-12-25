class_name FightAI
extends RefCounted
## Produces the same input bits a player would. level 0 easy, 1 normal, 2 hard.
var level := 1; var rng := RandomNumberGenerator.new()
var plan := 0; var plan_t := 0; var think := 0; var seq: Array = []; var react := 0
const I := FightSim.In
const S := FightSim.St

func _init(lv := 1, seed_ := 0) -> void:
	level = lv
	if seed_: rng.seed = seed_
	else: rng.randomize()

func decide(sim: FightSim, i: int) -> int:
	if sim.phase != FightSim.Ph.FIGHT: return 0
	var x := sim.fs[i]
	if x.hp <= 0 or x.target < 0: return 0
	var t := sim.fs[x.target]; var d := x.p.distance_to(t.p); var tw := _dir(t.p - x.p); var hp := x.hp / x.hp_max
	# a queued combo keeps its own rhythm
	if seq.size() > 0:
		var a: int = seq[0]; seq.remove_at(0); return a
	# react to incoming danger
	var danger := (t.st == S.ATTACK or t.st == S.POWER) and d < 2.4
	for s in sim.shots:
		if sim.fs[s.o].team != x.team and s.p.distance_to(x.p) < 1.8: danger = true
	if danger and react <= 0 and x.st in FightSim.FREE:
		react = [40, 24, 13][level]
		if rng.randf() < [0.22, 0.5, 0.78][level]:
			var r := rng.randf()
			if r < 0.18: return I.DODGE | (I.UP if rng.randf() < 0.5 else I.DOWN)
			var low: bool = t.move == "low" or (level < 2 and rng.randf() < 0.15)
			plan = I.BLOCK | (I.CROUCH if low else 0); plan_t = 16
	react -= 1
	if plan_t > 0: plan_t -= 1; return plan
	think -= 1
	if think > 0: return plan if plan & (I.LEFT | I.RIGHT | I.UP | I.DOWN) else 0
	think = rng.randi_range([16, 9, 5][level], [34, 20, 12][level]); plan = 0
	var aggr: float = [0.38, 0.62, 0.82][level]
	if t.st in [S.DOWN, S.GETUP, S.KO]:
		plan = _dir(x.p - t.p) if d < 1.1 else 0; return plan
	for k in 2:
		if sim.can_power(x, k) and rng.randf() < [0.12, 0.3, 0.45][level]:
			var q: Dictionary = sim.powers[x.id][k]
			var rng_ok := false
			match q.type:
				"projectile": rng_ok = d > 1.6 and d < 5.5
				"melee": rng_ok = d < q.reach
				"dash": rng_ok = d < 3.2 and d > 0.9
				"aoe": rng_ok = d < q.radius
				"stance": rng_ok = hp < 0.6 and d > 1.6
			if rng_ok: return I.P1 << k
	if d > 1.35:
		var r := rng.randf()
		if r < aggr * 0.85: plan = tw
		elif r < 0.75: plan = I.UP if x.p.y > 0 else I.DOWN
		elif r < 0.8 and d < 2.8: return I.JUMP | tw
		elif r < 0.88: plan = _dir(x.p - t.p)
		return plan
	if rng.randf() > aggr: plan = _dir(x.p - t.p) if rng.randf() < 0.5 else (I.UP if rng.randf() < 0.5 else I.DOWN); return plan
	var r2 := rng.randf()
	if (t.st == S.BLOCK or t.st == S.BLOCKSTUN) and r2 < [0.15, 0.35, 0.55][level]: return I.THROW if rng.randf() < 0.6 else I.CROUCH | I.LIGHT
	if r2 < 0.5: seq = _combo([I.LIGHT, I.LIGHT, I.LIGHT] if level > 0 else [I.LIGHT, I.LIGHT])
	elif r2 < 0.66: seq = _combo([I.LIGHT, I.HEAVY])
	elif r2 < 0.78: seq = _combo([I.CROUCH | I.LIGHT])
	elif r2 < 0.88: return I.HEAVY
	elif r2 < 0.95: seq = _combo([I.CROUCH | I.HEAVY])
	else: return I.THROW
	return 0

func _combo(k: Array) -> Array:
	var o := []
	for b in k: o.append_array([b, b, 0, 0, 0, 0, 0, 0, 0])
	return o

func _dir(v: Vector2) -> int:
	var o := 0
	if absf(v.x) > 0.25: o |= I.RIGHT if v.x > 0 else I.LEFT
	if absf(v.y) > 0.35: o |= I.DOWN if v.y > 0 else I.UP
	return o
