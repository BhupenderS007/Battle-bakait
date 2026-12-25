class_name Motion
extends RefCounted
## Builds every fighter's animation set on that fighter's own skeleton. Only joint angles change:
## the mesh, the proportions and the face (one rigid bone) stay exactly as modelled.
## A pose is [17 local rotations, hips position, left shoulder shift, right shoulder shift].
## Goal poses use leg lengths: hipY/hipX/hipZ, lean/side/twist/hipTwist/headP/headY in degrees,
## hL hR fL fR as [x, y, z] in front of the fighter, pL pR heel lift in degrees.
const SRC := ["hips","spine","chest","neck","head","clavL","armL","foreL","handL","clavR","armR","foreR","handR","legL","shinL","footL","toeL","legR","shinR","footR","toeR"]
const SPAR := [-1,0,1,2,3,2,5,6,7,2,9,10,11,0,13,14,15,0,17,18,19]
const MAP := [0,1,2,3,4,6,7,8,10,11,12,13,14,15,17,18,19] ## source bone for each of AnimLib.BONES
const PAR := [-1,0,1,2,3,2,5,6,2,8,9,0,11,12,0,14,15]
const SWAP := [0,1,2,3,4,8,9,10,5,6,7,14,15,16,11,12,13]
const LEAD := {"hipX":.10,"hipY":.10,"hipZ":.10,"hipTwist":.12,"lean":.05,"twist":.06,"side":.05,"headP":-.05,"headY":-.05} ## hips fire first, head settles last
static var info := {}; static var data := PackedByteArray()

const STANCE := { ## hipY lean twist | hands | feet | bob rate sway
	"CHAR_01": [.90, 8, -28, [.12,1.30,.50], [-.12,1.42,.20], [.10,.30], [-.16,-.34], .018, 1.5, .020],
	"CHAR_02": [.92, 4, -40, [.05,1.56,.42], [-.02,1.25,.24], [.08,.26], [-.12,-.28], .026, 2.0, .035],
	"CHAR_03": [.93, 2, -24, [.14,1.36,.60], [-.14,1.18,.16], [.10,.30], [-.16,-.32], .012, 1.1, .012],
	"CHAR_04": [.84, 14, -38, [.20,1.40,.52], [-.27,1.36,.30], [.13,.36], [-.20,-.38], .030, 2.0, .034],
	"CHAR_05": [.86, 10, -22, [.14,1.28,.60], [-.22,1.04,.20], [.14,.32], [-.20,-.32], .010, 0.9, .012],
	"CHAR_06": [.82, 6, -30, [.10,1.42,.56], [-.22,.98,.12], [.16,.40], [-.18,-.40], .010, 1.0, .010],
	"CHAR_07": [.89, -2, -20, [.32,1.14,.40], [-.34,1.20,.28], [.14,.26], [-.18,-.28], .022, 1.3, .060],
	"CHAR_08": [.89, 2, -44, [.10,1.44,.58], [-.12,1.52,.10], [.06,.36], [-.10,-.34], .016, 1.5, .030],
	"CHAR_09": [.93, 1, -34, [.10,1.48,.50], [-.18,1.12,.18], [.08,.26], [-.12,-.28], .012, 1.1, .015],
	"CHAR_10": [.93, -1, -36, [.10,1.36,.54], [-.10,1.34,.20], [.08,.28], [-.14,-.30], .014, 1.2, .020]}
const SET := { ## which recorded move or goal pair ("@") each fighter throws
	"CHAR_01": {"jab":"jab","cross":"straight","hook":"bodyhook","kick":"round","uppercut":"upper","intro":"point","win":"argue"},
	"CHAR_02": {"jab":"straight","cross":"hook","hook":"@palm","kick":"@push","uppercut":"upper","intro":"happy2","win":"whirl"},
	"CHAR_03": {"jab":"lunge","cross":"cross","hook":"@palm","kick":"front","uppercut":"upper","intro":"bow","win":"wave"},
	"CHAR_04": {"jab":"@h_jab","cross":"@h_cross","hook":"@h_hook","kick":"@h_round","uppercut":"@h_upper","intro":"macho","win":"happy"},
	"CHAR_05": {"jab":"lunge","cross":"hook","hook":"hammer","kick":"sideR","uppercut":"@shoulder","intro":"point","win":"flex"},
	"CHAR_06": {"jab":"straight","cross":"cross","hook":"hammer","kick":"front","uppercut":"upper","intro":"macho","win":"flex"},
	"CHAR_07": {"jab":"straight","cross":"hook","hook":"hammer","kick":"crescent","uppercut":"upper","intro":"chicken","win":"mickey"},
	"CHAR_08": {"jab":"jab","cross":"straight","hook":"@palm","kick":"sideR","uppercut":"upper","intro":"happy","win":"salsa"},
	"CHAR_09": {"jab":"lunge","cross":"hook","hook":"hammer","kick":"@push","uppercut":"upper","intro":"argue","win":"point"},
	"CHAR_10": {"jab":"jab","cross":"cross","hook":"lunge","kick":"sideL","uppercut":"upper","intro":"wave","win":"bow"}}
