extends KitSmokeBase
## Bulkhead: Seal Off's guard against dashes, pulls and pushes, the wide door
## of Decompression, their talents, what stops them, what clients are sent and
## what his bot does. Run from the project folder:
##   godot --headless --path . res://tests/bulkhead_smoke.tscn


func _ready() -> void:
	stage("bulkhead")
	check(c.kit is BulkheadKit, "his kit file is found")
	texts()
	test_seal()
	test_seal_guard()
	test_door_stands()
	test_door_shots()
	test_door_dashes()
	test_slide()
	test_open()
	test_stopped()
	test_talents()
	test_online()
	test_bot()
	done("Bulkhead")


func shot(by: Champion, from: Vector3, way: Vector3) -> void:
	var a := AbilityData.new()
	a.key = "Q"
	a.damage_type = "energy"
	var s := Skillshot.new()
	s.setup(by, way, 100.0, 20.0, 14.0, 0.4, a)
	add_child(s)
	s.global_position = from + Vector3(0, 0.6, 0)
	s.set_process(false)
	var t := 0.0
	while t < 0.7 and is_instance_valid(s) and not s.is_queued_for_deletion():
		s._process(STEP)
		t += STEP


func test_seal() -> void:
	fresh(PARKED, Vector3(5, 0, 0))
	c.cast("W", Vector3(5, 0, 0))
	check(near(ally.shield, 105.0) and c.shield < 60.0, "Seal Off shields the ally for 70 + 35%% NRG (%.1f)" % ally.shield)
	run(3.9)
	check(ally.shield > 0.0 and KitZone.active.size() == 1, "for 4 s")
	run(0.2)
	check(ally.shield <= 0.0, "then it is over")
	fresh()
	c.cast("W", Vector3.ZERO)
	check(c.shield >= 105.0, "or himself")


func test_seal_guard() -> void:
	fresh(Vector3(8, 0, 0), Vector3(4, 0, 0))
	c.cast("W", Vector3(4, 0, 0))
	foe.start_dash(Vector3(2, 0, 0), 18.0)
	run(0.5)
	check(foe.global_position.x > 4.9 and not foe.dashing, "an enemy dash into them stops (%.1f)" % foe.global_position.x)
	check(near(foe.slow_pct, 0.4, 0.01) and foe.slow_time > 0.4, "and the enemy is slowed by 40%")
	check(ally.shield > 0.0, "the shield stays")
	foe.start_dash(Vector3(2, 0, 0), 18.0)
	run(0.5)
	check(foe.global_position.x < 2.2, "the second dash goes through")
	fresh(Vector3(8, 0, 0), Vector3(4, 0, 0))
	c.cast("W", Vector3(4, 0, 0))
	ally.knock_to(Vector3(9, 0, 0), 15.0)
	run(0.4)
	check(near(ally.global_position.x, 4.0, 0.01), "a pull is stopped")
	ally.knock_to(Vector3(9, 0, 0), 15.0)
	run(0.5)
	check(ally.global_position.x > 8.0, "the next one works")
	fresh(Vector3(8, 0, 0), Vector3(4, 0, 0))
	c.cast("W", Vector3(4, 0, 0))
	check(Carry.walk(ally, foe, PackedVector3Array([Vector3(4, 0, 0), Vector3(9, 0, 0)]), 0.5) == null, "being carried off too")
	fresh(Vector3(8, 0, 0), Vector3(4, 0, 0))
	c.cast("W", Vector3(4, 0, 0))
	ally.knock_to(Vector3(2, 0, 0), 15.0, 1.0, false)
	run(0.4)
	check(near(ally.global_position.x, 2.0, 0.1) and KitZone.active[0].info.n == 1, "a friend can still move them")
	foe.start_dash(Vector3(12, 0, 0), 18.0)
	run(0.3)
	check(foe.global_position.x > 11.0, "a dash away from them isn't stopped")


func test_door_stands() -> void:
	fresh(Vector3(3, 0, 1), Vector3(3, 0, -1), Vector3(3, 0, 6))
	c.cast("R", Vector3(10, 0, 0))
	run(0.1)
	foe.order_move(Vector3(-5, 0, 1))
	ally.order_move(Vector3(-5, 0, -1))
	foe2.order_move(Vector3(-5, 0, 6))
	run(1.8)
	check(foe.global_position.x > 0.5, "an enemy walks into the door (%.1f)" % foe.global_position.x)
	check(ally.global_position.x < -1.0, "a friend walks through (%.1f)" % ally.global_position.x)
	check(foe2.global_position.x < -1.0, "round the end there is a way (%.1f)" % foe2.global_position.x)
	run(1.3)
	check(c.kit.door == null and not c._recast_until.has("R"), "it stands for 3 s")
	run(0.8)
	check(foe.global_position.x < 0.3, "then the way is open")
	fresh(Vector3(0.3, 0, 2))
	c.cast("R", Vector3(10, 0, 0))
	run(0.1)
	check(near(foe.global_position.x, 0.3 + foe.radius, 0.05), "someone in the way ends up on the nearer side")
	c.order_attack(foe)
	run(0.5)
	check(lost(foe) == 0.0, "he can't attack as a door")
	fresh(Vector3(2, 0, 0))
	c.take_damage(100.0, foe)
	var plain := lost(c)
	c.cast("R", Vector3(10, 0, 0))
	c.take_damage(100.0, foe)
	check(near((lost(c) - plain) / plain, 0.7, 0.01), "30%% less damage (%.2f)" % ((lost(c) - plain) / plain))


