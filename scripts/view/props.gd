class_name Props
extends RefCounted
## Signature props from the design sheets. They hang on hand sockets, never on the body mesh.
static func make(id: String) -> Node3D:
	var n := Node3D.new(); n.name = "prop_" + id
	match id:
		"broom": # held across the grip, bristles forward
			Mk.cyl(n, .016, .016, .75, Color("a9814f"), Vector3(0, 0, .12), Vector3(90, 0, 0), 8); Mk.cyl(n, .032, .03, .07, Color("7a5a34"), Vector3(0, 0, .51), Vector3(90, 0, 0), 10)
			Mk.cyl(n, .03, .13, .42, Color("b08a4c"), Vector3(0, 0, .74), Vector3(90, 0, 0), 12); Mk.cyl(n, .02, .10, .46, Color("c9a565"), Vector3(0, 0, .77), Vector3(90, 0, 0), 9)
		"scarf":
			for i in 7: Mk.box(n, Vector3(.11, .02, .62), Color("8a2030") if i % 2 == 0 else Color("241c1e"), Vector3(0, 0, .3 + i * .6))
			for i in 5: Mk.box(n, Vector3(.012, .012, .16), Color("8a2030"), Vector3(-.044 + i * .022, 0, 4.25))
		"scooter":
			var b := Color("2f7fe0"); Mk.box(n, Vector3(.30, .10, .55), b, Vector3(0, .22, .05)); Mk.box(n, Vector3(.30, .30, .42), b, Vector3(0, .42, -.38)); Mk.box(n, Vector3(.26, .10, .56), Color("20242e"), Vector3(0, .62, -.36))
			Mk.box(n, Vector3(.34, .56, .10), b, Vector3(0, .50, .42), Vector3(-14, 0, 0)); Mk.cyl(n, .02, .02, .5, Color("9aa3b0"), Vector3(0, .80, .38), Vector3(-14, 0, 0)); Mk.cyl(n, .02, .02, .62, Color("20242e"), Vector3(0, 1.02, .34), Vector3(0, 0, 90))
			Mk.ball(n, .09, Mk.mat(Color("bfeaff"), 2.0), Vector3(0, .88, .44)); 
			for z in [.62, -.52]:
				Mk.cyl(n, .19, .19, .10, Color("16181e"), Vector3(0, .19, z), Vector3(0, 0, 90), 20); Mk.cyl(n, .10, .10, .11, Color("c9d2dc"), Vector3(0, .19, z), Vector3(0, 0, 90), 12)
			Mk.box(n, Vector3(.36, .03, .9), Mk.mat(Color("49d4ff"), 2.5), Vector3(0, .15, 0))
		"jhola":
			Mk.ball(n, .24, Color("a58d68"), Vector3(0, -.42, .02), Vector3(1.05, 1.0, .55)); Mk.box(n, Vector3(.42, .10, .20), Color("8f7853"), Vector3(0, -.24, .02))
			for s in [-1, 1]: Mk.cyl(n, .012, .012, .34, Color("8f7853"), Vector3(s * .10, -.10, .02), Vector3(0, 0, s * 28), 6)
		"lantern":
			var br := Color("9a7432"); Mk.cyl(n, .10, .08, .05, br, Vector3(0, -.40, 0)); Mk.cyl(n, .075, .075, .17, Mk.mat(Color(1, .86, .45, .75), 2.2), Vector3(0, -.29, 0)); Mk.cyl(n, .08, .05, .06, br, Vector3(0, -.17, 0)); Mk.ball(n, .035, Mk.mat(Color("fff0b0"), 4.0), Vector3(0, -.31, 0), Vector3(.7, 1.6, .7))
			for s in [-1, 1]: Mk.cyl(n, .008, .008, .28, br, Vector3(s * .095, -.28, 0), Vector3.ZERO, 6)
			Mk.ring(n, .09, .105, br, Vector3(0, -.10, 0), Vector3(90, 0, 0))
		"grapes":
			var rows := [4, 5, 4, 3, 2, 1]
			for r in rows.size():
				for k in rows[r]: Mk.ball(n, .042, Color("9bd03a") if (k + r) % 2 else Color("7fb82a"), Vector3(cos(TAU * k / rows[r] + r) * .012 * rows[r], -.08 - r * .055, sin(TAU * k / rows[r] + r) * .012 * rows[r]), Vector3.ONE, 8)
			Mk.cyl(n, .008, .008, .10, Color("6b5a2a"), Vector3(0, -.02, 0), Vector3.ZERO, 6)
		"ledger": _book(n, Color("7a1e28"), Color("f1dfae"), Color("e8b63a"), Vector3(.30, .05, .40))
		"dictionary": _book(n, Color("5a3a22"), Color("efe4c8"), Color("d2a24a"), Vector3(.28, .10, .36))
		"kulhad": Mk.cyl(n, .07, .10, .17, Color("b4683a"), Vector3.ZERO, Vector3.ZERO, 14); Mk.cyl(n, .085, .085, .01, Color("8a5526"), Vector3(0, .086, 0)); 
	Mk.shadow_off(n)
	return n

