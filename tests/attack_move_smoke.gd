extends Node
## Headless test for attack-move (A + left-click). Run from the project folder:
##   godot --headless --path . res://tests/attack_move_smoke.tscn
## 1. Clicking a Voyager's head (the ground point lands behind it) attacks
##    that Voyager, not the minion standing behind it; right-click agrees.
## 2. Clicking the edge of a tower attacks the tower, not a minion whose
##    center is a little closer to the click.
## 3. Clicking near (not on) an enemy still takes the nearest one within
##    reach; wards are taken only when clicked on directly.
## 4. Attack-move to empty ground walks there, attacks an enemy that comes
##    into range on the way, walks on once it dies or leaves range, and
##    stops attack-moving on arrival. A plain move clears it.
## 5. An attack-move given mid-dash starts when the dash ends.
## 6. Stop (or a cast) clears a pending A, so the next left-click is normal.
## 7. Online: the client trusts a target the server's attack-move picked,
##    but not the stale one it had when it sent the order. An A-click on
##    open ground with an enemy already in range takes that enemy at once
##    instead of walking off on screen, and an attack-move right after a
##    swing is held (hold_left) like a move, and dropped if a newer order
##    replaces it during the hold.
## Exits 1 on any failure.

var _failures := 0
## The camera's ray tilt (CameraRig.BASE_OFFSET 0, 17, 11 looks down -Z):
## per meter of height the ray sits this far toward the camera.
const LEAN := Vector3(0.0, 0.0, 11.0 / 17.0)


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _put(u, at: Vector3) -> void:
	u.global_position = Vector3(at.x, u.global_position.y, at.z)
	if "_last_pos" in u:
		u._last_pos = u.global_position
	if "move_target" in u:
		u.move_target = null
	if "attack_target" in u:
		u.attack_target = null


