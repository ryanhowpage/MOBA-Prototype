extends "res://visuals/fx_kits/rover.gd"
## Best Friend (Q.U.I.N.N.): paw prints that light up where it runs, and thin
## lines between stars. A good dog digs, fetches and holds on. Reach, timing
## and warnings are Rover's own.

const Heroes := preload("res://visuals/fx_kits/skins/small_heroes.gd")
const PRINT := ["FFD460", "9CC4FF", "FFE08A"]
## Outer glow, body and heart of its star lines, by form.
const LINES := [["B8862A", "FFDE8C", "FFFBEA"], ["3F68C4", "A4C6FF", "FFFFFF"], ["7A6AE0", "FFE6A0", "FFFFFF"]]
const STARS := [["E8BC4A", "FFF0C0", 0.5], ["86ACF4", "EAF2FF", 0.8], ["FFE39A", "FFFFFF", 1.0]]
## The hound in the northern sky, running to +X with its feet at 0, about 1 m
## long: its stars and which of them are joined.
const HOUND := [Vector2(-0.72, 0.62), Vector2(-0.46, 0.52), Vector2(-0.58, 0.24), Vector2(-0.74, 0.02), Vector2(-0.10, 0.50), Vector2(0.20, 0.56), Vector2(0.30, 0.24), Vector2(0.56, 0.06), Vector2(0.38, 0.76), Vector2(0.66, 0.68)]
const JOINS := [[0, 1], [1, 2], [2, 3], [1, 4], [4, 5], [5, 6], [6, 7], [5, 8], [8, 9]]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/rover_best_friend.gdshader")
	motes = false


static func _star(f: int) -> ArrayMesh:
	return Heroes.star(STARS[f][0], STARS[f][1], STARS[f][2])


static func _paw(f: int) -> ArrayMesh:
	return Heroes.paw(PRINT[f])


## The hound drawn in stars at `at`, `size` m long, its side to the camera.
static func _hound(root: Node3D, f: int, at: Vector3, size: float, life: float, facing := 1.0, draw := 0.3) -> void:
	var tilt := Basis(Vector3.RIGHT, -0.45)
	var pts := []
	for p: Vector2 in HOUND:
		pts.append(at + tilt * Vector3(p.x * facing, p.y, 0) * size)
	Heroes.picture(root, _star(f), LINES[f], pts, JOINS, 0.17 * size, life, draw, 0.055 * size)


## Dirt it kicks up behind it.
static func _dig(root: Node3D, count: int, r: float, size: float, out: float, up := 0.8, life := 0.75) -> void:
	_dust(root, PuffFx.ring(count, r, size, out, up), life, 0.5)


static func _stars(root: Node3D, f: int, count: int, at: Vector3, out: float, up: float, size: float, life := 0.8) -> void:
	Heroes.float_stars(root, _star(f), count + 2 * f, at, out, up, size, life)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	match rec.ground:
		"furrow":
			# It scrapes the deck twice, like a dog about to run.
			_dig(root, 12, 0.7 * sc, 0.75 * sc, 2.4, 0.9)
			_stones(root, 8, Vector3(0, 0.15, 0), {"ring": 0.7 * sc})
			Heroes.prints(root, _paw(f), Heroes.round_prints(4, 0.75 * sc, 0.55 * sc, 0.08), 0.9)
		"duststorm":
			# It chases its tail.
			Heroes.prints(root, _paw(f), Heroes.round_prints(10, 1.0 * sc, 0.42 * sc, 0.45), 0.8)
			_dig(root, 11, 0.6 * sc, 0.75 * sc, 2.8, 1.4)
			StrandFx.up(root, StrandFx.arc(3.4), LINES[f], [[Transform3D(Basis.from_scale(Vector3.ONE * 1.05 * sc), Vector3(0, 0.5 * sc, 0)), 0.0, 0.24]], 0.5, {"spin": -12.0, "wisp": 0.5})
		"drum":
			_stars(root, f, 5, Vector3(0, 0.9, 0.4) * sc, 0.8 * sc, 0.4 * sc, 0.24 * sc, 0.6)
			_dig(root, 6, 0.7 * sc, 0.5 * sc, 1.2, 0.4, 0.6)
		"borehole":
			# It howls, and the sky looks down.
			_dig(root, 9, 0.8 * sc, 0.65 * sc, 1.4, 1.0)
			Heroes.hoops(root, LINES[f], 1.0 * sc, 0.9 * sc, 3, 0.6, 1.8, 0.16, Vector2(0.3, 1.4))
			_hound(root, f, Vector3(0, 2.0 + 0.2 * f, -0.4) * sc, (1.7 + 0.4 * f) * sc, 1.1)
		_:
			Heroes.prints(root, _paw(f), Heroes.round_prints(6, 0.8 * sc, 0.4 * sc, 0.2), 0.8)
			_stars(root, f, 4, Vector3(0, 0.6, 0) * sc, 0.8 * sc, 0.8 * sc, 0.22 * sc, 0.8)


