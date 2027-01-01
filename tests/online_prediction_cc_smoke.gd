extends Node3D
## N63: online, our own Voyager's movement prediction (net/net_champion.gd)
## holds still while the server holds it: rooted, taunted, or in Transfer
## Orbit's wind-up. Before the fix it walked ahead locally and snapped back
## on the next reconcile (rubber-banding).
##   godot --headless --path . res://tests/online_prediction_cc_smoke.tscn
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const Held := preload("res://tests/held.gd")

var failures := 0


class RecordingServer extends DedicatedServer:
	var last_cast_key := ""
	var aimed_at := 0
	var last_charge_request := 0

	func round_trip_ms() -> float:
		return 50.0

	func steady_round_trip_ms() -> float:
		return 50.0

	func send_move(_point: Vector3) -> void:
		pass

	func send_attack_move(_point: Vector3) -> void:
		pass

	func send_recall() -> void:
		pass

	func send_cast(key: String, _point: Vector3, _shift_request := 0, charge_request := 0) -> void:
		last_cast_key = key
		last_charge_request = charge_request

	func send_attack(target_id: int) -> void:
		aimed_at = target_id


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _test_recast(client: ClientWorld, server: RecordingServer) -> void:
	var c := NetChampion.new()
	c.apply_data(load("res://data/meridian.tres"), Game.TEAM_BLUE)
	c.puppet = true
	add_child(c)
	c.net = server
	client.player = c
	c.ranks.W = 1
	c.cooldowns.W = 10.0
	c.mana = 0.0
	var closed := server._private_state(c)
	c._recast_until.W = Game.match_time + 6.0
	var opened := server._private_state(c)
	c._recast_until.clear()
	var peer := {}
	for state in [closed, closed, opened]:
		server._private(DedicatedServer._private_changes(peer, state))
	client._apply_private(server._private_whole)
	c.grounded_time = 1.0
	check(not c.cast("W", Vector3.ZERO) and c._recast_until.has("W"), "Grounding blocks the jump but preserves Waypoint")
	c.grounded_time = 0.0
	server.last_cast_key = ""
	check(c.cast("W", Vector3.ZERO) and server.last_cast_key == "W", "Waypoint recast reaches the server on cooldown with no mana")
	check(c.mana == 0.0 and c.cooldowns.W == 10.0 and not c.can_cast("W"), "A recast spends no mana, keeps the cooldown and closes its window")
	client._apply_private(opened)
	var delayed := DedicatedServer._private_changes(peer, opened)
	server._private(DedicatedServer._private_changes(peer, closed))
	server._private(delayed)
	client._apply_private(server._private_whole)
	check(not c.can_cast("W"), "A late delta cannot reopen a closed window")
	c.alive = false
	client._apply_private(opened)
	check(not c._recast_until.has("W"), "A dead Voyager cannot regain a stale recast")
	c.alive = true
	client._apply_private(opened.merged({"match_time": opened.match_time + 6.0}, true))
	check(not c._recast_until.has("W"), "Expired recasts stay closed")
	Game.match_time -= 6.0
	c.free()


func _test_charge_snapshots(client: ClientWorld, server: RecordingServer) -> void:
	var photon := NetChampion.new()
	photon.apply_data(load("res://data/photon.tres"), Game.TEAM_BLUE)
	photon.puppet = true
	add_child(photon)
	photon.net = server
	client.player = photon
	photon.ranks.Q = 1
	photon.charges.Q = 2
	var before := server._private_state(photon)
	check(photon.cast("Q", Vector3.RIGHT), "Photon predicts the first charge")
	var first_ack := server.last_charge_request
	var after_first := server._private_state(photon)
	after_first.charge_ack = first_ack
	check(photon.cast("Q", Vector3.RIGHT), "Photon predicts the last charge")
	client._apply_private(before)
	check(not photon.can_cast("Q") and photon.cooldowns.Q > 0.0, "a pre-cast snapshot cannot restore the charges or stop recharge")
	client._apply_private(after_first)
	check(not photon.can_cast("Q"), "acknowledging only the first cast preserves the second spend")
	# A refusal acknowledges the request too and restores the real count.
	after_first.charge_ack = server.last_charge_request
	client._apply_private(after_first)
	check(photon.charges_ready("Q") == 1 and photon.can_cast("Q"), "the server can reject a predicted spend")
	photon.free()


