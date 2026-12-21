extends Node3D
## godot --headless --path . res://tests/reactor_page_modules_a_smoke.tscn

var failures := 0
var cues := {}
var targets := {}


func _ready() -> void:
	Game.reset()
	Game.world = self
	Game.presentation = false
	Game.fx.connect(_fx)
	_run()
	print("reactor_page_modules_a_smoke: %s" % ("OK" if failures == 0 else "%d FAILED" % failures))
	get_tree().quit(1 if failures else 0)


func _fx(kind: String, _unit, _pos: Vector3, info: Dictionary) -> void:
	if kind == "reactor":
		cues[info.id] = int(cues.get(info.id, 0)) + 1
		if info.has("target"):
			targets[info.id] = info.target


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _champ(team: int) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/glass.tres"), team)
	add_child(c)
	c.armor = 0.0
	c.energy_resist = 0.0
	return c


func _equip(c: Champion, id: String) -> void:
	c.reactor_page = ReactorPage.empty_page()
	c.reactor_page.module = id
	ReactorPage.state(c).clear()
	c.timed_stats.clear()
	c.recalculate_stats()
	c.hp = c.max_hp


func _mult(c, t, ability := false) -> float:
	return ReactorPage.damage_dealt_mult(c, t, 10.0, Unit.DMG_KINETIC, ability)


