extends "res://visuals/fx_kits/stoker.gd"
## Salamander (Stoker): gold fire with little salamanders of light running out
## of it. Scatter Coals drops glowing eggs that crack, and Burn The Pile raises
## the nest of black stones round him.

const Wild := preload("res://visuals/wild_shapes.gd")
const GOLD := ["C87C0A", "FFC22E", "FFF3B0"]
const BRIGHT := ["E89A14", "FFD85A", "FFFBE0"]
const NEST := [Color("17151A"), Color("4A4450")]
const VAPOR := [Color("B8AE94"), Color("FBF6E4")]


func _init() -> void:
	super()
	fire = GOLD
	hot = BRIGHT
	steam = VAPOR


# ------------------------------------------------------- little salamanders

## One salamander of light, one unit long, nose at +Z on the floor. `side` is
## which way it bends: the two are its steps.
static func newt(side: int) -> ArrayMesh:
	return PropFx.made("sal_newt%d" % side, func(st: SurfaceTool) -> void:
		var body := PropFx.paint("F59A0C", 1.0)
		var spot := PropFx.paint("FFD23A", 1.0)
		var s := float(side)
		# Its back from nose to tail: [where, how wide], bent like an S.
		var back := []
		for i in 13:
			var u := i / 12.0
			var bend := 0.13 * s * sin(u * TAU * 1.1 - 0.5) * smoothstep(0.05, 0.6, u)
			var wide: float = [0.05, 0.10, 0.105, 0.075, 0.09, 0.105, 0.10, 0.08, 0.06, 0.045, 0.032, 0.02, 0.004][i]
			back.append([Vector3(bend, 0, 0.5 - u), wide])
		for i in 12:
			var a: Array = back[i]
			var b: Array = back[i + 1]
			var la: Vector3 = a[0] + Vector3(a[1], 0, 0)
			var ra: Vector3 = a[0] - Vector3(a[1], 0, 0)
			var lb: Vector3 = b[0] + Vector3(b[1], 0, 0)
			var rb: Vector3 = b[0] - Vector3(b[1], 0, 0)
			var ta: Vector3 = a[0] + Vector3(0, a[1] * 0.8, 0)
			var tb: Vector3 = b[0] + Vector3(0, b[1] * 0.8, 0)
			PropFx.face(st, [la, lb, tb, ta], spot if i % 3 == 1 else body)
			PropFx.face(st, [ta, tb, rb, ra], spot if i % 3 == 2 else body)
		for leg in [[2, 1.0, 1.0], [2, -1.0, -1.0], [6, 1.0, -1.0], [6, -1.0, 1.0]]:
			var hip: Vector3 = back[leg[0]][0]
			var out := Vector3(0.24 * leg[1], 0, 0.09 * leg[2] * s)
			var w := Vector3(0, 0, 0.028)
			PropFx.face(st, [hip + w + Vector3(0, 0.03, 0), hip + out + w * 1.3, hip + out - w * 1.3, hip - w + Vector3(0, 0.03, 0)], body))


## `count` salamanders on the run. `way` gives salamander i its place at step
## `u` (0 to 1): it looks where it goes and changes step as it runs.
static func scurry(root: Node3D, count: int, size: float, life: float, reach: float, way: Callable, delay := 0.0) -> void:
	for side: int in [1, -1]:
		PropFx.play(root, newt(side), count, life + delay, reach + size, func(i: int, t: float) -> Transform3D:
			var on := t - delay - 0.02 * i
			var last := life - 0.02 * count
			if on <= 0.0 or on >= last or (int(on * 14.0 + i) % 2 == 0) != (side > 0):
				return PropFx.GONE
			var u := on / last
			var at: Vector3 = way.call(i, u)
			var ahead: Vector3 = way.call(i, u + 0.02) - at
			var big := size * (0.8 + 0.4 * RiseFx.odd(i * 5 + 1)) * PropFx.pop(on, last, 0.08, 0.14)
			return Transform3D(Basis(Vector3.UP, atan2(ahead.x, ahead.z)) * Basis.from_scale(Vector3.ONE * maxf(big, 0.001)), at + Vector3(0, 0.07, 0)), {"glow": 1.25})


