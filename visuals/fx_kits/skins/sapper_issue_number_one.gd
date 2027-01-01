extends "res://visuals/fx_kits/skins/sapper_works.gd"
## Issue Number One (Sapper, Flagship): everything he blows up is drawn. Cut-out
## starbursts pop up facing the reader, speed lines run out from them and ink
## lands on the deck. The first form is pencil on paper, the second has printed
## dots, the third is in full color. No letters anywhere.

const Wild := preload("res://visuals/wild_shapes.gd")
const MARK := preload("res://visuals/fx_kits/skins/sapper_issue_number_one_mark.gdshader")
const INK := "16121C"
const PENCIL := "55565A"
const PAPER := "F2EDE0"
## What the smoke is: white puffs with a gray foot, as if drawn round.
const PUFF := [Color("B8B4AC"), Color("FFFFFF")]
## The ink's color and the paint's, by form.
const LINES := [PENCIL, INK, INK]
const PAINT := [["F2EDE0", "E2DCCC", "FFFFFF"], ["F2EDE0", "F0C070", "FFFFFF"], ["FF9A14", "FFD62E", "FFFBEA"]]


# ------------------------------------------------------------ drawn pieces

## The corners of a starburst: `n` points, the outer ones uneven.
static func _burst_line(n: int, outer: float, inner: float, seed_: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n * 2:
		var a := PI * i / n + 0.1 * seed_
		var r := inner * (0.94 + 0.12 * RiseFx.odd(i + seed_)) if i % 2 == 1 else outer * (0.76 + 0.24 * RiseFx.odd(i * 3 + seed_ * 7))
		out.append(Vector2(cos(a), sin(a)) * r)
	return out


## A starburst card about two units across, facing +Z.
static func star(f: int, kind := 0) -> ArrayMesh:
	return PropFx.made("i1_star%d_%d" % [f, kind], func(st: SurfaceTool) -> void:
		var n := 9 + 2 * kind
		var lit := 0.0 if f < 3 else 0.55
		var paint: Array = PAINT[f - 1]
		var ink := PropFx.paint(LINES[f - 1])
		PropFx.sheet(st, _burst_line(n, 1.0, 0.60, kind), 0.02, ink)
		PropFx.sheet(st, _burst_line(n, 0.87, 0.53, kind), 0.02, PropFx.paint(paint[0], lit), Vector3(0, 0, 0.02))
		PropFx.sheet(st, _burst_line(n, 0.60, 0.36, kind + 4), 0.02, ink if f != 2 else PropFx.paint(paint[1]), Vector3(0, 0, 0.04))
		PropFx.sheet(st, _burst_line(n, 0.54, 0.31, kind + 4), 0.02, PropFx.paint(paint[1], lit), Vector3(0, 0, 0.05))
		PropFx.sheet(st, _burst_line(7, 0.32, 0.18, kind + 2), 0.02, PropFx.paint(paint[2], 0.0 if f < 3 else 0.9), Vector3(0, 0, 0.07))
		if f == 1:
			# Pencil hatching down one side.
			for i in 7:
				PropFx.box(st, Vector3(0.12 + 0.07 * i, -0.36 + 0.055 * i, 0.045), Vector3(0.022, 0.30 - 0.02 * i, 0.01), PropFx.paint("8C8C90"))
		elif f == 2:
			for i in 26:
				var a := i * 2.4
				var r := 0.36 + 0.018 * i * 0.9
				PropFx.sheet(st, PropFx.round_(0.052 - 0.0012 * i, 6, Vector2(cos(a), sin(a)) * minf(r, 0.62)), 0.01, PropFx.paint("E07C14"), Vector3(0, 0, 0.045)))


## One speed line a unit long, thick at x = 1.
static func dash_line(f: int) -> ArrayMesh:
	return PropFx.made("i1_line%d" % f, func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PackedVector2Array([Vector2(0, 0), Vector2(1, -0.045), Vector2(1.06, 0.0), Vector2(1, 0.045)]), 0.01, PropFx.paint(LINES[f - 1])))


