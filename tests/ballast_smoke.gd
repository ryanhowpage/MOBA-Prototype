extends KitSmokeBase
## Ballast: his crates (Heave, Dead Weight, Jettison), every talent on them,
## what stops him, what clients are sent and what his bot does. Run from the
## project folder:
##   godot --headless --path . res://tests/ballast_smoke.tscn


func _ready() -> void:
	stage("ballast")
	check(c.kit is BallastKit, "his kit file is found")
	texts()
	test_heave()
	test_obstacle()
	test_haul()
	test_limit()
	test_dead_weight()
	test_pick_up()
	test_jettison()
	test_stopped()
	test_talents()
	test_bond()
	test_online()
	test_bot()
	done("Ballast")


func crates() -> Array:
	return c.kit.crates()


func test_heave() -> void:
	fresh(Vector3(5, 0, 0))
	check(c.cast("Q", Vector3(5, 0, 0)), "Heave throws")
	run(0.2)
	check(lost(foe) == 0.0 and crates().size() == 1 and crates()[0].flying(), "the crate is in the air first")
	run(0.2)
	check(near(lost(foe), 105.0), "it lands for 75 + 30%% NRG (%.1f)" % lost(foe))
	check(foe.slow_time > 1.7 and near(foe.slow_pct, 0.45, 0.01), "and slows by 45%% for 2 s (%.2f)" % foe.slow_time)
	check(c.global_position.is_zero_approx() and not c.dashing, "he stays where he is")
	run(1.0)
	check(near(lost(foe), 105.0), "it hits once")
	c.armor += 100.0
	c.energy_resist += 50.0
	var bonus := AbilityRunner.scaled_damage(c, c.abilities.Q)
	check(bonus > 105.0, "bonus resists make it hit harder (%.1f)" % bonus)
	fresh(Vector3(9, 0, 0))
	c.cast("Q", Vector3(9, 0, 0))
	run(0.5)
	check(near(crates()[0].global_position.x, 6.0, 0.05) and lost(foe) == 0.0, "it reaches 6 m")
	run(7.5)
	check(crates().size() == 1, "it stands for 8 s")
	run(0.6)
	check(crates().is_empty(), "then it is gone")


func test_obstacle() -> void:
	fresh(Vector3(8, 0, 0.1))
	c.cast("Q", Vector3(4, 0, 0))
	run(0.5)
	check(not Game.spot_clear(Vector3(4, 0, 0), 0.3), "a standing crate blocks walking")
	foe.order_move(Vector3(0.5, 0, 0.1))
	var closest := 99.0
	for i in 240:
		run(STEP)
		closest = minf(closest, Game.flat_dist(foe.global_position, Vector3(4, 0, 0)))
	check(closest > 0.5 + 0.55 - 0.1 and foe.global_position.x < 2.5, "an enemy walks around it (closest %.2f, at %.1f)" % [closest, foe.global_position.x])
	run(6.0)
	check(Game.spot_clear(Vector3(4, 0, 0), 0.3), "the way is free when it is gone")
	fresh(Vector3(4, 0, 0))
	c.cast("Q", Vector3(4, 0, 0))
	run(0.5)
	check(Game.flat_dist(foe.global_position, Vector3(4, 0, 0)) >= 0.55 + foe.radius - 0.05, "whoever it lands on ends up beside it")
	fresh()
	c.cast("E", Vector3.ZERO)
	run(0.1)
	check(Game.spot_clear(Vector3.ZERO, 0.3), "Dead Weight's crate blocks nobody")


func test_haul() -> void:
	fresh()
	c.cast("Q", Vector3(6, 0, 0))
	run(0.6)
	check(c.can_cast("Q") and c.cast("Q", Vector3.ZERO) and c.dashing, "a second press hauls him over")
	run(0.6)
	check(near(c.global_position.x, 6.0 - 0.55 - c.radius, 0.15), "he ends up beside the crate (%.2f)" % c.global_position.x)
	check(not c.can_cast("Q"), "once")
	fresh()
	c.cast("Q", Vector3(6, 0, 0))
	run(0.1)
	check(c.cast("Q", Vector3.ZERO) and not c.dashing, "pressed early, he waits for it to land")
	run(0.8)
	check(c.global_position.x > 4.0, "and goes then (%.2f)" % c.global_position.x)
	fresh()
	c.cast("Q", Vector3(6, 0, 0))
	run(3.1)
	check(not c.can_cast("Q"), "after 3 s it is too late")
	fresh()
	c.cast("Q", Vector3(6, 0, 0))
	run(0.6)
	c.apply_root(1.0)
	c.cast("Q", Vector3.ZERO)
	run(0.3)
	check(c.global_position.x < 0.1, "a root holds him")


func test_limit() -> void:
	fresh()
	for i in 4:
		c.cooldowns.Q = 0.0
		c.kit.close_recast("Q")
		c.cast("Q", Vector3(3, 0, -4 + 2 * i))
		run(0.6)
	check(crates().size() == 3 and near(crates()[0].global_position.z, crates()[1].global_position.z - 1.7, 0.6), "a fourth crate takes the place of the oldest")
	c.cast("E", Vector3.ZERO)
	check(crates().size() == 3, "Dead Weight's crate counts too")


