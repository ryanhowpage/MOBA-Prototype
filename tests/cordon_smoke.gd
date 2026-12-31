extends KitTestRig
## Cordon's kit: Drag Line's mark, Bastion Protocol's ring, their talents, what
## clients are sent and what his bot does. Run from the project folder:
##   godot --headless --path . res://tests/cordon_smoke.tscn


func _ready() -> void:
	begin("cordon")
	check(c.kit is CordonKit, "his kit file is found")
	check_texts()
	test_line()
	test_line_ends()
	test_ring()
	test_edge()
	test_talents()
	test_broken_off()
	test_online()
	test_bot()
	done()


## Drag Line on the foe at `at`.
func hook(at: Vector3) -> void:
	fresh(FAR, at)
	c.cast("Q", at)
	run(0.5)


func test_line() -> void:
	hook(Vector3(5, 0, 0))
	check(near(2000.0 - foe.hp, 90.0), "Drag Line deals 50 + 40%% NRG (%.1f)" % (2000.0 - foe.hp))
	check(zones("line").size() == 1 and near(zones("line")[0].global_position.x, 5.0, 0.05), "and marks the spot they stand on")
	check(foe.slow_time <= 0.0, "without slowing them yet")
	foe.global_position = Vector3(7.8, 0, 0)
	run(STEP * 2)
	check(zones("line").size() == 1 and not foe.knocked, "2.8 m away it still only watches")
	foe.global_position = Vector3(8.2, 0, 0)
	run(0.4)
	check(near(foe.global_position.x, 5.0, 0.15), "past 3 m they are yanked back to it (%.1f)" % foe.global_position.x)
	check(near(foe.slow_pct, 0.5, 0.01) and foe.slow_time > 0.0, "slowed by 50%")
	check(zones("line").is_empty(), "once")
	run(1.0)
	check(foe.slow_time <= 0.0, "the slow ends after 1 s")
	hook(Vector3(5, 0, 0))
	run(2.0)
	foe.global_position = Vector3(12, 0, 0)
	run(0.3)
	check(near(foe.global_position.x, 12.0, 0.1), "after 2 s they are free to go")
	fresh(FAR, Vector3(9.8, 0, 0))
	c.cast("Q", foe.global_position)
	run(0.8)
	check(foe.hp == 2000.0 and zones("line").is_empty(), "it reaches 8 m, not farther")
	fresh(FAR, Vector3(6, 0, 0))
	var m := minion(Game.TEAM_RED, Vector3(3, 0, 0))
	c.cast("Q", Vector3(6, 0, 0))
	run(0.5)
	check(m.hp < 3000.0 and foe.hp == 2000.0, "the first enemy in the way is the one it hooks")


func test_line_ends() -> void:
	hook(Vector3(5, 0, 0))
	foe.global_position = Vector3(13.5, 0, 0)
	run(0.2)
	check(near(foe.global_position.x, 13.5, 0.1) and zones("line").is_empty(), "a blink of more than 8 m breaks it")
	hook(Vector3(5, 0, 0))
	foe.global_position = Vector3(10, 0, 0)
	run(0.5)
	check(near(foe.global_position.x, 5.0, 0.15), "a shorter one doesn't")
	hook(Vector3(5, 0, 0))
	foe.start_dash(Vector3(10, 0, 0), 20.0)
	run(STEP * 12)
	check(foe.global_position.x > 8.2 and foe.dashing, "a dash runs to its end first")
	run(0.6)
	check(near(foe.global_position.x, 5.0, 0.15), "and then they are yanked back (%.1f)" % foe.global_position.x)
	hook(Vector3(5, 0, 0))
	foe.cc_immune_time = 3.0
	foe.global_position = Vector3(9, 0, 0)
	run(0.3)
	check(near(foe.global_position.x, 9.0, 0.1) and zones("line").is_empty(), "nobody immune to control is dragged")
	hook(Vector3(5, 0, 0))
	ready_again()
	foe.global_position = Vector3(6, 0, 0)
	c.cast("Q", foe.global_position)
	run(0.5)
	check(zones("line").size() == 1 and near(zones("line")[0].global_position.x, 6.0, 0.05), "a second line replaces the first")


