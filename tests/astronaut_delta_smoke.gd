extends Node
## Headless test for the Astronaut on The Delta (three teams). Run from the
## project folder:
##   godot --headless --path . res://tests/astronaut_delta_smoke.tscn
## Starts a 3v3v3 match with Astronaut on blue and checks that his kit treats
## both other teams as enemies and only blue as allies: Safety Tether leashes
## and snaps on green; Momentum Shot pins green into red, but never stuns a
## blue ally it carries a target into; Lifeline only reels blue (a green
## champion by the cursor doesn't count); field samples show and sync only to
## blue, and neither red nor green can pick them up; the corridor carries
## green and red riders without the exit haste, Crew Only keeps them both out,
## and Zero-G freezes both. Then a bot plays Astronaut on red, and another on
## green, for a while and must cast his abilities.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0
var astro: Champion
var ally: Champion
var red: Champion
var green: Champion


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(480.0, true, false, true).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	await _run()
	_finish()


func _finish() -> void:
	Engine.time_scale = 1.0
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _first(pred: Callable):
	for u in Game.units:
		if is_instance_valid(u) and pred.call(u):
			return u
	return null


func _place(u, pos: Vector3) -> void:
	u.global_position = pos
	u._last_pos = pos
	u.stop()
	u.knocked = false
	u.stun_time = 0.0
	u.slow_time = 0.0
	u.haste_time = 0.0
	u.leash_time = 0.0
	u.leash_by = null
	u.hp = u.max_hp
	u.shield = 0.0


## Puts every champion but `keep` far out of the way.
func _park(keep: Array) -> void:
	var i := 0
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and not keep.has(u):
			_place(u, Vector3(-60 + i * 3.0, 0, 0))
			i += 1


func _clear_minions() -> void:
	for u in Game.units.duplicate():
		if is_instance_valid(u) and u is Minion:
			u.queue_free()


func _ready_all() -> void:
	astro.mana = astro.max_mana
	for k in astro.cooldowns:
		astro.cooldowns[k] = 0.0
	for k in astro.charges:
		astro.charges[k] = astro.abilities[k].charges


func _max_stuns(units: Array, seconds: float) -> Array:
	var best := []
	best.resize(units.size())
	best.fill(0.0)
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		for i in units.size():
			best[i] = maxf(best[i], units[i].stun_time)
		await get_tree().process_frame
	return best


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.THREE_TEAMS
	Game.picked_champion = load("res://data/astronaut.tres")
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	_check(Game.team_count == 3, "a Delta match plays three teams")
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	for n in get_tree().root.find_children("*", "JungleAI", true, false):
		n.queue_free()
	await _frames()
	astro = Game.player
	ally = _first(func(u): return u.is_champion and u.team == Game.TEAM_BLUE and u != astro)
	red = _first(func(u): return u.is_champion and u.team == Game.TEAM_RED)
	green = _first(func(u): return u.is_champion and u.team == Game.TEAM_GREEN)
	_check(astro != null and astro.data.resource_path.ends_with("astronaut.tres") and ally != null and red != null and green != null, "Astronaut on blue, with an ally, a red and a green Voyager")
	if astro == null or ally == null or red == null or green == null:
		return
	for i in 17:
		astro.gain_xp(astro.xp_to_next())
	astro.skill_points = 20
	for k in astro.ability_order:
		while astro.order_level_ability(k):
			pass
	_clear_minions()
	# An open patch of ground: the middle of The Delta, away from towers.
	var me := _open_spot()
	await _tether(me)
	await _pin(me)
	await _lifeline(me)
	await _samples(me)
	await _corridor(me)
	await _bots()


## A spot with room on every side and no tower within 14 m.
func _open_spot() -> Vector3:
	var best := Vector3.ZERO
	for x in range(-20, 21, 4):
		for z in range(-20, 21, 4):
			var p := Vector3(x, 0, z)
			var ok := true
			for u in Game.units:
				if is_instance_valid(u) and u.is_structure and Game.flat_dist(u.global_position, p) < 14.0:
					ok = false
					break
			if ok and Game.push_out_of_rocks(p, 1.0).distance_to(p) < 0.01 and Game.push_out_of_rocks(p + Vector3(8, 0, 0), 1.0).distance_to(p + Vector3(8, 0, 0)) < 0.01:
				return p
	return best


