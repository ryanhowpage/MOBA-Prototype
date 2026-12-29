class_name SightBlockers
extends RefCounted
## What blocks line of sight on the current map, and the static clouds that
## hide units standing in them. Built from lane and base walls, the drawn
## outlines of solid jungle blocks, and asteroid rocks
## (Game.obstacles), plus the clouds (Game.clouds). Ask through
## SightBlockers.current(), which rebuilds when the map changes.
##
## Used on both sides: core/vision.gd asks `blocked` and `cloud_at` to decide
## who is seen (offline and on the server), and core/fog_overlay.gd draws the
## fog from `mask_texture`, a top-down picture of the blockers that its shader
## marches through, and `visibility_polygon` for ward previews.
##
## Shots, dashes and blinks still pass over walls and rocks; only sight stops.

## Rocks block sight over this share of their walking radius, so grazing the
## edge of a round rock doesn't hide someone.
const ROCK_SIGHT_SHARE := 0.85
## A unit in a cloud is seen by an enemy outside it within this many meters
## (plus both units' radii): walking into someone in the haze finds them.
const CLOUD_TOUCH := 2.5
## Grid cell size for finding the shapes near a line.
const CELL := 8.0
## Mask texture size (square, covering the map) and how thick walls are drawn.
const MASK_SIZE := 512
const MASK_MIN_HALF := 0.5
## How far past the drawn jungle block face sight may stop (see `solids`).
const OUTLINE_TOLERANCE := 0.05

## Each blocking segment as (ax, az, bx, bz).
var segments := PackedVector4Array()
## Each blocking rock as (x, z, sight radius).
var circles := PackedVector3Array()
## Static clouds, as closed polygons on the ground plane.
var clouds: Array[PackedVector2Array] = []
var _cloud_boxes: Array[Rect2] = []
## Drawn block outlines shared by sight rays and the filled fog mask: grown
## OUTLINE_TOLERANCE past the drawn face, then simplified by the same amount,
## so a round corner is two or three edges instead of many and every edge
## sits between the drawn face and OUTLINE_TOLERANCE outside it.
var solids: Array[PackedVector2Array] = []
## Half the walls' thickness (for the mask picture).
var wall_half := 0.4
var _free_wall_count := 0
## Ground area the mask covers: x, z of its top-left corner and its size.
var mask_rect := Rect2()

## Cell key -> PackedInt32Array of shape indices: i >= 0 is segments[i],
## i < 0 is circles[-1 - i].
var _grid := {}
## Per-query stamps so a shape in several cells is tested once.
var _stamp := PackedInt32Array()
var _query := 0
var _mask: ImageTexture = null
## The C++ copy of these shapes (SightKernel), or null to look in GDScript.
var native = NativeWalk.make(&"SightKernel")

static var _current: SightBlockers = null
static var _current_key: Array = []


## The blockers for the map as it is now. Rebuilt only when Game.walls,
## Game.obstacles or Game.clouds change.
static func current() -> SightBlockers:
	var key := [Game.walls, Game.obstacles.size(), Game.obstacles[0] if not Game.obstacles.is_empty() else Vector3.ZERO,
		Game.clouds.size(), Game.map_half]
	if _current == null or key != _current_key:
		var segs := PackedVector4Array()
		var half := 0.4
		var solid: Array[PackedVector2Array] = []
		if Game.walls != null:
			segs = Game.walls.free_wall_segments()
			half = Game.walls.half
			solid = Game.walls.blocks
		_current = SightBlockers.new(segs, Game.obstacles, Game.clouds, half, Game.map_half, solid)
		_current_key = key
	return _current