## Out from the middle to `r`, spread over `wide` radians round +Z.
static func scatter(root: Node3D, count: int, r: float, size: float, life: float, wide := TAU, from := 0.2, delay := 0.0) -> void:
	scurry(root, count, size, life, r, func(i: int, u: float) -> Vector3:
		var a := wide * ((i + 0.5) / count - 0.5) + 0.35 * sin(u * 5.0 + i * 2.0) * (0.4 if wide < TAU else 1.0)
		return Vector3(sin(a), 0, cos(a)) * r * lerpf(from, 0.72 + 0.28 * RiseFx.odd(i * 7), 1.0 - (1.0 - u) * (1.0 - u)), delay)


# --------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"shovel_arc":
			FlameFx.light(root, fire, FlameFx.ring(4, 0.45 * sc, 0.5, 0.75 * sc), 0.35)
			scurry(root, 2, 0.62 * sc, 0.5, 1.5 * sc, func(i: int, u: float) -> Vector3:
				var a := PI * i + u * 4.0
				return Vector3(sin(a), 0, cos(a)) * 0.8 * sc)
		"coal_bed":
			FlameFx.light(root, fire, FlameFx.ring(3, 0.4 * sc, 0.45, 0.6 * sc), 0.3)
		"steam_vent":
			# Wet skin on hot stone: steam, and three of them racing round him.
			PuffFx.burst(root, steam[0], steam[1], PuffFx.ring(13, 0.6 * sc, 0.65, 2.6, 0.7), 0.95, 0.5)
			scurry(root, 3, 0.7 * sc, 0.75, 2.4 * sc, func(i: int, u: float) -> Vector3:
				var a := TAU * i / 3.0 + u * 5.4
				return Vector3(sin(a), 0, cos(a)) * lerpf(0.6, 1.9, u * u) * sc)
		"furnace_grate":
			RiseFx.up(root, RiseFx.boulder(), NEST[0], NEST[1], RiseFx.ring(11, 1.1 * sc, Vector3(0.62, 0.52, 0.55) * sc, 0.25, 0.0, 0.5), 1.2, 0.1)
			FlameFx.light(root, hot, FlameFx.ring(5, 0.35 * sc, 0.85 * sc, 1.9 * sc, 0.3), 0.6)
			FlameFx.light(root, fire, FlameFx.ring(10, 0.8 * sc, 0.8, 1.15 * sc, 0.34), 0.8)
			scatter(root, 9, 2.7 * sc, 0.72 * sc, 0.95, TAU, 0.35, 0.12)
		_:
			scatter(root, 2, 0.9 * sc, 0.42 * sc, 0.45)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "coal_bed":
		return
	# The eggs leave the blade and land where they will lie.
	var way := AbilityFx.aim_dir(ev, u)
	PropFx.play(root, egg(), 9, 0.36, 5.0, func(i: int, t: float) -> Transform3D:
		var k := t / 0.36
		var a := (RiseFx.odd(i * 5 + 2) * 2.0 - 1.0) * 0.5
		var to := way.rotated(Vector3.UP, a) * lerpf(1.4, 3.2, RiseFx.odd(i * 7 + 3))
		var at := (way * 0.7 + Vector3(0, 1.1, 0)).lerp(to, k) + Vector3(0, 0.7 * sin(PI * k), 0)
		return Transform3D(Basis(way.cross(Vector3.UP).normalized(), -t * 16.0) * Basis.from_scale(Vector3.ONE * 0.3), at))
	AbilityFx.flash(root, way * 0.8 + Vector3(0, 1.1, 0), Color(GOLD[1]), 0.8, 0.2)


## An egg one unit tall standing on its broad end, with the light coming
## through its skin. `open` is the lower half of one that has cracked.
static func egg(open := false) -> ArrayMesh:
	return PropFx.made("sal_egg%d" % int(open), func(st: SurfaceTool) -> void:
		var rows := []
		var n := 9
		for i in n + 1:
			var a := PI * i / n
			var y := 0.5 - 0.5 * cos(a)
			if open and y > 0.6:
				break
			var r := 0.36 * sin(a) * (1.0 - 0.22 * (y - 0.4))
			rows.append([maxf(r, 0.0), y, PropFx.paint("F0941A" if i % 2 == 0 else "FFC040", 0.55 if i % 2 == 0 else 0.8)])
		PropFx.lathe(st, rows, 12)
		if open:
			var rim: Array = rows[-1]
			# A ragged edge, and what is left inside still glows.
			for i in 6:
				var a := TAU * i / 6.0
				var b := TAU * (i + 1) / 6.0
				var pa := Vector3(cos(a) * rim[0], rim[1], sin(a) * rim[0])
				var pb := Vector3(cos(b) * rim[0], rim[1], sin(b) * rim[0])
				PropFx.face(st, [pa, (pa + pb) * 0.5 + Vector3(0, 0.12 + 0.1 * RiseFx.odd(i * 3), 0), pb], PropFx.paint("FFC040", 0.8))
			PropFx.lathe(st, [[rim[0] * 0.96, 0.44, PropFx.paint("FFF6C8", 1.0)], [0.0, 0.5, PropFx.paint("FFF6C8", 1.0)]], 12))