## A frozen enemy minion at `pos`: it neither walks nor attacks.
func _minion(team: int, pos: Vector3) -> Minion:
	var m := Minion.new()
	m.configure("melee", team)
	Game.world.add_child(m)
	m.global_position = pos
	m.process_mode = Node.PROCESS_MODE_DISABLED
	return m


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(10)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.process_mode = Node.PROCESS_MODE_DISABLED
	var me: Champion = Game.player
	var foe: Champion = null
	for u in Game.units:
		if u is Champion and u.team != me.team and foe == null:
			foe = u
	var pc := PlayerController.new()
	pc.champ = me

	print("\n== Clicking directly on a unit")
	# On the fountain's own line, clear of the Core, which would push the enemy aside.
	_put(me, Vector3(Game.map_info[me.team]["fountain"].x, 0, me.global_position.z))
	var spot := me.global_position + Vector3(4, 0, 0)
	_put(foe, spot)
	var behind := _minion(foe.team, spot + Vector3(0, 0, -1.4))
	await _frames(6)
	_check(Game.can_see(me.team, foe) and Game.can_see(me.team, behind), "the enemy Voyager and the minion behind it are in sight")
	# The cursor on the Voyager's head, 1.9 m up: its ground point is behind it.
	var head := spot - LEAN * 1.9
	_check(pc.attack_move_target(head, LEAN) == foe, "A-click on the Voyager's head attacks the Voyager")
	_check(pc._enemy_at(head, LEAN) == foe, "right-click on its head attacks it too")
	# Its upper body shows above the Voyager's head on screen.
	_check(pc.attack_move_target(behind.global_position - LEAN * 1.0, LEAN) == behind, "A-click on the minion's own body still attacks the minion")

	var tower = null
	for u in Game.units:
		if u is Tower and u.team == foe.team and u.alive and u.targetable and Game.can_see(me.team, u):
			tower = u
			break
	_check(tower != null, "found a targetable enemy tower in sight")
	if tower != null:
		var tp: Vector3 = tower.global_position
		var side := _minion(foe.team, tp + Vector3(1.8, 0, 0))
		await _frames(2)
		var edge := tp + Vector3(0.95, 0, 0)
		_check(pc.attack_move_target(edge, LEAN) == tower, "A-click on the tower's edge attacks the tower, not the minion beside it")
		_check(HoverOutline.pick(Game.units, me.team, edge, me, LEAN) == tower, "the hover outline shows the same tower")
		side.queue_free()

	print("\n== Clicking near a unit")
	behind.queue_free()
	await _frames(2)
	_check(pc.attack_move_target(spot + Vector3(3.0, 0, 0), LEAN) == foe, "A-click 3 m from the Voyager still attacks it")
	_check(pc.attack_move_target(spot + Vector3(5.0, 0, 0), LEAN) == null, "A-click 5 m away attack-moves instead")
	# Wards: only a direct click picks one (checked through the pick rule).
	var fake_ward := _minion(foe.team, spot + Vector3(0, 0, 8))
	fake_ward.is_ward = true
	fake_ward.radius = 0.3
	await _frames(4)
	if Game.can_see(me.team, fake_ward):
		_check(pc.attack_move_target(fake_ward.global_position, LEAN) == fake_ward, "A-click right on a ward attacks it")
		_check(pc.attack_move_target(fake_ward.global_position + Vector3(2.0, 0, 0), LEAN) != fake_ward, "A-click near a ward doesn't pick it")
	else:
		_check(false, "the ward stand-in is in sight")
	fake_ward.queue_free()

	print("\n== Attack-move to the ground")
	_put(foe, me.global_position + Vector3(0, 0, 40))  # out of the way
	var start := me.global_position
	var dest := start + Vector3(10, 0, 0)
	var on_way := _minion(foe.team, start + Vector3(5, 0, 0.5))
	await _frames(4)
	me.order_attack_move(dest)
	_check(me.attack_move_dest != null and me.move_target != null, "attack-move walks toward the click")
	var picked := false
	for i in 300:
		await get_tree().process_frame
		if me.attack_target == on_way:
			picked = true
			break
	_check(picked, "it attacks the minion that comes into range on the way")
	_check(me.in_attack_range(on_way), "it stopped to attack from range")
	# Out of range: the walk carries on instead of chasing.
	_put(on_way, me.global_position + Vector3(0, 0, -25))
	await _frames(3)
	_check(me.attack_target == null and me.attack_move_dest != null, "a picked target that leaves range is dropped and the walk goes on")
	on_way.queue_free()
	var arrived := false
	for i in 600:
		await get_tree().process_frame
		if me.attack_move_dest == null:
			arrived = true
			break
	_check(arrived and Game.flat_dist(me.global_position, dest) < 0.6, "it reaches the click and stops attack-moving")
	me.order_attack_move(start)
	me.order_move(start + Vector3(0, 0, 2))
	_check(me.attack_move_dest == null, "a plain move cancels attack-move")
	me.stop()

	print("\n== Mid-dash")
	me.dashing = true
	me.order_attack_move(start)
	_check(me.attack_move_dest == null, "an attack-move mid-dash waits")
	me.dashing = false
	me._tick_attack_move()
	_check(me.attack_move_dest != null, "it starts once the dash ends")
	me.stop()
	me.dashing = true
	me.order_attack_move(start)
	me.order_move(start + Vector3(1, 0, 0))
	me.dashing = false
	me._tick_attack_move()
	_check(me.attack_move_dest == null, "a newer move mid-dash replaces it")
	me.stop()

	print("\n== Pending A")
	pc._awaiting_attack_move = true
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_S
	ev.keycode = KEY_S
	ev.pressed = true
	if not Keybinds.pressed(ev, "stop"):
		ev.physical_keycode = KEY_A
		ev.keycode = KEY_A
	_check(Keybinds.pressed(ev, "stop"), "found the stop key")
	pc._unhandled_input(ev)
	_check(not pc._awaiting_attack_move, "stop clears a pending attack-move")
	pc.free()

	print("\n== Online target sync")
	var nc := NetChampion.new()
	nc._ordered_usec = Time.get_ticks_usec()
	nc._amove_old_id = 5
	_check(nc.trusts_server_target(9), "the client takes a target the server's attack-move picked")
	_check(not nc.trusts_server_target(5), "but not the old target it had when it sent the order")
	nc._amove_old_id = -1
	_check(not nc.trusts_server_target(9), "a plain order still waits for the server to catch up")
	nc.free()
	await _test_net_attack_move(me)
	var srv := DedicatedServer.new()
	_check(DedicatedServer.PROTOCOL_VERSION >= 77 and srv.has_method("rpc_attack_move"), "the server takes attack-move orders (protocol 77)")
	srv.free()


## Records the orders a NetChampion sends instead of sending them.
class SpyNet extends DedicatedServer:
	var attack_moves: Array = []
	var moves: Array = []
	func round_trip_ms() -> float:
		return 60.0
	func send_attack_move(p: Vector3) -> void:
		attack_moves.append(p)
	func send_move(p: Vector3) -> void:
		moves.append(p)
	func send_stop() -> void:
		pass
	func send_attack(_id: int) -> void:
		pass


