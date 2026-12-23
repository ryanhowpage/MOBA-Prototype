class_name PrimeLandmarks
extends RefCounted
## Relay Prime's four jungle landmarks: one on the big rock in the middle of
## each jungle quarter, so players can tell the quarters apart at a glance and
## call them by name. Drill Yard (left), Dish Field (top), Tank Farm (right)
## and Cargo Deck (bottom); each has its name painted on its pad. The names
## live in the layout (MapLayout.quarter_names), and pings use them
## (core/pings.gd).
##
## Pure presentation. A landmark is part of its rock's own mesh (one draw
## call, PrimeShaders.SOLID, fogged like the rest of the block's top), stands
## well inside the rock's edge and stays low, so it never hides a unit.
## tests/prime_look_smoke.gd checks both.

## Radius of the round pad each landmark stands on, and how high it lies above
## the block's rim.
const PAD_R := 5.3
const PAD_Y := 0.34
## The rock stays down for this much further round the pad.
const PAD_CLEAR := 0.9

const PAD := Color("4B4F61")
const PAD_DARK := Color("383B4A")
const PAINT := Color("C9C3B4")
const AMBER := Color("F0A040")
const BONE := Color("B4AD9C")
const RUST := Color("7D5A3C")
const PLUM := Color("66547A")
const SLATE := Color("4D5C78")
const HOLE := Color("08080C")

static var _letters := {}


## Which quarter's landmark stands on block `poly` (0 left, 1 bottom, 2 right,
## 3 top, Terrain._quadrants' order), or -1.
static func quarter_on(layout: MapLayout, poly: PackedVector2Array) -> int:
	if layout.quarter_names.size() < 4:
		return -1
	var spots := Terrain._quadrants(layout.landmark_spot)
	for i in 4:
		if Geometry2D.is_point_in_polygon(spots[i], poly):
			return i
	return -1


## Draws quarter `q`'s landmark into `st`, on a block whose rim is `h` high.
static func build(st: SurfaceTool, layout: MapLayout, q: int, h: float) -> void:
	var spot: Vector2 = Terrain._quadrants(layout.landmark_spot)[q]
	# Local +z points down the screen, so every pad reads the same way up.
	var at := Transform3D(Basis(), Vector3(spot.x, h + PAD_Y, spot.y))
	_pad(st, at, h)
	match q:
		0: _drill_yard(st, at)
		1: _cargo_deck(st, at)
		2: _tank_farm(st, at)
		3: _dish_field(st, at)
	_sign(st, at * Transform3D(Basis(), Vector3(0, 0.02, 3.75)), layout.quarter_names[q])


## The pad: a round plate in two tones with a worn painted edge.
static func _pad(st: SurfaceTool, at: Transform3D, h: float) -> void:
	var n := 24
	for k in n:
		var a := _dir(k, n)
		var b := _dir(k + 1, n)
		var drop := Vector3(0, -PAD_Y - 0.05, 0)
		PrimeLook._quad(st, at * (a * PAD_R), at * (b * PAD_R), at * (b * (PAD_R + 0.12) + drop), at * (a * (PAD_R + 0.12) + drop),
			Color(PAD_DARK.darkened(0.3), 0.0), a + b)
		_band(st, at, a, b, 0.0, 2.2, PAD if k % 6 < 3 else PAD.lightened(0.05))
		_band(st, at, a, b, 2.2, 2.28, PAD_DARK)
		_band(st, at, a, b, 2.28, PAD_R - 0.45, PAD.darkened(0.08) if k % 4 < 2 else PAD)
		_band(st, at, a, b, PAD_R - 0.45, PAD_R, PrimeLook.CAP.lightened(0.1) if k % 2 == 0 else PAD_DARK)


