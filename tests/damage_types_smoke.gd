extends Node
## Headless test for damage types and energy resist. Run from the project folder:
##   godot --headless --path . res://tests/damage_types_smoke.tscn
## 1. Data: every champion has energy resist and growth by class; every
##    ability and bonus-damage passive that deals damage names its type
##    (energy when it scales mostly with Energy); the energy resist items exist,
##    are buyable, have icons and sensible recipes; the bot swap lists point
##    at real items.
## 2. Math: armor only cuts kinetic damage, energy resist only cuts energy,
##    true damage ignores both; penetration only works on its own type.
## 3. In a match: champion stats include energy resist (base, growth, items,
##    Fracture Emitter's energy pen); ability hits, towers and minions deal
##    the right type; tooltips name the type; bots swap armor items for
##    energy resist ones against an energy-heavy team.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

# Approved Zerus design v2 gives this Mage/Assassin hybrid Assassin resist growth.
## Klaxon (Engage/Tank) keeps the approved design PDF's 33 +2.0 (between the two classes).
const VOYAGER_RESIST := {"Gemini": [30.0, 1.4], "Zerus": [30.0, 1.25], "Strafe": [28.0, 1.25], "Sharkbite": [30.0, 1.25], "Klaxon": [33.0, 2.0], "Flyby": [32.0, 1.6],
	# Batch 12, from the approved designs.
	"Compactor": [31.0, 1.9], "Matriarch": [34.0, 2.1], "Wingman": [30.0, 1.5], "Torpor": [32.0, 1.6],
	"Maser": [30.0, 1.1], "Retrograde": [32.0, 1.3], "Infall": [33.0, 1.4], "Stoker": [32.0, 1.6],
	"Hoo-Ahn": [28.0, 1.4]}
## Energy by design although their KIN ratio is the higher one.
const ENERGY_BY_DESIGN := ["Long Pulse"]
const CLASS_RESIST := {
	"Tank": [32.0, 2.0], "Engage": [32.0, 1.75], "Fighter": [32.0, 1.5],
	"Warden": [30.0, 1.75], "Assassin": [30.0, 1.25], "Mage": [30.0, 1.0],
	"Enchanter": [30.0, 1.0], "Marksman": [28.0, 1.0],
}
const NEW_ITEMS := ["faraday_weave", "insulated_greaves", "faraday_shroud", "nebula_veil", "polarity_edge"]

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
	_check_data()
	_check_math()
	await _check_match()


# ------------------------------------------------------------------ data

## Scales with Pace alone (Meridian's Waypoint): no KIN or NRG ratio to
## infer a type from, so the data's own tag stands (energy, by design).
func _pace_only(a: AbilityData) -> bool:
	return a.pace_ratio > 0.0 and a.ap_ratio <= 0.0 and a.ad_ratio <= 0.0 and a.bonus_ad_ratio <= 0.0

## Scales with health alone (Geyser, Matriarch): no KIN or NRG ratio to infer
## a type from, so the data's own tag stands (energy, by design).
func _health_only(a: AbilityData) -> bool:
	return (a.bonus_hp_damage > 0.0 or a.max_hp_ratio > 0.0) and a.ap_ratio <= 0.0 and a.ad_ratio <= 0.0 and a.bonus_ad_ratio <= 0.0

## Flat damage with no ratio at all in a kit whose other damage is all energy
## (Bivouac's Bounce, Ferrite's Rail Slide): energy, like the rest of the kit.
func _flat_in_energy_kit(a: AbilityData, d: ChampionData) -> bool:
	if a.damage_type != "energy" or a.ap_ratio > 0.0 or a.ad_ratio > 0.0 or a.bonus_ad_ratio > 0.0:
		return false
	var others := d.abilities.filter(func(o): return o != a and o.deals_damage())
	return not others.is_empty() and others.all(func(o): return o.ap_ratio > o.ad_ratio + o.bonus_ad_ratio)

