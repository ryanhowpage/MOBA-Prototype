class_name FireRock
extends RefCounted
## Pieces shared by the effects of the Fire And Rock skins (Lava Panther, Bell
## Founder, Drill Dragon, War Rhino, Chimney Ghost): cracks in the deck with
## lava in them, claws of light, glass splinters, bells, drills, cut stone and
## soot. Every orange here stays clear of team red.

## Ragged edge, body and heart of lava and its fire.
const LAVA := ["D9720C", "FFA436", "FFF1C4"]
const EMBER := Color("FFA436")
## Black glass, and where the light catches its edge.
const GLASS := Color("1D1926")
const GLASS_LIT := Color("7E769C")
const SOOT := [Color("1B181E"), Color("6C6670")]
const DUST := [Color("5E5547"), Color("CDBFA4")]
const STONES := ["8A8478", "A8A192", "C0B8A6"]

## Seconds after death when these bodies have settled, just before they hide
## (ChampionModel.DEATH_TIME is 1.6). What is left of them appears then.
const SETTLED := 1.5

static var _cracks := {}


# ------------------------------------------------------------- lava and glass

## A jagged line one unit long down +Z, `seed` picks which.
static func _jag(seed: int) -> ArrayMesh:
	if not _cracks.has(seed):
		var pts := []
		for i in 9:
			var u := i / 8.0
			pts.append(Vector3((RiseFx.odd(seed * 17 + i * 5) - 0.5) * 0.24 * (1.0 if i % 8 != 0 else 0.0), 0, u))
		_cracks[seed] = StrandFx.strip(pts)
	return _cracks[seed]


## Cracks with lava in them, each [from, to, delay], opening from one end.
static func crack(root: Node3D, lines: Array, life: float, width := 0.16, colors := LAVA) -> void:
	for k in 3:
		var pieces := []
		for i in lines.size():
			if i % 3 != k:
				continue
			var from: Vector3 = lines[i][0]
			var way: Vector3 = lines[i][1] - from
			var far := maxf(way.length(), 0.01)
			var turn := Basis(Vector3.UP, atan2(way.x, way.z))
			pieces.append([Transform3D(turn * Basis.from_scale(Vector3(far * 0.8, 1, far)), from + Vector3(0, 0.05, 0)), lines[i][2], width])
		if not pieces.is_empty():
			StrandFx.up(root, _jag(k), colors, pieces, life, {"draw_time": 0.12, "taper": 0.7})


## Lines for crack(): `n` running out from `r0` to `r1`.
static func star(n: int, r0: float, r1: float, delay := 0.0, turn := 0.0) -> Array:
	var out := []
	for i in n:
		var a := TAU * (i + 0.35 * RiseFx.odd(i * 3)) / n + turn
		var way := Vector3(sin(a), 0, cos(a))
		out.append([way * r0, way * lerpf(r0, r1, 0.7 + 0.3 * RiseFx.odd(i * 7)), delay])
	return out


## Splinters of black glass standing up, their feet still hot.
static func glass(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, RiseFx.crystal(), GLASS, GLASS_LIT, pieces, life, 0.12)
	var hot := []
	for p: Array in pieces:
		var t: Transform3D = p[0]
		hot.append([Transform3D(t.basis * Basis.from_scale(Vector3(1.25, 0.22, 1.25)), t.origin), p[1]])
	RiseFx.up(root, RiseFx.crystal(), Color(LAVA[0]), Color(LAVA[1]), hot, life, 2.2)


