extends Node3D

var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func champion(path: String, team: int) -> Champion:
	var c := Champion.new()
	c.apply_data(load(path), team)
	add_child(c)
	return c


func minion() -> Minion:
	var creep := Minion.new()
	creep.configure("melee", Game.TEAM_RED)
	add_child(creep)
	return creep


func dash(shear: Champion, e: AbilityData) -> float:
	shear.position = Vector3.ZERO
	shear.hp = 100.0
	AbilityRunner.execute(shear, e, Vector3.RIGHT * 5.0)
	for i in 8:
		if shear.dashing:
			shear._tick_dash(0.05)
	return shear.hp - 100.0


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var shear := champion("res://data/shear.tres", Game.TEAM_BLUE)
	var foe := champion("res://data/glass.tres", Game.TEAM_RED)
	var creep := minion()
	var monster := Monster.new()
	monster.configure(CampData.new(), false)
	add_child(monster)
	var p := shear.data.passive
	for target in [foe, creep, monster]:
		target.armor = 50.0
		target.hp = 500.0
		target.shield = 5.0
		shear.hp = 100.0
		shear.on_ability_hit(target)
		var expected: float = (500.0 - target.hp) * (0.1 if target is Minion else 0.3)
		check(expected > 0.0 and is_equal_approx(shear.hp - 100.0, expected), "Molten Edge heals from post-shield health loss on " + target.unit_name)
		target.position = Vector3.RIGHT * 15.0
	foe.shield = 1000.0
	shear.hp = 100.0
	shear.on_ability_hit(foe)
	check(shear.hp == 100.0, "a fully shielded hit gives no heal")
	foe.shield = 0.0
	shear.wounded_time = 2.0
	shear.wound_strength = 0.5
	var hp0 := foe.hp
	shear._fire_passive(p, foe)
	check(is_equal_approx(shear.hp - 100.0, (hp0 - foe.hp) * 0.15), "wounds cut Molten Edge healing")
	shear.wounded_time = 0.0
	var e: AbilityData = shear.data.abilities[2].at_rank(4)
	var full := 55.0 + shear.max_hp * 0.03
	for target in [foe, creep, monster]:
		target.position = Vector3.RIGHT * 2.5
		hp0 = target.hp
		check(is_equal_approx(dash(shear, e), full * (0.4 if target is Minion else 1.0)), "one dash heal across repeated steps on " + target.unit_name)
		check(target.hp == hp0, "the dash deals no damage")
		target.position.x = 15.0
	var cues := []
	Game.fx.connect(func(kind, unit, _pos, info):
		if kind == "healed" and unit == shear:
			var event := FxDirector.describe(kind, unit, shear.global_position, info)
			cues.append(FxDirector.encode(event, func(_unit): return 1)))
	monster.position = Vector3(2.5, 0, e.pass_heal_radius + monster.radius * 0.5)
	check(is_equal_approx(dash(shear, e), full), "a dash clipping a monster's edge heals once")
	check(cues.size() == 1 and FxDirector.decode(cues.back(), func(_id): return shear).st == "shear:E", "the received heal cue identifies Shear E")
	monster.position.x = 15.0
	for i in 8:
		var extra := minion()
		extra.position = Vector3.RIGHT * (1.0 + 0.4 * i)
	check(is_equal_approx(dash(shear, e), full * 0.4 * 6.0), "six-unit dash heal cap")
	shear.wounded_time = 2.0
	check(is_equal_approx(dash(shear, e), full * 0.4 * 3.0), "wounds halve dash healing")
	shear.wounded_time = 0.0
	shear.ranks.E = 1
	shear.spawn_point = Vector3.RIGHT * 30.0
	shear.hp = shear.max_hp * 0.4
	shear.position = Vector3.ZERO
	var bot := BotAI.new()
	bot.champ = shear
	check(bot._try_healing_dash() and shear.dashing, "a hurt bot can dash through a safe wave")
	shear._on_stasis()
	check(not shear.dashing and shear._dash_heal == null and shear._dash_healed_units.is_empty(), "stasis clears interrupted dash healing")
	for u in Game.enemies_of(shear.team):
		if u is Minion or u.is_monster:
			u.position = shear.position
	shear.cooldowns.E = 0.0
	check(not bot._try_healing_dash(), "overlapping units cannot choose a dash direction")
	shear.start_dash(shear.position + Vector3.RIGHT, e.speed, Callable(), e)
	shear._dash_healed_units[foe] = true
	shear._on_death(null)
	check(shear._dash_heal == null and shear._dash_healed_units.is_empty(), "death clears interrupted dash healing")
	bot.free()
	print("Shear healing failures: ", failures)
	get_tree().quit(1 if failures else 0)
