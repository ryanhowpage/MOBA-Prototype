extends Node

var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
	print(("PASS  " if ok else "FAIL  ") + label)


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 5:
		await get_tree().process_frame
	var koi: Array = Game.map_info.koi
	check(koi.size() == 2, "two river halves")
	var c: PrismKoiCamp = koi[0]
	var other: PrismKoiCamp = koi[1]
	for site in koi:
		var center := Vector2(site.position.x, site.position.z)
		var along := Vector2.ONE.normalized()
		check(not Game.walls.crosses(center - along * 4.0, center + along * 4.0, 2.0), "a four-meter-wide river path passes the Koi")
		check(SightBlockers.current().cloud_at(center) == -1, "Koi spot is clear of gas")
	for camp in Game.map_info.camps:
		check(camp.data.first_spawn_seconds == (195.0 if camp is PrismKoiCamp else 30.0), "first spawn: " + camp.data.display_name)
	Game.match_time = 195.0
	c._process(c.time_to_spawn())
	other._process(other.time_to_spawn())
	var fish: Monster = c.monsters[0]
	var me: Champion = Game.player
	me.global_position = fish.home + Vector3.ONE
	check(fish.max_hp == 805.0 and fish.armor == 20.0 and fish.energy_resist == 20.0, "spawn scaling and defenses")
	var first := fish.take_damage(10.0, me, Unit.DMG_TRUE)
	var dart := fish.take_damage(10.0, me, Unit.DMG_TRUE)
	check(is_equal_approx(dart, first * 0.7), "dart reduces subsequent hits")
	fish._think(0.1)
	check(fish.attack_target == null and fish.attack_damage == 0.0 and fish.move_speed == PrismKoiBrain.FLEE_SPEED, "darts without attacking")
	var aim: Vector3 = fish.move_target
	check(c.in_half(Vector2(aim.x, aim.z)), "dart stays inside its river half")
	for step in 10:
		fish._move_toward(aim, 0.1)
		check(c.in_half(Vector2(fish.position.x, fish.position.z)), "dart movement stays within the river")
	# Bounds: the swim range keeps clear of every lane and of brush.
	for site in koi:
		var span: Vector2 = site.swim_range(fish.radius)
		check(span.x < span.y and span.x > 4.0, "swim range clears mid: %s" % span)
		var side := signf(site.position.x)
		for s in [span.x, span.y]:
			for off in [-1.0, 0.0, 1.0]:
				var q: Vector3 = PrismKoiBrain.ALONG * side * s + Vector3(-PrismKoiBrain.ALONG.z, 0.0, PrismKoiBrain.ALONG.x) * off * (site.river_width * 0.5 - fish.radius)
				for l in Game.lanes:
					check(l.distance_to(q) >= l.width * 0.5 + fish.radius, "swim edge %.1f stays out of lanes" % s)
		var deep: Vector3 = site.clamp_swim_position(Vector3.ZERO, fish.radius)
		check(Game.flat_dist(deep, Vector3.ZERO) >= span.x - 0.01, "clamp keeps the Koi off mid")
		var far: Vector3 = site.clamp_swim_position(PrismKoiBrain.ALONG * side * 120.0, fish.radius)
		check(side * far.dot(PrismKoiBrain.ALONG) <= span.y + 0.01, "clamp keeps the Koi off the side lane")
	# Knocked past the dart leash while darting: it heads home, no per-frame flip.
	var kside := signf(c.position.x)
	fish.global_position = fish.home + PrismKoiBrain.ALONG * kside * 14.5
	fish.brain.flee_until = Game.match_time + 1.9
	var flips := 0
	var last_dir: float = fish.brain.direction
	var start_gap := absf((fish.global_position - fish.home).dot(PrismKoiBrain.ALONG))
	for f in 12:
		fish._think(0.05)
		if fish.brain.direction != last_dir:
			flips += 1
			last_dir = fish.brain.direction
		if fish.move_target != null:
			fish._move_toward(fish.move_target, 0.05)
	check(flips <= 1, "knocked past the leash, the dart doesn't ping-pong (flips %d)" % flips)
	check(absf((fish.global_position - fish.home).dot(PrismKoiBrain.ALONG)) < start_gap - 1.0, "knocked past the leash, it darts back toward home")
	fish.brain.flee_until = -1.0
	# Knocked sideways out of the river: swims back, no snap.
	var cross := Vector3(-PrismKoiBrain.ALONG.z, 0.0, PrismKoiBrain.ALONG.x)
	fish.global_position = fish.home + cross * 7.5
	var was := fish.global_position
	fish._think(0.05)
	fish._move_toward(fish.move_target, 0.05)
	check(Game.flat_dist(was, fish.global_position) <= fish.move_speed * 0.05 + 0.01, "knocked out sideways, it swims back instead of snapping")
	for f in 100:
		fish._think(0.05)
		if fish.move_target != null:
			fish._move_toward(fish.move_target, 0.05)
	check(Game.flat_dist(fish.global_position, c.clamp_swim_position(fish.global_position, fish.radius)) < 0.05, "and ends back inside the river")
	fish.global_position = fish.home
	fish.brain.last_hit = -INF
	fish.brain.returning = false
	# Long chase: hit every half second for 20 s; the Koi never leaves its leash
	# or its swim range, and spends time catchable between darts.
	var dart_time := 0.0
	var start_time := Game.match_time
	var dc_span: Vector2 = c.swim_range(fish.radius)
	var dc_side := signf(c.position.x)
	for tick in 200:
		if tick % 5 == 0:
			me.global_position = fish.global_position - PrismKoiBrain.ALONG * dc_side
			fish.take_damage(0.1, me, Unit.DMG_TRUE)
		fish._think(0.1)
		if fish.move_target != null:
			fish._move_toward(fish.move_target, 0.1)
		if Game.match_time < fish.koi_flee_until:
			dart_time += 0.1
		var s_now := dc_side * fish.global_position.dot(PrismKoiBrain.ALONG)
		if s_now < dc_span.x - 0.01 or s_now > dc_span.y + 0.01 or absf((fish.global_position - fish.home).dot(PrismKoiBrain.ALONG)) > PrismKoiBrain.FLEE_LEASH + 0.5:
			check(false, "chase stays in bounds at tick %d" % tick)
			break
		Game.match_time += 0.1
	check(dart_time <= 20.0 * 0.45, "Koi is catchable between darts (darting %.1f of 20 s)" % dart_time)
	Game.match_time += 8.1
	fish._think(0.1)
	check(fish.move_target == fish.home and fish.hp < fish.max_hp, "leash returns the injured Koi before healing")
	fish.global_position = fish.home
	fish._think(0.1)
	check(fish.hp == fish.max_hp, "heals on returning home after eight seconds")
	var base_speed := me.current_move_speed()
	var earned := me.stats.gold_earned
	var xp_before := me.xp
	var next_level := me.xp_to_next()
	var level_before := me.level
	check(fish.gold_value == 70 and fish.xp_value == 120, "normal camp reward values")
	fish.take_damage(99999.0, me, Unit.DMG_TRUE)
	check(c.owner_team == me.team and is_equal_approx(me.stats.gold_earned - earned, 70.0), "kill awards gold and captures the half")
	check(is_equal_approx(me.xp - xp_before + (next_level if me.level > level_before else 0.0), 120.0), "killer receives 120 XP")
	check(is_equal_approx(me.current_move_speed(), base_speed * 1.3), "current speeds allied units in this half")
	me.global_position = other.global_position
	check(is_equal_approx(me.current_move_speed(), base_speed), "other half has no speed bonus")
	me.global_position = c.global_position
	check(is_equal_approx(me.current_move_speed(), base_speed * 1.3), "current reapplies on return")
	Game.match_time += 30.0
	var point := Vector2(c.position.x, c.position.z)
	check(is_equal_approx(me.current_move_speed(), base_speed) and PrismKoiCamp.beacon_sees(me.team, point), "only the beacon lasts beyond 30 seconds")
	Game.match_time += 45.0
	check(not PrismKoiCamp.beacon_sees(me.team, point), "beacon expires after 75 seconds")
	check(c.time_to_spawn() == 150.0 and other.is_alive(), "independent respawn timers")
	c._process(150.0)
	check(c.is_alive(), "returns after 150 seconds")
	print("ALL PASSED" if failures == 0 else "FAILED: %d" % failures)
	get_tree().quit(1 if failures else 0)
