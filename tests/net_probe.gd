extends Node
## Network probe (diagnostics only): joins a server, drafts like
## server_smoke, and logs every message type received plus ENet peer stats
## every 250 ms, so a run over the internet shows where traffic stops.
##   godot --headless --path . res://tests/net_probe.tscn -- --address=HOST --port=7778 --seconds=90

var _net: DedicatedServer
var _t0 := 0
var _counts := {}
var _seconds := 90.0


func _ready() -> void:
	_start.call_deferred()


func _log(s: String) -> void:
	print("[%7.2f] %s %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, Time.get_time_string_from_system(true), s])


func _count(kind: String, detail := "") -> void:
	var first := not _counts.has(kind)
	_counts[kind] = _counts.get(kind, 0) + 1
	if first or detail != "":
		_log("RX %s #%d %s" % [kind, _counts[kind], detail])


func _start() -> void:
	_t0 = Time.get_ticks_msec()
	var port := 7778
	var address := "127.0.0.1"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--address="):
			address = a.get_slice("=", 1)
		elif a.begins_with("--seconds="):
			_seconds = a.get_slice("=", 1).to_float()
	_net = DedicatedServer.instance(get_tree())
	_net.lobby_received.connect(func(i): _count("lobby", "phase=%s bytes=%d" % [i.get("phase", "?"), var_to_bytes(i).size()]))
	_net.draft_received.connect(func(_s): _count("draft"))
	_net.welcomed.connect(func(c, t):
		_count("welcome", "champ=%d team=%d" % [c, t])
		_net.send_loaded())
	_net.rejected.connect(func(r): _count("reject", r))
	_net.units_spawned.connect(func(s): _count("spawn", "n=%d bytes=%d" % [s.size(), var_to_bytes(s).size()]) if _counts.get("spawn", 0) < 5 else _count("spawn"))
	_net.units_gone.connect(func(_i): _count("gone"))
	_net.snapshot_received.connect(func(_t, _r, me): _count("private" if not me.is_empty() else "snapshot"))
	_net.roster_received.connect(func(_r): _count("roster"))
	_net.effects_received.connect(func(_e): _count("effects"))
	_net.props_received.connect(func(_p): _count("props"))
	_net.notice_received.connect(func(t, _c): _count("notice", t))
	_net.disconnected.connect(func(): _count("disconnected", ""))
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.champion = "res://data/flashpoint.tres"
	add_child(pilot)
	_log("connect %s:%d -> %s" % [address, port, _net.start_client(address, port)])
	_stats_loop()


func _stats_loop() -> void:
	var last := {}
	while (Time.get_ticks_msec() - _t0) / 1000.0 < _seconds:
		await get_tree().create_timer(0.25).timeout
		var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
		var line := ""
		if enet != null and enet.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			var p := enet.get_peer(1)
			if p != null:
				line = "rtt=%d rttvar=%d loss=%d throttle=%d state=%d" % [
					p.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME),
					p.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME_VARIANCE),
					p.get_statistic(ENetPacketPeer.PEER_PACKET_LOSS),
					p.get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE),
					p.get_state()]
		else:
			line = "status=%s" % (enet.get_connection_status() if enet != null else -1)
		var delta := ""
		for k in _counts:
			var d: int = _counts[k] - last.get(k, 0)
			if d != 0:
				delta += " %s+%d" % [k, d]
		last = _counts.duplicate()
		_log("STAT %s |%s" % [line, delta])
	_log("END counts=%s" % str(_counts))
	get_tree().quit(0)
