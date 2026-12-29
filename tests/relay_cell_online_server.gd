extends "res://tests/first_pick_server.gd"
## Test-only server (tests/relay_cell_online_server.tscn -- --quick-draft
## --map=prime --team-size=5 --port=N) for tests/relay_cell_online_client.tscn:
## the real server, plus scripted Relay cells around the first player who
## joins, a step every 4 s from 12 s after they join (time for a slow client
## to finish building the map, so it doesn't miss step 1):
##   1. their team stores a Power Cell;    2. the enemy team stores two;
##   3. their team stores a Signal Cell and they stand clear of the fountain,
##      where the client presses G to plant it;
##   4. a bot teammate spends the Power Cell.
## Bots stand still (so none spends a cell between steps).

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


func _one_of(team: int, but = null):
	for u in Game.units:
		if is_instance_valid(u) and u is Champion and u.team == team and u != but:
			return u
	return null


func _script_cells() -> void:
	var champ = null
	while champ == null:
		await get_tree().create_timer(0.25).timeout
		champ = _human_champ()
	for ai in _bots.values():
		ai.process_mode = Node.PROCESS_MODE_DISABLED
	var ts = Game.team_systems
	await _step(LEAD, "1. the player's team stores a Power Cell")
	ts.store_cell("power", champ, champ.global_position)
	await _step(STEP, "2. the enemy team stores two Power Cells")
	var enemy = _one_of(Game.TEAM_RED if champ.team == Game.TEAM_BLUE else Game.TEAM_BLUE)
	for i in 2:
		ts.store_cell("power", enemy, enemy.global_position)
	await _step(STEP, "3. the player's team stores a Signal Cell")
	# In the jungle, away from towers a Power Cell would go to.
	champ.teleport_to(Vector3(-36, 0, 2.4))
	champ.stop()
	ts.store_cell("signal", champ, champ.global_position)
	while TeamCells.stored(champ.team, "signal") > 0:
		await get_tree().create_timer(0.25).timeout
	await _step(STEP, "4. a teammate spends the Power Cell")
	var mate = _one_of(champ.team, champ)
	mate.teleport_to(mate.spawn_point)
	print("TEST SERVER: teammate: '%s'" % ts.interact(mate))
