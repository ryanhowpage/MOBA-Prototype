extends Node
## Online test for hold-to-charge abilities (Salvor's Reel In). Start the
## stat points test server first (it levels each player to the cap and
## spends every rank a few seconds into the match), then:
##   godot --headless --path . res://tests/charge_online_server.tscn -- --port=7777 --quick-draft --map=prime &
##   godot --headless --path . res://tests/charge_online_client.tscn -- --port=7777
## Options: --address=<server>  --port=N  --voyager=shear (play Shear's
## Molten Breach instead: also checks the charge moves Shear and leaves its
## burning seam on our screen)
## (Use tests/charge_online_server.tscn in place of stat_points_server.tscn:
## it also gives the ultimate back 5 s after each cast.)
## It plays Salvor with effects and sound forced on, and checks: pressing R
## shows the charge at once (charging state, ChargeFx ring, charge sound)
## without spending anything; letting go reaches the server, which fires it
## (the cooldown sticks after the server's answer); holding past the full
## charge makes the server fire it by itself and tell us (the ring clears);
## and the protocol was bumped for the new release message.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _voyager := "salvor"
var _net: DedicatedServer


func _ready() -> void:
	AbilityFx.force = true
	Audio.enabled = true
	Audio.cull_distance = INF
	_start.call_deferred()


