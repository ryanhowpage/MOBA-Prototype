extends "res://visuals/fx_kits/ballast.gd"
## Sleeping Giant (Ballast): a hill that gets up. Turf rolls up where he lands,
## field stones and startled birds go with it; the waking wood grows trees and
## the hill village brings its cottages, lamps and sheep. Presentation only:
## reach, timing and warnings are Ballast's own.

const W := preload("res://visuals/fx_kits/skins/worlds.gd")
const Wild := preload("res://visuals/wild_shapes.gd")
const LANTERN := ["8A5A14", "FFC868", "FFF4D8"]
const EARTH := [Color("6A5638"), Color("D8C8A0")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/ballast_sleeping_giant.gdshader")
	motes = false


static func _f(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3)


static func _soil(root: Node3D, puffs: Array, life := 0.75, thick := 0.42) -> void:
	PuffFx.burst(root, EARTH[0], EARTH[1], puffs, life, thick)


## The ground rolling up like a blanket in a ring `r` wide.
static func _roll(root: Node3D, f: int, count: int, r: float, size: float, lean: float, life: float, delay := 0.0) -> void:
	Wild.stand(root, W.turf(f >= 2), Wild.ring(count, r, Vector3.ONE * size, lean, delay), life, {}, 0.02, 0.1)


static func _clods(root: Node3D, count: int, at: Vector3, out: float, up: float, size: float, life := 0.85) -> void:
	Wild.scatter(root, W.clod(), count, at, out, up, size, life)
	Wild.scatter(root, W.boulder(), maxi(count / 3, 2), at, out * 0.8, up * 0.9, size * 0.9, life)


static func _leafy(root: Node3D, count: int, r: float, high: float, size := 0.24, delay := 0.0) -> void:
	Wild.fall(root, Wild.leaf_mesh(), count, r, high, 1.2, size, 0.5, delay)


## What has grown on the hill by now: stones, then trees, then the village.
static func _grown(f: int, i: int) -> Mesh:
	if f == 1 or (f == 2 and i % 3 == 2):
		return W.boulder()
	if f == 2 or i % 2 == 1:
		return W.tree(i % 2)
	return W.cottage(i)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _f(rec)
	match rec.ground:
		"heave", "jettison":
			_roll(root, f, 7, 0.8 * sc, 0.55 * sc, 0.6, 0.5)
			_clods(root, 7, Vector3(0, 0.2, 0), 2.2, 3.2, 0.22 * sc)
			_soil(root, PuffFx.ring(7, 0.5 * sc, 0.7 * sc, 2.4, 0.7), 0.7)
			W.birds(root, 2 + f, 0.6 * sc, 0.9, 0.55)
		"hull_plates":
			_roll(root, f, 7, 1.2 * sc, 0.95 * sc, -0.1, 0.7)
			_soil(root, PuffFx.ring(8, 1.1 * sc, 0.7 * sc, 1.5, 0.4), 0.7)
			W.hoops(root, LANTERN, 1.3 * sc, 0.45, Vector2(1.2, 0.8), 0.16, [0.3 * sc])
		"dead_weight":
			# One long yawn: warm breath rolls out over the ground.
			_soil(root, PuffFx.ring(6, 0.7 * sc, 0.6 * sc, 1.6, 0.3), 0.6)
			W.hoops(root, LANTERN, 1.5 * sc, 0.7, Vector2(0.2, 1.0), 0.14, [1.2 * sc])
		_:
			# Second Haul: ivy climbs him and flowers open in it.
			Wild.stand(root, Wild.vine_mesh(0), Wild.ring(5, 0.72 * sc, Vector3(1.4, 1.5, 1.4) * sc, -0.12), 0.85)
			if f >= 2:
				Wild.swirl(root, Wild.leaf_mesh(), 9, 1.0 * sc, 0.7 * sc, 0.3 * sc, 1.9 * sc, 0.24 * sc, 0.8, 4.0)
			StrandFx.up(root, StrandFx.helix(1.6, 0.75), LANTERN, [[Transform3D(Basis.from_scale(Vector3(1.05, 1.9, 1.05) * sc)), 0.0, 0.2]], 0.75, {"spin": 4.0, "climb": 0.7, "draw_time": 0.3})


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var f := _f(rec)
	var r: float = area.radius
	match rec.ground:
		"hull_plates":
			# A dry stone wall comes up round everyone he holds.
			for k in 2:
				Wild.stand(root, W.boulder() if k == 0 else W.turf(f >= 2), Wild.ring(8, r * 0.85, Vector3.ONE * (0.95 if k == 0 else 0.8), -0.25, 0.03, PI / 8.0 * k), 0.85, {}, 0.0, 0.1)
			_soil(root, PuffFx.ring(12, r * 0.75, 0.8, 0.9, 0.3), 0.8)
			if f >= 2:
				_leafy(root, 10, r * 0.8, 1.6)
		"jettison":
			# The whole hill comes down: a green mound heaves up under it and what
			# lived on it goes flying.
			PropFx.play(root, _mound(), 1, 1.1, r * 2.0, func(_i: int, t: float) -> Transform3D:
				var k := PropFx.pop(t, 1.1, 0.1, 0.3)
				return Transform3D(Basis.from_scale(Vector3(r * 0.52, r * 0.15 * maxf(k, 0.01), r * 0.52) * Vector3(minf(k, 1.0), 1.0, minf(k, 1.0)).max(Vector3.ONE * 0.01)), Vector3.ZERO))
			_roll(root, f, 9, r * 0.52, 1.0, 0.5, 0.95)
			_roll(root, f, 14, r * 0.84, 0.85, 0.75, 0.85, 0.06)
			_clods(root, 16, Vector3(0, 0.5, 0), r * 1.7, 5.6, 0.34, 1.0)
			_soil(root, PuffFx.ring(18, r * 0.5, 1.6, 4.2, 1.2), 1.0)
			W.hoops(root, LANTERN, r * 0.95, 0.45, Vector2(0.15, 1.0), 0.32, [0.25])
			W.birds(root, 3 + 2 * f, r * 0.4, 1.2, 0.7)
			if f >= 2:
				Wild.scatter(root, W.tree(1), 5, Vector3(0, 0.6, 0), r * 1.1, 5.0, 0.8, 1.05)
				_leafy(root, 18, r * 0.8, 2.6, 0.3, 0.1)
			if f == 3:
				W.flock(root, 6, r * 0.25, r * 0.95, 0.62, 1.25)
				Wild.scatter(root, W.cottage(1), 3, Vector3(0, 0.7, 0), r * 0.8, 5.4, 0.62, 1.05)
		_:
			_roll(root, f, 5, r * 0.42, 0.85, 0.5, 0.7)
			_roll(root, f, 10, r * 0.80, 0.75, 0.7, 0.65, 0.05)
			_clods(root, 10, Vector3(0, 0.3, 0), r * 1.6, 4.4, 0.26)
			_soil(root, PuffFx.ring(15, r * 0.55, 1.3, 3.0, 0.8), 0.85)
			W.birds(root, 1 + 2 * f, r * 0.5, 1.0, 0.6)
			if f >= 2:
				_leafy(root, 10, r * 0.7, 1.8)
			if f == 3:
				W.flock(root, 4, r * 0.4, r * 0.95, 0.5, 1.0)


## A low hill of dry grass (never team green) with flowers in it, one unit in radius and one tall.
static func _mound() -> ArrayMesh:
	return PropFx.made("w_mound", func(st: SurfaceTool) -> void:
		W.Stone._ball(st, func(e: float, a: float) -> Array:
			var light := sin(a * 3.0 + e * 4.0) + sin(a * 7.0 - e * 3.0) * 0.5
			return [1.0 + 0.03 * light, W.paint("7F7B45" if light > 0.5 else ("6C6A3B" if light > -0.5 else "5A5A32"), 0.05)], 1.0, Vector3.ZERO, 18, 12, true)
		for i in 16:
			var up := 0.3 + 0.04 * i
			var at := Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * sqrt(1.0 - up * up) + Vector3(0, up, 0)
			PropFx.box(st, at * 1.03, Vector3.ONE * 0.09, W.paint(W.PETALS[i % 4], 0.4)))


## Dead Weight: the meadow falls asleep. Stones, trees or cottages settle on
## the rim, and warm light sinks over everyone inside.
func fill(field, zone: Node3D, rec: Dictionary) -> void:
	var f := _f(rec)
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.3)
	var rim := Wild.ring(9, r * 0.84, Vector3.ONE * (0.6 if f == 1 else 0.85), 0.0, from)
	for i in rim.size():
		Wild.stand(zone, _grown(f, i), [rim[i]], last, {}, 0.02, 0.3)
	Wild.stand(zone, Wild.vine_mesh(1), Wild.ring(12, r * 0.72, Vector3(0.7, 0.34, 0.7), 0.3, from, 0.2), last, {}, 0.05, 0.4)
	_soil(zone, PuffFx.ring(12, r * 0.72, 0.9, -0.8, 0.0, from), 1.0, 0.4)
	if f == 3:
		# Sheep asleep in the grass, breathing slowly.
		PropFx.play(zone, W.sheep(), 3, last + from, r + 1.0, func(i: int, t: float) -> Transform3D:
			var a := TAU * i / 3.0 + 0.8
			var breath := 1.0 + 0.05 * sin(t * 2.2 + i)
			return Transform3D(Basis(Vector3.UP, a * 2.0) * Basis.from_scale(Vector3(1.0, 0.72 * breath, 1.0) * 0.6 * PropFx.pop(t - from, last, 0.3, 0.3)), Vector3(sin(a) * r * 0.58, -0.1, cos(a) * r * 0.58)))
	var hoops := []
	for i in clampi(int((last - 0.2) / 0.42), 1, 12):
		hoops.append([Transform3D(Basis.from_scale(Vector3(r * 0.62, 1, r * 0.62)), Vector3(0, 2.1, 0)), from + 0.42 * i, 0.26])
	StrandFx.up(zone, StrandFx.hoop(), LANTERN, hoops, 0.6, {"climb": -3.3, "strength": 0.75})
	Wild.fall(zone, Wild.leaf_mesh("amber" if f == 1 else "green"), 10, r * 0.6, 2.3, last, 0.22, 0.2, from)


