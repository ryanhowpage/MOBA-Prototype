extends Node
## Paired online test for Relay Prime sync (a real server, 5v5 default map):
##   godot --headless --path . res://net/server.tscn -- --port=N --quick-draft --map=prime --team-size=5 &
##   godot --headless --path . res://tests/relay_prime_online_client.tscn -- --port=N
## Checks the client builds the Relay gate arena (floor, walls, portals) and
## knows where it is (Game.arena_rect), so a move order or the camera inside
## the arena stays in it instead of clamping back to the main map.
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
	check(Game.map_id == MatchSetup.MAP_PRIME,
		"playing a Relay gate map (%s)" % Game.map_id)
	await _check_arena()
	finish()


func _check_arena() -> void:
	var arenas := world.get_children().filter(func(n): return n is RelayArena)
	check(arenas.size() == 1, "the client builds the Relay gate arena (%d found)" % arenas.size())
	check(Game.arena_rect.size != Vector2.ZERO, "Game.arena_rect is set on the client (%s)" % Game.arena_rect)
	if Game.arena_rect.size == Vector2.ZERO:
		return
	var mid := Vector3(Game.arena_rect.get_center().x, 0.0, Game.arena_rect.get_center().y)
	var inside := mid + Vector3(2.0, 0.0, -1.5)
	check(Game.in_arena(mid), "the arena's middle counts as in the arena")
	check(Game.flat_dist(Game.clamp_to_map(inside), inside) < 0.01,
		"a move order inside the arena isn't clamped back to the main map")
