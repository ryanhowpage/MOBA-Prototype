extends RefCounted
## Pieces shared by the effects of the Engines Flagships (Transcontinental,
## Forge God, Center Of The World, Hammer Of Stars, Mother Lode), on top of
## PropFx and StrandFx.

const FLAT := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
## The square signs on Rivet's hammer, on a grid of three by three. Made up:
## they stand for no writing, and all are closed and even on both sides.
const RUNES := [[[Vector2(0, 0), Vector2(0, 2), Vector2(2, 2), Vector2(2, 0)], [Vector2(1, 0), Vector2(1, 1)]],
	[[Vector2(0, 0), Vector2(0, 2), Vector2(2, 2), Vector2(2, 0), Vector2(0, 0)], [Vector2(1, 0.8), Vector2(1, 1.2)]],
	[[Vector2(0, 1), Vector2(0, 2), Vector2(2, 2), Vector2(2, 1), Vector2(0, 1)], [Vector2(1, 1), Vector2(1, 0)]],
	[[Vector2(0, 2), Vector2(0, 0), Vector2(2, 0), Vector2(2, 2)], [Vector2(1, 2), Vector2(1, 1)]],
	[[Vector2(0, 0), Vector2(0, 1), Vector2(2, 1), Vector2(2, 0), Vector2(0, 0)], [Vector2(1, 1), Vector2(1, 2)]]]


## When what a death leaves behind may start (seconds): the death moves end at
## 1.6 and the body fades at 1.75, so nothing covers the last beat.
const AFTER := 1.55


## The form a recipe is drawn for, 1 to 3.
static func form(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3)


## Rings of light that open to `r` along the deck, one behind another, as a
## struck anvil rings.
static func ring_out(root: Node3D, colors: Array, r: float, count := 2, life := 0.5, high := 0.2, delay := 0.0, wide := 0.24) -> void:
	var rings := []
	for i in count:
		rings.append([Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, high, 0)), delay + 0.08 * i, wide * (1.0 - 0.22 * i)])
	StrandFx.up(root, StrandFx.hoop(), colors, rings, life, {"swell": Vector2(0.15, 1.0), "taper": 0.0})


## Sparks struck off something: they fly out, fall and go.
static func sparks(root: Node3D, col: Color, at: Vector3, count: int, speed: float, way := Vector3.UP, spread := 70.0) -> void:
	AbilityFx.particles(root, {"tex": "spark", "col": col, "pos": at, "amount": count, "life": 0.55, "speed": speed, "dir": way, "spread": spread,
		"gravity": Vector3(0, -9, 0), "size": 0.10, "once": true})


## A crescent from above down to the target in front of `root` (+Z), for a
## blow. `deep` is how thick it is.
static func chop(root: Node3D, colors: Array, reach: float, life := 0.34, count := 1, side := 0.0) -> void:
	var on := Node3D.new()
	on.rotation = Vector3(0, 0, deg_to_rad(78.0))
	on.position.x = side
	root.add_child(on)
	var cuts := []
	reach *= 1.15
	for i in count:
		cuts.append([SlashFx.at(0.0, reach * (1.0 - 0.17 * i), 0.0, 0.0), 0.03 * i, -1.0])
	SlashFx.cut(on, colors, 2.0, cuts, life, {"body": 0.4, "sweep": 0.25})


## Square signs of light at `spots` ([Transform3D, delay], one unit wide,
## standing up facing +Z). `first` picks which sign the first one is.
static func runes(root: Node3D, colors: Array, spots: Array, life: float, width := 0.09, first := 0, look := {}) -> void:
	for k in RUNES.size():
		for line in RUNES[k].size():
			var pieces := []
			for i in spots.size():
				if (i + first) % RUNES.size() == k:
					pieces.append([spots[i][0], spots[i][1], width * 1.6])
			if pieces.is_empty():
				break
			var pts := []
			for p: Vector2 in RUNES[k][line]:
				pts.append((p - Vector2.ONE) * 0.5)
			StrandFx.up(root, StrandFx.sign_of("rune%d_%d" % [k, line], pts, false), colors, pieces, life, {"draw_time": 0.1, "taper": 0.0, "strength": 1.5}.merged(look, true))


