extends KitStage
## Ion: every changed ability and talent, what stops them, what clients are
## sent, and what the bot does. Run from the project folder:
##   godot --headless --path . res://tests/ion_smoke.tscn

func _ready() -> void:
	stage("ion")
	check(c.kit is IonKit, "the kit file is found")
	check_texts()
	test_charge()
	test_pulse()
	test_field()
	test_spark()
	test_fan()
	test_storm()
	test_stopped()
	test_talents()
	test_online()
	test_bot()
	done("Ion smoke")


func n(u) -> int:
	return c.kit.charges(u)


func test_charge() -> void:
	fresh(Vector3(4, 0, 0))
	c.kit.charge(foe, 1)
	run(5.8)
	check(n(foe) == 1, "a charge lasts 6 s")
	run(0.4)
	check(n(foe) == 0, "then it is gone")
	c.kit.charge(foe, 3)
	run(4.0)
	c.kit.charge(foe, 3)
	run(4.0)
	check(n(foe) == 4, "up to 4, and each one starts the time over")
	check(not foe.is_stunned(), "a full load alone does nothing")
	c._release_attack(foe)
	check(n(foe) == 4 and not foe.is_stunned(), "attacks don't set it off")
	var m := minion(Vector3(3, 0, 0))
	c.kit.charge(m, 1)
	c.kit.charge(ally, 1)
	check(n(m) == 0 and n(ally) == 0, "minions and allies take none")
	m.free()


func test_pulse() -> void:
	fresh(Vector3(5, 0, 0), Vector3(7, 0, 0))
	check(c.cast("Q", Vector3(9, 0, 0)), "Arc Pulse fires")
	run(0.5)
	check(near(3000.0 - foe.hp, 135.0) and foe2.hp == 3000.0, "70 + 65%% NRG to the first enemy (%.1f)" % (3000.0 - foe.hp))
	check(foe.is_slowed() and near(foe.slow_pct, 0.3, 0.001) and not foe.is_stunned() and n(foe) == 1, "a 30%% slow, no stun, one charge")
	run(1.1)
	check(not foe.is_slowed(), "for 1 s")
	fresh(Vector3(5, 0, 0))
	c.kit.charge(foe, 3)
	c.cast("Q", Vector3(9, 0, 0))
	run(0.5)
	check(n(foe) == 4 and not foe.is_stunned(), "the pulse that brings the 4th charge doesn't stun")
	c.cooldowns.Q = 0.0
	c.cast("Q", Vector3(9, 0, 0))
	for i in 60:
		run(STEP)
		if foe.is_stunned():
			break
	check(foe.is_stunned() and near(foe.stun_time, 1.25, 0.03) and n(foe) == 0, "the next one does, for 1.25 s, and uses them (%.2f)" % foe.stun_time)
	check(foe.cc_by == c and foe.cc_was_stun, "Ion gets the credit")
	run(3.5)
	c.kit.charge(foe, 2)
	check(n(foe) == 0, "no charges for 4 s")
	run(0.6)
	c.kit.charge(foe, 2)
	check(n(foe) == 2, "then again")
	fresh(Vector3(5, 0, 0))
	c.kit.charge(foe, 4)
	foe.cc_immune_time = 2.0
	c.cast("Q", Vector3(9, 0, 0))
	run(0.5)
	check(not foe.is_stunned() and n(foe) == 4, "someone who can't be stunned keeps the charges")
	foe.cc_immune_time = 0.0


func test_field() -> void:
	fresh(Vector3(5, 0, 0), Vector3(5, 0, 20))
	check(c.cast("W", Vector3(5, 0, 0)), "Static Field opens")
	run(0.35)
	check(n(foe) == 1 and foe.is_slowed() and near(foe.slow_pct, 0.2, 0.001), "it charges and slows by 20%% as it catches them")
	run(0.9)
	check(n(foe) == 1, "no second charge yet")
	run(0.2)
	check(n(foe) == 2, "one more after a second inside")
	run(3.5)
	check(near(3000.0 - foe.hp, 72.0 * 4.0, 1.0), "40 + 32%% NRG a second for 4 s (%.1f)" % (3000.0 - foe.hp))
	check(n(foe) == 4 and not foe.is_stunned() and c.kit.marks_on(foe, "spark") == 0, "staying to the end gives no spark")
	check(get_children().filter(func(x): return x is FieldEffect).is_empty(), "then it is over")


