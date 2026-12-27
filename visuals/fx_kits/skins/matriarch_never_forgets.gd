extends "res://visuals/fx_kits/matriarch.gd"
## Never Forgets (Matriarch): she remembers everyone. As old stone she leaves
## dust and footprints; with gold in her cracks the floor breaks and is mended
## with golden seams; and as Every Name painted scenes of the people she met
## bloom round her and fade. Her Stampede is every elephant she ever knew.
## Presentation only: reach, timing and team lines are Matriarch's own.

const W := preload("res://visuals/fx_kits/skins/worlds.gd")
const Rock := preload("res://visuals/fx_kits/skins/fire_rock.gd")
const Desert := preload("res://visuals/fx_kits/skins/desert.gd")
const Wild := preload("res://visuals/wild_shapes.gd")
const HERD_NAMES := preload("res://visuals/fx_kits/skins/matriarch_names_herd.gdshader")
const SEAM := ["8A5A14", "FFCB62", "FFF6DC"]
const PLUM := "6E3564"
## What her light is in each form: [glow, body, heart].
const LIGHTS := [["5E5A54", "C8C0B2", "F6F1E6"], ["8A5A14", "FFCB62", "FFF6DC"], ["9A6A24", "FFDC94", "FFFBEE"]]

## The form being drawn. Every way in sets it first (_as).
var _now := 1


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/matriarch_never_forgets.gdshader")


func _as(f: int) -> void:
	SkinKit.painting = null
	_now = f
	var cols: Array = LIGHTS[f - 1].map(func(c: String) -> Color: return Color(c))
	night = cols
	sound = cols
	gold = [Color(SEAM[0]), Color(SEAM[1]), Color(SEAM[2])]


static func _f(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3)


# --------------------------------------------------------- stone and pictures

## A block broken off a temple, one unit tall. With gold its cracks are mended.
static func block(gilded: bool) -> ArrayMesh:
	return PropFx.made("names_block%s" % gilded, func(st: SurfaceTool) -> void:
		var stone := PropFx.paint("9C968A" if not gilded else "A79F92")
		var dark := PropFx.paint("6E6A62")
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.36, 0), Vector2(0.38, 0), Vector2(0.42, 0.5), Vector2(0.28, 0.74), Vector2(0.34, 0.92), Vector2(0.02, 1.0), Vector2(-0.24, 0.84), Vector2(-0.42, 0.56)]), 0.34, stone, Vector3.ZERO, dark)
		PropFx.box(st, Vector3(0, 0.24, 0), Vector3(0.66, 0.09, 0.38), PropFx.paint("7A5670" if not gilded else PLUM, 0.05))
		PropFx.box(st, Vector3(0, 0.36, 0), Vector3(0.68, 0.035, 0.38), PropFx.paint("B09A6A" if not gilded else "D9A648", 0.05))
		var seam := PropFx.paint("5A564E") if not gilded else PropFx.paint("FFD070", 0.9)
		for z: float in [0.178, -0.178]:
			for s: Array in [[Vector2(-0.3, 0.8), Vector2(-0.05, 0.58)], [Vector2(-0.05, 0.58), Vector2(0.1, 0.7)], [Vector2(-0.05, 0.58), Vector2(0.02, 0.4)], [Vector2(0.1, 0.7), Vector2(0.3, 0.6)]]:
				var way: Vector2 = (s[1] - s[0])
				var n := way.orthogonal().normalized() * 0.022
				var v := [Vector3(s[0].x + n.x, s[0].y + n.y, z), Vector3(s[1].x + n.x, s[1].y + n.y, z), Vector3(s[1].x - n.x, s[1].y - n.y, z), Vector3(s[0].x - n.x, s[0].y - n.y, z)]
				PropFx.face(st, v if z < 0.0 else [v[3], v[2], v[1], v[0]], seam))


