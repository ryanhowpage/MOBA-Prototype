extends Node
## Headless test for armor pen and energy pen, percent and flat. Run from the
## project folder:
##   godot --headless --path . res://tests/penetration_smoke.tscn
## 1. Math: percent pen applies first, then flat pen; the resist left never
##    drops below 0; each pen only works on its own damage type.
## 2. Data: the pen items exist, are buyable, have icons, sensible recipes and
##    tooltips; Hull Piercer and Fracture Emitter build from the new
##    components; bot and recommended builds use them; the item browser can
##    filter by every pen stat.
## 3. In a match: items add flat pen to a champion, and its hits land for the
##    damage the formula says; the HUD shows percent and flat pen.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const PEN_ITEMS := {
	"tungsten_slug": "flat_armor_pen", "quantum_shiv": "flat_armor_pen", "sabot_greaves": "flat_armor_pen",
	"phase_lens": "flat_energy_pen", "pulsar_focus": "flat_energy_pen", "overcharge_greaves": "flat_energy_pen",
}

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _near(a: float, b: float) -> bool:
	return absf(a - b) < 0.01


func _run() -> void:
	_check_math()
	_check_data()
	await _check_match()


func _check_math() -> void:
	print("\n== Formula")
	_check(_near(Unit.mitigate(100.0, 100.0, 0.0, 20.0), 100.0 / 1.8), "20 flat pen against 100 resist leaves 80")
	_check(_near(Unit.mitigate(100.0, 100.0, 0.5, 20.0), 100.0 / 1.3), "percent first, then flat: 100 * 50% - 20 = 30")
	_check(_near(Unit.mitigate(100.0, 10.0, 0.0, 20.0), 100.0), "flat pen can't push resist below 0")
	var src := Unit.new()
	var t := Unit.new()
	t.armor = 50.0
	t.energy_resist = 50.0
	src.flat_armor_pen = 20.0
	_check(_near(src.damage_after_resist(100.0, t, Unit.DMG_KINETIC), 100.0 / 1.3) and _near(src.damage_after_resist(100.0, t, Unit.DMG_ENERGY), 100.0 / 1.5), "flat armor pen only helps kinetic damage")
	src.flat_armor_pen = 0.0
	src.flat_energy_pen = 20.0
	_check(_near(src.damage_after_resist(100.0, t, Unit.DMG_ENERGY), 100.0 / 1.3) and _near(src.damage_after_resist(100.0, t, Unit.DMG_KINETIC), 100.0 / 1.5), "flat energy pen only helps energy damage")
	_check(_near(src.damage_after_resist(100.0, t, Unit.DMG_TRUE), 100.0), "true damage stays true")
	src.free()
	t.free()


func _check_data() -> void:
	print("\n== Items")
	for id in PEN_ITEMS:
		var it := Shop.get_item(id)
		var field: String = PEN_ITEMS[id]
		_check(it != null and it.purchasable and it.icon != null and it.stat(field) > 0.0, "%s exists, is buyable, has an icon and %s" % [id, field])
		if it == null:
			continue
		var want := "kinetic pen" if field == "flat_armor_pen" else "energy pen"
		_check(it.stat_text().contains("+%d %s" % [int(it.stat(field)), want]), "%s tooltip: %s" % [id, it.stat_text()])
		var parts := 0
		for cid in it.recipe:
			var c := Shop.get_item(cid)
			parts += c.cost if c != null else 100000
		_check(it.recipe.is_empty() or it.cost > parts, "%s costs more than its parts (%d > %d)" % [id, it.cost, parts])
	_check(Shop.get_item("sabot_greaves").unique_group == "boots" and Shop.get_item("overcharge_greaves").unique_group == "boots", "both pen boots are boots")
	_check(Shop.get_item("armor_breaker").recipe.has("tungsten_slug") and Shop.get_item("fracture_emitter").recipe.has("phase_lens"), "Hull Piercer and Fracture Emitter build from the new components")
	_check(Shop.get_item("armor_breaker").stat_text().contains("35% kinetic pen") and Shop.get_item("fracture_emitter").stat_text().contains("35% energy pen"), "percent pen reads as a percent")
	var filters := []
	for tab in ShopPanel.STAT_TABS:
		filters.append_array(tab[2])
	_check(filters.has("armor_pen") and filters.has("flat_armor_pen") and filters.has("energy_pen") and filters.has("flat_energy_pen"), "the shop and item browser stat rail covers all four pen stats")

	print("\n== Builds")
	var r := Shop.rules()
	_check(r.recommended_builds["Assassin"].has("quantum_shiv"), "Assassin bots buy Quantum Shiv")
	_check(r.recommended_builds["Mage"].any(func(id): return Shop.get_item(id).energy_pen > 0.0), "Mage bots buy a percent energy pen item")
	var builds: ChampionBuilds = load("res://data/items/champion_builds.tres")
	var used := {}
	for c in builds.builds:
		for p in builds.builds[c]:
			for id in ChampionBuilds.path_items(p):
				if PEN_ITEMS.has(id):
					used[id] = true
	var completed := PEN_ITEMS.keys().filter(func(id): return Shop.get_item(id).tier == "completed")
	_check(completed.all(func(id): return used.has(id)), "every completed pen item appears in a recommended path (%s)" % str(used.keys()))