func _tether(me: Vector3) -> void:
	print("\n== Safety Tether on a green Voyager")
	_park([astro, green])
	_place(astro, me)
	_place(green, me + Vector3(6, 0, 0))
	_ready_all()
	_check(astro.cast("Q", green.global_position), "Safety Tether cast at green")
	await _wait(0.7)
	_check(green.leash_time > 0.0 and green.leash_by == astro, "green is leashed to Astronaut")
	green.stun_time = 0.0
	green.global_position = astro.global_position + Vector3(7.5, 0, 0)
	await _frames(2)
	_check(green.stun_time > 0.9 and green.leash_time <= 0.0, "and the snap stuns green (%.2f s)" % green.stun_time)


func _pin(me: Vector3) -> void:
	print("\n== Momentum Shot across teams")
	var e: AbilityData = astro.abilities["E"]
	_park([astro, green, red])
	_place(astro, me)
	_place(green, me + Vector3(4, 0, 0))
	_place(red, me + Vector3(6, 0, 0))
	_ready_all()
	astro.cast("E", green.global_position)
	var s := await _max_stuns([green, red], 0.8)
	_check(s[0] > e.pin_stun - 0.15 and s[1] > e.pin_stun - 0.15, "green pinned into red: both stunned (%.2f and %.2f s)" % [s[0], s[1]])
	# Into a blue ally: no pin, and the ally is never stunned.
	_park([astro, green, ally])
	_place(astro, me)
	_place(green, me + Vector3(4, 0, 0))
	_place(ally, me + Vector3(6, 0, 0))
	_ready_all()
	astro.cast("E", green.global_position)
	s = await _max_stuns([green, ally], 0.8)
	_check(s[1] <= 0.0, "a blue ally behind the target is not stunned")
	_check(s[0] > 0.6 and s[0] < e.pin_stun - 0.15, "and the target gets only the short stun (%.2f s)" % s[0])


func _lifeline(me: Vector3) -> void:
	print("\n== Lifeline picks only blue")
	_park([astro, green])
	_place(astro, me)
	_place(green, me + Vector3(0, 0, 6))
	_ready_all()
	var gp := green.global_position
	_check(not astro.cast("W", green.global_position), "with only a green Voyager by the cursor, Lifeline doesn't cast")
	await _frames(3)
	_check(green.shield <= 0.0 and Game.flat_dist(green.global_position, gp) < 0.1, "and green is neither shielded nor moved")
	_place(ally, me + Vector3(0, 0, 7))
	_ready_all()
	_check(astro.cast("W", green.global_position), "with a blue ally there too, it casts")
	_check(ally.shield > 0.0 and green.shield <= 0.0, "and shields the ally, not green")


func _samples(me: Vector3) -> void:
	print("\n== Field samples on three teams")
	_park([astro])
	_place(astro, me)
	# Samples start early in the match, so clear any that already drifted in.
	for old in FieldSample.all():
		old.queue_free()
	astro._sample_next = Game.match_time
	await _frames(3)
	astro._sample_next = Game.match_time + 1000.0
	var all := FieldSample.all()
	_check(all.size() == 1, "a sample drifts in")
	if all.is_empty():
		return
	var s: FieldSample = all[0]
	_check(s.shown(), "blue sees it")
	var real = Game.player
	Game.player = red
	var red_sees := s.shown()
	Game.player = green
	var green_sees := s.shown()
	Game.player = real
	_check(not red_sees and not green_sees, "neither red nor green sees it")
	_check(FieldSample.positions_for(Game.TEAM_BLUE).size() == 1 and FieldSample.positions_for(Game.TEAM_RED).is_empty() and FieldSample.positions_for(Game.TEAM_GREEN).is_empty(), "online, only blue players are sent its position")
	await _wait(FieldSample.DRIFT + 0.1)
	var n0 := astro.samples_collected
	for enemy in [red, green]:
		_place(enemy, s.global_position)
		await _frames(3)
		_check(is_instance_valid(s) and astro.samples_collected == n0, "%s can't collect it" % Game.team_name(enemy.team).to_lower())
		_place(enemy, Vector3(-60, 0, 10))
	_place(ally, s.global_position)
	await _frames(3)
	_check(is_instance_valid(s) and astro.samples_collected == n0, "a blue ally can't collect it")
	_place(ally, Vector3(-60, 0, 14))
	_place(astro, s.global_position)
	await _frames(3)
	_check(astro.samples_collected == n0 + 1, "Astronaut collects it")


