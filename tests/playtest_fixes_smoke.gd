extends Node
## Headless checks for the Nov 29 playtest fixes. Run from the project folder:
##   godot --headless --path . res://tests/playtest_fixes_smoke.tscn
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(240.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	await _run()
	_finish()


func _finish() -> void:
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


func _champs(team: int) -> Array:
	return Game.units.filter(func(u): return is_instance_valid(u) and u.is_champion and u.team == team)


func _place(u, pos: Vector3) -> void:
	u.global_position = pos
	u._last_pos = pos
	u.stop()
	u.hp = u.max_hp


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	for u in Game.units.duplicate():
		if is_instance_valid(u) and u is Minion:
			u.queue_free()
	await _frames()
	await _cooldowns_while_dead()
	await _kill_credit()
	await _fountain_turret()
	await _bot_wards()
	await _core_towers()


func _cooldowns_while_dead() -> void:
	print("\n== Ability cooldowns run while dead")
	var c = _champs(Game.TEAM_BLUE)[1]
	for k in c.cooldowns:
		c.cooldowns[k] = 10.0
	c.take_damage(c.max_hp * 100.0, null, Unit.DMG_TRUE)
	await _frames()
	_check(not c.alive, "the Voyager is dead")
	await _wait(1.5)
	var k: String = c.cooldowns.keys()[0]
	_check(c.cooldowns[k] < 9.0, "%s's cooldown kept running while dead (10.0 -> %.1f)" % [k, c.cooldowns[k]])


func _kill_credit() -> void:
	print("\n== A death to a minion credits the last enemy Voyager within 15 s")
	var victim = _champs(Game.TEAM_BLUE)[2]
	var hunter = _champs(Game.TEAM_RED)[2]
	var minion := Minion.new()
	_place(victim, Vector3(0, 0, 0))
	victim.take_damage(50.0, hunter, Unit.DMG_TRUE)
	var kills: int = hunter.kills
	var gold: float = hunter.gold
	var feed := []
	var on_died := func(u, k): if u == victim: feed.append(k)
	Game.unit_died.connect(on_died)
	victim.take_damage(victim.max_hp * 100.0, minion, Unit.DMG_TRUE)
	await _frames()
	_check(feed.size() == 1 and feed[0] == hunter, "the kill is reported as the enemy Voyager's")
	_check(hunter.kills == kills + 1 and hunter.gold > gold, "they get the kill and its gold (%d -> %d kills, +%.0f gold)" % [kills, hunter.kills, hunter.gold - gold])
	# Too long ago: the minion keeps the kill.
	victim.respawn_left = 0.0
	await _frames(3)
	_place(victim, Vector3(0, 0, 0))
	victim.take_damage(50.0, hunter, Unit.DMG_TRUE)
	victim.last_hit_at = Game.match_time - 16.0
	feed.clear()
	kills = hunter.kills
	victim.take_damage(victim.max_hp * 100.0, minion, Unit.DMG_TRUE)
	await _frames()
	_check(feed.size() == 1 and feed[0] == minion and hunter.kills == kills, "after 15 s the minion keeps the kill")
	Game.unit_died.disconnect(on_died)
	minion.free()
	victim.respawn_left = 0.0
	await _frames(3)


func _fountain_turret() -> void:
	print("\n== Fountain turrets stop spawn camping")
	var turrets := Game.units.filter(func(u): return is_instance_valid(u) and u is FountainTurret)
	_check(turrets.size() == 2, "each fountain has a turret (%d)" % turrets.size())
	var red_turret = null
	for t in turrets:
		if t.team == Game.TEAM_RED:
			red_turret = t
	if red_turret == null:
		return
	var camper = _champs(Game.TEAM_BLUE)[3]
	_place(camper, red_turret.global_position + Vector3(3, 0, 0))
	var hp0: float = camper.hp
	await _wait(1.5)
	_check(camper.hp < hp0 - 600.0 or not camper.alive, "a blue Voyager in red's fountain is shot hard (%.0f -> %.0f)" % [hp0, camper.hp])
	_check(not red_turret.targetable and red_turret.take_damage(1e6, camper) == 0.0, "the turret can't be targeted or damaged")
	_check(Game.enemies_of(Game.TEAM_BLUE).find(red_turret) == -1, "abilities never pick it as a target")
	var ally = _champs(Game.TEAM_RED)[3]
	_place(ally, red_turret.global_position + Vector3(-3, 0, 0))
	await _wait(0.5)
	_check(ally.hp == ally.max_hp, "it leaves its own team alone")
	if camper.alive:
		_place(camper, Vector3(0, 0, 0))
	else:
		camper.respawn_left = 0.0
	_place(ally, Vector3(-5, 0, -5))
	await _frames(3)


func _bot_wards() -> void:
	print("\n== Bots ward where it adds sight")
	var bot_champ = _champs(Game.TEAM_BLUE)[4]
	var ai := BotAI.new()
	ai.champ = bot_champ
	ai.lane = Game.lanes[0]
	var l = ai.lane
	_place(bot_champ, l.team_point(Game.TEAM_BLUE, l.length() * 0.3))
	await _frames()
	Game.team_systems.drone_timer = 300.0
	var spot = ai._ward_spot()
	_check(spot != null, "a lane bot finds a ward spot")
	if spot == null:
		ai.free()
		return
	# Our own ward already there: the bot picks somewhere else (or nowhere).
	var w := Ward.new()
	w.configure(Game.TEAM_BLUE, bot_champ, Shop.get_item("scout_ward"))
	Game.world.add_child(w)
	w.global_position = spot
	await _frames()
	var again = ai._ward_spot()
	_check(again == null or Game.flat_dist(again, spot) > BotAI.WARD_OVERLAP, "it doesn't stack a ward on one its team already has")
	w.queue_free()
	# Drones about to spawn: a bot near the pit wards the pit first.
	var pit: Vector3 = Game.map_info["pits"]["salvage"]
	_place(bot_champ, pit + (Vector3.ZERO - pit).normalized() * 14.0)
	Game.team_systems.drone_timer = 30.0
	var obj = ai._objective_ward_spot()
	_check(obj != null and Game.flat_dist(obj, pit) < Game.flat_dist(bot_champ.global_position, pit), "with drones 30 s away, a nearby bot wards toward their pit")
	Game.team_systems.drone_timer = 300.0
	_check(ai._objective_ward_spot() == null, "with drones minutes away it wards its lane instead")
	ai.free()
	_place(bot_champ, Vector3(-10, 0, 10))
	await _frames(2)


func _core_towers() -> void:
	print("\n== Core towers")
	var red: Dictionary = Game.map_info[Game.TEAM_RED]
	var core = red["core"]
	var cts: Array = red["core_towers"]
	var me = _champs(Game.TEAM_BLUE)[0]
	_check(not core.targetable, "the core starts protected")
	var hp0: float = core.hp
	_place(me, core.global_position + Vector3(3, 0, 3))
	me.order_attack(core) if me.has_method("order_attack") else null
	await _wait(2.0)
	_check(core.hp >= hp0, "the core can't be hit while its core towers stand (%.0f -> %.0f)" % [hp0, core.hp])
	# Open a gate: the core towers can now be hit, and they shoot.
	red["gates"][0].take_damage(1e9, me, Unit.DMG_TRUE)
	await _frames(3)
	for ct in cts:
		print("  core tower targetable=%s range=%.1f dmg=%.0f at %s" % [ct.targetable, ct.attack_range, ct.attack_damage, ct.global_position])
	var ct = cts[0]
	if Game.player != null:
		me = Game.player
	var aims := []
	var on_fx := func(kind, unit, _pos, _info): if kind == "tower_aim" and unit == me: aims.append(1)
	Game.fx.connect(on_fx)
	_place(me, ct.global_position + Vector3(ct.attack_range * 0.6, 0, 0))
	var me_hp: float = me.hp
	await _wait(3.0)
	Game.fx.disconnect(on_fx)
	_check(not aims.is_empty(), "a tower shooting you raises the tower warning (%d shots)" % aims.size())
	_check(me.hp < me_hp, "a core tower shoots a Voyager in its range (%.0f -> %.0f)" % [me_hp, me.hp])
	# Both core towers fall: the core opens.
	var ct0_pos: Vector3 = cts[0].global_position
	for t in cts.duplicate():
		t.take_damage(1e9, me, Unit.DMG_TRUE)
	await _frames(3)
	_check(core.targetable, "with both core towers down the core can be hit")
	# Red recaptures one of its core towers: the core is protected again.
	var ruin = null
	for r in Game.team_systems.ruins:
		if is_instance_valid(r) and Game.flat_dist(r.global_position, ct0_pos) < 0.5:
			ruin = r
	_check(ruin != null, "a ruin stands where the core tower fell")
	if ruin == null:
		return
	var defender = _champs(Game.TEAM_RED)[0]
	_place(defender, ruin.global_position + Vector3(1, 0, 0))
	defender.gold += 5000
	ruin._finish_recapture(defender, null)
	await _frames(3)
	_check(ruin.has_tower(), "red brings its core tower back")
	_check(not core.targetable, "a core tower its own team recaptured guards the core again")
	_check(core.prerequisite.has(ruin.tower), "the new tower took the old one's place")
