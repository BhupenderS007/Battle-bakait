extends SceneTree
## One scripted player for tests/test_net.sh. -- port=N role=NAME file=shared-dir
var o = {}; var N; var info = {}; var errs = []; var sim; var over = false; var began = 0; var bad = 0; var n = 0
func _init(): go.call_deferred()
func ok(c, t): n += 1; print(("ok   " if c else "FAIL ") + "[%s] %s" % [o.role, t]); if not c: bad += 1
func until(f, secs = 8.0):
	var t = Time.get_ticks_msec(); while not f.call(): 
		if Time.get_ticks_msec() - t > secs * 1000: return false
		await process_frame
	return true
func say(k, v = "1"): var f = FileAccess.open(o.file + "/" + k, FileAccess.WRITE); f.store_string(str(v)); f.close()
func hear(k, s = 25.0): await until(func(): return FileAccess.file_exists(o.file + "/" + k) and FileAccess.get_file_as_string(o.file + "/" + k) != "", s); return FileAccess.get_file_as_string(o.file + "/" + k)
func done(): print("[%s] %d checks, %d failures" % [o.role, n, bad]); quit(1 if bad else 0)
func fight(): # press buttons like a person would, from snapshots only
	var ai = load("res://scripts/core/ai.gd").new(2, hash(o.role))
	while not over: 
		await physics_frame
		if sim.phase == 4: over = true
		elif N.up: N.send_input(ai.decide(sim, sim.get_meta("you")))
func go():
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	N = root.get_node("Net"); Engine.max_fps = 60; N.room.connect(func(d): info = d); N.error.connect(func(m): errs.append(m))
	N.started.connect(func(d): sim = load("res://scripts/core/fight_sim.gd").new(); sim.setup(d.teams); sim.set_meta("you", d.you); sim.set_meta("teams", d.teams); began += 1); N.snap.connect(func(s): if sim: sim.apply_snapshot(s))
	N.join_server("127.0.0.1", int(o.port), o.role); ok(await until(func(): return N.up and N.token != ""), "connects")
	call(o.role)
func host():
	N.send({"t": "create", "size": 99}); await until(func(): return not info.is_empty()); ok(info.size == 2, "a request for 99 per team becomes 2"); ok(info.code.length() == 6, "gets a 6-character code"); say("code", info.code)
	ok(await until(func(): return info.players.size() == 4, 25), "four players in the room"); N.send({"t": "start"}); await until(func(): return errs.size() > 0); ok(errs.size() > 0 and info.state == "lobby", "cannot start while players are not ready"); say("full")
	N.send({"t": "pick", "ch": "CHAR_99"}); N.send({"t": "pick", "ch": "CHAR_06"}); await until(func(): return info.players[info.you].ch == "CHAR_06"); ok(info.players[info.you].ch == "CHAR_06", "unknown fighter ignored, real one accepted")
	N.send({"t": "opt", "arena": "rally"}); ok(await until(func(): return info.players.filter(func(p): return p.ready).size() == 3, 15), "others become ready"); N.send({"t": "start"}); ok(await until(func(): return sim != null), "match starts"); ok(sim.fs.size() == 4 and sim.team_size(0) == 2 and sim.team_size(1) == 2, "two against two")
	for i in 90: await physics_frame
	say("gone"); N.close(); print("[host] left mid-match"); done()
func p2():
	N.send({"t": "join", "code": "ZZZZZZ"}); await until(func(): return errs.size() > 0); ok(errs.size() == 1, "wrong code refused"); N.send({"t": "join", "code": (await hear("code")).to_lower()}); ok(await until(func(): return not info.is_empty()), "joins with the code"); await hear("full")
	var team = info.players[info.you].team; N.send({"t": "seat", "team": 1 - team}); await until(func(): return errs.size() > 1); ok(errs.size() > 1 and info.players[info.you].team == team, "third player on a team refused"); N.send({"t": "start"}); await until(func(): return errs.size() > 2); ok(info.state == "lobby", "only the host can start"); N.send({"t": "ready", "on": true}); ok(await until(func(): return sim != null, 20), "match starts")
	await hear("gone"); ok(await until(func(): return info.players.size() == 3 and info.players.filter(func(p): return p.host).size() == 1), "host leaves: match goes on, someone else is host"); var t = sim.time; await fight(); ok(sim.winner in [0, 1], "match reaches a result"); say("result2", "%d %s" % [sim.winner, sim.score]); var r = await hear("result3"); ok(r == "%d %s" % [sim.winner, sim.score], "both clients agree on the result: " + r); done()
func p3():
	N.send({"t": "join", "code": await hear("code")}); ok(await until(func(): return not info.is_empty()), "joins"); await hear("full"); N.send({"t": "ready", "on": true}); ok(await until(func(): return sim != null, 20), "match starts"); await hear("gone"); var me = info.players[info.you].ch; N.sever(); ok(not N.up, "connection cut"); ok(await until(func(): return N.up and began == 2, 12), "reconnects into the running match"); ok(info.players[info.you].ch == me, "same seat and fighter as before"); await fight(); say("result3", "%d %s" % [sim.winner, sim.score]); await hear("result2"); done()
func p4():
	N.send({"t": "join", "code": await hear("code")}); ok(await until(func(): return not info.is_empty()), "joins"); await hear("full"); N.send({"t": "ready", "on": true}); await until(func(): return sim != null, 20); ok(sim != null, "match starts"); await fight(); ok(sim.winner in [0, 1], "sees the result"); done()
func p5():
	await hear("full"); N.send({"t": "join", "code": await hear("code")}); await until(func(): return errs.size() > 0); ok(errs.size() > 0 and info.is_empty(), "fifth player refused: room is full")
	N.peer.send(0, PackedByteArray([1, 2, 3, 255, 0, 9]), 1); N.send({"t": 5}); N.send({"t": "inp", "b": "x"}); N.send({"t": "seat", "team": {}}); N.send({"t": "create", "size": "abc"}); ok(await until(func(): return not info.is_empty()), "server survives malformed messages"); ok(info.get("size") == 1, "bad size falls back to 1 v 1"); N.send({"t": "opt", "bots": true}); N.send({"t": "start"}); ok(await until(func(): return sim != null), "second room runs beside the first, with a bot"); done()