## Treads: paw prints that light up behind it wherever it goes.
func idle(root: Node3D, rec: Dictionary, champ) -> void:
	SkinKit.painting = null
	var t := PuffFx.trail(champ, DUST[0], DUST[1], 0.7)
	if t == null:
		return
	t.keeper = root
	t.size = 0.26
	t.count = 1
	t.life = 0.5
	t.thick = 0.25
	t.out = 0.3
	t.up = 0.3
	var n := [0]
	t.each = func(at: Node3D, way: Vector3) -> void:
		SkinKit.painting = null
		n[0] += 1
		var f := SkinKit.form_shown("rover", champ) - 1
		Heroes.prints(at, _paw(clampi(f, 0, 2)), Heroes.pair(way.normalized(), n[0], 0.3, 0.2), 0.75, 1.4)


## Dozer Push: head down and running. The deck peels up beside it and its paws
## leave light; from the second form a line of stars joins them.
func dash(u, rec: Dictionary) -> bool:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	var t := PuffFx.trail(u, DUST[0], DUST[1], 0.45)
	if t != null:
		t.dashing = true
		t.size = 0.7
		t.count = 2
		t.life = 0.8
		t.thick = 0.45
		t.out = 2.0
		t.up = 0.9
		t.each = _peel
	TrackFx.dash(u, 0.75, func(root: Node3D, way: Vector3, n: int) -> void:
		SkinKit.painting = null
		Heroes.prints(root, _paw(f), Heroes.pair(way, n, 0.56, 0.32), 1.1, 1.4)
		if f == 0:
			return
		var side := way.cross(Vector3.UP)
		var s := 1.0 if n % 2 == 0 else -1.0
		var here := side * s * 0.6 + Vector3(0, 0.75, 0)
		var before := -side * s * 0.6 + Vector3(0, 0.75, 0) - way * 0.75
		Heroes.picture(root, _star(f), LINES[f], [before, here], [[0, 1]], 0.26, 0.9, 0.06, 0.09), 1.4)
	return true


## Dust Cloud: the dust, and prints of light running round and round in it.
func fill(field, zone: Node3D, rec: Dictionary) -> void:
	super(field, zone, rec)
	SkinKit.painting = null
	var f := Heroes.form(rec)
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.4)
	const LAP := 1.3
	var steps := []
	for k in ceili(last / LAP):
		for row in 1 + mini(f, 1):
			var n := 14 - 5 * row
			for p: Array in Heroes.round_prints(n, r * (0.78 - 0.36 * row), 0.44, LAP, from + k * LAP, 0.13, row * 2.0):
				if p[3] < from + last - 0.3:
					steps.append(p)
	Heroes.prints(zone, _paw(f), steps, 0.75, 1.4)
	if f == 0:
		return
	# The one that made them: a hound of stars, now on this side, now on that.
	var stay := 1.0
	for i in maxi(int(last / stay), 1):
		MomentKit.later(zone, from + stay * i, func() -> void:
			SkinKit.painting = null
			var s := 1.0 if i % 2 == 0 else -1.0
			_hound(zone, f, Vector3(s * -0.3 * r, 0.25, -0.15 * r * s), minf(r * 0.62, 1.7 + 0.3 * f), stay * 0.95, s, 0.2))


## Winch Line: its jaws, on the end of the lead. A chewed bone first.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	if f == 0:
		PropFx.play(node, _bone(), 1, HandShots.FLIGHT, 2.0, func(_i: int, t: float) -> Transform3D:
			return Transform3D(Basis(Vector3.UP, t * 13.0) * Basis.from_scale(Vector3.ONE * w * 1.6), Vector3(0, 0, 0.1)), {"glow": 0.6, "rough": 0.7})
	else:
		PropFx.play(node, _jaw(f), 2, HandShots.FLIGHT, 2.5, func(i: int, t: float) -> Transform3D:
			var s := 1.0 if i == 0 else -1.0
			var open := 0.42 + 0.16 * sin(t * 18.0)
			return Transform3D(Basis(Vector3.RIGHT, -s * open) * Basis.from_scale(Vector3(1.0, s, 1.0) * w * 1.35), Vector3(0, 0, -0.45 * w)), {"glow": 1.5, "rough": 0.4})
	HandShots.streak(node, LINES[f], w * (2.0 + f), w * 0.5)
	PathFx.behind(node, 1.0, func(root: Node3D, _way: Vector3, _n: int) -> void:
		SkinKit.painting = null
		_stars(root, f, 2, Vector3(0, 0.7, 0), 0.35, 0.2, 0.18, 0.6), 0.9)


