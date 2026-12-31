extends KitCase
## Q.U.I.N.N.: who can see whom through Dust Cloud, its slow and talents, what
## clients are sent and when the bot drops it.
##   godot --headless --path . res://tests/rover_smoke.tscn


func _init() -> void:
	id = "rover"


func sees(team: int, u) -> bool:
	Game.vision.rebuild()
	return Game.can_see(team, u)


func dust(at := Vector3.ZERO) -> void:
	c.cast("W", at)
	c.cloud_exposed_until = 0.0
	run(0.05)


func tests() -> void:
	var v := Vision.new()
	add_child(v)
	Game.vision = v
	v.set_process(false)
	test_data()
	test_hides()
	test_inside()
	test_ends()
	test_talents()
	test_online()
	test_bot()
	Game.vision = null


func test_data() -> void:
	var a: AbilityData = c.abilities.W
	check(near(a.duration, 3.0, 0.01) and near(a.at_rank(4).duration, 4.5, 0.01) and near(a.slow_pct, 0.2, 0.001) and near(a.at_rank(4).cooldown, 11.0), "3 to 4.5 s, 20% slow, 11 s at rank 4")
	check(not "{" in AbilityText.effect(a, 1) and "4 m" in AbilityText.effect(a, 1), "the tooltip has its numbers")


func test_hides() -> void:
	fresh(Vector3(1, 0, 1), Vector3(7, 0, 0))
	check(sees(Game.TEAM_RED, c) and sees(Game.TEAM_RED, ally), "in the open the enemy sees both")
	dust()
	check(not sees(Game.TEAM_RED, c) and not sees(Game.TEAM_RED, ally), "in the dust neither can be seen from 7 m")
	check(Game.vision.point_seen(Game.TEAM_RED, Vector2(0, 0)), "but the cloud itself can")
	c.expose_from_cloud()
	check(sees(Game.TEAM_RED, c) and not sees(Game.TEAM_RED, ally), "attacking or casting shows that one")
	run(1.1)
	check(not sees(Game.TEAM_RED, c), "for 1 s")
	fresh(Vector3(9, 0, 0), Vector3(0, 0, 0.5))
	c.global_position = Vector3(5.5, 0, 0)
	c.cast("W", Vector3(0, 0, 0))
	run(0.05)
	check(not sees(Game.TEAM_BLUE, foe), "an enemy in it is hidden from his own team too")


func test_inside() -> void:
	fresh(Vector3(9, 0, 0), Vector3(3, 0, 0), Vector3(9, 0, 1))
	dust()
	check(near(foe.effective_sight(), 4.0, 0.01) and near(c.effective_sight(), 4.0, 0.01), "everyone inside sees 4 m")
	check(ally.effective_sight() > 6.0 and foe2.effective_sight() > 6.0, "nobody else is dimmed")
	check(sees(Game.TEAM_RED, c) and sees(Game.TEAM_BLUE, foe), "two in the dust 3 m apart see each other")
	c.global_position = Vector3(-3, 0, 0)
	run(0.05)
	check(not sees(Game.TEAM_RED, c), "6 m apart they don't")
	run(0.6)
	check(near(foe.slow_pct, 0.2, 0.01) and foe.slow_time > 0.0 and c.slow_time <= 0.0, "enemies are slowed by 20%, he isn't")


func test_ends() -> void:
	fresh(Vector3(1, 0, 1), Vector3(7, 0, 0))
	dust()
	run(3.3)
	check(sees(Game.TEAM_RED, ally) and ally.effective_sight() > 6.0 and VisionDome.veils.all(func(z): return z.is_queued_for_deletion()), "after 3 s everyone shows and sees again")
	fresh(Vector3(1, 0, 1), Vector3(7, 0, 0))
	dust()
	c.die(foe)
	run(0.1)
	check(not sees(Game.TEAM_RED, ally), "the dust hangs on when he dies")
	run(3.1)
	c.revive_now()
	fresh()
	c.apply_stun(1.0)
	check(not c.cast("W", Vector3.ZERO), "a stun stops the cast")


func test_talents() -> void:
	talent(15, 0)
	fresh(FAR, Vector3(3, 0, 0))
	dust()
	run(0.6)
	check(near(foe.slow_pct, 0.35, 0.01), "Choking Dust slows by 35%")
	talent(15, 1)
	fresh(Vector3(4.8, 0, 0), Vector3(9, 0, 0))
	dust()
	check(not sees(Game.TEAM_RED, ally), "Big Cloud hides someone 4.8 m out")
	talent(0, 0)


func test_online() -> void:
	fresh(Vector3(1, 0, 1), Vector3(7, 0, 0))
	dust()
	var rows := KitZone.rows(Game.TEAM_RED, id_of)
	check(rows.size() == 1, "the enemy is told there is dust")
	KitZone.apply_rows(rows, self, unit_of)
	var copies := KitZone.active.filter(func(z): return z.visual_only)
	check(copies.size() == 1 and copies[0] is RoverKit.Dust and near(copies[0].radius, 4.0, 0.01), "a client builds it")
	var cap := foe2.sight_cap_time
	foe2.global_position = Vector3.ZERO
	copies[0]._process(0.1)
	check(foe2.sight_cap_time == cap, "and it does nothing by itself")
	KitZone.apply_rows({}, self, unit_of)


func test_bot() -> void:
	var ai := bot()
	fresh(Vector3(4, 0, 0), Vector3(9, 0, 0))
	ally.hp = 0.3 * ally.max_hp
	ally.velocity = Vector3(-3, 0, 0)
	Game.vision.rebuild()
	ai.enemy = foe
	check(c.kit.bot(ai, 1.0) and c.cooldowns.W > 0.0 and c.cooldowns.E <= 0.0, "the bot hides a hurt ally who runs")
	fresh(FAR, Vector3(5, 0, 0))
	Game.vision.rebuild()
	ai.enemy = foe
	check(c.kit.bot(ai, 1.0) and c.cooldowns.W > 0.0 and c.cooldowns.E > 0.0, "and himself as he throws Winch Line")