func _check_data() -> void:
	print("\n== Voyager and ability data")
	for d in ChampionSelect.find_champions():
		var want: Array = VOYAGER_RESIST.get(d.display_name, CLASS_RESIST.get(d.champion_class, []))
		_check(not want.is_empty() and _near(d.energy_resist, want[0]) and _near(d.energy_resist_per_level, want[1]),
			"%s (%s): %d energy resist +%s per level" % [d.display_name, d.champion_class, int(d.energy_resist), AbilityText._n(d.energy_resist_per_level)])
		var untagged := PackedStringArray()
		var wrong := PackedStringArray()
		for a in d.abilities:
			if not a.deals_damage():
				continue
			if a.damage_type == "auto":
				untagged.append(a.display_name)
			elif a.damage_type != "true" and not a.display_name in ENERGY_BY_DESIGN and not _pace_only(a) and not _health_only(a) and not _flat_in_energy_kit(a, d) and a.damage_type_id() != (Unit.DMG_ENERGY if a.ap_ratio > a.ad_ratio + a.bonus_ad_ratio else Unit.DMG_KINETIC):
				wrong.append(a.display_name)
		var p: PassiveData = d.passive
		if p != null and p.effect == "bonus_damage" and p.damage_type == "auto":
			untagged.append(p.display_name)
		_check(untagged.is_empty(), "%s: every damaging ability names its damage type %s" % [d.display_name, "" if untagged.is_empty() else str(untagged)])
		_check(wrong.is_empty(), "%s: Energy abilities are energy and Kinetic abilities kinetic %s" % [d.display_name, "" if wrong.is_empty() else str(wrong)])
	var flashpoint: ChampionData = load("res://data/flashpoint.tres")
	var beepis: ChampionData = load("res://data/beepis.tres")
	_check(flashpoint.energy_damage_share() > 0.55, "Flashpoint deals mostly energy damage (%.2f)" % flashpoint.energy_damage_share())
	_check(beepis.energy_damage_share() < 0.3, "Beepis deals mostly kinetic damage (%.2f)" % beepis.energy_damage_share())

	print("\n== Energy resist items")
	for id in NEW_ITEMS:
		var it := Shop.get_item(id)
		_check(it != null and it.purchasable and it.energy_resist > 0.0 and it.icon != null, "%s exists, is buyable, has energy resist and an icon" % id)
		if it == null:
			continue
		var parts := 0
		for cid in it.recipe:
			var c := Shop.get_item(cid)
			_check(c != null, "%s: component %s exists" % [id, cid])
			parts += c.cost if c != null else 0
		_check(it.recipe.is_empty() or it.cost > parts, "%s costs more than its components (%d > %d)" % [id, it.cost, parts])
		_check(it.stat_text().contains("Energy Resist"), "%s tooltip lists Energy Resist: %s" % [id, it.stat_text()])
	_check(Shop.get_item("insulated_greaves").unique_group == "boots", "Insulated Thrusters are boots")
	_check(Shop.builds_into("faraday_weave").size() >= 4, "Faraday Weave builds into %d items" % Shop.builds_into("faraday_weave").size())
	var fe := Shop.get_item("fracture_emitter")
	_check(fe.energy_pen > 0.0 and fe.armor_pen == 0.0 and fe.stat_text().contains("energy pen"), "Fracture Emitter gives energy pen, not armor pen")
	var adjusted := ["iron_buckler", "last_stand_aegis", "interceptor_harness", "hardlight_cocoon"]
	var with_er := adjusted.filter(func(id): return Shop.get_item(id).energy_resist > 0.0)
	_check(with_er.size() == adjusted.size(), "defensive items with armor also give energy resist: %s" % str(with_er))
	var r := Shop.rules()
	var bad := []
	for swaps in [r.energy_swaps, r.kinetic_swaps]:
		for k in swaps:
			var a := Shop.get_item(k)
			var b := Shop.get_item(swaps[k])
			if a == null or b == null or a.unique_group != b.unique_group:
				bad.append("%s->%s" % [k, swaps[k]])
	_check(not r.energy_swaps.is_empty() and bad.is_empty(), "bot swap lists name real items of the same group %s" % ("" if bad.is_empty() else str(bad)))
	for cls in r.recommended_builds:
		var ids: Array = r.recommended_builds[cls]
		for id in ids:
			if Shop.get_item(id) == null:
				_check(false, "%s build: %s is a real item" % [cls, id])
	var tank_er: bool = r.recommended_builds["Tank"].any(func(id): return Shop.get_item(id).energy_resist > 0.0)
	_check(tank_er, "the Tank bot build buys energy resist")


# ------------------------------------------------------------------ math

