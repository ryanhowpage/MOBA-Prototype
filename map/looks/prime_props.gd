class_name PrimeProps
extends RefCounted
## What stands along the foot of Relay Prime's jungle blocks: pipe runs,
## machine cabinets, drums, fallen slabs and stones, and the growth of each
## jungle (plum caps above the middle lane, olive fronds below it) with vines
## down the walls.
##
## Pure presentation. Everything hugs a wall: tall pieces stay within
## WALL_DEPTH of it and the rest within FLOOR_DEPTH and under FLOOR_TALL, so a
## prop never looks like something that blocks walking and never hides a unit.
## Nothing stands on a lane, in the river, in a brush or on a camp's pad. Pieces are merged
## into a few large meshes while the map loads (CHUNK meters square), so they
## cost next to nothing to draw. tests/prime_props_smoke.gd checks all of it.

const WALL_DEPTH := 0.42
const FLOOR_DEPTH := 1.15
const FLOOR_TALL := 0.62
const CHUNK := 45.0
## Clear of a lane's edge, of a camp's middle and of a brush (m).
const LANE_GAP := 0.35
const CAMP_GAP := 4.1
const BRUSH_GAP := 0.9
## A wall facing away from the camera more than this hides its own foot.
const HIDDEN := -0.6

const PLUM := Color("5E3F7C")
const PLUM_PALE := Color("8461A2")
const OLIVE := Color("3F5236")
const OLIVE_PALE := Color("66784A")
const STEM := Color("8E8398")

enum { METAL, STONE, GROWTH }

static var _grain: Image
## The brush outlines, BRUSH_GAP bigger all round.
static var _brush: Array[PackedVector2Array] = []


## Fills `root` with the props of every block in `drawn` (outlines as drawn).
static func build(root: Node3D, layout: MapLayout, drawn: Array[PackedVector2Array], metal: Material, stone: Material, growth: Material) -> void:
	_grain = PrimeLook.GRAIN.get_image()
	_brush.clear()
	for poly in Game.clouds:
		_brush.append_array(Geometry2D.offset_polygon(poly, BRUSH_GAP))
	var chunks := {}
	for i in drawn.size():
		var rng := RandomNumberGenerator.new()
		rng.seed = 104729 * (i + 1)
		_along(chunks, layout, drawn[i], PrimeLook.is_rock(drawn[i]), rng)
	_grain = null
	var group := Node3D.new()
	group.name = "WallProps"
	root.add_child(group)
	MapPaint.props(group)
	var paints := [metal, stone, growth]
	for key: Vector3i in chunks:
		var mesh := PrimeLook._solid_mesh(chunks[key])
		if mesh != null:
			PrimeLook._mesh(group, mesh, paints[key.z], "Props%d_%d_%d" % [key.x, key.y, key.z], key.z != GROWTH)


static func _pen(chunks: Dictionary, at: Vector2, kind: int) -> SurfaceTool:
	var key := Vector3i(floori(at.x / CHUNK), floori(at.y / CHUNK), kind)
	if not chunks.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		chunks[key] = st
	return chunks[key]


## True where a prop may stand.
static func clear(p: Vector2, layout: MapLayout) -> bool:
	for l in Game.lanes:
		if l.distance_to(Vector3(p.x, 0.0, p.y)) < layout.lane_width * 0.5 + LANE_GAP:
			return false
	if absf(p.x - p.y) * 0.70710678 < layout.river_width * 0.5 + LANE_GAP:
		return false
	for c: Vector2 in layout.minor_camps + layout.major_camps + layout.extra_camps:
		if p.distance_to(c) < CAMP_GAP:
			return false
	return not _brush.any(func(poly: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, poly))


## How wild the floor is at `p`, 0 to 1: the DECK shader's own patches.
static func wild(p: Vector2) -> float:
	var n := Vector2(_grain.get_size())
	var at := (p * 0.017).posmod(1.0) * n
	var g := _grain.get_pixelv(Vector2i(at).clampi(0, _grain.get_width() - 1))
	return smoothstep(0.5, 0.72, g.g * 0.62 + g.b * 0.18 + 0.24)