func test_spark() -> void:
	fresh(Vector3(5, 0, 0), Vector3(5, 0, 12))
	c.cast("W", Vector3(5, 0, 0))
	run(0.5)
	foe.global_position = Vector3(5, 0, 6)
	run(0.1)
	check(c.kit.marks_on(foe, "spark") == 1 and n(foe) == 1, "whoever leaves carries a spark")
	var hp2 := foe2.hp
	foe.global_position = Vector3(5, 0, 9.5)
	run(0.1)
	check(near(hp2 - foe2.hp, 80.0) and n(foe2) == 1 and n(foe) == 2, "it jumps to the next within 3 m: 50 + 30%% NRG, a charge for both (%.1f)" % (hp2 - foe2.hp))
	check(not foe2.is_slowed() and c.kit.marks_on(foe, "spark") == 0 and c.kit.marks_on(foe2, "spark") == 0, "once, without the slow")
	foe.global_position = Vector3(5, 0, 0)
	run(0.1)
	foe.global_position = Vector3(5, 0, 6)
	run(0.1)
	check(c.kit.marks_on(foe, "spark") == 0 and n(foe) == 2, "stepping in and out again gives nothing more")
	fresh(Vector3(5, 0, 0), Vector3(5, 0, 15))
	c.cast("W", Vector3(5, 0, 0))
	run(0.5)
	foe.global_position = Vector3(5, 0, 6)
	run(3.1)
	foe.global_position = Vector3(5, 0, 14)
	run(0.1)
	check(foe2.hp == 3000.0, "after 3 s the spark is gone")
	fresh(Vector3(5, 0, 0), Vector3(5, 0, 15))
	c.cast("W", Vector3(5, 0, 0))
	run(0.5)
	foe.global_position = Vector3(5, 0, 6)
	run(0.1)
	foe.die(null)
	foe2.global_position = Vector3(5, 0, 7)
	run(0.2)
	check(foe2.hp == 3000.0 and n(foe2) == 0, "it dies with its carrier")
	var m := minion(Vector3(5, 0, 8))
	fresh(Vector3(5, 0, 0))
	if is_instance_valid(m):
		m.free()
	m = minion(Vector3(5, 0, 6.5))
	c.cast("W", Vector3(5, 0, 0))
	run(0.5)
	foe.global_position = Vector3(5, 0, 6)
	run(0.3)
	check(m.hp == 5000.0, "minions don't draw it")
	m.free()


func test_fan() -> void:
	fresh(Vector3(2, 0, 0), Vector3(5, 0, 0.5))
	c.kit.charge(foe, 2)
	check(c.cast("E", Vector3(6, 0, 0)), "Static Fan fires")
	run(0.1)
	check(near(3000.0 - foe.hp, 140.0) and near(3000.0 - foe2.hp, 140.0), "80 + 60%% NRG to all in the cone (%.1f)" % (3000.0 - foe.hp))
	check(n(foe) == 3 and n(foe2) == 3, "the one behind gets as many charges as the one in front (%d, %d)" % [n(foe), n(foe2)])
	fresh(Vector3(5, 0, 0), Vector3(2, 0, 0.3))
	c.kit.charge(foe, 3)
	c.cast("E", Vector3(6, 0, 0))
	run(0.1)
	check(n(foe) == 4 and n(foe2) == 1, "never toward Ion (%d, %d)" % [n(foe), n(foe2)])
	fresh(Vector3(2, 0, 0), Vector3(0, 0, 5))
	c.kit.charge(foe, 3)
	c.cast("E", Vector3(6, 0, 0))
	run(0.1)
	check(foe2.hp == 3000.0 and n(foe2) == 0, "nobody outside the cone")
	run(0.5)
	check(get_children().filter(func(x): return x is ConeEffect).is_empty(), "then it is gone")


