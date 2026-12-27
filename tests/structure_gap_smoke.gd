extends Node3D
## Narrow routes and dynamic footprints, stepped synchronously without a match.
## godot --headless --path . res://tests/structure_gap_smoke.tscn

const START := Vector3(-6, 0, 0)
const GOAL := -START
const DT := 1.0 / 30.0
var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print("PASS  " if ok else "FAIL  ", label)
	if not ok:
		failures += 1


func _walk(u: Unit, goal: Vector3, label: String, straight := false) -> void:
	u.position = START
	var clear := true
	var deviation := 0.0
	for step in 300:
		if Game.flat_dist(u.position, goal) < 0.07:
			break
		u._move_toward(goal, DT)
		clear = clear and Game.spot_clear(u.position, u.radius)
		deviation = maxf(deviation, absf(u.position.z))
	_check(clear and Game.flat_dist(u.position, goal) < 0.07 and (not straight or deviation < 0.001), label)


func _run() -> void:
	Game.presentation = false
	var u := Unit.new()
	add_child(u)
	var gate := LaneGate.new()
	gate.configure(0, 100.0, 0.0)
	gate.rotation.y = PI / 2.0
	add_child(gate)
	u.radius = 0.94
	_walk(u, GOAL, "1.88 m fits through the 1.9 m gate", true)
	u.radius = 0.96
	_walk(u, GOAL, "1.92 m goes around both pylons")
	gate.free()
	u.radius = 0.5
	var wall := Construct.new()
	wall.kind = "blast"
	wall.a = Vector3(0, 0, -2.5)
	wall.b = -wall.a
	add_child(wall)
	_check(Construct.blast_circles().size() > 5, "Blast Wall is solid")
	_walk(u, GOAL, "walk around a row of touching circles")
	wall.free()
	_walk(u, GOAL, "removed wall no longer blocks", true)
	var tower := Tower.new()
	tower.configure(1)
	add_child(tower)
	var walker := SiegeWalker.new()
	walker.configure("cannon", 0)
	walker.spec = TeamBuffData.new()
	for other in [walker, Pet.new(), Monster.new()]:
		add_child(other)
		_walk(other, GOAL, "%s reaches the other side of a tower" % other.get_script().get_global_name())
		other.free()
	_prediction(u)
	Game.walls = LaneWalls.new(PackedVector4Array([Vector4(-4, 2, 4, 2)]))
	_walk(u, GOAL, "avoid a wall along the preferred side")
	Game.walls = null
	Game.obstacles = PackedVector3Array([Vector3(1.6, 1.65, 0.65)])
	_walk(u, GOAL, "avoid a rock immediately after the turn")
	Game.obstacles = PackedVector3Array()
	_walk(u, Vector3(1.81, 0, 0), "walk to the far rim")
	_walk(u, Vector3(0, 0, 1.81), "walk to a target beside the structure")
	_walk(u, Vector3(-1.8, 0, 0), "approach the near rim directly", true)
	u.position = START
	for step in 10:
		u._move_toward(GOAL, DT)
	var before := u.position
	tower.free()
	u._move_toward(GOAL, DT)
	_check((u.position - before).normalized().dot((GOAL - before).normalized()) > 0.9999, "drop the detour when the tower disappears")
	u.free()
	print("DONE: %d failures" % failures)
	get_tree().quit(1 if failures else 0)


func _prediction(target: Unit) -> void:
	var server := Champion.new()
	var client := NetChampion.new()
	client.puppet = true
	for avatar in [server, client]:
		avatar.apply_data(load("res://data/summit.tres"), 0)
		add_child(avatar)
	target.position = GOAL
	client.server_move_speed = server.current_move_speed()
	for chase in [false, true]:
		server.position = START
		client.position = START
		client.predict_target = GOAL
		client.attack_target = target if chase else null
		var matched := true
		for step in 240:
			if Game.flat_dist(server.position, GOAL) < 0.08:
				break
			server._move_toward(GOAL, DT)
			if chase:
				client.predict_chase_step(DT)
			else:
				client.predict_step(DT)
			matched = matched and client.position.is_equal_approx(server.position)
		_check(matched and Game.flat_dist(client.position, GOAL) < 0.08, "prediction follows the server around the tower (chase=%s)" % chase)
	client.free()
	server.free()