func _champ(team: int, file: String):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team and u.data.resource_path.ends_with(file):
			return u
	return null


func _check_match() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	setup.blue_team = [load("res://data/glass.tres")]
	setup.red_team = [load("res://data/flashpoint.tres")]
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames()
	# These checks use exact base numbers: no Reactor page.
	for u in Game.units:
		if u is Champion:
			u.reactor_page = {}
			u.recalculate_stats()

	print("\n== In a match")
	var glass = _champ(Game.TEAM_BLUE, "glass.tres")
	var flashpoint = _champ(Game.TEAM_RED, "flashpoint.tres")
	_check(glass != null and flashpoint != null, "Voyagers spawned")
	if glass == null or flashpoint == null:
		return
	glass.inventory.add(Shop.get_item("quantum_shiv"))
	glass.inventory.add(Shop.get_item("sabot_greaves"))
	glass.inventory.add(Shop.get_item("armor_breaker"))
	glass.recalculate_stats()
	_check(_near(glass.flat_armor_pen, 30.0) and _near(glass.armor_pen, 0.35) and _near(glass.flat_energy_pen, 0.0), "Quantum Shiv + Sabot Thrusters + Hull Piercer: 30 flat and 35%% armor pen (%s, %s)" % [glass.flat_armor_pen, glass.armor_pen])
	flashpoint.inventory.add(Shop.get_item("pulsar_focus"))
	flashpoint.recalculate_stats()
	_check(_near(flashpoint.flat_energy_pen, 18.0) and _near(flashpoint.flat_armor_pen, 0.0), "Pulsar Focus: 18 flat energy pen")

	var m := Minion.new()
	m.configure("melee", Game.TEAM_RED)
	Game.world.add_child(m)
	m.global_position = Vector3(0, 0, 30)
	await _frames()
	m.max_hp = 100000.0
	m.hp = m.max_hp
	m.armor = 100.0
	m.energy_resist = 100.0
	var hp0: float = m.hp
	AbilityRunner.hit(glass, m, 100.0, glass.abilities["Q"])
	var want := 100.0 * 100.0 / (100.0 + 100.0 * 0.65 - 30.0)
	_check(_near(hp0 - m.hp, want), "Glass's Phase Knife through 100 armor: %.1f (want %.1f)" % [hp0 - m.hp, want])
	hp0 = m.hp
	AbilityRunner.hit(flashpoint, m, 100.0, flashpoint.abilities["W"])
	want = 100.0 * 100.0 / (100.0 + 100.0 - 18.0)
	_check(_near(hp0 - m.hp, want), "Flashpoint's Plasma Bolt through 100 energy resist: %.1f (want %.1f)" % [hp0 - m.hp, want])

	var panel = get_tree().root.find_children("*", "ChampionPanel", true, false)
	_check(not panel.is_empty() and panel[0]._pen_text(0.3, 25.0) == "30%+25" and panel[0]._pen_text(0.0, 15.0) == "15", "the HUD writes percent and flat pen as 30%+25 / 15")
