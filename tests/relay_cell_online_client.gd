extends Node
## Paired online test for Relay cells (Power and Signal Cells) on Relay Prime:
##   godot --headless --path . res://tests/relay_cell_online_server.tscn -- --port=N --quick-draft --map=prime --team-size=5 &
##   godot --headless --path . res://tests/relay_cell_online_client.tscn -- --port=N
## The test server drops a Power Cell 3 m from us, has us pick it up, drop
## it and lose it, drops a Signal Cell by us, then a Power Cell in the enemy
## base that an enemy far away picks up. Checks the client follows each step:
## the cell shows (with the server's seconds left), rides on our puppet
## (carried_cell, for the minimap), lies where we dropped it, goes when it
## fades, the Signal Cell shows as one, a cell in the fog isn't sent, and a
## cell an unseen enemy carries is hidden in the world but kept for the
## minimap at the carrier's team.
## Prints PASS/FAIL lines; exits 1 on any failure.
var net: DedicatedServer
var world: ClientWorld
var _failures := 0


func _ready() -> void:
	run.call_deferred()


func wait_for(check: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while not check.call() and Time.get_ticks_msec() < end:
		await get_tree().create_timer(0.05).timeout
	return check.call()


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func finish() -> void:
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func run() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = arg.get_slice("=", 1).to_int()
	net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = net
	pilot.champion = "res://data/beepis.tres"
	add_child(pilot)
	world = load("res://net/client.tscn").instantiate()
	if net.start_client("127.0.0.1", port) != OK or not await wait_for(func(): return net.my_champ_id > 0, 80.0):
		check(false, "server connection/draft")
		return finish()
	add_child(world)
	if not await wait_for(func(): return world.player != null, 20.0):
		check(false, "our champion never arrived")
		return finish()
	check(Game.map_id == MatchSetup.MAP_PRIME, "playing Relay Prime (%s)" % Game.map_id)
	var me = world.player
	var lifetime: float = load("res://data/team_rules.tres").cell_lifetime
	var near_ground := func(kind: String):
		for c in _cells():
			if c.kind == kind and c.carrier == null and c.hidden_carrier_team < 0 \
					and Game.flat_dist(c.global_position, me.global_position) < 8.0:
				return c
		return null
	check(await wait_for(func(): return near_ground.call("power") != null, 20.0),
		"1. a Power Cell dropped next to us shows on the client (%d cells)" % _cells().size())
	var a = near_ground.call("power")
	if a != null:
		check(a.time_left <= lifetime + 0.01 and a.time_left > lifetime - 6.0,
			"its seconds left are the server's (%.1f of %.0f)" % [a.time_left, lifetime])
	var carried := func(): return me.carried_cell != null and is_instance_valid(me.carried_cell) and me.carried_cell.carrier == me
	check(await wait_for(carried, 8.0), "2. once we pick it up our puppet carries it (carried_cell synced)")
	check(await wait_for(func(): return me.carried_cell == null and near_ground.call("power") != null, 8.0),
		"3. once we drop it, it lies on the ground by us again")
	check(await wait_for(func(): return _cells().is_empty(), 8.0), "4. once it fades, it is gone from the client")
	check(await wait_for(func(): return near_ground.call("signal") != null, 8.0), "5. a Signal Cell dropped next to us shows as a Signal Cell")
	await get_tree().create_timer(5.0).timeout
	var powers := _cells().filter(func(c): return c.kind == "power")
	check(powers.is_empty(), "6. a Power Cell dropped in the fog (enemy base) isn't sent to us (%d power cells)" % powers.size())
	var hidden := func():
		for c in _cells():
			if c.kind == "power" and c.hidden_carrier_team >= 0:
				return c
		return null
	check(await wait_for(func(): return hidden.call() != null, 8.0),
		"7. a cell an unseen enemy carries is sent (carriers show on the minimap)")
	var h = hidden.call()
	if h != null:
		await get_tree().process_frame
		check(h.hidden_carrier_team != net.my_team and not h.visible and h.carrier == null,
			"it is hidden in the world and marked with the carrier's team for the minimap (team %d)" % h.hidden_carrier_team)
	finish()


func _cells() -> Array:
	return world.get_children().filter(func(n): return n is RelayCell and is_instance_valid(n))