func _run() -> void:
	var c := _champ(Game.TEAM_BLUE)
	var ally := _champ(Game.TEAM_BLUE)
	var a := _champ(Game.TEAM_RED)
	var b := _champ(Game.TEAM_RED)
	var q := AbilityData.new()
	var w := AbilityData.new()
	w.key = "W"
	var minion := Minion.new()
	minion.configure("melee", Game.TEAM_RED)
	add_child(minion)
	Game.match_time = 10.0
	_equip(c, "afterburner")
	var hp := a.hp
	ReactorPage.on_self_moved(c, 1.99)
	ReactorPage.on_attack_landed(c, a, 10.0)
	check(a.hp == hp, "Short move does not arm Afterburner")
	ReactorPage.on_self_moved(c, 2.0)
	ReactorPage.on_attack_landed(c, ally, 10.0)
	ReactorPage.on_attack_landed(c, minion, 10.0)
	ReactorPage.on_attack_landed(c, a, 0.0)
	ReactorPage.on_ability_hit(c, a, q, 10.0)
	check(is_equal_approx(hp - a.hp, 40.0 + 8.0 * c.level), "First damaging Voyager hit consumes Afterburner")
	hp = a.hp
	ReactorPage.on_self_moved(c, 4.0)
	ReactorPage.on_attack_landed(c, a, 10.0)
	check(a.hp == hp, "Afterburner cooldown")
	Game.match_time += 8.0
	ReactorPage.on_self_moved(c, 2.0)
	Game.match_time += 4.1
	ReactorPage.on_attack_landed(c, a, 10.0)
	check(a.hp == hp, "Afterburner window expires")
	ReactorPage.on_self_moved(c, 2.0)
	ReactorPage.on_attack_landed(c, a, 10.0)
	check(a.hp < hp, "Attack can also spend Afterburner")

	_equip(c, "clean_exit")
	c.hp = c.max_hp * 0.5
	var speed := c.move_speed
	a.hp = a.max_hp * 0.5
	ReactorPage.on_ability_hit(c, a, q, 1.0)
	ReactorPage.on_takedown(c, a, false)
	check(not c.timed_stats.has("clean_exit"), "Half health is not below half")
	a.hp -= 1.0
	ReactorPage.on_ability_hit(c, a, q, 1.0)
	Game.match_time += 4.1
	ReactorPage.on_takedown(c, a, true)
	check(not c.timed_stats.has("clean_exit"), "Expired mark gives no benefit")
	ReactorPage.on_attack_landed(c, a, 1.0)
	ReactorPage.on_takedown(c, b, true)
	check(not c.timed_stats.has("clean_exit"), "Marks stay on their victim")
	ReactorPage.on_takedown(c, a, true)
	ReactorPage.on_ally_takedown(c, ally, a)
	check(is_equal_approx(c.hp, c.max_hp * 0.6) and is_equal_approx(c.move_speed, speed * 1.3), "Clean Exit heals and speeds exactly once")
	check(is_equal_approx(c.timed_stats.clean_exit.until, Game.match_time + 3.0), "Speed lasts three seconds")

	_equip(a, "long_fuse")
	a.hp = 0.0
	ReactorPage.on_damaged(a, a.max_hp, c)
	ReactorPage.on_takedown(c, a, false)
	check(cues.clean_exit == 1, "One-shot from full health does not create a lethal mark")
	ReactorPage.on_damaged(a, 5.0, c)
	ReactorPage.on_takedown(c, a, false)
	check(cues.clean_exit == 2, "A low-health lethal hit marks before takedown")
	a.hp = a.max_hp
	a.armor = 0.0
	_equip(c, "lone_signal")
	b.global_position = Vector3.RIGHT * 6.0
	check(_mult(c, a) == 1.0, "Enemy at six meters prevents isolation")
	b.global_position.x += 0.1
	check(is_equal_approx(_mult(c, a), 1.08) and _mult(c, minion) == 1.0, "Only isolated enemy Voyagers take bonus damage")

	_equip(c, "scavenger")
	ReactorPage.on_takedown(c, a, false)
	ReactorPage.on_takedown(c, b, true)
	ReactorPage.on_epic_kill(c, minion)
	ReactorPage.on_respawn(c)
	check(ReactorPage.state(c).stats.adaptive == 9.0, "Scavenger keeps kills, assists and epic stacks")
	for i in 10:
		ReactorPage.on_takedown(c, b, true)
	check(ReactorPage.state(c).stats.adaptive == 30.0 and cues.scavenger == 10, "Scavenger caps at ten stacks")
	check(is_equal_approx(ReactorPage.stat_bonuses(c, {"attack_damage": 100.0}).attack_damage, 18.0), "Adaptive stacks convert to KIN")

	_equip(c, "grinder")
	ReactorPage.on_attack_landed(c, a, 1.0)
	ReactorPage.on_ability_hit(c, a, q, 1.0)
	check(is_equal_approx(_mult(c, a), 1.04) and _mult(c, b) == 1.0, "Grinder stacks per Voyager")
	Game.match_time += 3.0
	for i in 5:
		ReactorPage.on_attack_landed(c, a, 1.0)
	Game.match_time += 2.0
	check(is_equal_approx(_mult(c, a, true), 1.1), "Grinder refreshes and caps")
	Game.match_time += 2.1
	check(_mult(c, a) == 1.0, "Grinder expires")

	_equip(c, "field_welder")
	ReactorPage.on_damaged(c, 10.0, minion)
	ReactorPage.tick(c, 8.0)
	check(c.hot_time == 0.0, "Minion damage does not start Field Welder")
	for i in 32:
		if i == 0:
			ReactorPage.on_damaged(c, 10.0, a)
		if i == 16:
			ReactorPage.on_attack_landed(c, a, 10.0)
		Game.match_time += 0.25
		ReactorPage.tick(c, 0.25)
	check(c.hot_time == 1.0 and is_equal_approx(c.hot_rate, c.max_hp * 0.04), "Eight seconds fighting gives a one-second heal")
	Game.match_time += 10.0
	ReactorPage.tick(c, 8.0)
	check(cues.field_welder == 1, "Welder stops after combat")

	_equip(c, "overload")
	hp = a.hp
	ReactorPage.on_ability_cast(c, q)
	ReactorPage.on_ability_hit(c, a, q, 1.0)
	ReactorPage.on_ability_cast(c, w)
	ReactorPage.on_ability_hit(c, a, w, 1.0)
	ReactorPage.on_ability_hit(c, a, q, 1.0)
	check(a.hp == hp, "Repeated Q tick after W is still one cast")
	ReactorPage.on_attack_landed(c, a, 1.0)
	check(is_equal_approx(hp - a.hp, 30.0 + 9.0 * c.level), "Third distinct hit triggers Overload")
	hp = a.hp
	var other := b.hp
	for i in 3:
		ReactorPage.on_attack_landed(c, a, 1.0)
		ReactorPage.on_attack_landed(c, b, 1.0)
	check(a.hp == hp and b.hp < other, "Overload cooldown is per target")
	Game.match_time += 20.0
	ReactorPage.on_attack_landed(c, a, 1.0)
	Game.match_time += 3.1
	for i in 2:
		ReactorPage.on_ability_cast(c, q)
		ReactorPage.on_ability_hit(c, a, q, 1.0)
	check(a.hp == hp, "Old hit ages out of the three-second window")
	ReactorPage.on_attack_landed(c, a, 1.0)
	check(a.hp < hp, "Overload counts fresh casts of the same ability")

	_equip(c, "long_fuse")
	b.global_position.x = 7.0
	check(_mult(c, b, true) == 1.0, "Long Fuse requires more than seven meters")
	b.global_position.x += 0.1
	check(_mult(c, b) == 1.0 and is_equal_approx(_mult(c, b, true), 1.07), "Long Fuse affects only distant abilities")

	_equip(c, "mana_furnace")
	hp = b.hp
	ReactorPage.on_mana_spent(c, 199.0)
	ReactorPage.on_ability_hit(c, b, w, 1.0)
	check(hp == b.hp, "Furnace needs a full charge")
	ReactorPage.on_mana_spent(c, 201.0)
	ReactorPage.on_attack_landed(c, b, 1.0)
	ReactorPage.on_ability_hit(c, minion, q, 1.0)
	ReactorPage.on_ability_cast(c, q)
	ReactorPage.on_ability_hit(c, b, q, 1.0)
	ReactorPage.on_ability_hit(c, b, q, 1.0)
	check(is_equal_approx(hp - b.hp, c.max_mana * 0.05), "Furnace spends one charge per ability")
	ReactorPage.on_ability_cast(c, q)
	ReactorPage.on_ability_hit(c, b, q, 1.0)
	check(is_equal_approx(hp - b.hp, c.max_mana * 0.1), "Furnace carries surplus mana forward")
	ReactorPage.on_mana_spent(c, 400.0)
	ReactorPage.on_ability_cast(c, w)
	ReactorPage.on_ability_hit(c, b, w, 1.0)
	ReactorPage.on_ability_hit(c, b, q, 1.0)
	check(ReactorPage.state(c).furnace_mana == 200.0, "Lingering Q cannot spend again after W")
	c.puppet = true
	ReactorPage.on_ability_cast(c, q)
	ReactorPage.on_ability_hit(c, b, q, 1.0)
	check(ReactorPage.state(c).furnace_mana == 200.0, "Client puppets do not process module hits")
	c.puppet = false
	_equip(c, "mana_furnace")
	c.max_mana = 0.0
	ReactorPage.on_mana_spent(c, 200.0)
	check(not ReactorPage.state(c).has("furnace_mana"), "Manaless Voyagers cannot charge Furnace")
	check(cues.size() == 9, "All nine modules emit Reactor cues")
	check(targets == {"afterburner": a, "clean_exit": a, "lone_signal": a, "grinder": a,
			"overload": a, "long_fuse": b, "mana_furnace": b}, "Only targeted cues carry their victim")
	for stasis in [false, true]:
		_check_invalid_hit(c, a, b, q, stasis)


