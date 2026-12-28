extends "res://visuals/fx_kits/sable.gd"
## Jackal Of The Dead: gold sand instead of moonlight. Cut throws a crescent
## of it, the knife leaves a line of small gold signs, Night Step sinks into a
## drift and comes up out of another, and Dead of Night weighs every marked
## heart on a gold scale. The marks and their count are StatusFx's, untouched.

## Inside, body and edge of a stroke of sand.
const GRAIN := ["6A4310", "E8B245", "FFF3C8"]
const DUST := [Color("7A5A2A"), Color("E6C27A")]
const GOLD := "E0AC40"
const PALE := "FFE6A0"
const OLD := "9A6E22"
const TEAL := "2FB8B4"


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"moon_throw":
			StrokeFx.sweep(root, GRAIN, 2.4, 0.42, [[StrokeFx.at(Vector3(0, 1.1, 0) * sc, 0.95 * sc, 0.5, 0.4), 0.0]], 0.3, {"cover": 0.6})
			_dust(root, 5, 0.4 * sc, 0.6 * sc, 1.2, 0.5)
		"night_step":
			_drift(root, sc, 0.8)
			_dust(root, 12, 0.5 * sc, 0.9 * sc, 2.0, 0.7)
			_grains(root, 26, 0.6 * sc, 1.6, 0.6)
		"dead_of_night":
			_sunrise(root, sc)
		_:
			_dust(root, 6, 0.4 * sc, 0.7 * sc, 1.6, 0.5)
			_grains(root, 14, 0.5 * sc, 1.8, 0.5)


## Dead of Night: a gold sun disc rises behind her between two horns, and sand
## runs out over the deck as far as it reaches.
func _sunrise(root: Node3D, sc: float) -> void:
	PropFx.play(root, _disc(), 1, 1.15, 5.0, func(_i: int, t: float) -> Transform3D:
		var up := PropFx.pop(t, 1.15, 0.22, 0.22)
		var rise := 1.0 - pow(1.0 - clampf(t / 0.45, 0.0, 1.0), 3.0)
		return Transform3D(Basis(Vector3.RIGHT, -0.6) * Basis.from_scale(Vector3(up, up, up) * 0.95 * sc), Vector3(0, 1.9 + 1.15 * rise, -0.8) * sc), {"glow": 1.4, "metal": 0.4}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(24, 1.0 * sc, 2.4 * sc, 19.0, 0.3), 1.3, 0.42, {"drag": 2.4})
	StrokeFx.sweep(root, GRAIN, 5.8, 0.2, [[StrokeFx.at(Vector3(0, 0.6, 0), 2.6 * sc), 0.05], [StrokeFx.at(Vector3(0, 0.9, 0), 1.8 * sc, 2.6, 0.0, true), 0.12]], 0.6, {"cover": 0.6})
	_grains(root, 60, 1.0 * sc, 5.0, 0.9)


## Cut: the sand follows the blade, out to its real reach.
func cone(cut, root: Node3D, _rec: Dictionary) -> bool:
	var long: float = cut.length
	var wide := deg_to_rad(float(cut.angle))
	StrokeFx.sweep(root, GRAIN, wide * 1.08, 0.62, [[StrokeFx.at(Vector3(0, 0.95, 0), long, 0.0, 0.10), 0.0]], 0.45, {"cover": 0.85, "draw": 0.4})
	StrokeFx.sweep(root, GRAIN, wide * 0.95, 0.4, [[StrokeFx.at(Vector3(0, 0.6, 0), long * 0.86, 0.0, -0.10), 0.05], [StrokeFx.at(Vector3(0, 1.25, 0), long * 0.68, 0.0, 0.16), 0.03]], 0.45, {"cover": 0.7, "draw": 0.45})
	var puffs := []
	for i in 11:
		var a := wide * (0.5 - i / 10.0)
		var way := Vector3(sin(a), 0, cos(a))
		puffs.append([way * long * 0.62 + Vector3(0, 0.4 + 0.3 * RiseFx.odd(i), 0), way.rotated(Vector3.UP, -0.8) * 2.6, 0.7 + 0.35 * RiseFx.odd(i * 3), 0.012 * i])
	PuffFx.burst(root, DUST[0], DUST[1], puffs, 0.6, 0.5, {"rise": 0.1})
	AbilityFx.particles(root, {"tex": "dot", "col": Color(1.7, 1.2, 0.45, 1.0), "pos": Vector3(0, 0.8, long * 0.5), "box": Vector3(long * 0.35, 0.25, long * 0.25),
		"amount": 46, "life": 0.6, "speed": 3.2, "dir": Vector3(0.6, 0.35, 0.8), "spread": 35.0, "gravity": Vector3(0, -6, 0), "size": 0.075, "once": true})
	return true


