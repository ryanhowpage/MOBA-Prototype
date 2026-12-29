extends "res://tests/first_pick_server.gd"
## Test-only server (tests/recaptured_tower_online_server.tscn -- --quick-draft
## --map=prime --team-size=5 --port=N) for tests/recaptured_tower_online_client.tscn:
## the real server, plus a recaptured tower for the first player's team,
## raised 3 s into the match 6 m from them (as recapturing a ruin does).


func start_drafted_match(per_team: int, picks: Array, spells: Array = [], map := "", pages: Array = []) -> void:
	super.start_drafted_match(per_team, picks, spells, map, pages)
	_raise.call_deferred()


func _human_champ():
	var net := DedicatedServer.instance(get_tree())
	for peer_id in net._peers:
		var c = net._peers[peer_id].get("champ")
		if c != null and is_instance_valid(c):
			return c
	return null


func _raise() -> void:
	var champ = null
	while champ == null:
		await get_tree().create_timer(0.25).timeout
		champ = _human_champ()
	await get_tree().create_timer(3.0).timeout
	if not is_instance_valid(champ):
		return
	var t := Tower.new()
	t.configure(champ.team)
	t.make_recaptured(null, 1.0)
	add_child(t)
	t.global_position = Game.clamp_to_map(champ.global_position + Vector3(6.0, 0.0, 0.0))
	print("TEST SERVER: raised a recaptured tower")