func tether(shot, rec: Dictionary) -> bool:
	SkinKit.painting = null
	if AbilityFx._ok(shot.caster):
		_lead(shot.caster, shot, 3.0, Heroes.form(rec), 0.0)
	return true


## Its lead: braided cloth, then steel, then only light.
static func _lead(from, to, life: float, f: int, to_up: float) -> void:
	var rope: Array = [["6A4A1C", "F0C45A", "FFF2C8"], ["3A4252", "B9C8DC", "FFFFFF"], []][f]
	var c := StrandFx.cord(from, to, life, LINES[f] if f > 0 else [], rope, 0.3)
	if c != null:
		c.from_up = 0.8
		c.to_up = to_up
		c.pay_out = 0.0


func caught(rec: Dictionary, u, src) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	_lead(src, u, 0.7, f, 0.9)
	var root := AbilityFx.spawn_root(u.global_position, 1.1)
	if root == null:
		return
	_dig(root, 8, 0.35, 0.6, 1.6, 0.7)
	_stars(root, f, 7, Vector3(0, 1.0, 0), 1.0, 0.5, 0.28, 0.8)
	_bite(root, f, Vector3(0, 1.0, 0), 1.0)


## Two rows of teeth shutting on something.
static func _bite(root: Node3D, f: int, at: Vector3, size: float) -> void:
	PropFx.play(root, _jaw(maxi(f, 1)), 2, 0.42, 3.0, func(i: int, t: float) -> Transform3D:
		var s := 1.0 if i == 0 else -1.0
		var shut := smoothstep(0.02, 0.13, t)
		return Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, -s * lerpf(1.0, 0.12, shut)) * Basis.from_scale(Vector3(1.0, s, 1.0) * maxf(PropFx.pop(t, 0.42, 0.05, 0.14), 0.001) * size), at + Vector3(-0.55 * size, 0, 0.35)), {"glow": 1.5, "rough": 0.4})


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	SkinKit.painting = null
	if rec.ground != "furrow" or not AbilityFx._ok(src):
		return
	var f := Heroes.form(rec)
	var way: Vector3 = ((u.global_position - src.global_position) * Vector3(1, 0, 1)).normalized()
	_dig(root, 8, 0.35 * sc, 0.7 * sc, 2.4, 0.7, 0.7)
	_stones(root, 7, Vector3(0, -0.5 * sc, 0), {"aim": way, "out": 4.0, "up": 4.5, "deck": -1.0 * sc})
	_stars(root, f, 7, Vector3.ZERO, 1.2 * sc, 0.5 * sc, 0.32 * sc, 0.7)


## Drill Anchor: four great paws come down round it and dig in.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	var wait := maxf(area.delay, 0.1)
	PropFx.play(tel, _leg(f), 4, wait * 1.5, 5.0, func(i: int, t: float) -> Transform3D:
		var k := clampf((t - wait * 0.08 * i) / (wait * 0.65), 0.0, 1.0)
		return _stand(i, k * k, minf(t / 0.08, 1.0)), {"glow": 1.2, "rough": 0.5})
	for i in 4:
		var bite := []
		for k in 4:
			bite.append([_foot(i), _foot(i).normalized() * 1.2 + Vector3(0, 1.3, 0), 0.45 + 0.2 * RiseFx.odd(k * 3 + i), wait * (0.55 + 0.08 * i + 0.05 * k)])
		_dust(tel, bite, 0.65, 0.5)


static func _foot(i: int) -> Vector3:
	var a := TAU * (i + 0.5) / 4.0
	return Vector3(sin(a), 0, cos(a)) * 1.25


static func _stand(i: int, down: float, size: float) -> Transform3D:
	var at := _foot(i)
	return Transform3D(Basis(Vector3.UP, atan2(at.x, at.z)) * Basis(Vector3.RIGHT, -0.5 * (1.0 - down)) * Basis.from_scale(Vector3.ONE * maxf(size, 0.001)), at + Vector3(0, 1.3 * (1.0 - down), 0))


