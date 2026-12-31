extends KitCase
## Parsec: Hop on its own, in the middle of Ram and with Provoke, its talent,
## what stops it, what a client knows and what the bot does.
##   godot --headless --path . res://tests/parsec_smoke.tscn


func _init() -> void:
	id = "parsec"


func tests() -> void:
	test_hop()
	test_bend()
	test_drag()
	test_stopped()
	test_talents()
	test_online()
	test_bot()


func test_hop() -> void:
	var a: AbilityData = c.abilities.E
	check(c.kit is ParsecKit and a.kind == "dash" and near(a.at_rank(4).cooldown, 4.5), "Hop is a dash, 4.5 s at rank 4")
	check(not "{" in AbilityText.effect(a, 1) and "2.6 m" in AbilityText.effect(a, 1), "the tooltip has its numbers")
	fresh()
	c.cast("E", Vector3(9, 0, 0))
	run(0.4)
	check(near(c.global_position.x, 3.0, 0.1), "alone it goes 3 m")
	check(near(c.damage_cut, 0.15, 0.01), "and Distance gives half")


func test_bend() -> void:
	fresh(FAR, Vector3(3, 0, 3.6))
	var mana := c.mana
	c.cast("Q", Vector3(6, 0, 0))
	check(not c.can_cast("W"), "nothing else can be cast in the middle of Ram")
	run(0.14)
	var turn := c.global_position.x
	check(c.can_cast("E") and c.cast("E", Vector3(turn, 0, 8)), "but Hop can")
	check(near(c.mana, mana - 75.0, 2.0) and c.cooldowns.E > 5.5, "for its own mana and cooldown")
	check(not c.can_cast("E"), "once")
	run(0.4)
	check(near(c.global_position.x, turn, 0.1) and near(c.global_position.z, 6.0 - turn, 0.1), "the rest of Ram goes to the cursor (%s)" % c.global_position)
	check(foe.hp < foe.max_hp and foe.is_stunned() or foe.knocked, "and it lands on whoever is there")
	check(near(c.damage_cut, 0.3, 0.01), "Distance counts the whole way (%.2f)" % c.damage_cut)
	check(moments == ["bend"] and c.cast_counts.get("E", 0) > 0, "everyone sees the turn")
	fresh()
	c.mana = 60.0
	c.cast("Q", Vector3(6, 0, 0))
	run(0.1)
	check(not c.can_cast("E"), "no bend without the mana")
	fresh()
	c.cooldowns.E = 3.0
	c.cast("Q", Vector3(6, 0, 0))
	run(0.1)
	check(not c.can_cast("E"), "or while Hop is on cooldown")


func test_drag() -> void:
	fresh(FAR, Vector3(2, 0, 0), Vector3(0, 0, -4))
	c.cast("W", c.global_position)
	run(0.05)
	check(foe.is_taunted(), "Provoke holds the near one")
	var was := foe.global_position
	c.cast("E", Vector3(0, 0, 8))
	run(0.3)
	check(near(foe.global_position.z - was.z, 2.0, 0.35), "Hop drags them 2 m along (%.2f)" % (foe.global_position.z - was.z))
	check(near(foe2.global_position.z, -4.0, 0.1), "nobody else")
	check(moments == ["drag"], "and it shows")
	fresh(FAR, Vector3(2, 0, 0))
	c.cast("W", c.global_position)
	run(0.05)
	foe.global_position = Vector3(5, 0, 0)
	was = foe.global_position
	c.cast("E", Vector3(0, 0, 8))
	run(0.1)
	check(near(foe.global_position.z, was.z, 0.3) and moments.is_empty(), "someone held 5 m away stays")


func test_stopped() -> void:
	fresh()
	c.cast("Q", Vector3(6, 0, 0))
	run(0.1)
	c.apply_stun(1.0)
	check(not c.can_cast("E"), "a stun in the middle of Ram stops the bend")
	run(1.2)
	fresh()
	c.cast("Q", Vector3(6, 0, 0))
	run(0.1)
	c.die(foe)
	check(not c._recast_until.has("E"), "so does his death")
	c.revive_now()
	run(0.1)
	check(c.can_cast("E") and not c._recast_until.has("E"), "and he comes back with a plain Hop")


func test_talents() -> void:
	talent(15, 1)
	fresh()
	c.cast("E", Vector3(9, 0, 0))
	run(0.5)
	check(near(c.global_position.x, 5.0, 0.1), "Thrusters: 5 m")
	talent(10, 0)
	fresh()
	c.cast("Q", Vector3(9, 0, 0))
	run(0.1)
	var turn := c.global_position.x
	c.cast("E", Vector3(turn, 0, 9))
	run(0.5)
	check(near(turn + c.global_position.z, 7.5, 0.15), "Long Ram: 7.5 m in all, bent or not")
	talent(0, 0)


func test_online() -> void:
	var copy := voyager("parsec", Game.TEAM_BLUE, FAR)
	copy.ranks = c.ranks.duplicate()
	for k in copy.ability_order:
		copy._refresh_ability(k)
	copy.puppet = true
	copy.mana = 500.0
	copy.kit.cast_shown("Q")
	copy.kit.present(0.01)
	check(copy._recast_until.get("E", 0.0) > Game.match_time, "our own client can bend Ram before the server's word comes back")
	copy.queue_free()
	fresh()
	c.cast("Q", Vector3(6, 0, 0))
	run(0.05)
	check(DedicatedServer.new()._private_state(c).get("kit_recasts", {}).has("E"), "and the server says so too")


func test_bot() -> void:
	var ai := bot()
	fresh(FAR, Vector3(3.5, 0, 3.0))
	ai.enemy = foe
	c.cast("Q", Vector3(6, 0, 0))
	run(0.05)
	if Game.vision != null:
		Game.vision.rebuild()
	check(c.kit.bot_hurry() and c.kit.bot_urgent(ai), "the bot bends Ram after a target that left the line")
	run(0.4)
	check(foe.hp < foe.max_hp, "and hits it")
	fresh(Vector3(-6, 0, 0), Vector3(2, 0, 0))
	ai.enemy = foe
	c.cast("W", c.global_position)
	run(0.05)
	check(c.kit.bot(ai, 1.0), "and hops with a taunted enemy toward its friends")
	run(0.3)
	check(foe.global_position.x < 1.0, "dragging them (%.1f)" % foe.global_position.x)
