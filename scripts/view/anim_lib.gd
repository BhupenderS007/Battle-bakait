class_name AnimLib
extends RefCounted
## Poses are written as goals (hands, feet, hips) and solved with two-bone IK for each
## fighter's own proportions, then baked into ordinary Animation resources.
## Attack keys use phase time: 0 start, 1 first active frame, 2 last active frame, 3 end.
const PHASED := ["jab","cross","hook","kick","sweep","uppercut","airkick","throw","spin","whip","ride","lob","swing","idea","rush","stomp","grab","palm","meditate","book","slam"]
const BONES := ["hips","spine","chest","neck","head","upper_arm_l","lower_arm_l","hand_l","upper_arm_r","lower_arm_r","hand_r","thigh_l","shin_l","foot_l","thigh_r","shin_r","foot_r"]
static var _cache := {}

## base guard. Hands: chest space. Feet: model space (x, lift, z). Angles in degrees.
static func guard(style: String) -> Dictionary:
	var g := {"hp": Vector3(0,-.05,0), "hr": Vector3(4,-32,0), "sp": Vector3(6,-6,0), "hd": Vector3(-4,34,0),
		"la": Vector3(.13,.13,.42), "ra": Vector3(-.10,.12,.30), "lf": Vector3(.13,0,.22), "rf": Vector3(-.15,0,-.20), "lp": 0.0, "rp": 0.0, "eb": .5}
	match style:
		"boxer": g.la = Vector3(.12,.20,.38); g.ra = Vector3(-.08,.20,.26); g.hp.y = -.07; g.lf.z = .26; g.rf.z = -.24
		"sturdy": g.hr = Vector3(6,-20,0); g.la = Vector3(.24,.06,.42); g.ra = Vector3(-.24,.06,.38); g.lf = Vector3(.20,0,.16); g.rf = Vector3(-.21,0,-.14); g.hp.y = -.09; g.hd.y = 24
		"monk": g.la = Vector3(.10,.10,.50); g.ra = Vector3(-.05,-.06,.26); g.hp.y = -.10; g.lf = Vector3(.12,0,.30); g.rf = Vector3(-.16,0,-.24)
		"loose": g.la = Vector3(.22,-.02,.36); g.ra = Vector3(-.12,.16,.34); g.sp = Vector3(2,-4,4); g.hp.y = -.04
		"upright": g.sp = Vector3(1,-6,0); g.hr = Vector3(1,-30,0); g.la = Vector3(.10,.10,.46); g.ra = Vector3(-.12,.02,.28); g.hp.y = -.03
	return g