## Walks one block's outline and sets pieces against it.
static func _along(chunks: Dictionary, layout: MapLayout, poly: PackedVector2Array, rocky: bool, rng: RandomNumberGenerator) -> void:
	var walk := Outline.new(poly)
	var h := layout.block_height
	var s := rng.randf_range(0.0, 3.0)
	while s < walk.length - 1.0:
		var here := walk.at(s)
		var foot := here.origin
		var step := 1.0
		if here.basis.z.z > HIDDEN and clear(Vector2(foot.x, foot.z) + Vector2(here.basis.z.x, here.basis.z.z) * 0.6, layout):
			var spot := Vector2(foot.x, foot.z)
			var green := wild(spot)
			if green > 0.12:
				_growth(_pen(chunks, spot, GROWTH), walk, s, h, spot.x + spot.y < 0.0, green, rng)
				step = rng.randf_range(0.5, 1.0)
			elif rocky:
				if rng.randf() < 0.55:
					_stones(_pen(chunks, spot, STONE), here, rng)
				step = rng.randf_range(1.2, 2.6)
			else:
				step = _machinery(chunks, layout, walk, s, h, rng)
		s += step


## One stretch of machinery starting at `s`; returns the meters it took.
static func _machinery(chunks: Dictionary, layout: MapLayout, walk: Outline, s: float, h: float, rng: RandomNumberGenerator) -> float:
	var here := walk.at(s)
	var spot := Vector2(here.origin.x, here.origin.z)
	var st := _pen(chunks, spot, METAL)
	var roll := rng.randf()
	if roll < 0.42:
		var run := minf(rng.randf_range(3.5, 8.0), walk.length - s)
		var good := 0.0
		while good < run:
			var p := walk.at(s + good)
			if p.basis.z.z < HIDDEN or not clear(Vector2(p.origin.x, p.origin.z) + Vector2(p.basis.z.x, p.basis.z.z) * 0.6, layout):
				break
			good += 0.5
		if good >= 2.0:
			_pipes(st, walk, s, s + good, h, rng)
		return good + rng.randf_range(0.6, 1.6)
	if roll < 0.62:
		_cabinet(st, here, rng)
		return rng.randf_range(1.4, 2.6)
	if roll < 0.76:
		_drums(st, here, rng)
		return rng.randf_range(1.6, 2.8)
	if roll < 0.9:
		_slabs(st, here, rng)
		return rng.randf_range(1.6, 2.6)
	return rng.randf_range(1.0, 2.5)


# --- Pieces. Each stands at `here`: x along the wall, z out of it. --------------

## One or two pipes on brackets along the wall, turning into it at both ends.
static func _pipes(st: SurfaceTool, walk: Outline, s0: float, s1: float, h: float, rng: RandomNumberGenerator) -> void:
	var paint: Color = [PrimeLook.STEEL.lightened(0.16), PrimeLook.OCHRE.darkened(0.2), PrimeLook.STEEL][rng.randi() % 3]
	var rows := [[h * 0.42, 0.13, paint]]
	if rng.randf() < 0.6:
		rows.append([h * 0.2, 0.09, PrimeLook.STEEL.lightened(0.05)])
	for row in rows:
		var y: float = row[0]
		var r: float = row[1]
		var pts := PackedVector3Array()
		var n := maxi(2, ceili((s1 - s0) / 0.6))
		for k in n + 1:
			var at := walk.at(lerpf(s0, s1, float(k) / n))
			if k == 0 or k == n:
				pts.append(at * Vector3(0.0, y, -0.15))
			pts.append(at * Vector3(0.0, y, r + 0.1))
			if k == n:
				var end := pts[pts.size() - 1]
				pts[pts.size() - 1] = pts[pts.size() - 2]
				pts[pts.size() - 2] = end
		tube(st, pts, r, row[2], 7)
	var b := s0 + 0.7
	while b < s1 - 0.3:
		var at := walk.at(b)
		PrimeLook._box(st, at, Vector3(0.0, h * 0.31, 0.13), Vector3(0.12, h * 0.42, 0.3), PrimeLook.STEEL_DARK)
		b += 1.8
	# A valve wheel now and then.
	if rng.randf() < 0.5:
		var at := walk.at(lerpf(s0, s1, 0.5)) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, h * 0.42, 0.3))
		PrimeLook._drum(st, at, 0.19, 0.07, PrimeLook.STEEL_DARK)