## A flat splat of ink with drops round it, about two units across on the deck.
static func splat(f: int) -> ArrayMesh:
	return PropFx.made("i1_splat%d" % f, func(st: SurfaceTool) -> void:
		var ink := PropFx.paint(["6A6A70", INK, INK][f - 1])
		var blob := PackedVector2Array()
		for i in 30:
			var a := TAU * i / 30.0
			blob.append(Vector2(cos(a), sin(a)) * (0.40 + 0.30 * pow(absf(sin(a * 2.5 + 0.6)) + 0.001, 3.0) * (0.6 + 0.6 * RiseFx.odd(i / 5))))
		PropFx.sheet(st, blob, 0.02, ink)
		for i in 7:
			var a := i * 2.4 + 0.5
			PropFx.sheet(st, PropFx.round_(0.05 + 0.05 * RiseFx.odd(i * 3), 8, Vector2(cos(a), sin(a)) * (0.78 + 0.2 * RiseFx.odd(i))), 0.02, ink))


## A round cartoon bomb one unit tall with a stub of fuse.
static func bomb(f: int) -> ArrayMesh:
	return PropFx.made("i1_bomb%d" % f, func(st: SurfaceTool) -> void:
		var body := PropFx.paint(["DAD6CC", "3A3444", "221C2C"][f - 1])
		var dark := PropFx.paint(["8C8C90", INK, INK][f - 1])
		var rows := []
		for i in 9:
			var a := PI * i / 8.0
			rows.append([0.36 * sin(a), 0.36 - 0.36 * cos(a), body if i > 2 else dark])
		PropFx.lathe(st, rows, 14)
		PropFx.lathe(st, [[0.12, 0.66, dark], [0.13, 0.78, dark], [0.0, 0.78, dark]], 10)
		PropFx.box(st, Vector3(0.03, 0.86, 0), Vector3(0.05, 0.18, 0.05), PropFx.paint("E8DCB8"))
		# The bright spot somebody drew on it.
		PropFx.sheet(st, PropFx.round_(0.10, 10, Vector2(-0.10, 0.46), 0.7), 0.02, PropFx.paint("FFFFFF", 0.2), Vector3(0, 0, 0.335)))


## A dash of the drawn ring, one unit long along X with a gap after it.
static func dash_bit(f: int) -> ArrayMesh:
	return PropFx.made("i1_dash%d" % f, func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, 0.0, 0), Vector3(0.72, 0.05, 0.17), PropFx.paint(LINES[f - 1]))
		PropFx.box(st, Vector3(0, 0.03, 0), Vector3(0.62, 0.04, 0.10), PropFx.paint(PAINT[f - 1][1], 0.0 if f < 3 else 0.6)))


## A comic panel one unit wide and tall standing on y = 0: a border, paper and
## a burst drawn on it.
static func panel(f: int) -> ArrayMesh:
	return PropFx.made("i1_panel%d" % f, func(st: SurfaceTool) -> void:
		var ink := PropFx.paint(LINES[f - 1])
		PropFx.box(st, Vector3(0, 0.5, 0), Vector3(1.0, 1.0, 0.05), ink)
		for s: float in [1.0, -1.0]:
			PropFx.box(st, Vector3(0, 0.5, 0.025 * s), Vector3(0.88, 0.88, 0.02), PropFx.paint(PAPER))
			for i in 9:
				var a := TAU * i / 9.0 + 0.2
				var way := Vector2(cos(a), sin(a))
				var side := Vector2(-way.y, way.x) * 0.035
				var far := 0.42 / maxf(absf(way.x), absf(way.y))
				PropFx.sheet(st, PackedVector2Array([way * 0.22, way * far + side, way * far - side]), 0.01, ink if f < 3 else PropFx.paint("8E35B0"), Vector3(0, 0.5, 0.04 * s))
			PropFx.sheet(st, _burst_line(8, 0.26, 0.15, 1), 0.01, ink, Vector3(0, 0.5, 0.045 * s))
			PropFx.sheet(st, _burst_line(8, 0.21, 0.12, 1), 0.01, PropFx.paint(PAINT[f - 1][1], 0.0 if f < 3 else 0.5), Vector3(0, 0.5, 0.055 * s)))


## A torn scrap of the page.
static func scrap(f: int) -> ArrayMesh:
	return PropFx.made("i1_scrap%d" % f, func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.5, -0.3), Vector2(-0.1, -0.42), Vector2(0.4, -0.34), Vector2(0.5, 0.2), Vector2(0.12, 0.4), Vector2(-0.36, 0.3)]), 0.02, PropFx.paint(PAPER), Vector3.ZERO, PropFx.paint(LINES[f - 1]))
		for i in 3:
			PropFx.box(st, Vector3(-0.04, -0.18 + 0.17 * i, 0), Vector3(0.5, 0.04, 0.035), PropFx.paint([PENCIL, "E07C14", "8E35B0"][f - 1])))