## Eggs among black pebbles. One after another they crack, and a salamander of
## light runs out of each.
func _strew(glow: Bed, spots: Array, z) -> void:
	var stones := []
	for i in range(0, spots.size(), 2):
		stones.append([Transform3D(Basis(Vector3.UP, i * 1.9) * Basis.from_scale(Vector3(0.24, 0.13, 0.24) * (0.7 + 0.6 * RiseFx.odd(i))), spots[i] - Vector3(0, 0.03, 0)), 0.0])
	RiseFx.up(glow, RiseFx.boulder(), NEST[0], NEST[1], stones, maxf(z.left, 0.5), 0.08)
	var nests := []
	for i in range(1, spots.size(), 4):
		nests.append(spots[i])
	var n := nests.size()
	var life := maxf(z.left, 0.6)
	var crack := func(i: int) -> float: return 0.5 + (life - 1.1) * RiseFx.odd(i * 11 + 4)
	var lying := func(i: int, t: float, big: float) -> Transform3D:
		var s := big * (0.30 + 0.1 * RiseFx.odd(i * 3)) * clampf((life - t) / 0.3, 0.001, 1.0)
		return Transform3D(Basis(Vector3.UP, i * 2.1) * Basis(Vector3.RIGHT, 0.25 * (RiseFx.odd(i * 5) - 0.5)) * Basis.from_scale(Vector3.ONE * maxf(s, 0.001)), nests[i] - Vector3(0, 0.03, 0))
	PropFx.play(glow, egg(), n, life, z.radius + 1.0, func(i: int, t: float) -> Transform3D:
		var left: float = crack.call(i) - t
		if left <= 0.0:
			return PropFx.GONE
		var pose: Transform3D = lying.call(i, t, PropFx.pop(t - 0.01 * i, 60.0, 0.12))
		# It rocks before it goes.
		return pose.rotated_local(Vector3.BACK, 0.22 * sin(t * 34.0) * smoothstep(0.35, 0.0, left)))
	PropFx.play(glow, egg(true), n, life, z.radius + 1.0, func(i: int, t: float) -> Transform3D:
		return PropFx.GONE if t < crack.call(i) else lying.call(i, t, 1.0))
	for side: int in [1, -1]:
		PropFx.play(glow, newt(side), n, life, z.radius + 1.0, func(i: int, t: float) -> Transform3D:
			var on: float = t - crack.call(i)
			if on <= 0.0 or on > 0.6 or (int(on * 14.0) % 2 == 0) != (side > 0):
				return PropFx.GONE
			var from: Vector3 = nests[i]
			var a := TAU * RiseFx.odd(i * 13) + 1.6 * on
			# They stay on the coals: toward the middle of the bed from its edge.
			var way := (Vector3(0, 0, z.radius * 0.6) - from).normalized().rotated(Vector3.UP, 1.4 * sin(a))
			return Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis.from_scale(Vector3.ONE * 0.5 * PropFx.pop(on, 0.6, 0.1, 0.2)), from + way * 1.3 * on + Vector3(0, 0.06, 0)), {"glow": 1.25})


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	super(root, rec, sc, u, src)
	if rec.ground == "shovel_arc":
		var feet := Node3D.new()
		feet.position.y = -1.0 * sc
		root.add_child(feet)
		scatter(feet, 3, 1.1 * sc, 0.46 * sc, 0.5)


