extends RefCounted
## Shapes for the effects of Hoo-Ahn's skins (Say Cheese, The Wooden Horse,
## Deep Field), and what stands beside it for as long as something lasts.

const WOOD := {"rough": 0.75, "glow": 1.3}
const BRONZE := {"rough": 0.34, "metal": 0.45, "glow": 1.4}
const PAPER := {"rough": 0.9, "glow": 1.2}


## Keeps a thing on Voyager `u` while `on` is true: build(root) makes it once,
## and it shrinks away when `on` ends. `look` is the Voyager's own dictionary
## and `key` the thing's name in it. With `stays` it keeps to the spot in the
## world where it was made.
static func while_on(look: Dictionary, key: String, on: bool, u: Node3D, build: Callable, stays := false) -> void:
	var have = look.get(key)
	if not on:
		if is_instance_valid(have):
			var tw: Tween = have.create_tween()
			tw.tween_property(have, "scale", Vector3.ONE * 0.01, 0.18).set_ease(Tween.EASE_IN)
			tw.tween_callback(have.queue_free)
		look.erase(key)
		return
	if is_instance_valid(have):
		return
	var root := Node3D.new()
	root.name = key.capitalize().replace(" ", "")
	u.add_child(root)
	if stays:
		root.top_level = true
		root.global_transform = Transform3D(Basis(Vector3.UP, u.global_rotation.y), u.global_position)
	look[key] = root
	build.call(root)


## `count` of `mesh` standing in a ring `r` wide at height `y`, their front (+Z)
## outward, that swing in and then drift round `spin` radians a second.
static func round_(root: Node3D, mesh: Mesh, count: int, r: float, y: float, size: float, life: float, spin: float, look := {}, wave := 0.0) -> void:
	PropFx.play(root, mesh, count, life, r + y + 1.0, func(i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t - 0.03 * i, life, 0.16)
		if k <= 0.0:
			return PropFx.GONE
		var a := TAU * i / count + t * spin
		var far := r * (1.0 + 0.7 * exp(-9.0 * maxf(t - 0.03 * i, 0.0)))
		return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * size * k), Vector3(sin(a) * far, y + wave * sin(t * 1.7 + i * 2.1), cos(a) * far)), look)


# ----------------------------------------------------------------- Say Cheese

## A photo card, its picture still blank, one unit tall and facing +Z.
static func card() -> ArrayMesh:
	return PropFx.made("siege_card", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3.ZERO, Vector3(0.82, 1.0, 0.03), PropFx.paint("FFF8E8", 0.25))
		for s in [1.0, -1.0]:
			PropFx.box(st, Vector3(0, 0.08, 0.018 * s), Vector3(0.66, 0.68, 0.01), PropFx.paint("C4AC8A", 0.15)))


## A curved piece of flashbulb glass standing on y = 0, one unit tall.
static func glass() -> ArrayMesh:
	return PropFx.made("siege_glass", func(st: SurfaceTool) -> void:
		var n := 5
		for i in n:
			var a := (i / float(n) - 0.5) * 1.3
			var b := ((i + 1) / float(n) - 0.5) * 1.3
			var high := [0.62, 1.0, 0.78, 0.9, 0.48]
			var lit := PropFx.paint(["F2E6D0", "FFFDF4", "EBDCC0", "FFF6E0", "E2D2B4"][i], 0.35)
			var v := [Vector3(sin(a) * 0.5, 0, cos(a) * 0.5 - 0.4), Vector3(sin(a) * 0.36, high[i], cos(a) * 0.36 - 0.4), Vector3(sin(b) * 0.36, high[i] * 0.8, cos(b) * 0.36 - 0.4), Vector3(sin(b) * 0.5, 0, cos(b) * 0.5 - 0.4)]
			PropFx.face(st, v, lit)
			v.reverse()
			PropFx.face(st, v, lit.darkened(0.12)))


## One leg of a camera tripod: two rails and a brass shoe, from its foot at the
## origin up Y, one unit long.
static func leg() -> ArrayMesh:
	return PropFx.made("siege_leg", func(st: SurfaceTool) -> void:
		for s in [1.0, -1.0]:
			PropFx.box(st, Vector3(0.055 * s, 0.56, 0), Vector3(0.05, 0.88, 0.06), PropFx.paint("A06B3A", 0.05))
		PropFx.box(st, Vector3(0, 0.10, 0), Vector3(0.10, 0.22, 0.08), PropFx.paint("7A4C26", 0.03), 0.9)
		PropFx.box(st, Vector3(0, 0.62, 0), Vector3(0.18, 0.05, 0.08), PropFx.paint("D8AE58", 0.12))
		PropFx.box(st, Vector3(0, 0.98, 0), Vector3(0.18, 0.08, 0.10), PropFx.paint("D8AE58", 0.12)))


