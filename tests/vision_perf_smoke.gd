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
## Terrain sight: the full check tests every wall, rock and cloud directly
## (no grid), and set-ups check walls hide units, clouds hide units from
## outside but not from inside or up close, attacking from a cloud gives you
## away, structures see through everything, and the blocker grid agrees
## with testing every shape. Prints how long a Vision rebuild takes.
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
	var rebuild_usec := 0
	while t < 180.0:
		await _wait(0.25)
		t += 0.25
		var t0 := Time.get_ticks_usec()
		Game.vision.rebuild()
		rebuild_usec += Time.get_ticks_usec() - t0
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
	var avg_ms := rebuild_usec / 1000.0 / maxf(1.0, samples)
	print("INFO  Vision.rebuild takes %.2f ms on average with terrain sight" % avg_ms)
	_check(avg_ms < 6.0, "Vision.rebuild stays under 6 ms in a 5v5 (%.2f ms)" % avg_ms)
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

	_terrain_checks()


## Line of sight and clouds with units placed by hand.
func _terrain_checks() -> void:
	var blk := SightBlockers.current()
	_check(blk.has_walls() and not blk.clouds.is_empty(), "the 5v5 map has sight blockers (%d edges, %d rocks, %d solid blocks) and %d static clouds" % [blk.segments.size(), blk.circles.size(), blk.solids.size(), blk.clouds.size()])
	# The blocker grid against every shape, on random lines.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var grid_mismatch := 0
	var any_blocked := 0
	for i in 3000:
		var a := Vector2(rng.randf_range(-55, 55), rng.randf_range(-55, 55))
		var b := a + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.5, 14.0)
		var want := _brute_blocked(a, b)
		if want:
			any_blocked += 1
		if blk.blocked(a, b) != want:
			grid_mismatch += 1
	_check(grid_mismatch == 0 and any_blocked > 100, "blocker grid agrees with testing every wall and rock on 3000 lines (%d differ, %d blocked)" % [grid_mismatch, any_blocked])
	var poly := blk.visibility_polygon(Vector2(-38.0, 12.5), 10.0)
	var inside := true
	var cut := false
	for v in poly:
		var d := v.distance_to(Vector2(-38.0, 12.5))
		inside = inside and d <= 10.01
		cut = cut or d < 9.0
	_check(poly.size() >= 72 and inside and cut, "a sight polygon in a corridor stays in range and is cut by the blocks (%d points)" % poly.size())
	var mask := blk.mask_texture().get_image()
	var red := 0
	var green := 0
	for x in range(0, mask.get_width(), 2):
		for z in range(0, mask.get_height(), 2):
			var c := mask.get_pixel(x, z)
			red += 1 if c.r > 0.5 else 0
			green += 1 if c.g > 0.0 else 0
	_check(red > 200 and green > 20, "the fog mask has walls (%d) and clouds (%d) painted in" % [red, green])

	# Hand-placed units: freeze everything else.
	for u in Game.units:
		if u is Champion and is_instance_valid(u):
			u.set_process(false)
	var me: Champion = Game.player
	var foe: Champion = null
	for u in Game.units:
		if u is Champion and u.team == Game.TEAM_RED:
			foe = u
			break
	if foe == null:
		_check(false, "found a red Voyager for the terrain checks")
		return
	# Either Voyager may have died on the last tick of the bot match.
	me.revive_now()
	foe.revive_now()
	_check(me.alive and foe.alive, "both Voyagers are alive for the terrain sight checks")
	var others := []
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.reveals_fog() and u != me and u.team == Game.TEAM_BLUE:
			others.append([u, u.sight_radius])
			u.sight_radius = 0.0
	foe.revealed_until = 0.0
	Game.vision.reveal_all_until = [0.0, 0.0]
	# Jungle block between us: the narrow block at x -36.6..-31.5, z 8.7..16.7.
	me.global_position = Vector3(-38.0, 0, 12.5)
	foe.global_position = Vector3(-30.0, 0, 12.0)
	Game.vision.rebuild()
	_check(not Game.vision.is_visible_to(Game.TEAM_BLUE, foe), "an enemy 8 m away behind a jungle block is hidden")
	foe.global_position = Vector3(-38.0, 0, 4.5)
	Game.vision.rebuild()
	_check(Game.vision.is_visible_to(Game.TEAM_BLUE, foe), "the same distance down an open corridor is seen")
	# Clouds: the brush just inside the top lane's middle jungle opening, round
	# (-63.1, -10). Sight lines run along -x, out over the open lane; the
	# same-cloud check runs along z.
	var cloud_pt := Vector3(-63.1, 0, -10.0)
	foe.global_position = cloud_pt
	foe.cloud_exposed_until = 0.0
	me.global_position = cloud_pt + Vector3(-7.0, 0, 0)
	Game.vision.rebuild()
	_check(not Game.vision.is_visible_to(Game.TEAM_BLUE, foe), "an enemy in a static cloud is hidden from 7 m outside it")
	me.global_position = cloud_pt + Vector3(-2.8, 0, 0)
	Game.vision.rebuild()
	_check(Game.vision.is_visible_to(Game.TEAM_BLUE, foe), "and seen from touching distance")
	me.global_position = cloud_pt + Vector3(0, 0, -2.0)
	foe.global_position = cloud_pt + Vector3(0, 0, 2.0)
	Game.vision.rebuild()
	_check(Game.vision.is_visible_to(Game.TEAM_BLUE, foe), "and seen from inside the same cloud")
	me.global_position = cloud_pt + Vector3(-8.0, 0, 0)
	foe.global_position = cloud_pt
	foe.expose_from_cloud()
	Game.vision.rebuild()
	_check(Game.vision.is_visible_to(Game.TEAM_BLUE, foe), "attacking from a cloud gives the attacker away")
	foe.cloud_exposed_until = 0.0
	Game.vision.rebuild()
	_check(not Game.vision.is_visible_to(Game.TEAM_BLUE, foe), "and the cloud hides them again afterwards")
	me.true_sight = true
	Game.vision.rebuild()
	_check(Game.vision.is_visible_to(Game.TEAM_BLUE, foe), "true sight sees into a cloud")
	me.true_sight = false
	Game.vision.rebuild()
	var brute := _brute_seen()
	_check(Game.vision.is_visible_to(Game.TEAM_BLUE, foe) == brute[Game.TEAM_BLUE].has(foe.get_instance_id()), "hand-placed cases: grid and full check agree")
	# Structures see a full circle: a blue tower sees past a wall.
	var tower = null
	for u in Game.units:
		if u is Tower and u.team == Game.TEAM_BLUE and u.alive:
			tower = u
			break
	for o in others:
		if o[0] == tower:
			tower.sight_radius = o[1]
	if tower != null:
		me.global_position = Vector3(-55, 0, 55)
		var tp: Vector3 = tower.global_position
		foe.global_position = tp + Vector3(4, 0, 0)
		Game.vision.rebuild()
		_check(Game.vision.is_visible_to(Game.TEAM_BLUE, foe), "towers see a full circle")
	for o in others:
		if is_instance_valid(o[0]):
			o[0].sight_radius = o[1]