## Turns a card so it faces the camera, whatever way `root` is turned.
static func _face(root: Node3D) -> Basis:
	return root.global_basis.orthonormalized().inverse() * Basis(Vector3.RIGHT, -0.72)


## Starbursts at `spots` ([where, how big, delay]). They pop up, and change
## their pose ten times a second like something drawn frame by frame.
static func stars(root: Node3D, f: int, spots: Array, life: float, kind := 0) -> void:
	var face := _face(root)
	for k in 2:
		var mine := spots.filter(func(s: Array) -> bool: return spots.find(s) % 2 == k)
		if mine.is_empty():
			continue
		var reach := 0.0
		for s: Array in mine:
			reach = maxf(reach, (s[0] as Vector3).length() + s[1])
		PropFx.play(root, star(f, (kind + k) % 3), mine.size(), life + 0.3, reach + 0.5, func(i: int, t: float) -> Transform3D:
			var on: float = t - mine[i][2]
			var step := floorf(on * 10.0)
			var big: float = mine[i][1] * PropFx.pop(on, life, 0.09, 0.12) * (1.0 + 0.06 * fposmod(step, 2.0))
			return PropFx.GONE if big <= 0.0 else Transform3D(face * Basis(Vector3.BACK, 0.35 * step + i) * Basis.from_scale(Vector3.ONE * big), mine[i][0]), {"glow": 0.5 + 0.5 * f, "rough": 1.0})


## `n` speed lines running out from `at`, from `r0` to `r1`, facing the reader.
static func lines(root: Node3D, f: int, at: Vector3, n: int, r0: float, r1: float, life: float, delay := 0.0, thick := 1.0) -> void:
	var face := _face(root)
	PropFx.play(root, dash_line(f), n, life + delay, at.length() + r1 + 0.5, func(i: int, t: float) -> Transform3D:
		var u := (t - delay - 0.015 * (i % 3)) / (life - 0.03)
		if u <= 0.0 or u >= 1.0:
			return PropFx.GONE
		var a := TAU * (i + 0.6 * RiseFx.odd(i * 3)) / n
		var far := r1 * (0.75 + 0.25 * RiseFx.odd(i * 7))
		var head := lerpf(r0, far, 1.0 - pow(1.0 - u, 2.0) if u < 1.0 else 1.0)
		var tail := lerpf(r0, far, smoothstep(0.25, 1.0, u))
		var turn := face * Basis(Vector3.BACK, a)
		return Transform3D(turn * Basis.from_scale(Vector3(maxf(head - tail, 0.01), thick * (0.8 + 0.6 * RiseFx.odd(i)), 1.0)), at + turn * Vector3(tail, 0, 0)), {"rough": 1.0, "glow": 0.0})


## Splats of ink on the deck at `spots` ([where, how big, delay]).
static func ink(root: Node3D, f: int, spots: Array, life: float) -> void:
	PropFx.play(root, splat(f), spots.size(), life + 0.3, 7.0, func(i: int, t: float) -> Transform3D:
		var on: float = t - spots[i][2]
		var big: float = spots[i][1] * minf(on / 0.07, 1.0) * clampf((life - on) / 0.25, 0.0, 1.0)
		return PropFx.GONE if on <= 0.0 or big <= 0.0 else Transform3D(Basis(Vector3.UP, i * 2.0) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(big, big, 1.0)), spots[i][0] + Vector3(0, 0.05 + 0.004 * i, 0)), {"rough": 0.35, "glow": 0.0})


static func scraps(root: Node3D, f: int, n: int, at: Vector3, out: float, up: float, size := 0.24, life := 1.1, way := Vector3.ZERO) -> void:
	PropFx.play(root, scrap(f), n, life, 9.0, func(i: int, t: float) -> Transform3D:
		var pose := PropFx.thrown(i, n, t, at, out, up, size, life)
		pose.origin += way * t * (0.4 + 0.7 * RiseFx.odd(i * 5 + 3))
		return pose, {"rough": 1.0, "glow": 0.0})


