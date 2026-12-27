extends "res://tests/charge_online_client.gd"

var _world: ClientWorld
var _marked := false


func _ready() -> void:
	_voyager = "hush"
	super._ready()


func _run() -> void:
	while _net.my_champ_id == 0:
		await _wait(0.1)
	_world = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(_world)
	_net.effects_received.connect(_check_mark)


func _check_mark(effects: Array) -> void:
	for event in effects:
		# The server marks again every 2 s; check the first one only.
		if event.get("e") == "signal_marked" and not _marked:
			_marked = true
			_check(event.k == "ev" and event.s == _net.my_champ_id and event.u > 0 and event.u != event.s, "server identified Hush and the marked enemy")
			_check(event.st == "hush:W_mark" and is_equal_approx(event.dur, 1.0), "client received Dead Air's one-second visual")
			# The mark comes with a private state, a few ticks after the effect
			# and later still on a slow machine, so wait for it to come and go.
			_check(await _until(event.u, true), "client shows the mark on the marked enemy")
			_check(await _until(event.u, false), "the client's mark expires")
			_finish()


## Waits up to 6 s for the mark on unit `id` to show, or to be gone.
func _until(id: int, on: bool) -> bool:
	for i in 120:
		var u = _world._units.get(id)
		if (is_instance_valid(u) and _dead_air(u)) == on:
			return true
		await _wait(0.05)
	return false


func _dead_air(u) -> bool:
	return MarkFx.shown(u).any(func(r: Array) -> bool: return r[0] == "dead_air")