## Testing every wall segment and rock, no grid.
func _brute_blocked(a: Vector2, b: Vector2) -> bool:
	var blk := SightBlockers.current()
	for s in blk.segments:
		if Geometry2D.segment_intersects_segment(a, b, Vector2(s.x, s.y), Vector2(s.z, s.w)) != null:
			return true
	for c in blk.circles:
		var o := Vector2(c.x, c.y)
		if o.distance_to(Geometry2D.get_closest_point_to_segment(o, a, b)) < c.z:
			return true
	return false


func _brute_cloud(p: Vector2) -> int:
	for i in Game.clouds.size():
		if Geometry2D.is_point_in_polygon(p, Game.clouds[i]):
			return i
	return -1


func _brute_clear(from: Vector2, to: Vector2, radius: float) -> bool:
	if not _brute_blocked(from, to):
		return true
	var side := (to - from).orthogonal().normalized() * radius * 0.9
	return radius > 0.05 and (not _brute_blocked(from, to + side) or not _brute_blocked(from, to - side))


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
			if t == u.team or (u is Champion and u.hidden_in_peak_drop()):
				continue  # Under the ground or above the clouds, nobody sees them.
			if u.is_structure or u.is_revealed_to(t) or v._swept(u, t) or _beacon_spotted(u, t) or _spotted(u, sources[t]):
				seen[t][u.get_instance_id()] = true
	# Domes and clouds hide units by the same rule in both.
	seen.append({})
	VisionDome.filter_seen(seen, v._src)
	return seen


func _beacon_spotted(u, team: int) -> bool:
	if u.stealthed:
		return false
	var p := Vector2(u.position.x, u.position.z)
	if u.cloud_exposed_until <= Game.match_time and _brute_cloud(p) >= 0:
		return false
	for camp in Game.map_info.get("koi", []):
		if camp.owner_team == team and camp.beacon_until > Game.match_time:
			var same_half: bool = (camp.position.x < 0.0) == (p.x + p.y < 0.0)
			if same_half and absf(p.x - p.y) / sqrt(2.0) <= camp.river_width / 2.0:
				return true
	return false


func _spotted(u, srcs: Array) -> bool:
	for s in srcs:
		var reach: float = s.effective_sight() + u.radius
		if u.stealthed and not s.true_sight:
			if u.reveal_radius <= 0.0:
				continue
			reach = minf(reach, u.reveal_radius + s.radius + u.radius)
		if Game.flat_dist(s.global_position, u.global_position) > reach:
			continue
		if s.is_structure:
			return true
		var sp := Vector2(s.global_position.x, s.global_position.z)
		var up := Vector2(u.global_position.x, u.global_position.z)
		var uc := -1 if u.is_structure or u.cloud_exposed_until > Game.match_time else _brute_cloud(up)
		if uc >= 0 and uc != _brute_cloud(sp) and not s.true_sight \
				and sp.distance_to(up) > SightBlockers.CLOUD_TOUCH + s.radius + u.radius:
			continue
		if _brute_clear(sp, up, u.radius):
			return true
	return false
