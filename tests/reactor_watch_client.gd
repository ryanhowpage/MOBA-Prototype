extends Node
## Paired online test: the capture objective (The Spire's Beacon, The Delta's
## Reactor) as a spectator sees it. Start the test server, a player to start
## the match, then this:
##   godot --headless --path . res://tests/reactor_watch_server.tscn -- --port=N --quick-draft &
##   godot --headless --path . res://tests/client_smoke.tscn -- --port=N --stay=40 &
##   godot --headless --path . res://tests/reactor_watch_client.tscn -- --port=N
## (add --map=delta to the server for The Delta). The test server opens the
## objective 4 s into the match. Checks the spectator's copy leaves "closed"
## and opens (it stayed frozen in "closed" when spectators and replays weren't
## sent its state).
## Prints PASS/FAIL lines; exits 1 on any failure.
var net: DedicatedServer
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
	net.want_spectate = true
	if net.start_client("127.0.0.1", port) != OK or not await wait_for(func(): return net.watch_ready, 90.0):
		check(false, "the match welcomed us as a spectator (needs a player running, see the header)")
		return finish()
	var world: ClientWorld = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(world)
	if not await wait_for(func(): return Game.reactor() != null, 10.0):
		check(false, "this map has a capture objective (%s)" % Game.map_id)
		return finish()
	check(Game.spectating and Game.player == null, "spectating %s" % MatchSetup.map_title(Game.map_id))
	var r := Game.reactor()
	check(await wait_for(func(): return r.state != "closed", 25.0),
		"the spectator sees the objective open (state %s, match time %.1f s)" % [r.state, Game.match_time])
	check(r.visual_only, "the spectator's copy only draws the server's state")
	finish()
