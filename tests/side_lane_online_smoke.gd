extends Node
## Smoke test for The Delta's side lane online. Start a server first, then run:
##   godot --headless --path . res://tests/quick_end_server.tscn -- --port=7777 --map=delta --quick-draft --knockout-after=8 --end-after=150 &
##   godot --headless --path . res://tests/side_lane_online_smoke.tscn -- --port=7777
## It plays the real client scene and checks: before the knockout there are
## three lanes; once the server knocks red out, the client joins red's two
## lanes; and both remaining teams' minions reach red's empty base.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _net: DedicatedServer


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
	_net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.champion = "res://data/beepis.tres"
	add_child(pilot)
	_net.rejected.connect(func(reason): _check(false, "server rejected us: " + reason))
	_check(_net.start_client("127.0.0.1", port) == OK, "client starts")
	if not await _until(func(): return _net.my_champ_id != 0, 60.0):
		_check(false, "the match starts")
		_finish()
		return
	add_child((load("res://net/client.tscn") as PackedScene).instantiate())
	await get_tree().create_timer(1.0).timeout
	_check(Game.lanes.size() == 3 and Game.side_lane() == null and Game.eliminated.is_empty(), "three lanes before the knockout")
	var out := await _until(func(): return Game.is_eliminated(Game.TEAM_RED), 30.0)
	_check(out, "red is knocked out")
	var side := Game.side_lane()
	_check(side != null and side.has_team(Game.TEAM_BLUE) and side.has_team(Game.TEAM_GREEN), "the client joins red's lanes into one between blue and green")
	var red_home: Vector3 = Game.map_info[Game.TEAM_RED]["fountain"]
	var seen := {}
	# Our own team's fog of war hides green's wave until blue's gets there.
	var met := await _until(func():
		for u in Game.units:
			if is_instance_valid(u) and u is Minion and Game.flat_dist(u.global_position, red_home) < 25.0:
				seen[u.team] = true
		return seen.has(Game.TEAM_BLUE) and seen.has(Game.TEAM_GREEN), 100.0)
	_check(met and not seen.has(Game.TEAM_RED), "blue's and green's waves meet in red's base (%s)" % str(seen.keys()))
	_finish()


func _until(cond: Callable, timeout: float) -> bool:
	var end := Time.get_ticks_msec() + int(timeout * 1000.0)
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		await get_tree().process_frame
	return cond.call()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("ALL PASSED: 0 failure(s)" if _failures == 0 else "FAILED: %d failure(s)" % _failures)
	_net.leave()
	get_tree().quit(1 if _failures > 0 else 0)
