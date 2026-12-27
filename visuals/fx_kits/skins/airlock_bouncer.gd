extends "res://visuals/fx_kits/airlock.gd"
## Bouncer's effects: gold and velvet rope that hangs slack and snaps tight,
## and a club's round stamp on the floor. Outer Door is a ring of rope and
## posts. Reach and timing are Airlock's own. Presentation only.

const Ring := preload("res://visuals/fx_kits/skins/ring_wall.gd")
const GOLD := ["8A5A12", "FFC24D", "FFF6DC"]
const BRASS := "E8AE3C"
const VELVET := "6B3FA6"
const POSTS := 12


# --------------------------------------------------------------- the pieces

## One twist of velvet rope, 1 m long along +Z.
static func velvet() -> ArrayMesh:
	return _twist("velvet", PropFx.paint(VELVET, 0.35), PropFx.paint("9468D6", 0.45))


## The same in gold cord.
static func cord() -> ArrayMesh:
	return _twist("cord", PropFx.paint(BRASS, 0.7), PropFx.paint("FFE7AE", 0.9))


static func _twist(key: String, a: Color, b: Color) -> ArrayMesh:
	return PropFx.made("bouncer_" + key, func(st: SurfaceTool) -> void:
		const SIDES := 8
		for k in 2:
			for i in SIDES:
				var p := TAU * (i + k * 0.9) / SIDES
				var q := TAU * (i + 1 + k * 0.9) / SIDES
				var u := Vector3(cos(p), sin(p), 0) * 0.5
				var v := Vector3(cos(q), sin(q), 0) * 0.5
				var on := Vector3(0, 0, 0.5)
				var u2 := u.rotated(Vector3.BACK, TAU * 0.9 / SIDES)
				var v2 := v.rotated(Vector3.BACK, TAU * 0.9 / SIDES)
				PropFx.face(st, [u + on * k, v + on * k, v2 + on * (k + 1), u2 + on * (k + 1)], a if i % 4 < 2 else b))


## A gold post, 1 m tall, with a round head.
static func post() -> ArrayMesh:
	return PropFx.made("bouncer_post", func(st: SurfaceTool) -> void:
		var gold := PropFx.paint(BRASS, 0.18)
		var pale := PropFx.paint("FFE3A0", 0.3)
		PropFx.lathe(st, [[0.17, 0.0, gold], [0.17, 0.04, pale], [0.10, 0.09, gold], [0.045, 0.13, gold], [0.045, 0.80, pale], [0.08, 0.83, pale], [0.08, 0.88, gold], [0.05, 0.91, gold], [0.075, 0.95, gold], [0.075, 1.0, gold], [0.0, 1.04, gold]], 12))


## The ball on top of one: `hex` when it is a lamp.
static func ball(hex: String, lit: float) -> ArrayMesh:
	return PropFx.made("bouncer_ball_" + hex, func(st: SurfaceTool) -> void:
		var c := PropFx.paint(hex, lit)
		PropFx.lathe(st, [[0.0, -0.09, c], [0.065, -0.065, c], [0.09, 0.0, c], [0.065, 0.065, c], [0.0, 0.09, c]], 12))


## What he stamps, one unit in radius and facing +Z: two rings, a row of dots
## and his bow tie.
static func mark(tie := true) -> ArrayMesh:
	return PropFx.made("bouncer_mark_%s" % tie, func(st: SurfaceTool) -> void:
		var gold := PropFx.paint("FFC24D", 0.5)
		var pale := PropFx.paint("FFF0C8", 0.5)
		Ring.band(st, 0.94, 1.0, gold, 64)
		Ring.band(st, 0.87, 0.895, pale, 64)
		var dots := 24 if tie else 48
		for i in dots:
			var a := TAU * i / dots
			PropFx.box(st, Vector3(cos(a), sin(a), 0) * 0.80, Vector3.ONE * (0.045 if tie else 0.02), gold)
		if tie:
			for s: float in [-1.0, 1.0]:
				PropFx.sheet(st, PackedVector2Array([Vector2(0.07 * s, 0.08), Vector2(0.5 * s, 0.27), Vector2(0.56 * s, 0.0), Vector2(0.5 * s, -0.27), Vector2(0.07 * s, -0.08)]), 0.02, gold, Vector3.ZERO, pale)
			PropFx.sheet(st, PropFx.round_(0.10, 10), 0.05, pale))