## Night Step: she runs under the sand, and it heaps up behind her.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "night_step":
		return false
	var sc := AbilityFx._scale(u)
	TrackFx.dash(u, 0.8, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.22 if n % 2 == 0 else -0.22)
		PropFx.play(root, _dune(), 1, 0.8, 2.0, func(_i: int, t: float) -> Transform3D:
			var up := PropFx.pop(t, 0.8, 0.09, 0.5)
			return Transform3D(Basis(Vector3.UP, atan2(way.x, way.z) + 0.4 * RiseFx.odd(n)) * Basis.from_scale(Vector3(0.45, 0.42 * up + 0.001, 0.62) * sc * (0.8 + 0.3 * RiseFx.odd(n * 3))), side))
		PuffFx.burst(root, DUST[0], DUST[1], [[Vector3(0, 0.35, 0), way * 1.5, 1.0 * sc, 0.0], [side + Vector3(0, 0.6, 0), way * 0.8, 0.8 * sc, 0.04]], 0.7, 0.6)
		_grains(root, 7, 0.3 * sc, 1.4, 0.5), 0.95)
	return true


## The knife, gold with a teal edge, and the signs it writes in the air.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	PropFx.play(node, _dagger(), 1, 60.0, 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, t * 14.0) * Basis.from_scale(Vector3.ONE * w * 2.3), Vector3(0, 0, -w * 0.4)), {"metal": 0.4})
	RayFx.light(node, GRAIN, [[Vector3(0, 0, w * 0.4), Vector3(0, 0, -2.4), w * 0.8, 0.0]], 60.0, {"flow": 10.0, "tip": 0.8, "taper": 0.8, "foot": 0.08})
	TrackFx.shot(node, 0.95, func(root: Node3D, way: Vector3, n: int) -> void:
		PropFx.play(root, _sign(n % 5), 1, 0.85, 2.5, func(_i: int, t: float) -> Transform3D:
			var up := PropFx.pop(t, 0.85, 0.1, 0.3)
			# They always face the camera, so they can be read.
			return Transform3D(Basis(Vector3.RIGHT, -0.75) * Basis.from_scale(Vector3.ONE * 0.62 * up), Vector3(0, 1.0 + 0.18 * t, 0) - way * 0.4), {"glow": 2.0})
		_grains(root, 4, 0.15, 0.7, 0.5), 1.0)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	match rec.ground:
		"moon_cut":
			StrokeFx.sweep(root, GRAIN, 2.2, 0.5, [[StrokeFx.across(Vector3(0, 0, 0.1), 1.5 * sc, 0.5), 0.0]], 0.35, {"cover": 0.6})
			_spill(root, 6, sc)
		"moon_throw":
			StrokeFx.sweep(root, GRAIN, 2.2, 0.5, [[StrokeFx.across(Vector3(0, 0, 0.1), 1.5 * sc, 0.7), 0.0], [StrokeFx.across(Vector3(0, 0, 0.1), 1.5 * sc, 2.4, true), 0.07]], 0.4, {"cover": 0.6})
			_spill(root, 9, sc)
		"night_step":
			# Out of the target's shadow: a drift bursts at their feet.
			var here := AbilityFx.spawn_root(Vector3(root.global_position.x, 0.0, root.global_position.z), 1.2)
			if here != null:
				_drift(here, sc, 0.9)
				_dust(here, 10, 0.5 * sc, 0.9 * sc, 1.8, 0.8)
				_grains(here, 30, 0.6 * sc, 2.6, 0.7)
			StrokeFx.sweep(root, GRAIN, 2.4, 0.5, [[StrokeFx.across(Vector3(0, 0, 0.2), 1.6 * sc, 1.57), 0.04]], 0.4, {"cover": 0.6})
		"dead_of_night":
			_weigh(root, sc)