func test_door_shots() -> void:
	fresh(Vector3(6, 0, 2), Vector3(-3, 0, 2))
	c.cast("R", Vector3(10, 0, 0))
	run(0.05)
	shot(foe, Vector3(6, 0, 2), Vector3.LEFT)
	check(lost(ally) == 0.0, "an enemy shot stops at it")
	shot(ally, Vector3(-3, 0, 2), Vector3.RIGHT)
	check(lost(foe) > 50.0, "a friend's goes through")
	put(ally, Vector3(-3, 0, 5))
	shot(foe, Vector3(6, 0, 5), Vector3.LEFT)
	check(lost(ally) > 50.0, "past the end it flies on")
	shot(foe, Vector3(6, 0, 0), Vector3.LEFT)
	check(lost(c) > 20.0, "one at him hits him")


func test_door_dashes() -> void:
	fresh(Vector3(4, 0, 2), Vector3(4, 0, -2))
	c.cast("R", Vector3(10, 0, 0))
	run(0.05)
	foe.start_dash(Vector3(-4, 0, 2), 18.0)
	ally.start_dash(Vector3(-4, 0, -2), 18.0)
	run(0.6)
	check(foe.global_position.x > 0.5, "an enemy dash stops at it (%.1f)" % foe.global_position.x)
	check(ally.global_position.x < -3.5, "a friend's doesn't")
	foe.global_position = Vector3(-4, 0, 2)
	run(0.1)
	check(foe.global_position.x < -3.5, "a blink goes past it")


func test_slide() -> void:
	fresh(Vector3(1.2, 0, 2))
	var pace := c.current_move_speed()
	c.cast("R", Vector3(10, 0, 0))
	c.order_move(Vector3(8, 0, 8))
	run(1.0)
	check(near(c.global_position.x, pace * 0.6, 0.15) and absf(c.global_position.z) < 0.01, "he slides straight ahead at 60%% speed (%.2f, %.2f)" % [c.global_position.x, c.global_position.z])
	check(foe.global_position.x > c.global_position.x + 0.5, "and pushes who is in the way ahead of him")
	c.order_move(Vector3(-8, 0, 0))
	run(0.5)
	check(near(c.global_position.x, pace * 0.3, 0.15) and near(c.rotation.y, PI / 2, 0.01), "and back, still facing them")


func test_open() -> void:
	fresh(Vector3(2, 0, 2), FAR, Vector3(-2, 0, 0))
	c.cast("R", Vector3(10, 0, 0))
	run(0.5)
	check(c.cast("R", Vector3(10, 0, 0)), "a second press opens it")
	check(near(lost(foe), 180.0) and lost(foe2) == 0.0, "130 + 50%% NRG in front only (%.1f)" % lost(foe))
	run(0.5)
	check(near(foe.global_position.x, 5.0, 0.1) and not foe.is_stunned(), "pushed 3 m (%.1f)" % foe.global_position.x)
	check(c.kit.door == null and not c.is_rooted() and not c.can_cast("R"), "and he is himself again")


func test_stopped() -> void:
	fresh(Vector3(3, 0, 0))
	c.cast("R", Vector3(10, 0, 0))
	run(0.2)
	c.apply_stun(0.5)
	c.order_move(Vector3(8, 0, 0))
	run(0.3)
	check(c.kit.shut() and c.global_position.x < 0.01, "a stunned door still stands, but doesn't slide")
	check(not c.cast("R", Vector3(10, 0, 0)), "nor open")
	c.die(foe)
	run(0.1)
	check(c.kit.door == null, "it falls with him")
	fresh(Vector3(8, 0, 0), Vector3(4, 0, 0))
	c.cast("W", Vector3(4, 0, 0))
	c.apply_stun(1.0)
	c.die(foe)
	foe.start_dash(Vector3(2, 0, 0), 18.0)
	run(0.5)
	check(foe.global_position.x > 4.9, "a seal outlasts him")
	fresh(Vector3(8, 0, 0), Vector3(4, 0, 0))
	c.cast("W", Vector3(4, 0, 0))
	ally.die(foe)
	foe.start_dash(Vector3(2, 0, 0), 18.0)
	run(0.5)
	check(foe.global_position.x < 2.1, "but not the one it is on")