static func glass_bits(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	TossFx.fling(root, RiseFx.crystal(), GLASS, GLASS_LIT, count, at, {"size": 0.17, "out": 3.2, "up": 3.6, "life": 0.8, "heat": 0.1, "metal": 0.5, "rough": 0.12}.merged(opts, true))


## `count` claws of a paw drawn through the air side by side in front of
## `root` (+Z), reaching `r` and sweeping `wide` radians.
static func rake(root: Node3D, r: float, wide: float, count: int, life: float, way := 1.0, high := 0.95, gap := 0.13) -> void:
	var cuts := []
	for i in count:
		cuts.append([SlashFx.at(high + 0.07 * i, r * (1.0 - gap * i), -0.05 * way * i, 0.10 * way), 0.025 * i, way])
	SlashFx.cut(root, LAVA, wide, cuts, life, {"body": 0.15})


static func embers(root: Node3D, count: int, r: float, at := Vector3(0, 0.3, 0), opts := {}) -> void:
	AbilityFx.particles(root, {"tex": "spark", "col": Color(1.9, 1.15, 0.4), "size": 0.09, "amount": count, "life": 0.9, "ring": [r * 0.3, r],
		"dir": Vector3.UP, "spread": 40.0, "speed": 3.0, "gravity": Vector3(0, -2.0, 0), "pos": at, "once": true}.merged(opts, true))


static func soot(root: Node3D, puffs: Array, life := 0.9, thick := 0.6, glow := 0.0) -> void:
	PuffFx.burst(root, SOOT[0], SOOT[1], puffs, life, thick, {"glow": glow})


static func dust(root: Node3D, puffs: Array, life := 0.8, thick := 0.5) -> void:
	PuffFx.burst(root, DUST[0], DUST[1], puffs, life, thick)


# ------------------------------------------------------------- bells

## A bell one unit tall and one across its lip, hung from the origin, with lit
## windows round it.
static func bell() -> ArrayMesh:
	return PropFx.made("fr_bell", func(st: SurfaceTool) -> void:
		var b := PropFx.paint("DDA04A")
		var hi := PropFx.paint("FFE09A", 0.12)
		PropFx.lathe(st, [[0.36, -0.94, PropFx.paint("7A4A20")], [0.47, -0.99, b], [0.5, -0.96, hi], [0.44, -0.86, b], [0.36, -0.68, hi], [0.355, -0.64, b],
			[0.3, -0.4, b], [0.27, -0.2, hi], [0.262, -0.17, b], [0.18, -0.06, b], [0.0, -0.02, b]], 18)
		for i in 6:
			var a := TAU * (i + 0.5) / 6.0
			PropFx.box(st, Vector3(sin(a) * 0.305, -0.42, cos(a) * 0.305), Vector3(0.09, 0.17, 0.09), PropFx.paint("FFB84A", 1.0))
		PropFx.lathe(st, [[0.0, -1.1, hi], [0.09, -1.06, hi], [0.1, -0.98, hi], [0.0, -0.9, hi]], 8)
		PropFx.lathe(st, [[0.05, 0.1, hi], [0.09, 0.05, hi], [0.05, 0.0, hi], [0.02, 0.05, hi], [0.05, 0.1, hi]], 8))


## One half of a bell cracked down the middle, lying on its side of X.
static func half_bell() -> ArrayMesh:
	return PropFx.made("fr_half_bell", func(st: SurfaceTool) -> void:
		var b := PropFx.paint("DDA04A")
		var dark := PropFx.paint("7A4A20")
		var hot := PropFx.paint("FFB84A", 0.9)
		PropFx.lathe(st, [[0.5, -0.98, b], [0.44, -0.86, b], [0.355, -0.64, b], [0.3, -0.4, b], [0.26, -0.17, b], [0.0, -0.02, b]], 12, 0.0, PI)
		PropFx.lathe(st, [[0.0, -0.08, dark], [0.2, -0.2, dark], [0.25, -0.4, dark], [0.3, -0.64, dark], [0.44, -0.98, dark], [0.5, -0.98, dark]], 12, 0.0, PI)
		for s: float in [1.0, -1.0]:
			for k in 4:
				PropFx.box(st, Vector3((0.23 + 0.075 * k) * s, -0.17 - 0.22 * k, 0.01), Vector3(0.05, 0.24, 0.04), hot))


## Rings of sound rolling out along the deck, one behind another.
static func chime(root: Node3D, r: float, count := 3, life := 0.6, high := 0.3, delay := 0.0) -> void:
	var rings := []
	for i in count:
		rings.append([Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, high, 0)), delay + 0.09 * i, 0.26 - 0.06 * i])
	StrandFx.up(root, StrandFx.hoop(), BRONZE, rings, life, {"swell": Vector2(0.15, 1.0), "taper": 0.0})