## Left: a drill rig over a lit bore, with its spare bits and the rock it dug.
static func _drill_yard(st: SurfaceTool, at: Transform3D) -> void:
	var bore := at * Transform3D(Basis(), Vector3(0.0, 0.0, -0.9))
	_collar(st, bore, 1.0, 1.5, 0.28, PrimeLook.STEEL)
	for k in 16:
		_band(st, bore * Transform3D(Basis(), Vector3(0, 0.03, 0)), _dir(k, 16), _dir(k + 1, 16), 0.0, 0.84, HOLE)
		_band(st, bore * Transform3D(Basis(), Vector3(0, 0.04, 0)), _dir(k, 16), _dir(k + 1, 16), 0.84, 1.0, AMBER, 0.75)
	# Three legs up to the motor, and the drill hanging from it.
	var head := Vector3(0, 1.22, 0)
	for k in 3:
		var foot := Vector3.BACK.rotated(Vector3.UP, TAU * (k + 0.5) / 3.0) * 2.15
		_beam(st, bore, foot, head, 0.2, PrimeLook.OCHRE)
		PrimeLook._box(st, bore, foot + Vector3(0, 0.08, 0), Vector3(0.6, 0.16, 0.6), PrimeLook.STEEL_DARK)
	PrimeLook._box(st, bore, head + Vector3(0, 0.12, 0), Vector3(1.0, 0.5, 0.8), PrimeLook.OCHRE.lightened(0.12))
	PrimeLook._box(st, bore, head + Vector3(0, 0.36, 0), Vector3(0.5, 0.06, 0.5), PrimeLook.STEEL_DARK)
	PrimeLook._drum(st, bore * Transform3D(Basis(), Vector3(0, 0.55, 0)), 0.26, 1.0, PrimeLook.STEEL.lightened(0.2))
	# Spare bits on a rack.
	for k in 3:
		var bit := at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-3.5 + 0.62 * k, 0.42, 1.0))
		_cone(st, bit, 0.27, 1.25, PrimeLook.STEEL.lightened(0.15 if k % 2 == 0 else 0.0))
	PrimeLook._box(st, at, Vector3(-2.88, 0.1, 0.55), Vector3(2.0, 0.2, 0.22), PrimeLook.STEEL_DARK)
	PrimeLook._box(st, at, Vector3(-2.88, 0.1, 1.4), Vector3(2.0, 0.2, 0.22), PrimeLook.STEEL_DARK)
	# A belt carrying rock out of the bore to the heap.
	_beam(st, at, Vector3(1.1, 0.25, -0.4), Vector3(2.9, 0.75, 0.5), 0.5, PrimeLook.STEEL_DARK)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for r: Vector3 in [Vector3(3.45, 0.0, 0.9), Vector3(2.7, 0.0, 1.5), Vector3(3.7, 0.0, -0.1), Vector3(-3.0, 0.0, -2.4)]:
		PrimeLook._boulder(st, at * r, rng.randf_range(0.5, 0.75), rng, PrimeLook.ROCK_LIGHT)
	PrimeLook._crystals(st, at * Vector3(3.3, 0.35, 0.7), rng, 0.6)


## Top: receiver dishes all listening the same way.
static func _dish_field(st: SurfaceTool, at: Transform3D) -> void:
	_dish(st, at * Transform3D(Basis(), Vector3(-0.1, 0.0, -1.4)), 1.55)
	for p: Vector3 in [Vector3(-3.0, 0, 0.5), Vector3(2.9, 0, 0.4)]:
		_dish(st, at * Transform3D(Basis(), p), 1.15)
	for p: Vector3 in [Vector3(-3.0, 0, -2.5), Vector3(2.9, 0, -2.5)]:
		_dish(st, at * Transform3D(Basis(), p), 0.8)
	# The control hut, and a cable from it to every dish.
	PrimeLook._box(st, at, Vector3(0, 0.3, 1.6), Vector3(1.7, 0.6, 1.0), PrimeLook.CAP)
	PrimeLook._box(st, at, Vector3(0, 0.63, 1.6), Vector3(1.3, 0.08, 0.6), PrimeLook.STEEL_DARK)
	PrimeLook._box(st, at, Vector3(0, 0.34, 2.1), Vector3(1.2, 0.14, 0.06), PrimeLook.LIGHT, 0.7)
	for p: Vector3 in [Vector3(-0.1, 0.05, -1.0), Vector3(-2.6, 0.05, 0.9), Vector3(2.5, 0.05, 0.8)]:
		_beam(st, at, Vector3(signf(p.x) * 0.4, 0.05, 1.3), p, 0.12, PrimeLook.STEEL_DARK)


