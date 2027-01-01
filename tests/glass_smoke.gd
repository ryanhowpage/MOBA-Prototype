extends "res://tests/kit_check_base.gd"
## Glass: Phase Knife stays in what it hits, and slipping through it pulls it
## out. Run from the project folder:
##   godot --headless --path . res://tests/glass_smoke.tscn


func _ready() -> void:
	start("glass")
	talent()
	test_stick()
	test_pull()
	test_talents()
	test_interrupted()
	test_wall()
	test_bot()
	test_client()
	finish("glass_smoke")


func throw(at: Vector3) -> void:
	c.cast("Q", at)
	run(0.4)


func test_stick() -> void:
	ranks(1)
	fresh(Vector3(4, 0, 0))
	throw(foe.global_position)
	check(near(foe.max_hp - foe.hp, 65.0 + 0.6 * c.attack_damage, 1.0), "Phase Knife deals 65 (+60%% KIN) (%.1f)" % (foe.max_hp - foe.hp))
	var k = c.kit.knife()
	check(k != null and k.host == foe, "and stays in them")
	foe.global_position = Vector3(4, 0, 3)
	tick()
	check(Game.flat_dist(k.global_position, foe.global_position) < 0.01, "moves with them")
	run(3.5)
	check(c.kit.knife() == k, "still there after 3.9 s")
	run(0.3)
	check(c.kit.knife() == null, "gone after 4 s")
	fresh(Vector3(4, 0, 0))
	throw(foe.global_position)
	c.cooldowns.Q = 0.0
	throw(foe.global_position)
	check(KitZone.active.filter(func(z) -> bool: return not z.is_queued_for_deletion()).size() == 1, "only one at a time")
	fresh(Vector3(4, 0, 0))
	throw(Vector3(0, 0, 5))
	check(c.kit.knife() == null, "a miss leaves nothing")
	fresh(Vector3(4, 0, 0))
	foe.hp = 5.0
	throw(foe.global_position)
	k = c.kit.knife()
	check(not foe.alive and k != null and near(k.global_position.x, 4.0, 0.3), "it lies where a killed enemy fell")
	fresh(Vector3(4, 0, 0))
	throw(foe.global_position)
	foe.global_position = Vector3(4, 0, 2)
	run(0.05)
	foe.die(c)
	run(0.1)
	k = c.kit.knife()
	check(k != null and near(k.global_position.z, 2.0, 0.1), "also when they fall later")


func test_pull() -> void:
	ranks(1)
	fresh(Vector3(4, 0, 0), Vector3(4, 0, 1.9))
	throw(foe.global_position)
	var hp := foe.hp
	c.cast("W", Vector3(5, 0, 0))
	check(c.cooldowns.W > 5.0, "Slipstream goes on cooldown")
	run(0.6)
	var slip: float = 40.0 + 0.3 * c.attack_damage
	var half: float = 0.5 * (65.0 + 0.6 * c.attack_damage)
	check(told == ["pull"] and c.kit.knife() == null, "slipping through it pulls it out")
	check(c.cooldowns.W == 0.0 and c.can_cast("W"), "Slipstream is ready again")
	check(near(foe2.max_hp - foe2.hp, half + 0.0, 1.0), "enemies within 1.5 m take half (%.1f, %.1f)" % [foe2.max_hp - foe2.hp, half])
	check(near(hp - foe.hp, slip + half + 0.05 * (foe.max_hp - hp + slip), 1.5), "so does who it was in, with half the missing health (%.1f)" % (hp - foe.hp))
	fresh(Vector3(4, 0, 0), Vector3(4, 0, 3.2))
	throw(foe.global_position)
	c.cast("W", Vector3(5, 0, 0))
	run(0.6)
	check(foe2.hp == foe2.max_hp, "not farther out")
	fresh(Vector3(4, 0, 0))
	throw(foe.global_position)
	c.cast("W", Vector3(-5, 0, 0))
	run(0.6)
	check(told.is_empty() and c.kit.knife() != null and c.cooldowns.W > 5.0, "slipping the other way does nothing")
	fresh(Vector3(4, 0, 0))
	throw(foe.global_position)
	c.global_position = Vector3(4, 0, 0)
	run(0.2)
	check(told.is_empty(), "nor does walking over it")