## A field stone with turf round its foot, where Ballast leaves a crate.
func crate_model() -> Node3D:
	var out := Node3D.new()
	AbilityFx._mesh(out, W.boulder(), PropFx._mat({}), Vector3.ZERO, Vector3.ZERO).transform = Transform3D(Basis.from_scale(Vector3(0.95, 1.05, 0.95)), Vector3.ZERO)
	for i in 5:
		var turn := Basis(Vector3.UP, TAU * i / 5.0)
		AbilityFx._mesh(out, W.turf(i % 2 == 0), PropFx._mat({}), Vector3.ZERO, Vector3.ZERO).transform = Transform3D(turn * Basis(Vector3.RIGHT, 0.35) * Basis.from_scale(Vector3.ONE * 0.5), turn * Vector3(0, 0, 0.42))
	return out


## The wall he walks behind while the shield holds.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "hull_plates":
		return
	var f := _f(rec)
	var sc := AbilityFx._scale(u)
	var root := OrbitFx.wear(u, "BallastPlating", float(ev.get("dur", 3.0)), true)
	root.on_break = func(at: Node3D) -> void:
		_clods(at, 9, Vector3(0, 0.5 * sc, 0), 2.4, 2.8, 0.26 * sc)
	W.wear(root, W.boulder(), 6, 1.0 * sc, 0.52 * sc, 0.25)
	W.wear(root, W.turf(f >= 2), 6, 0.95 * sc, 0.55 * sc, 0.25, PI / 6.0)
	if f >= 2:
		W.wear(root, W.tree(1) if f == 2 else W.cottage(0), 3, 1.18 * sc, (0.62 if f == 2 else 0.5) * sc, 0.25, PI / 3.0, 0.05)


