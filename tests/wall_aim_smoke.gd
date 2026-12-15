extends ServerMain
## Compare actual maps with the exhaustive wall scan and original path search.
## godot --headless --path . res://tests/wall_aim_smoke.tscn

class ReferenceWalls extends RefCounted:
	var source: LaneWalls
	# Same immutable geometry and baked distances, independent query code.
	func _init(walls: LaneWalls) -> void:
		source = walls

	func crosses(a: Vector2, b: Vector2, radius := -1.0) -> bool:
		var lo_x := minf(a.x, b.x) - maxf(0.0, radius + source.half)
		var lo_y := minf(a.y, b.y) - maxf(0.0, radius + source.half)
		var hi_x := maxf(a.x, b.x) + maxf(0.0, radius + source.half)
		var hi_y := maxf(a.y, b.y) + maxf(0.0, radius + source.half)
		for k in source.segments.size():
			var bx := k * 4
			if source._seg_boxes[bx] > hi_x or source._seg_boxes[bx + 2] < lo_x or source._seg_boxes[bx + 1] > hi_y or source._seg_boxes[bx + 3] < lo_y:
				continue
			var s := source.segments[k]
			var s0 := Vector2(s.x, s.y)
			var s1 := Vector2(s.z, s.w)
			if radius >= 0.0:
				var nearest := Geometry2D.get_closest_points_between_segments(a, b, s0, s1)
				if nearest[0].distance_to(nearest[1]) < source.half + radius - 0.001:
					return true
				continue
			var u := (s1 - s0).normalized() * source.half
			if Geometry2D.segment_intersects_segment(a, b, s0 - u, s1 + u) != null:
				return true
		return false


	## Where a unit at `from` should head to reach `to`: `to` itself when the way
	## is clear of walls, otherwise the first waypoint of the shortest way round.
	func aim(from: Vector3, to: Vector3, radius := 0.5) -> Vector3:
		var a := Vector2(from.x, from.z)
		var b := Vector2(to.x, to.z)
		# A goal inside a solid block: head for the nearest point outside it.
		var bi := source.block_at(b)
		if bi >= 0:
			b = source._out_of_block(b, source.blocks[bi], source.half + 0.6)
			to = Vector3(b.x, to.y, b.y)
		if not crosses(a, b, radius):
			return to
		var n := source._nodes.size()
		var to_goal := PackedFloat32Array()
		to_goal.resize(n)
		var any_goal := false
		for j in n:
			if crosses(source._nodes[j], b, radius):
				to_goal[j] = INF
			else:
				to_goal[j] = source._nodes[j].distance_to(b)
				any_goal = true
		if not any_goal:
			return to
		var best := INF
		var best_i := -1
		for i in n:
			var ni := source._nodes[i]
			var d0 := a.distance_to(ni)
			# Already standing on this waypoint: aim past it.
			if d0 <= LaneWalls.WAYPOINT_REACHED or crosses(a, ni, radius):
				continue
			var row := i * n
			for j in n:
				if to_goal[j] == INF:
					continue
				var total := d0 + source._dist[row + j] + to_goal[j]
				if total < best:
					best = total
					best_i = i
		if best_i < 0:
			return to
		return Vector3(source._nodes[best_i].x, to.y, source._nodes[best_i].y)

var failed := false


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_warm_up_maps()
	get_tree().quit(1 if failed else 0)


func _build_map(size: int, systems := true, map := "") -> void:
	super(size, systems, map)
	var walls: LaneWalls = Game.walls
	var reference := ReferenceWalls.new(walls)
	var rng := RandomNumberGenerator.new()
	rng.seed = 84932
	var radii := [-1.0, 0.0, 0.35, 0.5, 0.6, 1.0, 3.5]
	var target := Vector3.ZERO
	for i in 2000:
		var start := _point(rng)
		if i % 4 != 3:
			target = _point(rng)
		if i % 19 == 0:
			start = Vector3(-ShapeGrid.CELL, 0.0, ShapeGrid.CELL)
			target = Vector3(start.x, 0.0, target.z)
		if i % 29 == 0:
			target = start
		if i % 23 == 0 and not walls._nodes.is_empty():
			var node := walls._nodes[i % walls._nodes.size()]
			start = Vector3(node.x, 0.0, node.y)
		var radius: float = radii[i % radii.size()]
		var a := Vector2(start.x, start.z)
		var b := Vector2(target.x, target.z)
		var expected := reference.aim(start, target, radius)
		var actual := walls.aim(start, target, radius)
		if var_to_bytes(actual) != var_to_bytes(expected) or walls.crosses(a, b, radius) != reference.crosses(a, b, radius):
			push_error("%s query %d: %s to %s radius %s, expected %s got %s" % [map, i, start, target, radius, expected, actual])
			failed = true
			return
	print("PASS ", map, " 2000 exact aim and crossing comparisons")


func _point(rng: RandomNumberGenerator) -> Vector3:
	return Vector3(rng.randf_range(-Game.map_half.x, Game.map_half.x), 0.25, rng.randf_range(-Game.map_half.y, Game.map_half.y))
