extends KitSmokeBase
## Breach: his run-up, the door he carries, the charge through walls, their
## talents, what stops him, what clients are sent and what his bot does. Run
## from the project folder:
##   godot --headless --path . res://tests/breach_smoke.tscn


func _ready() -> void:
	stage("breach")
	check(c.kit is BreachKit, "his kit file is found")
	texts()
	test_momentum()
	test_charge_uses_it()
	test_door()
	test_shove()
	test_hull_breach()
	test_grab()
	test_walls()
	test_stopped()
	test_talents()
	test_bond()
	test_online()
	test_bot()
	done("Breach")


func fresh(f := PARKED, a := FAR, f2 := PARKED + Vector3(3, 0, 0)) -> void:
	c.kit._end_charge()
	c.kit._lose()
	Skillshot.live.clear()
	super.fresh(f, a, f2)


func walk(to: Vector3, seconds: float) -> void:
	c.order_move(to)
	run(seconds)


func test_momentum() -> void:
	fresh()
	walk(Vector3(30, 0, 0), 1.3)
	check(near(c.kit.momentum, 0.5, 0.05), "half momentum after half of 2.5 s (%.2f)" % c.kit.momentum)
	run(1.4)
	check(c.kit.momentum == 1.0 and c.kit.counter_text() == "100%", "full after 2.5 s")
	c.stop()
	run(0.5)
	check(c.kit.momentum == 0.0, "stopping loses it")
	walk(Vector3(30, 0, 0), 2.6)
	walk(c.global_position + Vector3(0, 0, 10), 0.4)
	check(c.kit.momentum < 0.2, "a sharp turn loses it (%.2f)" % c.kit.momentum)
	fresh()
	walk(Vector3(30, 0, 0), 2.0)
	walk(c.global_position + Vector3(20, 0, 5), 0.7)
	check(c.kit.momentum == 1.0, "a slight bend doesn't")
	c.apply_slow(0.3, 1.0)
	run(0.1)
	check(c.kit.momentum == 0.0, "a slow loses it")
	for what in ["stun", "root"]:
		fresh()
		walk(Vector3(30, 0, 0), 1.5)
		if what == "stun":
			c.apply_stun(0.3)
		else:
			c.apply_root(0.3)
		run(0.05)
		check(c.kit.momentum == 0.0, "a %s loses it" % what)


func test_charge_uses_it() -> void:
	fresh()
	var plain: AbilityData = c.abilities.Q
	check(near(plain.cast_range, 7.5, 0.01) and near(plain.damage, 70.0, 0.01), "a standing charge is the plain one")
	walk(Vector3(30, 0, 0), 2.6)
	check(near(c.abilities.Q.cast_range, 9.75, 0.01) and near(c.abilities.R.cast_range, 15.6, 0.01), "full momentum: 30% farther")
	var at := c.global_position
	put(foe, at + Vector3(9.5, 0, 0))
	c.cast("Q", at + Vector3(20, 0, 0))
	run(0.8)
	check(near(c.global_position.x - at.x, 9.75, 0.1), "he covers it (%.2f)" % (c.global_position.x - at.x))
	check(near(lost(foe), 143.0, 1.0) and foe.is_stunned(), "and hits 30%% harder (%.1f)" % lost(foe))
	check(c.kit.momentum < 0.4 and c.abilities.Q.damage < 80.0, "it is spent")


func shot(from: Vector3, way: Vector3) -> Skillshot:
	var a := AbilityData.new()
	a.key = "Q"
	a.damage = 100.0
	a.speed = 20.0
	a.width = 0.4
	a.cast_range = 14.0
	a.damage_type = "energy"
	var s := Skillshot.new()
	s.setup(foe, way, 100.0, 20.0, 14.0, 0.4, a)
	add_child(s)
	s.global_position = from + Vector3(0, 0.6, 0)
	s.set_process(false)
	return s


func fly(s: Skillshot, seconds := 0.7) -> void:
	var t := 0.0
	while t < seconds and is_instance_valid(s) and not s.is_queued_for_deletion():
		s._process(STEP)
		t += STEP


