extends Node
## Online test for the camera kick and held bodies when your ultimate hits
## (UltImpact). Start the server, then the client:
##   godot --headless --path . res://tests/ult_impact_online_server.tscn -- --port=7777 --quick-draft --map=prime &
##   godot --headless --path . res://tests/ult_impact_online_client.tscn -- --port=7777
## Plays Coil against a bot that the server keeps beside it, with effects
## forced on, and checks: Q gives no kick; R kicks the camera when the server's
## hit arrives, holds the enemy's body, and moves neither the mouse's aim nor
## our Voyager's walk; and nothing kicks with the setting off.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _net: DedicatedServer


func _ready() -> void:
	AbilityFx.force = true
	_start.call_deferred()


func _start() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
	get_tree().create_timer(140.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.champion = "res://data/coil.tres"
	add_child(pilot)
	_net.rejected.connect(func(reason): _check(false, "server rejected us: " + reason))
	_check(_net.start_client("127.0.0.1", port) == OK, "client starts")
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _until(done: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not done.call() and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	return done.call()


func _finish() -> void:
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	if not await _until(func() -> bool: return _net.my_champ_id != 0, 60.0):
		_check(false, "the server gave us a Voyager")
		_finish()
		return
	var world: ClientWorld = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(world)
	Display.camera_options["screen_impact"] = true
	await _until(func() -> bool: return world.player != null and world.player.ranks.get("R", 0) > 0, 40.0)
	var me: NetChampion = world.player
	var rig := Game.camera as CameraRig
	var foe = [null]
	var near := func() -> bool:
		for u in Game.units:
			if is_instance_valid(u) and u is Champion and u.team != me.team and Game.flat_dist(u.global_position, me.global_position) < 2.6:
				foe[0] = u
				return true
		return false
	_check(await _until(near, 20.0), "the enemy Voyager stands beside us")
	if foe[0] == null or rig == null:
		_finish()
		return
	_check(await _until(func() -> bool: return me.can_cast("Q"), 10.0) and me.cast("Q", foe[0].global_position), "Q cast")
	await get_tree().create_timer(1.0).timeout
	_check(rig.impact_at == -INF, "Q gives no kick")

	await _until(func() -> bool: return me.can_cast("R") and near.call(), 15.0)
	var m := Vector2(200, 150)
	var aim := rig._ground_at(m) - rig.looking_at()
	_check(me.cast("R", foe[0].global_position), "R cast")
	_check(await _until(func() -> bool: return rig.impact_at > -INF, 5.0), "the server's hit kicks the camera")
	_check(foe[0].model._freeze_left > 0.0 or foe[0].model._freeze_owed > 0.0 or foe[0].is_winding_up() or foe[0].model.cast_pulse > 0.0, "the enemy's body holds")
	me.order_move(me.global_position + Vector3(0, 0, -6))
	var from := me.global_position
	var most := 0.0
	var off := 0.0
	var end := Time.get_ticks_msec() + 500
	while Time.get_ticks_msec() < end:
		most = maxf(most, Vector2(rig.h_offset, rig.v_offset).length())
		off = maxf(off, (rig._ground_at(m) - rig.looking_at()).distance_to(aim))
		await get_tree().process_frame
	_check(most > 0.1, "the picture moves (%.2f m)" % most)
	_check(off < 0.001, "the mouse aims at the same spot all along (%.4f m off)" % off)
	_check(rig.h_offset == 0.0 and rig.v_offset == 0.0, "and it settles")
	_check(Game.flat_dist(from, me.global_position) > 0.8, "our Voyager walks on (%.1f m)" % Game.flat_dist(from, me.global_position))

	Display.camera_options["screen_impact"] = false
	_check(await _until(func() -> bool: return me.can_cast("R") and near.call(), 25.0), "R is back (test server)")
	rig.impact_at = -INF
	_check(me.cast("R", foe[0].global_position), "R cast again")
	await get_tree().create_timer(1.5).timeout
	_check(rig.impact_at == -INF, "no kick with the setting off")
	_finish()
