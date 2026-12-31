extends "res://tests/kit_check_base.gd"
## Rivet: rivets that stay in and nail a target down, and an Overtime that
## lasts while he keeps hitting. Run from the project folder:
##   godot --headless --path . res://tests/rivet_smoke.tscn

const RIM := Vector3(0, 0, 0)


func _ready() -> void:
	start("rivet")
	talent()
	test_rivets()
	test_nail()
	test_overtime()
	test_interrupted()
	test_bot()
	test_client()
	finish("rivet_smoke")


func on(t) -> int:
	return c.kit.marks_on(t, "driven")


func rivets(t, n: int) -> void:
	c.kit.set_marks(t, "driven", n, 3, 8.0)


func test_rivets() -> void:
	ranks(1)
	fresh(Vector3(1.2, 0, 0))
	c.cast("Q", foe.global_position)
	swing(foe)
	check(on(foe) == 1, "Rivet Slam drives in a rivet")
	check(near(foe.max_hp - foe.hp, c.attack_damage + 55.0 + 0.6 * c.attack_damage, 1.0), "and deals its bonus damage (%.0f)" % (foe.max_hp - foe.hp))
	swing(foe)
	check(on(foe) == 1, "a plain attack drives in none")
	swing(foe)
	check(on(foe) == 2, "the passive's third attack drives one in too")
	run(7.8)
	check(on(foe) == 2, "they stay for 8 s")
	run(0.4)
	check(on(foe) == 0, "and then fall out")
	fresh(Vector3(1.2, 0, 0))
	for i in 12:
		swing(foe)
	check(on(foe) == 3, "never more than three")
	foe.die(c)
	check(not foe.has_meta(VoyagerKit.MARKS), "death takes them off")
	talent(10, 0)
	fresh(Vector3(1.2, 0, 0))
	c.cast("Q", foe.global_position)
	swing(foe)
	check(foe.is_stunned() and on(foe) == 1, "Stunning Slam still stuns")
	talent(10, 1)
	fresh(Vector3(1.2, 0, 0))
	c.hp = 1000.0
	c.cast("Q", foe.global_position)
	swing(foe)
	check(c.hp > 1050.0, "Reclaimer Slam still heals")
	talent()


func test_nail() -> void:
	fresh(Vector3(4, 0, 0))
	rivets(foe, 2)
	c.cast("W", foe.global_position)
	run(0.6)
	check(not foe.root_held() and on(foe) == 2, "two rivets don't hold")
	fresh(Vector3(4, 0, 0))
	rivets(foe, 3)
	c.cast("W", foe.global_position)
	run(0.35)
	check(foe.root_held() and not foe.is_stunned() and on(foe) == 0, "Shoulder Check at three roots, and uses them up")
	check(told.count("nail") == 1, "and shows it")
	run(1.0)
	check(not foe.root_held(), "for 1 s")
	fresh(Vector3(4, 0, 0))
	rivets(foe, 3)
	c.cast("R", foe.global_position)
	run(1.7)
	check(not foe.is_stunned() and foe.root_held(), "Pneumatic Driver: rooted on after its own stun")
	var edge := Vector3(Game.map_half.x - 1.5, 0, 0)
	fresh(edge)
	c.global_position = edge - Vector3(4, 0, 0)
	rivets(foe, 3)
	check(RivetKit.by_wall(foe, 2.0) and not RivetKit.by_wall(c, 2.0), "it knows a wall when it is near one")
	c.cast("W", foe.global_position)
	run(0.35)
	check(foe.is_stunned(), "by a wall it stuns instead")


