extends "res://visuals/fx_kits/airlock.gd"
## Every Door's effects: doors in the floor that fly open and slam, keyholes of
## light, and keys that turn in them. Outer Door is a ring of doors that shut
## one after another. Form 1 has painted front doors, form 2 adds carved wood
## with a night forest behind it, and form 3 adds white palace doors that open
## on the stars. Reach and timing are Airlock's own. Presentation only.

const Ring := preload("res://visuals/fx_kits/skins/ring_wall.gd")
## Light through a door, by form: its edge, its body, its heart.
const LIGHT := [["8A5A24", "FFC878", "FFF6E2"], ["7A5A2C", "FFDC8A", "FFFBE6"], ["7A62B8", "F0E2FF", "FFFFFF"]]
## Teal, mustard, cream and plum front doors.
const PAINTS := ["2F8290", "D9A23A", "E8DFCB", "7A56A0"]
const CARVED := 4
const PALACE := 5
## How many doors stand round the ring.
const DOORS := 26

## The form that is being drawn.
var _f := 1


## Every event comes here first, so the pieces below know which form it is.
func own(_ev: Dictionary, _u, rec: Dictionary) -> bool:
	_f = clampi(int(rec.get("skin_form", 1)), 1, 3)
	return false


# --------------------------------------------------------------- the pieces

## The kind of door `n` is in form `f`: each form adds one.
static func kind(n: int, f: int) -> int:
	if f == 3 and n % 3 == 0:
		return PALACE
	if f >= 2 and n % 3 == 1:
		return CARVED
	return [n, n - (n + 1) / 3, n / 3][f - 1] % 4


static func _wood(k: int) -> Color:
	return PropFx.paint(PAINTS[k], 0.14) if k < 4 else (PropFx.paint("6A4630", 0.10) if k == CARVED else PropFx.paint("F2EDE2", 0.16))


## A door leaf one unit wide and one tall, hinged on its left edge at the
## origin and facing +Z. `half` is the lower half of one, for the near side.
static func leaf(k: int, half := false) -> ArrayMesh:
	return PropFx.made("every_leaf_%d_%s" % [k, half], func(st: SurfaceTool) -> void:
		var wood := _wood(k)
		var deep := Color(wood.darkened(0.28), 0.08)
		var brass := PropFx.paint("F0B64A", 0.45)
		PropFx.box(st, Vector3(0.5, 0.5, 0), Vector3(0.97, 0.98, 0.07), wood)
		var rows := [[0.5, 0.62]] if half else [[0.24, 0.32], [0.68, 0.40]]
		for side: float in [-1.0, 1.0]:
			for row: Array in rows:
				if k == PALACE:
					PropFx.box(st, Vector3(0.5, row[0], 0.036 * side), Vector3(0.72, row[1], 0.02), PropFx.paint("E2AE4A", 0.35))
					PropFx.box(st, Vector3(0.5, row[0], 0.042 * side), Vector3(0.62, row[1] - 0.08, 0.02), wood)
				elif k == CARVED and row[0] > 0.4:
					# A lantern-lit pane with a branch across.
					PropFx.box(st, Vector3(0.5, row[0], 0.036 * side), Vector3(0.60, row[1], 0.02), PropFx.paint("FFD27A", 0.8))
					for b: Array in [[-0.5, 0.40], [0.25, 0.50], [0.9, 0.62]]:
						var on: Vector2 = Vector2(sin(b[0]), cos(b[0])) * row[1] * 0.42
						PropFx.sheet(st, PackedVector2Array([Vector2(-0.03, -row[1] * 0.5), Vector2(0.03, -row[1] * 0.5), on + Vector2(0.012, 0), on - Vector2(0.012, 0)]), 0.02, deep, Vector3(0.5, row[0], 0.05 * side))
				else:
					for x: float in [0.28, 0.72]:
						PropFx.box(st, Vector3(x, row[0], 0.036 * side), Vector3(0.30, row[1], 0.02), deep)
			PropFx.box(st, Vector3(0.88, 0.5 if half else 0.46, 0.075 * side), Vector3(0.08, 0.05, 0.08), brass)
			if k < 4 and not half:
				PropFx.box(st, Vector3(0.5, 0.45, 0.045 * side), Vector3(0.26, 0.035, 0.02), brass))


