class_name FightSim
extends RefCounted
## Whole match as plain data stepped at 60 Hz. No nodes, so the same code runs in
## local play, on the online server and in headless tests.

enum In {LEFT=1, RIGHT=2, UP=4, DOWN=8, LIGHT=16, HEAVY=32, BLOCK=64, JUMP=128, DODGE=256, CROUCH=512, THROW=1024, P1=2048, P2=4096}
enum St {IDLE, WALK, CROUCH, JUMP, ATTACK, POWER, BLOCK, BLOCKSTUN, HITSTUN, AIRHIT, DOWN, GETUP, DODGE, DIZZY, KO, WIN, THROWN}
enum Ph {INTRO, COUNTDOWN, FIGHT, ROUND_END, MATCH_END}
const FREE := [St.IDLE, St.WALK, St.CROUCH, St.BLOCK]
const PRESS := In.LIGHT | In.HEAVY | In.JUMP | In.DODGE | In.THROW | In.P1 | In.P2
const DT := 1.0 / 60.0

class Fighter:
	var id := ""; var team := 0; var slot := 0
	var p := Vector2.ZERO; var y := 0.0; var v := Vector2.ZERO; var vy := 0.0
	var face := Vector2.RIGHT
	var st := 0; var f := 0; var dur := 0 ## state, frame in state, stun length
	var hp := 100.0; var hp_max := 100.0; var meter := 0.0
	var move := ""; var pw := -1 ## current move key / power index
	var hit_ids := {}; var hit_ok := false; var hits_done := 0
	var cd := [0, 0]; var dodge_cd := 0; var slow := 0; var armor := 0; var invuln := 0
	var combo := 0; var combo_dmg := 0.0; var juggle := 0; var stun_guard := 0
	var prev := 0; var buf := 0; var buf_t := 0; var target := -1; var held := 0
	var dealt := 0.0; var guard_low := false
	var spd := 1.0; var pwr := 1.0

var B: Dictionary; var moves: Dictionary; var powers: Dictionary
var fs: Array[Fighter] = []
var shots: Array = [] ## {o, p, y, v, vy, t, pw, k}
var phase := Ph.INTRO; var pf := 0
var round_no := 1; var score := [0, 0]; var time := 0.0
var winner := -1; var round_winner := -1; var featured := -1
var events: Array = []
var frame := 0; var next_shot := 1

## teams: [[char_id,...],[char_id,...]]. Returns "" or the reason the match is not allowed.
func setup(teams: Array) -> String:
	var err := GameData.validate_teams(teams)
	if err != "": return err
	B = GameData.balance; moves = GameData.moves; powers = GameData.powers
	fs.clear()
	for t in 2:
		for i in teams[t].size():
			var r := GameData.fighter(teams[t][i]); var x := Fighter.new()
			x.id = r.id; x.team = t; x.slot = i; x.spd = r.stats.speed; x.pwr = r.stats.power
			x.hp_max = roundf(float(B.health) * r.stats.health); x.meter = B.meter_start
			fs.append(x)
	_reset_round(); phase = Ph.INTRO; pf = 0
	_ev("intro")
	return ""

func _reset_round() -> void:
	shots.clear(); time = B.round_seconds; round_winner = -1
	for x in fs:
		var n := team_size(x.team)
		x.p = Vector2(-1.7 if x.team == 0 else 1.7, 0.0 if n == 1 else (-0.8 if x.slot == 0 else 0.9))
		if n > 1 and x.slot == 1: x.p.x *= 1.35
		x.y = 0; x.v = Vector2.ZERO; x.vy = 0; x.hp = x.hp_max; x.face = Vector2(1 if x.team == 0 else -1, 0)
		x.st = St.IDLE; x.f = 0; x.cd = [0, 0]; x.slow = 0; x.armor = 0; x.invuln = 0; x.dodge_cd = 0
		x.combo = 0; x.combo_dmg = 0; x.juggle = 0; x.buf_t = 0; x.target = -1; x.move = ""; x.pw = -1; x.stun_guard = 0

func team_size(t: int) -> int:
	var n := 0
	for x in fs: if x.team == t: n += 1
	return n

func _ev(t: String, d := {}) -> void:
	d["t"] = t; events.append(d)