static func _cabinet(st: SurfaceTool, here: Transform3D, rng: RandomNumberGenerator) -> void:
	var wide := rng.randf_range(0.7, 1.1)
	var tall := rng.randf_range(0.8, 1.15)
	PrimeLook._box(st, here, Vector3(0.0, tall * 0.5, 0.14), Vector3(wide, tall, 0.44), PrimeLook.STEEL)
	PrimeLook._box(st, here, Vector3(0.0, 0.06, 0.16), Vector3(wide + 0.12, 0.12, 0.5), PrimeLook.STEEL_DARK)
	for k in 3:
		PrimeLook._box(st, here, Vector3(-wide * 0.12, tall * (0.3 + 0.13 * k), 0.37), Vector3(wide * 0.55, 0.05, 0.04), PrimeLook.STEEL_DARK)
	PrimeLook._box(st, here, Vector3(wide * 0.33, tall * 0.7, 0.37), Vector3(0.09, 0.16, 0.05), PrimeLook.LIGHT, 0.8)


static func _drums(st: SurfaceTool, here: Transform3D, rng: RandomNumberGenerator) -> void:
	var paints := [PrimeLook.OCHRE.darkened(0.22), PrimeLook.STEEL.lightened(0.12), PrimeLook.OCHRE.darkened(0.42)]
	for k in rng.randi_range(2, 3):
		var r := rng.randf_range(0.22, 0.27)
		var at := Transform3D(Basis(), Vector3(-0.5 + 0.54 * k, 0.3, r + 0.06 + rng.randf_range(0.0, 0.14)))
		if k == 2:
			at = Transform3D(Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)) * Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(0.75, r, r + 0.12))
		PrimeLook._drum(st, here * at, r, 0.58, paints[rng.randi() % 3])


## Plates come off the wall and lean on it.
static func _slabs(st: SurfaceTool, here: Transform3D, rng: RandomNumberGenerator) -> void:
	for k in rng.randi_range(1, 3):
		var size := Vector3(rng.randf_range(0.5, 1.0), rng.randf_range(0.5, 0.95), 0.09)
		var lean := rng.randf_range(0.35, 0.7) if k < 2 else 1.45
		var b := Basis(Vector3.UP, rng.randf_range(-0.25, 0.25)) * Basis(Vector3.RIGHT, -lean) * Basis(Vector3(0, 0, 1), rng.randf_range(-0.2, 0.2))
		var out := sin(lean) * size.y * 0.5 + 0.06
		var at := Transform3D(b, Vector3(-0.5 + 0.65 * k, cos(lean) * size.y * 0.5 + 0.02, minf(out, 0.5)))
		PrimeLook._box(st, here * at, Vector3.ZERO, size, (PrimeLook.CAP if rng.randf() < 0.5 else PrimeLook.STEEL).darkened(rng.randf_range(0.0, 0.2)))


static func _stones(st: SurfaceTool, here: Transform3D, rng: RandomNumberGenerator) -> void:
	for k in rng.randi_range(2, 4):
		var r := rng.randf_range(0.14, 0.42) if k > 0 else rng.randf_range(0.32, 0.5)
		var at := here * Vector3(rng.randf_range(-0.8, 0.8), -0.03, minf(r * 0.75, 0.38) + (rng.randf_range(0.0, 0.25) if k > 0 else 0.0))
		PrimeLook._boulder(st, at, r, rng, PrimeLook.ROCK_LIGHT.darkened(rng.randf_range(0.0, 0.2)), 1)