func test_talents() -> void:
	talent(10, 0)
	fresh(Vector3(1.5, 0, 0))
	c.cast("Q", Vector3(3, 0, 0))
	run(0.1)
	check(foe.is_stunned(), "Pressure Door stuns")
	talent(10, 1)
	check(c.abilities.Q.charges == 2, "Swing Door: 2 charges")
	talent(15, 0)
	fresh(Vector3(8, 0, 0), Vector3(4, 0, 0))
	c.cast("W", Vector3(4, 0, 0))
	for i in 2:
		ally.knock_to(Vector3(9, 0, 0), 15.0)
		run(0.4)
	check(near(ally.global_position.x, 4.0, 0.01), "Hard Seal stops two")
	fresh(PARKED, Vector3(4, 0, 0))
	c.cast("W", Vector3(4, 0, 0))
	run(4.9)
	check(ally.shield > 0.0, "and lasts 5 s")
	talent(15, 1)
	fresh(PARKED, Vector3(4, 0, 0))
	ally.apply_stun(2.0)
	ally.apply_slow(0.5, 2.0)
	c.cast("W", Vector3(4, 0, 0))
	check(not ally.is_stunned() and not ally.is_slowed(), "Clean Seal cleanses")
	talent(20, 0)
	check(c.abilities.E.stun_duration > 0.9, "Quarantine stuns")
	talent(20, 1)
	check(near(c.abilities.E.radius, 3.6, 0.01) and near(c.abilities.E.cast_range, 9.0, 0.01), "Wide Pressure Leak")
	talent(25, 0)
	fresh()
	c.cast("R", Vector3(10, 0, 0))
	check(near(c.kit.door.radius, 5.0, 0.01) and near(c.kit.door.total, 4.0, 0.01), "Bulkhead Protocol: 10 m wide, 4 s")
	talent(25, 1)
	fresh(Vector3(2, 0, 2))
	c.cast("R", Vector3(10, 0, 0))
	run(0.1)
	c.cast("R", Vector3(10, 0, 0))
	run(0.4)
	check(foe.is_stunned() and foe.global_position.x > 4.5, "Blast Seal stuns, and still pushes")
	talent(0, 0)


func test_online() -> void:
	fresh(Vector3(6, 0, 0), Vector3(4, 0, 0))
	c.cast("W", Vector3(4, 0, 0))
	c.cast("R", Vector3(10, 0, 0))
	run(0.1)
	var seen := mirrored(Game.TEAM_RED)
	check(seen.size() == 2, "a client sees the seal and the door")
	for z in seen:
		if z is BulkheadKit.Door:
			check(near(z.radius, 3.5, 0.01) and z.dir.x > 0.99 and z.stops_shot(Vector3(1, 0, 2), Vector3(-1, 0, 2), 10.0, true), "and stops the picture of a shot at it")
		else:
			check(z is BulkheadKit.Seal and int(z.info.n) == 1 and z.host == ally, "and who is sealed")
	var state: Dictionary = c.kit.public_state(Game.TEAM_RED, id_of)
	var far := voyager("bulkhead", Game.TEAM_BLUE, FAR)
	far.kit.apply_public(state, unit_of)
	check(far.is_rooted() and not far.kit.can_attack(foe), "his own client knows he is a door")
	far.kit.apply_public({}, unit_of)
	check(not far.is_rooted(), "and when he isn't")
	far.free()
	unmirror()


func test_bot() -> void:
	var ai := bot_for(c, foe)
	fresh(Vector3(9, 0, 0), Vector3(4, 0, 0))
	for k in foe.ability_order:
		foe.ranks[k] = 1
	foe.abilities.Q = load("res://data/breach.tres").abilities[0]
	check(c.kit.bot_support(ai) and KitZone.active.size() == 1 and KitZone.active[0].host == ally, "the bot seals an ally near an enemy with a dash ready")
	fresh(PARKED, Vector3(4, 0, 0))
	check(not c.kit.bot_support(ai), "not with nobody around")
	fresh(Vector3(4, 0, 1), Vector3(-3, 0, 0), Vector3(5, 0, -1))
	check(not c.kit._bot_shut(ai), "no door while its friends are fine")
	var third := voyager("rivet", Game.TEAM_BLUE, Vector3(-4, 0, 1))
	ally.hp = ally.max_hp * 0.4
	put(foe2, PARKED)
	check(not c.kit._bot_shut(ai), "nor for one hurt friend against one enemy")
	put(foe2, Vector3(5, 0, -1))
	third.hp = third.max_hp * 0.4
	check(c.kit._bot_shut(ai) and c.kit.door.dir.x > 0.9, "a door between two hurt friends and the enemy")
	put(foe, Vector3(2, 0, 1))
	check(not c.kit.bot_urgent(ai), "it keeps it shut")
	run(2.7)
	put(foe, c.global_position + Vector3(1.5, 0, 1))
	check(c.kit.bot_urgent(ai) and lost(foe) > 0.0, "and throws it open at the end")
	third.free()
	ai.free()