func test_door() -> void:
	fresh(Vector3(8, 0, 0))
	c.cast("E", Vector3(5, 0, 0))
	var d = c.kit.door
	check(d != null and near(d.full, 190.0), "the door takes 160 + 30%% NRG (%.1f)" % d.full)
	fly(shot(Vector3(8, 0, 0), Vector3.LEFT))
	check(lost(c) == 0.0 and near(d.soak, 90.0), "a shot from the front stops (%.1f left)" % d.soak)
	put(ally, Vector3(-3, 0, 0))
	fly(shot(Vector3(8, 0, 0.3), Vector3.LEFT))
	check(lost(ally) == 0.0 and lost(c) == 0.0, "for the ally behind him too, also the one that breaks it")
	check(c.kit.door == null and not c._recast_until.has("E"), "then it is spent")
	fly(shot(Vector3(8, 0, 0), Vector3.LEFT))
	check(lost(c) > 50.0, "and the next one hits")
	fresh()
	c.cast("E", Vector3(5, 0, 0))
	fly(shot(Vector3(-8, 0, 0), Vector3.RIGHT))
	check(lost(c) > 50.0, "a shot from behind goes through")
	fresh()
	c.cast("E", Vector3(5, 0, 0))
	fly(shot(Vector3(0.6, 0, -8), Vector3.BACK))
	check(lost(c) > 50.0, "so does one from the side")
	fresh(Vector3(1.2, 0, 0))
	c.cast("E", Vector3(5, 0, 0))
	c.take_damage(50.0, foe)
	check(lost(c) > 40.0, "a melee hit goes through")
	fresh()
	var pace := c.current_move_speed()
	c.cast("E", Vector3(5, 0, 0))
	check(near(c.current_move_speed() / pace, 0.85, 0.01), "15% slower while braced")
	walk(Vector3(-5, 0, 0), 0.5)
	check(near(c.rotation.y, PI / 2, 0.01) and c.global_position.x < -0.8, "he backs away behind it")
	check(c.kit.momentum == 0.0, "no momentum while braced")
	run(2.2)
	check(c.kit.door == null and near(c.current_move_speed() / pace, 1.0, 0.01), "it is gone after 2.5 s")
	# A basic attack in flight.
	foe.attack_range = 6.0
	foe.projectile_speed = 20.0
	fresh(Vector3(5, 0, 0))
	c.cast("E", Vector3(5, 0, 0))
	foe.order_attack(c)
	var soak: float = c.kit.door.full
	run(1.5)
	check(lost(c) == 0.0 and c.kit.door != null and c.kit.door.soak < soak, "basic attacks stop at it")
	foe.stop()


func test_shove() -> void:
	fresh(Vector3(3, 0, 0), FAR, Vector3(-1.5, 0, 0))
	c.cast("E", Vector3(5, 0, 0))
	run(0.3)
	check(c.cast("E", Vector3(5, 0, 0)), "a second press shoves")
	check(near(lost(foe), 80.0) and lost(foe2) == 0.0, "50 + 30%% NRG in front, nothing behind (%.1f)" % lost(foe))
	check(c.kit.door == null and not c.can_cast("E"), "and that ends it")
	fresh(Vector3(4.5, 0, 0))
	c.cast("E", Vector3(5, 0, 0))
	c.cast("E", Vector3(5, 0, 0))
	check(lost(foe) == 0.0, "it reaches 2 m past the door")


func test_hull_breach() -> void:
	fresh(Vector3(12, 0, 2))
	c.cast("R", Vector3(20, 0, 0))
	run(0.3)
	check(c.global_position.x < 0.01 and c.kit.move_locked(), "0.4 s of wind-up")
	run(0.3)
	check(c.dashing, "then he goes")
	run(0.6)
	check(near(c.global_position.x, 12.0, 0.2), "12 m (%.2f)" % c.global_position.x)
	check(near(lost(foe), 230.0, 1.0) and foe.is_stunned() and foe.stun_time <= 1.0, "180 + 50%% NRG and a stun at the end (%.1f)" % lost(foe))


func test_grab() -> void:
	fresh(Vector3(4, 0, 0), FAR, Vector3(8, 0, 0))
	c.cast("R", Vector3(20, 0, 0))
	run(0.62)
	check(foe.carry != null and foe.carry.host == c, "the first enemy Voyager is grabbed")
	check(not foe.cast("Q", Vector3.ZERO), "and can't act")
	run(0.1)
	check(near(Game.flat_dist(foe.global_position, c.global_position), 1.2, 0.5), "carried on the ram")
	check(foe2.carry == null, "only the first")
	run(0.6)
	check(foe.carry == null and foe.global_position.x > 11.5 and foe.is_stunned() and near(lost(foe), 230.0, 1.0), "let go at the end, hit and stunned (%.1f)" % foe.global_position.x)
	fresh(Vector3(4, 0, 0))
	c.cast("R", Vector3(20, 0, 0))
	run(0.65)
	c.die(foe2)
	run(0.1)
	check(foe.carry == null and foe.global_position.x < 11.0 and lost(foe) == 0.0, "he falls on the way: they are let go unhurt")


