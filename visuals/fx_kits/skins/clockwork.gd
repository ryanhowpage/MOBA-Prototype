extends RefCounted
## Brass, steel and gold for the skins that run on them (Bank Vault, Ghost
## Train, Clockwork Racer, Clockwork Swarm, War Beetle): painted solid pieces
## and the few ways they move, on top of PropFx. Every flat piece is about one
## unit across, stands in X and Y and faces +Z.

const GOLD := "F2BC4C"
const RICH := "FFD868"
const BRASS := "D09A3C"
const COPPER := "B4683A"
const STEEL := "B4BECC"
const PALE := "E4EAF2"
const DARK := "2A2630"
## Turned to lie flat on the deck.
const FLAT := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
const SHINE := {"rough": 0.32, "metal": 0.25, "glow": 1.8}


# ------------------------------------------------------------------ meshes

## A toothed wheel with spokes and a hub, `paint` its color.
static func cog(paint := GOLD, teeth := 10, spokes := 4) -> ArrayMesh:
	return PropFx.made("works_cog_%s_%d_%d" % [paint, teeth, spokes], func(st: SurfaceTool) -> void:
		var col := PropFx.paint(paint, 0.04)
		var edge := PropFx.paint(paint).darkened(0.35)
		var rim := PackedVector2Array()
		for i in teeth:
			for k: Array in [[0.0, 0.40], [0.26, 0.40], [0.36, 0.5], [0.70, 0.5], [0.80, 0.40]]:
				var a := TAU * (i + float(k[0])) / teeth
				rim.append(Vector2(cos(a), sin(a)) * float(k[1]))
		band(st, rim, 0.30, 0.10, col, edge)
		_spokes(st, spokes, 0.32, 0.075, 0.07, col)
		_hub(st, 0.11, 0.16, PropFx.paint(RICH, 0.1)))


## A plain wheel: a round rim, `spokes`, a hub, and knobs or a counterweight.
static func wheel(paint := GOLD, spokes := 5, knobs := false, weight := false) -> ArrayMesh:
	return PropFx.made("works_wheel_%s_%d_%s_%s" % [paint, spokes, knobs, weight], func(st: SurfaceTool) -> void:
		var col := PropFx.paint(paint, 0.05)
		band(st, PropFx.round_(0.5, 28), 0.42, 0.11, col, PropFx.paint(paint).darkened(0.3))
		_spokes(st, spokes, 0.62 if knobs else 0.45, 0.055, 0.07, col)
		if knobs:
			for i in spokes * 2:
				var a := PI * i / spokes
				PropFx.box(st, Vector3(cos(a), sin(a), 0) * 0.62, Vector3.ONE * 0.12, PropFx.paint(RICH, 0.1))
		if weight:
			var arc := PackedVector2Array()
			for i in 9:
				var a := -PI * 0.82 + PI * 0.64 * i / 8.0
				arc.append(Vector2(cos(a), sin(a)) * 0.44)
			PropFx.sheet(st, arc, 0.09, col)
		_hub(st, 0.13, 0.2, PropFx.paint(PALE, 0.05)))


## A flat ring from `inner` out to the outline `rim`, `thick` deep.
static func band(st: SurfaceTool, rim: PackedVector2Array, inner: float, thick: float, col: Color, edge: Color) -> void:
	var z := Vector3(0, 0, thick * 0.5)
	for i in rim.size():
		var p := rim[i]
		var q := rim[(i + 1) % rim.size()]
		var a := Vector3(p.x, p.y, 0)
		var b := Vector3(q.x, q.y, 0)
		var c := b.normalized() * inner
		var d := a.normalized() * inner
		PropFx.face(st, [a + z, d + z, c + z, b + z], col)
		PropFx.face(st, [a - z, b - z, c - z, d - z], col)
		PropFx.face(st, [a - z, a + z, b + z, b - z], edge)
		PropFx.face(st, [d + z, d - z, c - z, c + z], edge)


