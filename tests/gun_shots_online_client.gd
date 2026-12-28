extends Node
## Online test for the light that runs through open guns (GunShots). Start
## tests/gun_shots_online_server.tscn first, then this client:
##   godot --headless --path . res://tests/gun_shots_online_server.tscn -- --port=7777 --quick-draft --map=prime &
##   godot --headless --path . res://tests/gun_shots_online_client.tscn -- --port=7777 --voyager=photon
## It plays one Voyager against a real server and checks, on our screen, that
## a basic attack and every key in GunShots.ROWS light the gun, and that the
## shots the server sends are first drawn at the muzzle.
## With a Voyager from HandShots.ROWS it checks instead that the bolts of basic
## attacks are first drawn at the hand, looking the way the kit draws them.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

## The farthest from the muzzle a shot may first be drawn (meters), without the
## way it flew in that frame: the length it hides past the muzzle, and some room
## for the Voyager's own movement.
const NEAR := 1.0

var _failures := 0
var _voyager := "photon"
var _net: DedicatedServer
var _world: ClientWorld
## How far from the muzzle each drawn shot was when it first showed.
var _starts: Array[float] = []
## Shots that haven't been drawn yet.
var _flying: Array = []


func _ready() -> void:
	process_priority = 1000  # after the shots have moved and been drawn
	AbilityFx.force = true
	GunCharge.force = true
	Game.presentation = true
	_start.call_deferred()


func _start() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--voyager="):
			_voyager = a.get_slice("=", 1)
	get_tree().create_timer(140.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.champion = "res://data/%s.tres" % _voyager
	add_child(pilot)
	_check(_net.start_client("127.0.0.1", port) == OK, "client starts")
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


## Waits up to `seconds` for `done`; true if it came true.
func _until(done: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not done.call():
		if Time.get_ticks_msec() > end:
			return false
		await get_tree().process_frame
	return true


func _lit() -> bool:
	for g in GunShots._guns_of(_world.player):
		if g.phase in [GunCharge.LEAVING, GunCharge.DRAINING]:
			return true
	return false


## Watches the shots that may come from our own gun.
func _on_node(n: Node) -> void:
	if n is Projectile or n is Skillshot or n is SignalHop:
		_flying.append(n)


## Notes where each of our shots first shows, at the end of that same frame
## (process_priority), without the way it flew during it: a slow machine draws
## fewer frames, so there a shot is farther along when it is first drawn.
func _process(delta: float) -> void:
	for i in range(_flying.size() - 1, -1, -1):
		var n = _flying[i]
		if not is_instance_valid(n) or n.is_queued_for_deletion():
			_flying.remove_at(i)
			continue
		var h: GunShots.FromMuzzle = null
		for c in n.get_children():
			if c is GunShots.FromMuzzle:
				h = c
		if h == null or not is_instance_valid(h.look) or not h.look.visible:
			continue
		_flying.remove_at(i)
		if not n is SignalHop and (n.source if n is Projectile else n.caster) != _world.player:
			continue
		var muzzle: Variant = HandShots.tip(_world.player) if HandShots.ROWS.has(_voyager) else GunShots.muzzle(_world.player)
		if muzzle != null:
			var flown: float = (n.speed if "speed" in n else 0.0) * delta
			_starts.append(maxf(h.look.global_position.distance_to(muzzle) - flown, 0.0))


func _run() -> void:
	if not await _until(func() -> bool: return _net.my_champ_id != 0, 60.0):
		_check(false, "the server gave us a Voyager")
		_finish()
		return
	_world = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(_world)
	_world.child_entered_tree.connect(_on_node)
	var foe := func() -> Node3D:
		for u in Game.units:
			if is_instance_valid(u) and u.get("is_champion") == true and u != _world.player and u.alive \
					and Game.flat_dist(u.global_position, _world.player.global_position) < 5.0 \
					and u.team != _world.player.team:
				return u
		return null
	var ready := await _until(func() -> bool:
		return _world.player != null and _world.player.ranks.get("R", 0) > 0 and foe.call() != null, 40.0)
	_check(ready, "we stand by an enemy Voyager")
	if not ready:
		_finish()
		return
	var me := _world.player
	_check(FxCatalog.champion_id(me) == _voyager, "we play %s" % _voyager)
	if HandShots.ROWS.has(_voyager):
		_check(AttackFx.look(me).get("hand", false), "our bolt is drawn by our kit")
		me.order_attack(foe.call())
		await _until(func() -> bool: return _starts.size() >= 3, 12.0)
		_judge("basic attacks")
		_finish()
		return
	_check(GunShots.has_gun(me), "our gun has its light")
	var row: Dictionary = GunShots.ROWS.get(_voyager, {"casts": {"Q": [], "R": []}})
	if row.get("attack", 1) > 0:
		me.order_attack(foe.call())
		_check(await _until(_lit, 6.0), "a basic attack lights the gun")
		await _until(func() -> bool: return _starts.size() >= 3, 6.0)
		_judge("basic attacks")
	for key in row.casts:
		me.stop()
		await _until(func() -> bool: return not _lit(), 2.0)
		await get_tree().create_timer(1.0).timeout
		_starts.clear()
		var sent := await _until(func() -> bool: return me.can_cast(key), 8.0)
		_check(sent and me.cast(key, foe.call().global_position), "%s is cast" % key)
		_check(await _until(_lit, 3.0), "%s lights the gun" % key)
		await get_tree().create_timer(1.0).timeout
		if not _starts.is_empty():
			_judge(key)
	_finish()


func _judge(what: String) -> void:
	var worst := 0.0
	for d in _starts:
		worst = maxf(worst, d)
	_check(not _starts.is_empty() and worst < NEAR, "%s: %d shot(s) first drawn at most %.2f m from the muzzle" % [what, _starts.size(), worst])
