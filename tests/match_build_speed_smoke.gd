extends Node
## Headless test for the DEV online match-start dropout fix: the server froze
## for seconds building each match's map (LaneWalls' waypoint graph), and
## clients timed out at match start. Run from the project folder:
##   godot --headless --path . res://tests/match_build_speed_smoke.tscn
## Checks that a second LaneWalls with the same walls reuses the cached
## waypoint graph (same waypoints and distances, and much faster), that
## different walls get their own graph, that the cached graph still routes
## round a wall, that ServerMain warms every map up, and that the client
## waits long enough for a server that stalls while building a match.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	Game.reset()
	var layout: MapLayout = load("res://data/map/three_lane.tres")
	var blocks := Terrain.mirrored_blocks(layout)
	var walls := PackedVector4Array([Vector4(-5, -10, -5, 10), Vector4(5, -10, 5, 10)])
	LaneWalls._graph_cache.clear()
	var t0 := Time.get_ticks_usec()
	var first := LaneWalls.new(walls, 0.8, PackedVector3Array(), 58.0, blocks)
	var cold := Time.get_ticks_usec() - t0
	t0 = Time.get_ticks_usec()
	var second := LaneWalls.new(walls, 0.8, PackedVector3Array(), 58.0, blocks)
	var warm := Time.get_ticks_usec() - t0
	_check(first.nodes().size() > 20, "Relay Prime's blocks give a real waypoint graph (%d waypoints)" % first.nodes().size())
	_check(second.nodes() == first.nodes() and second._dist == first._dist,
		"the same walls reuse the same waypoints and distances")
	_check(warm * 5 < cold, "the second build is much faster (%d ms cold, %d ms cached)" % [cold / 1000, warm / 1000])
	var other := LaneWalls.new(PackedVector4Array([Vector4(-5, -10, -5, 10)]), 0.8, PackedVector3Array(), 58.0, blocks)
	_check(other.nodes() != first.nodes(), "different walls get their own waypoint graph")
	# The cached graph still routes: straight through the wall at x = -5 is
	# blocked, so the aim is a waypoint, not the goal.
	var aim := second.aim(Vector3(-8, 0, 0), Vector3(-2, 0, 0))
	_check(aim != Vector3(-2, 0, 0), "a cached graph still routes round a wall (aims at %s)" % aim)
	_check(LaneWalls._graph_cache.size() <= LaneWalls.GRAPH_CACHE_MAX, "the cache stays small (%d)" % LaneWalls._graph_cache.size())

	# ServerMain warms every map up at boot, so the first match is fast too.
	LaneWalls._graph_cache.clear()
	var sm: Node3D = load("res://net/server_main.gd").new()
	sm.set_meta("no_boot", true)
	add_child(sm)
	sm._warm_up_maps()
	_check(LaneWalls._graph_cache.size() >= MatchSetup.MAPS.size(),
		"the server's warm-up caches a waypoint graph for every map (%d)" % LaneWalls._graph_cache.size())
	_check(sm.get_child_count() == 0 and Game.units.is_empty(), "the warm-up leaves no map or units behind")
	Game.reset()
	t0 = Time.get_ticks_usec()
	Game.world = sm
	sm._build_map(5, true, MatchSetup.MAP_PRIME)
	var build_ms := (Time.get_ticks_usec() - t0) / 1000
	_check(build_ms < 1000, "after the warm-up, building Relay Prime takes %d ms" % build_ms)
	sm.queue_free()
	Game.reset()

	# The client waits out a server that stalls building the match (ENet's
	# default gives up after 5 s).
	_check(DedicatedServer.SERVER_TIMEOUT_MIN_MS >= 15000 and DedicatedServer.SERVER_TIMEOUT_MS >= DedicatedServer.SERVER_TIMEOUT_MIN_MS,
		"the client waits %d-%d ms for a silent server" % [DedicatedServer.SERVER_TIMEOUT_MIN_MS, DedicatedServer.SERVER_TIMEOUT_MS])

	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