func take_events() -> Array:
	var e := events; events = []; return e

func _state(x: Fighter, s: int, d := 0) -> void:
	x.st = s; x.f = 0; x.dur = d
	if s != St.ATTACK and s != St.POWER: x.move = ""; x.pw = -1; x.armor = 0

func alive(t: int) -> int:
	var n := 0
	for x in fs: if x.team == t and x.hp > 0: n += 1
	return n

# ---------------------------------------------------------------- main step
func step(inputs: Array) -> void:
	frame += 1; pf += 1
	match phase:
		Ph.INTRO:
			var any := 0
			for i in inputs: any |= int(i) & PRESS
			if pf >= int(B.intro_frames) * (1 if round_no == 1 else 0) or (pf > 40 and any):
				phase = Ph.COUNTDOWN; pf = 0; _ev("round", {"n": round_no})
			_idle_all()
		Ph.COUNTDOWN:
			_idle_all()
			if pf == int(B.countdown_frames) - 30: _ev("fight")
			if pf >= int(B.countdown_frames): phase = Ph.FIGHT; pf = 0
		Ph.FIGHT:
			_simulate(inputs); time = maxf(0, time - DT); _check_round()
		Ph.ROUND_END:
			_simulate([])
			if pf >= int(B.round_end_frames):
				if winner >= 0: phase = Ph.MATCH_END; pf = 0; _ev("match_end", {"team": winner, "f": featured})
				else: round_no += 1; _reset_round(); phase = Ph.COUNTDOWN; pf = 0; _ev("round", {"n": round_no})
		Ph.MATCH_END: pass

func _idle_all() -> void:
	for x in fs: x.f += 1

func _check_round() -> void:
	var a := alive(0); var b := alive(1); var w := -1; var why := "ko"
	if a > 0 and b > 0:
		if time > 0: return
		why = "time"
		var ha := _team_hp(0); var hb := _team_hp(1)
		w = -1 if is_equal_approx(ha, hb) else (0 if ha > hb else 1)
	elif a > 0: w = 0
	elif b > 0: w = 1
	round_winner = w
	if w >= 0: score[w] += 1
	phase = Ph.ROUND_END; pf = 0
	if score[0] >= int(B.rounds_to_win) or score[1] >= int(B.rounds_to_win) or round_no >= int(B.max_rounds):
		if score[0] == score[1]: winner = 0 if _team_dealt(0) >= _team_dealt(1) else 1
		else: winner = 0 if score[0] > score[1] else 1
		featured = _pick_featured(winner)
	for x in fs:
		if x.team == w and x.hp > 0 and x.st in FREE: _state(x, St.WIN)
	_ev("round_end", {"team": w, "why": why, "final": winner >= 0})

func _team_hp(t: int) -> float:
	var s := 0.0; var m := 0.0
	for x in fs: if x.team == t: s += maxf(0, x.hp); m += x.hp_max
	return s / m
func _team_dealt(t: int) -> float:
	var s := 0.0
	for x in fs: if x.team == t: s += x.dealt
	return s
## 2v2 rule: the winning team's fighter with the most damage over the match sits on the chair; a tie goes to slot 1.
func _pick_featured(t: int) -> int:
	var best := -1
	for i in fs.size():
		if fs[i].team == t and (best < 0 or fs[i].dealt > fs[best].dealt): best = i
	return best

func _simulate(inputs: Array) -> void:
	for i in fs.size(): _retarget(i)
	for i in fs.size(): _control(i, int(inputs[i]) if i < inputs.size() else 0)
	for i in fs.size(): _advance(i)
	_shots()
	_separate()

func _retarget(i: int) -> void:
	var x := fs[i]; var best := -1; var bd := 1e9
	for j in fs.size():
		if fs[j].team == x.team or fs[j].hp <= 0: continue
		var d: float = x.p.distance_to(fs[j].p) - (0.8 if j == x.target else 0.0)
		if d < bd: bd = d; best = j
	x.target = best
	if best >= 0 and x.st in FREE and x.y <= 0:
		var d2: Vector2 = fs[best].p - x.p
		if d2.length() > 0.05: x.face = d2.normalized()