## The scale over a marked enemy: it drops in, tips toward the heart, and
## breaks, and the cuts land as it does.
func _weigh(root: Node3D, sc: float) -> void:
	var at := Vector3(0, 2.0, 0) * sc
	var tip := func(t: float) -> float: return 0.42 * smoothstep(0.10, 0.28, t) + 0.05 * sin(t * 40.0) * smoothstep(0.1, 0.2, t)
	var gone := 0.36
	var size := 0.85 * sc
	PropFx.play(root, _post(), 1, gone, 5.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -0.4) * Basis.from_scale(Vector3.ONE * size * PropFx.pop(t, 9.0, 0.09)), at), {"glow": 1.2, "metal": 0.5})
	PropFx.play(root, _beam(), 1, gone, 5.0, func(_i: int, t: float) -> Transform3D:
		var face := Basis(Vector3.RIGHT, -0.4) * Basis.from_scale(Vector3.ONE * size * PropFx.pop(t, 9.0, 0.09))
		return Transform3D(face * Basis(Vector3.BACK, tip.call(t)), at + face * Vector3(0, 0.62, 0)), {"glow": 1.2, "metal": 0.5})
	for kind in 2:
		PropFx.play(root, _pan(kind), 1, gone, 5.0, func(_i: int, t: float) -> Transform3D:
			var face := Basis(Vector3.RIGHT, -0.4) * Basis.from_scale(Vector3.ONE * size * PropFx.pop(t, 9.0, 0.09))
			var end := Basis(Vector3.BACK, tip.call(t)) * Vector3(-0.62 if kind == 0 else 0.62, 0, 0)
			return Transform3D(face, at + face * (Vector3(0, 0.62, 0) + end)), {"glow": 1.2, "metal": 0.5})
	# It breaks.
	PropFx.play(root, _chip(), 12, 1.1, 5.0, func(i: int, t: float) -> Transform3D:
		if t < gone - 0.02:
			return PropFx.GONE
		var way := PropFx.thrown(i, 12, t - gone, at + Vector3(0, 0.95, 0) * sc, 2.6, 2.4, 0.24 * sc, 0.65)
		way.origin.y -= 0.95 * sc
		return way, {"glow": 1.2, "metal": 0.5})
	StrokeFx.sweep(root, GRAIN, 2.3, 0.5, [[StrokeFx.across(Vector3(0, 0, 0.2), 1.9 * sc, 0.6), 0.30], [StrokeFx.across(Vector3(0, 0, 0.2), 1.9 * sc, 2.5, true), 0.36]], 0.45, {"cover": 0.7})


# ----------------------------------------------------------------- pieces

func _dust(root: Node3D, count: int, r: float, size: float, out: float, life: float) -> void:
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(count, r, size, out, 0.35), life, 0.5, {"rise": 0.15})


## Loose grains thrown up that fall again.
func _grains(root: Node3D, count: int, r: float, up: float, life: float) -> void:
	AbilityFx.particles(root, {"tex": "dot", "col": Color(1.6, 1.15, 0.45, 1.0), "ring": [r * 0.4, r], "pos": Vector3(0, 0.2, 0), "amount": count, "life": life,
		"speed": up, "dir": Vector3.UP, "spread": 40.0, "gravity": Vector3(0, -7, 0), "size": 0.07, "once": true})