## Spots for runes(): `count` lying on the deck in a ring `r` wide, read from
## the middle, lit one after another over `over` seconds.
static func rune_ring(count: int, r: float, size: float, delay := 0.0, over := 0.0, high := 0.07) -> Array:
	var out := []
	for i in count:
		var a := TAU * i / count
		out.append([Transform3D(Basis(Vector3.UP, a) * FLAT * Basis.from_scale(Vector3.ONE * size), Vector3(sin(a) * r, high, cos(a) * r)), delay + over * i / count])
	return out


## A heavy hammer one unit tall from the foot of its head, standing on it with
## the handle up. `trim` glows on its edges.
static func hammer(key: String, steel: String, trim: String, shaft: String) -> ArrayMesh:
	return PropFx.made("engine_hammer_" + key, func(st: SurfaceTool) -> void:
		var s := PropFx.paint(steel)
		var g := PropFx.paint(trim, 0.7)
		PropFx.box(st, Vector3(0, 0.21, 0), Vector3(0.62, 0.30, 0.34), s.darkened(0.35))
		for x: float in [-0.33, 0.33]:
			PropFx.box(st, Vector3(x, 0.21, 0), Vector3(0.10, 0.40, 0.43), s.lightened(0.12))
			PropFx.box(st, Vector3(x * 0.80, 0.21, 0), Vector3(0.035, 0.36, 0.39), g)
		PropFx.box(st, Vector3(0, 0.21, 0), Vector3(0.12, 0.37, 0.40), g)
		PropFx.box(st, Vector3(0, 0.65, 0), Vector3(0.075, 0.62, 0.075), PropFx.paint(shaft))
		PropFx.box(st, Vector3(0, 0.97, 0), Vector3(0.12, 0.07, 0.12), g))


## A hammer that comes down at `at` from `fall` meters up, rings, stands and
## goes. It leans back from the camera so it doesn't hide who is there.
static func strike(root: Node3D, mesh: Mesh, at: Vector3, size: float, fall: float, life: float, delay := 0.0, turn := 0.0) -> void:
	PropFx.play(root, mesh, 1, life + delay, at.length() + size + fall, func(_i: int, t: float) -> Transform3D:
		var on := t - delay
		if on <= 0.0:
			return PropFx.GONE
		var drop := clampf(on / 0.10, 0.0, 1.0)
		var bounce := 0.10 * size * absf(sin(maxf(on - 0.10, 0.0) * 14.0)) * exp(-maxf(on - 0.10, 0.0) * 9.0)
		var big := size * clampf((life - on) / 0.18, 0.001, 1.0)
		return Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -0.12) * Basis.from_scale(Vector3.ONE * big), at + Vector3(0, fall * (1.0 - drop * drop) + bounce, 0)), {"rough": 0.4, "metal": 0.4})


## Lines for FireRock.crack(): `n` running out from `r0` to `r1`, at uneven
## angles and of uneven length, so they never close into a wheel.
static func star(n: int, r0: float, r1: float, delay := 0.0) -> Array:
	var out := []
	for i in n:
		var a := TAU * (i + 0.9 * (RiseFx.odd(i * 3 + n) - 0.5)) / n + 0.4
		var way := Vector3(sin(a), 0, cos(a))
		out.append([way * r0 * (0.6 + 0.8 * RiseFx.odd(i * 5)), way * lerpf(r0, r1, 0.45 + 0.55 * RiseFx.odd(i * 7 + 1)), delay])
	return out


## OrbitFx's cut boulder painted `hex`, for PropFx (which draws bare meshes white).
static func boulder(kind: int, hex: String) -> ArrayMesh:
	return PropFx.made("engine_rock%d_%s" % [kind, hex], func(st: SurfaceTool) -> void:
		var points: PackedVector3Array = OrbitFx.rock(kind).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0, points.size(), 3):
			PropFx.face(st, [points[i], points[i + 1], points[i + 2]], PropFx.paint(hex).lightened(0.16 * RiseFx.odd(i))))
