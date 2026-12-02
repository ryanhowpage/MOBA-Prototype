extends Node
## Headless test for ClientWorld._apply_server_target: online, when the
## server's private state stops naming an attack target, our champion drops
## its target after ClientWorld.ATTACK_CLEAR_WAIT seconds of real time,
## however often private state arrives and whatever the frame rate. (It used
## to add a frame's delta per update, so the target lingered 1-3 s.)
## Run from the project folder:
##   godot --headless --path . res://tests/attack_clear_online_smoke.tscn
## Exits 1 on any failure.

## Stand-in for our NetChampion: just the attack target, and optionally a
## pending order the server hasn't seen yet.
class FakeChamp:
	var attack_target = null
	var order_pending := false

	func trusts_server_target(_server_id: int) -> bool:
		return not order_pending

const PRIVATE_HZ := 20.0  # DedicatedServer sends private state every 3 ticks at 60 Hz

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	_run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


## Feeds "no target" updates at `hz` until the target drops; returns the
## seconds it took (or -1 after 5 s).
func _time_to_clear(world: ClientWorld, c: FakeChamp, hz: float, start_usec: int) -> float:
	var step := int(1000000.0 / hz)
	for i in int(hz * 5.0):
		var now := start_usec + i * step
		world._apply_server_target(c, 0, now)
		if c.attack_target == null:
			return (now - start_usec) / 1000000.0
	return -1.0


func _run() -> void:
	var world: ClientWorld = load("res://net/client_world.gd").new()
	var enemy := Node.new()
	var t0 := 10_000_000
	var wait := ClientWorld.ATTACK_CLEAR_WAIT
	for hz in [PRIVATE_HZ, 60.0, 7.0]:
		var c := FakeChamp.new()
		c.attack_target = enemy
		var took := _time_to_clear(world, c, hz, t0)
		_check(took >= wait and took <= wait + 1.0 / hz + 0.001, "updates at %d Hz: the target drops after %.2f s (wait %.2f s)" % [int(hz), took, wait])

	print("\n== It doesn't drop too early")
	var c2 := FakeChamp.new()
	c2.attack_target = enemy
	world._apply_server_target(c2, 0, t0)
	world._apply_server_target(c2, 0, t0 + int((wait - 0.05) * 1000000.0))
	_check(c2.attack_target == enemy, "still held %.2f s after the server first says none" % (wait - 0.05))

	print("\n== The wait restarts when the server names a target again")
	world._units[42] = enemy
	world._apply_server_target(c2, 42, t0 + 500000)
	_check(c2.attack_target == enemy, "the server's target is taken")
	world._apply_server_target(c2, 0, t0 + 600000)
	world._apply_server_target(c2, 0, t0 + 600000 + int((wait - 0.05) * 1000000.0))
	_check(c2.attack_target == enemy, "a new \"none\" streak waits its own %.2f s" % wait)
	world._apply_server_target(c2, 0, t0 + 600000 + int((wait + 0.01) * 1000000.0))
	_check(c2.attack_target == null, "then drops")

	print("\n== A newer order of ours isn't overridden")
	var c3 := FakeChamp.new()
	c3.attack_target = enemy
	c3.order_pending = true
	for i in 40:
		world._apply_server_target(c3, 0, t0 + i * 50000)
	_check(c3.attack_target == enemy, "while our order is on its way, \"none\" from the server is ignored for 2 s")
	c3.order_pending = false
	_check(_time_to_clear(world, c3, PRIVATE_HZ, t0 + 3_000_000) >= wait, "once the server has it, the normal wait applies")

	world._units.clear()
	enemy.free()
	world.free()