static func clips(style: String) -> Dictionary:
	var g := guard(style)
	var m := func(d: Dictionary) -> Dictionary:
		var o := g.duplicate(); o.merge(d, true); return o
	var v := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
	var c := {}
	var up: Dictionary = {"hp": Vector3.ZERO, "hr": Vector3.ZERO, "sp": Vector3.ZERO, "hd": Vector3.ZERO, "la": Vector3(.30,-.40,.06), "ra": Vector3(-.30,-.40,.06), "lf": Vector3(.11,0,.02), "rf": Vector3(-.11,0,-.02), "lp": 0.0, "rp": 0.0, "eb": .5}
	var u := func(d: Dictionary) -> Dictionary:
		var o := up.duplicate(); o.merge(d, true); return o
	# ---- loops, times in seconds
	c.idle = [[0, g], [.35, m.call({"hp": g.hp + Vector3(0,-.022,0), "la": g.la + Vector3(0,-.02,.01), "ra": g.ra + Vector3(0,-.02,0), "sp": g.sp + Vector3(2,0,0)})], [.7, g]]
	c.walk_f = [[0, m.call({"lf": g.lf + v.call(0,.0,.10), "rf": g.rf + v.call(0,0,-.05)})], [.14, m.call({"lf": g.lf, "rf": g.rf + v.call(0,.09,.10)})], [.28, m.call({"lf": g.lf + v.call(0,0,-.12), "rf": g.rf + v.call(0,0,.20)})], [.42, m.call({"lf": g.lf + v.call(0,.09,0), "rf": g.rf + v.call(0,0,.05)})], [.56, m.call({"lf": g.lf + v.call(0,.0,.10), "rf": g.rf + v.call(0,0,-.05)})]]
	c.walk_b = [[0, m.call({"lf": g.lf + v.call(0,0,-.08), "sp": Vector3(-3,-6,0)})], [.15, m.call({"rf": g.rf + v.call(0,.07,-.10), "sp": Vector3(-3,-6,0)})], [.3, m.call({"lf": g.lf + v.call(0,0,.08), "rf": g.rf + v.call(0,0,-.10), "sp": Vector3(-3,-6,0)})], [.45, m.call({"lf": g.lf + v.call(0,.07,0), "sp": Vector3(-3,-6,0)})], [.6, m.call({"lf": g.lf + v.call(0,0,-.08), "sp": Vector3(-3,-6,0)})]]
	c.side = [[0, g], [.13, m.call({"lf": g.lf + v.call(.10,.07,0), "hp": g.hp + v.call(.02,.01,0)})], [.26, m.call({"lf": g.lf + v.call(.08,0,0), "rf": g.rf + v.call(-.02,0,0)})], [.39, m.call({"rf": g.rf + v.call(.06,.07,0)})], [.52, g]]
	c.crouch = [[0, m.call({"hp": v.call(0,-.36,-.04), "sp": Vector3(22,-6,0), "hd": Vector3(-18,34,0), "lf": g.lf + v.call(.05,0,.04), "rf": g.rf + v.call(-.05,0,-.05)})]]
	c.block = [[0, m.call({"la": v.call(.06,.25,.27), "ra": v.call(-.07,.23,.25), "sp": Vector3(10,-2,0), "hd": Vector3(8,28,0), "hp": g.hp + v.call(0,-.04,-.05), "eb": .1})]]
	c.block_low = [[0, m.call({"la": v.call(.09,.06,.33), "ra": v.call(-.09,.04,.31), "sp": Vector3(24,-2,0), "hd": Vector3(-14,28,0), "hp": v.call(0,-.36,-.06), "lf": g.lf + v.call(.05,0,.04), "rf": g.rf + v.call(-.05,0,-.05), "eb": .1})]]
	c.blockstun = [[0, m.call({"la": v.call(.06,.23,.20), "ra": v.call(-.07,.21,.19), "sp": Vector3(-6,-2,0), "hd": Vector3(4,28,0), "hp": g.hp + v.call(0,-.05,-.12), "eb": .1})]]
	c.jump = [[0, m.call({"hp": v.call(0,-.16,0), "sp": Vector3(18,-6,0)})], [.12, m.call({"hp": v.call(0,.06,0), "lf": v.call(.12,.22,.16), "rf": v.call(-.12,.12,-.18), "la": v.call(.25,.28,.25), "ra": v.call(-.25,.20,.2)})], [.6, m.call({"hp": v.call(0,.02,0), "lf": v.call(.13,.14,.18), "rf": v.call(-.13,.06,-.16)})]]
	c.dodge = [[0, g], [.10, m.call({"hp": v.call(0,-.24,-.10), "sp": Vector3(26,-20,-14), "hd": Vector3(-10,30,0), "lf": g.lf + v.call(.08,.05,-.1), "rf": g.rf + v.call(-.1,0,-.12)})], [.28, m.call({"hp": v.call(0,-.20,-.06), "sp": Vector3(20,-12,-8)})], [.4, g]]
	# ---- reactions
	c.hit = [[0, m.call({"sp": Vector3(-22,14,6), "hd": Vector3(-24,6,10), "hp": g.hp + v.call(0,-.03,-.10), "la": v.call(.30,.02,.22), "ra": v.call(-.32,-.05,.12)})], [.18, m.call({"sp": Vector3(-14,8,4), "hd": Vector3(-14,14,6), "hp": g.hp + v.call(0,-.05,-.08), "la": v.call(.26,.02,.26), "ra": v.call(-.26,0,.18)})], [.42, g]]
	c.hit_b = [[0, m.call({"sp": Vector3(30,-14,-6), "hd": Vector3(18,20,-8), "hp": g.hp + v.call(0,-.10,-.14), "la": v.call(.16,-.14,.20), "ra": v.call(-.14,-.16,.18)})], [.2, m.call({"sp": Vector3(20,-10,-4), "hd": Vector3(8,24,-4), "hp": g.hp + v.call(0,-.08,-.1), "la": v.call(.16,-.1,.22), "ra": v.call(-.14,-.12,.2)})], [.42, g]]
	c.airhit = [[0, u.call({"hp": v.call(0,.0,0), "hr": Vector3(-40,-20,0), "sp": Vector3(-18,0,0), "hd": Vector3(-10,0,0), "la": v.call(.42,.22,.22), "ra": v.call(-.42,.16,.24), "lf": v.call(.16,.50,.48), "rf": v.call(-.16,.30,.54)})], [.45, u.call({"hp": v.call(0,-.25,0), "hr": Vector3(-72,-12,0), "sp": Vector3(-8,0,0), "hd": Vector3(14,0,0), "la": v.call(.45,.10,.10), "ra": v.call(-.45,.10,.10), "lf": v.call(.18,.62,.62), "rf": v.call(-.16,.50,.70)})]]
	var lie: Dictionary = u.call({"hp": v.call(0,-.76,0), "hr": Vector3(-88,-6,0), "sp": Vector3(-2,0,0), "hd": Vector3(8,14,0), "la": v.call(.46,.02,-.02), "ra": v.call(-.46,.06,-.02), "lf": v.call(.20,.06,.78), "rf": v.call(-.18,.22,.52), "lp": -70.0, "rp": -30.0})
	c.down = [[0, u.call({"hp": v.call(0,-.62,0), "hr": Vector3(-76,-8,0), "la": v.call(.45,.12,.12), "ra": v.call(-.45,.12,.12), "lf": v.call(.2,.42,.74), "rf": v.call(-.18,.40,.66), "lp": -60.0, "rp": -50.0})], [.12, lie], [1.0, lie]]
	c.getup = [[0, lie], [.14, m.call({"hp": v.call(0,-.60,-.1), "hr": Vector3(-20,-20,0), "sp": Vector3(40,0,0), "la": v.call(.3,-.35,.2), "ra": v.call(-.34,-.36,-.05), "lf": v.call(.15,0,.34), "rf": v.call(-.18,0,.12)})], [.26, m.call({"hp": v.call(0,-.30,0), "sp": Vector3(30,-6,0)})], [.36, g]]
	c.dizzy = [[0, m.call({"hr": Vector3(0,-20,5), "sp": Vector3(14,0,10), "hd": Vector3(16,10,16), "la": v.call(.26,-.26,.2), "ra": v.call(-.26,-.28,.16)})], [.4, m.call({"hr": Vector3(0,-20,-5), "sp": Vector3(6,0,-10), "hd": Vector3(-8,10,-16), "la": v.call(.30,-.22,.16), "ra": v.call(-.24,-.26,.22)})], [.8, m.call({"hr": Vector3(0,-20,5), "sp": Vector3(14,0,10), "hd": Vector3(16,10,16), "la": v.call(.26,-.26,.2), "ra": v.call(-.26,-.28,.16)})]]
	c.thrown = [[0, u.call({"hp": v.call(0,.02,0), "hr": Vector3(30,0,0), "sp": Vector3(20,0,0), "la": v.call(.36,-.1,.36), "ra": v.call(-.36,-.1,.36)})], [.2, u.call({"hp": v.call(0,.42,.1), "hr": Vector3(100,0,0), "la": v.call(.42,.2,.2), "ra": v.call(-.42,.2,.2), "lf": v.call(.15,1.2,-.5), "rf": v.call(-.15,1.0,-.6)})], [.4, u.call({"hp": v.call(0,.35,.3), "hr": Vector3(190,0,0), "la": v.call(.42,.2,.2), "ra": v.call(-.42,.2,.2), "lf": v.call(.15,1.7,.4), "rf": v.call(-.15,1.6,.2)})]]
	# ---- normals (phase time)
	c.jab = [[0, g], [.55, m.call({"la": g.la + v.call(0,0,-.12), "hr": g.hr + Vector3(0,8,0)})], [1, m.call({"hr": Vector3(6,-52,0), "sp": Vector3(8,-14,0), "hd": Vector3(-4,58,0), "la": v.call(-.22,.17,.60), "hp": g.hp + v.call(0,-.02,.10), "lf": g.lf + v.call(0,0,.08)})], [2, m.call({"hr": Vector3(6,-50,0), "sp": Vector3(8,-14,0), "hd": Vector3(-4,56,0), "la": v.call(-.20,.17,.60), "hp": g.hp + v.call(0,-.02,.10), "lf": g.lf + v.call(0,0,.08)})], [3, g]]
	c.cross = [[0, m.call({"la": v.call(-.05,.15,.5)})], [.5, m.call({"ra": v.call(-.22,.12,.12), "hr": Vector3(4,-46,0)})], [1, m.call({"hr": Vector3(8,28,0), "sp": Vector3(10,22,0), "hd": Vector3(-6,-42,0), "ra": v.call(.20,.16,.60), "la": v.call(.14,.16,.24), "hp": g.hp + v.call(0,-.03,.14), "rp": 25.0})], [2, m.call({"hr": Vector3(8,26,0), "sp": Vector3(10,20,0), "hd": Vector3(-6,-40,0), "ra": v.call(.18,.16,.60), "la": v.call(.14,.16,.24), "hp": g.hp + v.call(0,-.03,.14), "rp": 25.0})], [3, g]]
	c.hook = [[0, m.call({"ra": v.call(-.05,.15,.45)})], [.6, m.call({"hr": Vector3(2,16,0), "sp": Vector3(0,16,0), "hd": Vector3(-4,-26,0), "la": v.call(.48,.14,.10)})], [1, m.call({"hr": Vector3(6,-46,0), "sp": Vector3(6,-26,0), "hd": Vector3(-4,58,0), "la": v.call(.05,.20,.52), "hp": g.hp + v.call(0,-.04,.10)})], [2, m.call({"hr": Vector3(6,-70,0), "sp": Vector3(6,-34,0), "hd": Vector3(-4,76,0), "la": v.call(-.26,.18,.44), "hp": g.hp + v.call(0,-.04,.10)})], [3, g]]
	c.kick = [[0, g], [.6, m.call({"hr": Vector3(-8,10,0), "sp": Vector3(6,6,0), "hd": Vector3(0,-10,0), "rf": v.call(-.10,.55,.22), "la": v.call(.2,.12,.3), "ra": v.call(-.34,.0,.1)})], [1, m.call({"hp": v.call(0,.02,.08), "hr": Vector3(-26,24,0), "sp": Vector3(6,0,0), "hd": Vector3(14,-22,0), "rf": v.call(.0,1.02,.80), "rp": -40.0, "la": v.call(.28,.06,.22), "ra": v.call(-.44,-.06,-.02)})], [2, m.call({"hp": v.call(0,.02,.10), "hr": Vector3(-28,30,0), "sp": Vector3(6,0,0), "hd": Vector3(14,-28,0), "rf": v.call(.08,1.06,.78), "rp": -40.0, "la": v.call(.28,.06,.22), "ra": v.call(-.44,-.06,-.02)})], [2.5, m.call({"rf": v.call(-.10,.4,.30), "hr": Vector3(-4,6,0), "hd": Vector3(0,0,0)})], [3, g]]
	c.sweep = [[0, g], [.6, m.call({"hp": v.call(0,-.40,-.04), "sp": Vector3(26,0,0), "rf": v.call(-.25,.05,-.05)})], [1, m.call({"hp": v.call(0,-.44,-.02), "hr": Vector3(-6,10,0), "sp": Vector3(24,-8,0), "hd": Vector3(-14,0,0), "rf": v.call(-.02,.10,.84), "rp": -30.0, "la": v.call(.3,-.1,.2), "ra": v.call(-.4,-.26,-.1)})], [2, m.call({"hp": v.call(0,-.44,-.02), "hr": Vector3(-6,30,0), "sp": Vector3(24,-8,0), "hd": Vector3(-14,-20,0), "rf": v.call(.22,.10,.78), "rp": -30.0, "la": v.call(.3,-.1,.2), "ra": v.call(-.4,-.26,-.1)})], [3, g]]
	c.uppercut = [[0, g], [.65, m.call({"hp": v.call(0,-.30,0), "hr": Vector3(8,-44,0), "sp": Vector3(22,-12,0), "ra": v.call(-.20,-.30,.18)})], [1, m.call({"hp": v.call(0,-.02,.12), "hr": Vector3(-6,24,0), "sp": Vector3(-6,20,0), "hd": Vector3(-14,-34,0), "ra": v.call(.12,.42,.42), "rp": 20.0})], [2, m.call({"hp": v.call(0,.03,.14), "hr": Vector3(-10,32,0), "sp": Vector3(-12,24,0), "hd": Vector3(-20,-40,0), "ra": v.call(.10,.58,.26), "rp": 30.0})], [3, g]]
	c.airkick = [[0, m.call({"lf": v.call(.12,.25,.2), "rf": v.call(-.12,.25,0)})], [1, m.call({"hr": Vector3(-24,26,0), "sp": Vector3(10,0,0), "hd": Vector3(10,-22,0), "rf": v.call(-.02,.62,.88), "rp": -40.0, "lf": v.call(.12,.42,-.02), "la": v.call(.3,.2,.2), "ra": v.call(-.42,.1,0)})], [2, m.call({"hr": Vector3(-20,26,0), "sp": Vector3(10,0,0), "hd": Vector3(10,-22,0), "rf": v.call(-.02,.55,.90), "rp": -40.0, "lf": v.call(.12,.42,-.02), "la": v.call(.3,.2,.2), "ra": v.call(-.42,.1,0)})], [3, m.call({"lf": v.call(.12,.12,.2), "rf": v.call(-.12,.08,0)})]]
	c.throw = [[0, g], [1, m.call({"hr": Vector3(10,0,0), "sp": Vector3(12,0,0), "hd": Vector3(-6,0,0), "la": v.call(.16,.12,.56), "ra": v.call(-.16,.12,.56), "hp": g.hp + v.call(0,0,.12)})], [1.6, m.call({"hr": Vector3(-14,20,0), "sp": Vector3(-16,20,0), "la": v.call(.20,.50,.26), "ra": v.call(-.10,.54,.22)})], [2.2, m.call({"hr": Vector3(16,-80,0), "sp": Vector3(30,-40,0), "la": v.call(.10,-.20,.46), "ra": v.call(-.08,-.16,.46), "hp": g.hp + v.call(0,-.10,0)})], [3, g]]
	# ---- powers (phase time)
	c.spin = [[0, g], [.7, m.call({"hp": v.call(0,-.18,0), "sp": Vector3(12,30,0), "ra": v.call(-.40,.0,.1)})], [1, u.call({"hp": v.call(0,-.06,0), "sp": Vector3(4,0,0), "la": v.call(.52,.12,.08), "ra": v.call(-.54,.10,.08), "lf": v.call(.16,0,.05), "rf": v.call(-.16,0,-.05)})], [2, u.call({"hp": v.call(0,-.02,0), "sp": Vector3(-4,0,0), "la": v.call(.50,.22,.08), "ra": v.call(-.52,.20,.08), "lf": v.call(.14,.0,.05), "rf": v.call(-.14,.0,-.05)})], [2.3, m.call({"hp": v.call(0,-.10,0), "sp": Vector3(16,0,0)})], [3, g]]
	c.whip = [[0, g], [.7, m.call({"hr": Vector3(-4,-60,0), "sp": Vector3(-8,-24,0), "hd": Vector3(0,70,0), "ra": v.call(-.42,.40,-.1)})], [1, m.call({"hr": Vector3(12,24,0), "sp": Vector3(14,20,0), "hd": Vector3(-10,-36,0), "ra": v.call(.12,.18,.60), "hp": g.hp + v.call(0,-.06,.14)})], [2, m.call({"hr": Vector3(12,24,0), "sp": Vector3(14,20,0), "hd": Vector3(-10,-36,0), "ra": v.call(.12,.16,.60), "hp": g.hp + v.call(0,-.06,.14)})], [2.4, m.call({"hr": Vector3(-6,-10,0), "sp": Vector3(-10,-10,0), "ra": v.call(-.16,.0,.14)})], [3, g]]
	var ride: Dictionary = u.call({"hp": v.call(0,-.14,-.02), "hr": Vector3(6,0,0), "sp": Vector3(10,0,0), "hd": Vector3(-10,0,0), "la": v.call(.26,-.06,.46), "ra": v.call(-.26,-.06,.46), "lf": v.call(.13,.26,.26), "rf": v.call(-.13,.26,.26)})
	c.ride = [[0, g], [.6, m.call({"hp": v.call(0,.10,0), "lf": v.call(.3,.3,.1), "rf": v.call(-.2,.2,0)})], [1, ride], [2, ride], [2.4, m.call({"hp": v.call(0,-.14,0), "sp": Vector3(18,0,0)})], [3, g]]
	c.lob = [[0, g], [.7, m.call({"hr": Vector3(-6,-50,0), "sp": Vector3(-10,-20,0), "hd": Vector3(0,64,0), "ra": v.call(-.34,.36,-.08)})], [1, m.call({"hr": Vector3(8,14,0), "sp": Vector3(12,14,0), "hd": Vector3(-6,-20,0), "ra": v.call(.02,.26,.56), "la": v.call(.3,-.1,.2)})], [1.5, m.call({"hr": Vector3(0,-20,0), "sp": Vector3(0,-6,0), "hd": Vector3(0,24,0), "ra": v.call(-.20,.36,.30), "la": v.call(.2,0,.3)})], [2, m.call({"hr": Vector3(8,14,0), "sp": Vector3(12,14,0), "hd": Vector3(-6,-20,0), "ra": v.call(.02,.24,.56), "la": v.call(.3,-.1,.2)})], [3, g]]
	c.swing = [[0, g], [.75, m.call({"hp": v.call(0,-.10,-.06), "hr": Vector3(-2,-74,0), "sp": Vector3(-6,-36,0), "hd": Vector3(0,92,0), "ra": v.call(-.44,.08,-.12), "la": v.call(.1,.0,.3)})], [1, m.call({"hr": Vector3(8,10,0), "sp": Vector3(10,14,0), "hd": Vector3(-6,-14,0), "ra": v.call(-.10,.10,.58), "hp": v.call(0,-.10,.12)})], [2, m.call({"hr": Vector3(8,60,0), "sp": Vector3(8,34,0), "hd": Vector3(-6,-74,0), "ra": v.call(.36,.06,.44), "hp": v.call(0,-.10,.12)})], [3, g]]
	c.idea = [[0, g], [.8, u.call({"hp": v.call(0,-.10,0), "sp": Vector3(14,0,0), "hd": Vector3(14,0,0), "ra": v.call(-.16,.34,.22), "la": v.call(.16,-.1,.3)})], [1, u.call({"hp": v.call(0,.03,0), "sp": Vector3(-8,0,0), "hd": Vector3(-14,0,0), "ra": v.call(-.18,.64,.12), "la": v.call(.34,-.12,.14), "lp": 10.0, "rp": 10.0})], [2, u.call({"sp": Vector3(-8,0,0), "hd": Vector3(-14,0,0), "ra": v.call(-.18,.64,.12), "la": v.call(.34,-.12,.14)})], [3, g]]
	c.rush = [[0, g], [1, m.call({"hr": Vector3(12,-44,0), "sp": Vector3(12,-14,0), "hd": Vector3(-14,52,0), "la": v.call(-.10,.17,.58), "lf": v.call(.12,.0,.34), "rf": v.call(-.12,.12,-.3)})], [1.25, m.call({"hr": Vector3(12,24,0), "sp": Vector3(12,16,0), "hd": Vector3(-14,-34,0), "ra": v.call(.12,.17,.58), "lf": v.call(.12,.12,-.2), "rf": v.call(-.12,0,.34)})], [1.5, m.call({"hr": Vector3(12,-44,0), "sp": Vector3(12,-14,0), "hd": Vector3(-14,52,0), "la": v.call(-.10,.17,.58), "lf": v.call(.12,.0,.34), "rf": v.call(-.12,.12,-.3)})], [1.75, m.call({"hr": Vector3(12,24,0), "sp": Vector3(12,16,0), "hd": Vector3(-14,-34,0), "ra": v.call(.12,.17,.58), "lf": v.call(.12,.12,-.2), "rf": v.call(-.12,0,.34)})], [2, m.call({"hr": Vector3(-6,24,0), "sp": Vector3(-6,20,0), "hd": Vector3(-14,-34,0), "ra": v.call(.12,.46,.42)})], [3, g]]
	c.stomp = [[0, g], [.75, u.call({"hp": v.call(0,.04,0), "sp": Vector3(-8,0,0), "rf": v.call(-.18,.62,.22), "la": v.call(.42,.36,.1), "ra": v.call(-.42,.36,.1)})], [1, u.call({"hp": v.call(0,-.30,.02), "sp": Vector3(24,0,0), "hd": Vector3(-18,0,0), "rf": v.call(-.24,0,.24), "lf": v.call(.24,0,-.04), "la": v.call(.42,-.22,.2), "ra": v.call(-.42,-.22,.2)})], [2, u.call({"hp": v.call(0,-.30,.02), "sp": Vector3(24,0,0), "hd": Vector3(-18,0,0), "rf": v.call(-.24,0,.24), "lf": v.call(.24,0,-.04), "la": v.call(.42,-.22,.2), "ra": v.call(-.42,-.22,.2)})], [3, g]]
	c.grab = [[0, g], [.7, m.call({"hp": v.call(0,-.24,-.06), "sp": Vector3(18,0,0), "hr": Vector3(0,-10,0), "hd": Vector3(-14,10,0), "la": v.call(.34,-.1,.1), "ra": v.call(-.34,-.1,.1)})], [1, m.call({"hp": v.call(0,-.16,.14), "hr": Vector3(18,0,0), "sp": Vector3(16,0,0), "hd": Vector3(-22,0,0), "la": v.call(.18,.10,.56), "ra": v.call(-.18,.10,.56), "lf": v.call(.14,.0,.42), "rf": v.call(-.14,.05,-.36)})], [2, m.call({"hp": v.call(0,-.10,.14), "hr": Vector3(10,0,0), "sp": Vector3(6,0,0), "hd": Vector3(-14,0,0), "la": v.call(.08,.20,.50), "ra": v.call(-.08,.20,.50), "lf": v.call(.14,0,.36), "rf": v.call(-.14,.05,-.3)})], [2.3, m.call({"hr": Vector3(-14,0,0), "sp": Vector3(-16,0,0), "hd": Vector3(0,0,0), "la": v.call(.16,.56,.16), "ra": v.call(-.16,.56,.16)})], [3, g]]
	c.palm = [[0, g], [.75, m.call({"hp": v.call(0,-.14,-.08), "hr": Vector3(0,-56,0), "sp": Vector3(0,-20,0), "hd": Vector3(0,74,0), "ra": v.call(-.26,-.02,.0), "la": v.call(.0,.10,.40)})], [1, m.call({"hp": v.call(0,-.16,.16), "hr": Vector3(8,26,0), "sp": Vector3(8,18,0), "hd": Vector3(-8,-38,0), "ra": v.call(.14,.12,.62), "la": v.call(.30,-.05,.05), "lf": g.lf + v.call(0,0,.14)})], [2, m.call({"hp": v.call(0,-.16,.16), "hr": Vector3(8,26,0), "sp": Vector3(8,18,0), "hd": Vector3(-8,-38,0), "ra": v.call(.14,.12,.62), "la": v.call(.30,-.05,.05), "lf": g.lf + v.call(0,0,.14)})], [3, g]]
	var med: Dictionary = u.call({"hp": v.call(0,-.12,0), "la": v.call(.34,-.30,.22), "ra": v.call(-.34,-.30,.22), "lf": v.call(-.10,.52,.22), "rf": v.call(.10,.50,.26), "hd": Vector3(4,0,0)})
	c.meditate = [[0, g], [1, med], [1.75, med], [1.85, u.call({"hp": v.call(0,.05,0), "sp": Vector3(-12,0,0), "hd": Vector3(-12,0,0), "la": v.call(.52,.26,.1), "ra": v.call(-.52,.26,.1), "lf": v.call(.16,.1,.1), "rf": v.call(-.16,.1,.1)})], [2, u.call({"hp": v.call(0,-.05,0), "sp": Vector3(-6,0,0), "la": v.call(.54,.16,.1), "ra": v.call(-.54,.16,.1)})], [3, g]]
	c.book = [[0, g], [.8, u.call({"hp": v.call(0,-.06,0), "sp": Vector3(14,0,0), "hd": Vector3(20,0,0), "la": v.call(.10,-.05,.34), "ra": v.call(-.10,-.05,.34)})], [1, m.call({"hr": Vector3(-4,0,0), "sp": Vector3(-4,0,0), "hd": Vector3(-4,0,0), "la": v.call(.12,.08,.50), "ra": v.call(-.12,.08,.50), "hp": v.call(0,-.10,0)})], [2, m.call({"hr": Vector3(-4,0,0), "sp": Vector3(-4,0,0), "hd": Vector3(-4,0,0), "la": v.call(.12,.10,.50), "ra": v.call(-.12,.10,.50), "hp": v.call(0,-.10,0)})], [3, g]]
	c.slam = [[0, g], [.75, m.call({"hp": v.call(0,.03,0), "hr": Vector3(-10,-10,0), "sp": Vector3(-16,0,0), "hd": Vector3(6,8,0), "la": v.call(.10,.60,.02), "ra": v.call(-.10,.60,.02)})], [1, m.call({"hp": v.call(0,-.16,.16), "hr": Vector3(16,0,0), "sp": Vector3(26,0,0), "hd": Vector3(-20,0,0), "la": v.call(.08,.16,.58), "ra": v.call(-.08,.16,.58)})], [2, m.call({"hp": v.call(0,-.24,.16), "hr": Vector3(18,0,0), "sp": Vector3(34,0,0), "hd": Vector3(-26,0,0), "la": v.call(.08,-.12,.52), "ra": v.call(-.08,-.12,.52)})], [3, g]]
	# ---- presentation
	c.win = [[0, u.call({"la": v.call(.28,.58,.08), "ra": v.call(-.28,.58,.08), "sp": Vector3(-8,0,0), "hd": Vector3(-10,0,0)})], [.22, u.call({"hp": v.call(0,-.10,0), "la": v.call(.30,.44,.16), "ra": v.call(-.30,.44,.16)})], [.44, u.call({"la": v.call(.28,.58,.08), "ra": v.call(-.28,.58,.08), "sp": Vector3(-8,0,0), "hd": Vector3(-10,0,0)})]]
	c.intro = [[0, u.call({})], [.5, u.call({"la": v.call(.08,.10,.30), "ra": v.call(-.08,.10,.30), "sp": Vector3(6,0,0), "hd": Vector3(10,0,0)})], [1.3, u.call({"la": v.call(.05,.12,.30), "ra": v.call(-.05,.12,.30), "sp": Vector3(12,0,0), "hd": Vector3(14,0,0)})], [1.8, u.call({"ra": v.call(-.24,.56,.14)})], [2.4, g]]
	c.stroll = []
	for i in 9:
		var t := i / 8.0 * TAU; c.stroll.append([i * .11, u.call({"hp": v.call(0, -.015 + .015 * cos(2 * t), 0), "hr": Vector3(2, 6 * sin(t), 0), "sp": Vector3(0, -10 * sin(t), 0), "lf": v.call(.09, maxf(0, .09 * cos(t)), .20 * sin(t)), "rf": v.call(-.09, maxf(0, -.09 * cos(t)), -.20 * sin(t)), "la": v.call(.28, -.36, .06 - .16 * sin(t)), "ra": v.call(-.28, -.36, .06 + .16 * sin(t))})])
	var sit: Dictionary = u.call({"hp": v.call(0,-.36,0), "sp": Vector3(-4,0,0), "la": v.call(.34,-.24,.26), "ra": v.call(-.34,-.24,.26), "lf": v.call(.14,0,.42), "rf": v.call(-.14,0,.42)})
	c.sit_down = [[0, u.call({})], [.25, u.call({"hp": v.call(0,-.16,-.04), "sp": Vector3(22,0,0), "hd": Vector3(-10,0,0)})], [.7, sit]]
	c.sit = [[0, sit], [.5, u.call({"hp": sit.hp, "sp": Vector3(-6,0,3), "hd": Vector3(-6,8,4), "la": sit.la, "ra": v.call(-.26,.44,.16), "lf": sit.lf, "rf": sit.rf})], [1.0, u.call({"hp": sit.hp, "sp": Vector3(-6,0,-3), "hd": Vector3(-6,-8,-4), "la": sit.la, "ra": v.call(-.44,.40,.16), "lf": sit.lf, "rf": sit.rf})], [1.5, u.call({"hp": sit.hp, "sp": Vector3(-6,0,3), "hd": Vector3(-6,8,4), "la": sit.la, "ra": v.call(-.26,.44,.16), "lf": sit.lf, "rf": sit.rf})], [2.0, sit], [2.8, u.call({"hp": sit.hp, "sp": Vector3(6,0,0), "hd": Vector3(12,0,0), "la": v.call(.05,.08,.28), "ra": v.call(-.05,.08,.28), "lf": sit.lf, "rf": sit.rf})], [3.6, u.call({"hp": sit.hp, "sp": Vector3(2,0,0), "hd": Vector3(4,0,0), "la": v.call(.05,.08,.28), "ra": v.call(-.05,.08,.28), "lf": sit.lf, "rf": sit.rf})], [4.2, sit]]
	return c