## The hook at a rope's end.
static func hook() -> ArrayMesh:
	return PropFx.made("bouncer_hook", func(st: SurfaceTool) -> void:
		var gold := PropFx.paint(BRASS, 0.5)
		for i in 7:
			var a := -0.4 + 4.2 * i / 7.0
			PropFx.box(st, Vector3(cos(a), sin(a), 0) * 0.3, Vector3(0.16, 0.16, 0.14), gold)
		PropFx.box(st, Vector3(0, -0.42, 0), Vector3(0.2, 0.3, 0.2), gold))


## A rope from `a` to `b` that hangs `sag` low, snaps tight at `snap` seconds,
## shivers, and lets go of its far end just before `life`.
static func rope(root: Node3D, mesh: Mesh, a: Vector3, b: Vector3, thick: float, life: float, snap := 0.08, sag := 0.8, delay := 0.0) -> void:
	var links := clampi(int(a.distance_to(b) * 3.0), 6, 16)
	Ring.line(root, mesh, links, life + delay, a.length() + b.length() + 1.0, func(u: float, t: float) -> Vector3:
		t -= delay
		var hang := sag * (1.0 - smoothstep(0.0, snap, t))
		hang += 0.14 * sag * sin((t - snap) * 62.0) * exp(-(t - snap) * 11.0) * Ring.step(snap, t)
		var gone := smoothstep(life - 0.14, life, t)
		var p := a.lerp(b, u * minf(0.35 + t / maxf(snap, 0.01), 1.0) * (1.0 - gone))
		p.y = maxf(p.y - hang * 4.0 * u * (1.0 - u), 0.06)
		return p, func(t: float) -> float: return thick * smoothstep(delay, delay + 0.03, t) * smoothstep(life + delay, life + delay - 0.06, t))


static func hooks(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.24) -> void:
	PropFx.play(root, hook(), count, 0.8, out + up + 1.0, func(i: int, t: float) -> Transform3D:
		return PropFx.thrown(i, count, t, at, out, up, size, 0.8)).cast_shadow = Ring.NO_SHADOW


# --------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"pressure_slit":
			_air(root, PuffFx.ring(6, 0.45 * sc, 0.6, 1.4, 0.5), 0.45, 0.35)
		"sealed_off":
			Ring.stamp(root, mark(), Vector3.ZERO, 0.95 * sc, 0.6)
		_:
			Ring.stamp(root, mark(false), Vector3.ZERO, 1.1 * sc, 0.5)
			_air(root, PuffFx.ring(7, 0.8 * sc, 0.55, 1.6, 0.5), 0.45, 0.4)


## Pressure Cut: two gold cords snap tight along both edges of what it hits,
## with the blade of air between them.
func cut(root: Node3D, way: Vector3, far: float, wide := 1.0) -> void:
	var lane := _along(root, way)
	var blade := Blade.new()
	blade.far = far
	blade.wide = wide
	lane.add_child(blade)
	for m in blade._mats:
		m.set_shader_parameter("mid", Color("FFD98A"))
	for s: float in [-1.0, 1.0]:
		var x := s * wide * 0.5
		rope(lane, cord(), Vector3(x, 0.75, 0.3), Vector3(x, 0.75, far), 0.11, 0.42, 0.09, 0.9)
	StrokeFx.sweep(lane, GOLD, 1.9, 0.30, [[StrokeFx.at(Vector3(0, 1.0, 0.1), 1.25, 0.0, 0.62), 0.0], [StrokeFx.at(Vector3(0, 1.0, 0.1), 1.25, 0.0, -0.62, true), 0.05]], 0.34, {"cover": 0.3})
	# The far hooks bite.
	hooks(lane, 4, Vector3(0, 0.7, far), 1.4, 2.4, 0.2)
	_air(lane, PuffFx.ring(5, 0.3, 0.5, 1.2, 0.4, 0.08).map(func(p: Array) -> Array: return [p[0] + Vector3(0, 0.3, far), p[1], p[2], p[3]]), 0.45, 0.35)