func _spill(root: Node3D, count: int, sc: float) -> void:
	AbilityFx.particles(root, {"tex": "dot", "col": Color(1.6, 1.15, 0.45, 1.0), "sphere": 0.25 * sc, "amount": count * 4, "life": 0.6,
		"speed": 2.4, "dir": Vector3.UP, "spread": 80.0, "gravity": Vector3(0, -9, 0), "size": 0.075, "once": true})
	PuffFx.burst(root, DUST[0], DUST[1], [[Vector3.ZERO, Vector3(0.6, 0.3, 0), 0.7 * sc, 0.0], [Vector3(0, -0.3, 0), Vector3(-0.6, 0.2, 0.2), 0.7 * sc, 0.03]], 0.5, 0.45)


## A cone of sand that jumps up around someone and runs out flat.
func _drift(root: Node3D, sc: float, life: float) -> void:
	PropFx.play(root, _dune(), 1, life, 3.0, func(_i: int, t: float) -> Transform3D:
		var up := clampf(t / 0.08, 0.0, 1.0)
		var run := smoothstep(0.1, life, t)
		return Transform3D(Basis(Vector3.UP, t * 1.2) * Basis.from_scale(Vector3(0.62 + 0.38 * run, maxf(1.15 * up * pow(1.0 - run, 1.4), 0.001), 0.62 + 0.38 * run) * sc * (1.0 - smoothstep(life - 0.15, life, t))), Vector3.ZERO))


# ----------------------------------------------------------------- shapes

## A heap of sand one unit high and wide, rippled.
static func _dune() -> ArrayMesh:
	return PropFx.made("jackal_dune", func(st: SurfaceTool) -> void:
		var n := 40
		var steps := 12
		var p := func(k: int, q: int) -> Vector3:
			var f := float(k) / steps
			var a := TAU * q / n
			# Thin at the edge, steep in the middle, with ripples winding up it.
			var r := (1.0 - f) * (1.0 + 0.10 * sin(a * 3.0 + f * 5.0) + 0.03 * sin(a * 7.0))
			return Vector3(cos(a) * r, pow(f, 1.7) + 0.012 * sin(k * 2.1 + a * 2.0), sin(a) * r)
		for k in steps:
			for i in n:
				var col := Color("E8C680").lerp(Color("C89A50"), 0.5 + 0.5 * sin(k * 2.1 + TAU * i / n * 2.0))
				col.a = 0.05
				PropFx.face(st, [p.call(k + 1, i), p.call(k + 1, i + 1), p.call(k, i + 1), p.call(k, i)], col))


## The sun disc between its horns, about one unit across, facing +Z.
static func _disc() -> ArrayMesh:
	return PropFx.made("jackal_disc", func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PropFx.round_(0.62, 28), 0.08, PropFx.paint("FFD98A", 0.7), Vector3.ZERO, PropFx.paint(GOLD, 0.2))
		PropFx.sheet(st, PropFx.round_(0.50, 28), 0.10, PropFx.paint("FFF0C0", 1.0))
		for s in [-1.0, 1.0]:
			var horn := PackedVector2Array()
			for i in 9:
				var a := lerpf(-1.45, 0.55, i / 8.0)
				horn.append(Vector2(cos(a) * 0.86 * s, sin(a) * 0.86))
			for i in 9:
				var a := lerpf(0.55, -1.45, i / 8.0)
				horn.append(Vector2(cos(a) * lerpf(0.84, 0.70, i / 8.0) * s, sin(a) * lerpf(0.84, 0.70, i / 8.0)))
			PropFx.sheet(st, horn, 0.10, PropFx.paint(GOLD, 0.25), Vector3.ZERO, PropFx.paint(OLD)))