func _init(segs := PackedVector4Array(), rocks := PackedVector3Array(), cloud_polys: Array[PackedVector2Array] = [],
		half := 0.4, map_half := Vector2(58, 58), solid: Array[PackedVector2Array] = []) -> void:
	segments = segs.duplicate()
	_free_wall_count = segments.size()
	solids = []
	for poly in Terrain.drawn_blocks(solid, half + OUTLINE_TOLERANCE):
		solids.append(simplified(poly, OUTLINE_TOLERANCE))
	for poly in solids:
		for i in poly.size():
			var a := poly[i]
			var b := poly[(i + 1) % poly.size()]
			segments.append(Vector4(a.x, a.y, b.x, b.y))
	wall_half = half
	for r in rocks:
		circles.append(Vector3(r.x, r.y, r.z * ROCK_SIGHT_SHARE))
	for poly in cloud_polys:
		if poly.size() >= 3:
			clouds.append(poly)
			var box := Rect2(poly[0], Vector2.ZERO)
			for v in poly:
				box = box.expand(v)
			_cloud_boxes.append(box)
	var m := maxf(map_half.x, map_half.y) + 2.0
	mask_rect = Rect2(-m, -m, m * 2.0, m * 2.0)
	for i in segments.size():
		var s := segments[i]
		_add_to_grid(i, Rect2(Vector2(minf(s.x, s.z), minf(s.y, s.w)), Vector2(absf(s.z - s.x), absf(s.w - s.y))))
	for i in circles.size():
		var c := circles[i]
		_add_to_grid(-1 - i, Rect2(c.x - c.z, c.y - c.z, c.z * 2.0, c.z * 2.0))
	_stamp.resize(segments.size() + circles.size())
	if native != null:
		native.setup(segments, circles, clouds)


## Closed outline `poly` with every point that lies within `tol` of the
## straight edge between its kept neighbors removed (sharp corners stay).
static func simplified(poly: PackedVector2Array, tol: float) -> PackedVector2Array:
	var n := poly.size()
	if n <= 4:
		return poly
	# Start from the sharpest corner so the loop's seam sits on a kept point.
	var start := 0
	var best := INF
	for i in n:
		var a := (poly[(i + n - 1) % n] - poly[i]).normalized()
		var b := (poly[(i + 1) % n] - poly[i]).normalized()
		if -a.dot(b) < best:
			best = -a.dot(b)
			start = i
	var out := PackedVector2Array([poly[start]])
	var anchor := 0
	for k in range(2, n + 1):
		var a := poly[(start + anchor) % n]
		var b := poly[(start + k) % n]
		for m in range(anchor + 1, k):
			var p := poly[(start + m) % n]
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) > tol:
				anchor = k - 1
				out.append(poly[(start + anchor) % n])
				break
	return out if out.size() >= 3 else poly


## True if nothing on this map blocks sight or hides units.
func is_empty() -> bool:
	return segments.is_empty() and circles.is_empty() and clouds.is_empty()


## True if there is anything that blocks sight (clouds don't).
func has_walls() -> bool:
	return not segments.is_empty() or not circles.is_empty()


func _add_to_grid(idx: int, box: Rect2) -> void:
	for cx in range(floori(box.position.x / CELL), floori(box.end.x / CELL) + 1):
		for cz in range(floori(box.position.y / CELL), floori(box.end.y / CELL) + 1):
			var k := _key(cx, cz)
			var b: PackedInt32Array = _grid.get(k, PackedInt32Array())
			b.append(idx)
			_grid[k] = b


static func _key(cx: int, cz: int) -> int:
	return cx * 65536 + cz