const BRONZE := ["B87414", "FFC858", "FFF6DC"]


## `count` bells that appear in a ring `r` wide at `high`, swing in turn and go.
static func bells(root: Node3D, count: int, r: float, high: float, size: float, life: float, swing := 0.5) -> void:
	PropFx.play(root, bell(), count, life, r + size, func(i: int, t: float) -> Transform3D:
		var a := TAU * (i + 0.5) / count
		var way := Vector3(sin(a), 0, cos(a))
		var at := t - 0.03 * i
		var tilt := Basis(way.cross(Vector3.UP), swing * sin(at * 13.0) * exp(-at * 2.2))
		return Transform3D(Basis(Vector3.UP, a) * tilt * Basis.from_scale(Vector3.ONE * size * PropFx.pop(at, life - 0.05 * count)), way * r + Vector3(0, high, 0)),
		{"glow": 1.5, "rough": 0.3, "metal": 0.7})


# ------------------------------------------------------------- drills and stone

## A drill one unit long up +Y and one across its collar, with a hot thread.
static func drill() -> ArrayMesh:
	return PropFx.made("fr_drill", func(st: SurfaceTool) -> void:
		var steel := PropFx.paint("AEB6C6")
		var dark := PropFx.paint("4C5262")
		var hot := PropFx.paint("FFB040", 1.0)
		PropFx.lathe(st, [[0.0, -0.08, dark], [0.5, -0.08, hot], [0.54, 0.0, hot], [0.42, 0.04, dark], [0.3, 0.05, dark]], 14)
		var turns := 3.2
		var steps := 46
		for i in steps:
			var ring := []
			for e in 2:
				var u := float(i + e) / steps
				var a := u * TAU * turns
				var r := 0.4 * (1.0 - u)
				var way := Vector3(cos(a), 0, sin(a))
				ring.append([Vector3(0, u * 0.98, 0) + way * r * 0.55, Vector3(0, u * 0.98 + 0.03, 0) + way * (r + 0.03), Vector3(0, minf(u * 0.98 + 0.12, 1.0), 0) + way * r * 0.6])
			PropFx.face(st, [ring[0][0], ring[1][0], ring[1][1], ring[0][1]], dark)
			PropFx.face(st, [ring[0][1], ring[1][1], ring[1][2], ring[0][2]], steel)
		PropFx.lathe(st, [[0.27, 0.0, dark], [0.0, 1.0, dark]], 10))


## A drill `size` long turning on the way it points: +Z of the node returned.
static func boring(root: Node3D, size: Vector2, rate := 16.0) -> Node3D:
	var hub := Node3D.new()
	root.add_child(hub)
	var tip := Basis(Vector3.RIGHT, PI / 2.0)
	PropFx.play(hub, drill(), 1, 60.0, size.y, func(_i: int, t: float) -> Transform3D:
		return Transform3D(tip * Basis(Vector3.UP, -t * rate) * Basis.from_scale(Vector3(size.x, size.y, size.x)), Vector3.ZERO), {"rough": 0.3, "metal": 0.5})
	return hub


## A block of cut stone one unit wide, chipped at two corners.
static func stone(kind := 0) -> ArrayMesh:
	return PropFx.made("fr_stone%d" % kind, func(st: SurfaceTool) -> void:
		var c := PropFx.paint(STONES[kind % 3])
		PropFx.box(st, Vector3.ZERO, Vector3(1.0, 0.56, 0.6), c, 0.94)
		PropFx.box(st, Vector3(0, 0.29, 0), Vector3(0.9, 0.05, 0.52), PropFx.paint("D6CFBE"), 0.96)
		PropFx.box(st, Vector3(0.34, -0.1, 0.24), Vector3(0.24, 0.24, 0.2), PropFx.paint("6E685C")))


