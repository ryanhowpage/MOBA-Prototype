extends Node
## The C++ walking add-on (native/) must answer exactly what the GDScript it
## replaces answers. Asks both the same few thousand questions on each map and
## compares the answers bit for bit. Fails if the add-on did not load.
##   godot --headless --path . res://tests/native_walk_smoke.tscn

const POINTS := 1500
var _failures := 0


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _ready() -> void:
	reparent.call_deferred(get_tree().root)
	_run.call_deferred()


func _run() -> void:
	_check(NativeWalk.on, "the add-on is loaded")
	if NativeWalk.on:
		await _compare_map("Relay Prime", 5, "", 0)
		await _compare_map("The Spire", 3, MatchSetup.MAP_SPIRE, 0)
		await _compare_map("The Delta", 3, "", 1)
	print("NATIVE WALK: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _compare_map(title: String, size: int, map: String, mode: int) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = mode
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = size
	Game.picked_map = map
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 5:
		await get_tree().process_frame
	var kernel = Game.walk_kernel()
	_check(kernel != null, "%s: the add-on does the walking" % title)
	if kernel == null:
		return
	_ask_bad_numbers()
	var fast := _answers()
	# The same questions with the add-on put away.
	var wall_kernel = Game.walls.native if Game.walls != null else null
	var lane_kernels := []
	for lane in Game.lanes:
		lane_kernels.append(lane.native)
		lane.native = null
	if Game.walls != null:
		Game.walls.native = null
	Game._walk_native = null
	Game.invalidate_walk_obstacles()
	_check(Game.walk_kernel() == null, "%s: GDScript walks when the add-on is away" % title)
	var slow := _answers()
	Game._walk_native = kernel
	if Game.walls != null:
		Game.walls.native = wall_kernel
	for i in Game.lanes.size():
		Game.lanes[i].native = lane_kernels[i]
	Game.invalidate_walk_obstacles()
	for what in fast:
		var wrong := 0
		var first := ""
		for i in fast[what].size():
			if fast[what][i] != slow[what][i]:
				wrong += 1
				if first == "":
					first = " (first: %s, not %s)" % [fast[what][i], slow[what][i]]
		_check(wrong == 0, "%s: %s, %d of %d answers differ%s" % [title, what, wrong, fast[what].size(), first])


## Seeded, so both passes ask the same questions in the same order.
## Positions that are not numbers, endless or huge must not crash the add-on.
## Getting past this is the test: a crash ends the process.
func _ask_bad_numbers() -> void:
	var good := Vector3(1.0, 0.0, 1.0)
	for x in [NAN, INF, -INF, 1.0e30, -1.0e30, 256.0, -256.0, 257.5]:
		for bad in [Vector3(x, 0.0, 0.0), Vector3(0.0, 0.0, x), Vector3(x, 0.0, x)]:
			var flat := Vector2(bad.x, bad.z)
			for radius in [0.4, 3.4]:
				Game.push_out_of_rocks(bad, radius)
				Game.push_out_of_rocks(bad, radius, good)
				Game.push_out_of_rocks(good, radius, bad)
				Game.slide_past_rocks(good, bad, radius)
				Game.slide_past_rocks(bad, good, radius)
				Game.spot_clear(bad, radius)
				Game.near_structure(bad, radius)
				Game.structure_ahead(flat, Vector2.RIGHT, 5.0, radius)
				if Game.walls != null:
					Game.walls.crosses(flat, Vector2.ONE, radius)
					Game.walls.crosses(Vector2.ONE, flat, radius)
					Game.walls.aim(bad, good, radius)
					Game.walls.aim(good, bad, radius)
			for lane in Game.lanes:
				lane.progress(bad)
				lane.distance_to(bad)


func _answers() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261227
	var out := {"push out": [], "slide": [], "spot clear": [], "near structure": [],
		"structure ahead": [], "wall crossing": [], "way round": [], "lane": []}
	var reach: Vector2 = Game.map_half * 1.05
	for i in POINTS:
		var a := Vector3(rng.randf_range(-reach.x, reach.x), 0.0, rng.randf_range(-reach.y, reach.y))
		# Half the questions sit against a rock or a structure, where the answers are hard.
		if i % 2 == 0 and not Game._walk_circles.is_empty():
			var c := Game._walk_circles[rng.randi() % Game._walk_circles.size()]
			a = Vector3(c.x, 0.0, c.y) + Vector3(rng.randf_range(-1.3, 1.3), 0.0, rng.randf_range(-1.3, 1.3)) * c.z
		var radius: float = [0.4, 0.45, 0.6, 0.75, 1.2, 3.4][rng.randi() % 6]
		var far: float = [0.1, 2.0, 60.0][i % 3]
		var b := a + Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)) * far
		var dir := Vector2(b.x - a.x, b.z - a.z).normalized()
		out["push out"].append(Game.push_out_of_rocks(a, radius))
		out["push out"].append(Game.push_out_of_rocks(b, radius, a, i % 5 != 0))
		out["slide"].append(Game.slide_past_rocks(a, a + Vector3(dir.x, 0.0, dir.y) * 0.06, radius))
		out["slide"].append(Game.slide_past_rocks(a, b, radius))
		out["spot clear"].append(Game.spot_clear(a, radius))
		out["near structure"].append(Game.near_structure(a, radius))
		out["structure ahead"].append(Game.structure_ahead(Vector2(a.x, a.z), dir, a.distance_to(b), radius))
		if Game.walls != null:
			out["wall crossing"].append(Game.walls.crosses(Vector2(a.x, a.z), Vector2(b.x, b.z), radius if i % 4 != 0 else -1.0))
			out["way round"].append(Game.walls.aim(a, b, radius))
		for lane in Game.lanes:
			out["lane"].append(lane.progress(a))
			out["lane"].append(lane.distance_to(a))
	return out
