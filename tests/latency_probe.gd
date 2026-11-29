extends Node
## Measures how responsive online play feels. Joins a server like a player
## (through tests/lag_proxy.tscn to add latency), then times:
##   - move: from a right-click (NetChampion.order_move) until the server's
##     snapshot shows us moving ("server ack") and until our champion starts
##     moving on screen ("on screen")
##   - cast: from pressing an ability until the server's cooldown arrives
##   - how often snapshots and private state arrive, and the ENet round trip
##   - after each move, how far the drawn champion rests from the server
##   - held right-click steering: how far the drawn champion is from where the
##     server has it while walking (drift), and the biggest correction
## Usage (server, proxy, then this):
##   godot --headless --path . res://net/server.tscn -- --port=7777 --quick-draft &
##   godot --headless --path . res://tests/lag_proxy.tscn -- --listen=7778 --target-port=7777 --delay-ms=50 &
##   godot --headless --path . res://tests/latency_probe.tscn -- --port=7778
## Options: --address=  --port=N  --trials=N  --champion=res://data/x.tres
##   --max-screen-ms=N  fail if the median move takes longer than this to show
## Prints a LATENCY_JSON line. Exits 1 if it could not measure, or if
## --max-screen-ms is given and the median on-screen move is slower.

var _net: DedicatedServer
var _world: ClientWorld = null
var _trials := 10
var _max_screen_ms := -1.0
var _champion := "res://data/regolith.tres"
var _snap_times: Array = []
var _private_times: Array = []


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	var address := "127.0.0.1"
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--port="):
			port = v.to_int()
		elif a.begins_with("--address="):
			address = v
		elif a.begins_with("--trials="):
			_trials = maxi(1, v.to_int())
		elif a.begins_with("--max-screen-ms="):
			_max_screen_ms = v.to_float()
		elif a.begins_with("--champion="):
			_champion = v
	get_tree().create_timer(150.0).timeout.connect(func() -> void:
		print("FAIL  timed out")
		get_tree().quit(1))
	_net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.champion = _champion
	add_child(pilot)
	_net.snapshot_received.connect(func(tick: int, rows: Array, me: Dictionary) -> void:
		var now := Time.get_ticks_usec()
		if tick != 0 and not rows.is_empty():
			if _snap_times.is_empty() or now - _snap_times[-1] > 2000:
				_snap_times.append(now)
		elif not me.is_empty():
			_private_times.append(now))
	if _net.start_client(address, port) != OK:
		print("FAIL  client starts")
		get_tree().quit(1)
		return
	_run()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _frame() -> void:
	await get_tree().process_frame


func _rtt_ms() -> float:
	var mp := _net.multiplayer.multiplayer_peer
	if mp is ENetMultiplayerPeer:
		var p: ENetPacketPeer = (mp as ENetMultiplayerPeer).get_peer(1)
		if p != null:
			return p.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
	return -1.0


func _server_pos() -> Vector3:
	return _world._targets.get(_net.my_champ_id, Vector3.INF)


## Waits until the server has us standing still.
func _settle(me: NetChampion) -> void:
	var last := _server_pos()
	var still := 0.0
	var t := 0.0
	while still < 0.3 and t < 5.0:
		await _frame()
		var d := get_process_delta_time()
		t += d
		var now := _server_pos()
		still = still + d if Game.flat_dist(now, last) < 0.01 else 0.0
		last = now
	await _wait(0.1)


