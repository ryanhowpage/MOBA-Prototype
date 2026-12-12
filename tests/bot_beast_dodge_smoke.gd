extends "res://tests/team_systems_smoke.gd"

const STEP := 1.0 / 60.0

func _run() -> void:
	await _start_match()
	var ts: TeamSystems = Game.team_systems
	ts.drone_packs_spawned = 2
	Game.match_time = 1080
	ts._tick_relay_gate()
	var beast: RelayBeast = ts.beast
	var me: Champion = Game.player
	_teleport(me, beast.home + Vector3(0, 0, 3))
	beast.take_damage(1.0, me)
	var bot := BotAI.new()
	bot.champ = me
	add_child(bot)
	bot._set_temperament(42)
	bot.set_physics_process(false)
	for kind in ["gust", "dive", "slam", "outside"]:
		var center := beast.home
		_teleport(me, center + Vector3(0, 0, -3 if kind == "outside" else 3))
		if kind == "slam":
			beast._start_slam(me.global_position + Vector3(1.5, 0, 0))
		elif kind == "dive":
			beast._start_dive()
			beast._think(beast._move_left + STEP)
		else:
			beast._start_gust(center + Vector3.BACK)
		Game.vision.rebuild()
		var hp_before := me.hp
		var start := me.global_position
		var moved := false
		_check(not bot._dodge_beast(), "%s waits through reaction delay" % kind)
		for tick in range(180):
			if tick % 12 == 0:
				if kind == "outside":
					bot._avoiding_beast = true
				moved = bot._dodge_beast() or moved
			if me.move_target != null:
				me._move_toward(me.move_target, STEP)
			beast._think(STEP)
			if beast.telegraph().is_empty():
				break
		_check(me.hp == hp_before, "%s avoids impact damage" % kind)
		if kind == "outside":
			_check(not moved and me.global_position == start, "outside the cone stays put")
		else:
			_check(moved and Game.flat_dist(me.global_position, start) > 0.1, "%s orders an escape" % kind)
			if kind == "gust":
				_check(not beast.in_gust(me), "bot clears gust cone")
		beast.global_position = center
	# Rooted inside a slam ring: it can't walk out, so it keeps its target.
	_teleport(me, beast.home + Vector3(0, 0, 3))
	beast._start_slam(me.global_position)
	Game.vision.rebuild()
	beast._think(bot._beast_reaction + STEP)
	me.apply_root(2.0)
	_check(not bot._dodge_beast() and not bot._avoiding_beast, "rooted in the slam ring it doesn't order an escape")
	bot.queue_free()