## It holds: the deck breaks round every paw, and seven stars join up over it.
func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	var r: float = area.radius
	RiseFx.up(root, RiseFx.slab(), DECK, Color(PRINT[f]), RiseFx.ring(10, minf(r * 0.42, 1.8), Vector3(0.8, 0.8, 0.85), 0.6, 0.0, 0.5), 1.1, 0.25, 0.8)
	RiseFx.up(root, RiseFx.slab(), DECK, Color(PRINT[f]), RiseFx.ring(18, r * 0.8, Vector3(0.7, 0.5, 0.8), 0.6, 0.1, 0.6), 1.0, 0.25, 0.8)
	_dust(root, PuffFx.ring(16, r * 0.35, 1.1, 4.0, 1.3), 1.0, 0.55)
	_stones(root, 14, Vector3(0, 0.3, 0), {"ring": 1.2, "out": 4.0, "up": 5.5, "size": 0.22, "life": 1.0})
	Heroes.prints(root, _paw(f), Heroes.round_prints(int(r * 4.0), r * 0.62, 0.55, 0.25), 1.2, 1.4)
	PropFx.play(root, _leg(f), 4, 1.05, 5.0, func(i: int, t: float) -> Transform3D:
		var gone := clampf((1.05 - t) / 0.2, 0.0, 1.0)
		return _stand(i, 1.0 + 0.05 * exp(-6.0 * t) * sin(t * 60.0), 1.0).translated(Vector3(0, -0.1 - 0.9 * (1.0 - gone), 0)), {"glow": 1.2, "rough": 0.5})
	var pts := []
	var joins := []
	var n := 7
	for i in n:
		var a := TAU * i / n
		pts.append(Vector3(sin(a) * r * 0.86, 0.45 + 0.3 * RiseFx.odd(i * 3), cos(a) * r * 0.86))
		joins.append([i, (i + 1) % n])
		if f == 2:
			joins.append([i, (i + 3) % n])
	Heroes.picture(root, _star(f), LINES[f], pts, joins, 0.42 + 0.08 * f, 1.15, 0.22, 0.12)


## A steel hound's basic attack is a snap of light.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	HandShots.streak(node, LINES[f], 1.0, 0.24)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	_bite(root, f, Vector3.ZERO, 0.6)
	_stars(root, f, 2, Vector3.ZERO, 0.5, 0.2, 0.16, 0.4)


## It caught up with the ball somewhere above the roofs: the prints go right up
## into the sky, and there it is.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	_dig(root, 10, 0.6 * sc, 0.7 * sc, 2.4, 0.6, 0.8)
	var steps := []
	for i in 9:
		var k := i / 8.0
		steps.append([Vector3(0.2 * (1.0 if i % 2 == 0 else -1.0) + 0.6 * k, 0.3 + 2.2 * k, 0.5 - 1.2 * k) * sc, 0.5, (0.5 - 0.02 * i) * sc, 0.05 * i])
	Heroes.prints(root, _paw(f), steps, 1.0, 1.4)
	_hound(root, f, Vector3(0.7, 2.0, -0.8) * sc, (1.7 + 0.3 * f) * sc, 1.35, 1.0, 0.45)
	return true


## It lies down. Then its stars show for a moment and go out one by one, and
## the tail is last.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	# Front legs at 0.37 s, back legs at 0.69.
	MomentKit.later(root, 0.34, func() -> void:
		SkinKit.painting = null
		_dig(root, 5, 0.7 * sc, 0.42 * sc, 0.8, 0.35, 0.7))
	MomentKit.later(root, 0.66, func() -> void:
		SkinKit.painting = null
		_dig(root, 8, 0.7 * sc, 0.55 * sc, 1.0, 0.4, 0.8))
	MomentKit.later(root, 1.5, func() -> void:
		SkinKit.painting = null
		var size := (1.5 + 0.2 * f) * sc
		var tilt := Basis(Vector3.RIGHT, -0.6)
		# From the nose back to the tail (HOUND's first star).
		PropFx.play(root, _star(f), HOUND.size(), 1.15, 3.0 * sc, func(i: int, t: float) -> Transform3D:
			var ends := 1.1 if i == 0 else 0.35 + 0.065 * (HOUND.size() - i)
			var s := PropFx.pop(t - 0.015 * i, ends, 0.12, 0.12) * 0.2 * size * (1.5 if i == 0 and t > 0.9 else 1.0)
			return Transform3D(tilt * Basis.from_scale(Vector3.ONE * s), tilt * Vector3(HOUND[i].x, HOUND[i].y * 0.75 + 0.1, 0) * size) if s > 0.0 else PropFx.GONE, Heroes.LIT)
		for i in JOINS.size():
			var a: Vector2 = HOUND[JOINS[i][0]]
			var b: Vector2 = HOUND[JOINS[i][1]]
			StrandFx.up(root, StrandFx.line(), LINES[f], [PilotFx.span(tilt * Vector3(a.x, a.y * 0.75 + 0.1, 0) * size, tilt * Vector3(b.x, b.y * 0.75 + 0.1, 0) * size, 0.05, 0.05 * size)], 0.3 + 0.065 * (JOINS.size() - i), {"taper": 0.0, "strength": 0.7}))
	return true


