extends Node
## The C++ add-on (native/: walking and fog of war) must answer exactly what the GDScript it
## replaces answers. Asks both the same few thousand questions on each map and
## compares the answers bit for bit. Fails if the add-on did not load.
##   godot --headless --path . res://tests/native_walk_smoke.tscn

const POINTS := 1500
## Shuffled line-ups the fog of war is worked out for, both ways.
const SCENES := 80
## Minions on each lane that walk and fight a while, and for how many updates.
const WAVE := 14
const MARCH := 420
var _failures := 0
## Updates of minions the add-on did whole in the last _march().
var _whole := 0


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
	_march(fast)
	# Where doors stand in the way GDScript leads every unit.
	if Game.team_doors.is_empty():
		_check(_whole > WAVE * MARCH * Game.lanes.size() / 2, "%s: the add-on does most minions' steps whole (%d of %d)" % [title, _whole, WAVE * MARCH * Game.lanes.size()])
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
	_march(slow)
	_check(_whole == 0, "%s: and none when it is away" % title)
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
	_compare_sight(title)


## Throws the living units around the walls, rocks and clouds with random
## stealth, sight and reveals, and works out who sees whom both ways.
func _compare_sight(title: String) -> void:
	var vision: Vision = Game.vision
	var blk := SightBlockers.current()
	_check(vision.native != null and blk.native != null, "%s: the add-on does the seeing" % title)
	if vision.native == null or blk.native == null:
		return
	vision.set_process(false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261228
	var corners: Array[Vector2] = []
	for s in blk.segments:
		corners.append(Vector2(s.x, s.y))
	for c in blk.circles:
		corners.append(Vector2(c.x, c.y))
	for poly in blk.clouds:
		corners.append_array(Array(poly))
	var camps: Array = Game.map_info.get("koi", [])
	var vision_kernel = vision.native
	var sight_kernel = blk.native
	var wrong := {"who sees whom": 0, "spots seen": 0, "clear lines": 0, "clouds": 0}
	var asked := {"who sees whom": 0, "spots seen": 0, "clear lines": 0, "clouds": 0}
	var usec := [0, 0]
	for scene in SCENES:
		var middle: Vector2 = corners[rng.randi() % corners.size()] if not corners.is_empty() else Vector2.ZERO
		var spread: float = [6.0, 20.0, 60.0][scene % 3]
		for u in Game.units:
			if not u.is_structure:
				u.global_position = Vector3(middle.x + rng.randf_range(-spread, spread), 0.0, middle.y + rng.randf_range(-spread, spread))
			u.stealthed = rng.randf() < 0.2
			u.reveal_radius = [0.0, 1.5, 6.0][rng.randi() % 3]
			u.true_sight = rng.randf() < 0.1
			u.blind_time = 1.0 if rng.randf() < 0.1 else 0.0
			u.sight_cap = rng.randf_range(1.0, 8.0)
			u.sight_cap_time = 1.0 if rng.randf() < 0.1 else 0.0
			u.cloud_exposed_until = Game.match_time + (5.0 if rng.randf() < 0.3 else -5.0)
			u.revealed_until = 0.0
			if rng.randf() < 0.05:
				u.reveal_to(rng.randi() % 3, 5.0)
		vision.reveal_all_until[0] = Game.match_time + (5.0 if scene % 10 == 7 else -5.0)
		vision.reveal_wards_until[1] = Game.match_time + (5.0 if scene % 10 == 8 else -5.0)
		for camp in camps:
			camp.owner_team = rng.randi() % 2
			camp.beacon_until = Game.match_time + (5.0 if scene % 4 == 1 else -5.0)
		var spots: Array[Vector2] = []
		for i in 60:
			spots.append(middle + Vector2(rng.randf_range(-spread, spread), rng.randf_range(-spread, spread)))
		var told := []
		for pass_no in 2:
			vision.native = vision_kernel if pass_no == 0 else null
			blk.native = sight_kernel if pass_no == 0 else null
			var t0 := Time.get_ticks_usec()
			vision.rebuild()
			usec[pass_no] += Time.get_ticks_usec() - t0
			var out := {"who sees whom": [], "spots seen": [], "clear lines": [], "clouds": []}
			for u in Game.units:
				for t in Game.teams():
					out["who sees whom"].append(vision.is_visible_to(t, u))
			for i in spots.size():
				for t in Game.teams():
					out["spots seen"].append(vision.point_seen(t, spots[i], [0.0, 0.5, 2.0][i % 3]))
				out["clear lines"].append(blk.blocked(spots[i], spots[i - 1]))
				out["clear lines"].append(blk.can_see_point(spots[i], spots[i - 1], [0.0, 0.5, 2.0][i % 3]))
				out["clouds"].append(blk.cloud_at(spots[i]))
			told.append(out)
		for what in wrong:
			for i in told[0][what].size():
				asked[what] += 1
				if told[0][what][i] != told[1][what][i]:
					wrong[what] += 1
	vision.native = vision_kernel
	blk.native = sight_kernel
	for what in wrong:
		_check(wrong[what] == 0, "%s: %s, %d of %d answers differ" % [title, what, wrong[what], asked[what]])
	print("      %s: a fog of war pass took %.3f ms in C++, %.3f ms in GDScript (%d units)" % [title,
		usec[0] / 1000.0 / SCENES, usec[1] / 1000.0 / SCENES, Game.units.size()])
	# Bad positions must not crash or hang it.
	for x in [NAN, INF, -INF, 1.0e30]:
		var bad := Vector2(x, 0.0)
		blk.blocked(bad, Vector2.ONE)
		blk.can_see_point(Vector2.ONE, bad, 0.5)
		blk.can_see_point(-bad, bad, 0.5)
		blk.cloud_at(bad)
		vision.point_seen(0, bad, 0.5)
		for u in Game.units:
			if not u.is_structure:
				u.global_position = Vector3(x, 0.0, 0.0)
				break
		vision.rebuild()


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


## Waves of both teams meet on every lane, on their way round towers and each
## other. Notes where they stand and what they do.
func _march(out: Dictionary) -> void:
	seed(20270101)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20270101
	var wave := []
	var world_was := Game.world.get_children()
	for lane: Lane in Game.lanes:
		for i in WAVE:
			var m := Minion.new()
			m.configure(["melee", "caster", "cannon"][i % 3], lane.team_a if i % 2 == 0 else lane.enemy_of(lane.team_a))
			m.max_hp = 1.0e6
			m.hp = m.max_hp
			m.lane_z = rng.randf_range(-1.2, 1.2)
			m.set_lane(lane)
			Game.world.add_child(m)
			m.set_process(false)
			var at := lane.team_point(m.team, lane.length() * rng.randf_range(0.02, 0.5))
			m.global_position = at + Vector3(rng.randf_range(-2.5, 2.5), 0.0, rng.randf_range(-2.5, 2.5))
			wave.append(m)
	_whole = 0
	out["steps"] = []
	out["turns"] = []
	out["fights"] = []
	for i in MARCH:
		Game.vision.rebuild()
		Minion._grid_frame = -1
		for m in wave:
			if i % 97 == 50 and wave.find(m) % 5 == 0:
				m.apply_slow(0.4, 0.3)
			m._process(1.0 / 60.0)
			_whole += int(m._settled)
			out["steps"].append(m.global_position)
			out["turns"].append(m.rotation.y)
			out["fights"].append([wave.find(m.attack_target), m._windup_left, m._attack_cooldown, m.move_target, m._retarget_time, m._regroup_left])
	for m in wave:
		m.attack_target = null
	for n in Game.world.get_children():
		if not n in world_was:
			n.free()
	Minion.release_world()


## Seeded, so both passes ask the same questions in the same order.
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