func can_power(x: Fighter, k: int) -> bool:
	var q: Dictionary = powers[x.id][k]
	return x.cd[k] <= 0 and x.meter >= q.cost and x.y <= 0

func _control(i: int, inp: int) -> void:
	var x := fs[i]
	var pressed := inp & ~x.prev & PRESS
	x.prev = inp; x.held = inp
	if pressed: x.buf = pressed; x.buf_t = int(B.input_buffer)
	elif x.buf_t > 0: x.buf_t -= 1
	if x.hp <= 0: return
	var want := x.buf if x.buf_t > 0 else 0
	var dir := Vector2(float(bool(inp & In.RIGHT)) - float(bool(inp & In.LEFT)), float(bool(inp & In.DOWN)) - float(bool(inp & In.UP)))
	if x.st in FREE:
		if want and _start(x, want, inp, dir): x.buf_t = 0; return
		if inp & In.BLOCK:
			x.guard_low = bool(inp & In.CROUCH)
			if x.st != St.BLOCK: _state(x, St.BLOCK)
			x.v = Vector2.ZERO
		elif inp & In.CROUCH:
			if x.st != St.CROUCH: _state(x, St.CROUCH)
			x.v = Vector2.ZERO
		elif dir != Vector2.ZERO:
			var fwd := dir.x * signf(x.face.x) > 0
			var s := x.spd * (0.55 if x.slow > 0 else 1.0)
			x.v = Vector2(dir.x * (B.walk_speed if fwd else B.back_speed), dir.y * B.depth_speed) * s
			if x.st != St.WALK: _state(x, St.WALK)
		else:
			x.v = Vector2.ZERO
			if x.st != St.IDLE: _state(x, St.IDLE)
	elif x.st == St.JUMP and want & (In.LIGHT | In.HEAVY) and x.move == "":
		x.move = "air"; x.hit_ids = {}; x.hit_ok = false; x.dur = x.f; x.buf_t = 0; _ev("swing", {"i": i, "m": "air"})
	elif x.st == St.ATTACK and x.hit_ok and want and x.y <= 0:
		var c: Array = moves[x.move].cancel
		for k in 2:
			if want & (In.P1 << k) and ("p%d" % (k + 1)) in c and can_power(x, k): _power(x, k); x.buf_t = 0; return
		var nx := _move_for(x, want, inp)
		if nx != "" and nx in c: _attack(x, nx); x.buf_t = 0

func _move_for(x: Fighter, w: int, inp: int) -> String:
	if w & In.HEAVY: return "uppercut" if inp & In.CROUCH else "heavy"
	if w & In.LIGHT:
		if inp & In.CROUCH: return "low"
		if x.st == St.ATTACK: return {"light1": "light2", "light2": "light3"}.get(x.move, "")
		return "light1"
	return ""

func _start(x: Fighter, w: int, inp: int, dir: Vector2) -> bool:
	for k in 2:
		if w & (In.P1 << k):
			if can_power(x, k): _power(x, k); return true
			_ev("deny", {"i": fs.find(x), "k": k}); x.buf_t = 0; return false
	if w & In.THROW: _attack(x, "throw"); return true
	if w & (In.LIGHT | In.HEAVY): _attack(x, _move_for(x, w, inp)); return true
	if w & In.DODGE and x.dodge_cd <= 0:
		_state(x, St.DODGE); x.dodge_cd = int(B.dodge_cooldown) + int(B.dodge_frames)
		x.v = (dir.normalized() if dir != Vector2.ZERO else -x.face) * B.dodge_speed; _ev("dodge", {"i": fs.find(x)}); return true
	if w & In.JUMP:
		_state(x, St.JUMP); x.vy = B.jump_speed; x.y = 0.01; x.v = Vector2(dir.x * B.jump_forward, dir.y * 1.4) * x.spd; _ev("jump", {"i": fs.find(x)}); return true
	return false

func _attack(x: Fighter, m: String) -> void:
	_state(x, St.ATTACK); x.move = m; x.pw = -1; x.hit_ids = {}; x.hit_ok = false; x.v = Vector2.ZERO
	if x.target >= 0:
		var d: Vector2 = fs[x.target].p - x.p
		if d.length() > 0.05: x.face = d.normalized()
	_ev("swing", {"i": fs.find(x), "m": m})

