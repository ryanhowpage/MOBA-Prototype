extends KitTestRig
## Kite's kit: Drone Volley's drones, Boost Pack's line, their talents, what
## clients are sent and what her bot does. Run from the project folder:
##   godot --headless --path . res://tests/kite_smoke.tscn


func _ready() -> void:
	begin("kite")
	check(c.kit is KiteKit, "her kit file is found")
	check_texts()
	test_volley()
	test_recall()
	test_boost()
	test_talents()
	test_broken_off()
	test_online()
	test_bot()
	done()


func out() -> Array:
	return c.kit.hovering()


func test_volley() -> void:
	fresh(FAR, Vector3(6, 0, 0))
	check(c.cast("Q", Vector3(9, 0, 0)), "Drone Volley")
	run(0.4)
	check(near(2000.0 - foe.hp, 145.0), "it deals 65 + 80%% KIN (%.1f)" % (2000.0 - foe.hp))
	check(out().size() == 1 and near(out()[0].global_position.x, 6.0, 0.1), "the drone stays where it hit")
	run(0.3)
	check(near(foe.slow_pct, 0.25, 0.001), "and slows by 25% there")
	foe.global_position = Vector3(6, 0, 3)
	run(0.5)
	check(foe.slow_time <= 0.0, "not 3 m away")
	run(3.7)
	check(out().size() == 1, "it hovers for 5 s")
	run(0.6)
	check(out().is_empty(), "and is gone after that")
	check(near(2000.0 - foe.hp, 145.0), "hovering deals no damage")
	fresh()
	c.cast("Q", Vector3(20, 0, 0))
	run(0.6)
	check(out().size() == 1 and near(out()[0].global_position.x, 9.0, 0.5), "with nothing in the way it stops 9 m out")
	ready_again()
	c.cast("Q", Vector3(0, 0, 20))
	run(0.6)
	check(out().size() == 2, "two drones stay out")
	ready_again()
	c.cast("Q", Vector3(-20, 0, 0))
	run(0.3)
	check(out().size() == 1 and zones("drone").size() == 2, "a third calls the oldest home")
	run(0.6)
	check(out().size() == 2 and zones("drone").size() == 2, "so two are out again")


func test_recall() -> void:
	fresh(FAR, Vector3(4, 0, 0.2))
	c.cast("Q", Vector3(0, 0, 20))
	run(0.5)
	check(not c.can_cast("Q"), "it can't be called back the moment it stops")
	run(0.6)
	c.global_position = Vector3(8, 0, -8)
	foe.global_position = Vector3(4, 0, 0.5)
	check(c.can_cast("Q") and c.cast("Q", Vector3.ZERO), "pressing Q again calls it back, on cooldown")
	run(1.2)
	check(near(2000.0 - foe.hp, 58.0), "it hits an enemy on the way for 40%% (%.1f)" % (2000.0 - foe.hp))
	check(zones("drone").is_empty(), "and is gone once it reaches her")
	check(not c.can_cast("Q") and c.cooldowns.Q > 0.0, "with nothing out there is nothing to call")
	fresh()
	c.cast("Q", Vector3(9, 0, 0))
	run(1.0)
	c.cooldowns.Q = 0.0
	run(STEP)
	c.cast("Q", Vector3(0, 0, 9))
	run(0.6)
	check(out().size() == 2, "when a new volley is ready, Q fires that")


func test_boost() -> void:
	fresh(Vector3(5, 0, 0.5), Vector3(5, 0, -1.0))
	check(c.cast("W", Vector3(20, 0, 0)), "Boost Pack")
	run(0.2)
	check(zones("thrust").size() == 1 and near(zones("thrust")[0].length(), 9.0, 0.05), "a line 9 m long")
	check(near(c.current_haste_move_pct(), 0.45 + 0.2, 0.21) and near(ally.current_haste_move_pct(), 0.45, 0.01), "she and her ally on it are 45% faster")
	check(near(c.current_haste_attack_pct() if c.has_method("current_haste_attack_pct") else _attack_haste(c), 0.15, 0.01) and _attack_haste(ally) <= 0.0, "only she attacks faster")
	check(foe.haste_time <= 0.0, "enemies get nothing from it")
	run(0.5)
	check(out().size() == 1 and near(out()[0].global_position.x, 9.0, 0.1), "with no drone out, a new one flew ahead")
	ally.global_position = Vector3(5, 0, 6)
	run(0.3)
	check(near(ally.current_haste_move_pct(), 0.0, 0.01), "off the line the speed ends")
	run(2.2)
	check(zones("thrust").is_empty() and out().is_empty(), "after 3 s it is over")
	# The drones that are out go there, and hold on an ally.
	fresh(Vector3(0, 0, -5), Vector3(6, 0, 0))
	c.cast("Q", Vector3(9, 0, 0))
	run(1.0)
	c.cast("W", Vector3(0, 0, -5.8))
	run(0.7)
	check(out().size() == 1 and Game.flat_dist(out()[0].global_position, ally.global_position) < 0.2, "a drone that is out flies to the ally at the cursor")
	ally.global_position = Vector3(3, 0, -5)
	run(0.4)
	check(Game.flat_dist(out()[0].global_position, ally.global_position) < 0.2 and zones("thrust")[0].on_line(ally), "and it and the line keep up with them")
	ranks(4)
	fresh()
	c.cast("W", Vector3(9, 0, 0))
	run(0.2)
	check(near(_attack_haste(c), 0.3, 0.01), "rank 4 gives 30% attack speed")
	ranks(1)


func _attack_haste(u: Champion) -> float:
	var best := 0.0
	for b in u._hastes:
		best = maxf(best, b.attack)
	return best