## Right: fuel tanks joined by pipes.
static func _tank_farm(st: SurfaceTool, at: Transform3D) -> void:
	var tanks := [Vector3(-2.35, 0, -2.0), Vector3(0.25, 0, -2.75), Vector3(2.75, 0, -1.6), Vector3(-3.0, 0, 0.9), Vector3(3.1, 0, 1.2)]
	var sizes := [1.2, 1.2, 1.2, 0.95, 0.95]
	for i in tanks.size():
		_tank(st, at * Transform3D(Basis(), tanks[i]), sizes[i], 1.05 if i < 3 else 0.7)
	# A manifold in the middle, with a pipe out to every tank.
	PrimeLook._box(st, at, Vector3(0, 0.22, 0.35), Vector3(1.5, 0.44, 0.9), PrimeLook.OCHRE)
	for x in [-0.4, 0.0, 0.4]:
		PrimeLook._drum(st, at * Transform3D(Basis(), Vector3(x, 0.5, 0.35)), 0.15, 0.24, PrimeLook.STEEL_DARK)
	for i in tanks.size():
		_beam(st, at, Vector3(0, 0.2, 0.3), tanks[i] + Vector3(0, 0.2, 0), 0.2, PrimeLook.STEEL.lightened(0.15))
	for x in [-1.0, 0.0, 1.0]:
		PrimeLook._drum(st, at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.36, 1.75)), 0.32, 1.3, BONE.darkened(0.12))


## Bottom: rows of containers under a gantry crane.
static func _cargo_deck(st: SurfaceTool, at: Transform3D) -> void:
	var size := Vector3(1.95, 0.72, 0.86)
	# [x, z, stacked, paint]
	for c in [[-3.0, -2.2, 1, RUST], [-3.0, -1.1, 0, SLATE], [-3.05, 1.3, 0, BONE], [-0.9, -3.4, 0, PLUM],
			[-0.8, -2.2, 0, BONE], [1.35, -3.3, 0, SLATE], [1.4, -2.2, 1, PrimeLook.OCHRE], [1.4, -1.1, 0, RUST],
			[3.3, 0.2, 0, PLUM], [3.1, 1.3, 1, SLATE], [1.0, 1.3, 0, BONE.darkened(0.2)]]:
		_container(st, at, Vector3(c[0], 0.0, c[1]), size, c[3])
		if c[2]:
			_container(st, at, Vector3(c[0] + 0.05, size.y, c[1]), size, (c[3] as Color).lightened(0.12))
	# The crane straddles the open bay in the middle.
	var y := 1.38
	for z in [-0.35, 0.65]:
		for x in [-2.0, 2.0]:
			_beam(st, at, Vector3(x, 0.0, z), Vector3(x, y, z), 0.18, PrimeLook.OCHRE)
	for x in [-2.0, 2.0]:
		_beam(st, at, Vector3(x, y, -0.6), Vector3(x, y, 0.9), 0.2, PrimeLook.OCHRE.lightened(0.1))
	_beam(st, at, Vector3(-2.2, y, 0.15), Vector3(2.2, y, 0.15), 0.3, PrimeLook.OCHRE.lightened(0.18))
	PrimeLook._box(st, at, Vector3(-0.5, y - 0.02, 0.15), Vector3(0.7, 0.36, 0.7), PrimeLook.STEEL_DARK)
	PrimeLook._box(st, at, Vector3(-0.5, y + 0.18, 0.15), Vector3(0.2, 0.06, 0.2), AMBER, 0.7)
	_beam(st, at, Vector3(-0.5, 0.5, 0.15), Vector3(-0.5, y, 0.15), 0.06, PrimeLook.STEEL_DARK)
	_container(st, at, Vector3(-0.5, 0.0, 0.15), size, RUST.lightened(0.08))


# --- Pieces -------------------------------------------------------------------

static func _dir(k: int, n: int) -> Vector3:
	return Vector3(cos(TAU * k / n), 0.0, sin(TAU * k / n))


## One flat slice of a ring, from r0 to r1 meters out, between two directions.
static func _band(st: SurfaceTool, at: Transform3D, a: Vector3, b: Vector3, r0: float, r1: float, c: Color, glow := 0.0) -> void:
	PrimeLook._quad(st, at * (a * r0), at * (b * r0), at * (b * r1), at * (a * r1), Color(c, glow), Vector3.UP)


