class_name DeltaProps
extends RefCounted
## What stands along the walls of The Delta: the working litter of a furnace
## deck. Stacked ingots, spilled and stacked fire brick, coal heaps with a few
## coals still warm, casting pots, gas bottles, chains, tools left leaning,
## flue ducts, dropped plates and drifts of pale ash, along the foot of every
## jungle block and of the wall round the deck.
##
## Pure presentation. Everything hugs a wall: tall pieces stay within
## WALL_DEPTH of it and the rest within FLOOR_DEPTH and under FLOOR_TALL, so a
## prop never looks like something that blocks walking and never hides a unit.
## Nothing stands on a lane, a camp's pad, a drone pocket, a brush or in a
## base. Pieces are merged into a few large meshes while the map loads (CHUNK
## meters square), so they cost next to nothing to draw.
## tests/delta_props_smoke.gd checks all of it.

const WALL_DEPTH := 0.42
const FLOOR_DEPTH := 0.95
const FLOOR_TALL := 0.6
const CHUNK := 32.0
## Clear of a lane's edge, a camp's middle, a drone pocket and a brush (m).
const LANE_GAP := 0.35
const CAMP_GAP := 3.9
const POCKET_GAP := 0.8
const BRUSH_GAP := 0.3
## A wall facing away from the camera more than this hides its own foot.
const HIDDEN := -0.6
## How far in from the deck's edge the inner face of the rim wall is.
const RIM_FACE := 0.92

const BRICK := Color("6E5445")
const COAL := Color("292524")
const CLINKER := Color("4C443F")
const ASH := Color("61564B")
const RUSTED := Color("5E4635")
## About what the floor looks like, for heaps to run out into.
const FLOOR := Color("4E463F")
const WOOD := Color("6B5238")


## Fills `root` with the props of every block in `drawn` (outlines as drawn)
## and of the rim.
static func build(root: Node3D, layout: TriangleLayout, drawn: Array[PackedVector2Array]) -> void:
	var chunks := {}
	var site := Site.new(layout)
	for i in drawn.size():
		var rng := RandomNumberGenerator.new()
		rng.seed = 7919 * (i + 1)
		_along(chunks, site, PrimeProps.Outline.new(drawn[i]), layout.block_height, false, rng)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7907
	_along(chunks, site, PrimeProps.Outline.new(rim(layout)), 0.7, true, rng)
	var group := Node3D.new()
	group.name = "WallProps"
	root.add_child(group)
	MapPaint.props(group)
	var m := DeltaLook.part_material()
	m.set_shader_parameter("cold", 0.0)
	for key: Vector2i in chunks:
		var mesh := PrimeLook._solid_mesh(chunks[key])
		if mesh != null:
			PrimeLook._mesh(group, mesh, m, "Props%d_%d" % [key.x, key.y], true)


## The foot of the rim wall's inner face.
static func rim(layout: TriangleLayout) -> PackedVector2Array:
	var edge := PackedVector2Array()
	for p in TriangleMap.deck_outline(layout):
		edge.append(Vector2(p.x, p.z))
	return Geometry2D.offset_polygon(edge, -RIM_FACE, Geometry2D.JOIN_MITER)[0]


## Everything a prop keeps clear of.
class Site:
	var _lane := 0.0
	var _camps := PackedVector2Array()
	var _bases := PackedVector2Array()
	var _base_radius := 0.0
	var _pits := PackedVector2Array([Vector2.ZERO])
	var _pit_radius := 0.0
	var _brush: Array[PackedVector2Array] = []

	func _init(layout: TriangleLayout) -> void:
		_lane = layout.lane_width * 0.5 + LANE_GAP
		_base_radius = layout.base_wall_radius + 1.4
		_pit_radius = layout.pit_radius + POCKET_GAP
		for t in Game.TEAMS:
			_bases.append(TriangleLayout.turn(layout.base_wall_center, t))
			_pits.append(TriangleLayout.turn(layout.drone_pocket, t))
			for c in layout.minor_camps + layout.major_camps:
				_camps.append(TriangleLayout.turn(c, t))
		for poly in layout.all_clouds():
			_brush.append(Geometry2D.offset_polygon(poly, BRUSH_GAP)[0])

	func clear(p: Vector2) -> bool:
		for l: Lane in Game.lanes:
			if l.distance_to(Vector3(p.x, 0.0, p.y)) < _lane:
				return false
		for c in _camps:
			if p.distance_to(c) < CAMP_GAP:
				return false
		for c in _bases:
			if p.distance_to(c) < _base_radius:
				return false
		for c in _pits:
			if p.distance_to(c) < _pit_radius:
				return false
		for poly in _brush:
			if Geometry2D.is_point_in_polygon(p, poly):
				return false
		return true