# ----------------------------------------------------------------- pieces

## A chewed steel bone, 1 m long along X.
static func _bone() -> ArrayMesh:
	return PropFx.made("friend_bone", func(st: SurfaceTool) -> void:
		var c := PropFx.paint("FFF2D2", 0.25)
		PropFx.box(st, Vector3.ZERO, Vector3(0.66, 0.16, 0.17), c)
		for x: float in [-0.36, 0.36]:
			for z: float in [-0.11, 0.11]:
				PropFx.lathe(st, [[0.0, -0.13, c], [0.11, -0.08, c], [0.14, 0.0, c], [0.11, 0.08, c], [0.0, 0.13, c]], 7, 0.0, TAU, Vector3(x, 0, z))
		for i in 3:
			PropFx.box(st, Vector3(-0.12 + 0.13 * i, 0.08, 0.0), Vector3(0.03, 0.02, 0.15), PropFx.paint("A8742A")))


## The upper half of a hound's jaws from the hinge at the middle to +Z, 1 m
## long, teeth down.
static func _jaw(f: int) -> ArrayMesh:
	return PropFx.made("friend_jaw_%d" % f, func(st: SurfaceTool) -> void:
		var hull := PropFx.paint("7C8DA6" if f == 1 else "4B4A8C", 0.05 if f == 1 else 0.3)
		var edge := PropFx.paint("D8E6FF" if f == 1 else "FFE9A8", 0.9)
		var tooth := PropFx.paint("FFFFFF", 0.7)
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.30, 0.0), Vector2(0.30, 0.0), Vector2(0.22, 0.62), Vector2(0.12, 0.95), Vector2(-0.12, 0.95), Vector2(-0.22, 0.62)]), 0.12, hull, Vector3.ZERO, edge)
		# sheet() stands it up in X and Y; lay it along +Z.
		var arr := st.commit()
		st.clear()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(arr, 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.08, 0)))
		for s: float in [-1.0, 1.0]:
			for i in 5:
				var z := 0.22 + 0.17 * i
				var x := s * (0.27 - 0.035 * i)
				var long := 0.30 if i == 3 else 0.15
				var w := 0.055
				var tip := Vector3(x, -long, z)
				var q := [Vector3(x - w, 0.03, z - w), Vector3(x + w, 0.03, z - w), Vector3(x + w, 0.03, z + w), Vector3(x - w, 0.03, z + w)]
				for k in 4:
					PropFx.face(st, [q[k], q[(k + 1) % 4], tip], tooth)
					PropFx.face(st, [q[(k + 1) % 4], q[k], tip], tooth))


## A hound's foreleg, 1.2 m tall, paw at the deck with its claws at +Z.
static func _leg(f: int) -> ArrayMesh:
	return PropFx.made("friend_leg_%d" % f, func(st: SurfaceTool) -> void:
		var hull := PropFx.paint(["C9A05A", "8FA0B8", "4B4A8C"][f], [0.0, 0.05, 0.35][f])
		var edge := PropFx.paint(["F6E2B0", "D8E6FF", "FFE9A8"][f], [0.2, 0.7, 1.0][f])
		PropFx.box(st, Vector3(0, 0.80, -0.06), Vector3(0.30, 0.80, 0.30), hull, 0.75)
		PropFx.box(st, Vector3(0, 0.38, -0.02), Vector3(0.36, 0.10, 0.36), edge)
		PropFx.box(st, Vector3(0, 0.17, 0.06), Vector3(0.52, 0.32, 0.56), hull, 0.8)
		for i in 4:
			var x := -0.21 + 0.14 * i
			PropFx.box(st, Vector3(x, 0.11, 0.36), Vector3(0.125, 0.2, 0.2), hull, 0.7)
			PropFx.face(st, [Vector3(x - 0.04, 0.10, 0.45), Vector3(x, 0.0, 0.62), Vector3(x + 0.04, 0.10, 0.45)], edge)
			PropFx.face(st, [Vector3(x + 0.04, 0.10, 0.45), Vector3(x, 0.0, 0.62), Vector3(x - 0.04, 0.10, 0.45)], edge))