## One round footprint a unit across, pressed flat, toes toward +Z.
static func print_(kind: int) -> ArrayMesh:
	return PropFx.made("names_print%d" % kind, func(st: SurfaceTool) -> void:
		var pad := [PropFx.paint("5E5A54"), PropFx.paint("7A5A2C", 0.1), PropFx.paint("FFDC94", 0.7)][kind - 1] as Color
		var rim := [PropFx.paint("B8B0A2"), PropFx.paint("FFCB62", 0.9), PropFx.paint("FFFBEE", 1.0)][kind - 1] as Color
		PropFx.lathe(st, [[0.38, 0.0, rim], [0.36, 0.05, rim], [0.3, 0.03, pad], [0.0, 0.02, pad]], 18)
		for i in 3:
			var a := (i - 1) * 0.62
			PropFx.lathe(st, [[0.11, 0.0, rim], [0.09, 0.05, rim], [0.0, 0.04, pad]], 8, 0.0, TAU, Vector3(sin(a) * 0.45, 0, cos(a) * 0.45)))


const ELEPHANT := [[-0.36, 0.0], [-0.24, 0.0], [-0.22, 0.17], [-0.02, 0.17], [0.0, 0.0], [0.12, 0.0], [0.13, 0.2], [0.24, 0.24], [0.27, 0.06], [0.36, 0.02], [0.38, 0.06], [0.33, 0.1], [0.34, 0.34], [0.28, 0.44], [0.14, 0.45], [0.04, 0.42], [-0.2, 0.44], [-0.36, 0.36], [-0.42, 0.18], [-0.38, 0.2]]
const PERSON := [[-0.07, 0.0], [0.07, 0.0], [0.09, 0.2], [0.17, 0.3], [0.15, 0.33], [0.05, 0.28], [0.05, 0.31], [0.07, 0.36], [0.05, 0.42], [0.0, 0.44], [-0.05, 0.42], [-0.07, 0.36], [-0.05, 0.31], [-0.1, 0.24], [-0.09, 0.18]]
const TREE := [[-0.03, 0.0], [0.03, 0.0], [0.025, 0.24], [0.17, 0.27], [0.25, 0.38], [0.18, 0.5], [0.06, 0.56], [-0.08, 0.55], [-0.2, 0.47], [-0.23, 0.35], [-0.14, 0.27], [-0.025, 0.24]]
const HOUSE := [[-0.17, 0.0], [-0.04, 0.0], [-0.04, 0.12], [0.04, 0.12], [0.04, 0.0], [0.17, 0.0], [0.17, 0.2], [0.23, 0.2], [0.0, 0.4], [-0.23, 0.2], [-0.17, 0.2]]


static func _shape(st: SurfaceTool, points: Array, at: Vector2, k: float, col: Color, flip := false) -> void:
	var out := PackedVector2Array()
	for p: Array in points:
		out.append(at + Vector2(float(p[0]) * (-1.0 if flip else 1.0), p[1]) * k)
	PropFx.sheet(st, out, 0.05, col)


## A painted scene, one unit tall: plum figures on a sheet of warm light in a
## thin gold frame. Someone who fed her, their house, a tree, a calf.
static func scene(kind: int) -> ArrayMesh:
	return PropFx.made("names_scene%d" % kind, func(st: SurfaceTool) -> void:
		var arch := func(r: float) -> PackedVector2Array:
			var pts := PackedVector2Array([Vector2(-r, 0.5 - r), Vector2(r, 0.5 - r)])
			for i in 13:
				var a := PI * i / 12.0
				pts.append(Vector2(cos(a) * r, 0.5 + sin(a) * r * 1.02))
			return pts
		PropFx.sheet(st, arch.call(0.5), 0.02, PropFx.paint("E2A23C", 0.8))
		PropFx.sheet(st, arch.call(0.455), 0.03, PropFx.paint(["FFE0A0", "FFD890", "FFE8B8", "FFDCA6"][kind], 0.62))
		var ink := PropFx.paint(PLUM, 0.1)
		var red := PropFx.paint("A85A2A", 0.2)
		match kind:
			0:
				_shape(st, ELEPHANT, Vector2(-0.08, 0.13), 0.95, ink)
				_shape(st, PERSON, Vector2(0.32, 0.13), 0.72, red, true)
			1:
				_shape(st, HOUSE, Vector2(-0.2, 0.13), 0.95, ink)
				_shape(st, PERSON, Vector2(0.13, 0.13), 0.8, red)
				_shape(st, PERSON, Vector2(0.31, 0.13), 0.55, ink, true)
			2:
				_shape(st, TREE, Vector2(-0.18, 0.13), 1.05, ink)
				_shape(st, ELEPHANT, Vector2(0.2, 0.13), 0.48, red)
			3:
				_shape(st, ELEPHANT, Vector2(-0.12, 0.13), 0.85, ink)
				_shape(st, ELEPHANT, Vector2(0.27, 0.13), 0.4, ink)
		PropFx.box(st, Vector3(0, 0.1, 0), Vector3(0.88, 0.06, 0.042), PropFx.paint("C07A3A", 0.3)))