## A wall's outline that pieces are set along, facing out of a block or, for
## the rim, into the deck.
class Wall:
	var line: PrimeProps.Outline
	var height := 1.6
	var inward := false

	func at(s: float) -> Transform3D:
		var here := line.at(s)
		return here * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) if inward else here


static func _pen(chunks: Dictionary, at: Vector2) -> SurfaceTool:
	var key := Vector2i(floori(at.x / CHUNK), floori(at.y / CHUNK))
	if not chunks.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		chunks[key] = st
	return chunks[key]


## How many meters from `s` on are free for a piece, up to `want`.
static func _free(site: Site, wall: Wall, s: float, want: float) -> float:
	var good := 0.0
	var way := wall.at(s).basis.z
	while good <= want:
		var here := wall.at(s + good)
		var foot := Vector2(here.origin.x, here.origin.z)
		var out := Vector2(here.basis.z.x, here.basis.z.z)
		if here.basis.z.z < HIDDEN or way.dot(here.basis.z) < 0.9 or not site.clear(foot) or not site.clear(foot + out * FLOOR_DEPTH):
			break
		good += 0.25
	return minf(good, want)


## Walks one wall and sets pieces against it, in loose groups with bare
## stretches between them.
static func _along(chunks: Dictionary, site: Site, line: PrimeProps.Outline, h: float, inward: bool, rng: RandomNumberGenerator) -> void:
	var wall := Wall.new()
	wall.line = line
	wall.height = h
	wall.inward = inward
	var s := rng.randf_range(0.0, 2.0)
	var left := rng.randi_range(2, 4)
	while s < line.length - 1.0:
		var room := _free(site, wall, s, 4.0)
		if room < 1.0:
			s += 0.5
			continue
		var origin := wall.at(s).origin
		s += _piece(_pen(chunks, Vector2(origin.x, origin.z)), wall, s, room, rng)
		left -= 1
		if left <= 0:
			left = rng.randi_range(2, 4)
			s += rng.randf_range(1.5, 4.5) * (1.6 if inward else 1.0)


## One piece in the `room` meters after `s`; returns the meters it took.
static func _piece(st: SurfaceTool, wall: Wall, s: float, room: float, rng: RandomNumberGenerator) -> float:
	var roll := rng.randf()
	if not wall.inward:
		if roll < 0.13 and room >= 2.5:
			var run := minf(room, rng.randf_range(2.5, 4.0))
			_duct(st, wall, s, s + run, rng)
			return run + 0.4
		if roll < 0.25:
			_chains(st, wall, s + 0.4, rng)
			return 1.1
		if roll < 0.34:
			_bottles(st, wall.at(s + 0.6), rng)
			return 1.4
		if roll < 0.43:
			_tools(st, wall.at(s + 0.5), wall.height, rng)
			return 1.2
		roll = rng.randf()
	var here := wall.at(s + 0.6)
	if roll < 0.2:
		_ingots(st, here, rng)
	elif roll < 0.4:
		_bricks(st, here, rng)
	elif roll < 0.57:
		_coal(st, here, rng)
	elif roll < 0.67:
		_pot(st, here, rng)
	elif roll < 0.8:
		_plates(st, here, minf(wall.height, 1.0), rng)
	else:
		_drift(st, here, rng)
		return 1.6
	return 1.45


# --- Pieces. Each stands at `here`: x along the wall, z out of it. --------------

static func _yaw(a: float) -> Basis:
	return Basis(Vector3.UP, a)


