extends KitCase
## Oort: Fling Shard throws a shard from the belt, loose ice when there is none,
## its talents, what a client knows and when the bot keeps its last shard.
##   godot --headless --path . res://tests/oort_smoke.tscn


func _init() -> void:
	id = "oort"


func again() -> void:
	fresh(FAR, Vector3(5, 0, 0))
	c.belt.reset()
	c.ability_power = 100.0
	run(0.05)


## Damage of one throw at the enemy.
func fling() -> float:
	c.cooldowns.Q = 0.0
	var before := foe.hp
	c.cast("Q", foe.global_position)
	run(0.7)
	return before - foe.hp


func tests() -> void:
	test_fling()
	test_none_left()
	test_stopped()
	test_talents()
	test_online()
	test_bot()


func test_fling() -> void:
	var a: AbilityData = c.abilities.Q
	check(c.kit is OortKit and near(a.damage, 100.0) and near(a.at_rank(4).damage, 205.0) and near(a.at_rank(4).cooldown, 6.5), "100 to 205 damage, 6.5 s at rank 4")
	check(not "{" in AbilityText.effect(a, 1) and "60%" in AbilityText.effect(a, 1), "the tooltip has its numbers")
	again()
	check(near(fling(), 150.0, 2.0), "a shard hits for 100 (+50% NRG)")
	check(near(foe.slow_pct, 0.3, 0.01) and foe.slow_time > 0.0, "and slows by 30%")
	check(c.belt.alive_count() == 2, "the belt has one fewer")
	run(6.6)
	check(c.belt.alive_count() == 3, "until it regrows 7 s later")


func test_none_left() -> void:
	again()
	fling()
	fling()
	check(near(fling(), 150.0, 2.0) and c.belt.alive_count() == 0, "the last shard still hits in full")
	check(near(c.abilities.Q.damage, 60.0, 0.1), "the ability shows what loose ice does")
	check(near(fling(), 90.0, 2.0), "loose ice hits for 60%")
	check(c.belt.alive_count() == 0 and moments == ["loose"], "takes nothing from the belt, and looks it")
	run(7.0)
	check(near(fling(), 150.0, 2.0), "a regrown shard hits in full again")
	again()
	ally.global_position = Vector3(3, 0, 3)
	c.cast("W", ally.global_position)
	run(0.05)
	check(c.belt.current_host() == ally and near(fling(), 90.0, 2.0) and c.belt.alive_count() == 3, "a lent belt keeps its shards for the ally")
	again()
	c.cast("R", c.global_position)
	run(0.05)
	check(c.belt.is_big() and near(fling(), 150.0, 2.0) and c.belt.alive_count() == 7, "Heliopause gives its own shards to throw")


func test_stopped() -> void:
	again()
	c.apply_stun(1.0)
	check(not c.cast("Q", foe.global_position) and c.belt.alive_count() == 3, "a stun holds the shard")
	again()
	c.cast("Q", foe.global_position)
	c.die(foe)
	run(0.7)
	check(foe.hp < foe.max_hp, "a thrown shard flies on when she dies")
	c.revive_now()
	run(0.05)
	c.belt._process(0.02)
	check(near(c.abilities.Q.damage, 100.0, 0.1), "and she comes back with a whole belt")


func test_talents() -> void:
	talent(10, 0)
	again()
	fling()
	check(near(foe.slow_pct, 0.45, 0.01), "Glacier Shard slows by 45%")
	talent(10, 1)
	check(near(c.abilities.Q.cast_range, 12.0, 0.01), "Long Throw reaches 12 m")
	talent(20, 0)
	again()
	fling()
	run(4.5)
	check(c.belt.alive_count() == 3, "Packed Ice: a thrown shard is back after 5 s")
	talent(0, 0)


func test_online() -> void:
	again()
	var told := []
	var hear := func(kind, _u, _p, info):
		if kind == "passive":
			told.append([info.get("effect", ""), info.get("n", -1)])
	Game.fx.connect(hear)
	fling()
	Game.fx.disconnect(hear)
	check(told.has(["belt_break", 2]), "clients are told two are left (%s)" % [told])
	var copy := voyager("oort", Game.TEAM_BLUE, FAR)
	copy.puppet = true
	copy.ranks.Q = 1
	copy.belt.visual_only = true
	copy._refresh_ability("Q")
	copy.belt._set_alive(0)
	copy.kit.present(0.1)
	check(near(copy.abilities.Q.damage, 60.0, 0.1), "a client's tooltip knows when only loose ice is left")
	copy.queue_free()


func test_bot() -> void:
	again()
	var ai := bot()
	foe2.global_position = Vector3(8, 0, 0)
	run(0.05)
	check(not c.kit.bot_keeps(ai, "Q"), "the bot throws while it has three")
	c.belt.break_one()
	c.belt.break_one()
	var shooter := foe.abilities.values().any(func(b): return b.kind in ["skillshot", "hook"]) or foe2.abilities.values().any(func(b): return b.kind in ["skillshot", "hook"])
	check(shooter and c.kit.bot_keeps(ai, "Q"), "and keeps the last one near a skillshot Voyager")
	foe.global_position = Vector3(11, 0, 0)
	foe2.global_position = Vector3(11, 0, 1)
	check(not c.kit.bot_keeps(ai, "Q"), "but not from 11 m")
	c.belt.break_one()
	foe2.global_position = Vector3(5, 0, 0)
	check(not c.kit.bot_keeps(ai, "Q"), "loose ice is thrown freely")
