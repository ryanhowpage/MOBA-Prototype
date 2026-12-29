class_name LaneWalls
extends RefCounted
## The walls that line the lanes on the 5v5 map, as straight segments on the
## ground plane, and the small amount of pathfinding they need.
##
## Like the asteroid rocks, walls only block walking: shots, dashes, blinks and
## knockbacks pass over them, and anyone who lands inside one is pushed out to
## the nearer face (Game.push_out_of_rocks). Units slide along a wall's face
## (Game.slide_past_rocks).
##
## A unit whose straight line to its goal crosses a wall walks to a waypoint
## next to a wall end first (an entryway, the river mouth or the base mouth),
## chosen by `aim`. Waypoints sit just outside each wall end; the shortest
## distances between them are worked out once when the map is built, so a
## query only has to check which waypoints the unit and its goal can see.

## Waypoints sit this far out from a wall's end, along it and to each side.
const NODE_OUT := 1.6
const WAYPOINT_REACHED := 0.05

## Each wall as (ax, az, bx, bz).
var segments := PackedVector4Array()
## Half the walls' thickness: units keep this plus their radius from the
## center line.
var half := 0.4

## Grid over `segments` so a point only tests the walls near it (units wider
## than GRID_REACH test every wall).
var _grid: ShapeGrid = null
const GRID_REACH := 3.0

## Solid blocks (closed polygons, see MapLayout.blocks). Their edges are in
## `segments` after the free-standing walls; anyone inside one is pushed out
## through the nearest edge, and their outward corners are waypoints.
var blocks: Array[PackedVector2Array] = []
var _block_boxes: Array[Rect2] = []
## How many of `segments` are free-standing walls (the rest are block edges).
var _free_walls := 0
## Each segment's bounding box (min x, min z, max x, max z), so `crosses`
## can skip far walls cheaply.
var _seg_boxes := PackedFloat32Array()

# A wall can span several grid cells. Test it once per crossing query.
var _seen := PackedInt64Array()
var _query_id := 0
var _blocker := -1
var _all_indices := PackedInt32Array()
var _near_nodes: ShapeGrid
var _node_indices := PackedInt32Array()
var _nodes := PackedVector2Array()
## Shortest walking distance between every pair of waypoints (INF if none),
## row-major.
var _dist := PackedFloat32Array()
## The same queries in C++ (NativeWalk), or null to answer them here.
var native = null

## Share the baked graph across matches. The bake/check scene bypasses
## disk reads so it always compares against the actual pathfinding code.
static var _graph_cache := {}
static var _rebuild_graphs := false
const GRAPH_CACHE_MAX := 8