func _power(x: Fighter, k: int) -> void:
	var q: Dictionary = powers[x.id][k]
	_state(x, St.POWER); x.pw = k; x.move = ""; x.meter -= q.cost; x.cd[k] = int(q.cooldown); x.hit_ids = {}; x.hits_done = 0; x.hit_ok = false
	x.armor = int(q.get("armor", 0)); x.v = Vector2.ZERO
	if x.target >= 0: x.face = (fs[x.target].p - x.p).normalized() if x.p.distance_to(fs[x.target].p) > .05 else x.face
	_ev("power", {"i": fs.find(x), "k": k})

# ---------------------------------------------------------------- per fighter tick
func _advance(i: int) -> void:
	var x := fs[i]; x.f += 1
	for k in 2: x.cd[k] = maxi(0, x.cd[k] - 1)
	x.dodge_cd = maxi(0, x.dodge_cd - 1); x.slow = maxi(0, x.slow - 1); x.invuln = maxi(0, x.invuln - 1); x.stun_guard = maxi(0, x.stun_guard - 1)
	match x.st:
		St.ATTACK:
			var m: Dictionary = moves[x.move]
			x.v = x.face * (m.step if x.f <= int(m.startup) else 0.0)
			if x.f > int(m.startup) and x.f <= int(m.startup) + int(m.active): _melee(i, m, "")
			if x.f >= int(m.startup) + int(m.active) + int(m.recovery): _state(x, St.IDLE)
		St.POWER: _power_tick(i)
		St.JUMP:
			if x.move == "air":
				var m: Dictionary = moves.air; var a := x.f - x.dur
				if a > int(m.startup) and a <= int(m.startup) + int(m.active): _melee(i, m, "")
		St.BLOCKSTUN:
			x.v *= 0.86
			if x.f >= x.dur: _state(x, St.BLOCK if x.held & In.BLOCK else St.IDLE) # keep guard up through multi-hit strings
		St.HITSTUN:
			x.v *= 0.88
			if x.f >= x.dur: _recover(x)
		St.DIZZY:
			x.v = Vector2.ZERO
			if x.f >= x.dur: _recover(x)
		St.THROWN:
			x.v = Vector2.ZERO
			if x.f >= x.dur: _state(x, St.AIRHIT); x.vy = 4.0; x.y = 0.3
		St.DOWN:
			x.v *= 0.85
			if x.f >= int(B.knockdown_frames): _state(x, St.GETUP); x.combo = 0; x.combo_dmg = 0; x.juggle = 0
		St.GETUP:
			x.v = Vector2.ZERO
			if x.f >= int(B.getup_frames): _state(x, St.IDLE); x.invuln = int(B.getup_invuln)
		St.DODGE:
			x.v *= 0.95
			if x.f >= int(B.dodge_frames): _state(x, St.IDLE); x.v = Vector2.ZERO
		St.KO: x.v *= 0.88
	x.p += x.v * DT
	if x.y > 0 or x.vy > 0:
		x.vy -= B.gravity * DT; x.y += x.vy * DT
		if x.y <= 0:
			x.y = 0; x.vy = 0
			if x.st == St.AIRHIT: _state(x, St.DOWN if x.hp > 0 else St.KO); x.f = 0 if x.hp > 0 else 20; _ev("land", {"i": i, "hard": true})
			elif x.st == St.JUMP: _state(x, St.IDLE); _ev("land", {"i": i, "hard": false})
	elif x.st == St.AIRHIT: _state(x, St.DOWN if x.hp > 0 else St.KO)
	x.p = Vector2(clampf(x.p.x, -B.arena_x, B.arena_x), clampf(x.p.y, -B.arena_z, B.arena_z))

func _recover(x: Fighter) -> void:
	_state(x, St.IDLE); x.combo = 0; x.combo_dmg = 0; x.juggle = 0

