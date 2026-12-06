extends "res://tests/stat_points_server.gd"
## Vela online: the server readies Full Sail and starts Solar Sail with two
## stacks; the client (vela_online_client.tscn) must see all three.

func _level_players() -> void:
	super._level_players()
	for peer in DedicatedServer.instance(get_tree())._peers.values():
		var c = peer.champ
		if VelaKit.owns(c):
			VelaKit.ready_sail(c)
			c.add_timed_stats(VelaKit.SOLAR_KEY, {}, 60.0)
			c.vela_solar_stacks = 2
