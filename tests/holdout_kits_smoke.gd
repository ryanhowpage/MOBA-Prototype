extends Node
## What works on an enemy Voyager works on Holdout's bosses and Raiders
## (Unit.counts_as_voyager): every Voyager casts its whole kit at both and
## attacks them, with every item and relic in turn, without a script error; a
## targeted ultimate finds the boss.

## Voyagers at a time, each with its own boss and Raider along the road.
const GROUP := 8
## Seconds of match between two presses.
const SECONDS := 0.45
const SPEED := 6.0


class Errors extends Logger:
	var lines := {}
	var now := ""

	func _log_error(fn: String, file: String, line: int, code: String, rationale: String, _notify: bool, kind: int, _trace: Array[ScriptBacktrace]) -> void:
		if kind == Logger.ERROR_TYPE_SCRIPT:
			lines["%s:%d %s: %s %s" % [file, line, fn, code, rationale]] = now


var _match
var _errors := Errors.new()
var _failed := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("FAIL ", what)


func _run() -> void:
	reparent(get_tree().root)
	OS.add_logger(_errors)
	HoldoutProgress.use_file("user://holdout_kits_smoke.cfg")
	MatchEnding.enabled = false
	var all := ChampionSelect.find_champions()
	Game.picked_champion = all[0]
	Game.picked_team_size = 1
	_match = load("res://holdout.tscn").instantiate()
	get_tree().root.add_child(_match)
	while not _match._started:
		await get_tree().process_frame
	# The waves stay out: this test lands its own enemies.
	_match.director.phase = "over"
	Engine.time_scale = SPEED
	var unable := []
	for from in range(0, all.size(), GROUP):
		await _group(all.slice(from, from + GROUP), from, unable)
	Engine.time_scale = 1.0
	for line in _errors.lines:
		_check(false, "%s (with %s)" % [line, _errors.lines[line]])
	print("R not cast at the boss: ", unable)
	print("holdout_kits_smoke: %d Voyagers, %d failures" % [all.size(), _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _wait(seconds: float) -> void:
	var to := Game.match_time + seconds
	while Game.match_time < to:
		await get_tree().process_frame


func _group(list: Array, from: int, unable: Array) -> void:
	_errors.now = ", ".join(list.map(func(d): return d.display_name))
	var d: HoldoutDirector = _match.director
	var road: Lane = Game.lanes[0]
	var items: Array = Shop.all_items().filter(func(it): return it.tier == "completed")
	var relics := Relics.all()
	var fights := []
	for i in list.size():
		var at := road.point_at(30.0 + 20.0 * i)
		var c: Champion = _match._spawn_champion(list[i], Game.TEAM_BLUE)
		c.teleport_to(at)
		while c.level < c.max_level():
			c.gain_xp(c.xp_to_next() - c.xp)
		for key in c.ranks:
			c.ranks[key] = c.data.max_rank(c.abilities[key]) if c.data.has_method("max_rank") else 3
		for k in 6:
			c.inventory.slots[k] = items[((from + i) * 6 + k) % items.size()]
		c.relic = relics[(from + i) % relics.size()]
		c.recalculate_stats()
		c.max_hp = 1e6
		c.hp = 1e6
		while c.open_talent_tier() != null and c.order_pick_talent((from + i) % 2):
			pass
		var boss := d._add("relay_beast" if i % 2 else "sentinel", road, road.point_at(33.0 + 20.0 * i), 0.0, 0)
		var raider := d._add("raider", road, road.point_at(32.0 + 20.0 * i), 1.5, 0)
		for u in [boss, raider]:
			u.max_hp = 1e6
			u.hp = 1e6
		fights.append([c, boss, raider])
	await _wait(0.2)
	for which in [1, 2]:
		for key in ["Q", "W", "E", "R"]:
			for f in fights:
				var c: Champion = f[0]
				if not c.alive or not is_instance_valid(f[which]):
					continue
				c.cooldowns[key] = 0.0
				c.mana = c.max_mana
				c.stop()
				# In reach, or a targeted spell only says "too far".
				if Game.flat_dist(c.global_position, f[which].global_position) > 3.0:
					c.teleport_to(Game.push_out_of_rocks(f[which].global_position + Vector3(2.0, 0, 0), c.radius))
				var did := c.cast(key, f[which].global_position)
				if not did and key == "R" and which == 1:
					unable.append("%s (%s)" % [c.data.display_name, AbilityRunner.why_no_target(c, c.abilities[key], f[which].global_position)])
			await _wait(SECONDS)
			# A second press: recasts, releases and leaving a channel.
			for f in fights:
				var c: Champion = f[0]
				if c.alive and is_instance_valid(f[which]):
					c.cast(key, f[which].global_position)
					if c.is_charging():
						c.release_charge(f[which].global_position)
					c.order_attack(f[which])
			await _wait(SECONDS)
	# Then a bot plays each of them.
	for f in fights:
		for u in f:
			if is_instance_valid(u):
				u.hp = u.max_hp * 0.4
		var ai: HoldoutBot = _match._holdout_bot(f[0], 1, 2)
		_match.add_child(ai)
		f.append(ai)
	await _wait(6.0)
	for f in fights:
		f.pop_back().free()
	# Zerus's Crystallize executes a boss.
	for f in fights:
		if f[0].zerus != null and f[0].alive and is_instance_valid(f[1]) and f[1].alive:
			var e: AbilityData = f[0].zerus.condensed_e(f[0])
			f[1].hp = f[1].max_hp * 0.04
			f[0].zerus.shells[f[1]] = {"at": Game.match_time, "a": e, "n": e.execute_stacks}
			await _wait(0.2)
			_check(not is_instance_valid(f[1]) or not f[1].alive, "Crystallize executes a boss")
	# Both fall to the Voyager: kill resets and takedown items.
	for f in fights:
		for u in [f[2], f[1]]:
			if is_instance_valid(u) and u.alive:
				u.take_damage(1e7, f[0], Unit.DMG_TRUE)
	await _wait(0.3)
	# Nobody leaves a real match: what is still on them goes first.
	for z in _match.find_children("*", "", true, false):
		if is_instance_valid(z) and z is KitZone:
			z.free()
	for f in fights:
		for u in f:
			if is_instance_valid(u):
				Game.unregister(u)
				u.queue_free()
	for n in _match.get_children():
		if n is Unit and n != Game.player and not n.is_structure and not n.is_queued_for_deletion():
			Game.unregister(n)
			n.queue_free()
	d.foes.clear()
	await _wait(0.1)
