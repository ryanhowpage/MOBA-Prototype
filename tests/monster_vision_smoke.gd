extends Node3D
## godot --headless --path . res://tests/monster_vision_smoke.tscn

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failures += 1


func _run() -> void:
	Game.presentation = false
	var viewer := _fighter(Vector3(-32, 0, -32))
	Game.player = viewer
	_pulse()
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(int(_failures > 0))


func _fighter(at: Vector3) -> Unit:
	var u := Unit.new()
	u.team = Game.TEAM_BLUE
	u.hp = 1000
	u.max_hp = 1000
	u.radius = 0.5
	u.sight_radius = 5.0
	u.position = at
	add_child(u)
	return u


func _sentinel() -> Monster:
	var mon := Monster.new()
	mon.configure(load("res://data/map/overclock_sentinel_camp.tres"), true)
	add_child(mon)
	return mon


func _pulse() -> void:
	var mon := _sentinel()
	var runner := _fighter(Vector3(1.8, 0, 0))
	var inside := _fighter(Vector3(-3, 0, 0))
	mon.attack_target = runner
	for i in mon.camp_data.pulse_every:
		mon._on_attack_landed(runner, 10)
	runner.position.x = 4.0
	for i in ceili(mon.camp_data.pulse_delay * 60.0):
		mon._simulate(1.0 / 60.0)
	_check(mon.position.x > 0.5 and runner.hp == 1000, "V3 chasing cannot hit outside the pulse ring")
	_check(inside.hp < 1000, "V3 the trailing edge of the original ring still hurts")
	mon.free()
	runner.free()
	inside.free()