static func _spokes(st: SurfaceTool, count: int, r: float, wide: float, thick: float, col: Color) -> void:
	for i in count:
		var a := TAU * i / count
		var way := Vector3(cos(a), sin(a), 0)
		var side := Vector3(-way.y, way.x, 0) * wide * 0.5
		var z := Vector3(0, 0, thick * 0.5)
		var far := way * r
		PropFx.face(st, [side + z, -side + z, far - side + z, far + side + z], col)
		PropFx.face(st, [-side - z, side - z, far + side - z, far - side - z], col)
		PropFx.face(st, [side - z, side + z, far + side + z, far + side - z], col)
		PropFx.face(st, [-side + z, -side - z, far - side - z, far - side + z], col)


static func _hub(st: SurfaceTool, r: float, thick: float, col: Color) -> void:
	PropFx.sheet(st, PropFx.round_(r, 10), thick, col)


## A winding key: two loops on a stem that points down.
static func key(paint := STEEL) -> ArrayMesh:
	return PropFx.made("works_key_" + paint, func(st: SurfaceTool) -> void:
		var col := PropFx.paint(paint, 0.06)
		for s: float in [-1.0, 1.0]:
			var n := 14
			for i in n:
				var v := []
				for k: Array in [[i, 0.21], [i, 0.11], [i + 1, 0.11], [i + 1, 0.21]]:
					var a := TAU * float(k[0]) / n
					v.append(Vector3(0.21 * s + cos(a) * k[1], 0.26 + sin(a) * k[1] * 0.85, 0))
				_plate(st, v, 0.09, col)
		PropFx.box(st, Vector3(0, -0.10, 0), Vector3(0.10, 0.62, 0.10), col)
		PropFx.box(st, Vector3(0, -0.40, 0), Vector3(0.16, 0.10, 0.16), PropFx.paint(GOLD)))


static func _plate(st: SurfaceTool, v: Array, thick: float, col: Color) -> void:
	var z := Vector3(0, 0, thick * 0.5)
	PropFx.face(st, [v[0] + z, v[1] + z, v[2] + z, v[3] + z], col)
	PropFx.face(st, [v[3] - z, v[2] - z, v[1] - z, v[0] - z], col)
	PropFx.face(st, [v[0] - z, v[0] + z, v[3] + z, v[3] - z], col)
	PropFx.face(st, [v[1] + z, v[1] - z, v[2] - z, v[2] + z], col)


## A coil spring one unit tall standing on its foot, `r` wide.
static func spring(paint := STEEL, turns := 5.0, r := 0.22) -> ArrayMesh:
	return PropFx.made("works_spring_%s_%s" % [paint, turns], func(st: SurfaceTool) -> void:
		var col := PropFx.paint(paint, 0.05)
		var n := int(turns * 10)
		var ring := func(i: int) -> Array:
			var a := TAU * turns * i / n
			var out := Vector3(cos(a), 0, sin(a))
			var mid := out * r + Vector3.UP * float(i) / n
			var up := Vector3.UP * 0.035
			return [mid + out * 0.035, mid + up, mid - out * 0.035, mid - up]
		for i in n:
			var a: Array = ring.call(i)
			var b: Array = ring.call(i + 1)
			for k in 4:
				PropFx.face(st, [a[k], b[k], b[(k + 1) % 4], a[(k + 1) % 4]], col))


## A gold coin with a raised rim.
static func coin() -> ArrayMesh:
	return PropFx.made("works_coin", func(st: SurfaceTool) -> void:
		var col := PropFx.paint(RICH, 0.12)
		band(st, PropFx.round_(0.5, 14), 0.36, 0.17, col, PropFx.paint(BRASS))
		PropFx.sheet(st, PropFx.round_(0.37, 14), 0.09, PropFx.paint(GOLD, 0.05)))


## A bar of gold.
static func bar() -> ArrayMesh:
	return PropFx.made("works_bar", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3.ZERO, Vector3(0.46, 0.3, 1.0), PropFx.paint(RICH, 0.1), 0.74))