## A wall across the lane at x, `thick` deep.
func wall(x: float, thick: float) -> void:
	var block: Array[PackedVector2Array] = [PackedVector2Array([Vector2(x, -6), Vector2(x + thick, -6), Vector2(x + thick, 6), Vector2(x, 6)])]
	Game.walls = LaneWalls.new(PackedVector4Array(), 0.1, PackedVector3Array(), 58.0, block)
	Game.invalidate_walk_obstacles()


func test_walls() -> void:
	var before = Game.walls
	wall(6.0, 2.5)
	fresh(Vector3(3, 0, 0))
	c.cast("R", Vector3(20, 0, 0))
	run(1.2)
	check(near(c.global_position.x, 12.0, 0.3) and foe.global_position.x > 11.0, "both go through a wall 2.5 m thick (%.1f)" % c.global_position.x)
	wall(10.5, 2.5)
	fresh()
	c.cast("R", Vector3(20, 0, 0))
	run(1.2)
	check(c.global_position.x > 13.0 and c.global_position.x < 14.0, "one that would end inside it takes him out the far side (%.1f)" % c.global_position.x)
	wall(6.0, 4.0)
	fresh(Vector3(3, 0, 0))
	c.cast("R", Vector3(20, 0, 0))
	run(1.2)
	check(c.global_position.x < 6.0 and c.global_position.x > 4.5, "a wall 4 m thick stops him (%.1f)" % c.global_position.x)
	check(lost(foe) > 200.0 and foe.is_stunned() and foe.global_position.x < 6.1, "and the blast goes off there")
	Game.walls = before
	Game.invalidate_walk_obstacles()
	var tower := Tower.new()
	tower.team = Game.TEAM_RED
	add_child(tower)
	tower.set_process(false)
	tower.global_position = Vector3(7, 0, 0)
	Game.invalidate_walk_obstacles()
	fresh()
	c.cast("R", Vector3(20, 0, 0))
	run(1.2)
	check(c.global_position.x < 7.0 and c.global_position.x > 3.5, "a tower stops him (%.1f)" % c.global_position.x)
	Game.units.erase(tower)
	tower.free()
	Game.invalidate_walk_obstacles()
	c.global_position = Vector3(Game.map_half.x - 4.0, 0, 0)
	c.kit._was = Vector3.INF
	c.cooldowns.R = 0.0
	c.cast("R", Vector3(Game.map_half.x + 20.0, 0, 0))
	run(1.2)
	check(c.global_position.x <= Game.map_half.x and c.global_position.x > Game.map_half.x - 2.0, "so does the edge of the map")


func test_stopped() -> void:
	fresh(Vector3(4, 0, 0))
	c.cast("R", Vector3(20, 0, 0))
	run(0.2)
	c.apply_stun(0.3)
	run(1.0)
	check(c.global_position.x < 0.1 and lost(foe) == 0.0 and not c.kit.move_locked(), "a stun in the wind-up stops Hull Breach")
	fresh(Vector3(4, 0, 0))
	c.cast("R", Vector3(20, 0, 0))
	run(0.65)
	c.knock_to(Vector3(0, 0, 3), 15.0)
	run(0.5)
	check(foe.carry == null and lost(foe) == 0.0 and not c.dashing, "a shove on the way ends it and frees who he holds")
	fresh()
	c.cast("E", Vector3(5, 0, 0))
	c.apply_stun(0.5)
	run(0.1)
	fly(shot(Vector3(8, 0, 0), Vector3.LEFT))
	check(lost(c) == 0.0 and c.kit.door != null, "the door stands while he is stunned")
	check(not c.cast("E", Vector3(5, 0, 0)), "but he can't shove it")
	c.die(foe)
	run(0.1)
	check(c.kit.door == null, "it falls with him")