## A corner of a picture frame, its corner at the origin and its arms one unit
## long along +X and +Z, lying flat.
static func corner() -> ArrayMesh:
	return PropFx.made("siege_corner", func(st: SurfaceTool) -> void:
		var c := PropFx.paint("FFF4DC", 1.1)
		PropFx.box(st, Vector3(0.5, 0, 0.06), Vector3(1.0, 0.04, 0.2), c)
		PropFx.box(st, Vector3(0.06, 0, 0.5), Vector3(0.24, 0.04, 1.0), c))


# ----------------------------------------------------------- The Wooden Horse

## A long square bronze nail, point toward +Y, one unit long.
static func nail() -> ArrayMesh:
	return PropFx.made("siege_nail", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, -0.46, 0), Vector3(0.26, 0.08, 0.26), PropFx.paint("E8B45C", 0.12), 0.7)
		PropFx.box(st, Vector3(0, -0.05, 0), Vector3(0.12, 0.76, 0.12), PropFx.paint("C98A3E", 0.08), 0.75)
		PropFx.box(st, Vector3(0, 0.41, 0), Vector3(0.09, 0.18, 0.09), PropFx.paint("F2CC82", 0.25), 0.05))


## A broken plank standing on y = 0, one unit tall, split at its top.
static func plank() -> ArrayMesh:
	return PropFx.made("siege_plank", func(st: SurfaceTool) -> void:
		var out := PackedVector2Array([Vector2(-0.21, 0), Vector2(0.21, 0), Vector2(0.21, 0.80), Vector2(0.12, 1.0), Vector2(0.05, 0.78), Vector2(-0.06, 0.93), Vector2(-0.13, 0.70), Vector2(-0.21, 0.84)])
		PropFx.sheet(st, out, 0.10, PropFx.paint("B98A55", 0.05), Vector3.ZERO, PropFx.paint("E9C690", 0.10))
		for y in [0.18, 0.58]:
			for s in [1.0, -1.0]:
				PropFx.box(st, Vector3(0, y, 0.055 * s), Vector3(0.05, 0.05, 0.02), PropFx.paint("E8B45C", 0.2)))


## A few blades of straw, one unit long along Y.
static func straw() -> ArrayMesh:
	return PropFx.made("siege_straw", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, 0, 0), Vector3(0.05, 1.0, 0.05), PropFx.paint("E8CC7E", 0.15), 0.5)
		PropFx.box(st, Vector3(0.10, -0.08, 0.04), Vector3(0.04, 0.7, 0.04), PropFx.paint("CDA95A", 0.10), 0.5))


## A round bronze shield one unit across, its face toward +Z: a dark field, a
## bright rim and a boss.
static func shield() -> ArrayMesh:
	return PropFx.made("siege_shield", func(st: SurfaceTool) -> void:
		var rim := PropFx.paint("E6B25A", 0.16)
		var field := PropFx.paint("9C6A30", 0.05)
		var pale := PropFx.paint("F4D08A", 0.30)
		var rows := [[0.50, 0.0, rim], [0.50, 0.03, rim], [0.43, 0.06, field], [0.28, 0.10, pale], [0.24, 0.11, field], [0.12, 0.13, pale], [0.07, 0.19, pale], [0.001, 0.21, pale]]
		_turned(st, rows, 22))


## A lathed shape whose axis is +Z, open at the back, with a plain back plate.
static func _turned(st: SurfaceTool, rows: Array, sides: int) -> void:
	for k in rows.size() - 1:
		for i in sides:
			var a := TAU * i / sides
			var b := TAU * (i + 1) / sides
			var p := func(r: float, z: float, w: float) -> Vector3: return Vector3(cos(w) * r, sin(w) * r, z)
			PropFx.face(st, [p.call(rows[k + 1][0], rows[k + 1][1], a), p.call(rows[k + 1][0], rows[k + 1][1], b), p.call(rows[k][0], rows[k][1], b), p.call(rows[k][0], rows[k][1], a)], rows[k][2])
	var back := []
	for i in sides:
		var a := TAU * i / sides
		back.append(Vector3(cos(a), sin(a), 0) * float(rows[0][0]))
	PropFx.face(st, back, (rows[0][2] as Color).darkened(0.4))


