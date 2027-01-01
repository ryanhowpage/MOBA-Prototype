extends Node
## Rewind a real client puppet without connecting to a server.

class TestWorld extends ClientWorld:
	func _ready() -> void:
		set_process(false)
		set_physics_process(false)

var failures := 0


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	AbilityFx.force = true
	Game.spectating = true
	Game.spectate_team = -1
	var world := TestWorld.new()
	world.net = DedicatedServer.new()
	add_child(world.net)
	Game.world = world
	add_child(world)
	var start := ReplayState.new()
	for id in [1, 2]:
		start.units[id] = {"id": id, "kind": "champion", "team": 0, "x": float(id), "z": 0.0,
			"data": "res://data/oort.tres" if id == 1 else "res://data/rivet.tres"}
		start.rows[id] = [id, float(id), 0.0, 0.0, 500.0, 500.0, DedicatedServer.FLAG_ALIVE, 0.0, 1, 255, 0, 0]
	world.rewind_to(start)
	await get_tree().process_frame
	var belt: OrbitBelt = world.unit(1).belt
	var old := belt._root
	var transient := Node3D.new()
	world.add_child(transient)
	Game.match_time = 50.0
	belt.lend(world.unit(2), 4.0)
	belt.grow(8, 3.0, 5.0)
	world.rewind_to(start)
	_check(_visible(belt._shards, world, 3), "a paused jump to zero needs no deferred frame")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not is_instance_valid(transient) and not is_instance_valid(old), "discard the old picture")
	_check(not belt.is_big() and belt.current_host() == world.unit(1), "no future loan or Heliopause")
	_check(_visible(belt._shards, world, 3), "all three shards rejoin the world")
	var hit := {"k": "ev", "e": "passive", "st": "passive:oort", "pe": "belt_break", "u": 1, "t": 1, "n": 2}
	world._on_effects([hit])
	_check(belt.alive_count() == 2, "a break after rewind consumes one shard")
	var mid := start.copy()
	mid.apply([10.0, "_effects", [[hit]]])
	mid.apply([11.0, "_effects", [[
		{"k": "ev", "e": "passive", "pe": "belt_lend", "u": 1, "t": 2, "dur": 4.0},
		{"k": "ev", "e": "passive", "pe": "belt_grow", "u": 1, "t": 2, "dur": 5.0, "n": 8, "r": 3.0}]]])
	var clip := mid.copy()
	var large_hit := hit.duplicate()
	large_hit.n = 7
	clip.apply([12.0, "_effects", [[large_hit]]])
	clip.match_seconds = 12.0
	world.rewind_to(mid)
	var pending := belt._root
	world.rewind_to(ReplayState.unpack(clip.pack()))
	await get_tree().process_frame
	await get_tree().process_frame
	_check(belt.current_host() == world.unit(2) and belt.is_big() and belt.alive_count() == 7, "clip restores the lent ring after a break")
	_check(_visible(belt._big_shards, world, 7), "only the seven remaining large shards show")
	_check(not is_instance_valid(pending) and is_instance_valid(belt._root) and belt._root.get_parent() == world, "one root after consecutive jumps")
	var dead := clip.copy()
	dead.apply([13.0, "_died", [1, 2, 0]])
	_check(dead.remaining_effects().is_empty() and not clip.remaining_effects().is_empty(),
			"death clears the belt without changing earlier checkpoints")
	clip.time = 16.5
	clip.match_seconds = 16.5
	world.rewind_to(clip)
	_check(not belt.is_big() and belt.current_host() == world.unit(1) and belt.alive_count() == 2, "original small shard still regrowing")
	Game.match_time = 17.1
	_check(belt.alive_count() == 3, "regrowth ends at the recorded time")
	AbilityFx.force = false
	get_tree().quit(1 if failures else 0)


func _visible(shards: Array, world: Node, expected: int) -> bool:
	var visible := 0
	for shard in shards:
		if not is_instance_valid(shard) or shard.get_parent().get_parent() != world:
			return false
		if shard.is_visible_in_tree():
			visible += 1
	return visible == expected
