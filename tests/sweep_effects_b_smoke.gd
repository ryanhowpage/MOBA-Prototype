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