## A leaf-shaped knife along +Z, one unit long.
static func _dagger() -> ArrayMesh:
	return PropFx.made("jackal_dagger", func(st: SurfaceTool) -> void:
		var rows := [[-0.10, 0.05], [0.04, 0.12], [0.22, 0.10], [0.42, 0.05], [0.58, 0.0]]
		for k in rows.size() - 1:
			var a: Array = rows[k]
			var b: Array = rows[k + 1]
			for s in [-1.0, 1.0]:
				for up in [-1.0, 1.0]:
					var ridge0 := Vector3(0, 0.028 * up * minf(1.0, float(a[1]) * 12.0), a[0])
					var ridge1 := Vector3(0, 0.028 * up * minf(1.0, float(b[1]) * 12.0), b[0])
					var out0 := Vector3(a[1] * s, 0, a[0])
					var out1 := Vector3(b[1] * s, 0, b[0])
					var mid0 := ridge0.lerp(out0, 0.6)
					var mid1 := ridge1.lerp(out1, 0.6)
					for f: Array in [[[ridge0, ridge1, mid1, mid0], PropFx.paint(GOLD, 0.15)], [[mid0, mid1, out1, out0], PropFx.paint("7FF2EA", 0.9)]]:
						if s * up > 0.0:
							f[0].reverse()
						PropFx.face(st, f[0], f[1])
		PropFx.box(st, Vector3(0, 0, -0.12), Vector3(0.24, 0.06, 0.05), PropFx.paint(GOLD))
		PropFx.box(st, Vector3(0, 0, -0.26), Vector3(0.05, 0.05, 0.24), PropFx.paint("1F3E5A"))
		PropFx.box(st, Vector3(0, 0, -0.40), Vector3(0.09, 0.08, 0.06), PropFx.paint(GOLD)))


## Small gold signs, about one unit tall, facing +Z: an ankh, an eye, a bird,
## water and a feather.
static func _sign(kind: int) -> ArrayMesh:
	return PropFx.made("jackal_sign_%d" % kind, func(st: SurfaceTool) -> void:
		var lit := PropFx.paint("FFD26A", 0.85)
		var edge := PropFx.paint(OLD, 0.3)
		var stroke := func(points: Array, w: float) -> void:
			for i in points.size() - 1:
				var a: Vector2 = points[i]
				var b: Vector2 = points[i + 1]
				var side := (b - a).normalized().orthogonal() * w * 0.5
				var on := (b - a).normalized() * w * 0.3
				PropFx.sheet(st, PackedVector2Array([a - side - on, b - side + on, b + side + on, a + side - on]), 0.10, lit, Vector3.ZERO, edge)
		var arc := func(at: Vector2, r: Vector2, from: float, to: float, n: int) -> Array:
			var out := []
			for i in n + 1:
				var a := lerpf(from, to, float(i) / n)
				out.append(at + Vector2(cos(a) * r.x, sin(a) * r.y))
			return out
		if kind == 0:
			stroke.call(arc.call(Vector2(0, 0.26), Vector2(0.15, 0.21), 0.0, TAU, 12), 0.09)
			stroke.call([Vector2(0, 0.05), Vector2(0, -0.5)], 0.11)
			stroke.call([Vector2(-0.27, 0.0), Vector2(0.27, 0.0)], 0.11)
		elif kind == 1:
			stroke.call(arc.call(Vector2(0, -0.12), Vector2(0.46, 0.36), 0.35, PI - 0.35, 8), 0.08)
			stroke.call(arc.call(Vector2(0, 0.16), Vector2(0.46, 0.30), PI + 0.4, TAU - 0.4, 8), 0.08)
			PropFx.sheet(st, PropFx.round_(0.11, 10, Vector2(0, 0.06)), 0.10, lit, Vector3.ZERO, edge)
			stroke.call([Vector2(0.05, -0.14), Vector2(-0.02, -0.42)], 0.07)
			stroke.call([Vector2(0.14, -0.12), Vector2(0.30, -0.36), Vector2(0.42, -0.30)], 0.07)
		elif kind == 2:
			PropFx.sheet(st, PackedVector2Array([Vector2(-0.34, 0.34), Vector2(-0.20, 0.44), Vector2(-0.06, 0.36), Vector2(0.02, 0.18), Vector2(0.44, -0.22), Vector2(0.16, -0.16), Vector2(-0.08, -0.14), Vector2(-0.20, 0.04), Vector2(-0.20, 0.26)]), 0.10, lit, Vector3.ZERO, edge)
			stroke.call([Vector2(-0.02, -0.14), Vector2(-0.02, -0.46), Vector2(-0.18, -0.46)], 0.06)
			stroke.call([Vector2(0.12, -0.14), Vector2(0.12, -0.46), Vector2(-0.02, -0.46)], 0.06)
		elif kind == 3:
			for y in [0.26, 0.0, -0.26]:
				var wave := []
				for i in 9:
					wave.append(Vector2(-0.44 + 0.11 * i, y + (0.07 if i % 2 else -0.07)))
				stroke.call(wave, 0.075)
		else:
			PropFx.sheet(st, PackedVector2Array([Vector2(-0.05, -0.5), Vector2(0.05, -0.5), Vector2(0.10, -0.2), Vector2(0.19, 0.16), Vector2(0.12, 0.40), Vector2(-0.04, 0.5), Vector2(-0.14, 0.36), Vector2(-0.12, 0.0)]), 0.10, lit, Vector3.ZERO, edge))


