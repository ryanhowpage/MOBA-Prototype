extends "res://tests/bot_sim.gd"
## Plays a seeded bot match the way the dedicated server does (no drawing) and
## records two things: how long each update takes, and a fingerprint of the
## whole match once a game second (every unit's position and health). Used to
## check that the C++ walking code (native/) plays exactly the match the
## GDScript code plays, and to time the two.
##   godot --headless --path . --fixed-fps 60 res://tests/native_match_probe.tscn
##     -- --sim-seed=1 --roster-seed=1 --minutes=6 --probe=out.json [--no-native]
## native/README.md says how to compare two runs.

var _probe_path := ""
var _frames := 0
var _last_usec := 0
var _times := PackedFloat32Array()
var _prints: Array = []
var _hash := 0
var _next_print := 0.0


func _ready() -> void:
	Game.presentation = false
	process_priority = 1000
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--probe="):
			_probe_path = a.trim_prefix("--probe=")
	super()


func _process(_delta: float) -> void:
	if not is_instance_valid(Game.world):
		return
	var now := Time.get_ticks_usec()
	if _last_usec > 0:
		_times.append((now - _last_usec) / 1000.0)
	_last_usec = now
	_frames += 1
	if Game.match_time >= _next_print:
		_next_print = Game.match_time + 1.0
		var state := PackedFloat32Array()
		for u in Game.units:
			if is_instance_valid(u):
				var p: Vector3 = u.global_position
				state.append_array([p.x, p.y, p.z, u.rotation.y, u.hp])
		_hash = hash([_hash, state])
		_prints.append([snappedf(Game.match_time, 0.01), Game.units.size(), _hash])


func _exit_tree() -> void:
	if _probe_path == "" or _times.is_empty():
		return
	# Steady play only: the first ten seconds load and spawn everything.
	var rows := []
	var at := 600
	while at + 600 <= _times.size():
		var part := _times.slice(at, at + 600)
		var total := 0.0
		for t in part:
			total += t
		part.sort()
		rows.append([at / 60, total / 600.0, part[300], part[594]])
		at += 600
	var f := FileAccess.open(_probe_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"prints": _prints, "blocks": rows, "frames": _frames,
		"native": NativeWalk.on, "columns": ["second", "mean_ms", "median_ms", "p99_ms"]}))
	f.close()
