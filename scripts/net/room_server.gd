class_name RoomServer
extends Node
## Authoritative private-room server. Runs headless (`-- --server`) or inside the app for LAN play.
## Clients only send button states and lobby requests; health, hits and results are decided here.
const VERSION := 1
const ALPHA := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const HOLD_SEAT := 45.0
var host := ENetConnection.new(); var rooms := {}; var peers := {}; var tokens := {}; var data_dir := ""; var crypto := Crypto.new(); var overrides := {}; var cfg := {"max_rooms": 50, "maintenance": false}; var stamp := -1; var running := false; var acc := 0.0; var joins := {}

class P: ## one connected or recently connected person
	var peer: ENetPacketPeer; var ip := ""; var token := ""; var name := "खिलाड़ी"; var room := ""; var hello := false; var msgs := 0; var win := 0.0; var away := 0.0; var strikes := 0
class Seat:
	var p: P; var team := 0; var ch := ""; var ready := false; var bits := 0; var idx := -1; var ai := FightAI.new(1)
class Room:
	var code := ""; var size := 1; var seats: Array[Seat] = []; var host: P; var arena := "sansad"; var bots := false; var sim: FightSim; var state := "lobby"; var fill := []; var empty := 0.0; var tick := 0; var over := 0.0

func start(port: int, dir := "", cert := "", key := "") -> int:
	data_dir = dir; load_overrides(true)
	var e := host.create_host_bound("*", port, 128, 3)
	if e != OK: return e
	host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	if cert != "" and key != "":
		var k := CryptoKey.new(); var c := X509Certificate.new()
		if k.load(key) != OK or c.load(cert) != OK or host.dtls_server_setup(TLSOptions.server(k, c)) != OK: return ERR_CANT_CREATE
	running = true; return OK

func stop() -> void:
	if not running: return
	for id in peers: peers[id].peer.peer_disconnect_now()
	host.destroy(); running = false; rooms.clear(); peers.clear()

func load_overrides(first := false) -> void:
	if data_dir == "": return
	var f := data_dir.path_join("overrides.json"); var m := FileAccess.get_modified_time(f) if FileAccess.file_exists(f) else 0
	if m == stamp and not first: return
	stamp = m; var j = JSON.parse_string(FileAccess.get_file_as_string(f)) if m else {}
	if typeof(j) != TYPE_DICTIONARY: return
	overrides = j.get("game", {}); cfg.max_rooms = clampi(int(j.get("rooms", {}).get("max_rooms", 50)), 1, 500); cfg.maintenance = bool(j.get("rooms", {}).get("maintenance", false)); GameData.apply_overrides(overrides)

func _send(p: P, d: Dictionary, unreliable := false) -> void:
	if p.peer and p.peer.get_state() == ENetPacketPeer.STATE_CONNECTED and p.away <= 0: p.peer.send(1 if unreliable else 0, var_to_bytes(d), ENetPacketPeer.FLAG_UNRELIABLE_FRAGMENT if unreliable else ENetPacketPeer.FLAG_RELIABLE)
func _err(p: P, m: String) -> void: _send(p, {"t": "err", "m": m})

func _physics_process(dt: float) -> void:
	if not running: return
	while true:
		var e: Array = host.service(0)
		if e[0] == ENetConnection.EVENT_NONE or e[0] == ENetConnection.EVENT_ERROR: break
		var pr: ENetPacketPeer = e[1]
		match e[0]:
			ENetConnection.EVENT_CONNECT: var p := P.new(); p.peer = pr; p.ip = pr.get_remote_address(); peers[pr] = p
			ENetConnection.EVENT_DISCONNECT:
				if peers.has(pr):
					var q: P = peers[pr]; peers.erase(pr)
					if e[2] == 1: _leave(q, false) # said goodbye: free the seat at once
					else: _gone(q)
			ENetConnection.EVENT_RECEIVE:
				var b := pr.get_packet()
				if peers.has(pr): _packet(peers[pr], b)
	for c in rooms.keys(): _tick(rooms[c], dt)

func _packet(p: P, b: PackedByteArray) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - p.win > 1.0: p.win = now; p.msgs = 0
	p.msgs += 1
	if p.strikes > 200: p.peer.peer_disconnect(); return
	if p.msgs > 150 or b.size() > 2048: # flood or oversized packet
		p.strikes += 1
		return
	if b.size() < 8: p.strikes += 20; return
	var d = bytes_to_var(b)
	if typeof(d) != TYPE_DICTIONARY or typeof(d.get("t")) != TYPE_STRING: p.strikes += 20; return
	if not p.hello and d.t != "hello": return
	match d.t:
		"hello": _hello(p, d)
		"create": _create(p, d)
		"join": _join(p, d)
		"seat": _seat(p, d)
		"pick": _pick(p, d)
		"ready": _ready_up(p, d)
		"opt": _opt(p, d)
		"start": _start(p)
		"inp":
			var s := _seat_of(p)
			if s and typeof(d.get("b")) == TYPE_INT: s.bits = d.b & 0x1FFF
		"leave": _leave(p, true)
		"lobby":
			var r := _room(p)
			if r and r.state == "over": _to_lobby(r)

