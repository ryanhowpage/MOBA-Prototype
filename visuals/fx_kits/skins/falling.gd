extends RefCounted
## Shared pieces for Infall's skins: a nautilus drawn chamber by chamber,
## pearls and feelers, striped hoops and confetti, and stars pulled out to
## threads. Painted pieces are PropFx meshes, light is StrandFx lines.

## How fast the shell's line winds in: each turn is `COIL` of the last.
const COIL := 0.36
const CHAMBERS := 9

static var _lines := {}


# ---------------------------------------------------------------- the shell

## How far out the shell's line is after `phi` radians, from 1.
static func _coil(phi: float) -> float:
	return pow(COIL, phi / TAU)


## The shell's line, two and a half turns, lying on the deck one unit out.
static func shell() -> ArrayMesh:
	if not _lines.has("shell"):
		var pts := []
		for i in 91:
			var phi := i / 90.0 * TAU * 2.5
			pts.append(Vector3(sin(phi), 0, cos(phi)) * _coil(phi))
		_lines["shell"] = StrandFx.strip(pts)
	return _lines["shell"]


## The wall between two chambers, bowed as they are in the real one.
static func wall() -> ArrayMesh:
	if not _lines.has("wall"):
		var pts := []
		for i in 9:
			var k := i / 8.0
			var a := 0.34 * sin(PI * k)
			pts.append(Vector3(sin(a), 0, cos(a)) * lerpf(1.0, COIL, k))
		_lines["wall"] = StrandFx.strip(pts)
	return _lines["wall"]


## Draws the shell `r` wide at `at` and shuts its chambers one after another
## over `secs`. `turn` is where its mouth is.
static func draw_shell(root: Node3D, at: Transform3D, r: float, colors: Array, life: float, secs: float, width := 0.14, turn := 0.0) -> void:
	# It winds in to one side, so it is moved over to sit in the middle.
	var lie := at * Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3.ONE * r * 1.18), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(-0.155, 0, -0.2))
	StrandFx.up(root, shell(), colors, [[lie, 0.0, width]], life, {"draw_time": secs, "taper": 0.0})
	var walls := []
	for i in CHAMBERS + 5:
		var phi := TAU * i / CHAMBERS
		walls.append([lie * Transform3D(Basis(Vector3.UP, phi) * Basis.from_scale(Vector3.ONE * _coil(phi)), Vector3.ZERO), secs * (0.1 + 0.9 * i / (CHAMBERS + 5.0)), width * lerpf(0.75, 0.4, i / 14.0)])
	StrandFx.up(root, wall(), colors, walls, life - secs * 0.5, {"draw_time": 0.06, "taper": 0.0})


## Turns something that lies on the deck up to face the camera.
static func upright(pos: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.75), pos)


## A pearl half a meter across.
static func pearl() -> ArrayMesh:
	return PropFx.made("falling_pearl", func(st: SurfaceTool) -> void:
		var rows := []
		for i in 7:
			var a := PI * i / 6.0
			rows.append([sin(a) * 0.25, -cos(a) * 0.25, PropFx.paint("D8C6B4" if i < 3 else "F6EEE2", 0.12 + 0.05 * i)])
		PropFx.lathe(st, rows, 10))


## A soft feeler one unit long along +Z, that lifts and curls at its tip.
static func feeler() -> ArrayMesh:
	if not _lines.has("feeler"):
		var pts := []
		for i in 25:
			var k := i / 24.0
			var curl := maxf(k - 0.72, 0.0) / 0.28
			pts.append(Vector3(0.07 * sin(k * 7.0) * (1.0 - curl) + 0.05 * sin(curl * 4.4), 0.10 * sin(PI * k) + 0.05 * (1.0 - cos(curl * 4.4)), k * (1.0 - 0.10 * curl)))
		_lines["feeler"] = StrandFx.strip(pts)
	return _lines["feeler"]


# ---------------------------------------------------------------- the hoops