func _power_tick(i: int) -> void:
	var x := fs[i]; var q: Dictionary = powers[x.id][x.pw]; var s := int(q.startup); var e := s + int(q.active); var a := x.f - s
	x.v = Vector2.ZERO
	if x.f == s: _ev("active", {"i": i, "k": x.pw})
	if a >= 0 and x.f < e:
		match q.type:
			"melee": if a > 0: _melee(i, q, "")
			"projectile":
				if a % int(q.gap) == 0 and a / int(q.gap) < int(q.count): _spawn(i, a / int(q.gap))
			"dash":
				x.v = x.face * q.speed
				var n := int(q.get("hits", 1))
				if n == 1 and x.hit_ok: x.v *= 0.25
				_multi(i, q, a, n)
			"aoe":
				x.v = x.face * q.get("move", 0.0); _multi(i, q, a, int(q.get("hits", 1)))
			"stance":
				if a == int(q.active) - 10:
					x.hp = minf(x.hp_max, x.hp + q.get("heal", 0)); x.hit_ids = {}; _ev("burst", {"i": i, "k": x.pw})
				if a > int(q.active) - 10: _area(i, q, false)
	if x.f >= e + int(q.recovery): _state(x, St.IDLE)

func _multi(i: int, q: Dictionary, a: int, n: int) -> void:
	var g := int(q.get("hit_gap", 999)); var k := a / g
	if a % g == 0 and k < n and k > 0: fs[i].hit_ids = {}
	if k < n: _area(i, q, k == n - 1 and q.has("final_launch"))

func _area(i: int, q: Dictionary, final: bool) -> void:
	for j in fs.size():
		if not _foe(i, j) or fs[i].hit_ids.has(j): continue
		var d := fs[i].p.distance_to(fs[j].p) - 0.3
		if d > q.radius or fs[j].y > (0.25 if q.get("ground_only", false) else 1.6): continue
		fs[i].hit_ids[j] = true; _hit(i, j, q, q.get("final_launch", 0.0) if final else q.get("launch", 0.0), "mid")

func _foe(i: int, j: int) -> bool:
	return i != j and fs[j].hp > 0 and (fs[j].team != fs[i].team or bool(B.friendly_fire))

func _melee(i: int, m: Dictionary, _k: String) -> void:
	var x := fs[i]; var side := Vector2(-x.face.y, x.face.x)
	for j in fs.size():
		if not _foe(i, j) or x.hit_ids.has(j): continue
		var t := fs[j]; var d := t.p - x.p; var fw := d.dot(x.face); var lat := absf(d.dot(side))
		if fw < -0.2 or fw - 0.3 > m.reach or lat - 0.3 > m.width: continue
		if absf(t.y - x.y) > 1.35: continue
		var h: String = m.get("height", "mid")
		if h == "high" and (t.st == St.CROUCH or (t.st == St.BLOCK and t.guard_low)): continue
		if h == "low" and t.y > 0.2: continue
		if h == "throw":
			if t.y > 0 or not (t.st in FREE or t.st == St.ATTACK): continue
			if t.st == St.ATTACK and t.move == "throw" and t.f <= int(m.startup) + int(m.active):
				_state(t, St.BLOCKSTUN, 20); _state(x, St.BLOCKSTUN, 20); t.v = x.face * 3; x.v = -x.face * 3; _ev("tech", {"i": i, "j": j}); return
		x.hit_ids[j] = true; _hit(i, j, m, m.get("launch", 0.0), h)
		if x.st != St.ATTACK and x.st != St.POWER and x.st != St.JUMP: return

func _spawn(i: int, n: int) -> void:
	var x := fs[i]; var q: Dictionary = powers[x.id][x.pw]
	var ang: float = q.get("spread", 0.0) * (fposmod(n * 0.618, 1.0) - 0.5) * 2.0
	var arc := float(q.get("arc", 0)); var sp: float = q.speed; var y0 := 1.25 if q.get("high", false) else 1.0
	if q.has("splash") and x.target >= 0: # lobbed shots are aimed at where the target stands now
		var t := (arc + sqrt(arc * arc + 2 * 9.0 * y0)) / 9.0; sp = clampf(x.p.distance_to(fs[x.target].p) / t, 1.5, 9.0)
	shots.append({"id": next_shot, "o": i, "k": x.pw, "p": x.p + x.face * 0.5, "y": y0, "v": x.face.rotated(ang) * sp, "vy": arc, "t": 0, "n": n})
	next_shot += 1; _ev("shot", {"i": i, "k": x.pw, "n": n})