func _check_math() -> void:
	print("\n== Mitigation")
	var src := Unit.new()
	var t := Unit.new()
	t.armor = 100.0
	t.energy_resist = 50.0
	_check(_near(src.damage_after_resist(100.0, t, Unit.DMG_KINETIC), 50.0), "100 armor halves kinetic damage")
	_check(_near(src.damage_after_resist(100.0, t, Unit.DMG_ENERGY), 100.0 / 1.5), "50 energy resist cuts energy damage to 2/3")
	_check(_near(src.damage_after_resist(100.0, t, Unit.DMG_TRUE), 100.0), "true damage ignores both")
	_check(_near(src.damage_after_armor(100.0, t), 50.0), "damage_after_armor still means kinetic")
	src.energy_pen = 0.5
	_check(_near(src.damage_after_resist(100.0, t, Unit.DMG_ENERGY), 80.0) and _near(src.damage_after_resist(100.0, t, Unit.DMG_KINETIC), 50.0), "energy pen only pierces energy resist")
	src.energy_pen = 0.0
	src.armor_pen = 0.5
	_check(_near(src.damage_after_resist(100.0, t, Unit.DMG_KINETIC), 100.0 / 1.5) and _near(src.damage_after_resist(100.0, t, Unit.DMG_ENERGY), 100.0 / 1.5), "armor pen only pierces armor")
	for pair in [["thermite_tag", "energy"], ["salvage_claw", "kinetic"]]:
		var sp := Spells.by_id(pair[0])
		var text := Spells.describe(sp, 1) if sp != null else ""
		_check(sp != null and sp.damage_type_name() == pair[1] and text.replace("\n", " ").contains(pair[1] + " damage"), "%s deals %s damage and says so: %s" % [pair[0], pair[1], text.replace("\n", " ")])
	_check(Unit.damage_type_from("energy") == Unit.DMG_ENERGY and Unit.damage_type_from("TRUE") == Unit.DMG_TRUE and Unit.damage_type_from("") == Unit.DMG_KINETIC, "damage type names map to types")
	var auto := AbilityData.new()
	auto.ap_ratio = 0.5
	_check(auto.damage_type_id() == Unit.DMG_ENERGY, "an untagged Energy ability counts as energy")
	auto.ad_ratio = 0.6
	_check(auto.damage_type_id() == Unit.DMG_KINETIC, "an untagged Kinetic ability counts as kinetic")
	src.free()
	t.free()


# ------------------------------------------------------------------ match

func _champ(team: int, file: String):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team and u.data.resource_path.ends_with(file):
			return u
	return null