const LIMB := {"jab":"l","cross":"r","hook":"l","straight":"r","hammer":"r","bodyhook":"l","upper":"r","lunge":"l","sideL":"L","frontL":"L","sideR":"R","round":"R","front":"R","snap":"R","crescent":"R","@palm":"r","@push":"R","@shoulder":"r","@sweep":"R","@airkick":"R","@h_jab":"l","@h_cross":"r","@h_hook":"l","@h_round":"R","@h_upper":"r","@h_sweep":"R","@h_air":"R"}
const GOAL := { ## wind-up and contact pose, or full keys [phase time, pose] for the heavy set
	"@h_jab": [[.42, {"hipY":.82,"hipZ":-.04,"twist":-14,"lean":10,"hL":[.20,1.42,.26],"hR":[-.16,1.50,.28]}], [1.0, {"hipY":.79,"hipZ":.20,"twist":-70,"hipTwist":-40,"lean":18,"side":5,"headP":-4,"hL":[.0,1.60,1.12],"hR":[-.12,1.52,.20],"fL":[.12,0,.54],"pR":34}], [1.6, {"hipY":.78,"hipZ":.23,"twist":-74,"hipTwist":-42,"lean":20,"side":5,"hL":[.0,1.59,1.14],"hR":[-.12,1.52,.20],"fL":[.12,0,.54],"pR":36}], [2.25, {"hipZ":.14,"twist":-46,"hL":[.16,1.46,.56],"fL":[.12,0,.48],"pR":22}], [3.0, {}]],
	"@h_cross": [[.48, {"hipY":.80,"hipZ":-.08,"twist":-66,"hipTwist":-44,"lean":12,"side":6,"hL":[.08,1.50,.56],"hR":[-.30,1.42,-.06],"pR":4}], [1.0, {"hipY":.74,"hipZ":.30,"twist":54,"hipTwist":46,"lean":26,"side":-8,"headP":-10,"hR":[.03,1.56,1.18],"hL":[.20,1.50,.14],"fL":[.13,0,.58],"pR":56}], [1.7, {"hipY":.72,"hipZ":.34,"twist":64,"hipTwist":52,"lean":30,"side":-10,"headP":-12,"hR":[.08,1.52,1.18],"hL":[.24,1.46,.06],"fL":[.13,0,.58],"pR":60}], [2.4, {"hipZ":.16,"twist":6,"hipTwist":4,"lean":18,"hR":[-.12,1.44,.52],"hL":[.20,1.44,.34],"fL":[.13,0,.48],"pR":28}], [3.0, {}]],
	"@h_hook": [[.55, {"hipY":.68,"hipZ":-.04,"twist":36,"hipTwist":26,"lean":24,"side":-16,"hL":[.58,1.12,.10],"hR":[-.10,1.48,.34],"pR":22}], [1.0, {"hipY":.80,"hipZ":.20,"twist":-84,"hipTwist":-58,"lean":14,"side":10,"hL":[.04,1.40,.84],"hR":[-.16,1.50,.14],"fL":[.18,0,.44],"pL":34,"pR":10}], [1.75, {"hipY":.82,"hipZ":.20,"twist":-112,"hipTwist":-74,"lean":16,"side":12,"hL":[-.42,1.44,.56],"hR":[-.18,1.48,.06],"fL":[.18,0,.44],"pL":42}], [2.4, {"hipZ":.10,"twist":-64,"hipTwist":-40,"hL":[-.02,1.42,.52],"fL":[.16,0,.40],"pL":16}], [3.0, {}]],
	"@h_round": [[.40, {"hipY":.80,"hipZ":.02,"twist":-64,"hipTwist":-48,"lean":18,"hL":[.10,1.44,.50],"hR":[-.24,1.40,.10],"fL":[.20,0,.30],"pR":30}], [.76, {"hipY":.90,"hipZ":.08,"twist":0,"hipTwist":36,"lean":4,"side":-16,"hL":[.22,1.46,.36],"hR":[-.42,1.20,.10],"fL":[.10,0,.14],"fR":[-.40,.74,.16],"pR":40,"pL":18}], [1.0, {"hipY":.94,"hipZ":.10,"twist":44,"hipTwist":86,"lean":-10,"side":-34,"headP":6,"hL":[.34,1.36,.10],"hR":[-.50,.96,-.26],"fL":[.08,0,.10],"fR":[-.02,1.16,1.02],"pR":-6,"pL":36}], [1.7, {"hipY":.94,"hipZ":.10,"twist":62,"hipTwist":112,"lean":-6,"side":-36,"headP":6,"hL":[.32,1.32,-.04],"hR":[-.46,.92,-.34],"fL":[.08,0,.10],"fR":[.34,1.10,.90],"pR":-6,"pL":38}], [2.35, {"hipY":.88,"hipZ":.10,"twist":26,"hipTwist":50,"lean":10,"side":-10,"hL":[.26,1.40,.30],"hR":[-.30,1.26,.04],"fL":[.10,0,.20],"fR":[.04,.34,.44],"pL":14}], [3.0, {}]],
	"@h_upper": [[.55, {"hipY":.54,"hipZ":.02,"twist":-64,"hipTwist":-36,"lean":34,"side":14,"headP":-16,"hL":[.16,1.28,.44],"hR":[-.32,.66,.02],"fL":[.16,0,.42],"pR":34}], [1.0, {"hipY":.96,"hipZ":.26,"twist":56,"hipTwist":50,"lean":-10,"side":-8,"headP":-8,"hL":[.30,1.10,-.04],"hR":[.0,1.76,.62],"fL":[.14,0,.46],"pR":58,"pL":14}], [1.7, {"hipY":1.02,"hipZ":.28,"twist":74,"hipTwist":62,"lean":-20,"side":-12,"headP":-18,"hL":[.36,.98,-.20],"hR":[.10,2.20,.26],"fL":[.14,0,.42],"pR":66,"pL":34}], [2.4, {"hipY":.84,"hipZ":.16,"twist":10,"hipTwist":10,"lean":6,"hL":[.24,1.30,.26],"hR":[-.10,1.60,.36],"fL":[.14,0,.42],"pR":30}], [3.0, {}]],
	"@h_sweep": [[.45, {"hipY":.56,"hipZ":-.02,"twist":-70,"hipTwist":-52,"lean":36,"hL":[.14,.86,.44],"hR":[-.34,.86,.04],"fL":[.14,0,.26],"fR":[-.34,.02,-.24],"pL":26}], [1.0, {"hipY":.42,"hipZ":-.10,"twist":26,"hipTwist":62,"lean":26,"side":-24,"headP":-14,"hL":[.50,.34,-.10],"hR":[-.44,.92,.16],"fL":[.10,0,.06],"pL":46,"fR":[.02,.07,1.10],"pR":-14}], [1.7, {"hipY":.42,"hipZ":-.08,"twist":52,"hipTwist":100,"lean":26,"side":-22,"headP":-12,"hL":[.48,.32,-.18],"hR":[-.30,.94,.30],"fL":[.10,0,.06],"pL":48,"fR":[.46,.07,.92],"pR":-12}], [2.4, {"hipY":.58,"twist":10,"hipTwist":26,"lean":30,"hL":[.26,.96,.36],"hR":[-.24,1.0,.30],"fL":[.12,0,.18],"fR":[-.04,.03,.44],"pL":20}], [3.0, {}]],
	"@h_air": [[.55, {"hipY":.94,"lean":16,"twist":-50,"hipTwist":-30,"fL":[.10,.52,.26],"fR":[-.14,.52,-.16],"hL":[.16,1.44,.46],"hR":[-.30,1.38,.02]}], [1.0, {"hipY":.96,"hipZ":-.10,"lean":-26,"hipTwist":50,"twist":26,"side":-14,"headP":16,"fR":[-.02,.70,1.06],"pR":-14,"fL":[.14,.58,-.06],"pL":34,"hL":[.38,1.28,.14],"hR":[-.46,1.04,-.22]}], [2.0, {"hipY":.96,"hipZ":-.10,"lean":-22,"hipTwist":54,"twist":30,"side":-14,"headP":14,"fR":[.0,.66,1.04],"pR":-14,"fL":[.14,.56,-.04],"pL":34,"hL":[.38,1.26,.10],"hR":[-.46,1.02,-.24]}], [3.0, {}]],
	"@palm": [{"hipY":.82,"hipZ":-.12,"twist":-62,"lean":4,"hR":[-.22,1.18,-.10],"hL":[.12,1.34,.46]}, {"hipY":.80,"hipZ":.24,"twist":30,"hipTwist":20,"lean":14,"hR":[-.02,1.40,1.02],"hL":[.22,1.10,0],"fL":[.10,0,.52],"pR":25}],
	"@shoulder": [{"hipY":.66,"twist":-40,"lean":22,"hR":[-.18,.90,.14],"hL":[.16,1.0,.36]}, {"hipY":.98,"hipZ":.30,"twist":48,"lean":-6,"side":-10,"hR":[-.05,1.62,.50],"hL":[.25,1.0,-.12],"fL":[.10,0,.50],"pR":25}],
	"@push": [{"hipY":.90,"hipZ":-.06,"twist":-10,"lean":10,"fR":[-.06,.52,.30],"hL":[.20,1.30,.40],"hR":[-.24,1.24,.20],"pL":6}, {"hipY":.94,"hipZ":.10,"lean":-16,"twist":16,"hipTwist":24,"headP":8,"fR":[-.02,.66,1.02],"pR":-16,"hL":[.30,1.16,.26],"hR":[-.38,1.10,-.08]}],
	"@sweep": [{"hipY":.62,"twist":-60,"hipTwist":-46,"lean":24,"hL":[.05,.74,.42],"hR":[-.30,.80,.10],"fL":[.12,0,.24],"fR":[-.34,.05,-.10],"pL":20}, {"hipY":.52,"twist":24,"hipTwist":46,"lean":20,"side":10,"hipZ":-.04,"hL":[.34,.70,.20],"hR":[-.40,.72,-.10],"fR":[.02,.10,1.02],"pR":-10,"fL":[.12,0,.10],"pL":32}],
	"@airkick": [{"hipY":.95,"lean":10,"fL":[.10,.45,.22],"fR":[-.08,.55,.05],"hL":[.20,1.40,.36],"hR":[-.24,1.40,.20]}, {"hipY":.95,"hipZ":-.08,"lean":-20,"hipTwist":20,"twist":14,"fR":[-.02,.62,.98],"pR":-10,"fL":[.10,.50,.02],"hL":[.30,1.30,.20],"hR":[-.36,1.20,-.10]}]}