func _init(segs: PackedVector4Array = PackedVector4Array(), thickness := 0.8, rocks := PackedVector3Array(), map_half := 58.0, polys: Array[PackedVector2Array] = []) -> void:
	segments = segs.duplicate()
	_free_walls = segs.size()
	half = thickness * 0.5
	for poly in polys:
		if poly.size() < 3:
			continue
		blocks.append(poly)
		_block_boxes.append(_poly_box(poly))
		for i in poly.size():
			var a := poly[i]
			var b := poly[(i + 1) % poly.size()]
			segments.append(Vector4(a.x, a.y, b.x, b.y))
	var boxes: Array[Rect2] = []
	_seg_boxes.resize(segments.size() * 4)
	_seen.resize(segments.size())
	for k in segments.size():
		_all_indices.append(k)
		var sg := segments[k]
		var r := half + GRID_REACH + 0.01
		boxes.append(Rect2(minf(sg.x, sg.z) - r, minf(sg.y, sg.w) - r, absf(sg.z - sg.x) + r * 2.0, absf(sg.w - sg.y) + r * 2.0))
		_seg_boxes[k * 4] = minf(sg.x, sg.z) - half
		_seg_boxes[k * 4 + 1] = minf(sg.y, sg.w) - half
		_seg_boxes[k * 4 + 2] = maxf(sg.x, sg.z) + half
		_seg_boxes[k * 4 + 3] = maxf(sg.y, sg.w) + half
	_grid = ShapeGrid.new(boxes)
	var key := hash([segments, half, rocks, map_half, blocks, Game.map_bounds])
	var graph: LaneWallGraph = _graph_cache.get(key)
	if graph == null:
		if not _rebuild_graphs:
			graph = LaneWallGraph.read(key)
		if graph == null:
			if not _rebuild_graphs:
				push_warning("No valid wall graph for %s (%d). Building waypoints at runtime." % [Game.map_id, key])
			_build_nodes(rocks, map_half)
			graph = LaneWallGraph.new()
			graph.input_hash = key
			graph.nodes = _nodes
			graph.dist = _dist
		if _graph_cache.size() >= GRAPH_CACHE_MAX:
			_graph_cache.clear()
		_graph_cache[key] = graph
	_nodes = graph.nodes
	_dist = graph.dist
	# Nearby nodes only seed a bound. Empty areas use the full node list.
	var nearby: Array[Rect2] = []
	for i in _nodes.size():
		_node_indices.append(i)
		nearby.append(Rect2(_nodes[i], Vector2.ZERO).grow(ShapeGrid.CELL * 3.0))
	_near_nodes = ShapeGrid.new(nearby)
	native = NativeWalk.make(&"WallKernel")
	if native != null:
		native.setup(segments, half, blocks, _nodes, _dist)


# A point deep inside a solid block may be far from every wall segment.
func disk_clear(q: Vector2, radius: float) -> bool:
	return radius <= GRID_REACH and block_at(q) < 0 and _first_inside(q, half + radius, radius) == segments.size()


## Standalone wall segments, before the polygon edges used by walking.
func free_wall_segments() -> PackedVector4Array:
	return segments.slice(0, _free_walls)


func is_empty() -> bool:
	return segments.is_empty()


## `p` moved out of any wall it is inside, for a unit of `radius`. `from`, if
## given, decides which face a point exactly on a wall's center line goes to.
func push_out(p: Vector3, radius := 0.0, from = null) -> Vector3:
	if native != null:
		return native.push_out(p, radius, from)
	var q := Vector2(p.x, p.z)
	var rr := half + radius
	var bi := block_at(q)
	if bi >= 0:
		q = _out_of_block(q, blocks[bi], rr, from)
	for i in range(_first_inside(q, rr, radius), segments.size()):
		var s := segments[i]
		var a := Vector2(s.x, s.y)
		var b := Vector2(s.z, s.w)
		var c := Geometry2D.get_closest_point_to_segment(q, a, b)
		var d := q - c
		var dl := d.length()
		if dl >= rr:
			continue
		var n: Vector2
		if from is Vector3 and Geometry2D.segment_intersects_segment(Vector2(from.x, from.z), q, a, b) != null:
			n = (b - a).orthogonal().normalized()
			if n.dot(Vector2(from.x, from.z) - c) < 0.0:
				n = -n
		elif dl > 0.001:
			n = d / dl
		else:
			n = (b - a).orthogonal().normalized()
			if from != null and n.dot(Vector2(from.x, from.z) - c) < 0.0:
				n = -n
		q = c + n * rr
	return Vector3(q.x, p.y, q.y)


## Index of the first wall (in `segments` order) that `q` is within `rr` of,
## or segments.size() if none. push_out starts there: walls before it leave
## the point alone, and once one moves it every later wall is checked.
func _first_inside(q: Vector2, rr: float, radius: float) -> int:
	if radius > GRID_REACH:
		return 0
	for i in _grid.candidates(q):
		var s := segments[i]
		if (q - Geometry2D.get_closest_point_to_segment(q, Vector2(s.x, s.y), Vector2(s.z, s.w))).length() < rr:
			return i
	return segments.size()


