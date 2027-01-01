extends KitTestRig
## Corona's kit: Afterglow, Flux Shield's flare, their talents, what clients are
## sent and what her bot does. Run from the project folder:
##   godot --headless --path . res://tests/corona_smoke.tscn


func _ready() -> void:
	begin("corona")
	check(c.kit is CoronaKit, "her kit file is found")
	check_texts()
	test_glow()
	test_flare()
	test_talents()
	test_broken_off()
	test_online()
	test_bot()
	done()


## One hit of 10 damage by ability `key`. Returns the damage it did.
func strike(key: String, t = foe) -> float:
	var was: float = t.hp
	AbilityRunner.hit(c, t, 10.0, c.abilities[key])
	return was - t.hp


func again(f := Vector3(5, 0, 0)) -> void:
	fresh(FAR, f)
	c.kit.glows.clear()


func test_glow() -> void:
	c.level = 1
	again()
	check(near(strike("Q"), 10.0) and near(strike("Q"), 10.0) and not c.kit.primed(foe), "one ability, however often, lights nobody")
	run(1.0)
	check(near(strike("W"), 10.0) and c.kit.primed(foe), "a second one within 4 s makes them glow")
	check(foe.reveal_team_until[c.team] > Game.match_time + 3.5, "and her team sees them")
	check(near(strike("Q"), 60.0), "the next deals 25 + 25% NRG more")
	check(not c.kit.primed(foe) and near(strike("E"), 10.0) and near(strike("W"), 10.0), "once per glow")
	run(4.1)
	strike("Q")
	check(near(strike("W"), 10.0) and c.kit.primed(foe), "after it they can glow again")
	again()
	strike("Q")
	run(4.2)
	strike("W")
	check(not c.kit.primed(foe), "hits more than 4 s apart don't count")
	again()
	strike("Q")
	strike("W")
	run(4.1)
	check(not c.kit.primed(foe) and near(strike("Q"), 10.0), "a glow nobody uses goes out after 4 s")
	again()
	var m := minion(Game.TEAM_RED, Vector3(3, 0, 0))
	strike("Q", m)
	strike("W", m)
	check(c.kit.glows.is_empty(), "minions never glow")
	c.level = 11
	again()
	strike("Q")
	strike("W")
	check(near(strike("Q"), 130.0), "level 11: 95 + 25% NRG")
	c.level = 1
	# With the real abilities: Sunspot under them, then Coronal Drop.
	again()
	c.cast("Q", foe.global_position)
	for i in 90:
		run(STEP)
		for n in get_children():
			if (n is FieldEffect or n is AreaEffect) and not n.is_queued_for_deletion():
				n._process(STEP)
		if i == 40:
			c.cast("W", foe.global_position)
	check(foe.reveal_team_until[c.team] > 0.0 or c.kit.glows.has(foe), "her real casts count")
	for n in get_children():
		if n is FieldEffect or n is AreaEffect:
			n.free()


func test_flare() -> void:
	again(Vector3(3, 0, 0))
	var m := minion(Game.TEAM_RED, Vector3(0, 0, 2))
	m.acquire_range = 0.0
	check(c.cast("E", Vector3.ZERO), "Flux Shield")
	check(near(c.shield, 140.0, 1.0), "shields her for 100 + 40%% NRG (%.0f)" % c.shield)
	run(1.9)
	check(foe.hp == 2000.0, "nothing flares while it holds")
	m.global_position = Vector3(0, 0, 2)
	run(0.2)
	check(near(2000.0 - foe.hp, 60.0) and m.hp < 3000.0, "after 2 s it flares for 40 + 20%% NRG (%.1f)" % (2000.0 - foe.hp))
	check(zones("flux").is_empty() and c.shield <= 0.0 and not c.can_cast("E"), "and is over")
	again(Vector3(3, 0, 0))
	c.cast("E", Vector3.ZERO)
	run(0.5)
	c.take_damage(100.0, foe, Unit.DMG_ENERGY)
	run(1.6)
	check(near(2000.0 - foe.hp, 110.0), "half of the 100 it soaked comes on top (%.1f)" % (2000.0 - foe.hp))
	again(Vector3(3, 0, 0))
	c.cast("E", Vector3.ZERO)
	run(0.2)
	c.take_damage(300.0, foe, Unit.DMG_ENERGY)
	run(STEP * 2)
	check(near(2000.0 - foe.hp, 130.0) and near(2000.0 - c.hp, 160.0), "when it breaks it flares at once, for what it held (%.1f)" % (2000.0 - foe.hp))
	again(Vector3(5, 0, 0))
	c.cast("E", Vector3.ZERO)
	run(0.5)
	c.apply_fright(foe, 1.0)
	check(not c.can_cast("E"), "a frightened Corona can't press it again")
	c.fright_time = 0.0
	check(c.can_cast("E") and c.cast("E", Vector3.ZERO), "pressed again it flares early")
	check(foe.hp == 2000.0 and c.shield <= 0.0 and not c.can_cast("E"), "3 m around her, and the shield is spent")
	again(Vector3(3, 0, 0))
	c.grant_shield(300.0, 5.0, c)
	c.cast("E", Vector3.ZERO)
	c.take_damage(50.0, foe, Unit.DMG_ENERGY)
	c.cast("E", Vector3.ZERO)
	check(near(c.shield, 160.0, 1.0) or c.shield > 0.0, "another shield's rest stays (%.0f)" % c.shield)
	check(near(2000.0 - foe.hp, 85.0), "and only what this one took counts (%.1f)" % (2000.0 - foe.hp))
	again(Vector3(3, 0, 0))
	strike("Q")
	c.cast("E", Vector3.ZERO)
	c.cast("E", Vector3.ZERO)
	check(c.kit.primed(foe), "the flare counts for Afterglow")


