extends "res://tests/stat_points_server.gd"
## Roche online: the server fills the Tidal Mass bank; the client
## (roche_online_client.tscn) must see it in its private state.

func _level_players() -> void:
	super._level_players()
	for peer in DedicatedServer.instance(get_tree())._peers.values():
		var c = peer.champ
		if RocheKit.owns(c):
			RocheKit.on_steal(c, c, 120.0, false)
			c.roche_combat_at = Game.match_time + 600.0