func test_talents() -> void:
	talent(10, 0)
	if c.abilities["Q"].num("back") <= 0.0:
		talent(10, 1)
	fresh(Vector3(4, 0, 0))
	throw(foe.global_position)
	var left: float = c.cooldowns.Q
	c.cast("W", Vector3(5, 0, 0))
	run(0.4)
	var plain := left - 0.4
	check(near(plain - c.cooldowns.Q, 0.5 * c.cooldown_after_haste(c.abilities["Q"]) + 3.0, 0.2) or c.cooldowns.Q == 0.0, "Phase Return: half of Phase Knife's cooldown back (%.2f of %.2f)" % [c.cooldowns.Q, plain])
	for pick in 2:
		for tier in [10, 15, 20, 25]:
			talent(tier, pick)
			if c.abilities["W"].charges > 1:
				fresh(Vector3(4, 0, 0))
				c.charges.W = 2
				throw(foe.global_position)
				c.cast("W", Vector3(5, 0, 0))
				check(c.charges.W == 1, "Double Slip: one charge spent")
				run(0.4)
				check(c.charges.W == 2, "and the knife gives it back")
	talent()


func test_interrupted() -> void:
	fresh(Vector3(4, 0, 0))
	throw(foe.global_position)
	c.die(foe)
	run(0.1)
	check(c.kit.knife() == null, "the knife goes when Glass falls")
	fresh(Vector3(4, 0, 0))
	throw(foe.global_position)
	c.cast("W", Vector3(5, 0, 0))
	run(0.05)
	c.die(foe)
	run(0.5)
	check(told.is_empty(), "a Glass that falls mid-slip pulls nothing out")
	fresh(Vector3(4, 0, 0))
	throw(foe.global_position)
	c.apply_stun(1.0)
	run(0.5)
	check(c.kit.knife() != null, "a stun leaves it in")


func test_wall() -> void:
	fresh()
	var x: float = Game.map_half.x - 4.0
	c.global_position = Vector3(x, 0, 0)
	tick()
	throw(Vector3(x + 8, 0, 0))
	var k = c.kit.knife()
	check(k != null and k.host == null and k.global_position.x < Game.map_half.x, "it sticks in a wall")
	if k != null:
		c.cast("W", Vector3(x + 8, 0, 0))
		run(0.5)
		check(told == ["pull"] and c.cooldowns.W == 0.0, "and comes out of it")


func test_bot() -> void:
	var ai := bot_for(foe)
	fresh(Vector3(3, 0, 0))
	tick()
	check(not c.kit.bot(ai, 1.0), "the bot doesn't slip without a knife out")
	throw(foe.global_position)
	check(c.kit.bot(ai, 1.0) and c.dashing, "it slips through the one it hit")
	run(0.4)
	check(told == ["pull"], "and pulls it out")
	fresh(Vector3(3, 0, 0))
	throw(foe.global_position)
	check(not c.kit.bot(ai, 0.2), "not when it is nearly dead itself")
	foe.hp = 100.0
	check(c.kit.bot(ai, 0.2), "unless they are too")
	ai.free()


func test_client() -> void:
	fresh(Vector3(4, 0, 0))
	c.cast("Q", foe.global_position)
	run(0.4)
	on_client(func(units: Dictionary, server, client) -> void:
		var there: Array = KitZone.active.filter(func(z) -> bool: return z.visual_only)
		check(there.size() == 1 and there[0] is GlassKit.Knife and there[0].host == units[3] and near(there[0].radius, 1.5, 0.01), "a client sees the knife in them")
		c.kit.knife().finish()
		client._apply_kits(bytes_to_var(var_to_bytes(server._kits_state(c.team))))
		check(there[0].is_queued_for_deletion(), "and sees it go"))
	var text := AbilityText.effect(c.data.abilities[0], 1)
	check(text.contains("60% KIN") and text.contains("[65] / 85 / 105 / 125") and not text.contains("{"), text)
