extends "res://net/server_main.gd"
## Test-only server (tests/relay_cell_online_server.tscn -- --quick-draft
## --map=prime --team-size=5 --port=N) for tests/relay_cell_online_client.tscn:
## the real server, plus scripted Relay cells around the first player who
## joins, a step every 4 s from 12 s after they join (time for a slow client
## to finish building the map, so it doesn't miss step 1):
##   1. a Power Cell drops 3 m from them;  2. they pick it up;
##   3. they drop it where they stand;     4. it fades (consumed);
##   5. a Signal Cell drops 3 m from them;
##   6. a Power Cell drops far away, in the enemy base (out of their sight);
##   7. the enemy Voyager farthest from them picks that one up.
## Bots stand still (so none walks off with a cell between steps).

const STEP := 4.0
## Seconds from the player joining to step 1.
const LEAD := 12.0


func start_drafted_match(per_team: int, picks: Array, spells: Array = [], map := "", pages: Array = []) -> void:
	super.start_drafted_match(per_team, picks, spells, map, pages)
	_script_cells.call_deferred()


func _human_champ():
	var net := DedicatedServer.instance(get_tree())
	for peer_id in net._peers:
		var c = net._peers[peer_id].get("champ")
		if c != null and is_instance_valid(c):
			return c
	return null


func _step(seconds: float, what: String) -> void:
	await get_tree().create_timer(seconds).timeout
	print("TEST SERVER: " + what)


func _script_cells() -> void:
	var champ = null
	while champ == null:
		await get_tree().create_timer(0.25).timeout
		champ = _human_champ()
	for ai in _bots.values():
		ai.process_mode = Node.PROCESS_MODE_DISABLED
	var ts = Game.team_systems
	await _step(LEAD, "1. Power Cell drops by the player")
	var a: RelayCell = ts.spawn_cell("power", Game.clamp_to_map(champ.global_position + Vector3(3.0, 0.0, 0.0)))
	await _step(STEP, "2. the player picks it up")
	a.carry(champ)
	await _step(STEP, "3. the player drops it")
	a.drop()
	await _step(STEP, "4. it fades")
	if is_instance_valid(a):
		a.consume()
	await _step(STEP, "5. Signal Cell drops by the player")
	ts.spawn_cell("signal", Game.clamp_to_map(champ.global_position + Vector3(3.0, 0.0, 0.0)))
	await _step(STEP, "6. Power Cell drops in the enemy base")
	var far_spot: Vector3 = Game.clamp_to_map(-champ.global_position)
	var c: RelayCell = ts.spawn_cell("power", far_spot)
	print("TEST SERVER: player's team sees it: %s" % Game.vision.point_seen(champ.team, Vector2(far_spot.x, far_spot.z)))
	await _step(STEP, "7. the farthest enemy picks it up")
	var enemy = null
	var best := -1.0
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.alive and u.team != champ.team:
			var d := Game.flat_dist(u.global_position, champ.global_position)
			if d > best:
				best = d
				enemy = u
	if enemy != null:
		c.carry(enemy)
		print("TEST SERVER: enemy carrier seen by the player's team: %s" % Game.can_see(champ.team, enemy))
