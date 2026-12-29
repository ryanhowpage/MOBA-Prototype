extends "res://tests/first_pick_server.gd"
## Test-only server (tests/stat_points_server.tscn) for
## tests/stat_points_client.tscn: a normal dedicated server that, a few
## seconds (--level-after=SECONDS, default 3) after the match starts, levels
## every player's champion to the cap and spends every rank and talent, so
## the client is left with leftover skill points to buy stats with.

var _level_after := 3.0


func _boot() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--level-after="):
			_level_after = a.get_slice("=", 1).to_float()
	super._boot()


func start_drafted_match(per_team: int, picks: Array, spells: Array = [], map := "", pages: Array = []) -> void:
	super.start_drafted_match(per_team, picks, spells, map, pages)
	get_tree().create_timer(_level_after).timeout.connect(_level_players)


func _level_players() -> void:
	if not is_inside_tree() or Game.game_over:
		return
	var net := DedicatedServer.instance(get_tree())
	for p in net._peers.values():
		var c = p.champ
		if c == null or not is_instance_valid(c):
			continue
		for _i in 40:
			c.gain_xp(c.xp_to_next())
		for _i in 40:
			var spent := false
			for k in c.ability_order:
				if c.order_level_ability(k):
					spent = true
			if c.pending_talent_tier() != null and c.order_pick_talent(0):
				spent = true
			if not spent:
				break
