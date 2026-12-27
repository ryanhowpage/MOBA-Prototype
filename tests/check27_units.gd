extends Node3D
## Run res://tests/check27_units.tscn headless. No match or bot loop.

class LaneProbe extends JungleAI:
	func _think_lane(_hp_ratio: float) -> void:
		pass

var failures := 0


func _ready() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func champ(id: String, team := 0, x := 0.0) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	c.position.x = x
	add_child(c)
	return c


func run() -> void:
	for test in [orders]:
		for child in get_children():
			child.free()
		Game.reset()
		Game.world = self
		Game.presentation = false
		Game.match_time = 100.0
		test.call()
	print("Unit failures: ", failures)
	get_tree().quit(1 if failures else 0)


func orders() -> void:
	var c := champ("glass")
	var foe := champ("glass", 1, 25)
	for kind in ["move", "attack", "attack_move"]:
		c.dashing = true
		c.order_move(Vector3.RIGHT * 10)
		c.cancel_dash()
		c.stun_time = 1
		var dest := Vector3.LEFT * 15
		c.call("order_" + kind, foe if kind == "attack" else dest)
		c.stun_time = 0
		c._tick_attack_move()
		check(c.attack_target == foe if kind == "attack" else c.move_target == dest, "D1 " + kind)