func _ready() -> void:
	Game.reset()
	Game.world = self
	Game.presentation = false
	var me := NetChampion.new()
	me.apply_data(load("res://data/summit.tres"), 0)
	me.puppet = true
	add_child(me)
	var foe := Champion.new()
	foe.apply_data(load("res://data/glass.tres"), 1)
	foe.puppet = true
	add_child(foe)
	foe.position = Vector3(20, 0, 0)
	me.recall_left = -1.0
	Game.match_time = 100.0

	var client := ClientWorld.new()
	client.net = RecordingServer.new()
	client.player = me
	client._targets[client.net.my_champ_id] = me.position
	var creep := Minion.new()
	creep.configure("melee", me.team)
	creep.puppet = true
	creep.set_meta("net_seen", true)
	add_child(creep)
	creep.position = me.position + Vector3(0.2, 0, 0)
	var origin := me.position
	me.stow_left = 1.0
	me.order_move(Vector3.RIGHT * 5.0)
	me.order_attack_move(Vector3.RIGHT * 5.0)
	check(me.predict_target == null, "stowed movement orders do not queue a predicted walk")
	me.predict_target = Vector3.RIGHT * 5.0
	client._move_player(1.0 / 60.0)
	check(not me.can_predict_move() and me.position == origin, "a stowed puppet ignores pending movement and minion push")
	me.predict_target = null
	me.stow_left = 0.0
	me.scatter_time = 1.0
	client._move_player(1.0 / 60.0)
	check(me.position == origin, "Scatter passes through minions during prediction")
	me.scatter_time = 0.0
	client._move_player(1.0 / 60.0)
	check(me.position.x < origin.x, "the local Voyager predicts the push from a visible minion")
	me.position = origin
	me.veil_time = 1.0
	client._move_player(1.0 / 60.0)
	check(me.position == origin, "Veil suppresses predicted minion collision")
	me.veil_time = 0.0
	me.stealthed = true
	client._move_player(1.0 / 60.0)
	check(me.position == origin, "stealth suppresses predicted minion collision")
	me.stealthed = false
	creep.team = foe.team
	client._move_player(1.0 / 60.0)
	check(me.position == origin, "a visible enemy wave cannot bump a player it cannot see")
	me.collision_teams = 1 << foe.team
	client._move_player(1.0 / 60.0)
	check(me.position.x < origin.x, "the server enables the wave's push when it sees the player")
	me.position = origin
	creep.free()
	if not Held.out("stowaway"):
		var rider := NetChampion.new()
		rider.apply_data(load("res://data/stowaway.tres"), me.team)
		rider.puppet = true
		add_child(rider)
		rider.net = client.net
		rider.ranks.R = 1
		rider._recast_until["R"] = Game.match_time + 5.0
		check(rider.cast("R", Vector3.ZERO) and client.net.last_cast_key == "R", "Breakout sends its recast to the server")
		check(rider._predicted_fx.is_empty(), "Breakout waits for the server burst before playing its recast cue")
		rider.free()
	me.pet = Pet.new()
	me.pet.respawn_left = 4.5
	var reboot := client.net._private_state(me)
	me.pet.respawn_left = 0.0
	client._apply_private(reboot)
	check(is_equal_approx(me.pet.respawn_left, 4.5), "The Pickler's reboot timer reaches its owner")
	me.pet.free()
	me.pet = null
	var original_armor := me.armor
	var level_row := DedicatedServer._quantize_row(31, me)
	level_row[8] = me.level + 1
	me.net = client.net
	client._units[31] = me
	client._on_snapshot(0, [level_row], {})
	var leveled := client.net._private_state(me)
	leveled.level = level_row[8]
	client._apply_private(leveled)
	check(me.level == level_row[8] and me.armor > original_armor, "A unit row before private state cannot mask a level-up")
	# Our death and respawn arrive as snapshot rows; an unlocked camera follows
	# the respawn to the spot the server put us at.
	var cam := CameraRig.new()
	cam.follow = me
	cam.locked = false
	add_child(cam)
	cam.look_at_point(Vector3(0, 0, 10))
	var row := DedicatedServer._quantize_row(31, me)
	row[6] &= ~DedicatedServer.FLAG_ALIVE
	client._on_snapshot(0, [row.duplicate()], {})
	cam._process(0.0)
	check(not me.alive and Game.flat_dist(cam._focus, Vector3(0, 0, 10)) < 0.1, "online, dying leaves an unlocked camera alone")
	row[1] = -30.0
	row[2] = 5.0
	row[6] |= DedicatedServer.FLAG_ALIVE
	client._on_snapshot(0, [row.duplicate()], {})
	cam._process(0.0)
	check(me.alive and Game.flat_dist(cam._focus, Vector3(-30, 0, 5)) < 0.1, "online, respawning jumps it to the respawn spot")
	cam.free()
	me.global_position = origin
	client._units.erase(31)
	var base_armor := me.armor
	me.add_timed_stats("item_unyielding", {"armor": 40.0}, 3.0)
	var buffed := client.net._private_state(me)
	me.timed_stats.clear()
	me.recalculate_stats()
	client._apply_private(buffed)
	check(is_equal_approx(me.armor, base_armor + 40.0), "Private state restores a timed item bonus")
	client._apply_private(buffed.merged({"timed_stats": {}}, true))
	check(is_equal_approx(me.armor, base_armor), "A cleared timed bonus leaves the panel")
	_test_recast(client, client.net)
	_test_charge_snapshots(client, client.net)
	client.net.free()
	client.free()

	me.predict_target = Vector3(10, 0, 0)
	check(me.can_predict_move(), "a free Voyager predicts its walk")
	# A puppet learns a root from the "rooted" event (FxDirector sets root_until).
	me.root_until = Game.match_time + 1.5
	check(not me.can_predict_move(), "rooted: no predicted walk")
	me.root_until = 0.0
	# A puppet's taunt comes from the snapshot flag (taunt_by stays null).
	me.taunt_time = 1.0
	check(not me.can_predict_move(), "taunted: no predicted walk")
	me.taunt_time = 0.0
	# Transfer Orbit's wind-up comes in the private state.
	me.orbit_windup = 0.8
	check(not me.can_predict_move(), "Transfer Orbit wind-up: no predicted walk")
	me.orbit_windup = 0.0
	check(me.can_predict_move(), "free again: the walk is predicted again")

	me.predict_target = null
	me.attack_target = foe
	check(me.can_predict_chase(), "a free Voyager predicts its chase to an attack target")
	me.root_until = Game.match_time + 1.5
	check(not me.can_predict_chase(), "rooted: no predicted chase")
	me.root_until = 0.0
	me.taunt_time = 1.0
	check(not me.can_predict_chase(), "taunted: no predicted chase")
	me.taunt_time = 0.0
	me.orbit_windup = 0.8
	check(not me.can_predict_chase(), "Transfer Orbit wind-up: no predicted chase")
	me.orbit_windup = 0.0

	me.beam_channel_left = 1.0
	check(not me.can_predict_chase(), "a beam channel holds an existing chase")
	me.attack_target = null
	var server := RecordingServer.new()
	me.net = server
	foe.set_meta("net_id", 7)
	me.order_attack(foe)
	check(server.aimed_at == 7 and me.attack_target == null, "attacking aims the beam without acquiring a chase target")
	me.beam_channel_left = 0.0
	me.order_attack(foe)
	check(me.can_predict_chase(), "attacking after the channel starts a chase")
	me._windup_left = 0.1
	check(not me.can_predict_chase(), "server wind-up pauses an out-of-range chase")
	me._windup_left = -1.0
	me._pred_windup = 0.1
	check(not me.can_predict_chase(), "predicted wind-up also pauses a chase")
	me._pred_windup = -1.0
	me._move_wait = 0.08
	me.order_move(foe.position)
	check(is_equal_approx(me.order_delay(), 0.08), "reconciliation includes the unsent steering interval")
	me._order_delay_until_usec = 0
	check(is_equal_approx(me.order_delay(), 0.08), "a long walk keeps its steering delay until arrival")
	me.order_attack(foe)
	check(me.order_delay() == 0.0, "an attack replaces the steering delay")
	me.order_move(foe.position)
	me.order_attack_move(foe.position)
	check(me.order_delay() == 0.0, "an attack-move replaces the steering delay")
	me.order_move(foe.position)
	me._move_wait = 0.0
	me.order_move(foe.position)
	check(me.order_delay() == 0.0, "an immediate move starts without the old steering delay")
	me.order_move(foe.position)
	me.start_recall()
	check(me._pending_move == null and me.predict_target == null, "recall discards the throttled move and its predicted walk")
	me.order_attack(foe)
	me.start_recall()
	check(not me.can_predict_chase() and not me.trusts_server_target(7), "recall drops the chase while waiting for the server")
	me.order_move(foe.position)
	var queued: Vector3 = me._pending_move
	me.ranks["Q"] = 1
	check(me.cast("Q", foe.position) and me.predict_target != null and me._pending_move == queued, "Summit keeps walking while casting Q")
	var salvor := NetChampion.new()
	salvor.apply_data(load("res://data/salvor.tres"), 0)
	salvor.puppet = true
	add_child(salvor)
	salvor.net = server
	salvor.ranks["R"] = 1
	salvor._move_wait = 0.08
	salvor.order_move(foe.position)
	check(salvor.cast("R", foe.position) and salvor.charging_key == "R" and salvor.predict_target != null and salvor._pending_move != null, "Salvor keeps walking while charging R")
	salvor.free()
	# The server's swing can beat ours (it picked the target, or the ping is
	# tiny): its sound is the only one, and our next swing sounds again.
	me.clear_move_intent()
	me.net = server
	me.ranks["Q"] = 0
	foe.position = me.position + Vector3(1.2, 0, 0)
	me.attack_target = foe
	me._attack_echoes.clear()
	me._pred_started_usec = 0
	me._predict_windup(0.0)
	check(me._pred_windup >= 0.0, "a swing in range winds up at once")
	check(not me.consume_attack_echo(), "a server swing ahead of ours is heard")
	me._predict_windup(10.0)
	check(me._attack_echoes.is_empty(), "then ours stays quiet")
	me._pred_started_usec = 0
	me._predict_windup(0.0)
	me._predict_windup(10.0)
	check(me._attack_echoes.size() == 1 and me.consume_attack_echo(), "the next one sounds first here, and the server's is skipped")
	me._pred_started_usec = 0
	check(not me.consume_attack_echo(), "a server swing before we wind up is heard too")
	me._predict_windup(0.0)
	check(me._pred_windup < 0.0, "and we don't swing the same one again")
	# A cadence measured under an attack speed buff ends with the fight.
	me._server_period = 0.6 / me.current_attack_speed()
	me._server_windup_usec = Time.get_ticks_usec() - 20000000
	me._server_winding = false
	me._windup_left = 0.1
	me._measure_server_period()
	check(is_equal_approx(me._attack_period(), 1.0 / me.current_attack_speed()), "after a long break our swings keep our own attack speed")
	me._windup_left = -1.0
	me._server_winding = false
	me.attack_target = null
	me._pred_started_usec = 0
	foe.position = Vector3(20, 0, 0)
	me.clear_move_intent()
	me.net = null
	server.free()

	# And the step itself: rooted for a second of frames, we stay put.
	me.attack_target = null
	me.predict_target = Vector3(10, 0, 0)
	me.root_until = Game.match_time + 1.5
	# Online the speed comes from the server's private state, not the local
	# stat (which already reads 0 while rooted).
	me.server_move_speed = me.move_speed
	var start := me.global_position
	for i in 30:
		if me.can_predict_move():
			me.predict_step(1.0 / 30.0)
	check(Game.flat_dist(start, me.global_position) < 0.001, "rooted for a second, the drawn Voyager doesn't move")
	# Mirror an authoritative unit's cleanse to our rooted puppet through the FX codec.
	foe.puppet = false
	foe.apply_root(1.5)
	var forward_cleanse := func(kind: String, unit, pos: Vector3, info: Dictionary):
		if unit == foe and kind in FxDirector.NET_KINDS:
			var event := FxDirector.describe(kind, unit, pos, info)
			var msg := FxDirector.encode(event, func(u): return 7 if u == foe else 0)
			FxDirector.play(FxDirector.decode(msg, func(id): return me if id == 7 else null))
	Game.fx.connect(forward_cleanse)
	foe.cleanse(0.0)
	Game.fx.disconnect(forward_cleanse)
	check(me.can_predict_move(), "cleansing a root immediately releases the puppet's predicted walk")
	print("\n%s: %d failure(s)" % ["FAILED" if failures > 0 else "ALL PASSED", failures])
	get_tree().quit(1 if failures > 0 else 0)