## Cast bars, stacked crosswise.
static func _ingots(st: SurfaceTool, here: Transform3D, rng: RandomNumberGenerator) -> void:
	var paint: Color = [DeltaLook.COPPER, DeltaLook.BRASS.darkened(0.12), DeltaLook.STEEL.lightened(0.1)][rng.randi() % 3]
	var at := here * Transform3D(_yaw(rng.randf_range(-0.12, 0.12)), Vector3(0.0, 0.0, 0.46))
	PrimeLook._box(st, at, Vector3(0.0, 0.03, 0.0), Vector3(1.05, 0.06, 0.74), DeltaLook.SOOT)
	var rows := rng.randi_range(2, 4)
	for r in rows:
		var across := r % 2 == 1
		var n := 5 if not across else 3
		for k in n:
			if r == rows - 1 and rng.randf() < 0.35:
				continue
			var c := paint.darkened(rng.randf_range(0.0, 0.22))
			var off := (k - (n - 1) * 0.5) * (0.2 if not across else 0.22)
			var size := Vector3(0.16, 0.12, 0.64) if not across else Vector3(0.94, 0.12, 0.17)
			PrimeLook._box(st, at, Vector3(off, 0.12 + 0.125 * r, 0.0) if not across else Vector3(0.0, 0.12 + 0.125 * r, off), size, c)


## Fire brick: a squared stack, or one that has come down.
static func _bricks(st: SurfaceTool, here: Transform3D, rng: RandomNumberGenerator) -> void:
	var size := Vector3(0.32, 0.13, 0.17)
	if rng.randf() < 0.5:
		for r in rng.randi_range(2, 4):
			for k in 3:
				for j in 2:
					if r > 1 and rng.randf() < 0.3:
						continue
					var at := Transform3D(_yaw(rng.randf_range(-0.06, 0.06)), Vector3((k - 1) * 0.35 + 0.08 * (r % 2), 0.065 + 0.135 * r, 0.2 + 0.2 * j))
					PrimeLook._box(st, here * at, Vector3.ZERO, size, BRICK.darkened(rng.randf_range(0.0, 0.3)))
	for k in rng.randi_range(4, 8):
		var far := rng.randf_range(0.16, 0.72)
		var tip := Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.35, 0.35)))
		var at := Transform3D(tip, Vector3(rng.randf_range(-0.7, 0.7), 0.07 + 0.12 * rng.randf() * (1.0 - far), far))
		PrimeLook._box(st, here * at, Vector3.ZERO, size, BRICK.darkened(rng.randf_range(0.0, 0.35)))


## A heap of coal against the wall, a few pieces still warm inside.
static func _coal(st: SurfaceTool, here: Transform3D, rng: RandomNumberGenerator) -> void:
	_mound(st, here * Transform3D(Basis(), Vector3(0.0, 0.0, 0.02)), 0.85, 0.78, 0.3, COAL.lightened(0.05), rng)
	var warm := rng.randf() < 0.5
	for k in rng.randi_range(16, 24):
		var x := rng.randf_range(-0.8, 0.8)
		var z := rng.randf_range(0.1, 0.74) * sqrt(1.0 - x * x)
		var y := 0.3 * maxf(1.0 - x * x - z * z / 0.7, 0.0)
		var r := rng.randf_range(0.06, 0.13)
		if warm and k % 6 == 0:
			_lump(st, here * Vector3(x * 0.5, y + 0.02, z * 0.7), r, Color(DeltaLook.SOOT, 0.55), rng)
		else:
			_lump(st, here * Vector3(x, y + r * 0.3, z), r, COAL.lerp(CLINKER, rng.randf() * 0.7), rng)


## A casting pot on its ring, its crust cooling, or one tipped empty.
static func _pot(st: SurfaceTool, here: Transform3D, rng: RandomNumberGenerator) -> void:
	var r := rng.randf_range(0.33, 0.4)
	var iron := DeltaLook.IRON.lightened(0.14)
	if rng.randf() < 0.6:
		var at := here * Transform3D(Basis(), Vector3(0.0, 0.0, r + 0.1))
		_turned(st, at, [[r * 0.9, 0.0], [r * 0.95, 0.07], [r * 0.72, 0.09], [r * 0.95, 0.3], [r, 0.5], [r * 1.06, 0.52], [r * 1.06, 0.58], [r * 0.84, 0.58], [r * 0.8, 0.5]], iron)
		_turned(st, at, [[r * 0.82, 0.5], [0.0, 0.52]], Color(DeltaLook.SOOT, 0.5))
		for e in [-1.0, 1.0]:
			PrimeLook._box(st, at, Vector3(e * r * 1.05, 0.4, 0.0), Vector3(0.12, 0.16, 0.14), DeltaLook.BRASS.darkened(0.3))
	else:
		var lying := Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)) * Basis(Vector3(0, 0, 1), PI * 0.5)
		var at := here * Transform3D(lying, Vector3(0.28, r * 0.84, r + 0.12)) * Transform3D(Basis().scaled(Vector3.ONE * 0.78), Vector3.ZERO)
		_turned(st, at, [[0.0, 0.0], [r * 0.7, 0.0], [r * 0.95, 0.3], [r, 0.56], [r * 1.06, 0.58], [r * 1.06, 0.66], [r * 0.84, 0.66], [r * 0.7, 0.2], [0.0, 0.15]], iron)
		_mound(st, here * Transform3D(Basis(), Vector3(-0.62, 0.0, 0.12)), 0.34, 0.5, 0.09, CLINKER, rng)