const LOOPS := ["idle", "walk_f", "walk_b", "side", "dizzy", "win", "stroll", "sit"]

static func library(id: String, sk: Skeleton3D, style: String) -> AnimationLibrary:
	if _cache.has(id): return _cache[id]
	var lib := AnimationLibrary.new(); var cl := clips(style)
	for n in cl:
		lib.add_animation(n, _bake(sk, cl[n], n in LOOPS))
		lib.add_animation(n + "_m", _bake(sk, cl[n].map(func(k): return [k[0], mirror(k[1])]), n in LOOPS))
	_cache[id] = lib; return lib

## fighters on the right use mirrored poses, so both chests stay open to the camera
static func mirror(d: Dictionary) -> Dictionary:
	var f := func(v: Vector3) -> Vector3: return v * Vector3(-1, 1, 1)
	var r := func(v: Vector3) -> Vector3: return v * Vector3(1, -1, -1)
	return {"hp": f.call(d.hp), "hr": r.call(d.hr), "sp": r.call(d.sp), "hd": r.call(d.hd), "la": f.call(d.ra), "ra": f.call(d.la), "lf": f.call(d.rf), "rf": f.call(d.lf), "lp": d.rp, "rp": d.lp, "eb": d.eb}

static func _bake(sk: Skeleton3D, keys: Array, loop: bool) -> Animation:
	var a := Animation.new(); a.length = maxf(keys[-1][0], .05); a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var tr := []
	for b in BONES:
		var i := a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(i, NodePath("Skeleton3D:" + b)); a.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC); tr.append(i)
	var hp := a.add_track(Animation.TYPE_POSITION_3D); a.track_set_path(hp, NodePath("Skeleton3D:hips"))
	# sample between goals too, so hands travel in straight lines and feet stay planted
	for k in keys.size():
		var subs := 3 if k + 1 < keys.size() else 1
		for s in subs:
			var w := s / float(subs); var d: Dictionary = keys[k][1]; var t: float = keys[k][0]
			if s > 0:
				var q := w * w * (3 - 2 * w); d = _mix(d, keys[k + 1][1], q); t = lerpf(t, keys[k + 1][0], w)
			var r := solve(sk, d)
			for i in BONES.size(): a.rotation_track_insert_key(tr[i], t, r[0][i])
			a.position_track_insert_key(hp, t, r[1])
	return a