func _corridor(me: Vector3) -> void:
	print("\n== Slingshot Corridor with three teams")
	var r: AbilityData = astro.abilities["R"]
	var start := me + Vector3(-10, 0, 0)
	_park([astro, red, green])
	_place(astro, start + Vector3(0, 0, 8))
	_ready_all()
	# Cast from beside the mouth so Astronaut doesn't ride it himself.
	_check(astro.cast("R", astro.global_position + Vector3(10, 0, 0)), "Slingshot Corridor cast")
	var corridor: CorridorEffect = null
	for n in Game.world.get_children():
		if n is CorridorEffect:
			corridor = n
	_check(corridor != null, "a corridor opens")
	if corridor == null:
		return
	await _wait(0.4)
	var ride_time := r.cast_range / r.ride_speed + 0.4
	for enemy in [red, green]:
		_place(enemy, corridor.start + corridor.direction() * 1.0)
		await _frames(3)
		var team := Game.team_name(enemy.team).to_lower()
		_check(enemy.knocked and corridor.riders.has(enemy), "%s can ride it" % team)
		await _wait(ride_time)
		_check(not enemy.knocked and enemy.haste_time <= 0.0, "and %s gets no exit speed boost" % team)
		# Wait beside the exit: by blue's base the tower kills it mid-test.
		_place(enemy, corridor.end + Vector3(0, 0, 5 if enemy == red else -5))
	corridor.queue_free()
	await _frames()
	# Crew Only and Zero-G: neither enemy team gets in, and the pulse hits both.
	corridor = CorridorEffect.new()
	var a: AbilityData = r.duplicate()
	a.allies_only = true
	a.exit_pulse_radius = 3.0
	a.exit_pulse_stun = 1.0
	Game.world.add_child(corridor)
	corridor.setup(astro, start, Vector3(1, 0, 0), a)
	for enemy in [red, green]:
		_place(enemy, corridor.start + corridor.direction() * 1.0)
	await _frames(4)
	_check(not red.knocked and not green.knocked and corridor.riders.is_empty(), "Crew Only keeps red and green out")
	_check(red.alive and green.alive, "both enemies are alive for the pulse")
	_place(red, corridor.end + Vector3(0, 0, 1.5))
	_place(green, corridor.end + Vector3(0, 0, -1.5))
	_place(ally, corridor.start + corridor.direction() * 1.0)
	await _frames(3)
	_check(corridor.riders.has(ally), "a blue ally rides it")
	await _wait(r.cast_range / a.ride_speed + 0.4)
	_check(red.stun_time > 0.0 and green.stun_time > 0.0, "Zero-G freezes red and green at the exit (%.2f, %.2f s)" % [red.stun_time, green.stun_time])
	_check(ally.stun_time <= 0.0 and ally.haste_time > 0.0, "and the ally comes out hasted, not frozen")
	corridor.queue_free()
	await _frames()


## A fresh Delta match with an Astronaut bot on red, then one on green
## (one Astronaut per match), each played for a while.
func _bots() -> void:
	for team in [Game.TEAM_RED, Game.TEAM_GREEN]:
		await _bot_match(team)


func _bot_match(team: int) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var data: ChampionData = load("res://data/astronaut.tres")
	var side := Game.team_name(team).to_lower()
	print("\n== A bot plays Astronaut on %s" % side)
	Game.picked_champion = setup.blue_team[0]
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_champions[team] = [data]
	Game.picked_bot_lanes = [[], [], []]
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	Game.player.set_process(false)
	var bot = _first(func(u): return u.is_champion and u.data == data)
	_check(bot != null and bot.team == team, "an Astronaut bot plays on %s" % side)
	if bot == null:
		return
	while bot.level < 6:
		bot.gain_xp(bot.xp_to_next())
	Engine.time_scale = 6.0
	await get_tree().create_timer(300.0 / Engine.time_scale, true, false, true).timeout
	Engine.time_scale = 1.0
	var p: Vector3 = bot.global_position
	_check(bot.seen_abilities.size() >= 1, "the %s Astronaut bot casts his abilities (%s)" % [side, ", ".join(bot.seen_abilities.keys())])
	_check(absf(p.x) <= Game.map_half.x + 0.01 and absf(p.z) <= Game.map_half.y + 0.01 and is_finite(bot.hp), "and stays on the map with sane health")