static func puffs(root: Node3D, count: int, r: float, size: float, out: float, life := 0.8, delay := 0.0) -> void:
	PuffFx.burst(root, PUFF[0], PUFF[1], PuffFx.ring(count, r, size, out, 0.5, delay), life, 0.85, {"glow": 0.12})


## What the blast leaves on the deck, out to where it really reached.
static func mark(root: Node3D, f: int, r: float, half: float, life: float) -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2) * r * 1.04
	var m := ShaderMaterial.new()
	m.shader = MARK
	m.set_shader_parameter("half_angle", deg_to_rad(half))
	m.set_shader_parameter("form", f)
	m.set_shader_parameter("edge", AbilityFx.DAMAGE_EDGE)
	var on := AbilityFx._mesh(root, pm, m, Vector3(0, 0.045, 0), Vector3.ZERO)
	on.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("u", v), 0.0, 1.0, life)


func _charge(fuse: float, size: float, f: int) -> Charge:
	var c := Charge.new()
	c.fuse = fuse
	c.scale = Vector3.ONE * size
	c.tip = Vector3(0.03, 0.60, 0)
	if f < 3:
		c.light = Color(1.5, 1.45, 1.3)
	solid(c, bomb(f), Transform3D(Basis.from_scale(Vector3.ONE * 0.62), Vector3.ZERO), {"rough": 0.4, "glow": 1.0})
	_flicker(c, f, c.tip, 0.17, fuse + 0.1)
	return c


## A small drawn spark that never holds still.
static func _flicker(on: Node3D, f: int, at: Vector3, size: float, secs: float) -> void:
	PropFx.play(on, star(f, 1), 1, secs, at.length() + size + 0.5, func(_i: int, t: float) -> Transform3D:
		var step := floorf(t * 12.0)
		var face := on.global_basis.orthonormalized().inverse() * Basis(Vector3.RIGHT, -0.72) if on.is_inside_tree() else Basis.IDENTITY
		return Transform3D(face * Basis(Vector3.BACK, step * 1.3) * Basis.from_scale(Vector3.ONE * size * (0.8 + 0.4 * RiseFx.odd(int(step)))), at), {"glow": 0.5 + 0.5 * f, "rough": 1.0})


func _ring(f: int) -> FuseRing:
	var ring := FuseRing.new()
	ring.mesh = dash_bit(f)
	ring.beads = 22
	ring.lit = func(node: Node3D, secs: float) -> void: _flicker(node, f, Vector3(0, 0.12, 0), 0.30, secs)
	return ring


# ------------------------------------------------------------- casts, events

func _slam(root: Node3D, f: int) -> void:
	lines(root, f, Vector3(0, 0.25, 0), 9, 0.35, 0.95, 0.26)
	puffs(root, 6, 0.4, 0.45, 1.6, 0.6)
	if f > 1:
		ink(root, f, [[Vector3(-0.4, 0, 0.3), 0.3, 0.02], [Vector3(0.5, 0, -0.1), 0.22, 0.04]], 0.7)


func _jump(u, f: int) -> void:
	var root := AbilityFx.spawn_root(SapperFx._ground({}, u), 1.5)
	if root != null:
		stars(root, f, [[Vector3(0, 0.35, 0.1), 0.95 + 0.1 * f, 0.0]], 0.34)
		lines(root, f, Vector3(0, 0.3, 0), 12, 0.7, 1.7, 0.32, 0.03)
		puffs(root, 10, 0.4, 0.8, 3.0, 0.9, 0.03)
		mark(root, f, 0.95, 180.0, 0.9)
		scraps(root, f, 3 + 2 * f, Vector3(0, 0.2, 0), 2.2, 3.4)
	var ride := AbilityFx.attach_root(u, 0.75)
	if ride == null:
		return
	# The dotted path a jumper leaves in a drawing.
	var trail := PuffFx.trail(u, PUFF[0], PUFF[1], 0.5)
	if trail != null:
		trail.size = 0.34
		trail.up = 0.2
		trail.life = 0.7
		trail.dashing = true
		trail.keeper = ride


