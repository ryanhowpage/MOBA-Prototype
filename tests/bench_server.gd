extends Node
## Benchmark: runs the real dedicated server (net/server.tscn) and measures
## what each tick costs once a match is running: simulation time (_process),
## networking time (the server tick at the end of _process: views, snapshots, RPCs), memory and
## bandwidth. Connect test clients to it as usual, for example:
##   godot --headless --path . res://tests/bench_server.tscn -- --port=7777 --quick-draft --team-size=5 --bench-seconds=300
##   godot --headless --path . res://tests/client_smoke.tscn -- --port=7777 --stay=320   (one per player)
## Empty seats are bots, so with any number of clients there are 10 champions.
## Every server option works (--tick-rate=60 for a stress run).
## --bench-seconds=N: seconds of match to measure (default 120), then quit.
## --out=path.json: also write the summary there.
## Prints a line every 10 seconds, then a summary and a BENCH_JSON line.
## The "cpu" line (process CPU time per frame, Linux) is the number to watch
## for a 1 vCPU host; tick_ms comes from engine monitors and runs high.
## "sent" is what ENet put on the wire per player, and the payload split by
## message kind (DedicatedServer.count_bytes) shows where it goes.

var _seconds := 120.0
var _out := ""
var _sim_ms: PackedFloat32Array = []
var _net_ms: PackedFloat32Array = []
var _frame_ms: PackedFloat32Array = []
var _players: PackedInt32Array = []
var _peak_units := 0
var _peak_static := 0.0
var _recv_bytes := 0
var _sent_bytes := 0
## ENet's per-peer send throttle (32 = sends every unreliable packet; lower
## = ENet itself drops that share of them) and its measured packet loss.
var _throttle: PackedFloat32Array = []
var _loss: PackedFloat32Array = []
var _match_time := 0.0
var _t_match_start := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bench-seconds="):
			_seconds = a.get_slice("=", 1).to_float()
		elif a.begins_with("--out="):
			_out = a.get_slice("=", 1)
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	var t0 := Time.get_ticks_usec()
	get_tree().change_scene_to_file("res://net/server.tscn")
	var net: DedicatedServer = null
	while net == null or not net.is_server:
		await get_tree().process_frame
		net = get_tree().root.get_node_or_null(DedicatedServer.NODE_NAME)
	print("bench_server: server up in %.0f ms; waiting for a match" % ((Time.get_ticks_usec() - t0) / 1000.0))
	while net.phase != DedicatedServer.PHASE_MATCH or net.world == null or net._load_left >= 0.0:
		await get_tree().process_frame
	_t_match_start = Time.get_ticks_usec()
	net.count_bytes = true
	# The server's own 10 s stats line pops the same ENet counter; the bench reads it instead.
	net._stats_left = INF
	net.wire_bytes.clear()
	var enet0 := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet0 != null and enet0.host != null:
		enet0.host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
	var mem_start := Performance.get_monitor(Performance.MEMORY_STATIC)
	print("bench_server: match running with %d players, %d units, %.1f MB" % [
		net._peers.size(), Game.units.size(), mem_start / 1048576.0])
	var cpu_start := _cpu_seconds()
	var next_print := 10.0
	var last := Time.get_ticks_usec()
	while _match_time < _seconds and net.phase == DedicatedServer.PHASE_MATCH:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		_match_time = (now - _t_match_start) / 1.0e6
		_frame_ms.append((now - last) / 1000.0)
		last = now
		var net_ms := net.net_usec / 1000.0
		_sim_ms.append(maxf(0.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 - net_ms))
		_net_ms.append(net_ms)
		_players.append(net._peers.size())
		_peak_units = maxi(_peak_units, Game.units.size())
		_peak_static = maxf(_peak_static, Performance.get_monitor(Performance.MEMORY_STATIC))
		var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
		if enet != null and enet.host != null:
			_recv_bytes += enet.host.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_DATA)
			_sent_bytes += enet.host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
			for pid in net._peers:
				var pp := enet.get_peer(pid)
				if pp != null:
					_throttle.append(pp.get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE))
					_loss.append(pp.get_statistic(ENetPacketPeer.PEER_PACKET_LOSS) / float(ENetPacketPeer.PACKET_LOSS_SCALE) * 100.0)
		if _match_time >= next_print:
			next_print += 10.0
			var n := mini(_sim_ms.size(), 300)
			var sim := _sim_ms.slice(_sim_ms.size() - n)
			var nt := _net_ms.slice(_net_ms.size() - n)
			print("  %4.0f s: %d players, %3d units, %6.1f MB, sim avg %.2f max %.2f ms, net avg %.2f max %.2f ms"
				% [_match_time, net._peers.size(), Game.units.size(),
				Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
				_avg(sim), _pct(sim, 1.0), _avg(nt), _pct(nt, 1.0)])
	var tick_ms := PackedFloat32Array()
	for i in _sim_ms.size():
		tick_ms.append(_sim_ms[i] + _net_ms[i])
	var cpu_used := _cpu_seconds() - cpu_start
	var players_avg := _avg(_players)
	var summary := {
		"bench": "dedicated_server",
		"godot": Engine.get_version_info().string,
		"cpu": OS.get_processor_name(), "cores": OS.get_processor_count(),
		"tick_rate": Engine.physics_ticks_per_second,
		"match_seconds": snappedf(_match_time, 0.1),
		"players_avg": snappedf(players_avg, 0.01),
		"peak_units": _peak_units,
		"frames": _sim_ms.size(),
		"achieved_fps": snappedf(_sim_ms.size() / maxf(_match_time, 0.001), 0.1),
		"sim_ms": _stats(_sim_ms),
		"net_ms": _stats(_net_ms),
		"tick_ms": _stats(tick_ms),
		# Process CPU time (all threads, from /proc on Linux; -1 elsewhere)
		# per frame and as a share of one core: what a 1 vCPU host pays.
		"cpu_ms_per_frame": snappedf(cpu_used * 1000.0 / maxf(_sim_ms.size(), 1.0), 0.01) if cpu_start >= 0.0 else -1.0,
		"cpu_core_pct": snappedf(cpu_used * 100.0 / maxf(_match_time, 0.001), 0.1) if cpu_start >= 0.0 else -1.0,
		"tick_budget_used_avg_pct": snappedf(_avg(tick_ms) * Engine.physics_ticks_per_second / 10.0, 0.1),
		"frame_interval_ms": _stats(_frame_ms),
		"static_mb_start": snappedf(mem_start / 1048576.0, 0.1),
		"static_mb_peak": snappedf(_peak_static / 1048576.0, 0.1),
		"received_kb_per_s_total": snappedf(_recv_bytes / 1024.0 / maxf(_match_time, 0.001), 0.01),
		"sent_kb_per_s_total": snappedf(_sent_bytes / 1024.0 / maxf(_match_time, 0.001), 0.01),
		"sent_kb_per_s_per_player": snappedf(_sent_bytes / 1024.0 / maxf(_match_time, 0.001) / maxf(players_avg, 1.0), 0.01),
		"payload_kb_per_s_per_player": _per_player_kinds(net, players_avg),
		"enet_throttle_of_32": _stats(_throttle),
		"enet_unreliable_dropped_by_throttle_pct": snappedf(100.0 - _avg(_throttle) / 32.0 * 100.0, 0.1),
		"enet_packet_loss_pct_avg": snappedf(_avg(_loss), 0.01),
	}
	print("summary: %.0f s of match, %.1f players, tick avg %.2f ms p99 %.2f ms max %.2f ms (%.1f%% of the %d Hz budget), peak %.1f MB"
		% [_match_time, players_avg, summary.tick_ms.avg, summary.tick_ms.p99, summary.tick_ms.max,
		summary.tick_budget_used_avg_pct, Engine.physics_ticks_per_second, summary.static_mb_peak])
	print("cpu: %.2f ms per frame, %.1f%% of one core" % [summary.cpu_ms_per_frame, summary.cpu_core_pct])
	print("sent: %.2f KB/s per player (ENet, all headers); payload by message: %s"
		% [summary.sent_kb_per_s_per_player, summary.payload_kb_per_s_per_player])
	print("enet: throttle avg %.1f min %.0f of 32 (about %.1f%% of unreliable packets not sent), loss %.2f%%"
		% [_avg(_throttle), _pct(_throttle, 0.0), summary.enet_unreliable_dropped_by_throttle_pct, summary.enet_packet_loss_pct_avg])
	print("BENCH_JSON " + JSON.stringify(summary))
	if _out != "":
		var f := FileAccess.open(_out, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(summary, "  "))
	get_tree().quit(0)