## Its frame, open in the middle: posts and a lintel round a unit square.
static func frame(k: int) -> ArrayMesh:
	return PropFx.made("every_frame_%d" % k, func(st: SurfaceTool) -> void:
		var c := PropFx.paint("E9E0CC", 0.10) if k < 4 else (PropFx.paint("4A3022", 0.08) if k == CARVED else PropFx.paint("E2AE4A", 0.30))
		for x: float in [-0.04, 1.04]:
			PropFx.box(st, Vector3(x, 0.51, 0), Vector3(0.10, 1.02, 0.13), c)
		PropFx.box(st, Vector3(0.5, 1.03, 0), Vector3(1.24, 0.09, 0.16), c)
		if k == PALACE:
			PropFx.sheet(st, PackedVector2Array([Vector2(-0.10, 1.07), Vector2(1.10, 1.07), Vector2(0.5, 1.24)]), 0.12, c)
		elif k == CARVED:
			# Ivy over the corner.
			for i in 6:
				PropFx.sheet(st, PropFx.round_(0.055, 5, Vector2(-0.04 + 0.13 * i * (1.0 if i < 4 else 0.0), 1.06 - (0.13 * (i - 3) if i >= 4 else 0.02 * (i % 2)))), 0.17, PropFx.paint("5E8F86", 0.2)))


## What lies behind an open door in form `f`, a unit square facing +Z: a lit
## hall, a night forest with fireflies, or the stars.
static func beyond(f: int) -> ArrayMesh:
	return PropFx.made("every_beyond_%d" % f, func(st: SurfaceTool) -> void:
		var rows := [["FFE9BE", 1.0], ["FFC878", 0.9], ["E09A4A", 0.6]] if f == 1 else ([["8C7A4A", 0.7], ["2A4660", 0.7], ["16203E", 0.7]] if f == 2 else [["8A6AD8", 0.9], ["3A2A78", 0.8], ["160F38", 0.7]])
		for i in 3:
			PropFx.face(st, [Vector3(0, i / 3.0, 0), Vector3(1, i / 3.0, 0), Vector3(1, (i + 1) / 3.0, 0), Vector3(0, (i + 1) / 3.0, 0)], PropFx.paint(rows[i][0], rows[i][1]))
		if f == 2:
			for x: float in [0.12, 0.34, 0.62, 0.86]:
				PropFx.sheet(st, PackedVector2Array([Vector2(x - 0.035, 0.0), Vector2(x + 0.035, 0.0), Vector2(x + 0.02, 1.0), Vector2(x - 0.02, 1.0)]), 0.01, PropFx.paint("0B1020", 0.2), Vector3(0, 0, 0.01))
		if f >= 2:
			for i in 14:
				var s := 0.018 + 0.016 * RiseFx.odd(i * 5)
				PropFx.sheet(st, PackedVector2Array([Vector2(0, -s), Vector2(s, 0), Vector2(0, s), Vector2(-s, 0)]), 0.01, PropFx.paint("FFF0A8" if f == 2 else "FFFFFF", 1.3), Vector3(0.06 + 0.88 * RiseFx.odd(i * 3), 0.06 + 0.88 * RiseFx.odd(i * 7 + 1), 0.02)))


## A keyhole one unit tall that faces +Z, light in a brass plate.
static func keyhole(f: int) -> ArrayMesh:
	return PropFx.made("every_keyhole_%d" % f, func(st: SurfaceTool) -> void:
		var lit := PropFx.paint(LIGHT[f - 1][2], 1.1)
		var rim := PropFx.paint(["D99A3A", "B98A4A", "F0C264"][f - 1], 0.5)
		var hole := PackedVector2Array()
		for i in 13:
			var a := lerpf(-0.42 * PI, 1.42 * PI, i / 12.0)
			hole.append(Vector2(cos(a), sin(a)) * 0.20 + Vector2(0, 0.20))
		hole.append(Vector2(-0.19, -0.42))
		hole.append(Vector2(0.19, -0.42))
		var out := PackedVector2Array()
		for p in hole:
			out.append((p - Vector2(0, -0.02)) * Vector2(1.45, 1.22) + Vector2(0, -0.02))
		PropFx.sheet(st, out, 0.05, rim)
		PropFx.sheet(st, hole, 0.09, lit))


## A key 1 m long along +Z, its bow at the origin: brass, dark iron, or a
## palace key in gold.
static func key(f: int) -> ArrayMesh:
	return PropFx.made("every_key_%d" % f, func(st: SurfaceTool) -> void:
		var metal := PropFx.paint(["E3A53C", "C9954E", "FFD36A"][f - 1], [0.45, 0.45, 0.7][f - 1])
		var gleam := PropFx.paint(LIGHT[f - 1][1], 1.0)
		PropFx.box(st, Vector3(0, 0, 0.62), Vector3(0.06, 0.06, 0.74), metal)
		PropFx.box(st, Vector3(0, 0, 0.30), Vector3(0.12, 0.12, 0.05), metal)
		for i in 10:
			var a := TAU * i / 10.0
			PropFx.box(st, Vector3(cos(a) * 0.15, 0, 0.12 + sin(a) * 0.15), Vector3(0.075, 0.07, 0.075), metal if i % 5 > 0 or f < 3 else gleam)
		if f == 3:
			for s: float in [-1.0, 1.0]:
				PropFx.box(st, Vector3(0.24 * s, 0, 0.12), Vector3(0.09, 0.07, 0.09), metal)
		for z: float in [0.80, 0.94]:
			PropFx.box(st, Vector3(0.10, 0, z), Vector3(0.17, 0.05, 0.07), metal)
		if f >= 2:
			PropFx.box(st, Vector3(-0.08, 0, 0.94), Vector3(0.13, 0.05, 0.07), metal))


