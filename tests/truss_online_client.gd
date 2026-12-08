extends Node
## Paired with truss_online_server.tscn -- --quick-draft --map=prime --port=N.
## Truss online: the turret and Keystone pylon arrive as attackable puppets
## with their health, the Blast Wall arrives as a "blast" construct that
## also blocks the client's walk prediction, and his own team sees his mine.
var net: DedicatedServer


func _ready() -> void:
	run.call_deferred()


func wait_for(check: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while not check.call() and Time.get_ticks_msec() < end:
		await get_tree().create_timer(0.05).timeout
	return check.call()


func fail(what: String) -> void:
	printerr("FAIL " + what)
	get_tree().quit(1)


func run() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = arg.get_slice("=", 1).to_int()
	net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = net
	pilot.requested_map = MatchSetup.MAP_PRIME
	pilot.champion = "res://data/truss.tres"
	add_child(pilot)
	var world: ClientWorld = load("res://net/client.tscn").instantiate()
	if net.start_client("127.0.0.1", port) != OK or not await wait_for(func(): return net.my_champ_id > 0, 80.0):
		return fail("server connection/draft")
	if pilot.locked != pilot.champion:
		return fail("expected Truss in the draft, locked " + pilot.locked)
	add_child(world)
	if not await wait_for(func(): return world.player != null and world.player.ability_rank("R") == 3, 35.0):
		return fail("replicated level")
	print("PASS Truss is drafted and levelled")
	var me: Vector3 = world.player.position
	net.send_cast("Q", me + Vector3.RIGHT * 3.0)
	var builds := func(role: String): return world.get_children().filter(func(n): return n is TrussBuild and n.role == role)
	if not await wait_for(func(): return not builds.call("turret").is_empty(), 5.0):
		return fail("turret puppet never spawned")
	var tur: TrussBuild = builds.call("turret")[0]
	if not tur.puppet or absf(tur.max_hp - 320.0) > 1.0:
		return fail("turret puppet health (%.0f)" % tur.max_hp)
	print("PASS the Arc Turret arrives as an attackable puppet with 320 health")
	if tur.sight_radius < 6.0:
		return fail("turret puppet sight (%.1f), fog would hide its firing range" % tur.sight_radius)
	print("PASS the turret puppet sees its 6 m firing range")
	net.send_cast("W", me + Vector3.LEFT * 4.0)
	var walls := func(): return world.get_children().filter(func(n): return n is Construct and n.kind == "blast")
	if not await wait_for(func(): return not walls.call().is_empty() and walls.call()[0]._up, 5.0):
		return fail("Blast Wall never drawn")
	if Construct.blast_circles().is_empty():
		return fail("Blast Wall doesn't block the client's walk prediction")
	print("PASS the Blast Wall is drawn and blocks walk prediction")
	net.send_cast("E", me + Vector3.BACK * 3.0)
	if not await wait_for(func(): return world.get_children().any(func(n): return n is TripwireMine), 5.0):
		return fail("own team never sees the mine")
	print("PASS his own team sees his mine")
	net.send_cast("R", me + Vector3.RIGHT * 2.0)
	if not await wait_for(func(): return not builds.call("pylon").is_empty(), 5.0):
		return fail("pylon puppet never spawned")
	var pylon: TrussBuild = builds.call("pylon")[0]
	if absf(pylon.max_hp - 1200.0) > 1.0:
		return fail("pylon health (%.0f)" % pylon.max_hp)
	print("PASS the Keystone pylon arrives with 1200 health")
	get_tree().quit()