func _start() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	var address := "127.0.0.1"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--address="):
			address = a.get_slice("=", 1)
		elif a.begins_with("--voyager="):
			_voyager = a.get_slice("=", 1)
	get_tree().create_timer(150.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.champion = "res://data/%s.tres" % _voyager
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


## Polls `done` every 0.1 s until it's true or `seconds` pass; true if it
## came true. A loaded CI runner can take well over a second to answer, so
## checks on the server's answer wait for it instead of a fixed time.
func _wait_until(done: Callable, seconds: float) -> bool:
	var t := 0.0
	while not done.call() and t < seconds:
		await _wait(0.1)
		t += 0.1
	return done.call()


## What the server last told us, for a failure line: its view of R's
## cooldown and our mana, its clock, and how fresh our updates are.
func _server_view(me: NetChampion) -> String:
	var state: Dictionary = _net._private_whole
	return "server says R %.1f s, mana %.0f, clock %.1f s; charge accepted %s; snapshot tick %d; ping %.0f ms" % [
		float(state.get("cooldowns", {}).get("R", -1.0)), float(state.get("mana", -1.0)),
		float(state.get("match_time", -1.0)), me._charge_confirmed, _net.last_snapshot_tick, _net.round_trip_ms()]


func _finish() -> void:
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _null_burst(world: ClientWorld, me: NetChampion) -> void:
	for i in 100:
		if me.ranks.get("R", 0) == 3 and me.charges_ready("R") >= 3:
			break
		await _wait(0.1)
	_check(me.ranks.get("R", 0) == 3, "server ranked Event Void")
	var cones := []
	world.child_entered_tree.connect(func(node):
		if node is ConeEffect and node.visual_only and node.ability != null:
			cones.append(node.ability.band_width))
	_check(me.cast("E", me.global_position + Vector3.FORWARD), "cast Fade")
	await _wait(0.6)
	_check(not cones.is_empty() and is_equal_approx(cones[-1], 0.6), "client drew the transmitted Fade band")
	var count := me.charges_ready("R")
	for i in count:
		var before := me.mana
		var cost := me.burst_mana_cost("R", me.abilities.R)
		_check(me.cast("R", me.global_position + Vector3.FORWARD), "cast burst charge %d" % (i+1))
		var left := count - i - 1
		_check(me.charges_ready("R") == left and is_equal_approx(before - me.mana, cost), "immediate prediction of mana and charges")
		if left > 0:
			_check(not me.can_cast("R") and me.cooldowns.R == 0, "predicted gap without cooldown")
		await _wait(0.35)
		var state: Dictionary = _net._private_whole
		_check(int(state.charges.get("R", -1)) == left and me.charges_ready("R") == left, "server and client show %d charges" % left)
		if left > 0:
			_check(state.get("burst", {}).has("R") and me.burst_window_left("R") > 0, "authoritative burst window")
			await _wait(0.85)
		else:
			_check(not state.get("burst", {}).has("R") and me.cooldowns.R > 0, "server starts final cooldown")


func _run() -> void:
	_check(DedicatedServer.PROTOCOL_VERSION >= 33, "protocol bumped for the charge release (%d)" % DedicatedServer.PROTOCOL_VERSION)
	var t := 0.0
	while _net.my_champ_id == 0 and t < 60.0:
		await _wait(0.1)
		t += 0.1
	_check(_net.my_champ_id != 0, "the server gave us a Voyager after the draft")
	if _net.my_champ_id == 0:
		_finish()
		return
	var world: ClientWorld = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(world)
	await _wait(1.0)
	var me: NetChampion = world.player
	_check(me != null and is_instance_valid(me), "our Voyager is on screen")
	if me == null:
		_finish()
		return
	_check(FxCatalog.champion_id(me) == _voyager, "we play %s" % _voyager)
	t = 0.0
	while me.ranks.get("R", 0) <= 0 and t < 30.0:
		await _wait(0.1)
		t += 0.1
	if _voyager == "null":
		await _null_burst(world, me)
		_finish()
		return
	_check(me.ranks.get("R", 0) > 0, "Reel In is learned (rank %d)" % me.ranks.get("R", 0))
	var a: AbilityData = me.abilities["R"]
	_check(a.is_charged(), "Reel In charges while held (%.1f s)" % a.charge_time)
	await _wait(0.5)
	var fx: ChargeFx = me.get_node_or_null("ChargeFx")
	_check(fx != null, "Salvor has a charge indicator")

	# Tap: press, hold a moment, let go.
	t = 0.0
	while not me.can_cast("R") and t < 10.0:
		await _wait(0.1)
		t += 0.1
	var mana0: float = me.mana
	var pos0: Vector3 = me.global_position
	var aim: Vector3 = me.global_position + Vector3(10, 0, 0)
	if _voyager == "salvor":
		aim = me.global_position
	_check(me.cast("R", aim), "pressing R starts the charge")
	_check(me.is_charging() and me.cooldowns.get("R", 0.0) <= 0.0, "the charge shows at once, nothing spent yet")
	_check(Audio._charge_players.has(me.get_instance_id()), "the charge sound plays")
	await _wait(0.3)
	_check(fx != null and fx.visible and fx.fraction() > 0.1 and fx.fraction() < 0.5,
		"the ring grows while charging (%.2f full)" % (fx.fraction() if fx != null else -1.0))
	_check(me.release_charge(aim), "letting go fires it")
	_check(not me.is_charging() and not Audio._charge_players.has(me.get_instance_id()), "the ring and sound stop on release")
	# Watch the lowest mana over the next second (in the fountain, its 12%/s
	# regen refills a 100-mana cast within that second), and up to 5 s if the
	# server's answer hasn't come yet (a loaded CI runner can be that slow).
	var low_mana: float = me.mana
	var t_fired := 0.0
	while t_fired < 5.0 and (t_fired < 1.0 or not (me.cooldowns.get("R", 0.0) > 10.0 and low_mana < mana0 - 1.0)):
		await _wait(0.1)
		t_fired += 0.1
		low_mana = minf(low_mana, me.mana)
	_check(me.cooldowns.get("R", 0.0) > 10.0, "the server fired it: R is on cooldown (%.0f s after %.1f s; %s)" % [
		me.cooldowns.get("R", 0.0), t_fired, _server_view(me)])
	_check(low_mana < mana0 - 1.0, "and the mana is spent (%.0f -> %.0f)" % [mana0, low_mana])
	if fx != null:
		_check(not fx.visible, "the ring is gone")
	if a.kind == "ram":
		_check(Game.flat_dist(pos0, me.global_position) > 2.5, "the charge moved us (%.1f m)" % Game.flat_dist(pos0, me.global_position))
		var seams := 0
		for z in TrailZone.trails:
			if is_instance_valid(z) and z.visual_only:
				seams += 1
		_check(seams >= 1, "its burning seam shows on our screen (%d)" % seams)

	# The server refuses a press it can't take (here: R is still on its
	# cooldown though our screen says ready): the charge we show is dropped,
	# and a quick release never draws a cast.
	me.cooldowns["R"] = 0.0
	_check(me.cast("R", me.global_position), "a press the server will refuse still shows at once")
	await _wait(me.net.round_trip_ms() / 1000.0 + NetChampion.CHARGE_ANSWER_GRACE + 0.4)
	_check(not me.is_charging() and not Audio._charge_players.has(me.get_instance_id()),
		"the server refused it: the charge and its sound are dropped")
	me.cooldowns["R"] = 0.0
	me._predicted_fx.clear()
	_check(me.cast("R", me.global_position) and me.release_charge(me.global_position), "a refused tap is sent")
	_check(me._predicted_fx.is_empty(), "a tap the server hasn't accepted draws no cast yet")
	await _wait(me.net.round_trip_ms() / 1000.0 + NetChampion.CHARGE_ANSWER_GRACE + 0.4)
	_check(me._predicted_fx.is_empty() and me._release_unconfirmed.is_empty(), "the refused tap never draws a cast")

	# Hold past full: the server fires it by itself and tells us. (The test
	# server gives the ultimate back 5 s after it goes on cooldown.)
	t = 0.0
	while not me.can_cast("R") and t < 10.0:
		await _wait(0.1)
		t += 0.1
	_check(me.can_cast("R"), "R is back (test server)")
	var held_from: Vector3 = me.global_position
	_check(me.cast("R", held_from + Vector3.RIGHT * 10.0), "pressing R again starts a charge")
	if a.kind == "ram":
		await _wait(0.4)
		me.update_charge_aim(held_from - Vector3.RIGHT * 10.0)
	await _wait(a.charge_time + 1.0)
	# Then up to 5 s more for the server's word on a loaded runner.
	await _wait_until(func() -> bool: return not me.is_charging() and me.cooldowns.get("R", 0.0) > 10.0, 5.0)
	if a.kind == "ram":
		_check(me.global_position.x < held_from.x - 2.0, "the server auto-released along the updated aim")
	_check(not me.is_charging(), "holding past a full charge: the server fired it and told us")
	_check(me.cooldowns.get("R", 0.0) > 10.0, "R is on cooldown after the server's release (%.0f s; %s)" % [
		me.cooldowns.get("R", 0.0), _server_view(me)])
	_check(not Audio._charge_players.has(me.get_instance_id()), "the charge sound stopped")
	# The key-up after it already fired does nothing.
	_check(not me.release_charge(me.global_position), "letting go afterwards does nothing")
	_finish()