func _check_invalid_hit(c: Champion, a: Champion, b: Champion, q: AbilityData, stasis: bool) -> void:
	var condition := "stasis" if stasis else "dead"
	cues.clear()
	b.hp = b.max_hp
	_equip(c, "overload")
	for i in 2:
		ReactorPage.on_attack_landed(c, a, 10.0)
	a.alive = stasis
	a.stasis_time = 1.0 if stasis else 0.0
	ReactorPage.on_attack_landed(c, a, 10.0)
	var row: Dictionary = ReactorPage.state(c).overload[a.get_instance_id()]
	check(not cues.has("overload") and row.ready == -INF, "No Overload cooldown or cue on " + condition)

	_equip(c, "afterburner")
	ReactorPage.on_self_moved(c, 2.0)
	ReactorPage.on_attack_landed(c, a, 10.0)
	check(not cues.has("afterburner") and not ReactorPage.state(c).has("afterburner"), "No Afterburner spend on " + condition)
	var hp := b.hp
	ReactorPage.on_attack_landed(c, b, 10.0)
	check(b.hp < hp, "Afterburner stays armed after " + condition)

	_equip(c, "mana_furnace")
	ReactorPage.on_mana_spent(c, 200.0)
	ReactorPage.on_ability_cast(c, q)
	ReactorPage.on_ability_hit(c, a, q, 10.0)
	check(not cues.has("mana_furnace") and ReactorPage.state(c).furnace_mana == 200.0, "No Furnace spend on " + condition)
	hp = b.hp
	ReactorPage.on_ability_hit(c, b, q, 10.0)
	check(b.hp < hp, "Same cast can spend Furnace on a living target after " + condition)

	_equip(c, "field_welder")
	ReactorPage.on_attack_landed(c, a, 10.0)
	check(ReactorPage.state(c).get("welder_last") == Game.match_time, "Welder still records combat on " + condition)
	a.alive = true
	a.stasis_time = 0.0
