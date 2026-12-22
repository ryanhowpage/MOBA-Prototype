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
			# The mark comes with the next private state, a few ticks later.
			await _wait(0.3)
			var target = _world._units.get(event.u)
			_check(is_instance_valid(target) and _dead_air(target), "client shows the mark on the marked enemy")
			await _wait(0.9)
			_check(not is_instance_valid(target) or not _dead_air(target), "the client's mark expires")
			_finish()


func _dead_air(u) -> bool:
	return MarkFx.shown(u).any(func(r: Array) -> bool: return r[0] == "dead_air")
