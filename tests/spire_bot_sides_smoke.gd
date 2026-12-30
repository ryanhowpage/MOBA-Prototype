extends Node
## Compare the same Voyager and slot under the Switchback's half turn.

const MainScene = preload("res://core/main.gd")
var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		failures += 1


func _match(size: int) -> void:
	Game.picked_champion = load("res://data/glass.tres")
	Game.picked_team_size = size
	Game.picked_map = MatchSetup.MAP_SPIRE if size == 1 else ""
	Game.picked_spire_lineup = [[Game.picked_champion], [Game.picked_champion]] if size == 1 else []
	get_tree().change_scene_to_file("res://main.tscn")
	for frame in 6:
		await get_tree().process_frame
	Game.world.process_mode = Node.PROCESS_MODE_DISABLED
	for u in Game.units.duplicate():
		if u is Minion:
			u.free()


func _bot(team: int, lane: Lane) -> BotAI:
	var bot := BotAI.new()
	bot.champ = Game.units.filter(func(u): return u is Champion and u.team == team)[0]
	bot.lane = lane
	Game.world.add_child(bot)
	bot.champ.global_position = lane.team_point(team, lane.length() * 0.35)
	return bot


func _wave(bot: BotAI, fraction: float) -> Minion:
	var m := Minion.new()
	m.configure("melee", bot.champ.team)
	Game.world.add_child(m)
	m.set_lane(bot.lane)
	m.global_position = bot.lane.team_point(m.team, bot.lane.length() * fraction)
	return m


func _beacon_order(bot: BotAI) -> Vector3:
	var c: Champion = bot.champ
	var beacon := Game.reactor()
	beacon._move_to(c.team)
	beacon.state = "ready"
	var plan := BotTeamPlan.for_team(c.team)
	plan._next_update = INF
	plan.objective = "reactor"
	plan.squad = [c]
	plan.pos = beacon.global_position
	c.stop()
	c.global_position = plan.pos.move_toward(Vector3.ZERO, 8.0)
	if not bot._try_objective(1.0) or c.move_target == null:
		return Vector3.INF
	return c.move_target


func _turned(a: Vector3, b: Vector3, label: String) -> void:
	_check(Vector3(-a.x, a.y, -a.z).distance_to(b) <= 0.05, "%s: %s / %s" % [label, a, b])


func _run() -> void:
	reparent(get_tree().root)
	await _match(1)
	var blue := _bot(Game.TEAM_BLUE, Game.lanes[0])
	var red := _bot(Game.TEAM_RED, Game.lanes[0])
	for slot in 3:
		blue.hold_z = MainScene.BOT_HOLD_Z[slot]
		red.hold_z = blue.hold_z
		_turned(blue._hold_position(), red._hold_position(), "slot %d no wave" % slot)
		_turned(blue._tower_hold(), red._tower_hold(), "slot %d tower" % slot)
		for fraction in [0.35, 0.5, 0.65]:
			var a := _wave(blue, fraction)
			var b := _wave(red, fraction)
			_turned(blue._hold_position(), red._hold_position(), "slot %d wave %.2f" % [slot, fraction])
			a.free()
			b.free()
		_turned(_beacon_order(blue), _beacon_order(red), "slot %d Beacon" % slot)
	await _match(5)
	var mid: Lane = Game.lanes[1]
	red = _bot(Game.TEAM_RED, mid)
	red.hold_z = MainScene.BOT_HOLD_Z[2]
	var p := mid.team_point(Game.TEAM_RED, red._own_front_tower_progress(mid) - 2.0)
	var expected := Game.clamp_to_map(p + mid.normal_at(mid.progress(p)) * red.hold_z)
	_check(red._tower_hold().distance_to(expected) <= 0.05, "Relay Prime keeps its lane offset")
	print("Spire bot sides: %d failure(s)" % failures)
	get_tree().quit(1 if failures else 0)