## User + system CPU seconds this process has used, from /proc/self/stat
## (Linux), or -1 where that file doesn't exist.
func _cpu_seconds() -> float:
	var f := FileAccess.open("/proc/self/stat", FileAccess.READ)
	if f == null:
		return -1.0
	var line := f.get_line()  # /proc files report size 0, so read a line, not the whole file
	# Fields after the ")" that closes the process name: utime is the 12th, stime the 13th.
	var rest := line.substr(line.rfind(")") + 2).split(" ")
	if rest.size() < 13:
		return -1.0
	return (rest[11].to_float() + rest[12].to_float()) / 100.0


## KB/s per player of each message kind's encoded payload (DedicatedServer.wire_bytes).
func _per_player_kinds(net: DedicatedServer, players: float) -> Dictionary:
	var out := {}
	for k in net.wire_bytes:
		out[k] = snappedf(net.wire_bytes[k] / 1024.0 / maxf(_match_time, 0.001) / maxf(players, 1.0), 0.01)
	return out


func _avg(a) -> float:
	if a.is_empty():
		return 0.0
	var s := 0.0
	for v in a:
		s += v
	return s / a.size()


func _pct(a, p: float) -> float:
	if a.is_empty():
		return 0.0
	var s: Array = Array(a)
	s.sort()
	return s[clampi(int(p * s.size()), 0, s.size() - 1)]


func _stats(a) -> Dictionary:
	return {"avg": snappedf(_avg(a), 0.01), "p50": snappedf(_pct(a, 0.5), 0.01),
		"p95": snappedf(_pct(a, 0.95), 0.01), "p99": snappedf(_pct(a, 0.99), 0.01),
		"max": snappedf(_pct(a, 1.0), 0.01)}
