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