## A firefly or a star, facing +Z.
static func spark(f: int) -> ArrayMesh:
	return PropFx.made("every_spark_%d" % f, func(st: SurfaceTool) -> void:
		var c := PropFx.paint(["FFD98A", "FFEE9A", "FFFFFF"][f - 1], 1.4)
		var o := PackedVector2Array()
		for i in 8:
			var a := TAU * i / 8.0
			o.append(Vector2(sin(a), cos(a)) * (0.5 if i % 2 == 0 else (0.16 if f == 3 else 0.42)))
		PropFx.sheet(st, o, 0.06, c))


## Sparks that drift out of `at` and wander.
static func drift(root: Node3D, f: int, count: int, at: Vector3, out: float, size: float, life := 0.9, way := Vector3.ZERO, delay := 0.0) -> void:
	PropFx.play(root, spark(f), count, life + delay, at.length() + (out + way.length()) * life + 1.5, func(i: int, t: float) -> Transform3D:
		t -= delay
		if t <= 0.0 or t >= life:
			return PropFx.GONE
		var a := TAU * (i + 0.6 * RiseFx.odd(i * 3)) / count
		var slow := (1.0 - exp(-2.6 * t)) / 2.6
		var p := at + (Vector3(cos(a), 0, sin(a)) * out + way) * (0.4 + 0.8 * RiseFx.odd(i * 5)) * slow
		p += Vector3(sin(t * 5.0 + i), 0.0, cos(t * 4.0 + i * 2.0)) * 0.10
		p.y = maxf(p.y + (0.3 + 1.1 * RiseFx.odd(i * 7)) * t, 0.05)
		var k := size * (0.6 + 0.8 * RiseFx.odd(i * 11)) * smoothstep(0.0, 0.08, t) * smoothstep(life, life * 0.6, t) * (0.7 + 0.3 * sin(t * 14.0 + i * 3.0))
		return Transform3D(Ring.TOWARD * Basis.from_scale(Vector3.ONE * maxf(k, 0.001)), p), {"glow": 1.2}).cast_shadow = Ring.NO_SHADOW


## Doors at `spots`, each [Transform3D of its foot, +Z where it faces; width;
## height; kind; delay]: they are there, fly open, and slam at `slam` of
## `life`. Lay the transform flat (see floor_at) for a door in the floor.
static func doors(root: Node3D, f: int, spots: Array, life: float, slam := 0.62, wide := 1.9) -> void:
	var late := 0.0
	var far := 0.0
	for s: Array in spots:
		late = maxf(late, s[4])
		far = maxf(far, s[0].origin.length() + s[1] + s[2])
	var at := func(s: Array, t: float) -> Transform3D:
		t -= s[4]
		var k := smoothstep(0.0, 0.05, t) * smoothstep(life, life - 0.07, t)
		if k <= 0.001:
			return PropFx.GONE
		# The slam shakes it.
		var hop := 1.0 + 0.07 * sin(minf((t / life - slam) * life * 28.0, PI)) * Ring.step(slam, t / life)
		var place: Transform3D = s[0]
		return place * Transform3D(Basis.from_scale(Vector3(s[1] * k * hop, s[2] * k * hop, minf(s[1], 0.8))), Vector3(-0.5 * s[1] * k * hop, 0, 0))
	PropFx.play(root, beyond(f), spots.size(), life + late, far, func(i: int, t: float) -> Transform3D:
		return at.call(spots[i], t) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.03)), {"glow": 1.1}).cast_shadow = Ring.NO_SHADOW
	var kinds := {}
	for i in spots.size():
		kinds.get_or_add(spots[i][3], []).append(i)
	for k: int in kinds:
		var mine: Array = kinds[k]
		PropFx.play(root, frame(k), mine.size(), life + late, far, func(n: int, t: float) -> Transform3D:
			return at.call(spots[mine[n]], t)).cast_shadow = Ring.NO_SHADOW
		PropFx.play(root, leaf(k), mine.size(), life + late, far, func(n: int, t: float) -> Transform3D:
			var s: Array = spots[mine[n]]
			var u: float = (t - s[4]) / life
			var fall := clampf((u - slam + 0.10) / 0.10, 0.0, 1.0)
			var open := wide * smoothstep(0.02, 0.22, u) * (1.0 - fall * fall)
			var place: Transform3D = at.call(s, t)
			# Swung in a frame that isn't squashed, so the leaf keeps its width.
			var size := place.basis.get_scale()
			if size.x < 0.002:
				return PropFx.GONE
			return Transform3D(place.basis.orthonormalized() * Basis(Vector3.UP, -open) * Basis.from_scale(size), place * Vector3(0, 0, 0.05)))