func test_dead_weight() -> void:
	fresh(Vector3(2, 0, 0))
	var pace: float = c.current_move_speed()
	c.cast("E", Vector3.ZERO)
	check(near(c.current_move_speed() / pace, 1.2, 0.01), "he moves 20%% faster (%.2f)" % (c.current_move_speed() / pace))
	run(0.95)
	check(near(lost(foe), 63.0, 1.0), "40 + 23%% NRG a second (%.1f)" % lost(foe))
	check(foe.slow_time > 0.0 and near(foe.slow_pct, 0.35, 0.01), "with a slow of 35%")
	run(2.1)
	check(c.haste_time < 0.05, "the speed lasts 3 s")
	run(1.0)
	check(foe.slow_time <= 0.0, "the slow is over after 3 s")
	run(4.2)
	check(near(lost(foe), 504.0, 3.0) and crates().is_empty(), "it lasts 8 s (%.1f)" % lost(foe))


func test_pick_up() -> void:
	fresh()
	c.cast("E", Vector3.ZERO)
	run(0.5)
	check(crates().size() == 1, "standing on it doesn't pick it up")
	var cd: float = c.cooldowns.E
	c.global_position = Vector3(3, 0, 0)
	run(STEP)
	c.global_position = Vector3(0.5, 0, 0)
	run(STEP)
	check(crates().is_empty() and near(cd - c.cooldowns.E, 13.0 * 0.3, 0.1), "walking back over it gives 30%% of the cooldown back (%.2f)" % (cd - c.cooldowns.E))
	fresh()
	c.cast("Q", Vector3(3, 0, 0))
	run(0.5)
	c.global_position = Vector3(2.4, 0, 0)
	run(0.1)
	check(crates().size() == 1, "a thrown crate stays")


func test_jettison() -> void:
	fresh(Vector3(4, 0, 0), FAR, Vector3(4, 0, 5))
	c.cast("Q", Vector3(5, 0, 0))
	run(0.5)
	foe.hp = foe.max_hp
	check(c.cast("R", Vector3.ZERO), "Jettison lights the crates")
	run(0.5)
	check(lost(foe) == 0.0, "they blink for 0.6 s")
	run(0.15)
	check(near(lost(foe), 190.0), "then burst for 150 + 40%% NRG (%.1f)" % lost(foe))
	check(foe.is_stunned() and foe.airborne_until > Game.match_time + 0.6 and near(foe.slow_pct, 0.6, 0.01), "knocked up and slowed by 60%")
	check(lost(foe2) == 0.0 and crates().is_empty(), "nobody else is hit and the crate is gone")
	fresh(Vector3(2, 0, 0))
	c.cast("Q", Vector3(3, 0, 0))
	run(0.5)
	c.cast("E", Vector3.ZERO)
	c.cast("R", Vector3.ZERO)
	foe.hp = foe.max_hp
	var weight_ticks := 0.0
	run(0.55)
	weight_ticks = lost(foe)
	run(0.1)
	check(near(lost(foe) - weight_ticks, 190.0 * 1.3, 1.0), "a second crate adds 30%% (%.1f)" % (lost(foe) - weight_ticks))
	fresh(Vector3(2, 0, 0))
	c.cast("R", Vector3.ZERO)
	check(crates().size() == 1, "with none out, one is set down at his feet")
	run(0.65)
	check(near(lost(foe), 190.0), "and bursts (%.1f)" % lost(foe))
	fresh(Vector3(6, 0, 0))
	c.cast("Q", Vector3(6, 0, 0))
	run(0.05)
	c.cast("R", Vector3.ZERO)
	check(crates().size() == 1, "a crate in the air counts")
	run(1.1)
	check(near(lost(foe), 295.0, 1.0), "it lands, then bursts (%.1f)" % lost(foe))


func test_stopped() -> void:
	fresh(Vector3(5, 0, 0))
	c.cast("Q", Vector3(5, 0, 0))
	run(0.1)
	c.apply_stun(1.0)
	run(0.4)
	check(near(lost(foe), 105.0) and crates().size() == 1, "a stun doesn't stop a thrown crate")
	fresh(Vector3(5, 0, 0))
	c.cast("Q", Vector3(5, 0, 0))
	run(0.1)
	c.cast("Q", Vector3.ZERO)
	c.apply_stun(1.0)
	run(0.6)
	check(c.global_position.x < 0.1 and not c.dashing, "but he can't haul himself over while stunned")
	fresh(Vector3(2, 0, 0))
	c.cast("E", Vector3.ZERO)
	run(0.3)
	c.cast("R", Vector3.ZERO)
	c.die(foe)
	var before := lost(foe)
	run(0.7)
	check(lost(foe) > before + 150.0, "crates already lit still burst when he falls (%.1f)" % (lost(foe) - before))
	fresh(Vector3(5, 0, 0))
	c.cast("Q", Vector3(5, 0, 0))
	run(0.05)
	c.cast("Q", Vector3.ZERO)
	c.die(foe)
	run(1.0)
	check(not c.dashing, "a fallen Ballast goes nowhere")


