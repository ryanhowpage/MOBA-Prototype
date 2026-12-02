extends Node
## Paired online test for recaptured towers on Relay Prime:
##   godot --headless --path . res://tests/recaptured_tower_online_server.tscn -- --port=N --quick-draft --map=prime --team-size=5 &
##   godot --headless --path . res://tests/recaptured_tower_online_client.tscn -- --port=N
## The test server raises a recaptured tower for our team. Checks its puppet
## is flagged is_recaptured, so the top bar doesn't count it as a lane tower
## (which inflated the tower pips).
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


func _recaptured():
	for u in Game.units:
		if is_instance_valid(u) and u is Tower and u.team == net.my_team and u.unit_name == "Recaptured tower":
			return u
	return null


func _lane_towers() -> int:
	return Game.units.filter(func(u): return is_instance_valid(u) and u is Tower and u.team == net.my_team and not u.is_recaptured).size()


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
	check(await wait_for(func(): return _recaptured() != null, 20.0), "the recaptured tower arrives on the client")
	var t = _recaptured()
	if t == null:
		return finish()
	check(t.is_recaptured, "its puppet is flagged is_recaptured")
	check(t.unit_name == "Recaptured tower" and _lane_towers() == Game.units.filter(func(u): return is_instance_valid(u) and u is Tower and u.team == net.my_team and u.unit_name == "Tower").size(),
		"the top bar counts only lane towers, not the recaptured one (%d)" % _lane_towers())
	finish()