static func _book(n: Node3D, c: Color, page: Color, trim: Color, s: Vector3) -> void:
	Mk.box(n, Vector3(s.x * .94, s.y * .8, s.z * .94), page, Vector3(.006, 0, 0)); Mk.box(n, Vector3(s.x, .012, s.z), c, Vector3(0, s.y * .46, 0)); Mk.box(n, Vector3(s.x, .012, s.z), c, Vector3(0, -s.y * .46, 0)); Mk.box(n, Vector3(.014, s.y, s.z), c, Vector3(-s.x * .5, 0, 0)); Mk.cyl(n, .06, .06, .004, trim, Vector3(0, s.y * .46 + .008, 0))

## what a thrown power looks like in flight
static func shot(fx: String, n_: int, col: Color) -> Node3D:
	var n := Node3D.new()
	match fx:
		"rosogolla": Mk.ball(n, .14, Color("fff8ea")); Mk.ball(n, .19, Color(1, .95, .8, .25))
		"kulhad": var k := make("kulhad"); k.scale = Vector3.ONE * 1.6; n.add_child(k)
		"fire": Mk.ball(n, .24, Mk.mat(Color("ffd060"), 3.0)); Mk.ball(n, .34, Mk.mat(Color(1, .45, .08, .55), 2.0), Vector3(0, 0, -.12), Vector3(1, 1, 1.6)); Mk.ball(n, .28, Mk.mat(Color(1, .25, .05, .35), 2.0), Vector3(0, 0, -.42), Vector3(.8, .8, 1.8))
		"grape": Mk.ball(n, .085, Color("9bd03a"))
		"coin": Mk.cyl(n, .20, .20, .04, Mk.mat(Color("f7c92a"), .7), Vector3.ZERO, Vector3(0, 0, 90), 20); Mk.label(n, "₹", 90, Color("7a4a00"), Vector3.ZERO, true, false)
		"words": Mk.label(n, ["Floccinaucinihilipilification", "Farrago", "Lalochezia", "Sesquipedalian", "Kerfuffle"][n_ % 5], 64, [Color("ff6ad5"), Color("6ae0ff"), Color("ffe14a"), Color("8aff7a"), Color("ff9a4a")][n_ % 5], Vector3.ZERO, true, false)
		_: Mk.ball(n, .16, Mk.mat(col, 2.0))
	Mk.shadow_off(n); return n

static func chair() -> Node3D: ## fictional "Sansad" throne: carved wood, green cushions, brass wheel motif
	var n := Node3D.new(); var w := Color("5a3018"); var g := Color("1f7a4a"); var br := Mk.mat(Color("e0b040"), .25)
	Mk.box(n, Vector3(.86, .10, .74), w, Vector3(0, .40, 0)); Mk.box(n, Vector3(.70, .09, .62), g, Vector3(0, .485, .03)); Mk.box(n, Vector3(.90, 1.15, .10), w, Vector3(0, 1.02, -.36), Vector3(-6, 0, 0)); Mk.box(n, Vector3(.68, .82, .05), g, Vector3(0, .98, -.30), Vector3(-6, 0, 0))
	Mk.cyl(n, .30, .30, .10, w, Vector3(0, 1.66, -.43), Vector3(84, 0, 0), 24); Mk.ring(n, .19, .23, br, Vector3(0, 1.67, -.37), Vector3(84, 0, 0))
	for i in 8: Mk.box(n, Vector3(.38, .014, .014), br, Vector3(0, 1.67, -.37), Vector3(-6, 0, i * 22.5))
	for s in [-1, 1]:
		Mk.box(n, Vector3(.10, .07, .66), w, Vector3(s * .42, .72, .02)); Mk.box(n, Vector3(.08, .28, .08), w, Vector3(s * .42, .56, .30)); Mk.ball(n, .06, br, Vector3(s * .42, .74, .36)); Mk.ball(n, .07, br, Vector3(s * .44, 1.62, -.42))
		for z in [-.30, .30]: Mk.cyl(n, .035, .055, .36, w, Vector3(s * .36, .18, z), Vector3.ZERO, 10)
	return n