## Pictures that bloom at `places` ([where, size, delay]), always facing the
## camera, hold for a moment, and fade away upward.
static func pictures(root: Node3D, places: Array, life: float) -> void:
	var far := 2.0
	for p: Array in places:
		far = maxf(far, (p[0] as Vector3).length() + float(p[1]) + 1.0)
	for kind in 4:
		var mine := []
		for i in places.size():
			if i % 4 == kind:
				mine.append(places[i])
		if mine.is_empty():
			continue
		PropFx.play(root, scene(kind), mine.size(), life + 0.5, far, func(i: int, t: float) -> Transform3D:
			var p: Array = mine[i]
			var s: float = t - p[2]
			if s <= 0.0 or s >= life:
				return PropFx.GONE
			var open := clampf(s / 0.2, 0.0, 1.0)
			open = open * (2.0 - open) * (1.0 + 0.12 * sin(PI * open))
			var shut := clampf((life - s) / 0.3, 0.0, 1.0)
			var at: Vector3 = p[0]
			var big: float = p[1]
			return Transform3D(Basis(Vector3.RIGHT, -0.55) * Basis(Vector3.UP, 0.12 * sin(i * 2.0 + kind)) * Basis.from_scale(Vector3(maxf(open * shut, 0.001), maxf(open * (0.4 + 0.6 * shut), 0.001), 1.0) * big), at + Vector3(0, 0.25 * (1.0 - shut) + 0.04 * sin(t * 3.0 + i), 0)), {"glow": 1.15})


## Places for pictures(): `count` round the far side and the flanks, so none
## stands in front of whoever is inside.
static func gallery(count: int, r: float, size: float, y := 0.15, gap := 0.05) -> Array:
	var out := []
	for i in count:
		var a := PI + (i - (count - 1) * 0.5) * minf(3.6 / count, 0.9)
		out.append([Vector3(sin(a) * r, y, cos(a) * r), size * (0.85 + 0.3 * RiseFx.odd(i * 3)), gap * i])
	return out


## Golden seams running through the floor, and the light that is left in them.
static func seams(root: Node3D, n: int, r0: float, r1: float, life: float, delay := 0.0, width := 0.17) -> void:
	Rock.crack(root, Rock.star(n, r0, r1, delay, 0.2), life, width, SEAM)


static func sparks(root: Node3D, count: int, at: Vector3, ring: float, up := 1.6, life := 0.9) -> void:
	AbilityFx.particles(root, {"tex": "dot", "col": Color(1.5, 1.05, 0.42), "add": true, "amount": count, "life": life, "speed": up,
		"size": 0.075, "pos": at, "ring": [0.0, ring], "gravity": Vector3(0, -0.6, 0), "damping": 1.0, "dir": Vector3.UP, "spread": 60.0, "once": true})


static func prints(root: Node3D, f: int, places: Array, life: float) -> void:
	Wild.stand(root, print_(f), places, life, {}, 0.0, 0.08)


# --------------------------------------------------------------- her pieces

func _dust(root: Node3D, puffs: Array, life := 0.8, thick := 0.55) -> void:
	var c: Array = [[Color("6E685E"), Color("D6CDBD")], [Color("7A6A50"), Color("E6D6B4")], [Color("A88448"), Color("FFF0CC")]][_now - 1]
	PuffFx.burst(root, c[0], c[1], puffs, life, thick * (0.8 if _now < 3 else 0.5), {"dense": 0.25, "rise": 0.4, "glow": 0.0 if _now < 3 else 0.35})


func _earth(root: Node3D, puffs: Array, life := 0.7, thick := 0.5) -> void:
	PuffFx.burst(root, Color("6A655C"), Color("CFC6B4"), puffs, life, thick, {"dense": 0.3, "rise": 0.3})


