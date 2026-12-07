extends Node
## Headless smoke test: a tournament player whose name got a " 2" suffix
## (DedicatedServer._unique_name) finds their held seat on reconnect.
##   godot --headless --path . res://tests/held_seat_names_smoke.tscn

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	var s := DedicatedServer.new()
	s._held_seats = {"Alice 2": [0, 1], "Bob": [1, 0]}
	check(s._held_name_for("Bob") == "Bob", "a held name matches itself")
	check(s._held_name_for("bob") == "Bob", "an unsuffixed held name matches in any case")
	check(s._held_name_for("Alice") == "Alice 2", "Alice finds the seat held as Alice 2")
	check(s._held_name_for("alice") == "Alice 2", "case doesn't matter")
	check(s._held_name_for("Alicia") == "Alicia", "a different name finds nothing")
	check(s._held_name_for("Ali") == "Ali", "a shorter name doesn't take Alice 2's seat")
	check(s._held_name_for("Alicex") == "Alicex", "a longer name doesn't take Alice 2's seat")
	s.free()
	print("FAILED: %d failure(s)" % failures if failures > 0 else "ALL PASSED")
	get_tree().quit(1 if failures > 0 else 0)
