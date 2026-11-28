extends Node
## Benchmark: a full offline 5v5 played by 10 bots (the player's champion is
## handed to a bot too), measuring what one match costs on this machine.
## Run from the project folder. Headless measures the simulation, UI and fog
## (no rendering); with a window it also measures rendering:
##   godot --headless --path . --fixed-fps 30 res://tests/bench_match.tscn -- --minutes=20
##   godot --path . res://tests/bench_match.tscn -- --minutes=5
## --fixed-fps 30 gives every frame the same 1/30 s step and runs as fast as
## it can, so a 20 minute match takes far less than 20 minutes and the wall
## time of each frame is what that game tick cost. Without it the match plays
## in real time (use that with a window to see a real frame rate).
## Options: --minutes=N (game minutes to play, default 20; stops early if a
##   core falls)  --out=path.json (also write the summary there)
## Prints one line per game minute, then a summary and a BENCH_JSON line.
## Exits 1 only if the match could not start or a script error stopped it.

var _minutes := 20.0
var _out := ""
var _frame_ms: PackedFloat32Array = []
var _process_ms: PackedFloat32Array = []
var _draw_calls: PackedFloat32Array = []
var _primitives: PackedFloat32Array = []
var _game_time := 0.0
var _winner := -1
var _peak_static := 0.0
var _peak_nodes := 0
var _peak_units := 0
var _peak_objects := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--minutes="):
			_minutes = a.get_slice("=", 1).to_float()
		elif a.begins_with("--out="):
			_out = a.get_slice("=", 1)
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	Engine.max_fps = 0
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	var mem_before := Performance.get_monitor(Performance.MEMORY_STATIC)
	var t0 := Time.get_ticks_usec()
	get_tree().change_scene_to_file("res://main.tscn")
	await get_tree().process_frame
	await get_tree().process_frame
	var load_ms := (Time.get_ticks_usec() - t0) / 1000.0
	if Game.player == null or Game.world == null:
		print("BENCH FAIL: the match did not start")
		get_tree().quit(1)
		return
	# Hand the player's champion to a bot so all ten play themselves.
	var world = Game.world
	world.add_child(world._new_bot(Game.player, 0))
	Game.match_ended.connect(func(team): _winner = team)
	var mem_start := Performance.get_monitor(Performance.MEMORY_STATIC)
	print("bench_match: %s, %s, load %.0f ms, static memory %.1f MB before, %.1f MB after load"
		% ["headless" if DisplayServer.get_name() == "headless" else DisplayServer.get_name(),
		Engine.get_version_info().string, load_ms, mem_before / 1048576.0, mem_start / 1048576.0])

	var next_minute := 60.0
	var last := Time.get_ticks_usec()
	var wall0 := last
	while _game_time < _minutes * 60.0 and _winner < 0:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var dt := get_process_delta_time()
		_game_time += dt
		_frame_ms.append((now - last) / 1000.0)
		_process_ms.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		_draw_calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		_primitives.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		last = now
		_peak_static = maxf(_peak_static, Performance.get_monitor(Performance.MEMORY_STATIC))
		_peak_nodes = maxi(_peak_nodes, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
		_peak_objects = maxi(_peak_objects, int(Performance.get_monitor(Performance.OBJECT_COUNT)))
		_peak_units = maxi(_peak_units, Game.units.size())
		if _game_time >= next_minute:
			next_minute += 60.0
			var recent := _frame_ms.slice(maxi(0, _frame_ms.size() - 1800))
			print("  minute %2d: %3d units, %5d nodes, %6.1f MB, frame avg %5.2f ms p99 %5.2f ms"
				% [int(_game_time / 60.0), Game.units.size(),
				int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
				Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
				_avg(recent), _pct(recent, 0.99)])
	var wall_s := (Time.get_ticks_usec() - wall0) / 1.0e6

	# Free the match and see what is left behind (leaks).
	var leftover_units := Game.units.size()
	get_tree().change_scene_to_file("res://tests/bench_empty.tscn")
	for i in 5:
		await get_tree().process_frame
	var summary := {
		"bench": "match_5v5_bots",
		"display": DisplayServer.get_name(),
		"godot": Engine.get_version_info().string,
		"cpu": OS.get_processor_name(), "cores": OS.get_processor_count(),
		"load_ms": snappedf(load_ms, 0.1),
		"game_minutes": snappedf(_game_time / 60.0, 0.01),
		"wall_seconds": snappedf(wall_s, 0.1),
		"winner": _winner,
		"frames": _frame_ms.size(),
		"frame_ms": _stats(_frame_ms),
		"process_ms": _stats(_process_ms),
		"draw_calls_avg": snappedf(_avg(_draw_calls), 0.1),
		"primitives_avg": snappedf(_avg(_primitives), 1.0),
		"static_mb_start": snappedf(mem_start / 1048576.0, 0.1),
		"static_mb_peak": snappedf(_peak_static / 1048576.0, 0.1),
		"peak_nodes": _peak_nodes, "peak_objects": _peak_objects, "peak_units": _peak_units,
		"units_at_end": leftover_units,
		"orphan_nodes_after_free": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"static_mb_after_free": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
	}
	print("summary: %.1f game minutes in %.1f s wall, frame avg %.2f ms, p99 %.2f ms, max %.2f ms, peak %.1f MB, peak %d units"
		% [_game_time / 60.0, wall_s, summary.frame_ms.avg, summary.frame_ms.p99,
		summary.frame_ms.max, summary.static_mb_peak, _peak_units])
	print("BENCH_JSON " + JSON.stringify(summary))
	if _out != "":
		var f := FileAccess.open(_out, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(summary, "  "))
	get_tree().quit(0)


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
