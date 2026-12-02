extends Node
## Paired with tests/bonds_online_server.tscn -- --quick-draft --port=N.
## Drafts online; the test server seats us as Summit with Capcom beside us
## (bots may take Summit in the draft, so it swaps our pick), and checks
## the Beacon pair bond is live on the dedicated server: the server sends
## it in our private state, switched on, and its +6 ability haste reaches
## our champion.
var net: DedicatedServer


func _ready() -> void:
	run.call_deferred()


func wait_for(check: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while not check.call() and Time.get_ticks_msec() < end:
		await get_tree().create_timer(0.05).timeout
	return check.call()


func fail(msg: String) -> void:
	printerr("FAIL " + msg)
	get_tree().quit(1)


func run() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = arg.get_slice("=", 1).to_int()
	net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = net
	pilot.champion = "res://data/summit.tres"
	add_child(pilot)
	var world: ClientWorld = load("res://net/client.tscn").instantiate()
	if net.start_client("127.0.0.1", port) != OK or not await wait_for(func(): return net.my_champ_id > 0, 80.0):
		return fail("server connection/draft")
	add_child(world)
	if not await wait_for(func(): return world.player != null, 20.0):
		return fail("our champion never arrived")
	if world.player.data.resource_path != "res://data/summit.tres":
		return fail("drafted %s, not Summit" % world.player.data.resource_path)
	print("PASS seated as Summit")
	var beacon_on := func():
		for r in world.player.bond_rows:
			if r is Array and r.size() >= 3 and str(r[0]) == "Beacon" and bool(r[2]):
				return true
		return false
	if not await wait_for(func(): return not world.player.bond_rows.is_empty(), 10.0):
		return fail("the server sends no pair bonds (bonds are dead online)")
	print("PASS the server sends our pair bonds")
	if not await wait_for(beacon_on, 5.0):
		return fail("Beacon is not switched on: %s" % [world.player.bond_rows])
	print("PASS Beacon (passive bond) is on")
	if not await wait_for(func(): return world.player.synergy_stats.has("Beacon"), 5.0):
		return fail("Beacon's stats never reach our champion: %s" % [world.player.synergy_stats])
	print("PASS Beacon's ability haste reaches our champion")
	print("ALL PASSED")
	get_tree().quit(0)