## Tall gas bottles strapped to the wall.
static func _bottles(st: SurfaceTool, here: Transform3D, rng: RandomNumberGenerator) -> void:
	var paints := [DeltaLook.BRASS.darkened(0.3), DeltaLook.STEEL, DeltaLook.BONE.darkened(0.25)]
	var n := rng.randi_range(2, 4)
	for k in n:
		var tall := rng.randf_range(0.95, 1.15)
		var c: Color = paints[rng.randi() % 3]
		var at := here * Transform3D(Basis(), Vector3((k - (n - 1) * 0.5) * 0.31, 0.0, 0.2))
		_turned(st, at, [[0.14, 0.0], [0.14, tall * 0.72], [0.145, tall * 0.72], [0.145, tall * 0.8], [0.12, tall * 0.87], [0.05, tall * 0.92], [0.05, tall], [0.0, tall]], c)
	PrimeLook._box(st, here, Vector3(0.0, 0.62, 0.345), Vector3(n * 0.31 + 0.04, 0.06, 0.03), DeltaLook.SOOT.lightened(0.1))


## Chains hung from the roof's edge, some with a hook, one coiled below.
static func _chains(st: SurfaceTool, wall: Wall, s: float, rng: RandomNumberGenerator) -> void:
	var iron := DeltaLook.STEEL.darkened(0.12)
	for k in rng.randi_range(2, 3):
		var here := wall.at(s + k * 0.32 - 0.3)
		var x := 0.0
		PrimeLook._box(st, here, Vector3(x, wall.height - 0.16, 0.06), Vector3(0.14, 0.12, 0.16), DeltaLook.IRON.lightened(0.1))
		var y := wall.height - 0.28
		var low := wall.height * rng.randf_range(0.12, 0.55)
		var i := 0
		while y > low:
			_link(st, here * Transform3D(_yaw(PI * 0.5 * (i % 2)), Vector3(x, y, 0.13)), iron)
			y -= 0.115
			i += 1
		if rng.randf() < 0.6:
			var pts := PackedVector3Array()
			for j in 6:
				var a := lerpf(-0.4, 3.6, j / 5.0)
				pts.append(here * Vector3(x + 0.07 - 0.075 * cos(a), y - 0.03 - 0.085 * sin(a), 0.13))
			PrimeProps.tube(st, pts, 0.022, DeltaLook.BRASS.darkened(0.2), 5)
	if rng.randf() < 0.5:
		var here := wall.at(s)
		for k in 14:
			var a := k * 0.62
			_link(st, here * Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.24 * cos(a), 0.03 + 0.004 * k, 0.4 + 0.24 * sin(a))) * Transform3D(Basis(Vector3(0, 0, 1), 0.0), Vector3.ZERO), iron)


## One chain link, 0.15 m tall, standing in its own x-y plane.
static func _link(st: SurfaceTool, at: Transform3D, c: Color) -> void:
	for e in [-1.0, 1.0]:
		PrimeLook._box(st, at, Vector3(e * 0.034, 0.0, 0.0), Vector3(0.022, 0.13, 0.024), c)
		PrimeLook._box(st, at, Vector3(0.0, e * 0.06, 0.0), Vector3(0.07, 0.022, 0.024), c.lightened(0.08))


