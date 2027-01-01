extends "res://tests/kit_check_base.gd"
## Comet: Tail Spin flings enemies the way he flies, also in the middle of Long
## Burn. Run from the project folder:
##   godot --headless --path . res://tests/comet_smoke.tscn


func _ready() -> void:
	start("comet")
	talent()
	test_half_circle()
	test_fling()
	test_long_burn()
	test_interrupted()
	test_bot()
	test_client()
	finish("comet_smoke")


## Flies along `way` for `seconds`, `n` steps a second.
func fly(way: Vector3, seconds: float) -> void:
	c.move_target = c.global_position + way * 60.0
	run(seconds)


func beside(u: Champion, off: Vector3) -> void:
	u.global_position = c.global_position + off
	u._last_pos = u.global_position


func test_half_circle() -> void:
	ranks(1)
	fresh(Vector3(2.5, 0, 0), Vector3(-2.5, 0, 0))
	c.cast("E", Vector3(5, 0, 0))
	tick()
	check(near(foe.max_hp - foe.hp, 50.0 + 0.3 * c.ability_power, 0.6), "Tail Spin hurts who is on the side he aims at (%.1f)" % (foe.max_hp - foe.hp))
	check(foe2.hp == foe2.max_hp, "and nobody behind him")
	fresh(Vector3(4.3, 0, 0))
	c.cast("E", Vector3(5, 0, 0))
	run(0.1)
	check(foe.hp == foe.max_hp, "it reaches 3 m")
	talent(20, 0)
	fresh(Vector3(4.2, 0, 0))
	c.cast("E", Vector3(5, 0, 0))
	run(0.1)
	check(foe.hp < foe.max_hp, "Wide Tail: 3.8 m")
	talent()


func test_fling() -> void:
	fresh(Vector3(0, 0, 2))
	tick()
	c.cast("E", Vector3(0, 0, 5))
	run(0.5)
	check(near(foe.global_position.z, 3.5, 0.1), "standing still he flings them 1.5 m the way he aims (%.2f)" % foe.global_position.z)
	fresh()
	fly(Vector3.RIGHT, 1.6)
	var half: float = c.kit.built
	beside(foe, Vector3(0, 0, 2))
	var from := foe.global_position
	c.cast("E", foe.global_position)
	run(0.6)
	var flung := foe.global_position - from
	check(half > 0.4 and half < 0.65 and near(flung.x, 1.5 + 2.5 * half, 0.2) and absf(flung.z) < 0.1, "on the move, the way he flies: %.2f m with %.0f%% of Coma" % [flung.x, half * 100.0])
	fresh()
	fly(Vector3.RIGHT, 3.3)
	check(c.coma_frost > 0.0 and c.kit.built == 1.0, "Coma is ready")
	beside(foe, Vector3(0, 0, 2))
	from = foe.global_position
	c.cast("E", foe.global_position)
	run(0.7)
	check(near(foe.global_position.x - from.x, 4.0, 0.15) and foe.slow_time > 0.0, "4 m at full Coma, which it spends on a slow")
	talent(20, 1)
	fresh()
	fly(Vector3.RIGHT, 3.3)
	beside(foe, Vector3(0, 0, 2))
	from = foe.global_position
	c.cast("E", foe.global_position)
	run(0.8)
	check(near(foe.global_position.x - from.x, 5.5, 0.15), "Snowball: 5.5 m (%.2f)" % (foe.global_position.x - from.x))
	talent()


func test_long_burn() -> void:
	fresh(Vector3(6, 0, 2.2))
	c.cast("R", Vector3(20, 0, 0))
	check(not c.can_cast("Q") and not c.can_cast("W") and c.can_cast("E"), "only Tail Spin works in the middle of Long Burn")
	while c.global_position.x < 5.0:
		tick()
	var from := foe.global_position
	check(c.cast("E", foe.global_position) and c.dashing, "it doesn't end the flight")
	run(0.5)
	check(near(foe.global_position.x - from.x, 4.0, 0.2), "it flings them 4 m along with him (%.2f)" % (foe.global_position.x - from.x))
	run(1.0)
	check(near(c.global_position.x, 20.0, 0.6) and not c.kit.burning(), "Long Burn goes on to its end")
	fresh(Vector3(10, 0, 0))
	c.cast("R", Vector3(20, 0, 0))
	run(0.7)
	check(foe.is_stunned() and not c.dashing, "and still stops at the first Voyager")


func test_interrupted() -> void:
	fresh(Vector3(2, 0, 0))
	c.cast("E", foe.global_position)
	c.die(foe)
	run(0.2)
	check(foe.hp == foe.max_hp, "no swing from a dead Comet")
	fresh(Vector3(2, 0, 0))
	c.apply_stun(1.0)
	check(not c.cast("E", foe.global_position), "nor from a stunned one")
	fresh(Vector3(4, 0, 2))
	c.cast("R", Vector3(20, 0, 0))
	run(0.1)
	c.die(foe)
	run(0.1)
	put(c, Vector3.ZERO)
	check(not c.kit.burning(), "death ends Long Burn")


func test_bot() -> void:
	var ai := bot_for(foe)
	fresh(Vector3(2, 0, 0), -FAR, Vector3(4, 0, 0))
	tick()
	check(c.kit.bot(ai, 1.0) and c.cooldowns.E > 0.0, "the bot flings an enemy to its ally")
	fresh(Vector3(2, 0, 0), -FAR, Vector3(-4, 0, 0))
	tick()
	check(not c.kit.bot(ai, 1.0), "not away from a healthy one")
	ally.hp = 500.0
	check(c.kit.bot(ai, 1.0), "but away from a hurt one")
	fresh(Vector3(2, 0, 0), -FAR, Vector3(4, 0, 0))
	fly(Vector3.LEFT, 0.3)
	beside(foe, Vector3(2, 0, 0))
	beside(ally, Vector3(5, 0, 0))
	check(not c.kit.bot(ai, 1.0), "nor while flying the other way")
	fresh(Vector3(3, 0, 2))
	c.cast("R", Vector3(20, 0, 0))
	run(0.1)
	check(c.kit.bot_urgent(ai) and c.dashing, "in Long Burn it takes along who it passes")
	ai.free()


func test_client() -> void:
	fresh(Vector3(2, 0, 0))
	var copy := voyager("comet", Game.TEAM_BLUE, Vector3.ZERO)
	copy.puppet = true
	copy.level = 25
	for k in copy.ability_order:
		copy.ranks[k] = 1
		copy._refresh_ability(k)
	copy.dashing = true
	c.cast("R", Vector3(20, 0, 0))
	copy.kit.apply_private(bytes_to_var(var_to_bytes(c.kit.private_state())))
	check(copy.can_cast("E") and not copy.can_cast("Q"), "his own client lets him swing during Long Burn")
	c.dashing = false
	copy.kit.apply_private(c.kit.private_state())
	check(not copy.can_cast("E"), "but not during another dash")
	copy.free()
	var text := AbilityText.effect(c.data.abilities[2], 1)
	check(text.contains("[50] / 80 / 110 / 140 (+30% NRG)") and not text.contains("{"), text)
