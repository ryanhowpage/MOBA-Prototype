extends KitTestRig
## Crucible's kit: Ladle Sweep's strip, Forge Ward, their talents, what clients
## are sent and what her bot does. Run from the project folder:
##   godot --headless --path . res://tests/crucible_smoke.tscn


func _ready() -> void:
	begin("crucible")
	check(c.kit is CrucibleKit, "her kit file is found")
	check_texts()
	test_strip()
	test_dash()
	test_ward()
	test_talents()
	test_broken_off()
	test_online()
	test_bot()
	done()


func pour(to := Vector3(5, 0, 0)) -> void:
	c.cast("Q", to)
	run(0.35)


func blink(to: Vector3) -> void:
	foe.note_dash()
	foe.teleport_to(to)


func test_strip() -> void:
	fresh(Vector3(2, 0, 0), Vector3(4, 0, 0.5))
	var m := minion(Game.TEAM_RED, Vector3(2, 0, 0))
	check(c.cast("Q", Vector3(1, 0, 0)), "Ladle Sweep")
	run(0.2)
	check(foe.hp == 2000.0 and foe.slow_time <= 0.0, "nothing happens before the metal lands")
	run(0.1)
	check(near(2000.0 - foe.hp, 105.0) and m.hp < 3000.0, "after 0.25 s it deals 65 + 40%% NRG along 5 m (%.1f)" % (2000.0 - foe.hp))
	check(near(foe.slow_pct, 0.25, 0.001) and ally.slow_time <= 0.0, "and slows enemies on it by 25%")
	foe.global_position = Vector3(4, 0, 4)
	run(0.5)
	check(foe.slow_time <= 0.0, "not beside it")
	foe.global_position = Vector3(4, 0, 0)
	run(0.2)
	check(foe.slow_time > 0.0 and near(2000.0 - foe.hp, 105.0), "walking on later slows, without damage")
	run(1.9)
	check(zones("strip").size() == 1, "it stays for 3 s")
	run(0.4)
	check(zones("strip").is_empty(), "and then it is gone")
	fresh(FAR, Vector3(6.2, 0, 0))
	pour()
	check(foe.hp == 2000.0, "it ends 5 m out")
	fresh(FAR, Vector3(3, 0, 2.0))
	pour()
	check(foe.hp == 2000.0, "and is 2 m wide")


func test_dash() -> void:
	fresh(FAR, Vector3(3, 0, 4))
	pour()
	foe.start_dash(Vector3(3, 0, -4), 20.0)
	run(0.6)
	check(near(foe.global_position.z, 1.0 + foe.radius, 0.1) and not foe.dashing, "a dash across it stops at its edge (%.2f)" % foe.global_position.z)
	foe.start_dash(Vector3(3, 0, -4), 20.0)
	run(0.6)
	check(near(foe.global_position.z, 1.0 + foe.radius, 0.1), "and so does the next")
	foe.global_position = Vector3(3, 0, 0)
	foe.start_dash(Vector3(3, 0, -4), 20.0)
	run(0.5)
	check(near(foe.global_position.z, -4.0, 0.1), "one that starts on it gets away")
	fresh(FAR, Vector3(3, 0, 4))
	pour()
	foe.start_dash(Vector3(3, 0, 8), 20.0)
	run(0.5)
	check(near(foe.global_position.z, 8.0, 0.1), "so does one that leads elsewhere")
	fresh(FAR, Vector3(3, 0, 4))
	pour()
	blink(Vector3(3, 0, -4))
	run(0.2)
	check(near(foe.global_position.z, -4.0, 0.1), "a blink goes over it")
	fresh(Vector3(3, 0, 4))
	pour()
	ally.start_dash(Vector3(3, 0, -4), 20.0)
	run(0.6)
	check(near(ally.global_position.z, -4.0, 0.1), "her team dashes through")
	fresh(FAR, Vector3(3, 0, 4))
	c.cast("Q", Vector3(5, 0, 0))
	run(0.2)
	foe.start_dash(Vector3(3, 0, -4), 20.0)
	run(0.6)
	check(near(foe.global_position.z, 1.0 + foe.radius, 0.1), "one under way when it lands stops too (%.2f)" % foe.global_position.z)