func dash(u, rec: Dictionary) -> bool:
	var f := _f(rec)
	var big: float = 1.25 if rec.ground == "jettison" else 1.0
	WakeFx.behind(u, 0.75, func(root: Node3D, way: Vector3, n: int) -> void:
		var s := 1.0 if n % 2 == 0 else -1.0
		var side := way.cross(Vector3.UP) * 0.38 * s
		Wild.stand(root, W.turf(f >= 2), [[Transform3D(Basis(Vector3.UP, atan2(way.x, way.z) + PI + 0.5 * s) * Basis(Vector3.RIGHT, 0.6) * Basis.from_scale(Vector3.ONE * 0.6 * big), side), 0.0]], 0.55, {}, 0.0, 0.1)
		Wild.scatter(root, W.clod(), 3, Vector3(0, 0.2, 0), 1.4, 3.0, 0.2 * big, 0.65)
		_soil(root, PuffFx.ring(3, 0.25, 0.75 * big, 0.9, 0.5), 0.7, 0.42)
		if f >= 2:
			_leafy(root, 3, 0.4, 1.4)
		if f == 3 and n % 2 == 1:
			W.flock(root, 1, 0.3, 1.0, 0.42, 0.9), 1.4)
	return true


## The swing carries on through everyone round the target.
func struck(_ev: Dictionary, u, _target, root: Node3D, rec: Dictionary) -> bool:
	var f := _f(rec)
	var r: float = u.data.passive.radius if u.get("data") != null and u.data.passive != null else 1.5
	AbilityFx.ground_flash(root, rec, r + 0.3, AbilityFx.DAMAGE_EDGE)
	_roll(root, f, 8, r * 0.82, 0.6, 0.65, 0.55)
	SlashFx.cut(root, LANTERN, 4.4, [[SlashFx.at(0.85, r, 0.0, 0.12), 0.0, 1.0]], 0.34, {"body": 0.4})
	_clods(root, 7, Vector3(0, 0.6, 0), 2.6, 3.0, 0.2, 0.65)
	_soil(root, PuffFx.ring(11, r * 0.5, 1.0, 2.6, 0.5), 0.6, 0.38)
	if f == 3:
		W.flock(root, 2, r * 0.3, r, 0.42, 0.9)
	return true