func ring(at := Vector3(6, 0, 0)) -> bool:
	return c.cast("R", at)


func test_ring() -> void:
	fresh(Vector3(9, 0, 0))
	check(ring(Vector3(20, 0, 0)), "Bastion Protocol")
	run(STEP * 2)
	check(zones("ring").size() == 1 and near(zones("ring")[0].global_position.x, 6.0, 0.01), "drawn up to 6 m away")
	check(near(ally.shield, 190.0, 1.0), "an ally inside is shielded for 140 + 50%% NRG (%.0f)" % ally.shield)
	check(near(c.shield, 190.0, 1.0), "so is Cordon on the edge")
	ally.shield = 0.0
	ally.global_position = Vector3(20, 0, 0)
	run(0.2)
	ally.global_position = Vector3(9, 0, 0)
	run(0.2)
	check(ally.shield <= 0.0, "only the first time")
	run(4.4)
	check(zones("ring").size() == 1, "it stands for 5 s")
	run(0.4)
	check(zones("ring").is_empty(), "and then it is gone")
	fresh(Vector3(16, 0, 0))
	ring()
	run(2.0)
	check(ally.shield <= 0.0, "an ally outside gets nothing")
	ally.global_position = Vector3(10, 0, 0)
	run(STEP * 2)
	check(near(ally.shield, 190.0, 1.0), "until they walk in")


func test_edge() -> void:
	fresh(FAR, Vector3(8, 0, 0))
	ring()
	run(0.5)
	check(foe.stun_time <= 0.0 and foe.hp == 2000.0, "an enemy inside is left alone")
	foe.global_position = Vector3(12.3, 0, 0)
	run(STEP)
	check(near(foe.stun_time, 1.0, 0.05), "until they cross the edge: 1 s stun (%.2f)" % foe.stun_time)
	run(1.2)
	foe.global_position = Vector3(8, 0, 0)
	run(STEP)
	check(foe.stun_time <= 0.0, "once each")
	fresh(FAR, Vector3(14, 0, 0))
	ring()
	run(STEP * 2)
	foe.global_position = Vector3(11, 0, 0)
	run(STEP)
	check(foe.stun_time > 0.5, "in counts as much as out")
	fresh(FAR, Vector3(12.5, 0, -3))
	ring()
	run(STEP * 2)
	foe.global_position = Vector3(-0.5, 0, 0)
	run(STEP)
	check(foe.stun_time > 0.5, "so does a blink right through")
	fresh(FAR, Vector3(14, 0, 0))
	var m := minion(Game.TEAM_RED, Vector3(14, 0, 1))
	ring()
	run(STEP * 2)
	m.global_position = Vector3(10, 0, 1)
	run(STEP)
	check(m.stun_time <= 0.0, "minions walk through")
	fresh(FAR, Vector3(8, 0, 0))
	ring()
	run(STEP * 2)
	foe.global_position = Vector3(0, 0, 60)
	run(STEP)
	check(foe.stun_time <= 0.0, "a recall out of it is no crossing")
	ranks(3)
	fresh(FAR, Vector3(8, 0, 0))
	ring()
	run(STEP * 2)
	foe.global_position = Vector3(12.3, 0, 0)
	run(STEP)
	check(near(foe.stun_time, 1.5, 0.05) and near(c.shield, 350.0, 1.0), "rank 3: 1.5 s, and 300 + 50%% NRG (%.0f)" % c.shield)
	ranks(1)


