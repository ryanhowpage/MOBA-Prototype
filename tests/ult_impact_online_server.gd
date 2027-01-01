extends "res://tests/charge_online_server.gd"
## Test-only server for tests/ult_impact_online_client.tscn: the charge test
## server (ranks spent, the ultimate comes back), with the enemy Voyager held
## beside the player's and never dying.


func _process(delta: float) -> void:
	super(delta)
	if not is_inside_tree() or Game.game_over:
		return
	var net := DedicatedServer.instance(get_tree())
	if net == null:
		return
	for p in net._peers.values():
		var c = p.get("champ")
		if not is_instance_valid(c) or c.ranks.get("R", 0) <= 0:
			continue
		c.hp = c.max_hp
		for u in Game.units:
			if u is Champion and u.team != c.team and u.alive:
				u.hp = u.max_hp
				if Game.flat_dist(u.global_position, c.global_position) > 2.5:
					u.teleport_to(c.global_position + Vector3(2.0, 0, 0))