## Overpressure's fuse: the rope goes round its target and pulls in.
func pressurize(root: Node3D, sc: float, secs: float) -> void:
	for k in 2:
		var y := (0.45 + 0.65 * k) * sc
		var spin := 1.0 if k == 0 else -1.0
		Ring.line(root, velvet() if k == 0 else cord(), 18, secs + 0.05, 3.5 * sc, func(u: float, t: float) -> Vector3:
			var shut := clampf(t / secs, 0.0, 1.0)
			var r := lerpf(2.0, 0.72, shut * shut) * sc
			var a := TAU * u * spin + 5.0 * t * spin
			return Vector3(cos(a) * r, y + 0.10 * sin(a * 3.0) * (1.0 - shut), sin(a) * r), func(t: float) -> float: return 0.15 * sc * smoothstep(0.0, 0.05, t))


## The breach: the rope bursts and a stamp as wide as the push hits the deck.
func breach(root: Node3D, r: float, rec: Dictionary) -> void:
	AbilityFx.flash(root, Vector3(0, 0.9, 0), Color("FFE9B8"), 1.0, 0.14)
	AbilityFx.ground_flash(root, rec, r, rec.accent).set_shader_parameter("edge_width", 0.018)
	Ring.stamp(root, mark(false), Vector3.ZERO, r, 0.62)
	Ring.stamp(root, mark(), Vector3.ZERO, r * 0.42, 0.7)
	# Its ends fly out to the edge.
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var way := Vector3(cos(a), 0, sin(a))
		var side := way.cross(Vector3.UP) * 0.35
		Ring.line(root, velvet() if i % 2 == 0 else cord(), 5, 0.42, r + 1.5, func(u: float, t: float) -> Vector3:
			var go := 1.0 - (1.0 - clampf(t / 0.32, 0.0, 1.0)) ** 2
			var p := way * r * (0.25 + 0.68 * go - 0.24 * u)
			return p + side * sin(u * 5.0 + t * 20.0) * (1.0 - go * 0.5) + Vector3.UP * (0.55 + 0.5 * go * (1.0 - go)), func(t: float) -> float: return 0.13 * smoothstep(0.42, 0.28, t))
	hooks(root, 10, Vector3(0, 0.7, 0), r * 1.5, 3.0)
	_air(root, PuffFx.ring(12, 0.9, 1.0, r * 1.9, 0.5), 0.6, 0.32, {"dense": 0.15})


## Vent Drag: a rope from hand to target, pulled taut the way it goes, and a
## stamp where it ends.
func vacuum(root: Node3D, way: Vector3, pull: float, sc: float) -> void:
	var lane := _along(root, way)
	rope(lane, velvet(), Vector3(0, 0.85 * sc, -1.7), Vector3(0, 0.85 * sc, pull), 0.18 * sc, 0.5, 0.10, 0.7)
	for s: float in [-1.0, 1.0]:
		rope(lane, cord(), Vector3(0.5 * s * sc, 0.5 * sc, -1.4), Vector3(0.5 * s * sc, 0.5 * sc, pull), 0.09, 0.42, 0.13, 0.5, 0.03)
	var puffs := []
	for i in 9:
		var a := i * 2.39996
		puffs.append([Vector3(cos(a) * 0.8, 0.7 + sin(a) * 0.4, -1.4 + 0.8 * RiseFx.odd(i)) * sc, Vector3(-cos(a) * 1.8, 0, 7.0 + 3.0 * RiseFx.odd(i * 5)), 0.9 + 0.3 * RiseFx.odd(i * 3), 0.05 * RiseFx.odd(i * 7)])
	_air(lane, puffs, 0.45, 0.24, {"grow": 1.5, "dense": 0.12})
	Ring.stamp(lane, mark(), Vector3(0, 0, pull), 0.85 * sc, 0.55, 0.16)


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	# Against someone Cut Off the seals bite again, as always.
	super(root, rec, sc, u, src)
	# A small stamp on the chest.
	PropFx.play(root, mark(), 1, 0.34, 2.0, func(_i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t, 0.34, 0.07, 0.10) * lerpf(1.5, 1.0, minf(t / 0.07, 1.0))
		return Transform3D(Ring.TOWARD * Basis(Vector3.BACK, 0.25) * Basis.from_scale(Vector3.ONE * maxf(0.42 * sc * k, 0.001)), Vector3(0, 0.1, 0.45 * sc)), {"glow": 1.1}).cast_shadow = Ring.NO_SHADOW