## Index of the block `q` is inside, or -1.
func block_at(q: Vector2) -> int:
	if native != null:
		return native.block_at(q)
	for i in blocks.size():
		if _block_boxes[i].has_point(q) and Geometry2D.is_point_in_polygon(q, blocks[i]):
			return i
	return -1


## `q` (inside `poly`) moved out through the nearest edge, `rr` clear of it.
func _out_of_block(q: Vector2, poly: PackedVector2Array, rr: float, from = null) -> Vector2:
	if from is Vector3:
		var origin := Vector2(from.x, from.z)
		var entry = null
		for i in poly.size():
			var hit = Geometry2D.segment_intersects_segment(origin, q, poly[i], poly[(i + 1) % poly.size()])
			if hit != null and (entry == null or origin.distance_squared_to(hit) < origin.distance_squared_to(entry)):
				entry = hit
		if entry != null:
			return entry + (origin - entry).normalized() * (rr + 0.01)
	var best := q
	var best_d := INF
	for i in poly.size():
		var c := Geometry2D.get_closest_point_to_segment(q, poly[i], poly[(i + 1) % poly.size()])
		var d := q.distance_to(c)
		if d < best_d:
			best_d = d
			best = c
	var out := best - q
	if out.length() < 0.001:
		out = (best - _poly_box(poly).get_center())
	return best + out.normalized() * (rr + 0.01)


static func _poly_box(poly: PackedVector2Array) -> Rect2:
	var r := Rect2(poly[0], Vector2.ZERO)
	for v in poly:
		r = r.expand(v)
	return r


## True if walking straight from `a` to `b` would cross a wall (ends included).
## Traverse only cells along the path. ShapeGrid pads each wall box by
## GRID_REACH + half, so a contact must be present in a traversed cell.
## Wider or very long queries fall back to one exhaustive pass.
func crosses(a: Vector2, b: Vector2, radius := -1.0) -> bool:
	if native != null:
		return native.crosses(a, b, radius)
	var x := floori(a.x / ShapeGrid.CELL)
	var y := floori(a.y / ShapeGrid.CELL)
	var dx := b.x - a.x
	var dy := b.y - a.y
	var sx := 1 if dx > 0.0 else -1
	var sy := 1 if dy > 0.0 else -1
	# tx and ty are the fractions of the ray at the next cell boundaries.
	var tx := ((x + (1 if sx > 0 else 0)) * ShapeGrid.CELL - a.x) / dx if dx != 0.0 else INF
	var ty := ((y + (1 if sy > 0 else 0)) * ShapeGrid.CELL - a.y) / dy if dy != 0.0 else INF
	var step_x := ShapeGrid.CELL / absf(dx) if dx != 0.0 else INF
	var step_y := ShapeGrid.CELL / absf(dy) if dy != 0.0 else INF
	var count := 1 + absi(floori(b.x / ShapeGrid.CELL) - x) + absi(floori(b.y / ShapeGrid.CELL) - y)
	var scan := radius > GRID_REACH or count > segments.size()
	var lo_x := minf(a.x, b.x) - maxf(0.0, radius + half)
	var lo_y := minf(a.y, b.y) - maxf(0.0, radius + half)
	var hi_x := maxf(a.x, b.x) + maxf(0.0, radius + half)
	var hi_y := maxf(a.y, b.y) + maxf(0.0, radius + half)
	_query_id += 1
	for cell in (1 if scan else count):
		var ids: PackedInt32Array = _all_indices if scan else _grid.cell_candidates(Vector2i(x, y))
		for k in ids:
			if _seen[k] == _query_id:
				continue
			_seen[k] = _query_id
			var bx := k * 4
			if _seg_boxes[bx] > hi_x or _seg_boxes[bx + 2] < lo_x or _seg_boxes[bx + 1] > hi_y or _seg_boxes[bx + 3] < lo_y:
				continue
			var s := segments[k]
			var s0 := Vector2(s.x, s.y)
			var s1 := Vector2(s.z, s.w)
			if radius >= 0.0:
				var nearest := Geometry2D.get_closest_points_between_segments(a, b, s0, s1)
				if nearest[0].distance_to(nearest[1]) < half + radius - 0.001:
					_blocker = k
					return true
				continue
			var u := (s1 - s0).normalized() * half
			if Geometry2D.segment_intersects_segment(a, b, s0 - u, s1 + u) != null:
				_blocker = k
				return true
		if tx < ty:
			tx += step_x
			x += sx
		else:
			ty += step_y
			y += sy
	return false


