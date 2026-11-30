extends Node
## Headless test for Codito's Cloak, Sword of Snow, Mask of Marples and Zerus
## Blade. Run from the project folder:
##   godot --headless --path . res://tests/named_items_smoke.tscn
## 1. Data: each is a buyable, unique completed item with an icon, a recipe of
##    components or Advanced items that costs less than the item, the stats its role needs,
##    a passive, and a place in the shop's completed row and in bot builds.
## 2. In a match, each passive does what its tooltip says:
##    Codito's Cloak: energy hits strip 15 energy resist for 4 s (no stacking).
##    Zerus Blade: the first energy hit every 8 s adds 60 + 30% NRG energy damage.
##    Sword of Snow: kinetic hits slow 25% for 1.5 s, once every 4 s.
##    Mask of Marples: hits from enemy champions stack +6 armor and energy
##    resist, up to 5, and fall off 4 s after the last hit.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const ITEMS := {
	"codito_cloak": ["Codito's Cloak", "energy_shred", "energy_pen"],
	"sword_of_snow": ["Sword Of Snow", "frost_slow", "attack_damage"],
	"mask_of_marples": ["Mask Of Marples", "stacking_resist", "max_hp"],
	"zerus_blade": ["Zerus Blade", "energy_burst", "ability_power"],
}
const BOT_CLASS := {
	"codito_cloak": "Mage", "zerus_blade": "Mage", "sword_of_snow": "Fighter", "mask_of_marples": "Tank",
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
	return absf(a - b) < 0.05


func _run() -> void:
	_check_data()
	await _check_match()


func _check_data() -> void:
	print("\n== Items")
	var completed := Shop.items_by_tier("completed")
	for id in ITEMS:
		var it := Shop.get_item(id)
		var want: Array = ITEMS[id]
		_check(it != null, "%s exists" % id)
		if it == null:
			continue
		_check(it.display_name == want[0] and it.tier == "completed" and it.purchasable and it.unique,
				"%s is a buyable, unique completed item" % it.display_name)
		_check(it.icon != null and it.icon.get_width() == it.icon.get_height(), "%s has a square icon" % it.display_name)
		_check(it.effect == want[1] and not it.description.is_empty() and not it.identity.is_empty(),
				"%s has the %s passive and a tooltip" % [it.display_name, want[1]])
		_check(it.stat(want[2]) > 0.0, "%s gives %s (%s)" % [it.display_name, want[2], it.stat_text()])
		var parts := 0
		var real := true
		for cid in it.recipe:
			var c := Shop.get_item(cid)
			real = real and c != null and c.tier in ["component", "advanced"]
			parts += c.cost if c != null else 100000
		_check(real and it.recipe.size() >= 2 and it.cost > parts, "%s builds from components or Advanced items (%d > %d)" % [it.display_name, it.cost, parts])
		_check(completed.has(it), "%s is in the shop's completed row" % it.display_name)
		_check(Shop.rules().recommended_builds[BOT_CLASS[id]].has(id), "%s bots buy %s" % [BOT_CLASS[id], it.display_name])
	var cloak := Shop.get_item("codito_cloak")
	_check(cloak.stat_text().contains("15% energy pen"), "Codito's Cloak reads 15%% energy pen (%s)" % cloak.stat_text())
	var mask := Shop.get_item("mask_of_marples")
	_check(mask.armor > 0.0 and mask.energy_resist > 0.0, "Mask of Marples gives both resists")


func _champ(team: int, file: String):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team and u.data.resource_path.ends_with(file):
			return u
	return null


func _fresh(c) -> void:
	for i in Inventory.ITEM_SLOTS:
		c.inventory.slots[i] = null
	c.timed_stats.clear()
	c.inventory.resist_stacks = 0
	c.slow_time = 0.0
	c.slow_pct = 0.0
	c.recalculate_stats()
	c.hp = c.max_hp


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

	print("\n== In a match")
	var glass = _champ(Game.TEAM_BLUE, "glass.tres")
	var flashpoint = _champ(Game.TEAM_RED, "flashpoint.tres")
	_check(glass != null and flashpoint != null, "Voyagers spawned")
	if glass == null or flashpoint == null:
		return

	# Codito's Cloak
	_fresh(glass)
	_fresh(flashpoint)
	flashpoint.inventory.add(Shop.get_item("codito_cloak"))
	flashpoint.recalculate_stats()
	var er0: float = glass.energy_resist
	glass.take_damage(10.0, flashpoint, Unit.DMG_KINETIC)
	_check(_near(glass.energy_resist, er0), "Codito's Cloak: kinetic hits don't strip energy resist")
	glass.take_damage(10.0, flashpoint, Unit.DMG_ENERGY)
	_check(_near(glass.energy_resist, er0 - 15.0), "Codito's Cloak: an energy hit strips 15 energy resist (%.1f -> %.1f)" % [er0, glass.energy_resist])
	glass.take_damage(10.0, flashpoint, Unit.DMG_ENERGY)
	_check(_near(glass.energy_resist, er0 - 15.0), "Codito's Cloak: the shred doesn't stack")
	Game.match_time += 4.5
	glass._tick_relic_state()
	_check(_near(glass.energy_resist, er0), "Codito's Cloak: the shred wears off after 4 s")

	# Zerus Blade
	_fresh(glass)
	_fresh(flashpoint)
	flashpoint.inventory.add(Shop.get_item("zerus_blade"))
	flashpoint.recalculate_stats()
	var ap: float = flashpoint.ability_power
	var hp0: float = glass.hp
	glass.take_damage(100.0, flashpoint, Unit.DMG_ENERGY)
	var want: float = flashpoint.damage_after_resist(100.0 + 60.0 + 0.3 * ap, glass, Unit.DMG_ENERGY)
	_check(_near(hp0 - glass.hp, want), "Zerus Blade: first energy hit adds 60 + 30%% NRG (%.1f, want %.1f)" % [hp0 - glass.hp, want])
	hp0 = glass.hp
	glass.take_damage(100.0, flashpoint, Unit.DMG_ENERGY)
	_check(_near(hp0 - glass.hp, flashpoint.damage_after_resist(100.0, glass, Unit.DMG_ENERGY)), "Zerus Blade: no second burst within 8 s")
	flashpoint.inventory.tick(8.1)
	hp0 = glass.hp
	glass.take_damage(100.0, flashpoint, Unit.DMG_KINETIC)
	_check(_near(hp0 - glass.hp, flashpoint.damage_after_resist(100.0, glass, Unit.DMG_KINETIC)), "Zerus Blade: kinetic hits don't trigger it")
	hp0 = glass.hp
	glass.take_damage(100.0, flashpoint, Unit.DMG_ENERGY)
	_check(hp0 - glass.hp > flashpoint.damage_after_resist(150.0, glass, Unit.DMG_ENERGY), "Zerus Blade: ready again after 8 s")

	# Sword of Snow
	_fresh(glass)
	_fresh(flashpoint)
	glass.inventory.add(Shop.get_item("sword_of_snow"))
	glass.recalculate_stats()
	flashpoint.take_damage(10.0, glass, Unit.DMG_ENERGY)
	_check(flashpoint.slow_time <= 0.0, "Sword of Snow: energy hits don't slow")
	flashpoint.take_damage(10.0, glass, Unit.DMG_KINETIC)
	_check(_near(flashpoint.slow_pct, 0.25) and _near(flashpoint.slow_time, 1.5), "Sword of Snow: a kinetic hit slows 25%% for 1.5 s (%.2f, %.2f)" % [flashpoint.slow_pct, flashpoint.slow_time])
	flashpoint.slow_time = 0.0
	flashpoint.slow_pct = 0.0
	flashpoint.take_damage(10.0, glass, Unit.DMG_KINETIC)
	_check(flashpoint.slow_time <= 0.0, "Sword of Snow: once every 4 s")
	glass.inventory.tick(4.1)
	flashpoint.take_damage(10.0, glass, Unit.DMG_KINETIC)
	_check(flashpoint.slow_time > 0.0, "Sword of Snow: slows again after 4 s")

	# Mask of Marples
	_fresh(glass)
	_fresh(flashpoint)
	glass.max_hp = 100000.0
	glass.inventory.add(Shop.get_item("mask_of_marples"))
	glass.recalculate_stats()
	glass.hp = glass.max_hp
	var ar0: float = glass.armor
	er0 = glass.energy_resist
	glass.take_damage(10.0, flashpoint, Unit.DMG_KINETIC)
	_check(_near(glass.armor, ar0 + 6.0) and _near(glass.energy_resist, er0 + 6.0), "Mask of Marples: a Voyager hit adds 6 armor and 6 energy resist")
	for i in 8:
		glass.take_damage(10.0, flashpoint, Unit.DMG_ENERGY)
	_check(_near(glass.armor, ar0 + 30.0) and _near(glass.energy_resist, er0 + 30.0) and glass.inventory.resist_stacks == 5,
			"Mask of Marples: caps at 5 stacks (+%.0f armor)" % (glass.armor - ar0))
	var m := Minion.new()
	m.configure("melee", Game.TEAM_RED)
	Game.world.add_child(m)
	await _frames()
	Game.match_time += 4.5
	glass._tick_relic_state()
	glass.inventory.tick(0.0)
	_check(_near(glass.armor, ar0) and glass.inventory.resist_stacks == 0, "Mask of Marples: stacks fall off 4 s after the last hit")
	glass.take_damage(10.0, m, Unit.DMG_KINETIC)
	_check(_near(glass.armor, ar0), "Mask of Marples: minion hits don't stack it")
	m.queue_free()