func _stars(root: Node3D, count: int, at: Vector3, ring: float, speed := 1.2, life := 0.9) -> void:
	if _now == 1:
		TossFx.fling(root, RiseFx.rock(), Color("6E6A62"), Color("BDB5A6"), maxi(count / 3, 2), at, {"size": 0.1, "heat": 0.0, "out": speed, "up": 1.6, "ring": ring, "life": life, "rough": 0.95, "metal": 0.0})
	else:
		sparks(root, count * 2, at, ring, speed, life)


func _slabs(root: Node3D, pieces: Array, life: float) -> void:
	Wild.stand(root, block(_now > 1), pieces, life + 0.1, {}, 0.0, 0.1)


func _chips(root: Node3D, count: int, at: Vector3, way: Vector3) -> void:
	var gilded := _now > 1
	PropFx.play(root, block(gilded), count, 0.9, 7.5, func(i: int, t: float) -> Transform3D:
		if t <= 0.1:
			return PropFx.GONE
		var p := PropFx.thrown(i, count, t - 0.1, Vector3.ZERO, 1.6, 3.0, 0.3, 0.75)
		return Transform3D(p.basis, p.origin + at + way * 4.6 * (t - 0.1)))
	if gilded:
		sparks(root, 16, at + way * 0.8, 0.8, 2.4)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _f(rec)
	_as(f)
	super(root, rec, sc)
	match rec.ground:
		"chase":
			if f == 3:
				pictures(root, gallery(3, 1.0 * sc, 0.8 * sc, 0.6 * sc), 0.9)
		"stampede":
			if f > 1:
				seams(root, 9, 0.5 * sc, 2.4 * sc, 1.0)
				W.hoops(root, SEAM, 1.7 * sc, 0.7, Vector2(0.2, 1.0), 0.22, [0.12])
			if f == 3:
				pictures(root, gallery(6, 1.9 * sc, 1.25 * sc), 1.3)
		"trumpet", "ride":
			if f > 1:
				seams(root, 6, 0.3 * sc, 1.3 * sc, 0.8)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	_as(_f(rec))
	super(ev, u, root, rec)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	var f := _f(rec)
	_as(f)
	super(what, ev, u, target, root, rec)
	match what:
		"kick":
			var here := root.global_position
			var way := Vector3(float(ev.get("px", here.x)) - here.x, 0, float(ev.get("pz", here.z + 1.0)) - here.z).normalized()
			var side := Vector3.UP.cross(way)
			var turn := Basis(Vector3.UP, atan2(way.x, way.z))
			prints(root, f, [[Transform3D(turn, way * 0.75 + side * 0.4 + Vector3(0, 0.03, 0)), 0.08], [Transform3D(turn, way * 0.75 - side * 0.4 + Vector3(0, 0.03, 0)), 0.08]], 1.3)
			if f > 1:
				var lines := []
				for i in 5:
					var d := way.rotated(Vector3.UP, 0.27 * (i - 2))
					lines.append([way * 0.7, d * float(ev.get("r", 3.0)) * (0.8 + 0.15 * RiseFx.odd(i)), 0.1])
				Rock.crack(root, lines, 1.0, 0.18, SEAM)
			if f == 3:
				pictures(root, [[way * 2.3 + side * 0.9 + Vector3(0, 0.2, 0), 0.85, 0.14], [way * 2.4 - side * 0.9 + Vector3(0, 0.2, 0), 0.85, 0.2], [way * 2.8 + Vector3(0, 0.3, 0), 0.95, 0.26]], 0.95)
		"call":
			var r := float(ev.get("r", 3.0))
			prints(root, f, _round(8, r * 0.72, 0.85), 1.2)
			if f > 1:
				# Bronze rings with her voice, and the floor is mended in gold.
				seams(root, 11, 0.5, r * 0.96, 1.1, 0.02)
				W.hoops(root, SEAM, r * 0.96, 0.7, Vector2(0.2, 1.0), 0.24, [0.14, 0.5])
				sparks(root, 34, Vector3(0, 0.3, 0), r * 0.8, 2.6, 1.1)
			if f == 3:
				pictures(root, gallery(7, r * 0.78, 1.15), 1.35)
		"lift":
			var on: Node3D = AbilityFx.attach_root(target, 1.4) if target != null else null
			if on != null and f > 1:
				Desert.wheel(on, Desert.bell(), 4, 0.7, 2.0, 0.34, 1.1, 2.5)
				sparks(on, 16, Vector3(0, 0.6, 0), 0.6, 2.0)
			if on != null and f == 3:
				pictures(on, [[Vector3(-0.85, 0.7, -0.3), 0.7, 0.05], [Vector3(0.85, 0.7, -0.3), 0.7, 0.12]], 1.0)
		"ram":
			if f == 3:
				pictures(root, [[Vector3(0, 1.3, -0.3), 0.75, 0.0]], 0.7)


