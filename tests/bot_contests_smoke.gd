extends Node
## Exercise the reporting path without starting a match.


func _ready() -> void:
	var sim = preload("res://tests/bot_sim.gd").new()
	var ts := TeamSystems.new()
	Game.team_systems = ts
	ts.gate_state = "fight"
	ts.beast = RelayBeast.new()
	add_child(ts.beast)
	for o in sim._live_objectives():
		sim._contested[o.key] = true
	var contests: Dictionary = sim._contest_counts()
	var ok: bool = contests.arena == 1 and contests.gate == 1 and sim._contested.size() == 2
	print(("PASS " if ok else "FAIL "), "gate and Leviathan contests: ", contests)
	ts.beast.free()
	Game.team_systems = null
	ts.free()
	sim.free()
	get_tree().quit(0 if ok else 1)