func test_storm() -> void:
	c.ranks.R = 1
	c._refresh_ability("R")
	fresh(Vector3(4, 0, 0))
	check(c.cast("R", Vector3(9, 0, 0)), "Ion Storm still rolls")
	run(1.0)
	check(foe.hp < 3000.0 and n(foe) == 1 and foe.is_slowed(), "and adds a charge")


func test_stopped() -> void:
	fresh(Vector3(5, 0, 0))
	c.kit.charge(foe, 4)
	c.cast("Q", Vector3(9, 0, 0))
	c.die(null)
	run(0.5)
	check(foe.hp < 3000.0 and foe.is_stunned(), "a pulse in the air still lands when Ion dies")
	fresh(Vector3(5, 0, 0))
	c.cast("W", Vector3(5, 0, 0))
	run(0.4)
	c.die(null)
	run(4.2)
	check(near(3000.0 - foe.hp, 288.0, 1.0) and n(foe) == 4, "Static Field stays when Ion dies (%.1f, %d)" % [3000.0 - foe.hp, n(foe)])
	fresh(Vector3(5, 0, 0))
	c.cast("W", Vector3(5, 0, 0))
	c.apply_stun(1.2)
	run(1.0)
	check(foe.hp < 3000.0 and not c.cast("Q", Vector3(9, 0, 0)), "a stun stops the next cast, not the field")
	fresh(Vector3(2, 0, 0))
	c.cast("E", Vector3(6, 0, 0))
	c.die(null)
	run(0.3)
	check(foe.hp == 3000.0 or n(foe) == 1, "a fan cut off by death leaves nothing half done")
	fresh(Vector3(5, 0, 0))
	c.kit.charge(foe, 3)
	foe.die(c)
	check(n(foe) == 0, "the dead carry no charge")


func test_talents() -> void:
	talent(10, 1)
	fresh(Vector3(5, 0, 0))
	c.kit.charge(foe, 4)
	c.cast("Q", Vector3(9, 0, 0))
	for i in 60:
		run(STEP)
		if foe.is_stunned():
			break
	check(near(foe.stun_time, 1.55, 0.03), "Overload: 0.3 s longer (%.2f)" % foe.stun_time)
	talent(10, 0)
	fresh(Vector3(3, 0, 0), Vector3(6, 0, 0))
	c.kit.charge(foe, 4)
	c.kit.charge(foe2, 4)
	c.cast("Q", Vector3(9, 0, 0))
	run(0.6)
	check(foe.is_stunned() and foe2.is_stunned(), "Arc Chain stuns each fully charged one")
	fresh(Vector3(3, 0, 0), Vector3(6, 0, 0))
	c.kit.charge(foe2, 4)
	c.cast("Q", Vector3(9, 0, 0))
	run(0.6)
	check(not foe.is_stunned() and n(foe) == 1 and foe2.is_stunned(), "and only those")
	talent(15, 0)
	fresh(Vector3(5, 0, 0), Vector3(5, 0, 12))
	c.cast("W", Vector3(5, 0, 0))
	run(0.5)
	check(foe.is_silenced(), "Static Storm silences inside")
	foe.global_position = Vector3(5, 0, 10)
	run(0.1)
	check(foe2.hp < 3000.0 and not foe2.is_silenced(), "the spark doesn't")
	talent(15, 1)
	fresh(Vector3(5, 0, 3.4))
	c.cast("W", Vector3(5, 0, 0))
	run(5.5)
	check(near(3000.0 - foe.hp, 72.0 * 5.0, 1.0), "Storm Front reaches farther and lasts 5 s (%.1f)" % (3000.0 - foe.hp))
	talent(20, 0)
	fresh(Vector3(3, 0, 2.6))
	c.cast("E", Vector3(6, 0, 0))
	run(0.1)
	check(foe.hp < 3000.0, "Wide Fan reaches to the side")
	talent(20, 1)
	fresh(Vector3(3, 0, 0), Vector3(5, 0, 0))
	c.cast("E", Vector3(6, 0, 0))
	run(0.1)
	check(near(c.shield, c.max_hp * 0.08, 1.0), "Static Shield counts both (%.1f)" % c.shield)
	talent(0, 0)


