extends Node
## Paired online test for Relay cells (Power and Signal Cells) on Relay Prime:
##   godot --headless --path . res://tests/relay_cell_online_server.tscn -- --port=N --quick-draft --map=prime --team-size=5 &
##   godot --headless --path . res://tests/relay_cell_online_client.tscn -- --port=N
## The test server drops a Power Cell 3 m from us, then picks it up for us.
## Checks the cell shows on the client, and then rides on our puppet
## (carried_cell, which the minimap rings) once we carry it.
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
	var near := func():
		for c in _cells():
			if c.carrier == null and Game.flat_dist(c.global_position, world.player.global_position) < 8.0:
				return true
		return false
	check(await wait_for(near, 20.0), "a Power Cell dropped next to us shows on the client (%d cells)" % _cells().size())
	var cells := _cells()
	if not cells.is_empty():
		check(cells[0].kind == "power", "it is a Power Cell (%s)" % cells[0].kind)
	var carried := func(): return world.player.carried_cell != null and is_instance_valid(world.player.carried_cell) \
		and world.player.carried_cell.carrier == world.player
	check(await wait_for(carried, 12.0), "once we pick it up our puppet carries it (carried_cell synced)")
	finish()


func _cells() -> Array:
	return world.get_children().filter(func(n): return n is RelayCell and is_instance_valid(n))
