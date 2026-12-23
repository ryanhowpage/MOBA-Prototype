extends "res://tests/stat_points_server.gd"
## Test-only server for tests/knell_online_client.tscn. Stands an ally beside
## the client's Knell, and kills that ally once she has rung Toll, so the
## client can call them back over the network.

var _knell: Champion
var _ally: Champion
var _killed := false


func _process(_delta: float) -> void:
	if _killed:
		return
	if _knell == null:
		for u in Game.units:
			if u is Champion and u.data != null and u.data.display_name == "Knell" and u.ability_rank("R") == 3:
				_knell = u
		return
	if _ally == null:
		for n in find_children("*", "BotAI", true, false):
			n.process_mode = Node.PROCESS_MODE_DISABLED
		for u in Game.units:
			if u is Champion and u != _knell and u.team == _knell.team:
				_ally = u
				break
		return
	if _ally.alive:
		_ally.stop()
		_ally.global_position = _knell.global_position + Vector3(0, 0, 2.0)
	if float(_knell.cooldowns.get("Q", 0.0)) > 0.0:
		_killed = true
		# Long enough for the client to see the ring first.
		await get_tree().create_timer(1.0).timeout
		_ally.die(null)
		_ally.respawn_left = 40.0
