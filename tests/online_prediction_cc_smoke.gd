extends Node3D
## N63: online, our own Voyager's movement prediction (net/net_champion.gd)
## holds still while the server holds it: rooted, taunted, or in Transfer
## Orbit's wind-up. Before the fix it walked ahead locally and snapped back
## on the next reconcile (rubber-banding).
##   godot --headless --path . res://tests/online_prediction_cc_smoke.tscn
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	Game.reset()
	Game.world = self
	Game.presentation = false
	var me := NetChampion.new()
	me.apply_data(load("res://data/summit.tres"), 0)
	me.puppet = true
	add_child(me)
	var foe := Champion.new()
	foe.apply_data(load("res://data/glass.tres"), 1)
	foe.puppet = true
	add_child(foe)
	foe.position = Vector3(20, 0, 0)
	me.recall_left = -1.0
	Game.match_time = 100.0

	me.predict_target = Vector3(10, 0, 0)
	check(me.can_predict_move(), "a free Voyager predicts its walk")
	# A puppet learns a root from the "rooted" event (FxDirector sets root_until).
	me.root_until = Game.match_time + 1.5
	check(not me.can_predict_move(), "rooted: no predicted walk")
	me.root_until = 0.0
	# A puppet's taunt comes from the snapshot flag (taunt_by stays null).
	me.taunt_time = 1.0
	check(not me.can_predict_move(), "taunted: no predicted walk")
	me.taunt_time = 0.0
	# Transfer Orbit's wind-up comes in the private state.
	me.orbit_windup = 0.8
	check(not me.can_predict_move(), "Transfer Orbit wind-up: no predicted walk")
	me.orbit_windup = 0.0
	check(me.can_predict_move(), "free again: the walk is predicted again")

	me.predict_target = null
	me.attack_target = foe
	check(me.can_predict_chase(), "a free Voyager predicts its chase to an attack target")
	me.root_until = Game.match_time + 1.5
	check(not me.can_predict_chase(), "rooted: no predicted chase")
	me.root_until = 0.0
	me.taunt_time = 1.0
	check(not me.can_predict_chase(), "taunted: no predicted chase")
	me.taunt_time = 0.0
	me.orbit_windup = 0.8
	check(not me.can_predict_chase(), "Transfer Orbit wind-up: no predicted chase")
	me.orbit_windup = 0.0

	# And the step itself: rooted for a second of frames, we stay put.
	me.attack_target = null
	me.predict_target = Vector3(10, 0, 0)
	me.root_until = Game.match_time + 1.5
	# Online the speed comes from the server's private state, not the local
	# stat (which already reads 0 while rooted).
	me.server_move_speed = me.move_speed
	var start := me.global_position
	for i in 30:
		if me.can_predict_move():
			me.predict_step(1.0 / 30.0)
	check(Game.flat_dist(start, me.global_position) < 0.001, "rooted for a second, the drawn Voyager doesn't move")
	print("\n%s: %d failure(s)" % ["FAILED" if failures > 0 else "ALL PASSED", failures])
	get_tree().quit(1 if failures > 0 else 0)