## The cut burns gold and what was in the fire runs on, still inside the arc.
func _swing(root: Node3D, reach: float, dir: Vector3, share: float) -> void:
	super(root, reach, dir, share)
	scatter(root, 5 if share > 0.9 else 3, reach * 0.95, 0.55, 0.55, deg_to_rad(130.0), 0.35, 0.05)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	if what != "coal":
		super(what, ev, u, target, root, rec)
		return
	# Instead of sparks, a salamander runs home to the nest.
	AbilityFx.flash(root, Vector3(0, 0.4, 0), Color(GOLD[1]), 0.7, 0.2)
	if not AbilityFx._ok(u) or not AbilityFx.viewer_sees(u):
		return
	var from := root.global_position
	scurry(root, clampi(int(ev.get("n", 1)), 1, 4), 0.55, 0.6, 9.0, func(i: int, k: float) -> Vector3:
		var to: Vector3 = (u.global_position - from) if is_instance_valid(u) else Vector3.ZERO
		to.y = 0.0
		var side := to.cross(Vector3.UP).normalized() * sin(k * PI) * (0.35 * (i - 1) + 0.2)
		return to * minf(k * k * 1.1, 1.0) + side + Vector3(0, 1.3 * smoothstep(0.75, 1.0, k), 0))


## The nest burns; there are no chimneys.
func _pile(m) -> Array:
	return [_flames(m, m._fire, [[Vector3(0, 0.04, -0.02), 0.46, 1.15, 0.0, Vector3(0, 1, -0.25)], [Vector3(0.13, 0, -0.04), 0.32, 0.75, 0.0, Vector3(0.25, 1, -0.4)], [Vector3(-0.13, 0, -0.04), 0.32, 0.8, 0.0, Vector3(-0.25, 1, -0.4)],
		[Vector3(0, -0.1, -0.08), 0.34, 0.6, 0.0, Vector3(0, 0.8, -0.7)]])]


## Basic attack: the flat of the blade, a short gold cut and two sparks of it.
func swung(root: Node3D, _rec: Dictionary, gap: float) -> bool:
	var reach := clampf(gap + 0.2, 1.4, 2.3)
	RibbonFx.slash(root, fire, reach, reach * 0.34, 0.95, -0.95, 0.09, 0.03, 0.2)
	FireRock.embers(root, 7, 0.4, Vector3(0, 0, reach * 0.8), {"speed": 2.2, "life": 0.5})
	return true


# ------------------------------------------------------------- departures

## The log has been lifted: rings of wet light, and the ones that missed it.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	PuffFx.burst(root, steam[0], steam[1], PuffFx.ring(9, 0.6 * sc, 0.6 * sc, 1.0, 0.5), 0.9, 0.4)
	StrandFx.up(root, StrandFx.hoop(), fire, [[Transform3D(Basis.from_scale(Vector3(1.5, 1, 1.5) * sc), Vector3(0, 0.08, 0)), 0.0, 0.16]], 0.8, {"swell": Vector2(0.3, 1.0), "taper": 0.0})
	scatter(root, 5, 1.8 * sc, 0.5 * sc, 0.9)
	return true


## His patches have gone dark one by one (the model's own). When he is gone the
## egg that rolled away still glows, and small ones come to it and lie down.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	var who := Wild.body(root)
	MomentKit.later(root, 0.85, func() -> void:
		PuffFx.burst(root, NEST[0], Color("8A8074"), PuffFx.ring(8, 0.6 * sc, 0.5 * sc, 0.8, 0.3), 0.8, 0.35))
	MomentKit.later(root, FireRock.SETTLED + 0.05, func() -> void:
		# Where the egg from his nest stopped rolling (entities/models/skins).
		var egg_at := Wild.lies(root, who, func(m) -> Node3D: return m.get("_egg_c"), Transform3D(Basis(), Vector3(1.0, 0.086, 0.3) * sc))
		var lying := egg_at * Transform3D(Basis(Vector3.BACK, 1.5), Vector3(0, 0, -0.034))
		var at := Vector3(egg_at.origin.x, 0, egg_at.origin.z)
		PropFx.play(root, egg(), 1, 1.5, 0.0, func(_i: int, t: float) -> Transform3D:
			var size := 0.18 * maxf(1.0 - smoothstep(1.2, 1.5, t), 0.001)
			return lying * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(0, -0.5 * size, 0)), {"glow": 2.0})
		scurry(root, 5, 0.42 * sc, 1.4, 2.4, func(i: int, u: float) -> Vector3:
			var a := TAU * i / 5.0 + 1.2 * u
			return at + Vector3(sin(a), 0, cos(a)) * lerpf(1.3, 0.3, minf(u * 1.5, 1.0)) * sc)
		AbilityFx.particles(root, {"tex": "spark", "col": Color(1.9, 1.35, 0.5), "size": 0.07, "amount": 8, "life": 1.0, "ring": [0.05, 0.3], "dir": Vector3.UP, "spread": 20.0, "speed": 0.8, "gravity": Vector3.ZERO, "pos": at, "once": true}))
	return true