## Blast Mat: a strip of panels unfolds in front of him, and the middle one
## stands first.
func _mat(root: Node3D, sc: float, f: int) -> void:
	var places := SapperFx._mat_places(sc, 0.05)
	var life := SapperFx.MAT_SECS
	PropFx.play(root, panel(f), places.size(), life, 3.0, func(i: int, t: float) -> Transform3D:
		var on: Transform3D = places[i][0]
		var at: float = t - places[i][1]
		var open := clampf(at / 0.1, 0.0, 1.0) * clampf((life - t) / 0.12, 0.0, 1.0)
		if open <= 0.0:
			return PropFx.GONE
		var bump := 1.0 + 0.12 * sin(clampf(at / 0.2, 0.0, 1.0) * PI)
		return Transform3D(on.basis * Basis.from_scale(Vector3(1.98 * open, 1.12 * bump, 1.6)), on.origin), {"rough": 1.0, "glow": 0.5 * f})
	lines(root, f, Vector3(0, 0.7, 0.9) * sc, 8, 0.7 * sc, 1.35 * sc, 0.25)


func _throw_mat(at: Vector3, d: Vector3, f: int) -> void:
	var root := AbilityFx.spawn_root(at + d * 0.9, 1.4)
	if root == null:
		return
	PropFx.play(root, panel(f), 5, 1.0, 7.0, func(i: int, t: float) -> Transform3D:
		var pose := PropFx.thrown(i, 5, t, Vector3(0, 0.5, 0), 1.0, 3.2, 0.62, 1.0)
		pose.origin += d * 3.4 * t
		return pose, {"rough": 1.0, "glow": 0.5 * f})
	scraps(root, f, 6 + 3 * f, Vector3(0, 0.6, 0), 1.4, 3.0, 0.24, 1.2, d * 3.0)


func _slap(root: Node3D, f: int) -> void:
	stars(root, f, [[Vector3(0, 1.0, 0.7), 0.42, 0.0]], 0.26, 1)
	lines(root, f, Vector3(0, 1.0, 0.7), 8, 0.35, 0.8, 0.24, 0.02, 0.7)


func _primed(head_: Node3D, secs: float, f: int) -> void:
	_flicker(head_, f, Vector3(0, 0.04, 0), 0.36 + 0.03 * f, secs)


func _blow(root: Node3D, d: Vector3, sc: float, f: int) -> void:
	var chest := Vector3(0, 0.95 * sc, 0)
	stars(root, f, [[chest + d * 0.2 + Vector3(0, 0.1, 0.2), 0.75 + 0.1 * f, 0.0]] + ([[chest + d * 0.9, 0.42, 0.06]] if f > 1 else []), 0.32, 1)
	lines(root, f, chest, 11, 0.55, 1.35, 0.3, 0.02)
	ink(root, f, [[d * 0.7, 0.42, 0.03], [d * 1.2 + Vector3(0.2, 0, 0.1), 0.24, 0.05]], 0.8)
	scraps(root, f, 2 + f, chest, 1.0, 2.0, 0.2, 0.7, d * 2.4)


func _pop(root: Node3D, sc: float, f: int) -> void:
	var chest := Vector3(0, 0.9 * sc, 0)
	stars(root, f, [[chest + Vector3(0, 0, 0.2), 0.85 + 0.08 * f, 0.0], [chest + Vector3(0.55, 0.45, 0), 0.36, 0.06]], 0.34)
	lines(root, f, chest, 11, 0.7, 1.5, 0.3, 0.03)
	puffs(root, 7, 0.35 * sc, 0.6, 1.7, 0.75, 0.05)
	ink(root, f, [[Vector3(0.3, 0, 0.35), 0.4, 0.04]], 0.8)
	scraps(root, f, 3 + f, chest, 2.2, 2.4)


