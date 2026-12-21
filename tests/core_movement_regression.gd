extends Node

var failures := 0

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _ready() -> void:
	var unit := Unit.new()
	add_child(unit)
	unit.move_speed = 4.0
	unit.cleanse(1.0)
	unit.knock_to(Vector3.RIGHT, 4.0)
	check(not unit.knocked, "Purge blocks hostile knock")
	unit.knock_to(Vector3.RIGHT, 4.0, 1.0, false)
	check(unit.knocked, "Purge permits allied travel")
	unit.stun_time = 0.25
	unit._simulate(0.25)
	check(unit.stun_time == 0.0, "Stun expires during knock")
	Game.walls = LaneWalls.new(PackedVector4Array([Vector4(0, -4, 0, 4)]))
	Game.obstacles = PackedVector3Array([Vector3(1.3, 0, 0.8)])
	var between := Game.push_out_of_rocks(Vector3(0.8, 0, 0), 0.5, Vector3(0.95, 0, -3))
	check(absf(between.x) >= 0.899 and Game.flat_dist(between, Vector3(1.3, 0, 0)) >= 1.299,
			"Overlapping wall and circle leave a clear endpoint")
	Game.obstacles = PackedVector3Array()
	Game.walls = null
	Game.arena_rect = Rect2(100, 100, 10, 10)
	var edge := Game.push_out_of_rocks(Vector3(112, 0, 105), 0.5)
	check(is_equal_approx(edge.x, 109.5), "Arena edge respects unit radius")
	Game.arena_rect = Rect2()
	var gate := LaneGate.new()
	gate.configure(0, 100, 0)
	add_child(gate)
	# Only the two pylons block walking; the gap between them is open.
	var pylon := Vector3(LaneGate.PYLON_OFFSET, 0, 0)
	check(Game.flat_dist(Game.push_out_of_rocks(pylon, 0.5), pylon) >= LaneGate.PYLON_WALK_RADIUS + 0.49, "Standing gate's pylons block walking")
	check(Game.push_out_of_rocks(Vector3.ZERO, 0.5) == Vector3.ZERO, "Gap between a gate's pylons is open")
	gate.free()
	check(Game.push_out_of_rocks(pylon, 0.5) == pylon, "Removed gate releases footprint")
	Game.obstacles = PackedVector3Array([Vector3(5, 0, 1.0)])
	var goal := unit.walk_destination(Vector3(5, 0, 0))
	unit.move_target = goal
	unit.global_position = goal
	unit._tick_combat(0.01)
	check(unit.move_target == null, "Order clears at a solid target's reachable edge")
	Game.obstacles = PackedVector3Array()
	Game.obstacles = PackedVector3Array([Vector3(8, 0, 1)])
	unit.teleport_to(Vector3(8, 0, 0))
	check(Game.flat_dist(unit.global_position, Vector3(8, 0, 0)) >= 1.49, "Blink immediately lands clear")
	Game.obstacles = PackedVector3Array()
	unit.cc_immune_time = 0.0
	unit.knock_to(Vector3.RIGHT, 4.0)
	unit.cleanse(0.0)
	check(not unit.knocked, "Cleanse ends hostile displacement")
	unit.knock_to(Vector3.RIGHT, 4.0, 1.0, false)
	unit.cleanse(0.0)
	check(unit.knocked, "Cleanse preserves allied displacement")
	unit.knocked = false
	Game.walls = LaneWalls.new(PackedVector4Array([Vector4(0, -3, 0, 3)]))
	var landing := Game.push_out_of_rocks(Vector3(0.1, 0, 0), 0.5, Vector3(-2, 0, 0))
	check(landing.x < -0.89, "Dash landing uses approach side of wall")
	Game.walls = null
	var wall := LaneWalls.new(PackedVector4Array([Vector4(0, 0, 0, 3)]))
	check(wall.crosses(Vector2(-2, -0.3), Vector2(2, -0.3), 0.5), "Walk route accounts for wall-end clearance")
	unit.apply_slow(0.4, 1.0)
	unit.apply_slow(0.25, 2.0)
	unit._tick_status(1.25)
	check(is_equal_approx(unit.slow_pct, 0.25), "Weaker slow resumes after stronger one expires")
	unit.apply_haste(0.3, 0.1, 1.0)
	unit.apply_haste(0.15, 0.45, 4.0)
	unit._tick_status(1.25)
	check(is_equal_approx(unit.current_haste_move_pct(), 0.15) and is_equal_approx(unit.haste_attack_pct, 0.45), "Haste strengths follow their own durations")
	Game.presentation = false
	Game.walls = wall
	unit.global_position = Vector3(-0.91, 0, 1.5)
	var field := AreaEffect.new()
	field.team = 1
	field.fx_style = "field"
	field.radius = 4.0
	field.ability = AbilityData.new()
	field.ability.drag_speed = 2.0
	add_child(field)
	field.global_position = Vector3(1.0, 0, 1.5)
	field._drag(0.2)
	check(unit.global_position.x <= -0.899, "Drag respects wall contact within the effect tick")
	field.free()
	Game.walls = null
	unit.free()
	_check_walk_cells()
	_check_lane_projection()
	print("Core movement failures: ", failures)
	get_tree().quit(1 if failures else 0)


func _check_walk_cells() -> void:
	var corner := Vector3(-0.01, 0, -0.01)
	var start := Vector3(-0.95, 0, -0.95)
	check(Game.push_out_of_rocks(start, 0.4) == start, "empty floor is clear")
	Game.obstacles = PackedVector3Array([Vector3(0.8, 0.0, 0.2)])
	check(Game.push_out_of_rocks(start, 0.4) == start, "far corner remains clear")
	check(Game.slide_past_rocks(start, corner, 0.8) != corner, "larger walker touches rock at opposite cell corner")
	Game.obstacles = PackedVector3Array()
	check(Game.slide_past_rocks(start, corner, 0.8) == corner, "removing rock invalidates occupancy")
	Game.walls = LaneWalls.new(PackedVector4Array([Vector4(0, -3, 0, 3)]))
	check(Game.push_out_of_rocks(corner, 0.4, start).x < -0.79, "new wall invalidates a previously open cell")
	Game.walls = null
	Game.push_out_of_rocks(corner, 0.4)
	Game.map_bounds = PackedVector2Array([Vector2(-5,-5), Vector2(0,-5), Vector2(0,5), Vector2(-5,5)])
	check(Game.push_out_of_rocks(corner, 0.4).x <= -0.399, "a changed outline still clamps walkers")
	Game.map_bounds = PackedVector2Array()


func _check_lane_projection() -> void:
	var points := PackedVector3Array([Vector3(-20,0,-4), Vector3(8,0,-4), Vector3(11,0,-3),
		Vector3(12,0,0), Vector3(11,0,3), Vector3(8,0,4), Vector3(-20,0,4)])
	var lane := Lane.new("Hairpin", points)
	# Same projections with the full, ordered segment list as a reference.
	var reference := Lane.new("Reference", points)
	for x in range(-25, 16):
		for z in range(-8, 9):
			var p := Vector3(x + 0.125, 0, z)
			var cell := Vector2i(floori(p.x / Lane.PROJECTION_CELL), floori(p.z / Lane.PROJECTION_CELL))
			reference._near_segments[cell] = reference._all_segments
			check(lane.progress(p) == reference.progress(p), "lane projection differs at %s" % p)
