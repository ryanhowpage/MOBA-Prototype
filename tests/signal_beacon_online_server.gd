extends "res://net/server_main.gd"
## Test-only server (tests/signal_beacon_online_server.tscn -- --quick-draft
## --map=prime --team-size=5 --port=N) for tests/signal_beacon_online_client.tscn:
## the real server, plus a Signal Cell planted for the first player who joins:
## 3 s into the match it hands them a Signal Cell and plants it, as G does,
## 25 m toward the map's middle (out of their own sight).


func start_drafted_match(per_team: int, picks: Array, spells: Array = [], map := "", pages: Array = []) -> void:
	super.start_drafted_match(per_team, picks, spells, map, pages)
	_plant.call_deferred()


func _human_champ():
	var net := DedicatedServer.instance(get_tree())
	for peer_id in net._peers:
		var c = net._peers[peer_id].get("champ")
		if c != null and is_instance_valid(c):
			return c
	return null


func _plant() -> void:
	var champ = null
	while champ == null:
		await get_tree().create_timer(0.25).timeout
		champ = _human_champ()
	await get_tree().create_timer(3.0).timeout
	var ts = Game.team_systems
	if ts == null or not is_instance_valid(champ):
		return
	var cell: RelayCell = ts.spawn_cell("signal", champ.global_position)
	cell.carry(champ)
	# Plant it away from the player, where only the beacon sees.
	var toward: Vector3 = -champ.global_position
	toward.y = 0.0
	var spot := Game.clamp_to_map(champ.global_position + toward.normalized() * 25.0)
	var at: Vector3 = champ.global_position
	champ.global_position = spot
	ts._finish_plant(champ, cell)
	champ.global_position = at
	champ._last_pos = at
	print("TEST SERVER: planted a Signal beacon at %s" % spot)
