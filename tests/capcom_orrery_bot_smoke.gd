extends Node3D

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func voyager(id: String, team: int, x: float) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	c.position.x = x
	return c


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var cap := voyager("capcom", Game.TEAM_BLUE, 0)
	var ally := voyager("kite", Game.TEAM_BLUE, 2)
	var foe := voyager("glass", Game.TEAM_RED, 5)
	var bot := BotAI.new()
	bot.champ = cap
	add_child(bot)
	bot.enemy = foe
	check(bot._crate_spot(cap.abilities.Q) == null, "hold the heal when the whole team is healthy")
	ally.hp = ally.max_hp * 0.7
	check(bot._crate_spot(cap.abilities.Q) == ally.global_position, "place the heal on the wounded ally")
	var crate := Pickup.new()
	crate.team = cap.team
	crate.kind = "crate_heal"
	add_child(crate)
	crate.position.x = 5
	cap.hp = cap.max_hp * 0.7
	foe.position.x = 40
	ally.apply_root(2.0)
	check(bot._try_grab_crate(0.7) and cap.move_target == crate.global_position, "collect when a closer injured ally is rooted outside pickup range")
	cap.global_position = crate.global_position
	crate._tick()
	check(crate.is_queued_for_deletion(), "the bot can actually collect that crate")

	cap.ranks.E = 1
	cap.ranks.Q = 1
	foe.position = cap.position + Vector3.RIGHT
	check(bot._try_support() and cap.supply_beacon.target == ally and cap.cooldowns.Q > 0, "tag a nearby carry and follow with Drop Crate")

	ally.position.x = 40
	cap.cooldowns.E = 0
	check(not bot._try_homing_beacon(), "hold the beacon when alone and unfocused")
	foe.attack_target = cap
	check(bot._try_homing_beacon() and cap.supply_beacon.target == cap, "self-tag when focused without an ally in range")

	var orr := voyager("orrery", Game.TEAM_BLUE, -40)
	var orbit_bot := BotAI.new()
	orbit_bot.champ = orr
	add_child(orbit_bot)
	for key in orr.ability_order:
		orr.ranks[key] = 1
	orr.cooldowns.Q = 90
	foe.position.x = ally.position.x + 1
	check(not orbit_bot._try_support(), "hold Grand Orrery while no teammate is fighting")
	ally.attack_target = foe
	check(orbit_bot._try_support() and orr.cooldowns.R > 0, "grant planets to an ally trading in another lane")
	check(orbit_bot._try_support() and orr.cooldowns.W > 0, "fire Align from a distant carrier without a local target")
	get_tree().quit(1 if failures else 0)
