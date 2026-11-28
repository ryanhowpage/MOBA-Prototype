extends Node
## Headless test that the faster fog of war and target lists give the same
## answers as the simple versions. Run from the project folder:
##   godot --headless --path . res://tests/vision_perf_smoke.tscn
## Plays a 5v5 bot match at 6x speed. Every quarter second it works out what
## each team sees by checking every sight source against every unit (the
## old Vision.rebuild) and compares it with Vision's grid answer, and checks
## Game.visible_enemies_of (cached per rebuild) against enemies_of + can_see.
## It also checks a ward is only seen within its reveal radius, true sight
## sees it, and the cache follows a unit dying or leaving the registry.
## Prints PASS/FAIL lines; exits 1 on any failure.

const SPEED := 6.0

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	Engine.time_scale = 1.0
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(game_seconds: float) -> void:
	await get_tree().create_timer(game_seconds / Engine.time_scale, true, false, true).timeout


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	for f in 5:
		await get_tree().process_frame
	_check(Game.vision is Vision, "the match has a Vision node")
	# The player plays itself so both teams move around.
	Game.world.add_child(Game.world._new_bot(Game.player, 0))
	Engine.time_scale = SPEED

	var samples := 0
	var vision_mismatch := ""
	var list_mismatch := ""
	var seen_some := false
	var t := 0.0
	while t < 180.0:
		await _wait(0.25)
		t += 0.25
		Game.vision.rebuild()
		var brute := _brute_seen()
		for team in [Game.TEAM_BLUE, Game.TEAM_RED]:
			for u in Game.units:
				if not is_instance_valid(u) or not u.alive or u.team == team:
					continue
				var want: bool = brute[team].has(u.get_instance_id())
				var got: bool = Game.vision.is_visible_to(team, u)
				if want != got and vision_mismatch == "":
					vision_mismatch = "%s %s at %.1f s (want %s)" % [u.unit_name, u.name, t, want]
				if want and not u.is_structure:
					seen_some = true
			var a := Game.visible_enemies_of(team)
			var b := []
			for u in Game.enemies_of(team):
				if Game.can_see(team, u):
					b.append(u)
			if a != b and list_mismatch == "":
				list_mismatch = "team %d at %.1f s: %d cached vs %d direct" % [team, t, a.size(), b.size()]
		samples += 1
	_check(samples >= 600, "sampled the match (%d samples, %d units now)" % [samples, Game.units.size()])
	_check(seen_some, "teams saw enemy units that are not structures")
	_check(vision_mismatch == "", "the grid fog of war matches checking every source%s" % ("" if vision_mismatch == "" else " (first difference: " + vision_mismatch + ")"))
	_check(list_mismatch == "", "cached visible_enemies_of matches enemies_of + can_see%s" % ("" if list_mismatch == "" else " (" + list_mismatch + ")"))

	# Cache follows deaths and spawns within one rebuild.
	Engine.time_scale = 1.0
	Game.vision.rebuild()
	var list := Game.visible_enemies_of(Game.TEAM_BLUE)
	var victim = null
	for u in list:
		if u is Minion:
			victim = u
			break
	if victim != null:
		victim.alive = false
		_check(not Game.visible_enemies_of(Game.TEAM_BLUE).has(victim), "a unit that dies drops out of the cached list at once")
		victim.alive = true
	if victim != null:
		Game.unregister(victim)
		_check(not Game.visible_enemies_of(Game.TEAM_BLUE).has(victim), "a unit that leaves the registry drops out of the cached list at once")
		Game.register(victim)
		_check(Game.visible_enemies_of(Game.TEAM_BLUE).has(victim), "and comes back when it is registered again")
	else:
		_check(false, "found a visible red minion to test the cache with")

	# Stealth: a ward is seen only within its reveal radius, or by true sight.
	var ward = null
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.stealthed and u.team == Game.TEAM_RED:
			ward = u
			break
	if ward == null:
		ward = Game.world.get_node_or_null("Ward")
	if ward != null:
		var src = Game.player
		var saved_ts: bool = src.true_sight
		src.global_position = ward.global_position + Vector3(ward.reveal_radius + src.radius + ward.radius + 3.0, 0, 0)
		Game.vision.rebuild()
		var brute := _brute_seen()
		_check(Game.vision.is_visible_to(Game.TEAM_BLUE, ward) == brute[Game.TEAM_BLUE].has(ward.get_instance_id()),
			"a ward just outside reveal range: grid and full check agree")
		src.true_sight = true
		Game.vision.rebuild()
		brute = _brute_seen()
		_check(Game.vision.is_visible_to(Game.TEAM_BLUE, ward) == brute[Game.TEAM_BLUE].has(ward.get_instance_id()),
			"with true sight: grid and full check agree")
		src.true_sight = saved_ts
	else:
		print("SKIP  no red ward on the map to test stealth with")


## The old Vision.rebuild: every unit against every sight source.
func _brute_seen() -> Array:
	var v: Vision = Game.vision
	var sources: Array = [[], []]
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.reveals_fog() and u.team < sources.size():
			sources[u.team].append(u)
	var seen: Array = [{}, {}]
	for u in Game.units:
		if not is_instance_valid(u) or not u.alive:
			continue
		for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
			if t == u.team:
				continue
			if u.is_structure or u.revealed_until > Game.match_time or v._swept(u, t) or _spotted(u, sources[t]):
				seen[t][u.get_instance_id()] = true
	return seen


func _spotted(u, srcs: Array) -> bool:
	for s in srcs:
		var reach: float = s.sight_radius + u.radius
		if u.stealthed and not s.true_sight:
			reach = minf(reach, u.reveal_radius + s.radius + u.radius)
		if Game.flat_dist(s.global_position, u.global_position) <= reach:
			return true
	return false