static func clean_name(s) -> String:
	var o := ""
	for ch in str(s).substr(0, 40):
		if ch.unicode_at(0) >= 32 and not ch in "[]<>{}\\\"": o += ch
	o = o.strip_edges().substr(0, 14); return o if o != "" else "खिलाड़ी"

func _hello(p: P, d: Dictionary) -> void:
	if p.hello: return
	if d.get("v") != VERSION: _err(p, "गेम का वर्ज़न अलग है। अपडेट कीजिए।"); return
	load_overrides(); p.name = clean_name(d.get("name", "")); var tk = d.get("token", "")
	if typeof(tk) == TYPE_STRING and tokens.has(tk): # reconnect: the new connection takes over the held seat
		var old: P = tokens[tk]
		if old.away > 0:
			old.peer = p.peer; old.ip = p.ip; old.away = 0; old.hello = true; peers[p.peer] = old; _send(old, {"t": "welcome", "token": old.token, "o": overrides, "back": true}); var r := _room(old)
			if r:
				_state(r); if_playing(r, old)
			return
	if cfg.maintenance: _err(p, "सर्वर की मरम्मत चल रही है। थोड़ी देर में आइए।"); return
	p.token = crypto.generate_random_bytes(16).hex_encode(); tokens[p.token] = p; p.hello = true; _send(p, {"t": "welcome", "token": p.token, "o": overrides})

func if_playing(r: Room, p: P) -> void:
	if r.sim: _send(p, {"t": "start", "teams": r.fill, "arena": r.arena, "you": _seat_of(p).idx, "names": _names(r)}); _send(p, {"t": "snap", "s": r.sim.snapshot()})

func _limited(p: P) -> bool: ## slows room-code guessing and room spam per address
	var now := Time.get_ticks_msec() / 1000.0; var l: Array = joins.get(p.ip, []).filter(func(x): return now - x < 60.0); l.append(now); joins[p.ip] = l; return l.size() > 20

func _create(p: P, d: Dictionary) -> void:
	if p.room != "": return
	if cfg.maintenance: _err(p, "सर्वर की मरम्मत चल रही है।"); return
	if _limited(p) or rooms.size() >= cfg.max_rooms: _err(p, "अभी और कमरे नहीं बन सकते।"); return
	var r := Room.new(); r.size = clampi(int(d.get("size", 1)) if typeof(d.get("size")) in [TYPE_INT, TYPE_FLOAT] else 1, 1, int(GameData.balance.max_team_size))
	while r.code == "" or rooms.has(r.code):
		r.code = ""
		for b in crypto.generate_random_bytes(6): r.code += ALPHA[b % ALPHA.length()]
	rooms[r.code] = r; r.host = p; _enter(r, p)

func _count(r: Room, t: int) -> int: return r.seats.filter(func(s): return s.team == t).size()

func _join(p: P, d: Dictionary) -> void:
	if p.room != "": return
	if _limited(p): _err(p, "बहुत कोशिशें हुईं। एक मिनट रुकिए।"); return
	var c := str(d.get("code", "")).to_upper().strip_edges()
	if not rooms.has(c): _err(p, "यह कमरा नहीं मिला। कोड जाँचिए।"); return
	var r: Room = rooms[c]
	if r.state != "lobby": _err(p, "इस कमरे में मुकाबला चल रहा है।"); return
	if r.seats.size() >= r.size * 2: _err(p, "कमरा भर चुका है।"); return
	_enter(r, p)

func _enter(r: Room, p: P) -> void:
	var s := Seat.new(); s.p = p; s.team = 0 if _count(r, 0) <= _count(r, 1) else 1; s.ch = GameData.roster[r.seats.size() % GameData.roster.size()].id; p.room = r.code; r.seats.append(s); _state(r)

func _room(p: P) -> Room: return rooms.get(p.room)
func _seat_of(p: P) -> Seat:
	var r := _room(p)
	if r:
		for s in r.seats:
			if s.p == p: return s
	return null

func _seat(p: P, d: Dictionary) -> void:
	var r := _room(p); var s := _seat_of(p); var t = d.get("team")
	if r == null or r.state != "lobby" or not (t is int and t in [0, 1]) or t == s.team: return
	if _count(r, t) >= r.size: _err(p, "यह टीम भरी हुई है (ज़्यादा से ज़्यादा %d)" % r.size); return
	s.team = t; s.ready = false; _state(r)
func _pick(p: P, d: Dictionary) -> void:
	var r := _room(p); var s := _seat_of(p)
	if r and r.state == "lobby" and typeof(d.get("ch")) == TYPE_STRING and GameData.has_fighter(d.ch): s.ch = d.ch; _state(r)