## Basic attack: a fist of turf and stone comes round.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	var f := _f(rec)
	var reach := clampf(gap - 0.1, 0.9, 2.0)
	SlashFx.cut(pivot, LANTERN, 1.9, [[SlashFx.at(0.0, reach, 0.0, 0.3), 0.0, 1.0]], 0.28, {"swell": Vector2(0.85, 1.0), "body": 0.45})
	var at := Vector3(0, 0, reach)
	Wild.scatter(pivot, W.clod(), 5, at, 1.8, 2.0, 0.17, 0.6, 0.06)
	Wild.scatter(pivot, W.boulder(), 2 + f, at, 1.6, 1.6, 0.15, 0.55, 0.06)
	_soil(pivot, [[at, Vector3(0.6, 0.4, 0.3), 0.7, 0.05], [at, Vector3(-0.6, 0.5, 0.3), 0.6, 0.07]], 0.5, 0.35)
	if f >= 2:
		Wild.scatter(pivot, Wild.leaf_mesh(), 3 * f - 2, at, 1.5, 2.2, 0.22, 0.75, 0.06)
	return true


func hit(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> void:
	Wild.scatter(root, W.clod(), 5, Vector3.ZERO, 2.0, 2.4, 0.18 * sc, 0.6)


# ----------------------------------------------------- recall and death

## The hill has been lifted away: a round of bare earth is left, clods and
## leaves come down, and the birds fly after it.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	W.birds(root, 3 + f, 0.6 * sc, 1.5, 0.6)
	Wild.scatter(root, W.clod(), 8, Vector3(0, 1.8, 0) * sc, 0.8, 0.4, 0.2 * sc, 1.0)
	_leafy(root, 6 + 4 * f, 0.9 * sc, 2.4 * sc)
	_soil(root, PuffFx.ring(12, 0.9 * sc, 0.8 * sc, 1.6, 0.4), 0.9)
	W.hoops(root, LANTERN, 1.2 * sc, 0.7, Vector2(1.0, 0.3), 0.12, [0.1])
	return true


## He sits down at 0.58 s and lies down at 1.25 s, and the grass grows over him:
## when the body goes there is a low rise in the ground, with a tree on it.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	W.birds(root, 1 + f, 0.6 * sc, 1.3, 0.55, 0.15)
	_soil(root, PuffFx.ring(10, 0.6 * sc, 0.8 * sc, 1.6, 0.4, 0.56), 0.8)
	_soil(root, PuffFx.ring(13, 0.8 * sc, 0.9 * sc, 1.8, 0.4, 1.22), 0.9)
	_leafy(root, 4 + 2 * f, 0.7 * sc, 1.4 * sc, 0.2 * sc)
	MomentKit.later(root, W.AFTER, func() -> void:
		PropFx.play(root, _mound(), 1, 1.35, 2.5 * sc, func(_i: int, t: float) -> Transform3D:
			var k := smoothstep(0.0, 0.2, t) * clampf((1.35 - t) / 0.4, 0.01, 1.0)
			return Transform3D(Basis.from_scale(Vector3(1.15, 0.5 * maxf(k, 0.01), 0.9) * sc), Vector3.ZERO))
		if f >= 2:
			Wild.stand(root, W.tree(1), [[Transform3D(Basis.from_scale(Vector3.ONE * 0.5 * sc), Vector3(-0.3, 0.42, 0) * sc), 0.2]], 1.1)
		_soil(root, PuffFx.ring(10, 0.8 * sc, 0.7 * sc, 0.9, 0.3), 0.9, 0.35))
	return true