## A bank note, no country's money.
static func note() -> ArrayMesh:
	return PropFx.made("works_note", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3.ZERO, Vector3(1.0, 0.03, 0.5), PropFx.paint("E9DFC2", 0.08))
		PropFx.box(st, Vector3(0, 0.0, 0), Vector3(0.8, 0.05, 0.34), PropFx.paint("B9A06A"))
		PropFx.box(st, Vector3(0, 0.0, 0), Vector3(0.2, 0.07, 0.24), PropFx.paint("E9DFC2", 0.08)))


# ----------------------------------------------------------------- motions

## Wheels that swell up, turn and go. `rows` are [Transform3D of the middle
## (its scale is the size), turns a second, delay].
static func spin(root: Node3D, mesh: Mesh, rows: Array, life: float, reach := 3.0) -> void:
	PropFx.play(root, mesh, rows.size(), life, reach, func(i: int, t: float) -> Transform3D:
		var row: Array = rows[i]
		var on := t - float(row[2])
		var s := PropFx.pop(on, life - float(row[2]), 0.14, 0.18)
		if s <= 0.0:
			return PropFx.GONE
		return row[0] * Transform3D(Basis(Vector3.BACK, TAU * float(row[1]) * on) * Basis.from_scale(Vector3.ONE * s), Vector3.ZERO), SHINE)


## Pieces thrown up that tumble down to the deck (PropFx.thrown).
static func toss(root: Node3D, mesh: Mesh, count: int, at: Vector3, out: float, up: float, size: float, life := 0.8) -> void:
	PropFx.play(root, mesh, count, life, out + 2.5, func(i: int, t: float) -> Transform3D:
		return PropFx.thrown(i, count, t, at, out, up, size, life), SHINE)


## Pieces that keep leaping out of `spots` (Vector3s) for `last` seconds, from
## `wait` on, `each` at a spot.
static func fountain(root: Node3D, mesh: Mesh, spots: Array, each: int, wait: float, last: float, up: float, size: float) -> void:
	var beat := 0.95
	PropFx.play(root, mesh, spots.size() * each, wait + last, 6.0, func(i: int, t: float) -> Transform3D:
		var on := t - wait - beat * fposmod(i * 0.618, 1.0)
		if on < 0.0:
			return PropFx.GONE
		var lap := int(on / beat)
		if wait + last - t < beat - fposmod(on, beat):
			return PropFx.GONE
		var n := i * 7 + lap * 13
		return PropFx.thrown(n, 17, fposmod(on, beat), spots[i % spots.size()], 0.9, up, size, beat), SHINE)


## Pieces circling `r` out, `high` up, for `life` seconds.
static func orbit(root: Node3D, mesh: Mesh, count: int, r: float, high: float, size: float, laps: float, life: float, tilt := 0.0, delay := 0.0) -> void:
	PropFx.play(root, mesh, count, life, r + size + 1.0, func(i: int, t: float) -> Transform3D:
		var s := PropFx.pop(t - delay - 0.02 * i, life - delay - 0.02 * i, 0.16, 0.22)
		if s <= 0.0:
			return PropFx.GONE
		var a := TAU * (float(i) / count + laps * t)
		var out := Vector3(cos(a), 0, sin(a))
		return Transform3D(Basis(Vector3.UP, -a + PI / 2.0) * Basis(Vector3.BACK, TAU * t * 1.4 * (1 if i % 2 else -1)) * Basis.from_scale(Vector3.ONE * size * s),
			out * r + Vector3.UP * (high + tilt * sin(a + 1.0))), SHINE)


## Bright flecks struck off metal.
static func sparks(root: Node3D, at: Vector3, way: Vector3, count := 12, speed := 4.0, col := Color(1.9, 1.35, 0.55)) -> void:
	AbilityFx.particles(root, {"tex": "spark", "col": col, "pos": at, "amount": count, "life": 0.45, "speed": speed, "dir": way,
		"spread": 50.0, "gravity": Vector3(0, -9, 0), "size": 0.08, "once": true, "explosive": 0.9})


## Runs `f` after `secs` in the colors of `skin`.
static func later(root: Node3D, secs: float, skin: String, f: Callable) -> void:
	MomentKit.later(root, secs, func() -> void:
		SkinKit.painting = SkinKit.of(skin)
		f.call()
		SkinKit.painting = null)