func _ready_up(p: P, d: Dictionary) -> void:
	var r := _room(p)
	if r and r.state == "lobby": _seat_of(p).ready = bool(d.get("on", false)); _state(r)
func _opt(p: P, d: Dictionary) -> void:
	var r := _room(p)
	if r == null or r.host != p or r.state != "lobby": return
	if typeof(d.get("arena")) == TYPE_STRING and GameData.arena(d.arena).id == d.arena: r.arena = d.arena
	if d.has("bots"): r.bots = bool(d.bots)
	_state(r)

func _start(p: P) -> void:
	var r := _room(p)
	if r == null or r.host != p: _err(p, "सिर्फ़ होस्ट शुरू कर सकता है।"); return
	if r.state != "lobby": return
	for s in r.seats: if not s.ready and s.p != p: _err(p, "सब खिलाड़ी तैयार नहीं हैं।"); return
	if not r.bots and r.seats.size() < r.size * 2: _err(p, "खिलाड़ी कम हैं। बॉट चालू कीजिए या इंतज़ार कीजिए।"); return
	var teams := [[], []]; var i := 0
	for t in 2:
		for s in r.seats: if s.team == t: s.idx = i; i += 1; teams[t].append(s.ch)
		while teams[t].size() < r.size: teams[t].append(GameData.roster[randi() % GameData.roster.size()].id); i += 1
	var sim := FightSim.new(); var err := sim.setup(teams)
	if err != "": _err(p, err); return
	r.sim = sim; r.fill = teams; r.state = "play"; r.tick = 0
	for s in r.seats: s.bits = 0; if_playing(r, s.p)
	_state(r)

func _names(r: Room) -> Dictionary:
	var o := {}
	for s in r.seats: o[s.idx] = s.p.name
	return o

func _tick(r: Room, dt: float) -> void:
	var online := 0
	for s in r.seats.duplicate():
		if s.p.away > 0:
			s.p.away += dt
			if s.p.away > HOLD_SEAT: _leave(s.p, false)
		else: online += 1
	r.empty = r.empty + dt if online == 0 else 0.0
	if r.empty > HOLD_SEAT + 5 or r.seats.is_empty(): _close(r); return
	if r.state != "play": return
	var inp := []; inp.resize(r.sim.fs.size()); inp.fill(-1)
	for s in r.seats: if s.p.away <= 0: inp[s.idx] = s.bits
	for i in inp.size():
		if inp[i] < 0:
			if not r.has_meta("ai%d" % i): r.set_meta("ai%d" % i, FightAI.new(1))
			inp[i] = r.get_meta("ai%d" % i).decide(r.sim, i)
	r.sim.step(inp); r.tick += 1; var ev := r.sim.take_events()
	if ev.size(): for s in r.seats: _send(s.p, {"t": "ev", "e": ev})
	if r.tick % 2 == 0:
		var sn := {"t": "snap", "s": r.sim.snapshot()}
		for s in r.seats: _send(s.p, sn, true)
	if r.sim.phase == FightSim.Ph.MATCH_END:
		r.state = "over"
		for s in r.seats: _send(s.p, {"t": "snap", "s": r.sim.snapshot()})
		_state(r)

func _to_lobby(r: Room) -> void:
	r.state = "lobby"; r.sim = null
	for s in r.seats: s.ready = false; s.idx = -1
	_state(r)

func _gone(p: P) -> void: ## connection lost: hold the seat, a bot plays until they return
	if p.room == "": tokens.erase(p.token); return
	p.away = .001; p.peer = null; var r := _room(p); var s := _seat_of(p); s.bits = 0; s.ready = false; _pass_host(r); _state(r)
func _leave(p: P, told: bool) -> void:
	var r := _room(p)
	if r == null: tokens.erase(p.token); return
	var s := _seat_of(p); r.seats.erase(s); p.room = ""
	if told: _send(p, {"t": "left"})
	else: tokens.erase(p.token)
	if r.seats.is_empty(): _close(r)
	else: _pass_host(r); _state(r)
func _pass_host(r: Room) -> void: ## the simulation lives on the server, so a departing host never ends the match
	if r.host.room == r.code and r.host.away <= 0: return
	for s in r.seats: if s.p.away <= 0: r.host = s.p; return
func _close(r: Room) -> void:
	for s in r.seats: s.p.room = ""; tokens.erase(s.p.token)
	rooms.erase(r.code)

func _state(r: Room) -> void:
	var l := []
	for s in r.seats: l.append({"name": s.p.name, "team": s.team, "ch": s.ch, "ready": s.ready, "on": s.p.away <= 0, "host": s.p == r.host})
	for i in r.seats.size(): _send(r.seats[i].p, {"t": "room", "code": r.code, "size": r.size, "arena": r.arena, "bots": r.bots, "state": r.state, "players": l, "you": i})
