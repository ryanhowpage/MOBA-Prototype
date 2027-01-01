extends Node
## godot --headless --path . res://tests/match_display_teardown_smoke.tscn


class DisconnectErrors extends Logger:
	var count := 0

	func _log_error(_fn: String, _file: String, _line: int, code: String, rationale: String, _notify: bool, _kind: int, _trace: Array[ScriptBacktrace]) -> void:
		if "disconnect" in code + rationale:
			count += 1


func _ready() -> void:
	# Build the two display listeners directly so headless mode exercises them too.
	var world := Node3D.new()
	add_child(world)
	var lights := FxLights.new()
	var fans := DeltaLook.RoofFans.new(preload("res://data/map/triangle.tres"), 0.0)
	world.add_child(lights)
	world.add_child(fans)
	var connected := Display.ability_light_changed.is_connected(lights._on_setting) \
		and Display.map_atmosphere_changed.is_connected(fans._set_on)
	var errors := DisconnectErrors.new()
	OS.add_logger(errors)
	MatchLoading._cut_outside_signals(world)
	var cut := not Display.ability_light_changed.is_connected(lights._on_setting) \
		and not Display.map_atmosphere_changed.is_connected(fans._set_on)
	world.free()
	OS.remove_logger(errors)
	var ok := connected and cut and errors.count == 0
	print("%s match display teardown: connected=%s cut=%s disconnect errors=%d" % [
		"PASS" if ok else "FAIL", connected, cut, errors.count])
	get_tree().quit(0 if ok else 1)
