extends Node

var failures := 0

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _ready() -> void:
	var unit := Unit.new()
	add_child(unit)
	unit.move_speed = 4.0
	unit.cleanse(1.0)
	unit.knock_to(Vector3.RIGHT, 4.0)
	check(not unit.knocked, "Purge blocks hostile knock")
	unit.knock_to(Vector3.RIGHT, 4.0, 1.0, false)
	check(unit.knocked, "Purge permits allied travel")
	unit.stun_time = 0.25
	unit._simulate(0.25)
	check(unit.stun_time == 0.0, "Stun expires during knock")
	unit.free()
	print("Core movement failures: ", failures)
	get_tree().quit(1 if failures else 0)