## True if a wall, block edge or rock stands on the straight line from `a`
## to `b` (ground points, x and z).
func blocked(a: Vector2, b: Vector2) -> bool:
	if native != null:
		return native.blocked(a, b)
	if segments.is_empty() and circles.is_empty():
		return false
	_query += 1
	var x0 := floori(minf(a.x, b.x) / CELL)
	var x1 := floori(maxf(a.x, b.x) / CELL)
	var z0 := floori(minf(a.y, b.y) / CELL)
	var z1 := floori(maxf(a.y, b.y) / CELL)
	for cx in range(x0, x1 + 1):
		for cz in range(z0, z1 + 1):
			var k := _key(cx, cz)
			if not _grid.has(k):
				continue
			for idx in _grid[k]:
				var si: int = idx if idx >= 0 else segments.size() - 1 - idx
				if _stamp[si] == _query:
					continue
				_stamp[si] = _query
				if idx >= 0:
					var s := segments[idx]
					if Geometry2D.segment_intersects_segment(a, b, Vector2(s.x, s.y), Vector2(s.z, s.w)) != null:
						return true
				else:
					var c := circles[-1 - idx]
					var o := Vector2(c.x, c.y)
					if o.distance_squared_to(Geometry2D.get_closest_point_to_segment(o, a, b)) < c.z * c.z:
						return true
	return false


## True if `from` can see a unit of `radius` standing at `to`: the line to its
## center is clear, or the line to either side of it is (a unit half round a
## corner is seen).
func can_see_point(from: Vector2, to: Vector2, radius: float) -> bool:
	if native != null:
		return native.can_see_point(from, to, radius)
	if not blocked(from, to):
		return true
	if radius <= 0.05:
		return false
	var side := (to - from).orthogonal().normalized() * radius * 0.9
	return not blocked(from, to + side) or not blocked(from, to - side)


## Index of the cloud `p` stands in, or -1.
func cloud_at(p: Vector2) -> int:
	if native != null:
		return native.cloud_at(p)
	for i in clouds.size():
		if _cloud_boxes[i].has_point(p) and Geometry2D.is_point_in_polygon(p, clouds[i]):
			return i
	return -1


## Distance along the ray from `o` in unit direction `d` to the first
## blocker, or `reach` if none is closer.
func cast(o: Vector2, d: Vector2, reach: float) -> float:
	var best := reach
	var e := o + d * reach
	_query += 1
	for cx in range(floori(minf(o.x, e.x) / CELL), floori(maxf(o.x, e.x) / CELL) + 1):
		for cz in range(floori(minf(o.y, e.y) / CELL), floori(maxf(o.y, e.y) / CELL) + 1):
			var k := _key(cx, cz)
			if not _grid.has(k):
				continue
			for idx in _grid[k]:
				var si: int = idx if idx >= 0 else segments.size() - 1 - idx
				if _stamp[si] == _query:
					continue
				_stamp[si] = _query
				if idx >= 0:
					var s := segments[idx]
					var hit = Geometry2D.segment_intersects_segment(o, e, Vector2(s.x, s.y), Vector2(s.z, s.w))
					if hit != null:
						best = minf(best, o.distance_to(hit))
				else:
					var c := circles[-1 - idx]
					var oc := Vector2(c.x, c.y) - o
					var t := oc.dot(d)
					var h2 := c.z * c.z - (oc.length_squared() - t * t)
					if h2 >= 0.0:
						var t0 := t - sqrt(h2)
						if t0 >= 0.0:
							best = minf(best, t0)
						elif t + sqrt(h2) >= 0.0:
							best = 0.0
	return best