static func _mix(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var o := {}
	for k in a: o[k] = lerp(a[k], b[k], w)
	return o

static func _e(v: Vector3) -> Basis:
	return Basis.from_euler(v * PI / 180.0)

static func _frame(d: Vector3, p: Vector3) -> Basis:
	var x := d.normalized(); var y := p - x * p.dot(x)
	if y.length() < .001: y = Vector3.UP - x * x.y
	y = y.normalized(); return Basis(x, y, x.cross(y))

## returns [local rotations per bone, hips position]
static func solve(sk: Skeleton3D, d: Dictionary) -> Array:
	var o := {}
	for b in BONES: o[b] = sk.get_bone_rest(sk.find_bone(b)).origin
	var g := {}; var pos := {}
	g.hips = _e(d.hr); pos.hips = o.hips + d.hp
	g.spine = g.hips * _e(d.sp * .5); pos.spine = pos.hips + g.hips * o.spine
	g.chest = g.spine * _e(d.sp * .5); pos.chest = pos.spine + g.spine * o.chest
	g.neck = g.chest * _e(d.hd * .35); pos.neck = pos.chest + g.chest * o.neck
	g.head = g.neck * _e(d.hd * .65)
	for s in ["l", "r"]:
		var sg := 1.0 if s == "l" else -1.0
		var ua: String = "upper_arm_" + s; var la: String = "lower_arm_" + s; var ha: String = "hand_" + s
		var sh: Vector3 = pos.chest + g.chest * o[ua]; var tgt: Vector3 = pos.chest + g.chest * (d[s + "a"] as Vector3)
		var pole: Vector3 = g.chest * Vector3(sg * d.eb, -1.0, -.45)
		var r := _ik(sh, tgt, o[la], o[ha], pole, Vector3(0, 0, -1))
		g[ua] = r[0]; g[la] = r[1]; g[ha] = r[1]
		var th: String = "thigh_" + s; var si: String = "shin_" + s; var fo: String = "foot_" + s
		var hj: Vector3 = pos.hips + g.hips * o[th]; var f: Vector3 = d[s + "f"]
		var ank: float = o.hips.y + o[th].y + o[si].y + o[fo].y
		var kp: Vector3 = Basis(Vector3.UP, deg_to_rad(d.hr.y * .6)) * Vector3(sg * .22, .15, 1.0)
		if absf(d.hr.x) > 50: kp = g.hips * Vector3(sg * .2, .1, 1)
		var q := _ik(hj, Vector3(f.x, ank + f.y, f.z), o[si], o[fo], kp, Vector3(0, 0, 1))
		g[th] = q[0]; g[si] = q[1]
		var pitch: float = d[s + "p"]
		g[fo] = (_e(Vector3(pitch, d.hr.y * .35, 0)) if absf(d.hr.x) <= 50 else g[si] * _e(Vector3(pitch * .3, 0, 0)))
	var par := {"spine":"hips","chest":"spine","neck":"chest","head":"neck","upper_arm_l":"chest","lower_arm_l":"upper_arm_l","hand_l":"lower_arm_l","upper_arm_r":"chest","lower_arm_r":"upper_arm_r","hand_r":"lower_arm_r","thigh_l":"hips","shin_l":"thigh_l","foot_l":"shin_l","thigh_r":"hips","shin_r":"thigh_r","foot_r":"shin_r"}
	var out := []
	for b in BONES: out.append(((g[par[b]].inverse() * g[b]) if par.has(b) else g[b]).orthonormalized().get_rotation_quaternion())
	return [out, pos.hips]

static func _ik(s: Vector3, t: Vector3, o1: Vector3, o2: Vector3, pole: Vector3, rest_pole: Vector3) -> Array:
	var l1 := o1.length(); var l2 := o2.length(); var v := t - s; var L := clampf(v.length(), absf(l1 - l2) + .02, (l1 + l2) * .995); var n := v.normalized() if v.length() > .001 else Vector3.DOWN
	var p := pole - n * pole.dot(n)
	p = p.normalized() if p.length() > .001 else Vector3.BACK
	var a := (l1 * l1 + L * L - l2 * l2) / (2 * L); var h := sqrt(maxf(0, l1 * l1 - a * a))
	var e := s + n * a + p * h; var w := s + n * L
	return [_frame(e - s, p) * _frame(o1, rest_pole).inverse(), _frame(w - e, p) * _frame(o2, rest_pole).inverse()]