func ward(at: Vector3) -> void:
	c.cast("W", at)
	run(0.1)


func test_ward() -> void:
	fresh(Vector3(5, 0, 0), Vector3(12, 0, 0))
	check(c.cast("W", Vector3(5.5, 0, 0)), "Forge Ward")
	run(0.1)
	check(near(ally.shield, 85.0, 1.0) and c.shield <= 0.0, "shields the ally nearest the cursor for 60 + 25%% NRG (%.0f)" % ally.shield)
	check(zones("ward").size() == 1 and zones("ward")[0].host == ally, "and wards them")
	foe.start_dash(Vector3(6.5, 0, 0), 20.0)
	run(0.2)
	check(foe.hp == 2000.0, "nothing while the dash is under way")
	run(0.6)
	check(near(foe.global_position.x, 9.5, 0.2), "it ends beside them: thrown 3 m back (%.1f)" % foe.global_position.x)
	check(near(2000.0 - foe.hp, 65.0), "for 40 + 25%% NRG damage (%.1f)" % (2000.0 - foe.hp))
	check(zones("ward").is_empty() and ally.shield > 0.0, "the ward is spent, the shield stays")
	foe.start_dash(Vector3(6.5, 0, 0), 20.0)
	run(0.5)
	check(near(foe.global_position.x, 6.5, 0.2), "the next dash gets through")
	fresh(Vector3(5, 0, 0), Vector3(10, 0, 0))
	ward(Vector3(5, 0, 0))
	foe.global_position = Vector3(6, 0, 0)
	run(0.3)
	check(foe.hp == 2000.0, "walking up to them is fine")
	foe.start_dash(Vector3(12, 0, 0), 20.0)
	run(0.5)
	check(foe.hp == 2000.0, "and so is dashing away")
	blink(Vector3(6, 0, 0))
	run(0.4)
	check(foe.hp < 2000.0 and foe.global_position.x > 8.5, "a blink sets it off as well")
	fresh(Vector3(5, 0, 0), Vector3(10, 0, 0))
	ward(Vector3(5, 0, 0))
	run(4.0)
	blink(Vector3(6, 0, 0))
	run(0.3)
	check(foe.hp == 2000.0 and ally.shield <= 0.0, "after 4 s ward and shield are gone")
	fresh(Vector3(12, 0, 0), Vector3(6, 0, 0))
	ward(Vector3(1, 0, 0))
	check(c.shield > 0.0 and zones("ward")[0].host == c, "with nobody in reach she wears it")


func test_talents() -> void:
	talent(10, 0)
	fresh(FAR, Vector3(6.5, 0, 0))
	pour()
	check(foe.hp < 2000.0, "Wide Sweep: 7 m long")
	talent(10, 1)
	fresh(Vector3(5, 0, 0), Vector3(12, 0, 0))
	ward(ally.global_position)
	check(near(ally.shield, 125.0, 1.0), "Thick Ward: 40 more shield (%.0f)" % ally.shield)
	blink(Vector3(6, 0, 0))
	run(0.3)
	check(near(2000.0 - foe.hp, 65.0), "and the same damage")
	talent(15, 0)
	fresh(Vector3(2, 0, 0))
	ward(ally.global_position)
	check(ally.shield > 0.0 and c.shield > 0.0 and zones("ward").size() == 1, "Twin Ward: allies beside them are shielded too")
	for row in [[15, 1, "E"], [20, 0, "R"], [20, 1, "E"], [25, 0, "R"], [25, 1, "E"]]:
		talent(row[0], row[1])
		fresh(FAR, Vector3(3, 0, 0))
		check(c.cast(row[2], foe.global_position), "%s still casts" % c.data.talents[row[0] / 5 - 2].options[row[1]].display_name)
		run(0.3)
	talent(0)
	for n in get_children():
		if n is FieldEffect:
			n.free()