# ---------------------------------------------------------------- recorded clips
static func _open() -> void:
	if info.size(): return
	info = JSON.parse_string(FileAccess.get_file_as_string("res://assets/anim/clips.json")).clips; data = FileAccess.get_file_as_bytes("res://assets/anim/clips.bin")

static func _frame(d: Vector3, x: Vector3) -> Quaternion:
	d = d.normalized(); x = (x - d * x.dot(d)).normalized(); return Basis(x, d, x.cross(d)).get_rotation_quaternion()

static func _q(o: int, b: int) -> Quaternion:
	var i := (o + 3 + b * 4) * 2; return Quaternion(data.decode_s16(i), data.decode_s16(i + 2), data.decode_s16(i + 4), data.decode_s16(i + 6)).normalized()

static func leg(sk: Skeleton3D) -> float: return sk.get_bone_rest(sk.find_bone("shin_l")).origin.length() + sk.get_bone_rest(sk.find_bone("foot_l")).origin.length()
static func rest(sk: Skeleton3D) -> Array: return AnimLib.BONES.map(func(b): return sk.get_bone_rest(sk.find_bone(b)).origin)

static func clip(sk: Skeleton3D, name: String, fr: float, travel := 0.0) -> Array:
	_open(); var c: Dictionary = info[name]; var n := int(c.n)
	if c.has("loop"): fr = fposmod(fr, n - 1.0)
	fr = clampf(fr, 0, n - 1.001); var f := int(fr); var w := fr - f; var o := int(c.o) + f * 87; var W := []
	for b in 21:
		var l := _q(o, b).slerp(_q(o + 87, b), w); W.append(l if SPAR[b] < 0 else W[SPAR[b]] * l)
	var R := rest(sk); var L := leg(sk); var ank: float = R[0].y + R[11].y + R[12].y + R[13].y; var G := []
	for i in 17:
		var s: Quaternion = W[MAP[i]]
		if i in [5, 6, 8, 9]: s = s * _frame(R[i + 1], (R[i + 1] as Vector3).cross(Vector3.BACK)).inverse()
		elif i in [11, 12, 14, 15]: s = s * _frame(R[i + 1], Vector3.RIGHT).inverse()
		elif i in [13, 16]: s = s * _frame(Vector3.BACK, Vector3.RIGHT).inverse()
		elif i in [7, 10]: # wrist keeps the forearm's line, with at most a natural bend
			var a := (W[MAP[i] - 1] as Quaternion) * Vector3.UP; var h := s * Vector3.UP; var an := minf(a.angle_to(h), .45); var ax := a.cross(h); s = (Quaternion(ax.normalized(), an) if ax.length() > .01 else Quaternion.IDENTITY) * (G[i - 1] as Quaternion)
		G.append(s)
	var p := []
	for k in 3: p.append(lerpf(data.decode_s16((o + k) * 2), data.decode_s16((o + 87 + k) * 2), w) / 2000.0)
	var sh := []
	for k in [[5, 1.0], [9, -1.0]]:
		var q := (W[2] as Quaternion).inverse() * (W[k[0]] as Quaternion); var arm := Vector3(k[1] * .15, 0, 0); sh.append((q * arm - arm).limit_length(.045))
	return [_local(G), Vector3(p[0] * travel * L, p[1] * L + ank, p[2] * travel * L), sh[0], sh[1]]