func struck(ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	if target.team != u.team:
		Ring.stamp(root, mark(), Vector3.ZERO, 0.95, 0.5)
	return super(ev, u, target, root, rec)


# ------------------------------------------------------------- Outer Door

func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if not thing is AirlockFx.DoorWall:
		return super(thing, root, rec)
	var r: float = thing.radius
	var dark := PropFx.paint("241C30", 0.05)
	var gold := PropFx.paint(BRASS, 0.3)
	Ring.foot(thing, "bouncer_foot", [[1.0, 0.0, dark], [1.0, 0.28, gold], [0.8, 0.34, gold], [-0.8, 0.34, gold], [-1.0, 0.28, dark], [-1.0, 0.0, dark]], 0.08, 0.20)
	var tall := func(i: float) -> float: return lerpf(1.35, 0.72, Ring.near(i, POSTS))
	Ring.stand(thing, post(), POSTS, 0.012, func(i: int) -> Transform3D:
		var at := Ring.spot(i, POSTS, r)
		return Transform3D(at.basis * Basis.from_scale(Vector3(1.15, tall.call(i), 1.15)), at.origin))
	Ring.lamps(thing, ball("FFE9B0", 1.0), ball("FF9A1F", 1.3), POSTS, 0.012, func(i: int) -> Transform3D:
		var at := Ring.spot(i, POSTS, r)
		return Transform3D(at.basis * Basis.from_scale(Vector3.ONE * 1.25), at.origin + Vector3.UP * tall.call(i) * 0.98))
	# Two ropes from post to post. They hang slack, then snap tight.
	const LINKS := 5
	for row in 2:
		Ring.stand(thing, velvet() if row == 0 else cord(), POSTS * LINKS, 0.0, func(n: int) -> Transform3D:
			var i := n / LINKS
			var p := func(u: float) -> Vector3:
				var t: float = thing._t - 0.16 - 0.012 * i
				var sag := 0.14 + 0.45 * (1.0 - smoothstep(0.0, 0.07, t)) + 0.10 * sin(t * 55.0) * exp(-maxf(t, 0.0) * 8.0)
				var a: Vector3 = Ring.spot(i, POSTS, r).origin + Vector3.UP * tall.call(i) * (0.86 if row == 0 else 0.56)
				var b: Vector3 = Ring.spot(i + 1, POSTS, r).origin + Vector3.UP * tall.call(i + 1) * (0.86 if row == 0 else 0.56)
				# On the ring itself, not across it.
				var flat := Ring.spot(i + u, POSTS, r).origin
				return flat + Vector3.UP * (lerpf(a.y, b.y, u) - sag * tall.call(i + 0.5) * 4.0 * u * (1.0 - u) * 0.8)
			var a: Vector3 = p.call(float(n % LINKS) / LINKS)
			var b: Vector3 = p.call(float(n % LINKS + 1) / LINKS)
			var w := 0.15 if row == 0 else 0.08
			return Transform3D(Basis.looking_at(a - b, Vector3.UP) * Basis.from_scale(Vector3(w, w, a.distance_to(b) * 1.06)), a), {"rough": 0.8})
	return true


func door_shut(root: Node3D, r: float) -> void:
	super(root, r)
	Ring.stamp(root, mark(false), Vector3.ZERO, r * 0.94, 0.7, 0.05)
	Ring.stamp(root, mark(), Vector3.ZERO, r * 0.45, 0.9, 0.12)


func door_opened(root: Node3D, r: float) -> void:
	_air(root, PuffFx.ring(20, r * 0.9, 1.0, 4.4, 0.5, 0.03), 0.7, 0.4)
	for i in 12:
		var a := TAU * i / 12.0
		hooks(root, 1, Vector3(cos(a), 0, sin(a)) * r + Vector3(0, 0.8, 0), 1.5, 2.0)


func warm_extra(target: Node3D, rec: Dictionary) -> void:
	super(target, rec)
	Ring.stamp(target, mark(), Vector3.ZERO, 1.0, 0.5)
	rope(target, velvet(), Vector3.ZERO, Vector3(0, 0, 2), 0.1, 0.4)
	rope(target, cord(), Vector3.ZERO, Vector3(0, 0, 2), 0.1, 0.4)
