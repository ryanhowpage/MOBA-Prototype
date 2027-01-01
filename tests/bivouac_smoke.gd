extends KitBench
## Bivouac: Patch and its talents, what stops it, what clients are sent, and what
## the bot does. The rest of the kit is in tests/bivouac_kit_smoke.gd. Run from
## the project folder:
##   godot --headless --path . res://tests/bivouac_smoke.tscn


func subject() -> String:
	return "bivouac"


func bubbles() -> Array:
	return zones("bubble")


func hurt(u: Champion, amount: float) -> float:
	return u.take_damage(amount, foe, Unit.DMG_TRUE)


func tests() -> void:
	test_patch()
	test_stops()
	test_talents()
	test_online()
	test_bot()


func test_patch() -> void:
	fresh(Vector3(5, 0, 0))
	var extra: float = 0.05 * c.bonus_health()
	check(c.cast("W", ally.global_position) and bubbles().size() == 1, "Patch puts a bubble on the ally")
	check(near(ally.shield, given(110.0 + extra)), "shield 80 + 30%% NRG + 5%% bonus health (%.1f)" % ally.shield)
	run(STEP * 2)
	ally.shield = 0.0
	check(near(hurt(ally, 100.0), 85.0), "above 60% health they take 15% less")
	run(3.8)
	check(near(hurt(ally, 100.0), 85.0), "for as long as it lasts")
	run(0.4)
	check(bubbles().is_empty() and near(hurt(ally, 100.0), 100.0), "4 s in all")
	fresh(Vector3(5, 0, 0))
	c.cast("W", ally.global_position)
	run(3.8)
	check(ally.shield > 0.0, "the shield lasts as long")
	run(0.4)
	check(ally.shield <= 0.0, "and no longer")
	fresh(Vector3(5, 0, 0))
	c.cast("W", ally.global_position)
	run(STEP * 2)
	ally.shield = 200.0
	ally.hp = ally.max_hp * 0.59
	run(STEP * 2)
	check(bubbles().is_empty() and ally.shield > 0.0, "below 60% health the bubble pops and the shield stays")
	ally.shield = 0.0
	ally.hp = ally.max_hp
	run(STEP * 2)
	check(near(hurt(ally, 100.0), 100.0), "healing back up doesn't bring it back")
	fresh()
	c.cast("W", Vector3(3, 0, 0))
	run(STEP * 2)
	c.shield = 0.0
	check(near(hurt(c, 100.0), 85.0), "on itself it doesn't add to Pressurized")
	fresh(Vector3(5, 0, 0))
	ally.apply_damage_cut(0.4, 0.5)
	c.cast("W", ally.global_position)
	run(0.6)
	ally.shield = 0.0
	check(near(hurt(ally, 100.0), 85.0), "a bigger cut from someone else still runs out")


func test_stops() -> void:
	fresh(Vector3(5, 0, 0))
	c.cast("W", ally.global_position)
	run(0.2)
	c.apply_stun(1.0)
	ally.apply_stun(1.0)
	run(0.5)
	check(bubbles().size() == 1, "a stun doesn't stop it")
	c.die(foe)
	run(0.5)
	check(bubbles().size() == 1, "nor does Bivouac's death")
	ally.die(foe)
	run(STEP * 2)
	check(bubbles().is_empty(), "it goes when the ally dies")


func test_talents() -> void:
	talent(15, 0)
	fresh(Vector3(5, 0, 0))
	c.cast("W", ally.global_position)
	check(near(c.shield, ally.shield * 0.5) and bubbles().size() == 1, "Double Patch shields Bivouac for half (%.1f of %.1f)" % [c.shield, ally.shield])
	fresh()
	c.cast("W", Vector3(3, 0, 0))
	check(near(c.shield, 110.0 + 0.05 * c.bonus_health()), "and adds nothing to a Patch on itself")
	talent(0, 0)
	var plain: float = c.abilities.W.cooldown
	talent(15, 1)
	check(near(plain - c.abilities.W.cooldown, 3.0, 0.01), "Fast Patch is 3 s shorter")
	talent(0, 0)


func test_online() -> void:
	fresh(Vector3(5, 0, 0), Vector3(5, 0, 5))
	c.cast("W", ally.global_position)
	run(0.5)
	send(Game.TEAM_RED)
	var copy := zones("bubble", true)
	check(copy.size() == 1 and copy[0] is BivouacKit.Bubble and copy[0].host == ally and near(copy[0].left, 3.5, 0.1), "clients get the bubble on the ally")
	ally.hp = ally.max_hp * 0.5
	run(STEP * 2)
	send(Game.TEAM_RED)
	check(zones("bubble", true).is_empty(), "and it goes when it pops")


func test_bot() -> void:
	var ai := bot()
	var hurt_one := voyager("cordon", Game.TEAM_BLUE, FAR)
	fresh(Vector3(5, 0, 0), Vector3(9, 0, 0))
	put(hurt_one, Vector3(4, 0, 3))
	check(not c.kit.bot_support(ai), "the bot holds Patch when nobody is attacked")
	hurt_one.hp = hurt_one.max_hp * 0.4
	foe.attack_target = ally
	hurt_one.note_assist(foe)
	check(c.kit.bot_support(ai) and bubbles().size() == 1 and bubbles()[0].host == ally, "and gives it to a healthy ally under attack before a hurt one")
	hurt_one.free()
	ai.free()