static func stay(sk: Skeleton3D, name: String, fr: float, a := 0.0, b := -1.0) -> Array: ## recorded drift removed, the sim moves the fighter
	_open(); if b < 0: b = info[name].n - 1.0
	var x := clip(sk, name, fr, 1.0); var u := clampf((fr - a) / maxf(1, b - a), 0, 1); var d: Vector3 = clip(sk, name, a, 1.0)[1].lerp(clip(sk, name, b, 1.0)[1], u); x[1] -= Vector3(d.x, 0, d.z); return x

static func _local(G: Array) -> Array:
	var o := []
	for i in 17: o.append((G[i] if PAR[i] < 0 else (G[PAR[i]] as Quaternion).inverse() * G[i]).normalized())
	return o

# ---------------------------------------------------------------- goal poses
static func _e(p: float, y: float, r: float) -> Quaternion: return Basis.from_euler(Vector3(deg_to_rad(p), deg_to_rad(y), deg_to_rad(r))).get_rotation_quaternion()
static func _v(a) -> Vector3: return a if a is Vector3 else Vector3(a[0], a[1], a[2])

static func base(id: String) -> Dictionary:
	var s: Array = STANCE[id]; return {"hipX":0.0,"hipY":float(s[0]),"hipZ":0.0,"lean":float(s[1]),"side":0.0,"twist":float(s[2]),"hipTwist":s[2]*.55,"headP":2.0,"headY":0.0,"hL":_v(s[3]),"hR":_v(s[4]),"fL":Vector3(s[5][0],0,s[5][1]),"fR":Vector3(s[6][0],0,s[6][1]),"pL":0.0,"pR":6.0 if s[0] < .86 else 12.0,"ht0":s[2]*.55}

static func idle(id: String, t: float, amt := 1.0) -> Dictionary: ## t 0..1 is one breath: weight rolls from foot to foot
	var s: Array = STANCE[id]; var o := base(id); var i := t * TAU; var b: float = sin(i * 2) * s[7] * amt; var a: float = sin(i) * s[9] * amt
	o.hipY += b - s[7] * .5; o.hipX += a; o.hipZ += cos(i) * s[9] * .4 * amt; o.twist += sin(i) * 3 * amt; o.lean += sin(i * 2 + 1) * 1.4 * amt; o.side = sin(i) * s[9] * 70 * amt
	o.hL += Vector3(a * .8, sin(i * 2 + .9) * .022 * amt + b, sin(i + 1.8) * .024 * amt); o.hR += Vector3(a * .8, sin(i * 2 + 2.1) * .022 * amt + b, sin(i + 4.2) * .024 * amt); return o