## Neighboring waypoints often sit behind the same wall. A hint only
## saves a grid walk when that exact segment still blocks this ray.
func _blocked(a: Vector2, b: Vector2, radius: float) -> bool:
	if _blocker >= 0 and radius >= 0.0:
		var s := segments[_blocker]
		var near := Geometry2D.get_closest_points_between_segments(a, b, Vector2(s.x, s.y), Vector2(s.z, s.w))
		if near[0].distance_to(near[1]) < half + radius - 0.001:
			return true
	return crosses(a, b, radius)


## Seed a distance ceiling with a real path through a nearby visible
## node at each end. This never selects a winner: the ordered scan below
## still includes equal costs. Every other term is nonnegative, so neither
## end of a shorter path can by itself exceed this ceiling.
func _route_ceiling(a: Vector2, b: Vector2, radius: float) -> float:
	var first := -1
	var last := -1
	var start := INF
	var goal := INF
	var starts := _near_nodes.candidates(a)
	var ends := _near_nodes.candidates(b)
	for i in (_node_indices if starts.is_empty() else starts):
		var node := _nodes[i]
		var d := a.distance_to(node)
		if d < start and d > WAYPOINT_REACHED and not _blocked(a, node, radius):
			first = i
			start = d
	for i in (_node_indices if ends.is_empty() else ends):
		var node := _nodes[i]
		var d := node.distance_to(b)
		if d < goal and not _blocked(node, b, radius):
			last = i
			goal = d
	if first < 0 or last < 0:
		return INF
	return start + _dist[first * _nodes.size() + last] + goal


## Where a unit at `from` should head to reach `to`: `to` itself when the way
## is clear of walls, otherwise the first waypoint of the shortest way round.
func aim(from: Vector3, to: Vector3, radius := 0.5) -> Vector3:
	if native != null:
		return native.aim(from, to, radius)
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	# A goal inside a solid block: head for the nearest point outside it.
	var bi := block_at(b)
	if bi >= 0:
		b = _out_of_block(b, blocks[bi], half + 0.6)
		to = Vector3(b.x, to.y, b.y)
	if not crosses(a, b, radius):
		return to
	var n := _nodes.size()
	var ceiling := _route_ceiling(a, b, radius)
	var to_goal := PackedFloat32Array()
	to_goal.resize(n)
	# A path through any node is at least the two straight legs via that
	# node, less float32 roundoff from at most n graph edges. Inflate the
	# cutoff conservatively for the distance calculations and packed sums.
	var limit := ceiling + maxf(ceiling, 1.0) * (n + 8) * 0.000001
	var eligible := PackedInt32Array()
	var visible := PackedInt32Array()
	for j in n:
		var node := _nodes[j]
		var distance := node.distance_to(b)
		if distance + a.distance_to(node) > limit:
			continue
		eligible.append(j)
		if not _blocked(node, b, radius):
			to_goal[j] = distance
			visible.append(j)
	if visible.is_empty():
		return to
	var best := INF
	var best_i := -1
	for i in eligible:
		var ni := _nodes[i]
		var d0 := a.distance_to(ni)
		# Already standing on this waypoint: aim past it.
		if d0 <= WAYPOINT_REACHED or d0 >= best or d0 > ceiling:
			continue
		var row := i * n
		# Only trace the start leg if this row can improve the answer.
		for j in visible:
			var total := d0 + _dist[row + j] + to_goal[j]
			if total < best and total <= ceiling:
				if best_i != i and _blocked(a, ni, radius):
					break
				best = total
				best_i = i
	if best_i < 0:
		return to
	return Vector3(_nodes[best_i].x, to.y, _nodes[best_i].y)