## Where a door in the floor lies: its middle at `at`, its head along `way`.
static func floor_at(at: Vector3, way: Vector3, tall: float) -> Transform3D:
	var lie := Basis.looking_at(way, Vector3.UP) * Ring.FLAT
	return Transform3D(lie, at + Vector3.UP * 0.07 - way * tall * 0.5)


## Light that stands up out of open floor doors.
func _shine(root: Node3D, spots: Array, high: float, life: float) -> void:
	var jets := []
	for s: Array in spots:
		var place: Transform3D = s[0]
		jets.append([place * Vector3(0, s[2] * 0.5, 0), s[1] * 0.8, high, s[4] + 0.03, Vector3.UP])
	JetFx.burst(root, LIGHT[_f - 1], jets, life)


## A keyhole of light at `at` (`turn` faces it) that a key goes into and turns.
func _unlock(root: Node3D, at: Vector3, turn: Basis, size: float, life: float, delay := 0.0, with_key := true) -> void:
	PropFx.play(root, keyhole(_f), 1, life + delay, at.length() + size + 1.0, func(_i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t - delay, life, 0.08, 0.10)
		return Transform3D(turn * Basis.from_scale(Vector3.ONE * size * k), at) if k > 0.001 else PropFx.GONE, {"glow": 1.1}).cast_shadow = Ring.NO_SHADOW
	if with_key:
		PropFx.play(root, key(_f), 1, life + delay, at.length() + size * 3.0, func(_i: int, t: float) -> Transform3D:
			t -= delay
			var k := PropFx.pop(t, life, 0.06, 0.08)
			if k <= 0.001:
				return PropFx.GONE
			var u := t / life
			var into := smoothstep(0.0, 0.30, u)
			var spin := (PI / 2.0) * smoothstep(0.42, 0.62, u)
			return Transform3D(turn * Basis(Vector3.UP, PI) * Basis(Vector3.BACK, spin) * Basis.from_scale(Vector3.ONE * size * 1.1 * k), at + turn.z * size * lerpf(1.9, 0.95, into)), {"metal": 0.4, "rough": 0.4}).cast_shadow = Ring.NO_SHADOW


# --------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_f = clampi(int(rec.get("skin_form", 1)), 1, 3)
	match rec.ground:
		"pressure_slit":
			pass
		"sealed_off":
			_unlock(root, Vector3(0, 0.08, 0), Ring.FLAT, 1.1 * sc, 0.55, 0.0, false)
			StrandFx.up(root, StrandFx.hoop(), LIGHT[_f - 1], [[Transform3D(Basis.from_scale(Vector3.ONE * 0.9 * sc), Vector3(0, 0.1, 0)), 0.0, 0.14]], 0.45, {"swell": Vector2(1.3, 1.0)})
		"vacuum_lane":
			# It steps off through a door in the floor.
			var spots := [[floor_at(Vector3.ZERO, Vector3(0, 0, -1), 1.5 * sc), 1.0 * sc, 1.5 * sc, kind(_f + 2, _f), 0.0]]
			doors(root, _f, spots, 0.55)
			_shine(root, spots, 1.0 * sc, 0.35)
		_:
			StrandFx.up(root, StrandFx.hoop(), LIGHT[_f - 1], [[Transform3D(Basis.from_scale(Vector3.ONE * 1.0 * sc), Vector3(0, 0.08, 0)), 0.0, 0.16]], 0.4, {"swell": Vector2(0.4, 1.0)})
	drift(root, _f, 4 + 3 * _f, Vector3(0, 0.7, 0) * sc, 1.4, 0.10 * sc, 0.8)


