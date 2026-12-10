extends Node3D

var failures := 0


func check(ok: bool, description: String) -> void:
	print(("PASS " if ok else "FAIL ") + description)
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
	var c := voyager("redshift", Game.TEAM_BLUE, 0)
	var foe := voyager("kite", Game.TEAM_RED, 4)
	var other := voyager("glass", Game.TEAM_RED, 5)
	var bot := BotAI.new()
	bot.champ = c
	add_child(bot)
	bot.enemy = foe
	c.ranks.Q = 1
	c.ranks.E = 1
	c.cooldowns.R = 99
	check(bot._try_abilities(1) and c.dashing, "Slip starts a trade")
	c._tick_dash(1)
	foe.position = c.position + Vector3.RIGHT
	other.position = c.position + Vector3.RIGHT * 2
	foe.hp = 1
	check(not bot._try_trade_recall(), "Redshift stays to finish a low target")
	foe.hp = foe.max_hp
	check(bot._try_trade_recall() and c.position.is_equal_approx(Vector3.ZERO), "Redshift Recalls to its safer image against two Voyagers")
	c.cooldowns.Q = 0
	c.cooldowns.E = 99
	foe.position = Vector3.RIGHT * 4
	var tower := Tower.new()
	tower.team = Game.TEAM_RED
	add_child(tower)
	tower.position = foe.position
	foe.max_hp = 10000
	foe.hp = foe.max_hp * 0.2
	check(not bot._try_abilities(1) and not c.dashing, "a 20% target under a tower must be finishable before Slip")
	foe.hp = 1
	check(not bot._try_abilities(0.39) and not c.dashing, "even a finishable tower target needs enough health to dive")
	check(bot._try_abilities(0.4) and c.dashing, "a healthy Redshift can Slip for a finishable tower kill")
	foe.hp = foe.max_hp
	c._tick_dash(1)
	c.position = Vector3.ZERO
	c.cooldowns.Q = 0
	foe.hp = foe.max_hp * 0.2
	tower.free()
	check(not bot._try_abilities(0.49) and not c.dashing, "Redshift holds Slip when hurt")
	bot.note = "hold"
	c.cooldowns.Q = 5
	c.take_damage(c.max_hp * 0.31, foe, Unit.DMG_TRUE)
	check(bot._poke_source == foe and bot._poke_until > Game.match_time, "ranged lane damage starts a two-second backoff")
	bot._think_lane(c.hp / c.max_hp)
	check(bot.note == "poke_step_out" and c.move_target.x < 0, "Redshift walks outside the attacker's reach")
	get_tree().quit(1 if failures else 0)