## The waypoints (for tests and debugging).
func nodes() -> PackedVector2Array:
	return _nodes


func _build_nodes(rocks: PackedVector3Array, map_half: float) -> void:
	_nodes = PackedVector2Array()
	var cands := PackedVector2Array()
	for wi in _free_walls:
		var s := segments[wi]
		var a := Vector2(s.x, s.y)
		var b := Vector2(s.z, s.w)
		var u := (b - a).normalized()
		var side := u.orthogonal()
		for end in [[a, -u], [b, u]]:
			var e: Vector2 = end[0]
			var out: Vector2 = end[1]
			for k in [-1.0, 1.0]:
				var p: Vector2 = e + out * NODE_OUT + side * k * (half + NODE_OUT - 0.4)
				cands.append(p)
	# A block's outward (convex) corners: one waypoint just off each, along
	# the corner's bisector. Inward corners are never on a shortest path.
	for poly in blocks:
		var n := poly.size()
		var ccw := signed_area(poly) > 0.0
		for i in n:
			var prev := poly[(i + n - 1) % n]
			var v := poly[i]
			var next := poly[(i + 1) % n]
			var turn := (v - prev).cross(next - v)
			if (turn > 0.0) != ccw:
				continue
			var bis := ((v - prev).normalized() - (next - v).normalized())
			if bis.length() < 0.001:
				continue
			cands.append(v + bis.normalized() * (half + NODE_OUT))
	for c in cands:
		var p := _clear_of_rocks(c, rocks)
		if absf(p.x) > map_half - 0.8 or absf(p.y) > map_half - 0.8:
			continue
		# A shaped deck (The Delta's triangle): no waypoints off its edge.
		var p3 := Vector3(p.x, 0.0, p.y)
		if not Game.map_bounds.is_empty() and Game.flat_dist(Game.inside_bounds(p3, 0.8), p3) > 0.01:
			continue
		if _near_wall(p, half + 0.6) or block_at(p) >= 0:
			continue
		var dup := false
		for q in _nodes:
			if q.distance_to(p) < 0.8:
				dup = true
				break
		if not dup:
			_nodes.append(p)
	# All-pairs shortest distances (Floyd-Warshall).
	var n := _nodes.size()
	_dist.resize(n * n)
	for i in n:
		for j in n:
			if i == j:
				_dist[i * n + j] = 0.0
			elif j < i:
				_dist[i * n + j] = _dist[j * n + i]
			else:
				_dist[i * n + j] = INF if crosses(_nodes[i], _nodes[j], 0.6) else _nodes[i].distance_to(_nodes[j])
	for k in n:
		var rk := k * n
		for i in n:
			var ik := _dist[i * n + k]
			if ik == INF:
				continue
			var ri := i * n
			for j in n:
				var v := ik + _dist[rk + j]
				if v < _dist[ri + j]:
					_dist[ri + j] = v


static func signed_area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in poly.size():
		a += poly[i].cross(poly[(i + 1) % poly.size()])
	return a * 0.5


func _near_wall(p: Vector2, r: float) -> bool:
	for s in segments:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(s.x, s.y), Vector2(s.z, s.w))) < r:
			return true
	return false


static func _clear_of_rocks(p: Vector2, rocks: PackedVector3Array) -> Vector2:
	for o in rocks:
		var c := Vector2(o.x, o.y)
		var d := p - c
		var rr := o.z + 1.0
		if d.length() < rr:
			p = c + (d.normalized() if d.length() > 0.001 else Vector2(1, 0)) * rr
	return p