func _shots() -> void:
	var keep := []
	for s in shots:
		var q: Dictionary = powers[fs[s.o].id][s.k]; s.t += 1; s.p += s.v * DT
		if q.get("arc", 0) > 0: s.vy -= 9.0 * DT; s.y += s.vy * DT
		var dead: bool = s.t > int(q.life) or absf(s.p.x) > B.arena_x + 1.5; var boom := false
		for j in fs.size():
			if dead or not _foe(s.o, j) or fs[j].st in [St.DOWN, St.GETUP]: continue
			var t := fs[j]
			if s.p.distance_to(t.p) < q.size + 0.32 and s.y > t.y - 0.1 and s.y < t.y + 1.75 - (0.65 if t.st == St.CROUCH or (t.st == St.BLOCK and t.guard_low) else 0.0):
				if t.st == St.DODGE and _dodging(t): continue
				dead = true; boom = true
				if not q.has("splash"): _hit(s.o, j, q, q.get("launch", 0.0), "mid", s.v.normalized())
		if s.y <= 0.05 and q.get("arc", 0) > 0: dead = true; boom = true
		if dead:
			_ev("pop", {"o": s.o, "k": s.k, "x": s.p.x, "z": s.p.y, "y": maxf(s.y, 0.05), "boom": boom})
			if q.has("splash") and boom:
				for j in fs.size():
					if _foe(s.o, j) and s.p.distance_to(fs[j].p) < q.splash + 0.3 and fs[j].y < 1.4: _hit(s.o, j, q, 0.0, "mid", (fs[j].p - s.p).normalized() if fs[j].p != s.p else fs[s.o].face)
		else: keep.append(s)
	shots = keep

func _dodging(t: Fighter) -> bool:
	return t.st == St.DODGE and t.f >= int(B.dodge_invuln[0]) and t.f <= int(B.dodge_invuln[1])

# ---------------------------------------------------------------- hit resolution
func _hit(i: int, j: int, m: Dictionary, launch: float, height: String, dir := Vector2.ZERO) -> void:
	var x := fs[i]; var t := fs[j]
	if t.hp <= 0 or t.invuln > 0 or _dodging(t) or t.st in [St.DOWN, St.GETUP, St.KO, St.THROWN]: return
	if dir == Vector2.ZERO: dir = x.face
	if t.st == St.AIRHIT and t.juggle >= int(B.max_juggle): return
	var pwr: float = m.damage * x.pwr
	if height == "throw":
		_state(t, St.THROWN, 24); x.hit_ok = true; t.face = -x.face; t.p = x.p + x.face * 0.75
		t.v = Vector2.ZERO; _damage(i, j, pwr, m); _ev("throw", {"i": i, "j": j}); return
	var guarding: bool = (t.st == St.BLOCK or t.st == St.BLOCKSTUN) and (-dir).dot(t.face) > -0.2 and not m.get("unblockable", false)
	if guarding and height == "low" and not t.guard_low: guarding = false
	x.hit_ok = true
	if guarding:
		_state(t, St.BLOCKSTUN, int(m.blockstun)); t.v = dir * m.push * 0.8; t.meter = minf(B.meter_max, t.meter + 2)
		if x.pw >= 0 and x.st == St.POWER:
			var chip: float = minf(pwr * B.chip, maxf(0, t.hp - 1)); t.hp -= chip; x.dealt += chip
			if powers[x.id][x.pw].get("type") == "dash": x.v = Vector2.ZERO; x.f = maxi(x.f, int(powers[x.id][x.pw].startup) + int(powers[x.id][x.pw].active))
		x.meter = minf(B.meter_max, x.meter + m.get("meter", 0) * 0.5)
		_ev("block", {"i": i, "j": j}); return
	if t.armor > 0:
		t.armor -= 1; _damage(i, j, pwr * 0.5, m); _ev("armor", {"i": i, "j": j})
		if t.hp <= 0: _ko(t, dir)
		return
	t.combo += 1
	var sc := maxf(B.scale_min, 1.0 - B.scale_per_hit * (t.combo - 1))
	var stun := int(maxf(8.0, m.hitstun * maxf(0.4, 1.0 - B.stun_decay * (t.combo - 1))))
	var counter: bool = t.st in [St.ATTACK, St.POWER]
	_damage(i, j, pwr * sc * (1.15 if counter else 1.0), m)
	t.v = dir * m.push
	if m.has("pull"): t.p = x.p + dir * maxf(0.8, minf(m.pull, x.p.distance_to(t.p))); t.v = Vector2.ZERO
	if m.has("slow"): t.slow = int(m.slow)
	if m.has("steal"): var s: float = minf(t.meter, m.steal); t.meter -= s; x.meter = minf(B.meter_max, x.meter + s)
	_ev("hit", {"i": i, "j": j, "d": roundi(pwr * sc), "c": t.combo, "big": launch > 0 or m.damage >= 12, "s": m.get("sfx", "hit_heavy") if m.has("reach") and m.has("cancel") else "hit_heavy", "ctr": counter, "h": height})
	t.face = -dir
	if t.hp <= 0: _ko(t, dir); return
	var air := t.y > 0.05 or t.st == St.AIRHIT
	if launch > 0 or air or t.combo >= int(B.max_combo):
		if air: t.juggle += 1
		_state(t, St.AIRHIT); t.vy = maxf(launch, 3.2) * (1.0 if t.juggle == 0 else 0.62); t.y = maxf(t.y, 0.02)
	elif m.has("stun") and t.stun_guard <= 0: _state(t, St.DIZZY, int(m.stun)); t.stun_guard = 480; _ev("dizzy", {"i": j})
	else: _state(t, St.HITSTUN, stun)

