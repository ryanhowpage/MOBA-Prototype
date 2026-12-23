extends "res://net/server_main.gd"
## Test-only server (tests/top_plays_online_server.tscn -- --quick-draft
## --map=prime --team-size=5 --record --port=N) for
## tests/top_plays_online_client.tscn: the real server, where the first player
## gets a Triple Kill a few seconds into the match, which then ends.
## --no-kills only ends it. The results stay up for a minute and a half.


func start_drafted_match(per_team: int, picks: Array, spells: Array = [], map := "", pages: Array = []) -> void:
	super.start_drafted_match(per_team, picks, spells, map, pages)
	DedicatedServer.instance(get_tree()).draft_rules.results_time = 90.0
	_stage.call_deferred()


func _human_champ():
	var net := DedicatedServer.instance(get_tree())
	for peer_id in net._peers:
		var c = net._peers[peer_id].get("champ")
		if c != null and is_instance_valid(c):
			return c
	return null


func _stage() -> void:
	var star = null
	while star == null:
		await get_tree().create_timer(0.25).timeout
		star = _human_champ()
	# Away from the bases, whose turrets would take the kills.
	star.global_position = Game.clamp_to_map(Vector3.ZERO)
	while Game.match_time < 12.0:
		await get_tree().create_timer(0.25).timeout
	var victims := Game.units.filter(func(u) -> bool: return u is Champion and u.team != star.team and u.alive)
	for i in 0 if "--no-kills" in OS.get_cmdline_user_args() else 3:
		victims[i].global_position = Game.clamp_to_map(star.global_position + Vector3(4.0, 0.0, 0.0).rotated(Vector3.UP, i * 0.8))
		await get_tree().create_timer(1.2).timeout
		victims[i].take_damage(99999.0, star, Unit.DMG_TRUE)
	print("TEST SERVER: staged the plays")
	await get_tree().create_timer(4.0).timeout
	if not Game.game_over:
		Game.end_match(star.team)