## The door on its back opens and lets its light out; the slam brings down a
## door before it.
func cycle(root: Node3D, way: Vector3, sc: float, slam: bool) -> void:
	var back := _along(root, way)
	var jets := []
	for i in 6:
		var a := TAU * i / 6.0
		jets.append([Vector3(cos(a) * 0.3, 1.25 + sin(a) * 0.35, -0.35) * sc, 0.45 * sc, (1.0 + 0.4 * RiseFx.odd(i)) * sc, 0.02 * i, Vector3(cos(a) * 0.35, 0.15 + 0.3 * sin(a), -1.0)])
	JetFx.burst(back, LIGHT[_f - 1], jets, 0.4)
	drift(back, _f, 4 + 4 * _f, Vector3(0, 1.2, -0.5) * sc, 0.8, 0.10 * sc, 0.8, Vector3(0, 0.2, -2.5))
	if slam:
		_unlock(back, Vector3(0, 0.08, 1.0) * sc, Ring.FLAT, 0.9 * sc, 0.5, 0.12)


## Pressure Cut: a key as long as the cut goes in and turns, and the doors it
## passes over in the floor slam one after another.
func cut(root: Node3D, way: Vector3, far: float, wide := 1.0) -> void:
	var lane := _along(root, way)
	var blade := Blade.new()
	blade.far = far
	blade.wide = wide
	lane.add_child(blade)
	for m in blade._mats:
		m.set_shader_parameter("mid", Color(LIGHT[_f - 1][1]))
	PropFx.play(lane, key(_f), 1, 0.42, far + 1.5, func(_i: int, t: float) -> Transform3D:
		var go := 1.0 - pow(1.0 - clampf(t / 0.09, 0.0, 1.0), 2.0)
		var k := smoothstep(0.42, 0.34, t)
		var long := far * 0.86
		var spin := PI / 2.0 * smoothstep(0.12, 0.20, t)
		return Transform3D(Basis(Vector3.BACK, spin) * Basis.from_scale(Vector3(maxf(1.7 * k, 0.001), maxf(1.7 * k, 0.001), maxf(long * go, 0.01))), Vector3(0, 0.85, 0.3)), {"metal": 0.4, "rough": 0.4}).cast_shadow = Ring.NO_SHADOW
	var spots := []
	var n := 3 if _f < 3 else 4
	for i in n:
		var z := far * (i + 0.65) / n
		spots.append([floor_at(Vector3(0, 0, z), Vector3(1.0 if i % 2 == 0 else -1.0, 0, 0), wide * 0.92), far / n * 0.74, wide * 0.92, kind(i + 3 - _f, _f), 0.03 + 0.055 * i])
	doors(lane, _f, spots, 0.42)
	_shine(lane, spots, 0.7, 0.3)
	_unlock(lane, Vector3(0, 0.85, far + 0.05), Basis(Vector3.UP, PI), 0.6, 0.34, 0.06, false)
	drift(lane, _f, 5 + 4 * _f, Vector3(0, 0.6, far * 0.5), 1.6, 0.10, 0.75, Vector3(0, 0, 2.5), 0.08)


## Overpressure's fuse: a keyhole lights up under its target and a key comes
## down and turns in it.
func pressurize(root: Node3D, sc: float, secs: float) -> void:
	_unlock(root, Vector3(0, 0.09, 0), Ring.FLAT, 1.7 * sc, secs + 0.12)
	StrandFx.up(root, StrandFx.hoop(), LIGHT[_f - 1], [
		[Transform3D(Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3(0, 0.12, 0)), 0.0, 0.14],
	], secs + 0.05, {"swell": Vector2(2.0, 0.8)})


## The breach: every door round it flies open at once, out to the real edge,
## and slams.
func breach(root: Node3D, r: float, rec: Dictionary) -> void:
	_f = clampi(int(rec.get("skin_form", _f)), 1, 3)
	AbilityFx.flash(root, Vector3(0, 0.9, 0), Color(LIGHT[_f - 1][2]), 1.0, 0.14)
	AbilityFx.ground_flash(root, rec, r, rec.accent).set_shader_parameter("edge_width", 0.018)
	StrandFx.up(root, StrandFx.hoop(), LIGHT[_f - 1], [
		[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.97), Vector3(0, 0.12, 0)), 0.0, 0.2],
	], 0.5, {"swell": Vector2(0.15, 1.0)})
	var spots := []
	var count: int = [7, 9, 11][_f - 1]
	var tall := r * 0.40
	for i in count:
		var a := TAU * (i + 0.5) / count
		var way := Vector3(sin(a), 0, cos(a))
		spots.append([floor_at(way * r * 0.72, way, tall), minf(TAU * r * 0.52 / count * 0.78, 1.15), tall, kind(i, _f), 0.012 * i])
	doors(root, _f, spots, 0.66, 0.60, 2.1)
	_shine(root, spots, 1.3, 0.45)
	var jets := []
	for i in 10:
		var a := TAU * i / 10.0
		jets.append([Vector3(sin(a), 0.4, cos(a)) * 0.6, 0.6, r * 0.55, 0.0, Vector3(sin(a), 0.2, cos(a))])
	JetFx.burst(root, LIGHT[_f - 1], jets, 0.4)
	drift(root, _f, 8 + 7 * _f, Vector3(0, 0.6, 0), r * 1.9, 0.13, 1.0)


