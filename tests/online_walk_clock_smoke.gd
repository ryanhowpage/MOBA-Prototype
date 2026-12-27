extends Node3D
## A remote puppet travels using wall time even when the engine smooths delta.
## godot --headless --path . res://tests/online_walk_clock_smoke.tscn

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.presentation = true
	var world := preload("res://tests/client_world_fixture.gd").new()
	add_child(world)
	world.net = DedicatedServer.new()
	var c := Champion.new()
	c.puppet = true
	c.apply_data(load("res://data/perihelion.tres"), Game.TEAM_BLUE)
	world.add_child(c)
	c._update_model(0.007)
	world._units[1] = c
	world._targets[1] = Vector3(0.25, 0, 0)
	# Model one long display frame with a short engine delta. The remote
	# model must use exactly the interval that produced the displacement.
	var before := c.model.time
	var start := Time.get_ticks_usec() - 25000
	world._last_render_usec = start
	world._process(0.007)
	var elapsed := (world._last_render_usec - start) / 1000000.0 * Engine.time_scale
	c._update_model(0.007)
	var matched := is_equal_approx(c.model.time - before, elapsed) and c.model.gait_speed > 0.0
	before = c.model.time
	c._update_model(0.007)
	var cleared := is_equal_approx(c.model.time - before, 0.007)
	print("PASS " if matched else "FAIL ", "puppet uses the interpolation clock for its model")
	print("PASS " if cleared else "FAIL ", "the interval applies only to that frame")
	world.net.free()
	world.net = null
	get_tree().quit(0 if matched and cleared else 1)