func test_online() -> void:
	fresh(Vector3(5, 0, 0))
	c.kit.charge(foe, 3)
	c.kit.give_spark(foe, c.abilities.W)
	var kinds := MarkFx.rows(foe).map(func(r): return [r[0], r[1]])
	check(kinds.has(["static", 3]) and kinds.has(["spark", 1]), "charges and spark show on them: %s" % [kinds])
	foe.set_meta("net_id", 3)
	var server := DedicatedServer.new()
	var sent: Dictionary = server._mark_state(-1)
	check(sent.values().any(func(r): return r.any(func(x): return x[0] == "static")), "and are sent")
	server.free()
	var told := []
	var listen := func(kind, _u, _p, info): if kind == "kit": told.append(info.name)
	Game.fx.connect(listen)
	c.kit.charge(foe, 1)
	c.cast("Q", Vector3(9, 0, 0))
	run(0.5)
	Game.fx.disconnect(listen)
	check(told == ["full", "stun"], "a full load and the stun are shown: %s" % [told])
	c.puppet = true
	fresh(Vector3(5, 0, 0))
	c.kit.charge(foe, 2)
	check(n(foe) == 0, "a client adds none itself")
	c.puppet = false


func test_bot() -> void:
	ranks(1)
	var ai := bot()
	fresh(Vector3(6, 0, 0))
	ai.enemy = foe
	ai._ability_delay = 0.0
	c.kit.charge(foe, 4)
	check(c.kit.bot(ai, 1.0) and c.cooldowns.Q > 0.0, "the bot fires at a full load first")
	check(not c.kit.bot(ai, 1.0), "and waits a moment")
	fresh(Vector3(6, 0, 0), Vector3(3, 0, 0))
	ai._ability_delay = 0.0
	c.cooldowns.W = 5.0
	c.cooldowns.E = 5.0
	c.kit.charge(foe, 4)
	check(not c.kit.bot(ai, 1.0), "not with someone in the way")
	c.kit.charge(foe, 4)
	foe2.global_position = -FAR
	run(6.5)
	c.cooldowns.Q = 0.0
	c.cooldowns.W = 5.0
	c.cooldowns.E = 5.0
	c.kit.charge(foe, 2)
	check(not c.kit.bot(ai, 1.0), "it saves the pulse for someone with 2 or 3 charges")
	run(6.5)
	c.cooldowns.W = 5.0
	c.cooldowns.E = 5.0
	check(c.kit.bot(ai, 1.0) and c.cooldowns.Q > 0.0, "and uses it as a normal shot on an uncharged enemy")
	fresh(Vector3(7, 0, 0), Vector3(7, 0, 2))
	ai._ability_delay = 0.0
	check(c.kit.bot(ai, 1.0) and c.cooldowns.W > 0.0, "the field goes on two enemies close together")
	fresh(Vector3(2, 0, 0), Vector3(5, 0, 1))
	ai._ability_delay = 0.0
	c.cooldowns.W = 5.0
	c.kit.charge(foe, 2)
	check(c.kit.bot(ai, 1.0) and c.cooldowns.E > 0.0, "the fan goes off")
	run(0.1)
	check(n(foe2) == 3, "with the charged one in front of the other (%d)" % n(foe2))
	check(c.abilities.Q.farm_kind() == "skillshot" and c.abilities.W.farm_kind() == "field" and c.abilities.E.farm_kind() == "cone", "bots farm with all three")