func _damage(i: int, j: int, d: float, m: Dictionary) -> void:
	var x := fs[i]; var t := fs[j]
	if phase != Ph.FIGHT: return
	d = minf(d, t.hp); t.hp -= d; x.dealt += d; t.combo_dmg += d
	if t.hp < 0.5: t.hp = 0
	x.meter = minf(B.meter_max, x.meter + m.get("meter", 0)); t.meter = minf(B.meter_max, t.meter + B.meter_on_hit_taken)

func _ko(t: Fighter, dir: Vector2) -> void:
	_state(t, St.AIRHIT); t.vy = 5.0; t.y = 0.05; t.v = dir * 3.2; _ev("ko", {"i": fs.find(t)})

func _separate() -> void:
	for i in fs.size():
		var a := fs[i]
		if a.st == St.THROWN and a.f == a.dur - 1 and a.hp <= 0: pass
		for j in range(i + 1, fs.size()):
			var b := fs[j]
			if a.y > 1.0 or b.y > 1.0 or a.st in [St.DOWN, St.KO] or b.st in [St.DOWN, St.KO] or a.hp <= 0 or b.hp <= 0: continue
			var d := b.p - a.p; var r: float = B.body_radius * (2.0 if a.team != b.team else 1.5); var l := d.length()
			if l < r:
				var n := d / l if l > 0.001 else Vector2(1 if a.team == 0 else -1, 0)
				a.p -= n * (r - l) * 0.5; b.p += n * (r - l) * 0.5
	for x in fs: x.p = Vector2(clampf(x.p.x, -B.arena_x, B.arena_x), clampf(x.p.y, -B.arena_z, B.arena_z))

# ---------------------------------------------------------------- network snapshot
const KEYS := ["p", "y", "v", "face", "st", "f", "dur", "hp", "meter", "move", "pw", "cd", "slow", "armor", "combo", "combo_dmg", "guard_low", "dealt", "vy", "target", "hit_ok"]
func snapshot() -> Dictionary:
	var a := []
	for x in fs:
		var r := []
		for k in KEYS: r.append(x.get(k).duplicate() if k == "cd" else x.get(k))
		a.append(r)
	return {"n": frame, "ph": phase, "pf": pf, "r": round_no, "s": score.duplicate(), "t": time, "w": winner, "rw": round_winner, "ft": featured, "f": a, "sh": shots.duplicate(true)}

func apply_snapshot(d: Dictionary) -> void:
	frame = d.n; phase = d.ph; pf = d.pf; round_no = d.r; score = d.s; time = d.t; winner = d.w; round_winner = d.rw; featured = d.ft; shots = d.sh
	for i in mini(fs.size(), d.f.size()):
		for k in KEYS.size(): fs[i].set(KEYS[k], d.f[i][k])
