extends KitCase
## Vesper: lying down with Hair Trigger, the attacks that go on through, every
## way of getting up, the talents, what a client is told and what the bot does.
##   godot --headless --path . res://tests/vesper_smoke.tscn


func _init() -> void:
	id = "vesper"


## Everything reset, and back on her feet.
func fresh(a := FAR, f := -FAR, f2 := -FAR * 1.5) -> void:
	super(a, f, f2)
	c.kit.state = VesperKit.STANDING
	c.kit._told_to_move = false
	c.kit._lines.clear()


func lie() -> void:
	c.cast("E", Vector3.ZERO)
	run(0.45)


func tests() -> void:
	test_lying()
	test_pierce()
	test_getting_up()
	test_controlled()
	test_talents()
	test_online()
	test_bot()


func test_lying() -> void:
	var a: AbilityData = c.abilities.E
	check(c.kit is VesperKit and a.is_kit() and near(a.at_rank(4).attack_speed_pct, 0.3, 0.001) and near(a.at_rank(4).cooldown, 13.0), "15 to 30% attack speed, 13 s at rank 4")
	check(not "{" in AbilityText.effect(a, 1), "the tooltip has its numbers")
	fresh()
	var rate := c.current_attack_speed()
	var sight := c.effective_sight()
	foe.global_position = Vector3(c.attack_range + c.radius + foe.radius + 1.5, 0, 0)
	check(not c.in_attack_range(foe), "an enemy 1.5 m past her reach is safe while she stands")
	c.cast("E", Vector3.ZERO)
	run(0.2)
	c.order_attack(foe)
	check(c.kit.state == VesperKit.GOING_DOWN and c.is_rooted() and not c.in_attack_range(foe), "she takes 0.4 s to lie down")
	run(0.25)
	check(c.kit.state == VesperKit.PRONE and near(c.current_attack_speed(), rate * 1.15, 0.01) and near(c.effective_sight(), sight + 3.0, 0.01), "then she shoots 15% faster and sees 3 m farther")
	run(1.5)
	check(foe.hp < foe.max_hp and near(c.global_position.x, 0.0, 0.01), "and hits that enemy without taking a step")


func test_pierce() -> void:
	fresh(FAR, Vector3(4, 0, 0), Vector3(7, 0, 0))
	strike(c, foe)
	run(0.5)
	check(foe2.hp == foe2.max_hp, "standing, an attack stops at its target")
	fresh(FAR, Vector3(4, 0, 0), Vector3(7, 0, 0))
	lie()
	strike(c, foe)
	run(0.5)
	check(foe.hp < foe.max_hp and near(foe2.max_hp - foe2.hp, foe.max_hp - foe.hp, 2.0), "lying, it hits the one behind for as much (%.0f and %.0f)" % [foe.max_hp - foe.hp, foe2.max_hp - foe2.hp])
	check("through" in moments, "and the line shows")
	fresh(FAR, Vector3(7, 0, 0), Vector3(4, 0, 0))
	lie()
	strike(c, foe)
	run(0.5)
	check(foe2.hp < foe2.max_hp, "one standing in front is hit too")
	fresh(FAR, Vector3(4, 0, 0), Vector3(7, 0, 2.5))
	lie()
	strike(c, foe)
	run(0.5)
	check(foe2.hp == foe2.max_hp, "one beside the line isn't")
	fresh(FAR, Vector3(4, 0, 0), Vector3(11, 0, 0))
	lie()
	strike(c, foe)
	run(0.5)
	check(foe2.hp == foe2.max_hp, "nor one past her reach")


func test_getting_up() -> void:
	fresh()
	lie()
	check(c.cast("E", Vector3.ZERO) and c.kit.state == VesperKit.GETTING_UP, "a second press gets her up")
	run(0.2)
	check(c.is_rooted(), "which takes 0.4 s")
	run(0.25)
	check(c.kit.state == VesperKit.STANDING and not c.is_rooted() and c.cooldowns.E > 10.0, "and then she can walk")
	fresh()
	lie()
	c.order_move(Vector3(5, 0, 0))
	run(1.0)
	check(c.kit.state == VesperKit.STANDING and c.global_position.x > 0.5, "a move order gets her up and she walks there")
	fresh(FAR, Vector3(4, 0, 0))
	lie()
	c.order_attack_move(Vector3(5, 0, 0))
	run(0.3)
	check(c.kit.state == VesperKit.PRONE, "an attack move with someone in reach doesn't")
	fresh()
	lie()
	run(4.8)
	check(c.kit.state == VesperKit.PRONE, "she can lie there for 5 s")
	run(0.7)
	check(c.kit.state == VesperKit.STANDING, "and no longer")


func test_controlled() -> void:
	for how in ["stun", "knock"]:
		fresh()
		lie()
		if how == "stun":
			c.apply_stun(0.3)
		else:
			c.knock_to(Vector3(2, 0, 0), 10.0)
		check(c.kit.state == VesperKit.GETTING_UP, "a %s ends it" % how)
		run(0.6)
		check(c.kit.state == VesperKit.STANDING, "and she is on her feet after")
	fresh()
	lie()
	c.apply_root(0.3)
	check(c.kit.state == VesperKit.PRONE, "a root doesn't")
	c.die(foe)
	check(c.kit.state == VesperKit.STANDING, "her death ends it")
	fresh()
	check(not c.is_rooted(), "and she comes back standing")


func test_talents() -> void:
	talent(20, 0)
	fresh()
	var rate := c.current_attack_speed()
	lie()
	check(near(c.current_attack_speed(), rate * 1.35, 0.01), "Overvolt: 20% more attack speed")
	run(5.7)
	check(c.kit.state == VesperKit.PRONE, "and 6 s of it")
	talent(20, 1)
	fresh()
	lie()
	c.apply_stun(3.0)
	c.apply_slow(0.5, 5.0)
	c.apply_silence(5.0)
	run(0.45)
	check(not c.is_stunned() and c.slow_time <= 0.0 and c.silence_time <= 0.0, "Emergency Vent: getting up clears stuns, slows and silences")
	check(c.haste_time > 1.3 and near(c.haste_move_pct, 0.4, 0.001), "and gives 40% move speed")
	talent(0, 0)


func test_online() -> void:
	fresh()
	check(c.kit.public_state(1, id_of).is_empty(), "standing, nothing is sent")
	lie()
	var row: Dictionary = c.kit.public_state(1, id_of)
	var copy := VesperKit.new()
	copy.c = c
	copy.apply_public(row, unit_of)
	check(copy.state == VesperKit.PRONE and copy.planted() and near(copy.reach_bonus(), 2.0, 0.01), "a client knows she lies there and how far she reaches")
	copy.apply_public({}, unit_of)
	check(not copy.planted(), "and that she is up again")


func test_bot() -> void:
	var ai := bot()
	fresh(FAR, Vector3(4, 0, 0))
	ai.enemy = foe
	check(not c.kit.bot_urgent(ai), "the bot stays up with an enemy 4 m away")
	fresh(FAR, Vector3(8, 0, 0))
	ai.enemy = foe
	check(c.kit.bot_urgent(ai) and c.kit.state == VesperKit.GOING_DOWN, "lies down for one at 8 m")
	run(0.45)
	c.kit.bot_urgent(ai)
	run(1.5)
	check(foe.hp < foe.max_hp, "shoots them")
	foe.global_position = Vector3(4, 0, 0)
	c.kit.bot_urgent(ai)
	check(c.kit.state == VesperKit.GETTING_UP, "and gets up when they come close")