## Footprints in a ring, all walking the same way round.
static func _round(count: int, r: float, size: float) -> Array:
	var out := []
	for i in count:
		var a := TAU * i / count
		var far := r + 0.22 * (1.0 if i % 2 == 0 else -1.0)
		out.append([Transform3D(Basis(Vector3.UP, a + PI * 0.5) * Basis.from_scale(Vector3.ONE * size), Vector3(sin(a) * far, 0.03, cos(a) * far)), 0.05 * i])
	return out


## Her walk: a print with every step, mended with gold, and later a picture of
## someone at the side of the road.
func dash(u, rec: Dictionary) -> bool:
	var f := _f(rec)
	SkinKit.painting = null
	GearFx.wake(u, 0.55, func(root: Node3D, way: Vector3, n: int) -> void:
		_as(f)
		var side := Vector3.UP.cross(way)
		var out := 1.0 if n % 2 == 0 else -1.0
		_dust(root, [[side * 0.5 + Vector3(0, 0.3, 0), side * 2.4 - way * 0.6 + Vector3(0, 0.9, 0), 1.0, 0.0], [side * -0.5 + Vector3(0, 0.3, 0), side * -2.4 - way * 0.6 + Vector3(0, 0.9, 0), 1.0, 0.02]], 0.7, 0.5)
		prints(root, f, [[Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis.from_scale(Vector3.ONE * 0.8), side * out * 0.42 + Vector3(0, 0.03, 0)), 0.02]], 1.2)
		if f == 1:
			_slabs(root, [[Transform3D(Basis(Vector3.UP, atan2(way.x, way.z) + out * 0.8) * Basis(Vector3.RIGHT, 0.6) * Basis.from_scale(Vector3.ONE * 0.4 * (0.8 + 0.4 * RiseFx.odd(n))), side * out * 0.75), 0.02]], 0.5)
			return
		var from := side * out * 0.42
		var lines := []
		for i in 3:
			var d := (side * out).rotated(Vector3.UP, 0.9 * (i - 1))
			lines.append([from + d * 0.3, from + d * (0.75 + 0.25 * RiseFx.odd(n * 3 + i)), 0.03])
		Rock.crack(root, lines, 0.95, 0.12, SEAM)
		if f == 3 and n % 2 == 0:
			pictures(root, [[-way.cross(Vector3.UP) * 1.15 * (1.0 if n % 4 == 0 else -1.0) + Vector3(0, 0.15, 0), 0.8, 0.05]], 1.0))
	return true


func ear_dust(root: Node3D, ahead: Vector3, side: Vector3, rec: Dictionary) -> void:
	_as(_f(rec))
	super(root, ahead, side, rec)


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	var f := _f(rec)
	_as(f)
	super(root, rec, sc, u, src)
	if f > 1:
		sparks(root, 10, Vector3.ZERO, 0.3, 2.2, 0.6)
	if f == 3 and rec.ground in ["trumpet", "stampede"]:
		pictures(root, [[Vector3(0, 0.5, -0.4), 0.8 * sc, 0.0]], 0.75)


# ------------------------------------------------------------- the stampede