func test_talents() -> void:
	talent(10, 0)
	check(c.abilities.Q.charges == 2, "Double Breach: 2 charges")
	fresh()
	walk(Vector3(30, 0, 0), 2.6)
	var had: int = c.charges.Q
	check(had == 2 and near(c.abilities.Q.cast_range, 9.75, 0.01), "momentum doesn't touch the charges (%d)" % had)
	talent(10, 1)
	check(near(c.abilities.Q.radius, 2.4, 0.01), "Wide Charge: 0.8 m wider")
	talent(15, 0)
	fresh(Vector3(2.4, 0, 0))
	c.cast("W", Vector3.ZERO)
	run(0.5)
	check(foe.global_position.x < 2.0, "Implosion pulls in (%.1f)" % foe.global_position.x)
	talent(15, 1)
	fresh(Vector3(2, 0, 0))
	c.cast("W", Vector3.ZERO)
	run(0.1)
	check(foe.silence_time > 1.0, "Concussive Wave silences")
	talent(20, 0)
	fresh()
	var pace := c.current_move_speed()
	c.cast("E", Vector3(5, 0, 0))
	check(near(c.current_move_speed() / pace, 1.0, 0.01), "Momentum Plating: no slower")
	walk(Vector3(30, 0, 0), 1.5)
	check(c.kit.momentum > 0.5, "and momentum builds while braced")
	talent(20, 1)
	fresh()
	c.cast("E", Vector3(5, 0, 0))
	check(near(c.kit.door.full, 270.0) and near(c.cooldowns.E, 11.0, 0.1), "Siege Plating: 80 more, 4 s sooner (%.1f)" % c.kit.door.full)
	talent(25, 0)
	fresh(Vector3(4, 0, 0))
	c.cast("R", Vector3(20, 0, 0))
	run(1.2)
	foe.hp = 1.0
	foe.take_damage(500.0, c)
	check(c.cooldowns.R <= 0.0, "Full Breach: a takedown resets Hull Breach (%.1f)" % c.cooldowns.R)
	talent(25, 1)
	fresh(Vector3(12, 0, 4.6))
	c.cast("R", Vector3(20, 0, 0))
	run(1.2)
	check(lost(foe) > 200.0, "Shrapnel: 1.5 m wider")
	foe.hp = 1000.0
	foe.heal(100.0, foe)
	check(near(foe.hp, 1050.0, 1.0), "and healing cut by half (%.1f)" % (foe.hp - 1000.0))
	talent(0, 0)


func test_bond() -> void:
	check(c.abilities.Q.display_name == "Breaching Charge" and c.abilities.Q.stun_duration > 0.0, "Crack and Go still finds Breaching Charge")


func test_online() -> void:
	fresh()
	walk(Vector3(30, 0, 0), 1.4)
	var state: Dictionary = c.kit.public_state(Game.TEAM_RED, id_of)
	check(int(state.m) == c.kit.shown and c.kit.shown > 0, "enemies are told how far the glow has built")
	var far := voyager("breach", Game.TEAM_BLUE, FAR)
	for k in far.ability_order:
		far.ranks[k] = 1
		far._refresh_ability(k)
	far.kit.apply_public(state, unit_of)
	check(near(far.abilities.Q.cast_range, c.abilities.Q.cast_range, 0.01), "his own client aims as far as he charges")
	far.kit.apply_public({}, unit_of)
	check(near(far.abilities.Q.cast_range, 7.5, 0.01), "and back")
	far.free()
	fresh()
	c.cast("E", Vector3(5, 0, 0))
	run(0.1)
	var seen := mirrored(Game.TEAM_RED)
	check(seen.size() == 1 and seen[0] is BreachKit.Door and seen[0].dir.x > 0.99, "a client sees the door")
	check(seen[0].stops_shot(Vector3(5, 0, 0), Vector3(1.2, 0, 0), 50.0, false) and c.kit.door.soak == c.kit.door.full, "and stops the picture of a shot at it")
	fly(shot(Vector3(8, 0, 0), Vector3.LEFT))
	seen = mirrored(Game.TEAM_RED)
	check(float(seen[0].info.hp) < 0.6, "and how much is left of it")
	unmirror()


func test_bot() -> void:
	var ai := bot_for(c, foe)
	fresh(Vector3(9, 0, 0))
	check(c.kit.bot_keeps(ai, "Q"), "the bot keeps Breaching Charge until it has a run-up")
	check(c.kit._bot_run_up(ai, 1.0) and c.move_target != null, "and walks at them from far out")
	c.kit._set_momentum(0.7)
	check(not c.kit.bot_keeps(ai, "Q"), "at 60% it charges")
	c.kit._set_momentum(0.0)
	ai.enemy = null
	check(c.kit.bot_keeps(ai, "Q") == false, "it can be asked with nobody to fight")
	ai.enemy = foe
	fresh(Vector3(6, 0, 0))
	check(not c.kit._bot_breach(ai, 1.0), "no Hull Breach with no friends near the end")
	put(ally, Vector3(11, 0, 3))
	check(c.kit._bot_breach(ai, 1.0), "but into its own team")
	fresh(Vector3(6, 0, 0))
	check(not c.kit._bot_brace(ai), "no door for nobody")
	foe.attack_target = c
	check(c.kit._bot_brace(ai) and c.kit.door.dir.x > 0.9, "it braces toward who shoots at it")
	foe.attack_target = null
	put(foe, Vector3(3, 0, 0))
	check(not c.kit.bot_urgent(ai), "it keeps a good door")
	c.kit.door.soak = 20.0
	check(c.kit.bot_urgent(ai) and lost(foe) > 0.0, "and shoves one that is nearly gone")
	ai.free()