## Stones thrown off a broken wall.
static func masonry(root: Node3D, count: int, at: Vector3, out: float, up: float, size: float, life := 1.1, ring := 0.0) -> void:
	for k in 3:
		var n := count / 3 + (1 if k < count % 3 else 0)
		if n > 0:
			PropFx.play(root, stone(k), n, life, out * life + 1.0, func(i: int, t: float) -> Transform3D:
				var pose := PropFx.thrown(i * 3 + k, count, t, at, out, up, size, life)
				if ring > 0.0:
					# Already spread out when they are first seen.
					var way := PropFx.thrown(i * 3 + k, count, 0.05, Vector3.ZERO, 1.0, 0.0, 1.0, life).origin
					pose.origin += Vector3(way.x, 0, way.z).normalized() * ring
				return pose, {"rough": 0.9})


## Stones standing at `spots` ([Transform3D, delay]) for `life` seconds. Each
## drops in from `fall` meters up, or grows when that is 0.
static func laid(root: Node3D, spots: Array, life: float, fall := 0.0) -> void:
	for k in 3:
		var mine := []
		for i in spots.size():
			if (i * 7 + i / 5) % 3 == k:
				mine.append(spots[i])
		if mine.is_empty():
			continue
		PropFx.play(root, stone(k), mine.size(), life, 6.0, func(i: int, t: float) -> Transform3D:
			var on: Transform3D = mine[i][0]
			var at: float = t - mine[i][1]
			var big := PropFx.pop(at, life - mine[i][1], 0.1, 0.2)
			var high := fall * pow(maxf(1.0 - at / 0.16, 0.0), 2.0) if fall > 0.0 and at < 0.16 else 0.0
			return Transform3D(on.basis.scaled_local(Vector3.ONE * maxf(big, 0.001)), on.origin + Vector3(0, high, 0)), {"rough": 0.9})


## Spots for laid(): a round of wall `r` wide, `courses` high, open toward the
## camera above the first course, with every second stone of the top left out.
static func rampart(r: float, count: int, courses: int, size: Vector3, delay := 0.0) -> Array:
	var out := []
	for j in courses + 1:
		for i in count:
			var a := TAU * (i + 0.5 * (j % 2)) / count
			var way := Vector3(sin(a), 0, cos(a))
			if (j > 0 and way.z > 0.35) or (j == courses and i % 2 == 0):
				continue
			out.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(size), way * r + Vector3(0, size.y * 0.56 * (j + 0.5), 0)), delay + 0.05 * j + 0.004 * i])
	return out


## Broken deck in tawny stone, `pieces` as RiseFx.ring() gives them.
static func crags(root: Node3D, pieces: Array, life: float, hot := true) -> void:
	RiseFx.up(root, RiseFx.crag(), Color("6A4C32"), Color("E8C48A"), pieces, life, 0.1)
	if hot:
		var feet := []
		for p: Array in pieces:
			var t: Transform3D = p[0]
			feet.append([Transform3D(t.basis * Basis.from_scale(Vector3(1.15, 0.2, 1.15)), t.origin), p[1]])
		RiseFx.up(root, RiseFx.crag(), Color(LAVA[0]), Color(LAVA[1]), feet, life, 2.0)


## The model of the Voyager dying under `root` (see VoyagerMoments.death), or
## null when only the effect is played.
static func body_of(root: Node3D) -> Node3D:
	for n in root.get_children():
		if n is VoyagerMoments.BodyWatch and is_instance_valid(n.c):
			return n.c.model
	return null


## A node under `root` that stays on `part` of a model for `secs`.
static func riding(root: Node3D, part: Node3D, secs: float) -> Node3D:
	var hub := Node3D.new()
	root.add_child(hub)
	hub.global_transform = part.global_transform
	hub.create_tween().tween_method(func(_t: float) -> void:
		if is_instance_valid(part) and part.is_inside_tree():
			hub.global_transform = part.global_transform, 0.0, 1.0, secs)
	return hub