func test_talents() -> void:
	talent(10, 0)
	fresh(Vector3(5, 0, 0))
	c.cast("Q", Vector3(5, 0, 0))
	run(0.4)
	check(foe.is_stunned() and foe.stun_time <= 0.6, "Heavy Landing stuns for 0.6 s")
	talent(10, 1)
	fresh()
	c.cast("Q", Vector3(20, 0, 0))
	check(near(crates()[0].global_position.x, 8.0, 0.05) and near(c.cooldowns.Q, 11.0, 0.1), "Big Heave: 8 m and 11 s")
	talent(20, 0)
	fresh(Vector3(3.6, 0, 0))
	c.cast("E", Vector3.ZERO)
	run(0.1)
	check(lost(foe) > 0.0 and near(foe.slow_pct, 0.5, 0.01), "Undertow: 0.8 m wider, 15% slower")
	talent(20, 1)
	fresh(Vector3(2, 0, 0))
	c.cast("E", Vector3.ZERO)
	run(0.95)
	check(near(lost(foe), 80.0, 1.0), "Crushing Weight: 17 more a second (%.1f)" % lost(foe))
	foe.hp = 1000.0
	foe.heal(100.0, foe)
	check(near(foe.hp, 1060.0, 1.0), "and healing cut by 40%% (%.1f)" % (foe.hp - 1000.0))
	talent(25, 0)
	fresh()
	var pace: float = c.current_move_speed()
	c.cast("Q", Vector3(3, 0, 3))
	run(0.5)
	c.cooldowns.Q = 0.0
	c.kit.close_recast("Q")
	c.cast("Q", Vector3(3, 0, -3))
	run(0.5)
	c.cast("R", Vector3.ZERO)
	run(0.65)
	check(near(c.current_move_speed() / pace, 1.3, 0.01), "Full Throttle: two crates give 30%% (%.2f)" % (c.current_move_speed() / pace))
	talent(25, 1)
	check(c.abilities.Q.num("crates") == 5.0 and near(c.abilities.R.cooldown, 65.0, 0.1), "Express Freight: 5 crates, 25 s less")
	talent(0, 0)


func test_bond() -> void:
	fresh(Vector3(4, 0, 0))
	check(c.abilities.Q.display_name == "Heave" and c.abilities.Q.speed > 0.0, "Hook and Haul still finds Heave")


func test_online() -> void:
	fresh(Vector3(8, 0, 0))
	c.cast("Q", Vector3(4, 0, 0))
	run(0.1)
	var seen := mirrored(Game.TEAM_RED)
	check(seen.size() == 1 and seen[0] is BallastKit.Crate and seen[0].flying() and seen[0].walk_circles().is_empty(), "a client sees the crate fly")
	check(seen[0].info.has("x"), "from where he threw it")
	run(0.5)
	seen = mirrored(Game.TEAM_RED)
	check(not seen[0].flying() and seen[0].walk_circles().size() == 1, "and then stand in the way")
	check(not crates()[0].info.has("x"), "the throw is forgotten once it is down")
	c.cast("R", Vector3.ZERO)
	run(0.1)
	seen = mirrored(Game.TEAM_RED)
	check(int(seen[0].info.s) == BallastKit.Crate.LIT and near(seen[0].info.b, 2.4, 0.01), "and blink, with how far it bursts")
	run(0.7)
	check(mirrored(Game.TEAM_RED).is_empty(), "and go")
	unmirror()


func test_bot() -> void:
	var ai := bot_for(c, foe)
	fresh(Vector3(5, 0, 0))
	check(c.kit.bot(ai, 1.0) and crates().size() == 1, "the bot throws at an enemy in reach")
	run(0.5)
	check(c.kit._bot_haul(ai, 0.3) == false, "it stays away when hurt")
	fresh(Vector3(2, 0, 0))
	check(c.kit._bot_set_down(ai) and crates()[0].kind == "weight", "it sets a crate down in a melee")
	fresh(Vector3(2, 0, 0), FAR, Vector3(-2, 0, 0))
	check(c.kit._bot_jettison(ai), "it bursts them with two enemies close")
	fresh(Vector3(2, 0, 0))
	check(not c.kit._bot_jettison(ai), "not for one healthy enemy")
	foe.hp = foe.max_hp * 0.3
	check(c.kit._bot_jettison(ai), "but for one below 40%")
	fresh()
	c.cast("E", Vector3.ZERO)
	c.global_position = Vector3(2, 0, 0)
	run(0.1)
	check(c.kit._bot_pick_up(ai, 1.0) and c.move_target != null, "it walks back over a crate when nobody is near")
	fresh(Vector3(2, 0, 0))
	c.hp = c.max_hp * 0.2
	check(c.kit.bot_urgent(ai), "chased and hurt, it leaves a crate behind")
	ai.free()
