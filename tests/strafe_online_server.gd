extends "res://tests/stat_points_server.gd"
## Deterministic server-side actions, followed by a real client-issued Q.

func _level_players() -> void:
	super._level_players()
	for peer in DedicatedServer.instance(get_tree())._peers.values():
		var c = peer.champ
		if StrafeKit.owns(c):
			for target in Game.enemies_of(c.team):
				if target.is_champion:
					c.on_assist(target)
					c._release_attack(target)
					break