func test_talents() -> void:
	talent(20, 0)
	again(Vector3(3, 0, 0))
	c.cast("E", Vector3.ZERO)
	check(near(c.current_haste_move_pct(), 0.3, 0.01), "Solar Wind: 30% faster")
	run(1.9)
	check(near(c.current_haste_move_pct(), 0.3, 0.01), "for 2 s")
	run(0.3)
	check(c.current_haste_move_pct() < 0.01, "and no longer")
	talent(20, 1)
	again(Vector3(3, 0, 0))
	c.cast("E", Vector3.ZERO)
	check(near(c.shield, 200.0, 1.0), "Flux Overload: 60 more shield (%.0f)" % c.shield)
	c.cast("E", Vector3.ZERO)
	check(near(2000.0 - foe.hp, 60.0), "and the same flare")
	for row in [[10, 0, "Q"], [10, 1, "Q"], [15, 0, "W"], [15, 1, "W"], [25, 0, "R"], [25, 1, "R"]]:
		talent(row[0], row[1])
		again(Vector3(3, 0, 0))
		ready_again()
		check(c.cast(row[2], foe.global_position), "%s still casts" % c.data.talents[[10, 15, 20, 25].find(row[0])].options[row[1]].display_name)
	for n in get_children():
		if n is FieldEffect or n is AreaEffect:
			n.free()
	talent(0)
	c.level = 1


func test_broken_off() -> void:
	again(Vector3(3, 0, 0))
	c.cast("E", Vector3.ZERO)
	run(0.3)
	c.apply_stun(3.0)
	run(1.9)
	check(foe.hp < 2000.0, "stunned, it still flares when its time is up")
	again(Vector3(3, 0, 0))
	c.cast("E", Vector3.ZERO)
	run(0.3)
	c.die(foe)
	run(2.2)
	check(foe.hp == 2000.0 and zones("flux").is_empty(), "if she dies it goes out without a flare")
	again(Vector3(3, 0, 0))
	strike("Q")
	strike("W")
	foe.die(c)
	run(STEP * 2)
	check(c.kit.glows.is_empty(), "a glow ends with whoever wears it")


func test_online() -> void:
	again(Vector3(3, 0, 0))
	strike("Q")
	check(c.kit.public_state(Game.TEAM_RED, id_of).is_empty(), "nothing is sent until somebody glows")
	strike("W")
	c.cast("E", Vector3.ZERO)
	var k: CoronaKit = client_kit(Game.TEAM_BLUE)
	check(k.primed(foe) and k.glows.size() == 1, "a client knows who glows")
	strike("Q")
	check(not client_kit(Game.TEAM_RED).primed(foe), "and when the glow is used up")
	var seen := client_zones(Game.TEAM_RED)
	check(seen.size() == 1 and seen[0].host == c and near(seen[0].radius, 3.0, 0.01), "the other team sees the shield and its reach")
	var hurt := foe.hp
	seen[0]._process(3.0)
	check(foe.hp == hurt, "which does nothing by itself")
	drop_client()


func test_bot() -> void:
	var ai := bot()
	again(Vector3(5, 0, 0))
	ai.enemy = foe
	check(not c.kit.bot(ai, 1.0), "with nobody glowing she plays as usual")
	strike("Q")
	strike("W")
	check(c.kit.bot(ai, 1.0) and c.cooldowns.Q > 0.0, "she follows up on whoever glows")
	again(Vector3(2.5, 0, 0))
	check(not c.kit._bot_shield(ai), "no shield while nobody bothers her")
	foe.attack_target = c
	check(c.kit._bot_shield(ai), "up when she is attacked")
	check(not c.kit._bot_flare(ai), "it holds while they stay close")
	foe.velocity = Vector3(5, 0, 0)
	foe.global_position = Vector3(3.2, 0, 0)
	check(c.kit._bot_flare(ai) and foe.hp < 2000.0, "and flares before they get away")
	foe.velocity = Vector3.ZERO
	foe.attack_target = null
	ai.queue_free()