func herd_paint(rec: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = HERD_NAMES
	mat.set_shader_parameter("form", _f(rec))
	return mat


func herd_dust(root: Node3D, ahead: Vector3, side: Vector3, w: float, n: int, rec: Dictionary) -> void:
	var f := _f(rec)
	_as(f)
	var puffs := []
	for i in 4:
		var x := (i - 1.5 + RiseFx.odd(n * 5 + i) - 0.5) * w * 0.24
		puffs.append([side * x + Vector3(0, 0.25, 0), ahead * 2.2 + Vector3(0, 0.9, 0) + side * x * 0.5, 1.0, 0.05 * i])
	_dust(root, puffs, 0.7, 0.4)
	var turn := Basis(Vector3.UP, atan2(ahead.x, ahead.z))
	var steps := []
	for i in 2:
		steps.append([Transform3D(turn * Basis.from_scale(Vector3.ONE * 0.62), side * w * (RiseFx.odd(n * 7 + i * 3) - 0.5) * 0.8 + ahead * 0.3 * i + Vector3(0, 0.03, 0)), 0.1])
	prints(root, f, steps, 1.3)
	if f > 1 and n % 2 == 0:
		var from := side * w * (RiseFx.odd(n) - 0.5) * 0.5
		Rock.crack(root, [[from - ahead * 0.7, from + ahead * 0.7 + side * 0.4, 0.05], [from, from + side * 0.9 - ahead * 0.3, 0.08]], 1.1, 0.15, SEAM)
	if f == 3 and n % 5 == 2:
		var s := 1.0 if n % 10 == 2 else -1.0
		pictures(root, [[side * w * 0.36 * s + Vector3(0, 0.1, 0), 0.85, 0.2]], 1.1)


func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	var f := _f(rec)
	_as(f)
	var reach := clampf(gap - 0.1, 0.9, 2.2)
	StrokeFx.sweep(pivot, night, 1.6, 0.22, [[StrokeFx.at(Vector3.ZERO, reach, 0.0, 0.35), 0.0]], 0.28)
	Wild.scatter(pivot, block(f > 1), 3, Vector3(0, 0, reach), 1.7, 2.0, 0.17, 0.6, 0.05)
	if f > 1:
		sparks(pivot, 9, Vector3(0, 0, reach), 0.25, 2.0, 0.5)
	if f == 3:
		pictures(pivot, [[Vector3(0, 0.0, reach + 0.1), 0.55, 0.04]], 0.5)
	return true


# ------------------------------------------------------- recall and death

## She was light at the end, eyes last, and the lamps went out together: warm
## motes go up, and the last thing left is a picture of her with her calf.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	_as(f)
	sparks(root, 34, Vector3(0, 0.5, 0) * sc, 0.8 * sc, 1.6, 1.5)
	W.hoops(root, SEAM, 1.1 * sc, 0.9, Vector2(1.0, 0.25), 0.12, [0.08])
	_dust(root, PuffFx.ring(7, 0.6 * sc, 0.6 * sc, 0.5, 0.5), 0.9, 0.3)
	if f == 3:
		pictures(root, [[Vector3(0, 0.5, 0) * sc, 1.1 * sc, 0.1]], 1.4)
	return true


## Her front knees touch the floor at 0.74 s, all of her at 1.15 s, and she
## turns back to stone from the feet up. When her body
## goes there is one lit lamp in front of a small stone, and prints beside it.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	_as(f)
	_earth(root, PuffFx.ring(5, 0.5 * sc, 0.6 * sc, 0.8, 0.3, 0.7), 0.8, 0.35)
	_earth(root, PuffFx.ring(12, 0.9 * sc, 0.9 * sc, 1.4, 0.3, 1.1), 1.0, 0.45)
	if f > 1:
		MomentKit.later(root, 1.1, func() -> void:
			SkinKit.painting = null
			seams(root, 7, 0.3 * sc, 1.4 * sc, 1.6))
	MomentKit.later(root, Wild.SETTLED, func() -> void:
		_as(f)
		_earth(root, PuffFx.ring(12, 0.7 * sc, 1.1 * sc, 0.8, 0.4), 1.1, 0.55)
		Wild.stand(root, block(f > 1), [[Transform3D(Basis(Vector3.UP, 0.25) * Basis.from_scale(Vector3.ONE * 0.85 * sc), Vector3(0, 0, -0.25) * sc), 0.1]], 1.7, {}, 0.0, 0.3)
		Wild.stand(root, Desert.lantern(), [[Transform3D(Basis.from_scale(Vector3.ONE * 0.5 * sc), Vector3(0.1, 0, 0.45) * sc), 0.15]], 1.7, {"glow": 2.4}, 0.0, 0.25)
		prints(root, f, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.45 * sc), Vector3(-0.6, 0.03, 0.3) * sc), 0.2], [Transform3D(Basis.from_scale(Vector3.ONE * 0.45 * sc), Vector3(-0.35, 0.03, 0.75) * sc), 0.3]], 1.6)
		AbilityFx.flash(root, Vector3(0.1, 0.4 * sc, 0.6), Color("FFD98A"), 0.9, 1.2))
	return true