## A thick raised ring from r0 to r1 meters out, `h` high.
static func _collar(st: SurfaceTool, at: Transform3D, r0: float, r1: float, h: float, c: Color) -> void:
	var n := 16
	var up := Vector3(0, h, 0)
	for k in n:
		var a := _dir(k, n)
		var b := _dir(k + 1, n)
		_band(st, at * Transform3D(Basis(), up), a, b, r0, r1 - 0.12, c.lightened(0.15) if k % 4 else PrimeLook.OCHRE)
		PrimeLook._quad(st, at * (a * (r1 - 0.12) + up), at * (b * (r1 - 0.12) + up), at * (b * r1), at * (a * r1), Color(c.darkened(0.2), 0.0), a + b)
		PrimeLook._quad(st, at * (a * r0 + up), at * (b * r0 + up), at * (b * r0), at * (a * r0), Color(c.darkened(0.5), 0.0), -(a + b))


## A square bar from `a` to `b` (local), `w` thick.
static func _beam(st: SurfaceTool, at: Transform3D, a: Vector3, b: Vector3, w: float, c: Color) -> void:
	var along := (b - a).normalized()
	var side := along.cross(Vector3.UP if absf(along.y) < 0.95 else Vector3.RIGHT).normalized()
	var up := side.cross(along)
	var bar := at * Transform3D(Basis(along, up, side), (a + b) * 0.5)
	PrimeLook._box(st, bar, Vector3.ZERO, Vector3(a.distance_to(b), w, w), c)


## A cone along local y, its tip up: a drill bit, banded by its thread.
static func _cone(st: SurfaceTool, at: Transform3D, r: float, h: float, c: Color) -> void:
	var n := 8
	var steps := 4
	for s in steps:
		var y0 := h * s / steps - h * 0.5
		var y1 := h * (s + 1) / steps - h * 0.5
		var r0 := r * (1.0 - float(s) / steps)
		var r1 := r * (1.0 - float(s + 1) / steps)
		for k in n:
			var a := _dir(k, n)
			var b := _dir(k + 1, n)
			PrimeLook._quad(st, at * (a * r0 + Vector3(0, y0, 0)), at * (b * r0 + Vector3(0, y0, 0)), at * (b * r1 + Vector3(0, y1, 0)), at * (a * r1 + Vector3(0, y1, 0)),
				Color(c.darkened(0.35 * (s % 2)), 0.0), at.basis * (a + b))


## A dish `r` meters across its half width on a turntable, looking up and
## away to the left.
static func _dish(st: SurfaceTool, at: Transform3D, r: float) -> void:
	PrimeLook._drum(st, at * Transform3D(Basis(), Vector3(0, 0.16, 0)), r * 0.42, 0.32, PrimeLook.STEEL_DARK)
	_beam(st, at, Vector3(0, 0.2, 0), Vector3(0, 0.24 + r * 0.25, 0), r * 0.22, PrimeLook.CAP)
	var face := at * Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, 0.32), Vector3(0, 0.2 + r * 0.25, 0))
	var n := 16
	var rings := [[0.0, 0.0], [0.4, 0.07], [0.75, 0.2], [1.0, 0.36]]
	for s in 3:
		for k in n:
			var a := _dir(k, n)
			var b := _dir(k + 1, n)
			var lo := Vector3(0, rings[s][1] * r, 0)
			var hi := Vector3(0, rings[s + 1][1] * r, 0)
			var r0: float = rings[s][0] * r
			var r1: float = rings[s + 1][0] * r
			var c := BONE.lightened(0.22 - 0.05 * s - (0.05 if k % 2 else 0.0))
			PrimeLook._quad(st, face * (a * r0 + lo), face * (b * r0 + lo), face * (b * r1 + hi), face * (a * r1 + hi), Color(c, 0.0), face.basis.y - face.basis * (a + b) * 0.2)
			PrimeLook._quad(st, face * (a * r0 + lo * 0.6), face * (b * r0 + lo * 0.6), face * (b * r1 + hi), face * (a * r1 + hi), Color(PrimeLook.STEEL_DARK, 0.0), face.basis * (a + b) - face.basis.y)
	for k in 3:
		_beam(st, face, _dir(k, 3) * r * 0.7 + Vector3(0, 0.18 * r, 0), Vector3(0, 0.62 * r, 0), 0.06, PrimeLook.STEEL_DARK)
	PrimeLook._box(st, face, Vector3(0, 0.62 * r, 0), Vector3.ONE * 0.2, PrimeLook.LIGHT, 0.7)