## A striped hoop one unit in radius lying on the deck, `thick` across.
static func hoop(thick: float, stripes := ["7A42D8", "FFA53A", "FFF1D6"]) -> ArrayMesh:
	return PropFx.made("falling_hoop_%.3f_%s" % [thick, stripes[0]], func(st: SurfaceTool) -> void:
		const N := 48
		const M := 6
		for i in N:
			var col := PropFx.paint(stripes[(i / 2) % stripes.size()], 0.55)
			for j in M:
				var q := []
				for c: Vector2i in [Vector2i(i, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1), Vector2i(i + 1, j)]:
					# The stripes run aslant round the tube.
					var a := TAU * (c.x + 0.33 * c.y) / N
					var b := TAU * c.y / M
					q.append(Vector3(sin(a), 0, cos(a)) * (1.0 + cos(b) * thick * 0.5) + Vector3.UP * sin(b) * thick * 0.5)
				PropFx.face(st, q, col))


const PAPER := ["8F5BE8", "FFA53A", "FFF1D6"]


static func _paper(col: String) -> ArrayMesh:
	return PropFx.made("falling_paper_" + col, func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.5, -0.3), Vector2(0.5, -0.3), Vector2(0.5, 0.3), Vector2(-0.5, 0.3)]), 0.03, PropFx.paint(col, 0.35)))


## Confetti that pops up from `at` and flutters down.
static func confetti(root: Node3D, at: Vector3, count: int, out: float, up: float, life := 1.1, delay := 0.0) -> void:
	for n in PAPER.size():
		var mine: int = ceili(float(count - n) / PAPER.size())
		PropFx.play(root, _paper(PAPER[n]), mine, life + delay, out + up + 2.0, func(i: int, t: float) -> Transform3D:
			t -= delay
			if t <= 0.0:
				return PropFx.GONE
			var k := i * 3 + n
			var a := 2.4 * k + 0.6 * RiseFx.odd(k)
			# Quick out, then slow air.
			var far := 1.0 - exp(-4.0 * t)
			var p := at + Vector3(sin(a), 0, cos(a)) * out * (0.35 + 0.75 * RiseFx.odd(k * 5)) * far
			p.y += up * (0.5 + 0.6 * RiseFx.odd(k * 7)) * far - 1.5 * t * t
			p.y = maxf(p.y, 0.05)
			p.x += 0.12 * sin(t * 7.0 + k)
			var spin := Basis(Vector3(sin(k), 0.4, cos(k)).normalized(), t * 9.0 + k)
			return Transform3D(spin * Basis.from_scale(Vector3.ONE * 0.17 * clampf((life - t) / 0.25, 0.0, 1.0)), p)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- the stars

## A spoke one unit out on the deck, from 0.55 to 1: with "swell" down to
## nothing it is a star that is drawn in.
static func spoke() -> ArrayMesh:
	if not _lines.has("spoke"):
		_lines["spoke"] = StrandFx.strip([Vector3(0, 0, 0.55), Vector3(0, 0, 0.7), Vector3(0, 0, 0.85), Vector3(0, 0, 1.0)])
	return _lines["spoke"]


## `count` stars around `at`, drawn out to threads as they fall toward it from
## `r` meters. `flat` 0 spreads them over a ball, 1 keeps them level.
static func threads(root: Node3D, at: Vector3, colors: Array, count: int, r: float, life: float, wide := 0.06, flat := 0.4, delay := 0.0, in_to := 0.04) -> void:
	var out := []
	for i in count:
		var tip := (1.0 - flat) * 1.3 * (RiseFx.odd(i * 7 + count) - 0.42)
		var way := Basis(Vector3.UP, 2.4 * i + RiseFx.odd(i)) * Basis(Vector3.RIGHT, -tip)
		out.append([Transform3D(way * Basis.from_scale(Vector3(1, 1, 1) * r * (0.7 + 0.45 * RiseFx.odd(i * 5))), at), delay + life * 0.35 * RiseFx.odd(i * 3 + 1), wide * (0.7 + 0.6 * RiseFx.odd(i * 11))])
	StrandFx.up(root, spoke(), colors, out, life, {"swell": Vector2(1.0, in_to), "taper": 1.0})


## Rings that stretch in toward the middle one after another, like the rungs
## of a well.
static func well(root: Node3D, at: Transform3D, colors: Array, count: int, r: float, life: float, wide := 0.1, gap := 0.09, delay := 0.0) -> void:
	var out := []
	for i in count:
		out.append([at * Transform3D(Basis.from_scale(Vector3.ONE * r * (1.0 - 0.1 * i)), Vector3.ZERO), delay + gap * i, wide * (1.0 - 0.12 * i)])
	StrandFx.up(root, StrandFx.hoop(), colors, out, life, {"swell": Vector2(1.0, 0.06), "taper": 0.0})