## The ground `o` sees within `reach`, as a polygon (for ward previews and
## ward rings): rays every few degrees plus rays just either side of every
## wall end and rock edge nearby, each cut at the first blocker.
func visibility_polygon(o: Vector2, reach: float, base_rays := 72) -> PackedVector2Array:
	var angles := PackedFloat32Array()
	for i in base_rays:
		angles.append(TAU * i / base_rays)
	var eps := 0.002
	# Only the edges in grid cells within reach can add corner rays.
	_query += 1
	var near := PackedInt32Array()
	for cx in range(floori((o.x - reach - 0.5) / CELL), floori((o.x + reach + 0.5) / CELL) + 1):
		for cz in range(floori((o.y - reach - 0.5) / CELL), floori((o.y + reach + 0.5) / CELL) + 1):
			var k := _key(cx, cz)
			if not _grid.has(k):
				continue
			for idx in _grid[k]:
				if idx >= 0 and _stamp[idx] != _query:
					_stamp[idx] = _query
					near.append(idx)
	for si in near:
		var s := segments[si]
		for v: Vector2 in [Vector2(s.x, s.y), Vector2(s.z, s.w)]:
			if o.distance_to(v) <= reach + 0.5:
				var a := (v - o).angle()
				angles.append_array([a - eps, a, a + eps])
	for c in circles:
		var oc := Vector2(c.x, c.y) - o
		var dl := oc.length()
		if dl <= reach + c.z and dl > c.z:
			var half_ang := asin(c.z / dl)
			var a := oc.angle()
			angles.append_array([a - half_ang - eps, a - half_ang + eps, a + half_ang - eps, a + half_ang + eps])
	for i in angles.size():
		angles[i] = fposmod(angles[i], TAU)
	angles.sort()
	var out := PackedVector2Array()
	for a in angles:
		var d := Vector2.from_angle(a)
		out.append(o + d * cast(o, d, reach))
	return out


## Top-down picture of the blockers for the fog shader: red = something
## blocks sight here (walls are drawn at least MASK_MIN_HALF thick so the
## shader's steps can't skip them), green = cloud number + 1 (0 = none).
## Covers `mask_rect`. Built once per map.
func mask_texture() -> ImageTexture:
	if _mask != null:
		return _mask
	var img := Image.create(MASK_SIZE, MASK_SIZE, false, Image.FORMAT_RG8)
	var px := mask_rect.size.x / MASK_SIZE
	var half := maxf(wall_half, MASK_MIN_HALF)
	for i in _free_wall_count:
		var s := segments[i]
		var a := Vector2(s.x, s.y)
		var b := Vector2(s.z, s.w)
		var box := Rect2(a, Vector2.ZERO).expand(b).grow(half + px)
		_paint(img, box, func(p: Vector2) -> bool:
			return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) <= half, 0)
	for c in circles:
		var o := Vector2(c.x, c.y)
		var r := c.z
		_paint(img, Rect2(o.x - r, o.y - r, r * 2.0, r * 2.0).grow(px), func(p: Vector2) -> bool:
			return p.distance_to(o) <= r, 0)
	for poly in solids:
		var box := Rect2(poly[0], Vector2.ZERO)
		for v in poly:
			box = box.expand(v)
		_paint(img, box.grow(px), func(p: Vector2) -> bool:
			return Geometry2D.is_point_in_polygon(p, poly), 0)
	for i in clouds.size():
		var poly := clouds[i]
		_paint(img, _cloud_boxes[i].grow(px), func(p: Vector2) -> bool:
			return Geometry2D.is_point_in_polygon(p, poly), i + 1)
	_mask = ImageTexture.create_from_image(img)
	return _mask


## Sets every texel in `box` whose center passes `inside`: red to full
## (cloud == 0) or green to `cloud`.
func _paint(img: Image, box: Rect2, inside: Callable, cloud: int) -> void:
	var px := mask_rect.size.x / MASK_SIZE
	var x0 := clampi(floori((box.position.x - mask_rect.position.x) / px), 0, MASK_SIZE - 1)
	var x1 := clampi(floori((box.end.x - mask_rect.position.x) / px), 0, MASK_SIZE - 1)
	var z0 := clampi(floori((box.position.y - mask_rect.position.y) / px), 0, MASK_SIZE - 1)
	var z1 := clampi(floori((box.end.y - mask_rect.position.y) / px), 0, MASK_SIZE - 1)
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			var p := mask_rect.position + Vector2(x + 0.5, z + 0.5) * px
			if inside.call(p):
				var col := img.get_pixel(x, z)
				if cloud == 0:
					col.r = 1.0
				else:
					col.g = cloud / 255.0
				img.set_pixel(x, z, col)