## An upright tank with a domed lid, a painted belt and a hatch.
static func _tank(st: SurfaceTool, at: Transform3D, r: float, h: float) -> void:
	var n := 16
	# [radius, height, paint] up the side, then over the dome.
	var rows := [[1.06, 0.0, PrimeLook.STEEL_DARK], [1.06, 0.12, PrimeLook.STEEL_DARK], [1.0, 0.12, BONE], [1.0, h * 0.45, BONE], [1.0, h * 0.45, PrimeLook.OCHRE],
		[1.0, h * 0.7, PrimeLook.OCHRE], [1.0, h * 0.7, BONE], [1.0, h, BONE], [0.82, h + 0.16, BONE.lightened(0.1)], [0.45, h + 0.27, BONE.lightened(0.16)], [0.0, h + 0.31, BONE.lightened(0.2)]]
	for i in rows.size() - 1:
		var lo: Array = rows[i]
		var hi: Array = rows[i + 1]
		for k in n:
			var a := _dir(k, n)
			var b := _dir(k + 1, n)
			var out := a + b + Vector3(0, 0.0 if lo[0] == hi[0] else 1.2, 0)
			var c: Color = hi[2]
			PrimeLook._quad(st, at * (a * r * lo[0] + Vector3(0, lo[1], 0)), at * (b * r * lo[0] + Vector3(0, lo[1], 0)),
				at * (b * r * hi[0] + Vector3(0, hi[1], 0)), at * (a * r * hi[0] + Vector3(0, hi[1], 0)), Color(c.darkened(0.06 if k % 4 == 0 else 0.0), 0.0), out)
	PrimeLook._drum(st, at * Transform3D(Basis(), Vector3(0, h + 0.34, 0)), r * 0.24, 0.14, PrimeLook.STEEL_DARK)


## A ribbed cargo container standing at `p` (its middle, on the ground).
static func _container(st: SurfaceTool, at: Transform3D, p: Vector3, size: Vector3, c: Color) -> void:
	PrimeLook._box(st, at, p + Vector3(0, size.y * 0.5, 0), size, c)
	for k in 5:
		var x := size.x * (-0.4 + 0.2 * k)
		PrimeLook._box(st, at, p + Vector3(x, size.y + 0.01, 0), Vector3(0.07, 0.05, size.z * 0.86), c.darkened(0.25))
	for x in [-0.5, 0.5]:
		PrimeLook._box(st, at, p + Vector3(size.x * x, size.y * 0.5, 0), Vector3(0.09, size.y + 0.04, size.z + 0.05), c.darkened(0.4))


## `text` painted flat on the pad, reading up the screen, centered on `at`.
static func _sign(st: SurfaceTool, at: Transform3D, text: String) -> void:
	for tri: PackedVector2Array in _letter_tris(text.to_upper()):
		PrimeLook._tri(st, at * Vector3(tri[0].x, 0, tri[0].y), at * Vector3(tri[1].x, 0, tri[1].y), at * Vector3(tri[2].x, 0, tri[2].y),
			Color(PAINT, 0.1), Vector3.UP)


## The letters as flat triangles (x across, y down the screen), kept for the
## next match.
static func _letter_tris(text: String) -> Array:
	if _letters.has(text):
		return _letters[text]
	var mesh := TextMesh.new()
	mesh.font = load("res://art/fonts/ChakraPetch-Bold.ttf")
	mesh.text = text
	mesh.font_size = 64
	mesh.pixel_size = 0.0135
	mesh.depth = 0.0
	mesh.curve_step = 6.0
	var out := []
	var arr := mesh.get_mesh_arrays()
	if arr.size() > Mesh.ARRAY_INDEX and arr[Mesh.ARRAY_VERTEX] != null:
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx = arr[Mesh.ARRAY_INDEX]
		var count: int = idx.size() if idx != null else v.size()
		for i in range(0, count, 3):
			var tri := PackedVector2Array()
			for k in 3:
				var p: Vector3 = v[idx[i + k]] if idx != null else v[i + k]
				tri.append(Vector2(p.x, -p.y))
			out.append(tri)
	_letters[text] = out
	return out