## Vent Drag: a door stands open where the target was, the light behind it
## pours the way the target is pulled, and another falls shut at the end.
func vacuum(root: Node3D, way: Vector3, pull: float, sc: float) -> void:
	var lane := _along(root, way)
	doors(lane, _f, [[Transform3D(Basis.IDENTITY, Vector3(0, 0.02, -1.5 * sc)), 1.05 * sc, 1.7 * sc, kind(3 - _f + 1, _f), 0.0]], 0.62, 0.55)
	var far := pull + 1.5
	var streams := []
	for i in 7:
		var a := TAU * (i + 0.5) / 7.0
		var foot := Vector3(cos(a) * 0.42 * sc, (0.85 + sin(a) * 0.6) * sc, -1.4 * sc)
		streams.append([foot, 0.7 * sc, far * (0.8 + 0.25 * RiseFx.odd(i)), 0.05 + 0.04 * RiseFx.odd(i * 5), Vector3(foot.x * 0.4, 0, far)])
	JetFx.burst(lane, LIGHT[_f - 1], streams, 0.45)
	drift(lane, _f, 8 + 5 * _f, Vector3(0, 0.6 * sc, -1.2), 0.9, 0.11, 0.7, Vector3(0, 0, 7.0), 0.05)
	var spots := [[floor_at(Vector3(0, 0, pull), Vector3(0, 0, 1), 1.5 * sc), 1.05 * sc, 1.5 * sc, kind(_f + 2, _f), 0.10]]
	doors(lane, _f, spots, 0.55, 0.5)
	_shine(lane, spots, 0.9 * sc, 0.3)


func rush(u) -> void:
	var f := _f
	WakeFx.behind(u, 0.7, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.35 if n % 2 == 0 else -0.35)
		JetFx.burst(root, LIGHT[f - 1], [[side + Vector3(0, 0.8, 0), 0.6, 1.3, 0.0, way]], 0.35)
		drift(root, f, 2 + f, side + Vector3(0, 0.7, 0), 0.8, 0.10, 0.6, way * 2.0))


func hit(root: Node3D, rec: Dictionary, sc: float, u, _src) -> void:
	_f = clampi(int(rec.get("skin_form", 1)), 1, 3)
	var seals = u.get_node_or_null("AirlockIsolation")
	if seals != null and seals.visible:
		seals.clamp_down()
	_unlock(root, Ring.TOWARD.z * 0.5 * sc, Ring.TOWARD, 0.72 * sc, 0.36, 0.0, rec.ground != "vacuum_lane")
	drift(root, _f, 3 + 3 * _f, Ring.TOWARD.z * 0.4 * sc, 2.4, 0.10 * sc, 0.6)


## A basic attack: the key's teeth catch, and a small keyhole lights up.
func shot_landed(root: Node3D, rec: Dictionary, _u) -> bool:
	_f = clampi(int(rec.get("skin_form", 1)), 1, 3)
	_unlock(root, Ring.TOWARD.z * 0.4, Ring.TOWARD, 0.45, 0.26, 0.0, false)
	drift(root, _f, 2 + 2 * _f, Vector3.ZERO, 1.8, 0.09, 0.5)
	return true


func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	_f = clampi(int(rec.get("skin_form", 1)), 1, 3)
	var reach := maxf(gap, 0.9)
	StrokeFx.sweep(pivot, LIGHT[_f - 1], 1.9, 0.24, [[StrokeFx.at(Vector3.ZERO, reach, 0.0, 0.35), 0.0]], 0.26, {"cover": 0.35})
	var hole := Node3D.new()
	hole.position = Vector3(0, 0, reach * 0.9)
	pivot.add_child(hole)
	# Toward the camera, whichever way the blow goes.
	hole.basis = pivot.global_basis.orthonormalized().inverse() * Ring.TOWARD if pivot.is_inside_tree() else Ring.TOWARD
	_unlock(hole, Vector3(0, 0, 0.4), Basis.IDENTITY, 0.45, 0.26, 0.04, false)
	drift(pivot, _f, 1 + 2 * _f, Vector3(0, 0, reach * 0.8), 1.2, 0.09, 0.5)
	return true


