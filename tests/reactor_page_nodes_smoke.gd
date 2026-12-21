extends Node
## Run headless with res://tests/reactor_page_nodes_smoke.tscn.
## Seed hooks directly so mutually exclusive options can be isolated without a draft.

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	Game.presentation = false
	check(_run(), "hook checks completed")
	print("reactor_page_nodes_smoke: %s" % ("OK" if failures == 0 else "%d FAILED" % failures))
	get_tree().quit(1 if failures else 0)


func _voyager(team: int) -> Champion:
	var c := Champion.new()
	var setup: MatchSetup = load("res://data/match_setup.tres")
	c.apply_data(setup.blue_team[0], team)
	add_child(c)
	c.reactor_page = ReactorPage.empty_page()
	return c


func _damage(c, target) -> float:
	return ReactorPage.damage_dealt_mult(c, target, 100.0, Unit.DMG_KINETIC, false)


func _run() -> bool:
	var c := _voyager(Game.TEAM_BLUE)
	var enemy := _voyager(Game.TEAM_RED)
	var ally := _voyager(Game.TEAM_BLUE)
	var nodes: Dictionary = c.reactor_page.nodes
	Game.match_time = 10.0
	check(_damage(c, enemy) == 1.0 and ReactorPage.spell_cooldown_mult(c) == 1.0
		and ReactorPageNodes.mana_regen_mult(c) == 1.0, "unselected effects are neutral")
	nodes.brawler = 1
	enemy.position.x = 3.0
	check(is_equal_approx(_damage(c, enemy), 1.04), "Brawler includes 3 m")
	enemy.position.x = 3.1
	check(_damage(c, enemy) == 1.0, "Brawler stops outside 3 m")
	nodes.finisher = 4
	enemy.hp = enemy.max_hp * 0.35
	check(_damage(c, enemy) == 1.0, "Finisher threshold stays fixed at four points")
	enemy.hp -= 1.0
	check(is_equal_approx(_damage(c, enemy), 1.06) and _damage(c, ally) == 1.0, "Finisher below threshold")
	nodes.tracer = 1
	ReactorPage.on_ability_hit(c, enemy, null, 10.0)
	ReactorPage.on_ability_hit(c, ally, null, 10.0)
	check(enemy.is_revealed_to(c.team) and not enemy.is_revealed_to(Game.TEAM_GREEN)
		and not ally.is_revealed_to(c.team), "Tracer reveals enemy to caster team only")
	Game.match_time += 2.0
	check(not enemy.is_revealed_to(c.team), "Tracer expires")
	nodes.erase("brawler")
	nodes.siege_rounds = 3
	nodes.shock_dampers = 4
	for u in [Tower.new(), LaneGate.new(), CoreStructure.new(), RelayBeast.new(), SalvageHauler.new(),
			SalvageDrone.new(), Monster.new(), Minion.new()]:
		u.team = enemy.team
		var siege := u is Tower or u is LaneGate or u is CoreStructure or u is RelayBeast or u is SalvageHauler
		check(is_equal_approx(_damage(c, u), 1.09 if siege else 1.0), "Siege Rounds %s" % u.get_script().get_global_name())
		if u is SalvageDrone:
			u.is_last = true
			check(is_equal_approx(_damage(c, u), 1.09), "Siege Rounds last drone objective")
		var damp := u is Tower or u is Minion or u is Monster
		check(is_equal_approx(ReactorPage.damage_taken_mult(c, u, 10.0, 0), 0.92 if damp else 1.0),
			"Shock Dampers %s" % u.get_script().get_global_name())
		u.free()
	check(ReactorPage.damage_taken_mult(c, enemy, 10.0, 0) == 1.0, "no reduction against Voyagers")
	nodes.clear()
	nodes.hot_barrel = 1
	nodes.shortcut = 1
	var speed := c.move_speed
	var attacks := c.attack_speed
	var haste := c.ability_haste
	ReactorPage.on_takedown(c, enemy, true)
	ReactorPage.on_recall_done(c)
	check(is_equal_approx(c.attack_speed, attacks * 1.15) and c.ability_haste == haste + 5.0,
		"Hot Barrel works on assists")
	check(is_equal_approx(c.move_speed, speed * 1.2), "Shortcut after recall")
	Game.match_time += 6.0
	c._tick_relic_state()
	check(c.move_speed == speed and c.attack_speed == attacks and c.ability_haste == haste, "both buffs expire")
	var regen := c.hp_regen
	nodes.repair_drone = 1
	c.recalculate_stats()
	ReactorPage.tick(c, 0.25)
	check(is_equal_approx(c.hp_regen, regen + 3.0), "Repair Drone doubles just its own contribution")
	ReactorPage.on_attack_landed(c, enemy, 5.0)
	check(is_equal_approx(c.hp_regen, regen + 1.5), "outgoing damage stops extra regen")
	Game.match_time += 4.0
	ReactorPage.on_damaged(c, 5.0, enemy)
	Game.match_time += 4.75
	ReactorPage.tick(c, 0.25)
	check(is_equal_approx(c.hp_regen, regen + 1.5), "incoming damage restarts five seconds")
	Game.match_time += 0.25
	ReactorPage.on_ability_hit(c, enemy, null, 0.0)
	ReactorPage.tick(c, 0.25)
	check(is_equal_approx(c.hp_regen, regen + 3.0), "zero damage leaves regen active")
	nodes.merge({"med_bay": 1, "second_wind": 1, "grounded": 1, "fast_recall": 1, "ward_runner": 1,
		"prospector": 3, "spell_battery": 4, "pathfinder": 1, "night_watch": 1})
	check(is_equal_approx(ReactorPage.heal_received_mult(c, ally), 1.06), "Med Bay")
	check(is_equal_approx(ReactorPage.respawn_mult(c), 0.9), "Second Wind")
	check(is_equal_approx(ReactorPage.displacement_mult(c), 0.8), "Grounded")
	check(ReactorPage.recall_time_delta(c) == -1.5 and ReactorPage.ward_life_bonus(c) == 30.0, "Fast Recall and Ward Runner")
	check(is_equal_approx(ReactorPage.gold_mult(c, "camp"), 1.09) and is_equal_approx(ReactorPage.gold_mult(c, "drone"), 1.09)
		and ReactorPage.gold_mult(c, "minion") == 1.0, "Prospector only camps and drones")
	Game.lanes = [Lane.new("mid", PackedVector3Array([Vector3.LEFT * 10, Vector3.RIGHT * 10]))]
	check(ReactorPage.move_speed_bonus(c) == 0.0, "Pathfinder inactive on lane")
	c.position.z = 10.0
	check(is_equal_approx(ReactorPage.move_speed_bonus(c), 0.2), "Pathfinder active off lane")
	var ward := Ward.new()
	ward.team = enemy.team
	ward.is_ward = true
	ward.stealthed = true
	ward.position = c.position + Vector3.RIGHT * 3.0
	add_child(ward)
	ReactorPage.tick(c, 0.25)
	check(ward.is_revealed_to(c.team) and not ward.is_revealed_to(Game.TEAM_GREEN), "Night Watch in range")
	c.position = Vector3.ZERO
	Game.match_time += 0.6
	ReactorPage.tick(c, 0.25)
	check(not ward.is_revealed_to(c.team), "Night Watch stops out of range")
	c.reactor_page.strain = "leaky_tank"
	check(is_equal_approx(ReactorPageNodes.mana_regen_mult(c), 0.8), "Leaky Tank")
	check(is_equal_approx(ReactorPage.spell_cooldown_mult(c), 0.9), "Spell Battery at four points")
	c.reactor_page.strain = "slow_spool"
	check(is_equal_approx(ReactorPage.spell_cooldown_mult(c), 0.99), "Slow Spool multiplies Spell Battery")
	c.reactor_page.strain = "loud_engine"
	ReactorPage.on_spell_cast(c, null)
	check(ReactorPageNodes.minimap_revealed(c, enemy.team) and not ReactorPageNodes.minimap_revealed(c, c.team)
		and not c.is_revealed_to(enemy.team), "Loud Engine only marks the enemy minimap")
	Game.match_time += 2.0
	check(not ReactorPageNodes.minimap_revealed(c, enemy.team), "Loud Engine expires")
	return true
