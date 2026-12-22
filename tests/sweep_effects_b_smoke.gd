extends Node3D
## Headless regression checks for Voyager effects and animation lifetimes.

var failures := 0


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	Game.presentation = true
	AbilityFx.force = true
	Game.world = self
	await _redshift()
	await _gyre()
	await _launch()
	get_tree().quit(int(failures > 0))


func _redshift() -> void:
	var m = ChampionModel.create(load("res://data/redshift.tres"), Color.BLUE)
	add_child(m)
	m.on_death()
	m.update_state(1.7, 0.0, 3.8, false, false)
	m.on_revive()
	m.update_state(0.1, 0.0, 3.8, false, false)
	_check(m._scarf_links.all(func(link): return is_zero_approx(link.rotation.z)), "V55 scarf untwists on revive")
	m.free()


func _gyre() -> void:
	var m = ChampionModel.create(load("res://data/gyre.tres"), Color.BLUE)
	add_child(m)
	m.on_death()
	for i in 96:
		m.update_state(1.0 / 60.0, 0.0, 3.8, false, false)
	var settled := Vector3(m._gauge.rotation.y, m._ring_parts[0].rotation.y, m._bands[0].rotation.y)
	m.update_state(0.13, 0.0, 3.8, false, false)
	_check(settled.is_equal_approx(Vector3(m._gauge.rotation.y, m._ring_parts[0].rotation.y, m._bands[0].rotation.y)), "V56 storm stays still after settling")
	m.free()


func _launch() -> void:
	var target := Node3D.new()
	add_child(target)
	target.position = Vector3(36, 0, 20)
	var start := Vector3(32, 0, 20)
	var f := SwarmFx.fly(start, target, 0, SwarmFx.bee(), Color.BLACK, Color.YELLOW, 4, 0.4, 0.45, 1.5)
	f._process(0.016)
	_check(f.global_position.distance_to(start) < 0.2, "V21 swarm starts at launch point")
	f.free()
	target.free()
