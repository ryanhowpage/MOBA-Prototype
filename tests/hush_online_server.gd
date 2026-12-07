extends "res://tests/stat_points_server.gd"
## Exercise the normal server hit and effect broadcast after draft and spawn.

func _level_players() -> void:
	super._level_players()
	var net := DedicatedServer.instance(get_tree())
	for peer in net._peers.values():
		var hush = peer.champ
		if not is_instance_valid(hush) or FxCatalog.champion_id(hush) != "hush":
			continue
		for target in Game.enemies_of(hush.team):
			if target.is_champion:
				target.teleport_to(hush.global_position + Vector3.RIGHT)
				# Give the client a snapshot containing the newly visible target.
				await get_tree().create_timer(0.6).timeout
				# Full health first: bots trade in lane, and a hit that kills the
				# target leaves no living enemy for the client to draw the ring on.
				target.hp = target.max_hp
				AbilityRunner.hit(hush, target, hush.abilities.W.damage, hush.abilities.W)
				break