func test_overtime() -> void:
	ranks(1)
	fresh(Vector3(1.2, 0, 0))
	c.cast("E", Vector3.ZERO)
	check(near(c.kit.overtime_left, 2.0, 0.01) and c.haste_time > 1.9, "Overtime starts at 2 s")
	swing(foe)
	check(near(c.kit.overtime_left, 2.6, 0.01), "an attack on a Voyager adds 0.6 s")
	run(2.3)
	check(c.haste_time > 0.0, "and the haste lasts with it")
	run(0.5)
	check(c.haste_time <= 0.0 and c.kit.overtime_left == 0.0 and not c.timed_stats.has("overtime_break"), "a short one ends without a break")
	ranks(4)
	fresh(Vector3(1.2, 0, 0))
	c.cast("E", Vector3.ZERO)
	for i in 30:
		swing(foe)
		check(c.kit.overtime_left + c.kit.overtime_run <= 7.01, "never past 7 s in all") if i == 29 else null
		run(0.2)
	run(0.8)
	check(c.kit.overtime_left > 0.0, "attacks keep it going (%.1f left)" % c.kit.overtime_left)
	var speed: float = c.attack_speed
	run(0.4)
	check(c.kit.overtime_left == 0.0 and c.timed_stats.has("overtime_break") and c.attack_speed < speed, "after 7 s it ends in a break")
	check(told.has("break") and told.has("vent"), "both are shown")
	run(2.1)
	check(not c.timed_stats.has("overtime_break") or c.timed_stats.overtime_break.until <= Game.match_time, "the break lasts 2 s")
	talent(20, 1)
	fresh(Vector3(1.2, 0, 0))
	c.cast("E", Vector3.ZERO)
	for i in 40:
		swing(foe)
		run(0.2)
	check(c.kit.overtime_run > 7.9 and c.kit.overtime_left > 0.0, "Double Shift: still going at 8 s")
	run(1.2)
	check(c.kit.overtime_left == 0.0 and not c.timed_stats.has("overtime_break"), "and no break")
	talent(20, 0)
	fresh(Vector3(1.2, 0, 0))
	c.apply_slow(0.5, 5.0)
	c.cast("E", Vector3.ZERO)
	check(c.slow_time <= 0.0, "Third Wind still cleans him")
	talent()


func test_interrupted() -> void:
	fresh(Vector3(1.2, 0, 0))
	c.cast("E", Vector3.ZERO)
	for i in 28:
		swing(foe)
		run(0.2)
	c.die(foe)
	run(0.1)
	check(c.kit.overtime_left == 0.0 and not c.timed_stats.has("overtime_break"), "death ends Overtime without a break")
	fresh(Vector3(1.2, 0, 0))
	c.cast("E", Vector3.ZERO)
	c.apply_stun(1.0)
	run(1.0)
	check(near(c.kit.overtime_left, 1.0, 0.1), "it runs on through a stun")
	fresh(Vector3(4, 0, 0))
	rivets(foe, 3)
	c.cast("W", foe.global_position)
	run(0.05)
	c.die(foe)
	run(0.5)
	check(not foe.root_held() and on(foe) == 3, "a dash that never arrives nails nobody")


func test_bot() -> void:
	fresh(Vector3(4, 0, 0))
	var ai := bot_for(foe)
	check(not c.kit.bot(ai, 1.0), "the bot doesn't start Overtime on the way")
	check(not c.kit.bot_keeps(ai, "W"), "and dashes in from out of reach")
	put(foe, Vector3(1.2, 0, 0))
	check(c.kit.bot(ai, 1.0) and c.kit.overtime_left > 0.0, "it starts it in melee")
	check(c.kit.bot_keeps(ai, "W"), "in melee it keeps Shoulder Check")
	rivets(foe, 3)
	check(not c.kit.bot_keeps(ai, "W") and c.kit.bot(ai, 1.0) and c.dashing, "until there are three rivets")
	ai.free()


func test_client() -> void:
	fresh(Vector3(2, 0, 0))
	rivets(foe, 2)
	var server := DedicatedServer.new()
	foe.set_meta("net_id", 3)
	c.set_meta("net_id", 1)
	var rows := MarkFx.shown(foe)
	check(rows.size() == 1 and rows[0][0] == "driven" and rows[0][1] == 2 and rows[0][2] == 3, "both teams see the rivets: %s" % [rows])
	var e := FxDirector.encode(FxDirector.describe("cast", c, c.global_position, {"ability": c.abilities["E"], "key": "E"}), server._id_of)
	check(e.st == "rivet:E" and e.ak == "haste", "Overtime still looks like a haste")
	server.free()
	var m := MarkFx.for_unit(foe)
	foe.add_child(m)
	m.show_marks(rows)
	check(m.get_child_count() == 1, "the rivets are drawn")
	m.free()
	for i in [0, 2]:
		var text := AbilityText.effect(c.data.abilities[i], 1)
		check(not text.contains("{") and (text.contains("[55] / 80 / 105 / 130 (+60% KIN)") or text.contains("[0.6] / 0.7 / 0.8 / 0.9")), text)
