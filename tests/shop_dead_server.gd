extends "res://tests/first_pick_server.gd"
## Test-only server (tests/shop_dead_server.tscn) for
## tests/shop_dead_client.tscn: a normal dedicated server that, a few seconds
## (--kill-after=SECONDS, default 3) after the match starts, carries every
## player's champion to mid lane, kills it there and holds its respawn for a
## minute, so the client can test shopping while dead away from the fountain.

var _kill_after := 3.0


func _boot() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kill-after="):
			_kill_after = a.get_slice("=", 1).to_float()
	super._boot()


func start_drafted_match(per_team: int, picks: Array, spells: Array = [], map := "", pages: Array = []) -> void:
	super.start_drafted_match(per_team, picks, spells, map, pages)
	get_tree().create_timer(_kill_after).timeout.connect(_kill_players)


func _kill_players() -> void:
	if not is_inside_tree() or Game.game_over:
		return
	var net := DedicatedServer.instance(get_tree())
	for p in net._peers.values():
		var c = p.champ
		if c == null or not is_instance_valid(c) or not c.alive:
			continue
		var own: Vector3 = Game.map_info[c.team]["fountain"]
		var other: Vector3 = Game.map_info[1 - c.team]["fountain"]
		var mid := own.lerp(other, 0.5)
		c.global_position = mid
		c._last_pos = mid
		c.stop()
		c.gold = maxi(c.gold, 3000)
		c.die(null)
		c.respawn_left = 60.0
