extends Node3D
## Death Recap details with isolated units and no match running.

var failures := 0


func _check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	failures += int(not ok)


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	_overflow()
	_executions()
	get_tree().quit(failures)


func _overflow() -> void:
	var recap := DeathRecap.new()
	var victim := Unit.new()
	victim.team = Game.TEAM_BLUE
	for i in 9:
		var enemy := Unit.new()
		enemy.unit_name = "Enemy %d" % i
		enemy.team = Game.TEAM_RED
		recap.note(enemy, victim, 10.0, Unit.DMG_KINETIC, "attack")
		enemy.free()
	var result := recap.build(null)
	var others: Dictionary = result.rows.back()
	var kinds := [0, 0, 0]
	for source in others.sources:
		kinds[source[4]] += source[3]
	_check(others.name == "Others" and kinds == [20, 0, 0] and result.kinds == [90, 0, 0], "W56: overflow keeps KIN damage")
	victim.free()


func _voyager(id: String, team: int) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	for key in u.ability_order:
		u.ranks[key] = 1
		u._refresh_ability(key)
	return u


func _executions() -> void:
	for id in ["sharkbite", "zerus"]:
		var c := _voyager(id, Game.TEAM_BLUE)
		var victim := _voyager("glass", Game.TEAM_RED)
		victim.max_hp = 20000
		victim.hp = 1000
		victim.energy_resist = 0
		if id == "sharkbite":
			c.shark.form(c, "jarvis")
			c.shark.finish_bite(c, victim, c.abilities.R)
		else:
			var a: AbilityData = c.inactive_abilities.E
			c.zerus.shells[victim] = {"a": a, "n": a.execute_stacks, "at": Game.match_time}
			c.zerus.tick(c, 0.01)
		var recap := victim.last_recap
		_check(not victim.alive and recap.get("total", 0) > 0 and recap.total < 1000, id + " finishes after nonlethal damage")
		_check(recap.get("executed", false), "W57: " + id + " execute is labeled")
		victim.recap.note(c, victim, 10.0, Unit.DMG_TRUE, "attack")
		_check(not victim.recap.build(c).get("executed", false), "the next recap clears execution")