func test_broken_off() -> void:
	fresh(FAR, Vector3(3, 0, 0))
	c.cast("Q", Vector3(5, 0, 0))
	run(0.1)
	c.apply_stun(1.0)
	run(0.3)
	check(foe.hp < 2000.0 and zones("strip").size() == 1, "stunned while it pours: it still lands")
	c.die(foe)
	foe.global_position = Vector3(3, 0, 4)
	run(0.2)
	foe.start_dash(Vector3(3, 0, -4), 20.0)
	run(0.5)
	check(near(foe.global_position.z, 1.0 + foe.radius, 0.1), "and holds when she dies")
	fresh(Vector3(5, 0, 0), Vector3(12, 0, 0))
	ward(ally.global_position)
	c.die(foe)
	blink(Vector3(6, 0, 0))
	run(0.3)
	check(foe.hp < 2000.0, "so does the ward")
	fresh(Vector3(5, 0, 0), Vector3(12, 0, 0))
	ward(ally.global_position)
	ally.die(foe)
	run(0.1)
	check(zones("ward").is_empty(), "it ends with whoever wears it")
	fresh(Vector3(5, 0, 0), Vector3(12, 0, 0))
	ward(ally.global_position)
	foe.start_dash(Vector3(6.5, 0, 0), 20.0)
	run(0.1)
	foe.die(ally)
	run(0.2)
	check(zones("ward").size() == 1, "a diver who dies on the way doesn't spend it")


func test_online() -> void:
	fresh(Vector3(5, 0, 0), Vector3(12, 0, 0))
	pour(Vector3(0, 0, 5))
	ward(ally.global_position)
	var seen := client_zones(Game.TEAM_RED)
	check(seen.size() == 2, "the other team sees the strip and the ward")
	for z in seen:
		if z is CrucibleKit.Strip:
			check(z.down() and near(z.length(), 5.0, 0.01) and z.dir.z > 0.99 and near(z.radius, 1.0, 0.01), "a client's strip lies as the server's does")
		else:
			check(z.host == ally and near(z.radius, 2.5, 0.01), "a client's ward is on the ally")
	for z in seen:
		z._process(0.1)
	check(foe.hp == 2000.0, "and they do nothing by themselves")
	drop_client()


func test_bot() -> void:
	var ai := bot()
	fresh(FAR, Vector3(3, 0, 0))
	ai.enemy = foe
	check(c.kit._bot_pour(ai), "the bot pours on an enemy Voyager in front of her")
	var mage := voyager("corona", Game.TEAM_BLUE, Vector3(3, 0, 1.5))
	var diver := voyager("rivet", Game.TEAM_RED, Vector3(3, 0, -5))
	for k in diver.ranks:
		diver.ranks[k] = 1
	fresh()
	check(CrucibleKit._can_dash(diver), "an enemy with a dash ready is a diver")
	check(c.kit.bot_urgent(ai) and zones("ward").size() == 1 and zones("ward")[0].host == mage, "near a Mage or Marksman, they get the ward")
	check(c.kit.bot_urgent(ai) and zones("strip").size() == 1, "and the strip goes between the two")
	run(0.35)
	diver.start_dash(Vector3(3, 0, 1), 20.0)
	run(0.5)
	check(diver.global_position.z < -0.5, "which stops the dive (%.1f)" % diver.global_position.z)
	for k in diver.cooldowns:
		diver.cooldowns[k] = 5.0
	check(not CrucibleKit._can_dash(diver), "with the dash used up they are not")
	check(c.abilities.Q.farm_kind() == "skillshot", "it farms with Ladle Sweep")
	ai.queue_free()
