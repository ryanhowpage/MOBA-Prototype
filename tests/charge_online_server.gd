extends "res://tests/stat_points_server.gd"
## Test-only server (tests/charge_online_server.tscn) for
## tests/charge_online_client.tscn: the stat points test server (every
## player leveled to the cap with every rank spent), plus each player's
## ultimate comes back 12 s after it goes on cooldown, with full mana, so
## the client can try a tap and then a full hold. (12 s leaves room for the
## client's checks that R is still on cooldown, which wait up to 5 s for
## the server's answer on a loaded runner.)

var _since := {}


func _process(delta: float) -> void:
	if not is_inside_tree() or Game.game_over:
		return
	var net := DedicatedServer.instance(get_tree())
	if net == null:
		return
	for p in net._peers.values():
		var c = p.get("champ")
		if c == null or not is_instance_valid(c) or not c.cooldowns.has("R"):
			continue
		var id: int = c.get_instance_id()
		if c.cooldowns["R"] > 0.0:
			_since[id] = _since.get(id, 0.0) + delta
			if _since[id] > 12.0:
				c.cooldowns["R"] = 0.0
				c.mana = c.max_mana
				_since[id] = 0.0
		else:
			_since[id] = 0.0