func _check_match() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var flashpoint: ChampionData = load("res://data/flashpoint.tres")
	var beepis: ChampionData = load("res://data/beepis.tres")
	var ballast: ChampionData = load("res://data/ballast.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	setup.blue_team = [ballast, beepis]
	setup.red_team = [flashpoint, load("res://data/corona.tres")]
	Game.picked_champion = ballast
	Game.picked_team_size = 2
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

	print("\n== Voyager stats")
	var tank = _champ(Game.TEAM_BLUE, "ballast.tres")
	var mark = _champ(Game.TEAM_BLUE, "beepis.tres")
	var mage = _champ(Game.TEAM_RED, "flashpoint.tres")
	_check(tank != null and mark != null and mage != null, "Voyagers spawned")
	if tank == null or mark == null or mage == null:
		return
	_check(_near(tank.energy_resist, ballast.energy_resist), "Ballast starts with %d energy resist" % int(tank.energy_resist))
	var er0: float = tank.energy_resist
	tank.gain_xp(tank.xp_to_next() + 1.0)
	_check(tank.level == 2 and _near(tank.energy_resist - er0, ballast.energy_resist_per_level), "a level adds %s energy resist" % AbilityText._n(tank.energy_resist - er0))
	er0 = tank.energy_resist
	var ar0: float = tank.armor
	tank.inventory.add(Shop.get_item("faraday_shroud"))
	tank.recalculate_stats()
	_check(_near(tank.energy_resist - er0, 55.0) and _near(tank.armor, ar0), "Faraday Shroud adds 55 energy resist and no armor")
	mage.inventory.add(Shop.get_item("fracture_emitter"))
	mage.recalculate_stats()
	_check(_near(mage.energy_pen, 0.35) and _near(mage.armor_pen, 0.0), "Fracture Emitter gives 35% energy pen")

	print("\n== Hits by type")
	# A fresh enemy minion as the target, so no passive or bond adds damage.
	var m := Minion.new()
	m.configure("melee", Game.TEAM_RED)
	Game.world.add_child(m)
	m.global_position = Vector3(0, 0, 30)
	await _frames()
	m.armor = 100.0
	m.energy_resist = 300.0
	m.max_hp = 100000.0
	m.hp = m.max_hp
	var q: AbilityData = mark.abilities["Q"]
	var hp0: float = m.hp
	AbilityRunner.hit(mark, m, 100.0, q)
	_check(q.damage_type == "kinetic" and _near(hp0 - m.hp, 50.0), "Beepis's Rail Spike is kinetic: 100 hits 100 armor for 50 (%.1f)" % (hp0 - m.hp))
	m.energy_resist = 100.0
	var w: AbilityData = mage.abilities["W"]
	hp0 = m.hp
	AbilityRunner.hit(mage, m, 100.0, w)
	var want := 100.0 * 100.0 / (100.0 + 100.0 * 0.65)
	_check(w.damage_type == "energy" and _near(hp0 - m.hp, want), "Flashpoint's Plasma Bolt is energy, through 35%% energy pen: %.1f (want %.1f)" % [hp0 - m.hp, want])
	hp0 = m.hp
	m.take_damage(100.0, null, Unit.DMG_TRUE)
	_check(_near(hp0 - m.hp, 100.0), "true damage lands in full")
	_check(AbilityText.effect(w).contains("energy damage") and AbilityText.effect(q).contains("kinetic damage"), "tooltips name the damage type")
	_check(AbilityText.describe(w, mage, 1).contains("energy damage"), "the in-match tooltip names it too")
	_check(ChampionBrowser.damage_profile(flashpoint) == "Energy" and ChampionBrowser.damage_profile(beepis) == "Kinetic", "the Voyagers screen says Flashpoint deals energy and Beepis kinetic")

	print("\n== Towers and minions")
	var tower: Tower = null
	for u in Game.units:
		if u is Tower and is_instance_valid(u):
			tower = u
			break
	_check(tower != null and tower.attack_damage_type == Unit.DMG_ENERGY and tower.energy_resist > 0.0, "towers shoot energy and have energy resist")
	var caster := Minion.new()
	caster.configure("caster", Game.TEAM_RED)
	var melee := Minion.new()
	melee.configure("melee", Game.TEAM_RED)
	var cannon := Minion.new()
	cannon.configure("cannon", Game.TEAM_RED)
	_check(caster.attack_damage_type == Unit.DMG_ENERGY and melee.attack_damage_type == Unit.DMG_KINETIC and cannon.attack_damage_type == Unit.DMG_KINETIC, "caster minions deal energy; melee and cannon kinetic")
	_check(cannon.energy_resist > 0.0, "cannon minions have energy resist")
	if tower != null:
		var want_share: float = cannon.max_hp * 0.14
		var got: float = tower.damage_after_resist(tower._attack_damage_against(cannon), cannon, tower.attack_damage_type)
		_check(_near(got, want_share), "a tower shot still takes 14%% of a cannon's health (%.1f)" % got)
	caster.free()
	melee.free()
	cannon.free()
	# Away from the fountain, so its healing doesn't count.
	tank.global_position = Vector3(4, 0, 30)
	await _frames()
	hp0 = tank.hp
	tank.shield = 0.0
	tank.hp_regen = 0.0
	var proj := Projectile.new()
	proj.setup(mage, tank, 100.0, 30.0, Color.WHITE)
	proj.damage_type = Unit.DMG_ENERGY
	Game.world.add_child(proj)
	proj.global_position = tank.global_position + Vector3(0, 1, 0)
	await _frames(3)
	var want_proj: float = 100.0 * 100.0 / (100.0 + tank.energy_resist * 0.65)
	_check(_near(hp0 - tank.hp, want_proj), "an energy projectile is cut by energy resist (%.1f, want %.1f)" % [hp0 - tank.hp, want_proj])

	print("\n== Bot builds")
	_check(Shop.enemy_energy_share(tank) > 0.55, "blue's enemies (Flashpoint, Corona) deal mostly energy (%.2f)" % Shop.enemy_energy_share(tank))
	var tank_build := Shop.recommended_build(tank)
	_check(tank_build.has("insulated_greaves") and not tank_build.has("plated_greaves"), "against them the Tank bot buys Insulated Thrusters: %s" % str(tank_build))
	_check(tank_build.count("faraday_shroud") == 1 and tank_build.has("bulwark_plate"), "it keeps Hullplate Armor when Faraday Shroud is already in the build")
	_check(Shop.enemy_energy_share(mage) < 0.55, "red's enemies (Ballast, Beepis) are mixed (%.2f)" % Shop.enemy_energy_share(mage))
	_check(Shop.swap_items(["plated_greaves", "bulwark_plate"], Shop.rules().energy_swaps) == ["insulated_greaves", "faraday_shroud"], "swap_items turns armor into energy resist")
	_check(Shop.swap_items(["faraday_shroud", "bulwark_plate"], Shop.rules().energy_swaps) == ["faraday_shroud", "bulwark_plate"], "swap_items never lists an item twice")
