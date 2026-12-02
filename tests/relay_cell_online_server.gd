extends "res://net/server_main.gd"
## Test-only server (tests/relay_cell_online_server.tscn -- --quick-draft
## --map=prime --team-size=5 --port=N) for tests/relay_cell_online_client.tscn:
## the real server, plus a scripted Relay cell for the first player who
## joins: 3 s into the match a Power Cell drops 3 m from them, and 4 s later
## they pick it up.


func start_drafted_match(per_team: int, picks: Array, spells: Array = [], map := "") -> void:
	super.start_drafted_match(per_team, picks, spells, map)
	_script_cell.call_deferred()


func _human_champ():
	var net := DedicatedServer.instance(get_tree())
	for peer_id in net._peers:
		var c = net._peers[peer_id].get("champ")
		if c != null and is_instance_valid(c):
			return c
	return null


func _script_cell() -> void:
	var champ = null
	while champ == null:
		await get_tree().create_timer(0.25).timeout
		champ = _human_champ()
	await get_tree().create_timer(3.0).timeout
	if Game.team_systems == null or not is_instance_valid(champ):
		return
	var cell: RelayCell = Game.team_systems.spawn_cell("power", Game.clamp_to_map(champ.global_position + Vector3(3.0, 0.0, 0.0)))
	print("TEST SERVER: dropped a Power Cell near the player")
	await get_tree().create_timer(4.0).timeout
	if is_instance_valid(cell) and is_instance_valid(champ) and champ.alive:
		cell.carry(champ)
		print("TEST SERVER: the player picked it up")