func _run() -> void:
	var t := 0.0
	while _net.my_champ_id == 0 and t < 90.0:
		await _wait(0.1)
		t += 0.1
	if _net.my_champ_id == 0:
		print("FAIL  never got a champion")
		get_tree().quit(1)
		return
	_world = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(_world)
	await _wait(2.0)
	var me: NetChampion = _world.player
	if me == null:
		print("FAIL  no champion on screen")
		get_tree().quit(1)
		return

	# --- move: click, then time the server's answer and the first motion on screen
	var acks: Array = []
	var screens: Array = []
	var ends: Array = []
	var dir := 1.0
	for i in _trials:
		await _settle(me)
		var start_server := _server_pos()
		var start_drawn := me.global_position
		var goal := start_drawn + Vector3(4.0 * dir, 0.0, 1.5 * dir)
		dir = -dir
		var t0 := Time.get_ticks_usec()
		me.order_move(goal)
		var ack := -1.0
		var screen := -1.0
		while (ack < 0.0 or screen < 0.0) and Time.get_ticks_usec() - t0 < 2000000:
			await _frame()
			var ms := (Time.get_ticks_usec() - t0) / 1000.0
			if ack < 0.0 and Game.flat_dist(_server_pos(), start_server) > 0.03:
				ack = ms
			if screen < 0.0 and Game.flat_dist(me.global_position, start_drawn) > 0.03:
				screen = ms
		if ack >= 0.0:
			acks.append(ack)
		if screen >= 0.0:
			screens.append(screen)
		await _wait(1.5)
		ends.append(Game.flat_dist(me.global_position, _server_pos()))

	# --- held right-click: steer in a circle for 3 s, track drift from the server
	await _settle(me)
	var center := me.global_position
	var drift: Array = []
	var biggest_jump := 0.0
	var prev := me.global_position
	var tt := 0.0
	while tt < 3.0:
		await _frame()
		var d := get_process_delta_time()
		tt += d
		var ang := tt * 1.6
		me.order_move(center + Vector3(cos(ang), 0.0, sin(ang)) * 3.0 + Vector3(sin(ang), 0.0, -cos(ang)) * 2.0)
		drift.append(Game.flat_dist(me.global_position, _server_pos()))
		var step := Game.flat_dist(me.global_position, prev)
		var expect := me.current_move_speed() * d
		biggest_jump = maxf(biggest_jump, step - expect)
		prev = me.global_position
	me.stop()

	# --- cast: press an ability, time until its cooldown arrives from the server
	var casts: Array = []
	for k in me.ability_order:
		if me.can_level_ability(k):
			me.order_level_ability(k)
			await _wait(0.6)
			break
	for k in me.ability_order:
		if me.ability_rank(k) <= 0:
			continue
		for attempt in 3:
			var w := 0.0
			while not me.can_cast(k) and w < 15.0:
				await _wait(0.1)
				w += 0.1
			if not me.can_cast(k):
				break
			var t0 := Time.get_ticks_usec()
			me.cast(k, me.global_position + Vector3(3.0, 0.0, 0.0))
			while me.cooldowns.get(k, 0.0) <= 0.0 and Time.get_ticks_usec() - t0 < 2000000:
				await _frame()
			if me.cooldowns.get(k, 0.0) > 0.0:
				casts.append((Time.get_ticks_usec() - t0) / 1000.0)
		break

	var snap_iv := _intervals(_snap_times)
	var priv_iv := _intervals(_private_times)
	var result := {
		"rtt_ms": _rtt_ms(),
		"move_server_ack_ms": _stats(acks),
		"move_on_screen_ms": _stats(screens),
		"cast_cooldown_ack_ms": _stats(casts),
		"snapshot_interval_ms": _stats(snap_iv),
		"private_interval_ms": _stats(priv_iv),
		"steer_drift_m": _stats(drift),
		"move_end_error_m": _stats(ends),
		"steer_biggest_correction_m": snappedf(biggest_jump, 0.001),
		"fps": Engine.get_frames_per_second(),
	}
	print("ENet round trip:        %.0f ms" % result.rtt_ms)
	print("Move, server ack:       %s" % _fmt(result.move_server_ack_ms, "ms"))
	print("Move, on screen:        %s" % _fmt(result.move_on_screen_ms, "ms"))
	print("Cast, cooldown arrives: %s" % _fmt(result.cast_cooldown_ack_ms, "ms"))
	print("Snapshot interval:      %s" % _fmt(result.snapshot_interval_ms, "ms"))
	print("Private interval:       %s" % _fmt(result.private_interval_ms, "ms"))
	print("Steering drift:         %s" % _fmt(result.steer_drift_m, "m"))
	print("Drawn vs server at rest: %s" % _fmt(result.move_end_error_m, "m"))
	print("Biggest correction:     %.3f m" % result.steer_biggest_correction_m)
	print("LATENCY_JSON " + JSON.stringify(result))
	var ok := not screens.is_empty() and not acks.is_empty()
	if ok and _max_screen_ms > 0.0:
		ok = result.move_on_screen_ms.median <= _max_screen_ms
		print(("PASS" if ok else "FAIL") + "  median on-screen move %.0f ms (limit %.0f)" % [result.move_on_screen_ms.median, _max_screen_ms])
	get_tree().quit(0 if ok else 1)


static func _intervals(times: Array) -> Array:
	var out := []
	for i in range(1, times.size()):
		out.append((times[i] - times[i - 1]) / 1000.0)
	return out


static func _stats(values: Array) -> Dictionary:
	if values.is_empty():
		return {"n": 0, "median": -1.0, "p90": -1.0, "max": -1.0, "mean": -1.0}
	var v := values.duplicate()
	v.sort()
	var sum := 0.0
	for x in v:
		sum += x
	return {"n": v.size(), "median": snappedf(v[v.size() / 2], 0.1),
		"p90": snappedf(v[mini(v.size() - 1, int(v.size() * 0.9))], 0.1),
		"max": snappedf(v[-1], 0.1), "mean": snappedf(sum / v.size(), 0.1)}


static func _fmt(s: Dictionary, unit: String) -> String:
	if s.n == 0:
		return "(none)"
	return "median %.1f %s, p90 %.1f, max %.1f (n=%d)" % [s.median, unit, s.p90, s.max, s.n]