## A clump at the foot, and vines down the wall where it is wildest.
static func _growth(st: SurfaceTool, walk: Outline, s: float, h: float, plum: bool, wildness: float, rng: RandomNumberGenerator) -> void:
	var here := walk.at(s)
	for k in 1 + int(wildness * 4.0 * rng.randf()):
		var at := here * Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(rng.randf_range(-0.45, 0.45), 0.0, rng.randf_range(0.12, 0.55)))
		var size := rng.randf_range(0.6, 1.15) * lerpf(0.75, 1.0, wildness)
		if plum:
			_cap(st, at, size, rng)
		else:
			_frond(st, at, size, rng)
	if rng.randf() < 0.55 * wildness:
		_vine(st, walk, s, h, plum, rng)


## A stalked cap, like a mushroom: 0.2 to 0.5 m tall.
static func _cap(st: SurfaceTool, at: Transform3D, size: float, rng: RandomNumberGenerator) -> void:
	var tall := size * rng.randf_range(0.22, 0.52)
	var r := size * rng.randf_range(0.18, 0.32)
	var lean := Vector3(rng.randf_range(-0.12, 0.12), 0.0, rng.randf_range(-0.12, 0.12)) * size
	var top := lean + Vector3(0.0, tall, 0.0)
	var paint := PLUM.lerp(PLUM_PALE, rng.randf() * 0.5)
	var n := 8
	for k in n:
		var a := Vector3(cos(TAU * k / n), 0.0, sin(TAU * k / n))
		var b := Vector3(cos(TAU * (k + 1) / n), 0.0, sin(TAU * (k + 1) / n))
		var out := at.basis * (a + b)
		PrimeLook._quad(st, at * (a * r * 0.3), at * (b * r * 0.3), at * (top + b * r * 0.22), at * (top + a * r * 0.22), Color(STEM.darkened(0.45), 0.0), out)
		var lip := Vector3(0.0, -r * 0.12, 0.0)
		var crown := Vector3(0.0, r * 0.34, 0.0)
		PrimeLook._quad(st, at * (top + a * r + lip), at * (top + b * r + lip), at * (top + b * r * 0.62 + crown * 0.75), at * (top + a * r * 0.62 + crown * 0.75), Color(paint.darkened(0.22), 0.0), out + Vector3.UP)
		PrimeLook._tri(st, at * (top + a * r * 0.62 + crown * 0.75), at * (top + b * r * 0.62 + crown * 0.75), at * (top + crown), Color(paint.lightened(0.1), 0.0), Vector3.UP)


## A tuft of bending blades, 0.3 to 0.5 m tall.
static func _frond(st: SurfaceTool, at: Transform3D, size: float, rng: RandomNumberGenerator) -> void:
	var n := rng.randi_range(6, 9)
	for k in n:
		var a := TAU * k / n + rng.randf_range(-0.3, 0.3)
		var out := Vector3(cos(a), 0.0, sin(a))
		var side := Vector3(-out.z, 0.0, out.x) * size * 0.06
		var reach := size * rng.randf_range(0.28, 0.5)
		var tall := size * rng.randf_range(0.28, 0.5)
		var paint := OLIVE.lerp(OLIVE_PALE, rng.randf())
		var low := Color(paint.darkened(0.45), 0.0)
		var mid := out * reach * 0.45 + Vector3(0.0, tall, 0.0)
		var tip := out * reach + Vector3(0.0, tall * 0.72, 0.0)
		for up: Vector3 in [Vector3.UP + out * 0.2, -Vector3.UP - out * 0.2]:
			PrimeLook._quad(st, at * (-side), at * side, at * (mid + side * 1.3), at * (mid - side * 1.3), low, at.basis * (up - out * signf(up.y)))
			PrimeLook._tri(st, at * (mid - side * 1.3), at * (mid + side * 1.3), at * tip, Color(paint, 0.0), at.basis * up)