func test_talents() -> void:
	talent(0)
	var cd: float = c.abilities.Q.cooldown
	talent(10, 0)
	fresh(FAR, Vector3(5, 0, 0))
	c.cast("Q", foe.global_position)
	run(0.35)
	check(foe.stun_time > 0.1 and zones("line").size() == 1, "Stun Line: the hook also stuns (%.2f)" % foe.stun_time)
	talent(10, 1)
	check(near(cd - c.abilities.Q.cooldown, 1.5, 0.01), "Long Line: 1.5 s sooner")
	fresh(FAR, Vector3(10.5, 0, 0))
	c.cast("Q", foe.global_position)
	run(0.9)
	check(foe.hp < 2000.0 and zones("line").size() == 1, "and 3 m farther")
	for pick in 2:
		talent(25, pick)
		fresh(Vector3(9, 0, 0))
		ally.apply_stun(2.0)
		ally.apply_slow(0.5, 2.0)
		ring()
		run(STEP * 2)
		var text: String = c.data.talents[3].options[pick].display_name
		if c.abilities.R.cleanses:
			check(ally.stun_time <= 0.0 and ally.slow_time <= 0.0, text + ": stuns and slows are gone")
		else:
			check(ally.stun_time > 0.0 and near(ally.shield, 310.0, 1.0), text + ": 120 more shield (%.0f)" % ally.shield)
	talent(0)


func test_broken_off() -> void:
	hook(Vector3(5, 0, 0))
	c.die(foe)
	foe.global_position = Vector3(8.5, 0, 0)
	run(0.5)
	check(near(foe.global_position.x, 5.0, 0.15), "the line holds after he dies")
	fresh(FAR, Vector3(5, 0, 0))
	c.cast("Q", foe.global_position)
	run(STEP * 2)
	c.apply_stun(1.0)
	run(0.5)
	check(zones("line").size() == 1, "stunned mid-flight, it still hooks")
	foe.die(c)
	run(STEP * 2)
	check(zones("line").is_empty(), "a dead target ends it")
	fresh(FAR, Vector3(8, 0, 0))
	ring()
	run(0.5)
	c.apply_stun(1.0)
	c.die(foe)
	run(0.2)
	foe.global_position = Vector3(12.5, 0, 0)
	run(STEP)
	check(foe.stun_time > 0.5, "the ring stands after he dies")
	fresh(FAR, Vector3(8, 0, 0))
	ring()
	run(0.3)
	foe.die(c)
	run(0.3)
	put(foe, Vector3(14, 0, 0))
	run(0.1)
	check(foe.stun_time <= 0.0, "coming back to life outside is no crossing")


func test_online() -> void:
	hook(Vector3(5, 0, 0))
	ring()
	run(STEP * 2)
	var seen := client_zones(Game.TEAM_RED)
	check(seen.size() == 2, "the other team sees the line and the ring")
	for z in seen:
		if z is CordonKit.Line:
			check(z.victim == foe and near(z.radius, 3.0, 0.01), "a client's line knows who it holds")
		else:
			check(near(z.radius, 6.0, 0.01) and near(z.global_position.x, 6.0, 0.05), "a client's ring lies as the server's does")
	foe.global_position = Vector3(9, 0, 0)
	for z in seen:
		z._process(0.1)
	check(near(foe.global_position.x, 9.0, 0.01), "and they do nothing by themselves")
	drop_client()


func test_bot() -> void:
	var ai := bot()
	fresh(FAR, Vector3(5, 0, 0))
	ai.enemy = foe
	check(c.kit.bot(ai, 1.0) and c.cooldowns.Q > 0.0, "the bot throws the line at an enemy Voyager in reach")
	run(0.5)
	foe.global_position = Vector3(7.5, 0, 0)
	check(c.kit.bot(ai, 1.0), "and stops chasing while it holds")
	fresh(FAR, Vector3(6, 0, 0))
	minion(Game.TEAM_RED, Vector3(3, 0, 0))
	check(not c.kit._bot_line(ai), "not into a minion standing in the way")
	fresh(Vector3(2, 0, 0), Vector3(6, 0, 0))
	check(not c.kit._bot_ring(ai), "the ring waits for a fight")
	for u in [c, ally]:
		u.hp = 1500.0
		u.note_assist(foe)
	foe.attack_target = ally
	check(c.kit._bot_ring(ai), "two allies under fire: it goes out")
	run(STEP)
	var z: KitZone = zones("ring")[0]
	check(z.holds(ally) and z.holds(c) and not z.holds(foe), "with them inside and the enemy outside")
	check(c.abilities.Q.farm_kind() == "skillshot", "it farms with Drag Line")
	ai.queue_free()