func test_talents() -> void:
	talent(10, 0)
	fresh(FAR, Vector3(3, 0, 0))
	var m := minion(Game.TEAM_RED, Vector3(6, 0, 0))
	c.cast("Q", Vector3(9, 0, 0))
	run(0.6)
	check(foe.hp < 2000.0 and m.hp < 3000.0 and out().size() == 1 and near(out()[0].global_position.x, 6.0, 1.0), "Piercing Volley: through the first, stopping at the last (%.0f, %.0f, %s)" % [foe.hp, m.hp, out().map(func(z): return z.global_position)])
	talent(10, 1)
	fresh(FAR, Vector3(4, 0, 0))
	c.cast("Q", Vector3(9, 0, 0))
	run(0.4)
	check(near(c.cooldowns.Q, c.cooldown_after_haste(c.abilities.Q) * 0.5 - 0.4, 0.15), "Volley Refit: half the cooldown back (%.1f)" % c.cooldowns.Q)
	talent(15, 0)
	fresh()
	ready_again()
	run(STEP)
	c.cast("W", Vector3(9, 0, 0))
	run(0.3)
	check(c.can_cast("W") and c.cast("W", Vector3(0, 0, 9)) and not c.can_cast("W"), "Twin Burners: two charges")
	check(zones("thrust").size() == 2, "two lines at once")
	talent(15, 1)
	fresh()
	c.cast("W", Vector3(9, 0, 0))
	run(0.2)
	check(near(_attack_haste(c), 0.4, 0.01), "Hot Burners: 25% more attack speed")
	for row in [[20, 0], [20, 1], [25, 0], [25, 1]]:
		talent(row[0], row[1])
		fresh(FAR, Vector3(2, 0, 0))
		c.cast("E" if row[0] == 20 else "R", foe.global_position)
		check(c.cooldowns["E" if row[0] == 20 else "R"] > 0.0, "%s still casts" % c.data.talents[2 if row[0] == 20 else 3].options[row[1]].display_name)
	talent(0)


func test_broken_off() -> void:
	fresh(FAR, Vector3(6, 0, 0))
	c.cast("Q", Vector3(9, 0, 0))
	run(STEP * 3)
	c.die(foe)
	run(1.0)
	check(foe.hp < 2000.0 and zones("drone").is_empty(), "she dies mid-flight: the shot still hits, no drone stays")
	fresh()
	c.cast("Q", Vector3(9, 0, 0))
	run(1.0)
	c.die(foe)
	run(STEP * 2)
	check(zones("drone").is_empty(), "her drones go down with her")
	fresh()
	c.cast("Q", Vector3(9, 0, 0))
	run(1.0)
	c.apply_stun(1.0)
	run(STEP)
	check(out().size() == 1 and not c.can_cast("Q"), "stunned, the drone stays but can't be called")
	run(1.1)
	check(c.cast("Q", Vector3.ZERO), "after it she can")
	c.apply_stun(1.0)
	run(0.8)
	check(zones("drone").is_empty(), "a drone on its way home comes home")
	fresh(Vector3(4, 0, 0))
	c.cast("W", ally.global_position)
	run(0.3)
	ally.die(foe)
	run(0.3)
	check(zones("thrust").size() == 1 and out().size() == 1, "the ally it went to dies: line and drone stay where they are")
	c.die(foe)
	run(3.0)
	check(zones("thrust").is_empty(), "and the line ends on time without her")


func test_online() -> void:
	fresh(FAR, Vector3(6, 0, 0))
	c.cast("Q", Vector3(9, 0, 0))
	run(1.0)
	c.cast("W", Vector3(0, 0, 9))
	run(0.1)
	var seen := client_zones(Game.TEAM_RED)
	check(seen.size() == 2, "the other team sees the drone and the line")
	for z in seen:
		if z is KiteKit.Drone:
			check(z.state == KiteKit.Drone.GO and z.team == c.team and near(z.radius, 1.5, 0.01), "a client's drone knows where it is off to")
		else:
			check(near(z.length(), 9.0, 0.1) and near(z.radius, 1.25, 0.01) and z.dir.z > 0.99, "a client's line lies as the server's does")
	var hurt := foe.hp
	for z in seen:
		z._process(0.5)
	check(foe.hp == hurt, "and they do nothing by themselves")
	drop_client()


func test_bot() -> void:
	var ai := bot()
	fresh(FAR, Vector3(6, 0, 0))
	ai.enemy = foe
	check(c.kit._bot_volley(ai), "the bot fires at an enemy Voyager in reach")
	run(0.9)
	c.global_position = Vector3(12, 0, 0)
	foe.global_position = Vector3(9, 0, 0)
	c.kit.bot_urgent(ai)
	check(zones("drone")[0].state == KiteKit.Drone.BACK, "and calls the drone back through them")
	fresh(FAR, Vector3(6, 0, 0))
	minion(Game.TEAM_RED, Vector3(3, 0, 0))
	check(not c.kit._bot_volley(ai), "not into a minion standing in the way")
	fresh(FAR, Vector3(2, 0, 0))
	foe.attack_range = 1.5
	check(c.kit._bot_boost(ai) and zones("thrust")[0].dir.x < -0.9, "it draws the line away from a diver")
	fresh(FAR, Vector3(7, 0, 0))
	foe.hp = 700.0
	check(c.kit._bot_boost(ai) and zones("thrust")[0].dir.x > 0.9, "and toward a fight it is winning")
	check(c.abilities.Q.farm_kind() == "skillshot", "it farms with Drone Volley")
	ai.queue_free()
