extends KitCase
## Null: Void Edge's mark and the way through to whoever fell, its talents,
## what stops it, what a client is sent and what the bot does.
##   godot --headless --path . res://tests/null_smoke.tscn


func _init() -> void:
	id = "null"


func edge(t) -> void:
	c.cast("W", t.global_position)
	strike(c, t)


func tests() -> void:
	test_edge()
	test_follow()
	test_ways_it_fails()
	test_talents()
	test_online()
	test_bot()


func test_edge() -> void:
	var a: AbilityData = c.abilities.W
	check(c.kit is NullKit and a.kind == "empower", "Null's kit file is found and Void Edge is still an empowered attack")
	check(near(a.damage, 80.0) and near(a.at_rank(4).damage, 140.0) and near(a.at_rank(4).cooldown, 6.5), "80 to 140 damage, 6.5 s at rank 4")
	check(not "{" in AbilityText.effect(a, 1) and "10%" in AbilityText.effect(a, 1) and "15 m" in AbilityText.effect(a, 1), "the tooltip has its numbers")
	fresh(FAR, Vector3(1.5, 0, 0))
	foe.hp = 2000.0
	edge(foe)
	var want := c.attack_damage + 80.0 + 0.4 * c.attack_damage + 0.2 * c.ability_power + 200.0
	check(near(2000.0 - foe.hp, want, 3.0), "it deals 80 (+40%% KIN +20%% NRG) and 10%% of missing health (%.0f of %.0f)" % [2000.0 - foe.hp, want])
	check(c.kit.mark() == foe and moments == ["mark"], "and marks them")
	run(3.1)
	check(c.kit.mark() == null, "for 3 s")
	strike(c, foe)
	check(c.kit.mark() == null, "a plain attack marks nobody")


func test_follow() -> void:
	fresh(FAR, Vector3(1.5, 0, 0))
	edge(foe)
	foe.global_position = Vector3(12, 0, 0)
	run(1.0)
	check(not c.can_cast("W"), "no second press while they stand")
	foe.die(ally)
	check(c.kit.following() and c.can_cast("W"), "whoever kills the marked one, the door opens")
	var mana := c.mana
	check(c.cast("W", Vector3(-5, 0, 0)) and near(c.global_position.x, 12.0, 0.7), "and Null goes to where they fell, wherever the cursor is")
	check(c.mana >= mana and not c.can_cast("W") and c.cast_counts.get("W+", 0) > 0, "for free, once")
	fresh(FAR, Vector3(1.5, 0, 0))
	foe.hp = 60.0
	edge(foe)
	check(not foe.alive and c.kit.following(), "a strike that kills opens it too")
	run(3.1)
	check(not c.kit.following(), "it shuts after 3 s")


func test_ways_it_fails() -> void:
	fresh(FAR, Vector3(1.5, 0, 0))
	edge(foe)
	foe.global_position = Vector3(18, 0, 0)
	foe.die(ally)
	check(not c.cast("W", Vector3.ZERO) and c.kit.following(), "18 m is too far, and the press isn't lost")
	c.global_position.x = 5.0
	c.apply_stun(1.0)
	check(not c.can_cast("W"), "not while stunned")
	run(1.1)
	c.apply_grounded(0.5)
	check(not c.can_cast("W"), "not while grounded")
	run(0.6)
	check(c.cast("W", Vector3.ZERO) and near(c.global_position.x, 18.0, 0.7), "then it works")
	fresh(FAR, Vector3(1.5, 0, 0))
	edge(foe)
	foe.die(ally)
	c.die(foe2)
	c.revive_now()
	check(not c.kit.following(), "Null's death shuts the door")
	fresh(FAR, Vector3(1.5, 0, 0))
	edge(foe)
	c.die(foe2)
	c.revive_now()
	foe.die(ally)
	check(not c.kit.following(), "and drops the mark")


func test_talents() -> void:
	talent(15, 0)
	fresh(FAR, Vector3(1.5, 0, 0))
	edge(foe)
	check(foe.is_silenced(), "Silencing Edge silences")
	talent(15, 1)
	fresh(FAR, Vector3(1.5, 0, 0))
	c.hp = 1000.0
	edge(foe)
	check(c.hp > 1040.0, "Hungering Edge heals (%.0f)" % (c.hp - 1000.0))
	talent(0, 0)


func test_online() -> void:
	fresh(FAR, Vector3(1.5, 0, 0))
	edge(foe)
	foe.die(ally)
	var state: Dictionary = DedicatedServer.new()._private_state(c)
	check(state.get("kit_recasts", {}).has("W"), "the player's client is told the second press is open")
	c.cast("W", Vector3.ZERO)
	check(moments == ["mark", "door", "leave", "follow"], "everyone near sees the mark, the door and the jump")


func test_bot() -> void:
	var ai := bot()
	fresh(FAR, Vector3(1.5, 0, 0), Vector3(14, 0, 2))
	edge(foe)
	foe.global_position = Vector3(11, 0, 0)
	foe.die(ally)
	if Game.vision != null:
		Game.vision.rebuild()
	foe2.hp = foe2.max_hp
	check(not c.kit.bot_urgent(ai), "the bot stays when nobody there is hurt")
	foe2.hp = 0.4 * foe2.max_hp
	ally.global_position = Vector3(8, 0, 0)
	check(c.kit.bot_urgent(ai) and near(c.global_position.x, 11.0, 0.8), "and goes when one is below half health")
