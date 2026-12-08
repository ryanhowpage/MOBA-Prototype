extends "res://tests/stat_points_server.gd"
## Exercise the normal server hit and effect broadcast after draft and spawn.

func _level_players() -> void:
	super._level_players()
	# The client may still be booting its world 3 s in, and an effect sent
	# before it listens is gone, so mark again every 2 s until it finishes.
	for _try in 30:
		if not is_inside_tree() or Game.game_over:
			return
		_mark_once()
		await get_tree().create_timer(2.0).timeout


func _mark_once() -> void:
	var net := DedicatedServer.instance(get_tree())
	for peer in net._peers.values():
		var hush = peer.champ
		if not is_instance_valid(hush) or FxCatalog.champion_id(hush) != "hush":
			continue
		for target in Game.enemies_of(hush.team):
			if target.is_champion and target.alive:
				target.teleport_to(hush.global_position + Vector3.RIGHT)
				# Give the client a snapshot containing the newly visible target.
				await get_tree().create_timer(0.6).timeout
				if not is_instance_valid(target) or not target.alive or not is_instance_valid(hush):
					return
				# Full health first: bots trade in lane, and a hit that kills the
				# target leaves no living enemy for the client to draw the ring on.
				target.hp = target.max_hp
				AbilityRunner.hit(hush, target, hush.abilities.W.damage, hush.abilities.W)
				return
