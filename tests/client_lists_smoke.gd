extends Node3D
## Two quick answers an online client asks for every frame, checked against the
## slow way: ClientVision.point_seen keeps one list of sight sources a frame,
## and Minion.crowd_push looks at the puppets once instead of sorting them all.
##   godot --headless --path . res://tests/client_lists_smoke.tscn
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _rng := RandomNumberGenerator.new()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _ready() -> void:
	_rng.seed = 7
	_point_seen()
	_push()
	print("ALL PASSED: 0 failure(s)" if _failures == 0 else "%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _minion(team: int, at: Vector3, kind := "melee") -> Minion:
	var m := Minion.new()
	m.configure(kind, team)
	m.puppet = true
	m.set_meta("net_seen", true)
	add_child(m)
	m.global_position = at
	return m


func _anywhere(half: float) -> Vector3:
	return Vector3(_rng.randf_range(-half, half), 0.0, _rng.randf_range(-half, half))


## The rule itself, with a new list for every question.
func _brute_seen(vision: ClientVision, team: int, at: Vector2) -> bool:
	for u in vision.sight_sources(team):
		if Vector2(u.global_position.x, u.global_position.z).distance_to(at) <= u.effective_sight():
			return true
	return false


func _point_seen() -> void:
	var vision := ClientVision.new()
	add_child(vision)
	var units := []
	for i in 12:
		units.append(_minion(i % 2, _anywhere(25.0)))
	var wrong := 0
	var seen := 0
	for i in 400:
		var at := Vector2(_rng.randf_range(-25.0, 25.0), _rng.randf_range(-25.0, 25.0))
		var team := i % 2
		var said := vision.point_seen(team, at)
		seen += int(said)
		wrong += int(said != _brute_seen(vision, team, at))
		# All in one frame: units walk, die, come back, arrive and go.
		var u: Minion = units[_rng.randi() % units.size()]
		match i % 5:
			0: u.global_position = _anywhere(25.0)
			1: u.alive = false
			2:
				for v in units:
					v.alive = true
				vision._sources_for.x = -1  # a new frame: the dead come back only between frames
			3: units.append(_minion(team, _anywhere(25.0)))
			4:
				units.erase(u)
				u.free()
	_check(wrong == 0 and seen > 50 and seen < 350, "a spot is seen by the same rule with one list a frame (%d of 400 seen, %d wrong)" % [seen, wrong])
	for u in units:
		u.free()
	vision.free()


## The rule itself: every living minion the server shows, that the Voyager may bump.
func _brute_push(c: NetChampion, crowd: Array) -> Vector2:
	var push := Vector2.ZERO
	for m in crowd:
		if m.alive and m.puppet and m.get_meta("net_seen", false) and (m.team == c.team or c.can_bump_enemy_wave(m.team)):
			push += Minion._pair_push(c, m, Minion.VOYAGER_SHARE)
	return push


func _push() -> void:
	var c := NetChampion.new()
	c.apply_data(load("res://data/meridian.tres"), Game.TEAM_BLUE)
	c.puppet = true
	add_child(c)
	var wrong := 0
	var pushed := 0
	var widest := 0.0
	for i in 200:
		c.global_position = _anywhere(30.0)
		c.collision_teams = i % 4
		var crowd := []
		for k in 8:
			var m := _minion(k % 2, c.global_position + _anywhere(1.5), ["melee", "caster", "cannon"][k % 3])
			m.alive = k != 5
			m.set_meta("net_seen", k != 6)
			crowd.append(m)
			widest = maxf(widest, (m.radius + c.radius) * Minion.SPREAD_FILL)
		var said := Minion.crowd_push(c)
		pushed += int(said != Vector2.ZERO)
		wrong += int(not said.is_equal_approx(_brute_push(c, crowd)))
		for m in crowd:
			m.free()
	_check(wrong == 0 and pushed > 100, "a wave pushes the player's Voyager by the same rule (%d of 200 pushed, %d wrong)" % [pushed, wrong])
	_check(widest <= Minion.SPREAD_CELL, "no minion touches from further than the look reaches")
	c.free()
