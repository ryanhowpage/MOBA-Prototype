extends "res://tests/stat_points_server.gd"
## Test-only server (tests/gun_shots_online_server.tscn) for
## tests/gun_shots_online_client.tscn: the stat points test server (every
## player leveled to the cap with every rank spent), then the first player and
## an enemy Voyager stand 4 m apart in the middle of the map, always at full
## health and mana with no cooldowns, so the player can fire at it.

var _duel: Array = []


func _level_players() -> void:
	super._level_players()
	for p in DedicatedServer.instance(get_tree())._peers.values():
		var c = p.champ
		if c == null or not is_instance_valid(c):
			continue
		for u in Game.enemies_of(c.team):
			if u.is_champion:
				_duel = [c, u]
				c.teleport_to(Vector3(0, c.global_position.y, 0))
				return


func _process(_delta: float) -> void:
	if _duel.is_empty() or Game.game_over:
		return
	for c in _duel:
		if not is_instance_valid(c) or not c.alive:
			return
		c.hp = c.max_hp
		c.mana = c.max_mana
	for key in _duel[0].cooldowns:
		_duel[0].cooldowns[key] = 0.0
	_duel[1].stop()
	_duel[1].global_position = _duel[0].global_position + Vector3(4, 0, 0)