func struck(_ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	if target.team == u.team:
		return true
	_f = clampi(int(rec.get("skin_form", 1)), 1, 3)
	_unlock(root, Vector3(0, 0.09, 0), Ring.FLAT, 1.3, 0.6)
	StrandFx.up(root, StrandFx.hoop(), LIGHT[_f - 1], [[Transform3D(Basis.from_scale(Vector3.ONE * 0.95), Vector3(0, 0.12, 0)), 0.0, 0.14]], 0.5, {"swell": Vector2(2.0, 1.0)})
	return true


# ------------------------------------------------------------- Outer Door

## The little lamp over a door.
static func lamp(hex: String, lit: float) -> ArrayMesh:
	return PropFx.made("every_lamp_" + hex, func(st: SurfaceTool) -> void:
		var c := PropFx.paint(hex, lit)
		PropFx.lathe(st, [[0.0, 0.0, c], [0.5, 0.12, c], [0.42, 0.55, c], [0.0, 0.75, c]], 8))


func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if not thing is AirlockFx.DoorWall:
		return super(thing, root, rec)
	var f := clampi(int(rec.get("skin_form", 1)), 1, 3)
	var r: float = thing.radius
	var step_ := PropFx.paint(["B8AC98", "5A4030", "EFE8DA"][f - 1], 0.06)
	var top := PropFx.paint(["D8CDB8", "7A5840", "E2AE4A"][f - 1], 0.12)
	Ring.foot(thing, "every_foot_%d" % f, [[1.0, 0.0, step_], [1.0, 0.22, top], [-1.0, 0.22, top], [-1.0, 0.0, step_]], 0.06, 0.18)
	var wide := TAU * r / DOORS
	var tall := func(i: float) -> float: return lerpf(1.42, 0.40, Ring.near(i, DOORS))
	# The threshold of door i, in the middle of its place on the ring.
	var place := func(i: int, inset: float) -> Transform3D:
		var at := Ring.spot(i, DOORS, r)
		return Transform3D(at.basis * Basis.from_scale(Vector3(wide * inset, tall.call(i), 1.0)), at * Vector3(-0.5 * wide * inset, 0.2, 0))
	var frames := {}
	for i in DOORS:
		frames.get_or_add(kind(i, f), []).append(i)
	for k: int in frames:
		var mine: Array = frames[k]
		Ring.stand(thing, frame(k), mine.size(), 0.0, func(n: int) -> Transform3D: return place.call(mine[n], 0.84))
		for low in 2:
			var those := mine.filter(func(i: int) -> bool: return (Ring.near(i, DOORS) > 0.55) == (low == 1))
			if those.is_empty():
				continue
			PropFx.play(thing, leaf(k, low == 1), those.size(), Ring.STANDS, r + 2.5, func(n: int, _t: float) -> Transform3D:
				var i: int = those[n]
				var up := Ring.up(thing)
				if up <= 0.001:
					return PropFx.GONE
				# They fall shut one after another, round both sides from the far
				# one, and all fly open at the end.
				var turn := minf(i, DOORS - i) / float(DOORS) * 2.0
				var shut := clampf((thing._t - 0.12 - 0.30 * turn) / 0.09, 0.0, 1.0)
				var open := 1.7 * (1.0 - shut * shut) + 1.9 * smoothstep(0.0, 0.14, thing._opening)
				var at: Transform3D = place.call(i, 0.84)
				var size := Vector3(wide * 0.84, tall.call(i) * up, 1.0)
				return Transform3D(at.basis.orthonormalized() * Basis(Vector3.UP, -open) * Basis.from_scale(size), at.origin * Vector3(1, up, 1)))
	Ring.lamps(thing, lamp(LIGHT[f - 1][1], 1.0), lamp("FF9A1F", 1.3), DOORS, 0.0, func(i: int) -> Transform3D:
		var at := Ring.spot(i, DOORS, r)
		return Transform3D(at.basis * Basis.from_scale(Vector3.ONE * 0.22), at.origin + Vector3.UP * (0.2 + tall.call(i) * 1.07)))
	if f >= 2:
		# Fireflies over the doors, or stars.
		var n := 16 if f == 2 else 24
		PropFx.play(thing, spark(f), n, Ring.STANDS, r + 2.5, func(i: int, t: float) -> Transform3D:
			var up := clampf(Ring.up(thing), 0.0, 1.0)
			if up <= 0.01:
				return PropFx.GONE
			var a := PI * (i + 0.5) / n + PI + 0.05 * sin(t * 1.3 + i)
			var y := 1.75 + 0.55 * RiseFx.odd(i * 7) + 0.14 * sin(t * 2.1 + i * 2.0)
			var k := (0.11 if f == 2 else 0.15) * (0.6 + 0.4 * sin(t * 5.0 + i * 1.7)) * up
			return Transform3D(Ring.TOWARD * Basis.from_scale(Vector3.ONE * maxf(k, 0.001)), Vector3(cos(a), 0, sin(a)) * (r + 0.35 * RiseFx.odd(i * 3)) + Vector3.UP * y), {"glow": 1.2}).cast_shadow = Ring.NO_SHADOW
	return true


func door_shut(root: Node3D, r: float) -> void:
	_air(root, PuffFx.ring(26, r * 1.03, 0.8, 1.5, 0.7, 0.14), 0.7, 0.4)
	_unlock(root, Vector3(0, 0.07, 0), Ring.FLAT, 1.9, 0.75, 0.10)
	drift(root, _f, 6 + 5 * _f, Vector3(0, 0.4, 0), 3.4, 0.12, 1.0)


## All of them fly open and the light behind them falls out over the deck.
func door_opened(root: Node3D, r: float) -> void:
	var jets := []
	for i in 18:
		var a := TAU * (i + 0.5) / 18.0
		var way := Vector3(cos(a), 0, sin(a))
		jets.append([way * r * 1.02 + Vector3(0, 0.45, 0), 0.8, 1.9, 0.03 + 0.05 * RiseFx.odd(i), way + Vector3.UP * 0.12])
	JetFx.burst(root, LIGHT[_f - 1], jets, 0.5)
	_air(root, PuffFx.ring(18, r * 0.95, 0.9, 4.0, 0.5, 0.05), 0.6, 0.3)
	for i in 6:
		var a := TAU * i / 6.0
		drift(root, _f, 2 + 2 * _f, Vector3(cos(a) * r, 0.7, sin(a) * r), 0.8, 0.12, 0.9, Vector3(cos(a), 0, sin(a)) * 3.0)


# ------------------------------------------------------------ recall, death

## The door is shut and folded to a line, and the light under it is out: the
## line draws in to a keyhole, which goes dark.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_f = clampi(int(rec.get("skin_form", 1)), 1, 3)
	RayFx.light(root, LIGHT[_f - 1], [RayFx.column(Vector3.ZERO, 0.10 * sc, 1.9 * sc)], 0.28, {"floor": 0.5})
	_unlock(root, Vector3(0, 0.95 * sc, 0), Ring.TOWARD, 0.75 * sc, 0.6, 0.12, false)
	StrandFx.up(root, StrandFx.hoop(), LIGHT[_f - 1], [[Transform3D(Basis.from_scale(Vector3.ONE * 1.1 * sc), Vector3(0, 0.08, 0)), 0.0, 0.14]], 0.5, {"swell": Vector2(1.0, 0.1), "taper": 0.0})
	drift(root, _f, 4 + 4 * _f, Vector3(0, 0.9, 0) * sc, 1.0, 0.11 * sc, 1.0, Vector3.ZERO, 0.15)
	return true


## Every door swings open and shut once, and when it has sat down against the
## big one, a last door in the floor opens under it, takes it in, and slams.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_f = clampi(int(rec.get("skin_form", 1)), 1, 3)
	var ring := []
	var count: int = [4, 5, 6][_f - 1]
	for i in count:
		var a := TAU * (i + 0.5) / count
		var way := Vector3(sin(a), 0, cos(a))
		ring.append([floor_at(way * 1.5 * sc, way, 0.95 * sc), 0.62 * sc, 0.95 * sc, kind(i, _f), 0.04 * i])
	doors(root, _f, ring, 0.62, 0.7)
	_shine(root, ring, 0.6 * sc, 0.4)
	_air(root, PuffFx.ring(8, 0.7 * sc, 0.6, 1.4, 0.5, 0.66), 0.5, 0.35)
	var last := [[floor_at(Vector3.ZERO, Vector3(0, 0, -1), 2.3 * sc), 1.55 * sc, 2.3 * sc, [0, CARVED, PALACE][_f - 1], 1.56]]
	doors(root, _f, last, 0.95, 0.52)
	_shine(root, last, 1.2 * sc, 0.5)
	drift(root, _f, 6 + 5 * _f, Vector3(0, 0.3, 0) * sc, 1.3, 0.12 * sc, 1.1, Vector3.ZERO, 1.62)
	return true


func warm_extra(target: Node3D, rec: Dictionary) -> void:
	for f in 3:
		_f = f + 1
		_unlock(target, Vector3.UP, Ring.TOWARD, 0.6, 0.4)
		doors(target, _f, [[floor_at(Vector3.ZERO, Vector3(0, 0, -1), 1.0), 0.7, 1.0, [0, CARVED, PALACE][f], 0.0]], 0.4)
	super(target, rec)