## A bronze ship's anchor one unit tall, its flukes at y = 0 and the ring at
## the top.
static func anchor() -> ArrayMesh:
	return PropFx.made("siege_anchor", func(st: SurfaceTool) -> void:
		var low := PropFx.paint("A87434", 0.06)
		var high := PropFx.paint("EDBE6C", 0.18)
		PropFx.box(st, Vector3(0, 0.46, 0), Vector3(0.10, 0.84, 0.10), low, 0.8)
		PropFx.box(st, Vector3(0, 0.74, 0), Vector3(0.46, 0.07, 0.07), PropFx.paint("9A6B45", 0.04))
		for s in [1.0, -1.0]:
			var last := Vector3(0, 0.05, 0)
			for i in 5:
				var a := (i + 1) / 5.0 * 1.25
				var here := Vector3(sin(a) * 0.40 * s, 0.05 + 0.40 * (1.0 - cos(a)), 0)
				_bar(st, last, here, 0.10 - 0.008 * i, low)
				last = here
			PropFx.sheet(st, PackedVector2Array([Vector2(0.27 * s, 0.24), Vector2(0.47 * s, 0.24), Vector2(0.42 * s, 0.50)]) if s < 0.0 else PackedVector2Array([Vector2(0.42, 0.50), Vector2(0.47, 0.24), Vector2(0.27, 0.24)]), 0.16, high)
		for i in 10:
			var a := TAU * i / 10.0
			var b := TAU * (i + 1) / 10.0
			_bar(st, Vector3(cos(a) * 0.09, 0.95 + sin(a) * 0.09, 0), Vector3(cos(b) * 0.09, 0.95 + sin(b) * 0.09, 0), 0.04, high))


## A square bar from `a` to `b`.
static func _bar(st: SurfaceTool, a: Vector3, b: Vector3, w: float, col: Color) -> void:
	var way := (b - a).normalized()
	var side := way.cross(Vector3.BACK if absf(way.z) < 0.9 else Vector3.UP).normalized() * w * 0.5
	var up := way.cross(side).normalized() * w * 0.5
	var c := [side + up, side - up, -side - up, -side + up]
	for i in 4:
		var j := (i + 1) % 4
		PropFx.face(st, [a + c[i], b + c[i], b + c[j], a + c[j]], col)


## The bolt of a siege crossbow: a bronze head, a thick shaft and three vanes,
## point toward +Z, one unit long round its middle.
static func bolt() -> ArrayMesh:
	return PropFx.made("siege_bolt", func(st: SurfaceTool) -> void:
		var wood := PropFx.paint("9A6B45", 0.05)
		var bronze := PropFx.paint("E0A64E", 0.20)
		var hot := PropFx.paint("FFE6A6", 0.70)
		_turned(st, [[0.055, -0.46, wood], [0.065, 0.10, bronze], [0.10, 0.12, bronze], [0.10, 0.17, bronze], [0.055, 0.19, bronze], [0.15, 0.25, hot], [0.001, 0.52, hot]], 10)
		for i in 3:
			var a := TAU * i / 3.0
			var out := Vector3(cos(a), sin(a), 0)
			for v in [[out * 0.04 + Vector3(0, 0, -0.44), out * 0.19 + Vector3(0, 0, -0.50), out * 0.17 + Vector3(0, 0, -0.32), out * 0.05 + Vector3(0, 0, -0.18)]]:
				PropFx.face(st, v, bronze)
				v.reverse()
				PropFx.face(st, v, bronze))


## A pulley wheel in a bronze cheek, one unit across, facing +Z.
static func pulley() -> ArrayMesh:
	return PropFx.made("siege_pulley", func(st: SurfaceTool) -> void:
		var wood := PropFx.paint("B98A55", 0.05)
		var bronze := PropFx.paint("E0A64E", 0.18)
		for s in [1.0, -1.0]:
			var on := SurfaceTool.new()
			on.begin(Mesh.PRIMITIVE_TRIANGLES)
			_turned(on, [[0.50, 0.0, bronze], [0.50, 0.05, bronze], [0.42, 0.06, wood], [0.14, 0.06, bronze], [0.12, 0.11, bronze], [0.001, 0.12, bronze]], 18)
			st.append_from(on.commit(), 0, Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3(0, 0, 0.03 * s)))
		PropFx.box(st, Vector3(0, 0.30, 0), Vector3(0.12, 0.62, 0.26), bronze))


## A town gate drawn in light: two leaves' outline under a peaked beam, one unit
## wide and tall, standing on y = 0 and facing +Z.
static func doorway() -> ArrayMesh:
	return StrandFx.sign_of("siege_doorway", [Vector2(-0.5, -0.5), Vector2(-0.5, 0.32), Vector2(-0.3, 0.46), Vector2(0.3, 0.46), Vector2(0.5, 0.32), Vector2(0.5, -0.5)], false)
