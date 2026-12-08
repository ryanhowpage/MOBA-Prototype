extends Node

var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
	print(("PASS  " if ok else "FAIL  ") + label)


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 5:
		await get_tree().process_frame
	var koi: Array = Game.map_info.koi
	check(koi.size() == 2, "two river halves")
	var c: PrismKoiCamp = koi[0]
	var other: PrismKoiCamp = koi[1]
	for site in koi:
		var center := Vector2(site.position.x, site.position.z)
		var along := Vector2.ONE.normalized()
		check(not Game.walls.crosses(center - along * 4.0, center + along * 4.0, 2.0), "a four-meter-wide river path passes the Koi")
		check(SightBlockers.current().cloud_at(center) == -1, "Koi spot is clear of gas")
	for camp in Game.map_info.camps:
		check(camp.data.first_spawn_seconds == (195.0 if camp is PrismKoiCamp else 30.0), "first spawn: " + camp.data.display_name)
	Game.match_time = 195.0
	c._process(c.time_to_spawn())
	other._process(other.time_to_spawn())
	var fish: Monster = c.monsters[0]
	var me: Champion = Game.player
	me.global_position = fish.home + Vector3.ONE
	check(fish.max_hp == 805.0 and fish.armor == 20.0 and fish.energy_resist == 20.0, "spawn scaling and defenses")
	var first := fish.take_damage(10.0, me, Unit.DMG_TRUE)
	var dart := fish.take_damage(10.0, me, Unit.DMG_TRUE)
	check(is_equal_approx(dart, first * 0.7), "dart reduces subsequent hits")
	fish._think(0.1)
	check(fish.attack_target == null and fish.attack_damage == 0.0 and fish.move_speed == 6.0, "darts without attacking")
	var aim: Vector3 = fish.move_target
	check(c.in_half(Vector2(aim.x, aim.z)), "dart stays inside its river half")
	for step in 10:
		fish._move_toward(aim, 0.1)
		check(c.in_half(Vector2(fish.position.x, fish.position.z)), "dart movement stays within the river")
	Game.match_time += 8.1
	fish._think(0.1)
	check(fish.move_target == fish.home and fish.hp < fish.max_hp, "leash returns the injured Koi before healing")
	fish.global_position = fish.home
	fish._think(0.1)
	check(fish.hp == fish.max_hp, "heals on returning home after eight seconds")
	var base_speed := me.current_move_speed()
	var earned := me.stats.gold_earned
	var xp_before := me.xp
	var next_level := me.xp_to_next()
	var level_before := me.level
	check(fish.gold_value == 70 and fish.xp_value == 120, "normal camp reward values")
	fish.take_damage(99999.0, me, Unit.DMG_TRUE)
	check(c.owner_team == me.team and is_equal_approx(me.stats.gold_earned - earned, 70.0), "kill awards gold and captures the half")
	check(is_equal_approx(me.xp - xp_before + (next_level if me.level > level_before else 0.0), 120.0), "killer receives 120 XP")
	check(is_equal_approx(me.current_move_speed(), base_speed * 1.3), "current speeds allied units in this half")
	me.global_position = other.global_position
	check(is_equal_approx(me.current_move_speed(), base_speed), "other half has no speed bonus")
	me.global_position = c.global_position
	check(is_equal_approx(me.current_move_speed(), base_speed * 1.3), "current reapplies on return")
	Game.match_time += 30.0
	var point := Vector2(c.position.x, c.position.z)
	check(is_equal_approx(me.current_move_speed(), base_speed) and PrismKoiCamp.beacon_sees(me.team, point), "only the beacon lasts beyond 30 seconds")
	Game.match_time += 45.0
	check(not PrismKoiCamp.beacon_sees(me.team, point), "beacon expires after 75 seconds")
	check(c.time_to_spawn() == 150.0 and other.is_alive(), "independent respawn timers")
	c._process(150.0)
	check(c.is_alive(), "returns after 150 seconds")
	print("ALL PASSED" if failures == 0 else "FAILED: %d" % failures)
	get_tree().quit(1 if failures else 0)
