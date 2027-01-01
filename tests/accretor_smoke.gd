extends "res://tests/kit_check_base.gd"
## Accretor: Dense packs the debris he carries, Core Collapse crashes the
## debris around him in on the enemies it holds. Run from the project folder:
##   godot --headless --path . res://tests/accretor_smoke.tscn


func _ready() -> void:
	start("accretor")
	test_dense()
	test_collapse()
	test_interrupted()
	test_bot()
	test_client()
	finish("accretor_smoke")


func carry(n: int) -> void:
	for i in n:
		c.collect_debris()


## Lays `n` pieces of debris round `r` meters from him.
func lay(n: int, r: float) -> void:
	for i in n:
		c._debris_ready_at = 0.0
		c.drop_debris(Vector3(3, 0, 0))
	var i := 0
	for k in Pickup.owned_by(c, ["debris"]):
		k.global_position = Vector3(0, 0, r).rotated(Vector3.UP, TAU * i / n)
		i += 1


func test_dense() -> void:
	talent()
	ranks(1)
	fresh()
	c.cast("W", Vector3.ZERO)
	check(near(c.bonus_resist(), 12.0, 0.01), "Dense with nothing packed gives 12 (%.1f)" % c.bonus_resist())
	fresh()
	carry(6)
	var full := c.shield
	c.cast("W", Vector3.ZERO)
	check(near(c.bonus_resist(), 42.0, 0.01), "six pieces make it 42 (%.1f)" % c.bonus_resist())
	check(c.passive_stacks == 0 and near(c.shield, 0.0, 0.5) and full > 100.0, "the packed pieces and their shield are gone")
	run(3.1)
	check(c.bonus_resist() == 0.0, "it ends after 3 s")
	ranks(4)
	fresh()
	carry(2)
	c.add_shield(100.0, 5.0, ally)
	c.cast("W", Vector3.ZERO)
	check(near(c.bonus_resist(), 28.0, 0.01), "rank 4 with two pieces gives 18 + 10")
	check(near(c.shield, 100.0, 1.0), "another shield stays (%.1f)" % c.shield)
	talent(15, 0)
	fresh()
	carry(6)
	c.cast("W", Vector3.ZERO)
	check(near(c.bonus_resist(), 60.0, 0.01), "Bedrock: 2 more per piece (%.1f)" % c.bonus_resist())
	talent(15, 1)
	fresh()
	c.cast("W", Vector3.ZERO)
	run(4.0)
	check(c.bonus_resist() > 0.0, "Hard Set: still up after 4 s")
	talent()


func test_collapse() -> void:
	ranks(1)
	fresh(Vector3(4, 0, 0), Vector3(-7, 0, 0))
	c.cast("R", Vector3.ZERO)
	check(foe.is_stunned() and not foe2.is_stunned(), "Core Collapse stuns who is in reach")
	run(0.6)
	check(foe.global_position.x < 2.0 and near(foe.hp, foe.max_hp, 0.1), "it pulls them in, and does no damage without debris")
	fresh(Vector3(4, 0, 0))
	lay(6, 6.0)
	c.cast("R", Vector3.ZERO)
	run(1.0)
	var each := 25.0 + 0.01 * c.max_hp
	check(told.count("crush") == 6 and near(foe.max_hp - foe.hp, each * 6.0, 2.0), "six pieces burst for %.0f each (%.0f)" % [each, foe.max_hp - foe.hp])
	check(c.passive_stacks == 0 and Pickup.owned_by(c, ["debris"]).is_empty(), "a piece that burst shields nobody")
	fresh(Vector3(4, 0, 0))
	lay(3, 9.0)
	c.cast("R", Vector3.ZERO)
	run(1.0)
	check(told.is_empty() and Pickup.owned_by(c, ["debris"]).size() == 3, "pieces past 8 m stay where they are")
	talent(25, 0)
	fresh(Vector3(5.6, 0, 0))
	c.cast("R", Vector3.ZERO)
	check(foe.is_stunned(), "Deep Gravity reaches farther")
	talent(25, 1)
	fresh(Vector3(4, 0, 0))
	c.cast("R", Vector3.ZERO)
	check(near(foe.stun_time, 1.6, 0.02), "Crush Depth stuns longer (%.2f)" % foe.stun_time)
	talent()


func test_interrupted() -> void:
	fresh(Vector3(4, 0, 0))
	lay(4, 7.0)
	c.cast("R", Vector3.ZERO)
	run(0.1)
	c.apply_stun(2.0)
	run(0.8)
	check(told.count("crush") == 4, "the debris still lands while he is stunned")
	fresh(Vector3(4, 0, 0))
	lay(4, 7.0)
	c.cast("R", Vector3.ZERO)
	run(0.1)
	c.die(foe)
	run(0.8)
	check(told.is_empty() and Pickup.owned_by(c, ["debris"]).is_empty(), "if he dies it is over")
	fresh()
	carry(5)
	c.die(foe)
	put(c, Vector3.ZERO)
	c.cast("W", Vector3.ZERO)
	check(near(c.bonus_resist(), 18.0, 0.01), "death loses the pieces he carried")


func test_bot() -> void:
	fresh(Vector3(1.5, 0, 0))
	var ai := bot_for(foe)
	carry(3)
	check(not c.kit.bot(ai, 1.0), "the bot keeps Dense while nobody hits it")
	c.take_damage(20.0, foe)
	check(c.kit.bot(ai, 1.0) and c.bonus_resist() > 30.0, "and packs it under fire")
	fresh(Vector3(1.5, 0, 0))
	check(not c.kit.bot(ai, 1.0), "no Core Collapse on one enemy already in melee")
	lay(4, 6.0)
	check(c.kit.bot(ai, 0.4) and c.cooldowns.R > 0.0, "unless four pieces lie around")
	fresh(Vector3(4, 0, 0))
	check(c.kit.bot(ai, 1.0) and c.cooldowns.R > 0.0, "it pulls in an enemy who isn't close yet")
	ai.free()


func test_client() -> void:
	fresh(Vector3(2, 0, 0))
	var server := DedicatedServer.new()
	var sent := []
	c.set_meta("net_id", 1)
	var listen := func(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
		if kind in ["kit", "cast", "buffed"]:
			sent.append(FxDirector.encode(FxDirector.describe(kind, unit, pos, info), server._id_of))
	Game.fx.connect(listen)
	c.cast("W", Vector3.ZERO)
	c.kit._burst(c.abilities["R"])
	Game.fx.disconnect(listen)
	check(sent.any(func(e): return e.e == "cast" and e.st == "accretor:W" and e.ak == "fortify"), "clients see Dense go up")
	check(sent.any(func(e): return e.e == "kit" and e.st == "accretor:R" and e.pe == "crush" and e.r == 2.0), "and each piece crash in: %s" % [sent.map(func(e): return e.get("st"))])
	server.free()
	var text := AbilityText.effect(c.data.abilities[1], 1)
	check(text.contains("[12] / 14 / 16 / 18") and not text.contains("{"), "the tooltip has its numbers: " + text)
	text = AbilityText.effect(c.data.abilities[3], 1)
	check(text.contains("[25] / 40 / 55 (+1% max health)") and not text.contains("{"), text)
