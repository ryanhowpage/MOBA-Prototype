extends "res://tests/shop_dead_server.gd"
## Test-only server for tests/death_recap_client.tscn: a few seconds into the
## match an enemy Voyager kills every player with its Q and a basic attack.


func _kill_players() -> void:
	if not is_inside_tree() or Game.game_over:
		return
	var net := DedicatedServer.instance(get_tree())
	for p in net._peers.values():
		var c = p.champ
		if c == null or not is_instance_valid(c) or not c.alive:
			continue
		var foe = Game.units.filter(func(u): return is_instance_valid(u) and u.is_champion and u.team != c.team)[0]
		c.recap.clear()
		c.shield = 0.0
		c.hp = 150.0
		Unit.pending_source = foe.abilities.Q
		c.take_damage(100.0, foe, Unit.DMG_TRUE)
		Unit.pending_source = "attack"
		c.take_damage(500.0, foe, Unit.DMG_TRUE)
		Unit.pending_source = null
		c.respawn_left = 60.0
		print("DeathRecapServer: killed by ", foe.data.display_name)