## Rakes, bars and a shovel left leaning on the wall.
static func _tools(st: SurfaceTool, here: Transform3D, h: float, rng: RandomNumberGenerator) -> void:
	for k in rng.randi_range(2, 4):
		var x := -0.45 + 0.3 * k + rng.randf_range(-0.06, 0.06)
		var foot := here * Vector3(x + rng.randf_range(-0.12, 0.12), 0.03, 0.38)
		var top := here * Vector3(x, minf(h - 0.1, rng.randf_range(1.15, 1.45)), 0.06)
		PrimeProps.tube(st, PackedVector3Array([foot, top]), 0.026, WOOD if k % 2 == 0 else DeltaLook.STEEL.darkened(0.1), 5)
		var at := here * Transform3D(_yaw(rng.randf_range(-0.2, 0.2)), here.affine_inverse() * top)
		match rng.randi() % 3:
			0:  # A slag rake.
				PrimeLook._box(st, at, Vector3(0.0, 0.0, 0.03), Vector3(0.32, 0.1, 0.05), DeltaLook.STEEL.darkened(0.2))
			1:  # A shovel, blade up.
				PrimeLook._box(st, at, Vector3(0.0, 0.05, 0.02), Vector3(0.22, 0.28, 0.04), DeltaLook.STEEL)


## A square flue duct on the wall, banded at its joints, with a damper.
static func _duct(st: SurfaceTool, wall: Wall, s0: float, s1: float, rng: RandomNumberGenerator) -> void:
	var paint: Color = [RUSTED, DeltaLook.STEEL.darkened(0.15), DeltaLook.COPPER.darkened(0.25)][rng.randi() % 3]
	var y := wall.height * 0.44
	var n := maxi(3, roundi((s1 - s0) / 0.8))
	var each := (s1 - s0) / n
	for k in n:
		var at := wall.at(s0 + each * (k + 0.5))
		PrimeLook._box(st, at, Vector3(0.0, y, 0.15), Vector3(each + 0.05, 0.36, 0.3), paint.darkened(rng.randf_range(0.0, 0.14)))
		PrimeLook._box(st, wall.at(s0 + each * k), Vector3(0.0, y, 0.16), Vector3(0.09, 0.44, 0.36), DeltaLook.IRON.lightened(0.08))
		if k % 2 == 0:
			PrimeLook._box(st, at, Vector3(0.0, (y - 0.18) * 0.5, 0.1), Vector3(0.1, y - 0.18, 0.12), DeltaLook.SOOT)
	for s in [s0, s1]:
		PrimeLook._box(st, wall.at(s), Vector3(0.0, y, 0.09), Vector3(0.24, 0.5, 0.36), DeltaLook.IRON.lightened(0.12))
	# The damper: a lever on a round plate.
	var mid := wall.at(lerpf(s0, s1, 0.5)) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, y, 0.33))
	PrimeLook._drum(st, mid, 0.12, 0.06, DeltaLook.BRASS.darkened(0.15))


## Plates come off a housing: one leaning, one or two flat.
static func _plates(st: SurfaceTool, here: Transform3D, tall: float, rng: RandomNumberGenerator) -> void:
	for k in rng.randi_range(2, 3):
		var size := Vector3(rng.randf_range(0.5, 0.95), rng.randf_range(0.45, 0.7) * tall, 0.06)
		var c := [DeltaLook.COPING, RUSTED, DeltaLook.STEEL][rng.randi() % 3] as Color
		if k == 0:
			var lean := rng.randf_range(0.3, 0.5)
			var b := _yaw(rng.randf_range(-0.2, 0.2)) * Basis(Vector3.RIGHT, -lean)
			PrimeLook._box(st, here * Transform3D(b, Vector3(-0.15, cos(lean) * size.y * 0.5 + 0.02, sin(lean) * size.y * 0.5 + 0.08)), Vector3.ZERO, size, c.darkened(0.15))
		else:
			var flat := Vector3(size.x * 0.8, 0.05, 0.5)
			PrimeLook._box(st, here * Transform3D(_yaw(rng.randf_range(-0.25, 0.25)), Vector3(rng.randf_range(-0.2, 0.5), 0.03 + 0.055 * k, 0.5)), Vector3.ZERO, flat, c.darkened(rng.randf_range(0.1, 0.3)))
	for k in 3:
		_lump(st, here * Vector3(rng.randf_range(-0.6, 0.6), 0.03, rng.randf_range(0.3, 0.8)), rng.randf_range(0.05, 0.1), CLINKER, rng)