## A vine from the block's rim down its wall, with leaves.
static func _vine(st: SurfaceTool, walk: Outline, s: float, h: float, plum: bool, rng: RandomNumberGenerator) -> void:
	var down := rng.randf_range(0.4, 0.95) * h
	var paint := PLUM if plum else OLIVE
	var pale := PLUM_PALE if plum else OLIVE_PALE
	var pts := PackedVector3Array([walk.at(s + rng.randf_range(-0.3, 0.3)) * Vector3(0.0, h + 0.03, -0.4), walk.at(s) * Vector3(0.0, h + 0.05, -0.22), walk.at(s) * Vector3(0.0, h - 0.12, 0.03)])
	var steps := maxi(2, ceili(down / 0.35))
	var along := s
	for k in steps:
		along += rng.randf_range(-0.14, 0.14)
		pts.append(walk.at(along) * Vector3(0.0, h - 0.12 - down * (k + 1) / steps * 0.9, 0.07))
	tube(st, pts, 0.035, paint.darkened(0.35), 4)
	var here := walk.at(s)
	for i in range(1, pts.size()):
		for k in 2:
			var c := pts[i].lerp(pts[i - 1], rng.randf()) + here.basis.x * rng.randf_range(-0.12, 0.12)
			var up := (here.basis.z + Vector3.UP * 0.8).normalized()
			var x := here.basis.x.rotated(up, rng.randf() * TAU) * rng.randf_range(0.09, 0.17)
			var z := up.cross(x)
			c += up * 0.05
			PrimeLook._quad(st, c - x, c - z * 0.6, c + x, c + z * 0.6, Color(paint.lerp(pale, rng.randf()), 0.0), up)


## A round tube through `pts`, with `sides` sides and open ends.
static func tube(st: SurfaceTool, pts: PackedVector3Array, r: float, c: Color, sides: int) -> void:
	var rings: Array[PackedVector3Array] = []
	for i in pts.size():
		var dir := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
		var y := x.cross(dir)
		var ring := PackedVector3Array()
		for k in sides:
			ring.append(pts[i] + (x * cos(TAU * k / sides) + y * sin(TAU * k / sides)) * r)
		rings.append(ring)
	for i in pts.size() - 1:
		var mid := (pts[i] + pts[i + 1]) * 0.5
		for k in sides:
			var j := (k + 1) % sides
			var out := (rings[i][k] + rings[i][j] + rings[i + 1][k] + rings[i + 1][j]) * 0.25 - mid
			PrimeLook._quad(st, rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k], Color(c.lightened(0.1 * clampf(out.normalized().y, 0.0, 1.0)), 0.0), out)


## A block's outline, by the meter.
class Outline:
	var length := 0.0
	var _pts: PackedVector2Array
	var _starts := PackedFloat32Array()
	var _side := 1.0

	func _init(poly: PackedVector2Array) -> void:
		_pts = poly
		_side = 1.0 if LaneWalls.signed_area(poly) > 0.0 else -1.0
		for i in poly.size():
			_starts.append(length)
			length += poly[i].distance_to(poly[(i + 1) % poly.size()])

	func point(s: float) -> Vector2:
		s = fposmod(s, length)
		var i := maxi(_starts.bsearch(s, false) - 1, 0)
		return _pts[i].move_toward(_pts[(i + 1) % _pts.size()], s - _starts[i])

	## On the ground at `s`: x along the wall, y up, z straight out of it.
	func at(s: float) -> Transform3D:
		var p := point(s)
		var way := (point(s + 0.3) - point(s - 0.3)).normalized()
		var out := Vector2(way.y, -way.x) * _side
		var z := Vector3(out.x, 0.0, out.y)
		return Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3(p.x, 0.0, p.y))
