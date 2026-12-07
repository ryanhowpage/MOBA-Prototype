extends Node3D

var failures := 0


func spawn(id: String, team: int) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/" + id + ".tres"), team)
	add_child(c)
	return c


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	Game.reset()
	Game.world = self
	Game.presentation = false
	var rules := Shop.rules()
	var saved := rules.credit_last_enemy_hitter
	var hitter := spawn("ion", 0)
	var tower := Tower.new()
	tower.team = 0
	add_child(tower)
	for enabled in [true, false]:
		rules.credit_last_enemy_hitter = enabled
		var victim := spawn("glass", 1)
		var kills := hitter.kills
		var assists := hitter.assists
		victim.take_damage(5, hitter, Unit.DMG_TRUE)
		victim.take_damage(victim.max_hp * 2, tower, Unit.DMG_TRUE)
		check(not victim.alive and victim.death_finisher == tower, "tower landed the final hit")
		check(victim.last_kill_credited == enabled, "credit flag matches the toggle")
		check(hitter.kills == kills + int(enabled), "kill awarded only with credit enabled")
		check(hitter.assists == assists + int(not enabled), "assist awarded with credit disabled")
	rules.credit_last_enemy_hitter = true
	var untouched := spawn("glass", 1)
	var minion := Minion.new()
	minion.team = 0
	add_child(minion)
	untouched.take_damage(untouched.max_hp * 2, minion, Unit.DMG_TRUE)
	check(not untouched.alive and not untouched.last_kill_credited and hitter.kills == 1, "unassisted minion finish gives no Voyager kill")
	var hit_then_minion := spawn("glass", 1)
	hit_then_minion.take_damage(5, hitter, Unit.DMG_TRUE)
	hit_then_minion.take_damage(hit_then_minion.max_hp * 2, minion, Unit.DMG_TRUE)
	check(not hit_then_minion.alive and hit_then_minion.last_kill_credited and hitter.kills == 2, "a minion finish after Voyager damage credits that Voyager")
	var pet := Pet.new()
	pet.is_pet = true
	pet.team = hitter.team
	pet.owner_champ = hitter
	add_child(pet)
	var pet_victim := spawn("glass", 1)
	var reported := []
	pet_victim.died.connect(func(_unit, killer): reported.append(killer))
	pet_victim.bounty = 100
	pet_victim.die(pet)
	check(reported == [hitter] and pet_victim.last_shutdown > 0, "pet shutdown reports its owner to the kill feed")
	check(pet_victim.death_finisher == pet and not pet_victim.last_kill_credited, "pet remains the actual finisher")
	rules.credit_last_enemy_hitter = saved
	get_tree().quit(1 if failures else 0)