## Pale ash blown against the wall, with clinker in it.
static func _drift(st: SurfaceTool, here: Transform3D, rng: RandomNumberGenerator) -> void:
	_mound(st, here, rng.randf_range(0.8, 1.0), rng.randf_range(0.6, 0.82), rng.randf_range(0.18, 0.32), ASH.darkened(rng.randf_range(0.05, 0.25)), rng)
	for k in rng.randi_range(4, 8):
		_lump(st, here * Vector3(rng.randf_range(-0.8, 0.8), 0.04, rng.randf_range(0.3, 0.8)), rng.randf_range(0.05, 0.12), CLINKER.lerp(ASH, rng.randf() * 0.5), rng)


# --- Mesh pieces ----------------------------------------------------------------

## A soft heap against the wall: `wide` to each side, `deep` out, `tall`.
static func _mound(st: SurfaceTool, here: Transform3D, wide: float, deep: float, tall: float, c: Color, rng: RandomNumberGenerator) -> void:
	var rings := 4
	var sides := 10
	var bumps := PackedFloat32Array()
	for k in sides + 1:
		bumps.append(rng.randf_range(0.8, 1.0))
	var point := func(r: int, k: int) -> Vector3:
		var f := float(r) / rings
		var a := PI * k / sides
		var g := f * lerpf(1.0, bumps[k], f)
		return here * Vector3(cos(a) * wide * g, tall * (0.5 + 0.5 * cos(PI * f)) - 0.01, sin(a) * deep * g)
	for r in rings:
		for k in sides:
			var a: Vector3 = point.call(r, k)
			var b: Vector3 = point.call(r + 1, k)
			var d: Vector3 = point.call(r + 1, k + 1)
			var e: Vector3 = point.call(r, k + 1)
			PrimeLook._quad(st, a, b, d, e, Color(c.lerp(FLOOR, 0.85 * r / (rings - 1)), 0.0), Vector3.UP)


## A broken lump about `r` across its half width. `c`'s alpha is its heat.
static func _lump(st: SurfaceTool, at: Vector3, r: float, c: Color, rng: RandomNumberGenerator) -> void:
	var ball := PrimeLook._icosphere(0)
	var heat := c.a if c.a < 1.0 else 0.0
	var turn := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, 0.0))
	var pts := PackedVector3Array()
	for v: Vector3 in ball[0]:
		pts.append(at + turn * (v * rng.randf_range(0.75, 1.1)) * Vector3(r, r * 0.75, r))
	var faces: PackedInt32Array = ball[1]
	for i in range(0, faces.size(), 3):
		var mid := (pts[faces[i]] + pts[faces[i + 1]] + pts[faces[i + 2]]) / 3.0
		if mid.y < 0.0:
			continue
		PrimeLook._tri(st, pts[faces[i]], pts[faces[i + 1]], pts[faces[i + 2]], Color(c.darkened(rng.randf_range(0.0, 0.2)), heat), mid - at)


## A turned part round the local y axis: `prof` is [radius, height] from the
## foot out and over the top. `c`'s alpha below 1 is its heat.
static func _turned(st: SurfaceTool, at: Transform3D, prof: Array, c: Color) -> void:
	var n := 12
	var paint := Color(c, c.a if c.a < 1.0 else 0.0)
	for m in prof.size() - 1:
		var a: Array = prof[m]
		var b: Array = prof[m + 1]
		var out := Vector2(float(b[1]) - float(a[1]), float(a[0]) - float(b[0]))
		for k in n:
			var d := Vector3(cos(TAU * k / n), 0.0, sin(TAU * k / n))
			var e := Vector3(cos(TAU * (k + 1) / n), 0.0, sin(TAU * (k + 1) / n))
			var toward := at.basis * ((d + e).normalized() * out.x + Vector3.UP * out.y)
			PrimeLook._quad(st, at * (d * float(a[0]) + Vector3.UP * float(a[1])), at * (e * float(a[0]) + Vector3.UP * float(a[1])),
				at * (e * float(b[0]) + Vector3.UP * float(b[1])), at * (d * float(b[0]) + Vector3.UP * float(b[1])), paint, toward)