## The blast fills its wedge with bursts, one behind the other.
func _cone(at: Vector3, d: Vector3, r: float, f: int) -> void:
	var root := AbilityFx.spawn_root(at, 1.8)
	if root == null:
		return
	var floor_ := Node3D.new()
	root.add_child(floor_)
	SapperFx._turn(floor_, d)
	mark(floor_, f, r, SapperFx.CONE_ANGLE * 0.5, 1.2)
	var spots := [[d * r * 0.24 + Vector3(0, 0.6, 0), 0.8 + 0.08 * f, 0.0]]
	var splats := []
	for i in 2 + f:
		var a := deg_to_rad(64.0) * ((i + 0.5) / (2 + f) - 0.5)
		var way := d.rotated(Vector3.UP, a)
		spots.append([way * r * (0.72 if i % 2 == 0 else 0.56) + Vector3(0, 0.55 + 0.2 * RiseFx.odd(i), 0), 0.52 + 0.24 * RiseFx.odd(i * 3 + 1), 0.05 + 0.025 * i])
		splats.append([way.rotated(Vector3.UP, 0.12) * r * (0.45 + 0.4 * RiseFx.odd(i * 5)), 0.32 + 0.2 * RiseFx.odd(i), 0.05 + 0.02 * i])
	stars(root, f, spots, 0.42)
	ink(root, f, splats, 1.0)
	# Speed lines along the way it blew, standing over the deck.
	PropFx.play(floor_, dash_line(f), 9 + 3 * f, 0.42, r + 1.0, func(i: int, t: float) -> Transform3D:
		var u := (t - 0.01 * (i % 4)) / 0.36
		if u <= 0.0 or u >= 1.0:
			return PropFx.GONE
		var a := deg_to_rad(80.0) * ((i + 0.5) / (9 + 3 * f) - 0.5)
		var far := r * (0.8 + 0.2 * RiseFx.odd(i * 7))
		var head := lerpf(0.4, far, 1.0 - (1.0 - u) * (1.0 - u))
		var tail := lerpf(0.4, far, smoothstep(0.3, 1.0, u))
		var turn := Basis(Vector3.UP, a - PI / 2.0) * Basis(Vector3.RIGHT, -PI / 2.0)
		return Transform3D(turn * Basis.from_scale(Vector3(maxf(head - tail, 0.01), 1.5, 1.0)), Vector3(sin(a), 0, cos(a)) * tail + Vector3(0, 0.35 + 0.5 * RiseFx.odd(i * 3), 0)), {"rough": 1.0, "glow": 0.0})
	var clouds := []
	for i in 9:
		var odd := RiseFx.odd(i * 3 + 1)
		var way := d.rotated(Vector3.UP, deg_to_rad(76.0) * ((i + 0.5) / 9.0 - 0.5))
		clouds.append([way * r * 0.35 + Vector3(0, 0.3, 0), way * r * (0.7 + 0.5 * odd) + Vector3(0, 0.5 * odd, 0), 0.55 + 0.35 * odd, 0.08 + 0.02 * (i % 3)])
	PuffFx.burst(root, PUFF[0], PUFF[1], clouds, 0.95, 0.85, {"drag": 2.6, "glow": 0.12})
	scraps(root, f, 5 + 3 * f, Vector3(0, 0.4, 0), 1.2, 3.0, 0.25, 1.1, d * r * 0.8)


func _boom(at: Vector3, r: float, sc: float, f: int) -> void:
	var root := AbilityFx.spawn_root(at, 2.0)
	if root == null:
		return
	var big := sc >= 1.4
	mark(root, f, r, 180.0, 1.4 if big else 0.95)
	var spots := [[Vector3(0, 0.75 * sc, 0.1), (0.62 if big else 0.6) * r + 0.12 * f, 0.0]]
	var splats := []
	for i in (3 + f if big else 1 + f):
		var a := TAU * i / (3 + f if big else 1 + f) + 0.5
		var way := Vector3(cos(a), 0, sin(a))
		spots.append([way * r * 0.62 + Vector3(0, 0.6 + 0.5 * RiseFx.odd(i), 0), (0.24 + 0.1 * RiseFx.odd(i * 3)) * r, 0.07 + 0.03 * i])
		splats.append([way.rotated(Vector3.UP, 0.5) * r * 0.66, (0.18 + 0.12 * RiseFx.odd(i)) * r, 0.05 + 0.02 * i])
	stars(root, f, spots, 0.6 if big else 0.4, 1)
	lines(root, f, Vector3(0, 0.7 * sc, 0), 18 if big else 12, r * 0.6, r * 1.15, 0.4, 0.04, 1.6 if big else 1.0)
	ink(root, f, splats, 1.2)
	puffs(root, 14 if big else 9, r * 0.45, 0.4 * r + 0.15, 1.5 * r, 1.0, 0.08)
	scraps(root, f, (8 if big else 4) + 3 * f, Vector3(0, 0.4, 0), 1.2 * r + 0.4, 3.2 + 1.2 * sc, 0.28, 1.3)