func _test_net_attack_move(me) -> void:
	print("\n== Online attack-move prediction")
	var spy := SpyNet.new()
	var nc := NetChampion.new()
	nc.apply_data(me.data, me.team)
	nc.puppet = true
	nc.net = spy
	nc.set_meta("net_id", 901)
	Game.world.add_child(nc)
	nc.process_mode = Node.PROCESS_MODE_DISABLED
	var at: Vector3 = me.global_position + Vector3(0, 0, 30)
	nc.global_position = at
	var foe := _minion(1 - me.team if me.team <= 1 else 0, at + Vector3(nc.attack_range * 0.5, 0, 0))
	foe.set_meta("net_id", 902)
	_put(me, at + Vector3(-1.0, 0, 0))  # our team's sight on the spot
	await _frames(6)
	_check(nc.attack_move_candidate() == foe, "the stand-in enemy is in attack range and in sight")
	nc.order_attack_move(at + Vector3(0, 0, -12))
	_check(nc.attack_target == foe, "A-click on open ground with an enemy in range targets it at once (%s)" % [nc.attack_target])
	_check(nc.predict_target == null, "and doesn't start a predicted walk away from it")
	_check(nc.trusts_server_target(902), "the server's matching pick is trusted")
	_check(spy.attack_moves.size() == 1, "the attack-move is sent at once when no swing is landing")
	foe.queue_free()
	await _frames(2)
	nc.order_attack_move(at + Vector3(0, 0, -12))
	_check(nc.attack_target == null and nc.predict_target != null, "with nothing in range it walks toward the click")
	var sent: int = spy.attack_moves.size()
	nc._hold_until_usec = Time.get_ticks_usec() + 300000
	nc.order_attack_move(at + Vector3(0, 0, 8))
	_check(spy.attack_moves.size() == sent, "right after a swing the attack-move is held so the server lands the swing")
	await get_tree().create_timer(0.45).timeout
	_check(spy.attack_moves.size() == sent + 1, "and it is sent once the hold ends")
	nc._hold_until_usec = Time.get_ticks_usec() + 300000
	nc.order_attack_move(at + Vector3(0, 0, 8))
	nc.order_move(at + Vector3(3, 0, 0))
	await get_tree().create_timer(0.45).timeout
	_check(spy.attack_moves.size() == sent + 1, "a newer move during the hold replaces the held attack-move")
	# A held attack-move that stands and attacks starts no walk, so it
	# leaves no order delay for the next move to inherit.
	nc._order_delay = 0.0
	var foe2 := _minion(1 - me.team if me.team <= 1 else 0, nc.global_position + Vector3(nc.attack_range * 0.5, 0, 0))
	foe2.set_meta("net_id", 903)
	await _frames(6)
	nc._hold_until_usec = Time.get_ticks_usec() + 300000
	nc.order_attack_move(nc.global_position + Vector3(0, 0, -12))
	_check(nc.attack_target == foe2 and nc._order_delay == 0.0, "a held standing attack-move sets no order delay (%s)" % nc._order_delay)
	foe2.queue_free()
	await _frames(2)
	# A cast the server takes during the hold drops the held attack-move and
	# its predicted walk (cast() and begin_charge() call this once they go ahead).
	var before: int = spy.attack_moves.size()
	nc._hold_until_usec = Time.get_ticks_usec() + 300000
	nc.order_attack_move(nc.global_position + Vector3(0, 0, 10))
	_check(nc._amove_held and nc.predict_target != null, "a held attack-move walks on screen while it waits")
	nc._drop_held_attack_move()
	_check(not nc._amove_held and nc.predict_target == null, "a cast during the hold stops the predicted attack-move walk")
	await get_tree().create_timer(0.45).timeout
	_check(spy.attack_moves.size() == before, "and the held attack-move is never sent")
	# A dropped held attack-move that had picked a target standing in range
	# lets go of it, so the server's own target is trusted again at once.
	var foe3 := _minion(1 - me.team if me.team <= 1 else 0, nc.global_position + Vector3(nc.attack_range * 0.5, 0, 0))
	foe3.set_meta("net_id", 904)
	await _frames(6)
	nc._hold_until_usec = Time.get_ticks_usec() + 300000
	nc.order_attack_move(nc.global_position + Vector3(0, 0, -12))
	_check(nc.attack_target == foe3, "the held standing attack-move picked the enemy in range")
	nc._drop_held_attack_move()
	_check(nc.attack_target == null and nc.trusts_server_target(0), "a cast dropping it clears that target and trusts the server again")
	foe3.queue_free()
	nc.queue_free()
	spy.free()
