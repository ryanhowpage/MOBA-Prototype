extends "res://tests/kit_check_base.gd"
## Coil: Polarity magnetizes, Magnetic Collapse drags those in and throws the
## rest. Run from the project folder:
##   godot --headless --path . res://tests/coil_smoke.tscn


func _ready() -> void:
	start("coil")
	talent()
	test_mark()
	test_collapse()
	test_interrupted()
	test_bot()
	test_client()
	finish("coil_smoke")


func on(t) -> int:
	return c.kit.marks_on(t, "magnetized")


func shock(t) -> void:
	for i in 6:
		swing(t)


func test_mark() -> void:
	fresh(Vector3(1.2, 0, 0), Vector3(2.8, 0, 0))
	for i in 5:
		swing(foe)
	check(on(foe) == 0, "building Polarity marks nobody")
	swing(foe)
	check(on(foe) == 1 and on(foe2) == 1, "a shock marks everyone it hits")
	run(5.8)
	check(on(foe) == 1, "for 6 s")
	run(0.3)
	check(on(foe) == 0, "and no longer")
	talent(25, 0)
	fresh(Vector3(1.2, 0, 0))
	shock(foe)
	run(9.8)
	check(on(foe) == 1, "Magnet Reach: 10 s")
	talent()
	c.ranks.R = 0
	fresh(Vector3(1.2, 0, 0))
	shock(foe)
	check(on(foe) == 0, "nothing to mark for before Magnetic Collapse is learned")
	talent()


func test_collapse() -> void:
	ranks(1)
	fresh(Vector3(5, 0, 0), Vector3(-3, 0, 0))
	c.kit.set_marks(foe, "magnetized", 1, 1, 6.0)
	c.cast("R", Vector3.ZERO)
	var want := 120.0 + 0.6 * c.attack_damage + 0.35 * c.ability_power
	check(near(foe.max_hp - foe.hp, want, 1.0) and near(foe2.max_hp - foe2.hp, want, 1.0), "Magnetic Collapse hurts everyone for %.0f" % want)
	check(near(foe.stun_time, 1.25, 0.02) and foe2.stun_time <= 0.0, "it stuns only the magnetized")
	run(0.6)
	check(foe.global_position.x < 1.8 and near(foe2.global_position.x, -7.0, 0.2), "drags them in and throws the rest 4 m (%.1f, %.1f)" % [foe.global_position.x, foe2.global_position.x])
	check(on(foe) == 0 and told == ["drag"], "the mark is used up")
	talent(25, 0)
	fresh(Vector3(7.8, 0, 0))
	c.cast("R", Vector3.ZERO)
	check(foe.hp < foe.max_hp, "Magnet Reach reaches 8 m")
	talent(25, 1)
	fresh(Vector3(3, 0, 0))
	foe.hp = 10.0
	foe.note_assist(c)
	c.cast("R", Vector3.ZERO)
	check(not foe.alive and c.cooldowns.R < 1.0, "Polarity Flip still resets it (%.1f)" % c.cooldowns.R)
	talent()


func test_interrupted() -> void:
	fresh(Vector3(1.2, 0, 0))
	shock(foe)
	foe.die(c)
	put(foe, Vector3(1.2, 0, 0))
	check(on(foe) == 0, "death takes the mark off")
	fresh(Vector3(4, 0, 0))
	c.apply_stun(1.0)
	check(not c.cast("R", Vector3.ZERO) and foe.hp == foe.max_hp, "no Magnetic Collapse while stunned")
	fresh(Vector3(4, 0, 0))
	c.kit.set_marks(foe, "magnetized", 1, 1, 6.0)
	c.die(foe)
	put(c, Vector3.ZERO)
	c.cast("R", Vector3.ZERO)
	run(0.5)
	check(foe.is_stunned(), "the mark outlives him")


func test_bot() -> void:
	fresh(Vector3(4, 0, 0))
	var ai := bot_for(foe)
	check(not c.kit.bot(ai, 1.0), "the bot waits for a shocked Voyager")
	c.kit.set_marks(foe, "magnetized", 1, 1, 6.0)
	check(c.kit.bot(ai, 1.0) and foe.is_stunned(), "and then presses it")
	ai.free()


func test_client() -> void:
	fresh(Vector3(2, 0, 0))
	c.kit.set_marks(foe, "magnetized", 1, 1, 6.0)
	var rows := MarkFx.shown(foe)
	check(rows.size() == 1 and rows[0][0] == "magnetized" and MarkFx.signs(rows).size() == 1, "both teams see the magnet: %s" % [rows])
	var text := AbilityText.effect(c.data.abilities[3], 1)
	check(text.contains("[120] / 180 / 240 (+60% KIN +35% NRG)") and not text.contains("{"), text)