static func mixg(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var o := a.duplicate()
	for k in b: o[k] = lerp(a[k], _v(b[k]) if b[k] is Array else float(b[k]) if not b[k] is Vector3 else b[k], w)
	return o

static func keys(root: Dictionary, ks: Array, t: float, snap := -1) -> Dictionary: ## ks: [[time, goal]...], each field may lead or trail
	var out := root.duplicate(); var P := [[0.0, root]]
	for k in ks: P.append([float(k[0]), mixg(root, k[1], 1.0)])
	for f in root:
		var tt: float = t + LEAD.get(f, 0.0) * (1.0 if t > 0 and t < P[-1][0] else 0.0); var i := 0
		while i < P.size() - 2 and tt > P[i + 1][0]: i += 1
		var u := clampf((tt - P[i][0]) / maxf(.0001, P[i + 1][0] - P[i][0]), 0, 1)
		u = u * u * (1.6 - .6 * u) if i + 1 == snap else u * u * (3 - 2 * u)
		out[f] = lerp(P[i][1][f], P[i + 1][1][f], u)
	return out

static func goal(sk: Skeleton3D, d: Dictionary) -> Array:
	var R := rest(sk); var L := leg(sk); var ank: float = R[0].y + R[11].y + R[12].y + R[13].y; var G := []; G.resize(17); var P := []; P.resize(17)
	G[0] = _e(d.lean * .3, d.hipTwist, d.side * .4); G[1] = _e(d.lean * .65, lerpf(d.hipTwist, d.twist, .45), d.side * .75); G[2] = _e(d.lean, d.twist, d.side); G[4] = _e(d.headP + d.lean * .25, d.headY + d.twist * .06, d.side * .25); G[3] = (G[2] as Quaternion).slerp(G[4], .5)
	P[0] = Vector3(d.hipX * L, d.hipY * L + ank, d.hipZ * L)
	for i in [1, 2]: P[i] = P[i - 1] + G[i - 1] * R[i]
	var sh := []
	for k in [[5, "hL", 1.0], [8, "hR", -1.0]]:
		var h: Vector3 = d[k[1]]; var q := _e(0, -k[2] * clampf((h.z - .3) * 20, -10, 18), k[2] * clampf((h.y - 1.35) * 32, -8, 26)); var arm := Vector3(k[2] * .15, 0, 0); var ds := (q * arm - arm).limit_length(.05); sh.append(ds)
		var i: int = k[0]; var s: Vector3 = P[2] + G[2] * (R[i] + ds); var x := h * L - s; var r := AnimLib._ik(s, h * L, R[i + 1], R[i + 2], Vector3(k[2] * (.55 + maxf(0, -x.z)), -.9, -.45), Vector3(0, 0, -1)); G[i] = r[0].get_rotation_quaternion(); G[i + 1] = r[1].get_rotation_quaternion(); G[i + 2] = G[i + 1]
	for k in [[11, "fL", "pL", 1.0], [14, "fR", "pR", -1.0]]:
		var pt := deg_to_rad(d[k[2]]); var t: Vector3 = d[k[1]] * L; t.y += ank + maxf(0, sin(pt)) * .13; var yw: float = deg_to_rad((6 if k[3] > 0 else -32) + (d.hipTwist - d.ht0) * .5); var i: int = k[0]
		var r := AnimLib._ik(P[0] + G[0] * R[i], t, R[i + 1], R[i + 2], Vector3(k[3] * .28 + sin(yw) * .5, .25, 1), Vector3(0, 0, 1)); G[i] = r[0].get_rotation_quaternion(); G[i + 1] = r[1].get_rotation_quaternion(); G[i + 2] = Basis.from_euler(Vector3(pt, yw, 0)).get_rotation_quaternion()
	return [_local(G), P[0], sh[0], sh[1]]

static func old(sk: Skeleton3D, d: Dictionary) -> Array: var r := AnimLib.solve(sk, d); return [r[0], r[1], Vector3.ZERO, Vector3.ZERO]
static func mix(a: Array, b: Array, w: float) -> Array:
	if w <= 0: return a
	if w >= 1: return b
	var q := []
	for i in 17: q.append((a[0][i] as Quaternion).slerp(b[0][i], w))
	return [q, (a[1] as Vector3).lerp(b[1], w), (a[2] as Vector3).lerp(b[2], w), (a[3] as Vector3).lerp(b[3], w)]
static func mirror(a: Array) -> Array:
	var q := []
	for i in 17: var s: Quaternion = a[0][SWAP[i]]; q.append(Quaternion(s.x, -s.y, -s.z, s.w))
	var f := Vector3(-1, 1, 1); return [q, a[1] * f, a[3] * f, a[2] * f]

static func plant(sk: Skeleton3D, x: Array) -> Array: ## drop or lift the hips so the lower sole rests on the floor
	var R := rest(sk); var ank: float = R[0].y + R[11].y + R[12].y + R[13].y; var lo := 9.0
	for i in [11, 14]:
		var g: Quaternion = x[0][0]; var p: Vector3 = x[1] + g * R[i]; g = g * x[0][i]; p += g * R[i + 1]; g = g * x[0][i + 1]; p += g * R[i + 2]; g = g * x[0][i + 2]
		for z in [-.06, .15]: lo = minf(lo, (p + g * Vector3(0, -ank, z)).y)
	var o := x.duplicate(); o[1] = x[1] - Vector3(0, lo, 0); return o

# ---------------------------------------------------------------- the set
static func attack(sk: Skeleton3D, id: String, mv: String, n: float, act: float, rec: float) -> Array: ## keys in phase time
	var src: String = SET[id].get(mv, mv); var g0 := goal(sk, idle(id, 0)); var out := []; var ts := []
	for i in 14: ts.append(i / 14.0)
	for i in 4: ts.append(1 + i / 4.0)
	for i in 15: ts.append(2 + i / 14.0)
	for t in ts:
		if src.begins_with("@h_"):
			var ks: Array = GOAL[src]; var at := 0; while not is_equal_approx(ks[at][0], 1.0): at += 1
			out.append([t, goal(sk, keys(idle(id, 0), ks, t, at + 1))]); continue
		if src[0] == "@":
			var w: Dictionary = GOAL[src][0]; var h: Dictionary = GOAL[src][1]; var over := h.duplicate(); over.twist = h.get("twist", 0) * 1.16; over.lean = h.get("lean", 0) * 1.12
			out.append([t, goal(sk, keys(idle(id, 0), [[.52, w], [1.0, h], [1.6, over], [2.12, over], [3.0, {}]], t, 2))]); continue
		_open(); var c: Dictionary = info[src]; var p := maxf(0.0, c.c - n * .5 * 1.45); var e := minf(c.n - 1.0, c.c + rec * .5 * 1.05); var m: float
		if src == "lunge": p = maxf(p, c.c * .28)
		if t <= 1: m = lerpf(p, c.c, t * .84 if t < .5 else .42 + (t - .5) * 1.16)
		elif t <= 2: m = c.c + (t - 1) * act * .16
		else: m = lerpf(c.c + act * .16, e, (t - 2) / .92)
		var x := plant(sk, stay(sk, src, minf(m, e), p, e)); var bi := smoothstep(0, minf(.6, 7.0 / n), t); x = mix(g0, x, lerpf(.2, 1, bi) if t > 0 else 0.0); x = mix(x, g0, smoothstep(2.45, 3.0, t)); out.append([t, x])
	return out

static func seq(n: int, dur: float, f: Callable) -> Array:
	var o := []
	for i in n + 1: o.append([dur * i / n, f.call(i / float(n))])
	return o

static func set_for(id: String, sk: Skeleton3D) -> Dictionary:
	_open(); var mv := GameData.moves; var o := {}; var B := base(id); var g0 := goal(sk, idle(id, 0)); var rate: float = STANCE[id][8]
	o.idle = seq(24, 2.0 / rate, func(t): return goal(sk, idle(id, t)))
	for k in [["walk_f", 1.0], ["walk_b", -1.0]]: # one cycle covers .80 m, playback follows real speed so soles do not skate
		o[k[0]] = seq(20, 1.0, func(t):
			var d := idle(id, t, .25); var h := .52; var sg: float = k[1]
			for s in [["fL", 0.0, "pL", 10.0], ["fR", .5, "pR", 24.0]]:
				var u := fposmod(t + s[1], 1.0); var st: Vector3 = d[s[0]] * Vector3(1, 0, .55)
				if u < .56: st.z += sg * h * (.5 - u / .56)
				else: var b := (u - .56) / .44; st.z += sg * h * (-.5 + b * b * (3 - 2 * b)); st.y = sin(b * PI) * .10; d[s[2]] = s[3] * sin(b * PI)
				d[s[0]] = st
			d.hipY += cos(t * 2 * TAU) * .014 - .025; d.twist += sin(t * TAU) * 7; d.hipTwist += sin(t * TAU + .5) * 6; d.lean += sg * 4; d.side = sin(t * TAU) * 2.5; return goal(sk, d))
	o.side = seq(20, .5, func(t):
		var h := sin(t * PI); return goal(sk, mixg(B, {"hipY":B.hipY - .06 * h,"side":-9.0 * h,"twist":B.twist - 10 * h,"fL":B.fL + Vector3(.15 * h, .08 * sin(clampf(t * 1.9, 0, 1) * PI), 0),"fR":B.fR + Vector3(.15 * h, .08 * sin(clampf(t * 1.9 - .9, 0, 1) * PI), 0),"pR":18 * h}, 1)))
	var low := {"hipY":.54,"hipZ":-.10,"lean":26,"headP":-12,"hL":[.12,1.02,.46],"hR":[-.10,1.05,.32],"fL":[B.fL.x + .05,0,.26],"fR":[B.fR.x - .06,0,-.24],"pR":42}
	o.crouch = seq(12, .2, func(t): return goal(sk, keys(B, [[.75, {"hipY":.50,"hipZ":-.10,"lean":30,"headP":-14,"hL":[.12,.98,.46],"hR":[-.10,1.0,.32],"fL":low.fL,"fR":low.fR,"pR":44}], [1.0, low]], t)))
	var guard := {"hipY":B.hipY - .07,"hipZ":-.12,"lean":8,"twist":-12,"hL":[.12,1.62,.34],"hR":[-.11,1.58,.31],"headP":14}
	o.block = seq(8, .10, func(t): return goal(sk, mixg(B, guard, 1 - pow(1 - t, 3))))
	o.block_low = seq(8, .12, func(t): return goal(sk, mixg(B, {"hipY":.54,"hipZ":-.14,"lean":24,"hL":[.08,.92,.42],"hR":[-.06,.78,.44],"fR":[B.fR.x - .06,0,-.28],"pR":42,"headP":4}, 1 - pow(1 - t, 3))))
	o.blockstun = seq(14, .34, func(t): var k := exp(-t * 4.0); return goal(sk, mixg(mixg(B, guard, 1), {"lean":-8,"hipZ":-.24,"hipY":B.hipY - .12,"hL":[.12,1.58,.22],"hR":[-.11,1.54,.20],"headP":20}, k)))
	o.jump = seq(16, .72, func(t): return goal(sk, keys(B, [[.10, {"hipY":.74,"lean":20,"hL":[.24,1.0,.10],"hR":[-.26,1.0,-.05],"pR":30,"pL":10}], [.28, {"hipY":1.0,"lean":2,"hL":[.28,1.62,.34],"hR":[-.30,1.55,.20],"fL":[.10,.12,.16],"fR":[-.10,.04,-.26],"pL":25,"pR":50}], [.55, {"hipY":.95,"lean":12,"hL":[.30,1.42,.34],"hR":[-.32,1.34,.14],"fL":[.10,.42,.22],"fR":[-.10,.32,-.14],"pL":15,"pR":35}], [1.0, {"hipY":.96,"lean":8,"hL":[.32,1.30,.36],"hR":[-.34,1.24,.18],"fL":[.12,.10,.20],"fR":[-.12,.06,-.18],"pL":15,"pR":25}]], t)))
	o.dodge = seq(18, .4, func(t): return goal(sk, keys(B, [[.28, {"hipY":.70,"hipZ":-.10,"lean":28,"side":-16,"twist":-58,"headY":20,"hL":[.12,1.30,.32],"hR":[-.10,1.28,.24],"fL":[B.fL.x + .06,.07,.10],"fR":[B.fR.x - .06,0,-.34],"pR":38}], [.62, {"hipY":.76,"hipZ":-.04,"lean":18,"side":10,"twist":-8,"hL":[.12,1.42,.36],"hR":[-.10,1.40,.26],"fL":[B.fL.x + .08,0,.18],"pR":26}], [1.0, {}]], t)))
	# reactions: two sides and three heights, a sharp snap followed by a loose settle
	var react := func(goalp: Dictionary, wob: float) -> Array: return seq(22, .46, func(t):
		var a := smoothstep(0, .10, t) * (1 - smoothstep(.34, 1.0, t)); var d := mixg(B, goalp, a); d.headP += sin(t * 16) * wob * exp(-t * 4); d.side += sin(t * 13) * wob * .5 * exp(-t * 4); return goal(sk, d))
	for s in [["", 1.0], ["_2", -1.0]]:
		var u: float = s[1]
		o["hit" + s[0]] = react.call({"lean":-22,"twist":B.twist + u * 40,"side":u * 13,"headP":-26,"headY":u * 38,"hipZ":-.14,"hipY":B.hipY - .06,"hL":[.34,1.12,.22],"hR":[-.36,1.18,.02],"fR":[B.fR.x,0,B.fR.z - .16],"pL":-12}, 9.0)
		o["hit_b" + s[0]] = react.call({"lean":40,"twist":B.twist * .3 + u * 16,"side":u * 5,"headP":24,"hipZ":-.24,"hipY":B.hipY - .12,"hL":[.14,.98,.32],"hR":[-.10,1.0,.28],"fL":[B.fL.x,0,B.fL.z - .10],"fR":[B.fR.x,0,B.fR.z - .22],"pL":14}, 5.0)
		o["hit_low" + s[0]] = react.call({"lean":20,"side":-u * 17,"hipY":B.hipY - .22,"hipZ":-.06,"headP":18,"hL":[.32,1.0,.40],"hR":[-.34,1.0,.20],"pL":30}, 5.0)
	# falls play by progress 0..1 through the air, then the body settles
	for k in [["airhit", "fallback", 5.0], ["airhit_2", "facefall", 16.0], ["airhit_3", "slip", 9.0]]:
		var last: float = info[k[1]].n - 4.0; o[k[0]] = seq(20, 1.0, func(t): var x := clip(sk, k[1], lerpf(k[2], last, pow(t, .85))); return x)
	for k in [["down", "fallback"], ["down_2", "facefall"], ["down_3", "fallback"]]:
		var n: float = info[k[1]].n - 1.0; var from := clip(sk, "slip", info.slip.n - 4.0)
		o[k[0]] = seq(20, .6, func(t): var x := clip(sk, k[1], lerpf(n - 4, n, minf(1, t * 2))); x[1].y = maxf(x[1].y, .10) + absf(sin(t * 9)) * .05 * exp(-t * 6); return mix(from, x, smoothstep(0, .5, t)) if k[0] == "down_3" else x)
	for k in [["getup", "getup"], ["getup_2", "getupface"]]:
		var n2: float = info[k[1]].n - 1.0; o[k[0]] = seq(30, 1.0, func(t): return mix(stay(sk, k[1], lerpf(n2 * .12, n2 * .92, t)), g0, smoothstep(.62, 1.0, t)))
	o.dizzy = seq(28, 1.9, func(t): var c: float = t * TAU; return goal(sk, mixg(B, {"lean":6 + sin(c) * 9,"side":cos(c) * 13,"hipX":sin(c) * .07,"hipY":B.hipY - .06,"headP":sin(c * 2) * 14,"headY":cos(c) * 22,"hL":[.30,.96 + sin(c) * .06,.18],"hR":[-.30,.94 + cos(c) * .06,.14]}, 1)))
	o.thrown = seq(16, .4, func(t): var w := sin(t * 20) * .05; return goal(sk, mixg(B, {"hipY":.94,"lean":lerpf(-6, -58, smoothstep(.35, 1, t)),"headP":-14,"hL":[.40 + w,1.45,.34],"hR":[-.40 + w,1.45,.30],"fL":[.18,.36 * t,.10 + .45 * t],"fR":[-.16,.28 * t,-.10 + .35 * t],"pL":30,"pR":30}, smoothstep(0, .2, t))))
	for k in ["jab", "cross", "hook", "kick", "uppercut"]:
		for m in mv: if mv[m] is Dictionary and mv[m].get("anim", "") == k: o[k] = attack(sk, id, k, mv[m].startup, mv[m].active, mv[m].recovery)
	var heavy: bool = SET[id].jab == "@h_jab"; o.sweep = attack(sk, id, "@h_sweep" if heavy else "@sweep", 11, 4, 19); o.airkick = attack(sk, id, "@h_air" if heavy else "@airkick", 7, 12, 8)
	var hold := {"hipZ":.18,"hipY":.86,"lean":14,"twist":0,"hipTwist":0,"hL":[.16,1.46,.78],"hR":[-.16,1.46,.78],"fL":[.10,0,.46],"pR":20}
	o.throw = seq(36, 3.0, func(t): return goal(sk, keys(B, [[.55 / 3, {"hipZ":-.05,"lean":4,"hL":[.28,1.38,.28],"hR":[-.28,1.38,.24]}], [1.0 / 3, hold], [1.45 / 3, {"twist":-60,"hipTwist":-40,"hipY":.72,"lean":10,"hL":[.05,1.40,.55],"hR":[-.30,1.30,.30]}], [2.1 / 3, {"twist":62,"hipTwist":45,"lean":30,"hipZ":.15,"hipY":.78,"hL":[.45,1.0,.40],"hR":[.05,1.05,.80],"pR":30}], [2.45 / 3, {"twist":48,"hipTwist":30,"lean":20,"hL":[.40,1.0,.40],"hR":[0,1.0,.70]}], [1.0, {}]], t)))
	# signature powers and the chair: hand-keyed goals, denser and led by the hips
	var c: Dictionary = AnimLib.clips(GameData.fighter(id).stance); var KEEP := ["spin","whip","ride","lob","swing","idea","rush","stomp","grab","palm","meditate","book","slam","sit_down","sit","stroll"]
	for k in KEEP:
		var ks: Array = c[k]; var ph: bool = k in AnimLib.PHASED; var T: float = ks[-1][0]; var n3 := 48 if ph else maxi(12, int(T * 24))
		o[k] = seq(n3, T, func(u):
			var t: float = u * T; var i := 0
			while i < ks.size() - 2 and t > ks[i + 1][0]: i += 1
			var w := clampf((t - ks[i][0]) / (ks[i + 1][0] - ks[i][0]), 0, 1); w = w * w * (1.7 - .7 * w) if ph and is_equal_approx(ks[i + 1][0], 1.0) else (w if k == "stroll" else w * w * (3 - 2 * w))
			var e := (g0 if ph and i == 0 and ks[0][0] == 0 else old(sk, ks[i][1])) as Array; var f := (g0 if ph and i + 1 == ks.size() - 1 else old(sk, ks[i + 1][1])) as Array
			if ph and (i == 0 or i + 1 == ks.size() - 1): return mix(e, f, w)
			return old(sk, AnimLib._mix(ks[i][1], ks[i + 1][1], w)))
	if heavy: # hits fold the whole body and force a step; the head snaps first, the arms trail
		var jar := func(peak: Dictionary, late: Dictionary) -> Array: return seq(28, .46, func(t):
			var d := keys(B, [[.13, peak], [.42, late], [1.0, {}]], t, 1); d.headP += sin(t * 19) * 7 * exp(-t * 5); return goal(sk, d))
		for sd in [["", 1.0], ["_2", -1.0]]:
			var v: float = sd[1]
			o["hit" + sd[0]] = jar.call({"lean":-30,"twist":B.twist + v * 58,"hipTwist":B.hipTwist + v * 24,"side":v * 18,"headP":-34,"headY":v * 46,"hipZ":-.16,"hipY":B.hipY - .04,"hL":[.40,1.30,.30],"hR":[-.42,1.24,.10],"pL":-16}, {"lean":-14,"twist":B.twist + v * 34,"side":v * 12,"headP":10,"headY":v * 18,"hipZ":-.28,"hipY":B.hipY - .12,"hL":[.40,.98,.20],"hR":[-.42,1.02,.0],"fL":[B.fL.x,0,B.fL.z - .16],"fR":[B.fR.x - .04,0,B.fR.z - .24],"pR":30})
			o["hit_b" + sd[0]] = jar.call({"lean":56,"twist":B.twist * .2 + v * 24,"hipTwist":B.hipTwist * .4,"side":v * 9,"headP":-6,"hipZ":-.30,"hipY":B.hipY - .08,"hL":[.22,1.02,.62],"hR":[-.24,1.0,.58],"pL":20,"pR":26}, {"lean":46,"twist":B.twist * .4 + v * 12,"side":v * 6,"headP":26,"hipZ":-.34,"hipY":B.hipY - .20,"hL":[.08,.84,.34],"hR":[-.10,.88,.26],"fL":[B.fL.x,0,B.fL.z - .18],"fR":[B.fR.x - .04,0,B.fR.z - .26],"pR":34})
			o["hit_low" + sd[0]] = jar.call({"lean":30,"side":-v * 26,"twist":B.twist + v * 20,"hipY":B.hipY - .28,"hipZ":-.04,"headP":14,"hL":[.42,1.10,.44],"hR":[-.44,1.12,.14],"fL":[B.fL.x + .02,.10,B.fL.z - .18],"pL":38}, {"lean":26,"side":-v * 16,"hipY":B.hipY - .26,"hipZ":-.10,"headP":18,"hL":[.34,.96,.36],"hR":[-.36,.98,.18],"fL":[B.fL.x,0,B.fL.z - .14],"pL":24})
		o.blockstun = seq(18, .34, func(t): return goal(sk, keys(mixg(B, guard, 1), [[.16, {"lean":-14,"hipZ":-.30,"hipY":B.hipY - .14,"twist":-22,"hL":[.13,1.58,.16],"hR":[-.12,1.56,.14],"headP":26,"fR":[B.fR.x - .04,0,B.fR.z - .18],"pR":30}], [1.0, {}]], t, 1)))
		var arch := goal(sk, mixg(B, {"hipY":.98,"hipZ":0.0,"lean":-46,"twist":-14,"hipTwist":-10,"side":6,"headP":-24,"hL":[.52,1.36,.52],"hR":[-.50,1.22,.60],"fL":[.20,.34,.56],"fR":[-.16,.12,.40],"pL":30,"pR":40}, 1))
		for nm in ["airhit", "airhit_2", "airhit_3"]: # the blow bends the body backwards before it falls
			o[nm] = (o[nm] as Array).map(func(k): return [k[0], mix(arch, k[1], smoothstep(.16, .55, k[0]))])
		# grab the collar, drop under, heave over the hip, follow the body down
		o.throw = seq(60, 3.0, func(t): return goal(sk, keys(B, [[.17, {"hipY":.76,"hipZ":-.02,"lean":20,"twist":-10,"hipTwist":0,"hL":[.36,1.30,.34],"hR":[-.36,1.30,.30]}], [1.0 / 3, {"hipY":.76,"hipZ":.26,"lean":22,"twist":4,"hipTwist":0,"hL":[.15,1.46,.90],"hR":[-.15,1.46,.90],"fL":[.12,0,.56],"pR":32}], [1.4 / 3, {"hipY":.58,"hipZ":.20,"lean":30,"twist":-52,"hipTwist":-50,"side":10,"hL":[.02,1.22,.62],"hR":[-.26,1.12,.42],"fL":[.14,0,.50],"pR":38}], [1.85 / 3, {"hipY":.92,"hipZ":.18,"lean":-12,"twist":30,"hipTwist":24,"headP":-16,"hL":[.26,1.92,.36],"hR":[-.08,1.96,.42],"fL":[.14,0,.46],"pR":44,"pL":16}], [2.2 / 3, {"hipY":.62,"hipZ":.22,"lean":44,"twist":70,"hipTwist":54,"side":-10,"hL":[.52,.82,.40],"hR":[.14,.80,.78],"fL":[.16,0,.50],"pR":52}], [2.5 / 3, {"hipY":.66,"hipZ":.16,"lean":34,"twist":44,"hipTwist":30,"hL":[.42,.96,.40],"hR":[-.02,.94,.66],"fL":[.15,0,.46],"pR":36}], [1.0, {}]], t)))
		# the idea strikes: thinks, coils, then bursts open on the toes with one arm to the sky
		var ik := [[.45, {"hipY":.80,"lean":20,"twist":-24,"headP":16,"hL":[.18,1.22,.36],"hR":[-.13,1.80,.24]}], [.80, {"hipY":.54,"lean":40,"twist":-44,"hipTwist":-26,"headP":18,"hL":[.10,.96,.36],"hR":[-.16,.92,.26],"pR":34,"pL":10}], [1.0, {"hipY":.98,"lean":-14,"twist":22,"hipTwist":14,"side":6,"headP":-22,"hL":[.50,.96,-.18],"hR":[-.10,2.30,.12],"fL":[.18,0,.24],"fR":[-.24,0,-.22],"pL":26,"pR":34}], [2.0, {"hipY":.96,"lean":-17,"twist":28,"hipTwist":16,"side":7,"headP":-24,"hL":[.52,.92,-.22],"hR":[-.08,2.32,.08],"fL":[.18,0,.24],"fR":[-.24,0,-.22],"pL":20,"pR":28}], [2.45, {"hipY":.78,"lean":18,"twist":-20,"hL":[.32,1.10,.24],"hR":[-.32,1.30,.20]}], [3.0, {}]]
		o.idea = seq(90, 3.0, func(u): return goal(sk, keys(idle(id, 0), ik, u * 3.0, 3)))
	if heavy: # heavy set: the rush drives forward with four full-body blows, the last one from below
		var hit := func(m: String) -> Dictionary: return GOAL[m].filter(func(k): return is_equal_approx(k[0], 1.0))[0][1]
		var rk := [[.6, GOAL["@h_cross"][0][1]], [1.0, hit.call("@h_cross")], [1.22, hit.call("@h_jab")], [1.44, hit.call("@h_cross")], [1.56, GOAL["@h_upper"][0][1]], [1.72, hit.call("@h_upper")], [2.05, GOAL["@h_upper"][2][1]], [2.5, GOAL["@h_upper"][3][1]], [3.0, {}]]
		o.rush = seq(120, 3.0, func(u): return goal(sk, keys(idle(id, 0), rk, u * 3.0, 2)))
	o.stroll = seq(24, 40 / 30.0 * .82, func(t): return plant(sk, stay(sk, "march", t * 40.0)))
	var wn: String = SET[id].win; var wl := minf(info[wn].n - 1.0, 130); o.win = seq(int(wl) * 2, wl * 2 / 30.0, func(t): return plant(sk, stay(sk, wn, wl * (1 - absf(1 - t * 2)))))
	var iN: String = SET[id].intro; var il := minf(info[iN].n - 1.0, 66); o.intro = seq(66, 2.2, func(t): return mix(plant(sk, stay(sk, iN, t * il)), g0, smoothstep(.78, 1.0, t)))
	return o

static func build(id: String, sk: Skeleton3D) -> AnimationLibrary:
	var lib := AnimationLibrary.new(); var S := set_for(id, sk)
	for n in S:
		var ks: Array = S[n]; lib.add_animation(n, bake(sk, ks, n in AnimLib.LOOPS))
		lib.add_animation(n + "_m", bake(sk, ks.map(func(k): return [k[0], mirror(k[1])]), n in AnimLib.LOOPS))
	return lib

static func bake(sk: Skeleton3D, ks: Array, loop: bool) -> Animation:
	var a := Animation.new(); a.length = maxf(ks[-1][0], .05); a.step = 1 / 60.0; a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE; var R := rest(sk)
	for i in 17:
		var tr := a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(tr, NodePath("Skeleton3D:" + AnimLib.BONES[i])); var last := Quaternion.IDENTITY
		for k in ks: var q: Quaternion = k[1][0][i]; q = -q if q.dot(last) < 0 else q; last = q; a.rotation_track_insert_key(tr, k[0], q)
	for j in [[0, 1], [5, 2], [8, 3]]:
		var tr := a.add_track(Animation.TYPE_POSITION_3D); a.track_set_path(tr, NodePath("Skeleton3D:" + AnimLib.BONES[j[0]]))
		for k in ks: a.position_track_insert_key(tr, k[0], k[1][j[1]] + (Vector3.ZERO if j[0] == 0 else R[j[0]]))
	return a
