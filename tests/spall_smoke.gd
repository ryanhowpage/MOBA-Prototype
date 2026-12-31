extends "res://tests/kit_check_base.gd"
## Spall: Hot Seam makes attacks on a fully cracked target splinter onto the
## enemies behind it. Run from the project folder:
##   godot --headless --path . res://tests/spall_smoke.tscn


func _ready() -> void:
	start("spall")
	talent()
	test_haste()
	test_splinter()
	test_cone()
	test_interrupted()
	test_bot()
	test_text()
	finish("spall_smoke")


func crack(t: Champion, n: int) -> void:
	t.shred_time = 0.0
	t.shred_stacks = 0
	t.apply_shred(0.05, n, 4, 4.0)


func test_haste() -> void:
	ranks(1)
	fresh()
	var speed: float = c.move_speed
	check(c.cast("E", Vector3.ZERO), "Hot Seam is cast")
	check(near(c.haste_attack_pct, 0.2, 0.001) and near(c.haste_time, 4.0, 0.05) and near(c.haste_move_pct, 0.0, 0.001), "20% attack speed for 4 s, no move speed")
	ranks(4)
	fresh()
	c.cast("E", Vector3.ZERO)
	check(near(c.haste_attack_pct, 0.35, 0.001), "35% at rank 4")
	talent(15, 0)
	if c.abilities["E"].move_speed_pct <= 0.0:
		talent(15, 1)
	fresh()
	c.cast("E", Vector3.ZERO)
	check(near(c.haste_move_pct, 0.2, 0.001) and c.move_speed >= speed, "Run Hot: 20% move speed")
	talent()


func test_splinter() -> void:
	for rank in [1, 4]:
		ranks(rank)
		fresh(Vector3(4, 0, 0), Vector3(6.5, 0, 0))
		c.cast("E", Vector3.ZERO)
		crack(foe, 3)
		swing(foe)
		run(0.4)
		check(foe2.hp == foe2.max_hp and foe.shred_stacks == 4, "3 cracks do not splinter, the attack adds the fourth (%d, %.1f)" % [foe.shred_stacks, foe2.max_hp - foe2.hp])
		put(foe2, Vector3(6.5, 0, 0))
		var hp := foe.hp
		swing(foe)
		run(0.4)
		var dealt := hp - foe.hp
		var share: float = (foe2.max_hp - foe2.hp) / dealt
		check(near(share, 0.3 + 0.1 * rank, 0.03), "4 do: %.0f%% of the attack at rank %d" % [share * 100.0, rank])
		check(foe2.shred_stacks == 1 and near(foe2.shred_pct_per, 0.05, 0.001) and told == ["splinter"], "and a crack of its own (%d %s)" % [foe2.shred_stacks, told])
	run(4.0)
	crack(foe, 4)
	put(foe2, Vector3(6.5, 0, 0))
	swing(foe)
	run(0.4)
	check(foe2.hp == foe2.max_hp, "not after Hot Seam is over")


func test_cone() -> void:
	fresh(Vector3(4, 0, 0), Vector3(8.0, 0, 0))
	c.cast("E", Vector3.ZERO)
	var hits := func(at: Vector3) -> bool:
		put(foe2, at)
		crack(foe, 4)
		swing(foe)
		run(0.4)
		return foe2.hp < foe2.max_hp
	check(hits.call(Vector3(7.9, 0, 0)), "it reaches 4 m behind them")
	check(not hits.call(Vector3(9.2, 0, 0)), "no farther")
	c.cooldowns.E = 0.0
	c.cast("E", Vector3.ZERO)
	check(not hits.call(Vector3(2, 0, 0)), "nobody in front of them")
	check(not hits.call(Vector3(4, 0, 3)), "nor beside them")
	check(hits.call(Vector3(6.5, 0, 1.4)), "but inside the cone")
	c.cooldowns.E = 0.0
	c.cast("E", Vector3.ZERO)
	put(foe2, -FAR)
	var creeps: Array = []
	for i in 5:
		var m := Minion.new()
		m.configure("melee", Game.TEAM_RED)
		add_child(m)
		m.global_position = Vector3(5.5 + 0.5 * i, 0, 0)
		m.set_process(false)
		creeps.append(m)
	var full: float = creeps[0].hp
	crack(foe, 4)
	c.attack_target = foe
	c._release_attack(foe)
	c.attack_target = null
	run(0.4)
	var hurt: Array = creeps.filter(func(m) -> bool: return not is_instance_valid(m) or m.hp < full)
	check(hurt == creeps.slice(0, 3), "at most 3, the nearest ones (%d)" % hurt.size())
	for m in creeps:
		m.free()


func test_interrupted() -> void:
	fresh(Vector3(4, 0, 0), Vector3(6, 0, 0))
	c.cast("E", Vector3.ZERO)
	c.die(foe)
	put(c, Vector3.ZERO)
	crack(foe, 4)
	swing(foe)
	run(0.4)
	check(foe2.hp == foe2.max_hp, "death ends Hot Seam")
	fresh(Vector3(4, 0, 0), Vector3(6, 0, 0))
	c.cast("E", Vector3.ZERO)
	c.apply_stun(1.0)
	run(1.1)
	crack(foe, 4)
	swing(foe)
	run(0.4)
	check(foe2.hp < foe2.max_hp, "a stun doesn't")
	fresh(Vector3(4, 0, 0), Vector3(6, 0, 0))
	c.cast("E", Vector3.ZERO)
	crack(foe, 4)
	foe.hp = 1.0
	swing(foe)
	run(0.4)
	check(not foe.alive and foe2.hp < foe2.max_hp, "the killing blow splinters too")


func test_bot() -> void:
	var ai := bot_for(foe)
	c.kit.hot_left = 0.0
	fresh(Vector3(4, 0, 0))
	tick()
	check(not c.kit.bot(ai, 1.0) and c.kit.bot_holds("E", ai), "the bot waits for the cracks")
	crack(foe, 3)
	check(c.kit.bot(ai, 1.0) and c.kit.hot_left > 0.0, "and presses at 3")
	fresh(Vector3(4, 0, 0), Vector3(6.5, 0, 0))
	tick()
	c.kit.hot_left = 0.0
	check(c.kit.bot(ai, 1.0), "or when two stand in a line")
	ai.free()


func test_text() -> void:
	var text := AbilityText.effect(c.data.abilities[2], 1)
	check(text.contains("[20%] / 25% / 30% / 35%") and text.contains("[40%] / 50% / 60% / 70%") and not text.contains("{"), text)
