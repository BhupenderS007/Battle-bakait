extends Node
## Autoload "Net": client side of private rooms, plus in-app LAN hosting.
signal state(s: String); signal room(d: Dictionary); signal error(m: String); signal started(d: Dictionary); signal snap(s: Dictionary); signal evs(e: Array); signal left
var host: ENetConnection; var peer: ENetPacketPeer; var token := ""; var info := {}; var server: RoomServer; var addr := ""; var port := 0; var retry := 0; var wait := 0.0; var wanted := false; var pname := ""; var up := false; var ping := 0; var tls := false

func host_lan(p: int) -> String:
	if server == null: server = RoomServer.new(); add_child(server)
	if server.running: return ""
	return "" if server.start(p) == OK else "पोर्ट %d नहीं खुला। कोई और सर्वर चल रहा है?" % p
func stop_host() -> void:
	if server: server.stop(); server.queue_free(); server = null
static func lan_ips() -> Array:
	return Array(IP.get_local_addresses()).filter(func(a): return a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and int(a.get_slice(".", 1)) in range(16, 32)))
func join_server(a: String, p: int, n: String) -> void:
	_drop(); addr = a.strip_edges(); tls = addr.begins_with("dtls://"); addr = addr.trim_prefix("dtls://"); port = p; pname = n; wanted = true; retry = 0; _dial()
func _dial() -> void:
	host = ENetConnection.new(); var ip := addr if addr.is_valid_ip_address() else IP.resolve_hostname(addr, IP.TYPE_IPV4)
	if ip == "" or host.create_host(1, 3) != OK: error.emit("सर्वर का पता नहीं मिला।"); wanted = false; host = null; return
	host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	if tls: host.dtls_client_setup(addr, TLSOptions.client())
	peer = host.connect_to_host(ip, port, 3); wait = 6.0; state.emit("connecting" if retry == 0 else "reconnecting")
func send(d: Dictionary) -> void:
	if peer and up: peer.send(0, var_to_bytes(d), ENetPacketPeer.FLAG_RELIABLE); host.flush()
func send_input(b: int) -> void: send({"t": "inp", "b": b})
func quit_room() -> void: send({"t": "leave"}); info = {}
func close() -> void:
	wanted = false; token = ""; info = {}; _drop(1); stop_host(); GameData.apply_overrides({}); state.emit("off")
func _drop(code := 0) -> void: ## code 1 tells the server we are leaving for good
	up = false
	if host:
		if peer and peer.is_active(): peer.peer_disconnect_now(code)
		host.destroy(); host = null; peer = null
## test hook: lose the connection without saying goodbye
func sever() -> void: _lost()
func _lost() -> void:
	_drop()
	if wanted and token != "" and retry < 8: retry += 1; wait = 1.0; state.emit("reconnecting")
	elif wanted: wanted = false; error.emit("सर्वर से कनेक्शन नहीं हो पाया।"); state.emit("off")
func _process(dt: float) -> void:
	if not wanted: return
	if host == null:
		wait -= dt
		if wait <= 0: _dial()
		return
	if not up:
		wait -= dt
		if wait <= 0: _lost(); return
	while host:
		var e: Array = host.service(0)
		if e[0] == ENetConnection.EVENT_NONE or e[0] == ENetConnection.EVENT_ERROR: break
		match e[0]:
			ENetConnection.EVENT_CONNECT: up = true; send({"t": "hello", "v": RoomServer.VERSION, "name": pname, "token": token})
			ENetConnection.EVENT_DISCONNECT: _lost(); return
			ENetConnection.EVENT_RECEIVE:
				var d = bytes_to_var(peer.get_packet())
				if typeof(d) == TYPE_DICTIONARY: _msg(d)
	if peer and up: ping = int(peer.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
func _msg(d: Dictionary) -> void:
	match d.t:
		"welcome":
			token = d.token; retry = 0; GameData.apply_overrides(d.o); Cfg.apply(); state.emit("on"); if_back(d)
		"room": info = d; room.emit(d)
		"err": error.emit(d.m)
		"start": started.emit(d)
		"snap": snap.emit(d.s)
		"ev": evs.emit(d.e)
		"left": info = {}; left.emit()
func if_back(d: Dictionary) -> void:
	if not d.get("back", false) and info.size() > 0: info = {}; left.emit(); error.emit("कमरा बंद हो चुका है।")
