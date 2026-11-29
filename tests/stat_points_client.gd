extends Node
## Online test for stat points. Start the test server first (it levels each
## player's champion to the cap and spends every rank and talent a few
## seconds into the match), then:
##   godot --headless --path . res://tests/stat_points_server.tscn -- --port=7777 --quick-draft &
##   godot --headless --path . res://tests/stat_points_client.tscn -- --port=7777
## Options: --address=<server>  --port=N
## It joins and drafts like client_smoke, waits for leftover skill points to
## arrive, checks the HUD's stat point picker shows, then buys stats through
## the same calls the picker and Ctrl+1-4 make and checks the server applies
## them (points, picks and health sync back) and ignores a bad index.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _net: DedicatedServer


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	var address := "127.0.0.1"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--address="):
			address = a.get_slice("=", 1)
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.champion = "res://data/flashpoint.tres"
	add_child(pilot)
	_net.rejected.connect(func(reason): _check(false, "server rejected us: " + reason))
	_check(_net.start_client(address, port) == OK, "client starts (%s:%d)" % [address, port])
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _finish() -> void:
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	var t := 0.0
	while _net.my_champ_id == 0 and t < 60.0:
		await _wait(0.1)
		t += 0.1
	_check(_net.my_champ_id != 0, "the server gave us a champion after the draft")
	if _net.my_champ_id == 0:
		_finish()
		return
	var world: ClientWorld = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(world)
	await _wait(1.0)
	var me: NetChampion = world.player
	_check(me != null and is_instance_valid(me), "our champion is on screen")
	if me == null:
		_finish()
		return

	t = 0.0
	while not me.has_leftover_point() and t < 30.0:
		await _wait(0.1)
		t += 0.1
	_check(me.level == Champion.max_level(), "the server leveled us to %d" % me.level)
	_check(me.has_leftover_point() and me.skill_points > 0, "leftover skill points arrive (%d)" % me.skill_points)
	if not me.has_leftover_point():
		_finish()
		return
	var hud: Hud = world._hud
	await _wait(0.2)
	_check(hud != null and hud._stat_points.visible, "the stat point picker shows")

	var left: int = me.skill_points
	var hp_before: float = me.max_hp
	_check(me.order_stat_point(1), "a health point order is sent")
	await _wait(0.6)
	_check(me.skill_points == left - 1 and me.stat_point_picks.get("health", 0) == 1,
		"the server spent the point on health (%d -> %d points)" % [left, me.skill_points])
	_check(me.max_hp > hp_before, "our health went up (%d -> %d)" % [int(hp_before), int(me.max_hp)])

	left = me.skill_points
	_check(not me.order_stat_point(99), "a bad index isn't sent")
	DedicatedServer.instance(get_tree()).send_stat_point(99)
	await _wait(0.6)
	_check(me.skill_points == left, "the server ignores a bad index")

	while me.skill_points > 0:
		var before: int = me.skill_points
		me.order_stat_point(0)
		await _wait(0.4)
		if me.skill_points >= before:
			break
	_check(me.skill_points == 0 and me.stat_point_picks.get("damage", 0) == left, "every leftover point can be spent (%d on damage)" % me.stat_point_picks.get("damage", 0))
	await _wait(0.3)
	_check(not hud._stat_points.visible, "the picker hides once the points are spent")
	_finish()