static func _post() -> ArrayMesh:
	return PropFx.made("jackal_post", func(st: SurfaceTool) -> void:
		var gold := PropFx.paint(GOLD, 0.25)
		PropFx.lathe(st, [[0.30, -0.12, gold], [0.28, -0.06, gold], [0.08, 0.0, gold], [0.045, 0.1, gold], [0.04, 0.66, gold], [0.09, 0.70, PropFx.paint(TEAL, 0.5)], [0.08, 0.80, PropFx.paint(TEAL, 0.5)], [0.0, 0.86, gold]], 12))


static func _beam() -> ArrayMesh:
	return PropFx.made("jackal_beam", func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.66, -0.02), Vector2(0, -0.05), Vector2(0.66, -0.02), Vector2(0.66, 0.03), Vector2(0, 0.06), Vector2(-0.66, 0.03)]), 0.08, PropFx.paint(PALE, 0.35), Vector3(0, 0, 0.05), PropFx.paint(GOLD, 0.2)))


## A pan on its cords, hung from the origin: the heart, or the feather.
static func _pan(kind: int) -> ArrayMesh:
	return PropFx.made("jackal_pan_%d" % kind, func(st: SurfaceTool) -> void:
		var gold := PropFx.paint(GOLD, 0.25)
		PropFx.lathe(st, [[0.0, -0.52, gold], [0.16, -0.50, gold], [0.25, -0.42, PropFx.paint(PALE, 0.4)], [0.23, -0.42, gold], [0.0, -0.46, gold]], 16)
		for i in 3:
			var a := TAU * i / 3.0 + 0.5
			var foot := Vector3(cos(a) * 0.24, -0.42, sin(a) * 0.24)
			var w := Vector3(0.010, 0, 0)
			PropFx.face(st, [-w, w, foot + w, foot - w], PropFx.paint(PALE, 0.5))
		if kind == 0:
			var heart := PropFx.paint("8E2C5C", 0.6)
			PropFx.lathe(st, [[0.0, -0.46, heart], [0.09, -0.36, heart], [0.13, -0.27, heart], [0.10, -0.19, heart], [0.0, -0.17, heart]], 10)
		else:
			PropFx.sheet(st, PackedVector2Array([Vector2(-0.02, -0.46), Vector2(0.02, -0.46), Vector2(0.09, -0.26), Vector2(0.05, -0.08), Vector2(-0.05, -0.12), Vector2(-0.07, -0.28)]), 0.02, PropFx.paint("F6F0E2", 0.5)))


## A broken bit of the scale.
static func _chip() -> ArrayMesh:
	return PropFx.made("jackal_chip", func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.5, -0.12), Vector2(0.3, -0.18), Vector2(0.5, 0.05), Vector2(0.1, 0.2), Vector2(-0.35, 0.14)]), 0.16, PropFx.paint(GOLD, 0.35), Vector3.ZERO, PropFx.paint(OLD, 0.1)))
