extends Node3D
## Payload's kit (abilities/payload_kit.gd): Laser Designator, Paint's spots,
## overlap and repeat rules, Overwatch's faster strikes, Evac and Danger Close.

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func voyager(id: String, team: int) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	return c


func strikes() -> Array:
	return get_children().filter(func(n): return n is DelayedStrike and not n.is_queued_for_deletion())


func clear_strikes() -> void:
	for s in strikes():
		s.free()


func land(s: DelayedStrike, dt := 3.0) -> void:
	s._process(dt)


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var c := voyager("payload", Game.TEAM_BLUE)
	var t := voyager("glass", Game.TEAM_RED)
	t.position = Vector3.RIGHT * 4.0
	t.max_hp = 100000.0
	t.hp = 100000.0
	t.armor = 0.0
	for k in c.ability_order:
		c.ranks[k] = 1
		c._refresh_ability(k)
	check(c.data.faction == "Kestrel" and c.abilities.R.display_name == "Danger Close", "Payload is Kestrel and her R is Danger Close")

	var lens := ChampionModel.create(c.data, Color.BLUE)
	c.add_child(lens)
	c.model = lens
	lens.on_attack()
	check(lens.get("_paint") == 0.0, "an unpainted shot with a zero counter leaves the mast dark")
	FxDirector.play(FxDirector.describe("passive", c, c.global_position, {"effect": "paint", "target": t}))
	check(lens.get("_paint") > 0.0, "confirmed paint flashes the owner's mast")
	c.model = null
	lens.free()
	# Laser Designator: the 3rd landed attack paints; the strike follows the unit.
	for i in 3:
		if i == 2:
			var buoy := NullBuoy.new()
			buoy.configure(t.team, t, load("res://data/items/null_buoy.tres"))
			add_child(buoy)
			buoy.position = t.position
			c._release_attack(buoy)
			for shot in get_children().filter(func(n): return n is Projectile and not n.is_queued_for_deletion()):
				shot._process(1.0)
			check(buoy.hp == buoy.max_hp - 1 and c.attack_counter == 2 and strikes().is_empty(), "a ward takes one hit without spending Laser Designator")
			buoy.free()
		c._release_attack(t)
		check(c.attack_counter == i and strikes().is_empty(), "Laser Designator waits for impact")
		for p in get_children().filter(func(n): return n is Projectile and not n.is_queued_for_deletion()):
			p._process(1.0)
	var painted := strikes()
	check(painted.size() == 1 and painted[0].mode == "unit" and painted[0].as_ability, "the 3rd attack paints the target with a unit strike")
	if painted.size() == 1:
		check(is_equal_approx(painted[0].delay, 1.0), "the paint strike lands 1 s later")
		t.position = Vector3.RIGHT * 6.0
		var before := t.hp
		painted[0]._process(0.5)
		check(painted[0].global_position.x > 5.9, "the paint strike tracks the unit")
		painted[0]._process(0.6)
		check(before - t.hp > 50.0, "the paint strike hits for 40 (+30% KIN)")
	clear_strikes()
	t.position = Vector3.RIGHT * 4.0

	# Paint: three spots per cast, then the cooldown.
	c.inventory.add(Shop.get_item("primer_gauntlet"))
	var spot := t.position
	check(c.cast("Q", spot), "Paint casts")
	var prior_page := c.reactor_page
	c.reactor_page = ReactorPage.empty_page()
	var remaining := []
	ReactorPage.hook_observer = func(hook, who):
		if hook == &"on_ability_cast" and who == c:
			remaining.append(c.payload_paint_left)
	for i in 2:
		c.inventory._primed_until = 0.0
		c.recall_left = 1.0
		check(c.cast("Q", spot) and not c.is_recalling(), "Paint recast %d interrupts recall" % (i + 1))
		check(c.inventory._primed_until > Game.match_time, "Paint recast primes the gauntlet")
	check(strikes().size() == 3, "three spots are placed")
	check(not c.cast("Q", spot), "a fourth spot is refused (cooldown)")
	check(not AbilityRunner.recast(c, c.abilities.Q, spot), "exhausted Paint recast rejected")
	ReactorPage.hook_observer = Callable()
	c.reactor_page = prior_page
	check(remaining == [2, 1], "each accepted recast triggers once before spending its charge")
	# Overlap: all three resolve at once on the same unit, only one hits.
	var hp0 := t.hp
	var first_hit := 0.0
	for s in strikes():
		land(s)
		if first_hit == 0.0:
			first_hit = hp0 - t.hp
	check(first_hit > 0.0 and is_equal_approx(hp0 - t.hp, first_hit), "overlapping spots don't stack")
	check(c.payload_paint_hits.is_empty(), "hit records are dropped once every spot of the cast has landed")
	clear_strikes()

	# Repeat strikes of one cast on the same target deal 50%.
	c.cooldowns.Q = 0.0
	c.mana = c.max_mana
	c.cast("Q", spot)
	var a_spot: DelayedStrike = strikes()[0]
	hp0 = t.hp
	land(a_spot)
	var full := hp0 - t.hp
	Game.match_time += 0.5
	c.cast("Q", spot)
	var b_spot: DelayedStrike = strikes().filter(func(s): return not s._landed)[0]
	hp0 = t.hp
	land(b_spot)
	check(is_equal_approx(hp0 - t.hp, full * 0.5), "a later strike of the same cast on the same target deals 50%")
	clear_strikes()
	# A new cast hits at full again.
	Game.match_time += 1.0
	c.cooldowns.Q = 0.0
	c._recast_until.clear()
	c.cast("Q", spot)
	hp0 = t.hp
	land(strikes()[0])
	check(is_equal_approx(hp0 - t.hp, full), "a new Paint cast strikes at full damage")
	clear_strikes()

	# Overwatch: attack speed, and pending strikes land 0.25 s sooner.
	c.cooldowns.Q = 0.0
	c._recast_until.clear()
	c.cast("Q", spot)
	var pending: DelayedStrike = strikes()[0]
	pending._process(0.1)
	var as_before := c.current_attack_speed()
	check(c.cast("W", c.position), "Overwatch casts")
	check(c.current_attack_speed() > as_before * 1.25, "Overwatch gives +30% attack speed")
	pending._process(0.01)
	check(is_equal_approx(pending.delay, 1.0), "Overwatch makes a pending strike land 0.25 s sooner")
	check(pending.resync, "the shortened strike is flagged so clients get its new impact time")
	clear_strikes()

	# Evac: a dash that leaves a slow zone where it started.
	var origin := c.position
	check(c.cast("E", origin + Vector3.LEFT * 5.0), "Evac casts")
	var zones := get_children().filter(func(n): return n is FieldEffect)
	check(zones.size() == 1 and zones[0].global_position.distance_to(Vector3(origin.x, 0, origin.z)) < 0.1 and c.dashing, "Evac dashes and leaves a zone at the start")
	if zones.size() == 1:
		var e2 := voyager("kite", Game.TEAM_RED)
		e2.position = zones[0].global_position + Vector3.FORWARD * 0.5
		zones[0]._process(0.3)
		check(is_equal_approx(e2.slow_pct, 0.3), "Evac's zone slows by 30%")
		e2.free()
		zones[0].free()
	c._tick_dash(2.0)

	# Danger Close: 25 m range, lands after 1.5 s (Overwatch still on: 1.25 s).
	c.position = Vector3.ZERO
	c.timed_stats.erase("overwatch")
	check(c.cast("R", Vector3.RIGHT * 40.0), "Danger Close casts")
	var lance: DelayedStrike = strikes()[0]
	check(lance.global_position.distance_to(Vector3.RIGHT * 25.0) < 0.1 and is_equal_approx(lance.delay, 1.5), "Danger Close reaches 25 m and lands after 1.5 s")

	clear_strikes()

	# Laser Designator vs a leap (Peak Drop, Drop): the strike waits for the
	# target to land and hits it where it touches down.
	var leaper := voyager("summit", Game.TEAM_RED)
	leaper.position = Vector3.RIGHT * 4.0
	leaper.max_hp = 100000.0
	leaper.hp = 100000.0
	PayloadKit.paint_target(c, leaper)
	var held: DelayedStrike = strikes()[0]
	var dest := Vector3(4.0, 0.0, 8.0)
	leaper.start_long_jump(dest, 1.5)
	var hp_air := leaper.hp
	var step := func(dt: float):
		leaper._tick_long_jump(dt)
		held._process(dt)
	step.call(0.1)
	check(not held._landed and held.resync and is_equal_approx(held.delay, 1.6), "a strike that would land mid-leap is pushed to the landing as soon as the leap starts (%.2f)" % held.delay)
	held.resync = false
	step.call(0.3)
	check(not held.resync, "it is resent to clients once, not every frame")
	step.call(0.65)
	check(not held._landed and leaper.hp == hp_air, "a strike due while its target is mid-leap waits for the landing")
	step.call(0.4)
	check(not held._landed and leaper.jump_time > 0.0, "still waiting while the target is in the air")
	step.call(0.1)
	step.call(0.1)
	step.call(0.1)
	check(held._landed and held.global_position.distance_to(Vector3(dest.x, 0, dest.z)) < 0.6, "the held strike lands where the target touched down")
	check(hp_air - leaper.hp > 0.0, "the held strike damages the target after it lands (%.0f)" % (hp_air - leaper.hp))
	clear_strikes()
	leaper.free()

	# An online copy of a strike has no ability: its recipe picks the look.
	for key in ["payload:Q", "payload:R"]:
		var copy := DelayedStrike.new()
		copy.team = Game.TEAM_BLUE
		copy.radius = 1.0
		copy.fx_style = key
		copy.visual_only = true
		add_child(copy)
		var tel := Node3D.new()
		copy.add_child(tel)
		var rec := FxCatalog.recipe(key, "delayed_shot")
		FxKit.of(key).warn(copy, tel, rec)
		check(tel.get_child(0).big == (key == "payload:R"), "online, %s warns with its own beams" % key)
		var root := Node3D.new()
		add_child(root)
		FxKit.of(key).land(copy, root, rec, null)
		var tall: float = root.find_children("Rays*", "", false, false)[0].tall
		check((tall > 12.0) == (key == "payload:R"), "online, %s lands with its own column of light (%.0f m tall)" % [key, tall])
		root.free()
		copy.free()

	# Lagrange dying as he throws Mooring Line leaves no cable and no error.
	var tug := voyager("lagrange", Game.TEAM_BLUE)
	tug.alive = false
	var stage := Node3D.new()
	add_child(stage)
	FxKit.of("lagrange:E").acted({"px": 5.0, "pz": 0.0, "rng": 7.0}, tug, stage, FxCatalog.recipe("lagrange:E"))
	check(find_children("*", "MultiMeshInstance3D", true, false).size() > 0 and get_tree().root.find_children("Cord*", "", true, false).is_empty(), "Mooring Line's anchor lands without a cable when he is dead")
	stage.free()
	tug.free()

	print("ALL PASSED: 0 failure(s)" if failures == 0 else "FAILED: %d failure(s)" % failures)
	get_tree().quit(1 if failures > 0 else 0)
