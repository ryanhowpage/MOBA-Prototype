extends Node
## Paired online test for planted Signal Cells (SignalBeacon) on Relay Prime:
##   godot --headless --path . res://tests/signal_beacon_online_server.tscn -- --port=N --quick-draft --map=prime --team-size=5 &
##   godot --headless --path . res://tests/signal_beacon_online_client.tscn -- --port=N
## The test server plants a Signal beacon for our team 25 m from us. Checks
## it arrives as a SignalBeacon puppet (its mast, not a plain capsule) with
## its 16 m sight, so it clears our fog like offline.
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


func _beacon():
	for u in Game.units:
		if is_instance_valid(u) and u.team == net.my_team and u.unit_name == "Signal beacon":
			return u
	return null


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
	check(await wait_for(func(): return _beacon() != null, 20.0), "our planted Signal beacon arrives on the client")
	var b = _beacon()
	if b == null:
		return finish()
	check(b is SignalBeacon, "it is a SignalBeacon (mast model), not a plain unit (%s)" % b.get_class())
	check(is_equal_approx(b.sight_radius, load("res://data/team_rules.tres").beacon_sight),
		"it has the beacon's sight radius (%.1f m)" % b.sight_radius)
	check(Game.vision.sight_sources(net.my_team).has(b), "it is one of our fog sight sources, so it clears our fog")
	check(b.puppet, "it is a server puppet (it doesn't simulate on the client)")
	finish()