func _tick(root: Node3D, at: Vector3, f: int) -> void:
	stars(root, f, [[at + Vector3(0, 0.3, 0.1), 0.34, 0.0]], 0.2, 2)


## Basic attack: a drawn swish and a small burst where it lands.
func swung(root: Node3D, rec: Dictionary, gap: float) -> bool:
	var f := clampi(int(rec.get("skin_form", 1)), 1, 3)
	var reach := clampf(gap, 1.1, 2.1)
	PropFx.play(root, _swish(f), 1, 0.24, 3.0, func(_i: int, t: float) -> Transform3D:
		var u := t / 0.24
		return Transform3D(Basis(Vector3.UP, lerpf(0.9, -0.5, 1.0 - (1.0 - u) * (1.0 - u))) * Basis.from_scale(Vector3(1, 1, 1) * reach * clampf((1.0 - u) / 0.3, 0.001, 1.0)), Vector3.ZERO), {"rough": 1.0, "glow": 0.5 * f})
	stars(root, f, [[Vector3(0, 0.1, reach * 0.95), 0.34 + 0.04 * f, 0.03]], 0.22, 2)
	return true


## A flat crescent of paper with an ink edge, one unit in reach round +Z.
static func _swish(f: int) -> ArrayMesh:
	return PropFx.made("i1_swish%d" % f, func(st: SurfaceTool) -> void:
		for k in 2:
			var col := PropFx.paint(LINES[f - 1]) if k == 0 else PropFx.paint(PAINT[f - 1][1] if f > 1 else "FFFFFF", 0.0 if f < 3 else 0.5)
			var y := 0.004 * k
			for i in 14:
				var v := []
				for e in 2:
					var u := float(i + e) / 14.0
					var a := lerpf(-0.75, 0.75, u)
					var wide := 0.26 * sin(PI * pow(u, 0.7)) * (1.0 if k == 0 else 0.66)
					var way := Vector3(sin(a), 0, cos(a))
					var mid := 0.98 - 0.13 * sin(PI * pow(u, 0.7))
					v.append([way * (mid + wide * 0.5) + Vector3(0, y, 0), way * (mid - wide * 0.5) + Vector3(0, y, 0)])
				PropFx.face(st, [v[0][0], v[1][0], v[1][1], v[0][1]], col))


# ------------------------------------------------------------- departures

## The page has turned and is gone: a few scraps settle where it stood.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := clampi(int(rec.get("skin_form", 1)), 1, 3)
	scraps(root, f, 5 + 2 * f, Vector3(0, 1.2 * sc, 0), 0.9, 0.8, 0.2 * sc, 1.4)
	lines(root, f, Vector3(0, 0.9 * sc, 0), 10, 0.6 * sc, 1.3 * sc, 0.35)
	if f > 1:
		ink(root, f, [[Vector3(0.3, 0, 0.2) * sc, 0.34 * sc, 0.05], [Vector3(-0.4, 0, -0.1) * sc, 0.22 * sc, 0.1]], 1.2)
	return true


## He is rubbed out (the model's own eraser line, helmet to boots from 1.12 s):
## crumbs of rubber roll off behind it, and when he is gone only a pencil smudge is left.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	var who := Wild.body(root)
	for i in 5:
		MomentKit.later(root, 1.16 + 0.085 * i, func() -> void:
			var edge := Wild.lies(root, who, func(m) -> Node3D: return m.props.get("page"), Transform3D(Basis(), Vector3(0, 0.2, 0)))
			var at := Vector3(edge.origin.x + 0.16 * (i % 2) - 0.08, 0.2, edge.origin.z)
			TossFx.fling(root, RiseFx.rock(), Color("9C98A0"), Color("E8E4E0"), 5, at, {"size": 0.06, "out": 1.0, "up": 1.2, "life": 0.7, "heat": 0.0, "metal": 0.0, "rough": 1.0}))
	MomentKit.later(root, FireRock.SETTLED + 0.05, func() -> void:
		ink(root, 1, [[Vector3(0, 0, 0.1) * sc, 0.62 * sc, 0.0], [Vector3(0.7, 0, 0.4) * sc, 0.2 * sc, 0.04]], 1.4)
		scraps(root, 1, 5, Vector3(0, 0.3, 0), 1.0, 1.2, 0.16 * sc, 1.2))
	return true
