extends "res://visuals/fx_kits/rover.gd"
## War Beetle: gold shell plates turned up by the horn, dust beaten round by
## two wings far too small, a horn on a line, and six legs that dig in while
## the shell shuts over it.

const Works := preload("res://visuals/fx_kits/skins/clockwork.gd")
const SKIN := "rover_war_beetle"
const SHELL := [Color("6A4214"), Color("F0BE54")]
const STONE := Color("5E5A54")
const HORN := "4A2E1A"


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/rover_war_beetle.gdshader")


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	match rec.ground:
		"furrow":
			_cases(root, 0.95 * sc, 0.5, 0.55)
		"duststorm":
			_wings(root, sc, 0.95)
		"borehole":
			_cases(root, 1.05 * sc, 0.75, 0.9)
		"tread":
			_cases(root, 0.9 * sc, 0.45, 0.35)


## The shell claps open at its sides and shut again, a clack and a glint.
func _cases(root: Node3D, r: float, life: float, wide: float) -> void:
	PropFx.play(root, _case(), 2, life, r + 2.5, func(i: int, t: float) -> Transform3D:
		var s := -1.0 if i == 0 else 1.0
		var k := PropFx.pop(t, life, 0.08, 0.12)
		if k <= 0.0:
			return PropFx.GONE
		var open := sin(clampf(t / life, 0.0, 1.0) * PI) * wide
		return Transform3D(Basis(Vector3.BACK, -s * (0.25 + open)) * Basis.from_scale(Vector3(s * r * k, r * 0.95 * k, r * 1.15 * k)), Vector3(s * 0.22 * r, 0.25, -0.1)), Works.SHINE)


## Two clear wings out of its back, buzzing for all they are worth.
func _wings(root: Node3D, sc: float, life: float) -> void:
	PropFx.play(root, _wing(), 4, life, 4.0 * sc, func(i: int, t: float) -> Transform3D:
		var s := -1.0 if i % 2 == 0 else 1.0
		var back := i / 2
		var k := maxf(PropFx.pop(t - 0.04 * back, life - 0.04 * back, 0.14, 0.16), 0.001)
		var beat := 0.55 * sin(t * 70.0 + back * 1.4)
		return Transform3D(Basis(Vector3.UP, -s * (0.25 + 0.55 * back)) * Basis(Vector3.BACK, s * (0.35 + beat)) * Basis.from_scale(Vector3(s * 1.65, 1, 1.5 - 0.3 * back) * sc * k), Vector3(s * 0.15, 1.15, -0.2) * sc), {"rough": 0.2, "glow": 0.9})
	# The air they move.
	var gusts := []
	for i in 3:
		gusts.append([Transform3D(Basis.from_scale(Vector3(1, 1, 1) * (1.6 + 0.6 * i) * sc), Vector3(0, 0.25, 0)), 0.12 + 0.2 * i, 0.22])
	StrandFx.up(root, StrandFx.hoop(), [DUST[0].to_html(), "FFE6A0", "FFF8E0"], gusts, 0.55, {"swell": Vector2(0.3, 1.0), "taper": 0.0, "wriggle": 0.05, "strength": 0.6})


## Dozer Push: plates of gold deck curl away on both sides and scarabs jump for
## their lives.
func dash(u, rec: Dictionary) -> bool:
	super(u, rec)
	TrackFx.dash(u, 1.1, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP).normalized()
		PropFx.play(root, _case(), 2, 0.8, 3.0, func(i: int, t: float) -> Transform3D:
			var s := -1.0 if i == 0 else 1.0
			var k := maxf(PropFx.pop(t, 0.8, 0.1, 0.2), 0.001)
			var roll := Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.BACK, -s * (0.5 + 1.1 * smoothstep(0.0, 0.5, t)))
			return Transform3D(roll * Basis.from_scale(Vector3(s, 1.0, 1.0) * (0.55 + 0.2 * RiseFx.odd(n * 2 + i)) * k), side * s * (0.7 + 0.8 * t) + Vector3(0, 0.12 + 1.6 * t * (0.6 - t) * 2.0, 0)), Works.SHINE)
		StrandFx.up(root, StrandFx.arc(1.5), [DUST[0].to_html(), "FFD868", "FFF8E0"], [[Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis.from_scale(Vector3.ONE * 1.05), way * 0.5 + Vector3(0, 0.3, 0)), 0.0, 0.34]], 0.4, {"swell": Vector2(0.7, 1.15)}))
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	super(root, rec, sc, u, src)
	Works.sparks(root, Vector3.ZERO, Vector3.UP, 14, 4.6)
	if rec.ground == "furrow":
		Works.toss(root, _case(), 5, Vector3(0, -0.3, 0), 2.6, 4.2, 0.34 * sc, 0.75)


## Dust Cloud: gold scarabs wheel in it and the wing beat rolls through it.
func fill(field, zone: Node3D, rec: Dictionary) -> void:
	super(field, zone, rec)
	var r: float = field.ability.radius
	var last := maxf(field.ability.duration, 0.4) + float(field.ability.delay)
	SwarmFx.circle(zone, _scarab(), SHELL[1].darkened(0.25), Color("7AF0D0"), 14, r * 0.6, 0.42, last, {"wide": Vector2(0.3, 0.72) * r, "high": 0.9, "deep": 0.9, "laps": 0.35, "glow": 0.8})
	var gusts := []
	var count := maxi(int(last / 0.55), 1)
	for i in count:
		gusts.append([Transform3D(Basis.from_scale(Vector3.ONE * r * 0.86), Vector3(0, 0.2, 0)), 0.55 * i, 0.3])
	StrandFx.up(zone, StrandFx.hoop(), [DUST[0].to_html(), "F5D88A", "FFF8E0"], gusts, 0.8, {"swell": Vector2(0.15, 1.0), "taper": 0.0, "wriggle": 0.04, "strength": 0.45})


## Winch Line's hook is a rhinoceros horn, fork first.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	PropFx.play(node, _horn(), 1, HandShots.FLIGHT, 2.5, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, 0.12 * sin(t * 24.0)) * Basis.from_scale(Vector3.ONE * w * 1.45), Vector3(0, 0, -0.35 * w)), Works.SHINE)
	node.add_child(AbilityFx.sprite(Color(rec.color, 0.5), w * 1.1, "dot", Vector3(0, 0, 0.3 * w)))
	AbilityFx.particles(node, {"tex": "spark", "col": Color(1.8, 1.35, 0.6), "pos": Vector3(0, 0, -0.4 * w), "amount": 14, "life": 0.3,
		"speed": 2.0, "dir": Vector3.FORWARD, "spread": 40.0, "size": 0.07, "world": true})


## Drill Anchor: six legs come down out of the dust, one after another, and
## dig in where the drills would.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	var wait := maxf(area.delay, 0.1)
	PropFx.play(tel, _leg(), 6, wait * 1.5, 5.0, func(i: int, t: float) -> Transform3D:
		var k := clampf((t - wait * 0.07 * i) / (wait * 0.6), 0.0, 1.0)
		return _stand(i, k * k, minf(t / 0.08, 1.0)), Works.SHINE)
	for i in 6:
		var at := _foot(i)
		var bite := []
		for k in 3:
			bite.append([at, at.normalized() * 1.1 + Vector3(0, 1.2, 0), 0.45 + 0.2 * RiseFx.odd(k * 3 + i), wait * (0.6 + 0.07 * i + 0.05 * k)])
		_dust(tel, bite, 0.6)


static func _foot(i: int) -> Vector3:
	var a := TAU * (i + 0.5) / 6.0
	return Vector3(cos(a), 0, sin(a)) * 1.3


## Leg `i`: `down` 0 is raised, 1 planted.
static func _stand(i: int, down: float, size: float) -> Transform3D:
	var at := _foot(i)
	return Transform3D(Basis(Vector3.UP, atan2(at.x, at.z)) * Basis(Vector3.RIGHT, -0.7 * (1.0 - down)) * Basis.from_scale(Vector3.ONE * maxf(size, 0.001)), at + Vector3(0, 1.3 * (1.0 - down), 0))


func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	RiseFx.up(root, RiseFx.slab(), STONE, SHELL[1], RiseFx.ring(12, minf(r * 0.42, 1.8), Vector3(0.8, 0.8, 0.85), 0.6, 0.0, 0.5), 1.1, 0.25, 0.8)
	RiseFx.up(root, RiseFx.slab(), STONE, SHELL[1], RiseFx.ring(20, r * 0.8, Vector3(0.7, 0.5, 0.8), 0.6, 0.1, 0.6), 1.0, 0.25, 0.8)
	_dust(root, PuffFx.ring(18, r * 0.35, 1.2, 4.0, 1.5), 1.1)
	_dust(root, PuffFx.ring(16, r * 0.72, 0.9, 0.8, 1.2, 0.1), 0.9, 0.55)
	_stones(root, 14, Vector3(0, 0.3, 0), {"ring": 1.2, "out": 4.0, "up": 5.5, "size": 0.22, "life": 1.0})
	Works.toss(root, _case(), 7, Vector3(0, 0.3, 0), r * 0.7, 5.0, 0.36, 0.95)
	for i in 6:
		Works.sparks(root, _foot(i) + Vector3(0, 0.15, 0), (_foot(i).normalized() + Vector3.UP).normalized(), 7, 4.6)
	PropFx.play(root, _leg(), 6, 1.05, 5.0, func(i: int, t: float) -> Transform3D:
		var gone := clampf((1.05 - t) / 0.2, 0.0, 1.0)
		var shake := 0.05 * exp(-6.0 * t) * sin(t * 60.0)
		return _stand(i, 1.0 + shake, 1.0).translated(Vector3(0, -0.12 - 0.9 * (1.0 - gone), 0)), Works.SHINE)
	# And the shell shuts over it.
	GrowFx.up(root, GrowFx.shell(), SHELL[0], SHELL[1], GrowFx.ring(8, 0.95, Vector3(1.0, 1.05, 0.95), 0.0, 0.05, 0.05), 1.05,
		{"shut": 1.0, "bands": 2.0, "glow": 0.35, "rough": 0.3, "sheen": Color(1.0, 0.85, 0.5, 0.5), "sway": 0.0})


# ------------------------------------------------------------------ pieces

## Half a beetle's shell: the +X side of a dome one unit high and long, open
## underneath and along the seam.
static func _case() -> ArrayMesh:
	return PropFx.made("beetle_case", func(st: SurfaceTool) -> void:
		var shell := PropFx.paint("E2A93E", 0.03)
		var rim := PropFx.paint(Works.RICH, 0.25)
		var spot := PropFx.paint("7AF0D0", 0.8)
		var at := func(u: float, v: float) -> Vector3:
			# u runs from the seam over to the side, v from tail to neck.
			var wide := sin(clampf(v, 0.02, 0.98) * PI)
			return Vector3(sin(u) * 0.55 * pow(wide, 0.6), cos(u) * 0.55 * pow(wide, 0.6), (v - 0.5) * 1.1)
		const ROWS := 7
		const COLS := 5
		for i in ROWS:
			for k in COLS:
				var a := PI * 0.52 * k / COLS
				var b := PI * 0.52 * (k + 1) / COLS
				var c := float(i) / ROWS
				var d := float(i + 1) / ROWS
				var col := rim if k == COLS - 1 or k == 0 else (spot if k == 2 and i in [2, 4] else shell)
				PropFx.face(st, [at.call(a, c), at.call(b, c), at.call(b, d), at.call(a, d)], col))


## A clear wing reaching out along +X, one unit long.
static func _wing() -> ArrayMesh:
	return PropFx.made("beetle_wing", func(st: SurfaceTool) -> void:
		var skin := PropFx.paint("F2DCA0", 0.5)
		var vein := PropFx.paint("A8742A", 0.1)
		var rim := [Vector3(0, 0, 0.05), Vector3(0.45, 0, 0.16), Vector3(0.85, 0, 0.10), Vector3(1.0, 0, -0.06), Vector3(0.80, 0, -0.24), Vector3(0.40, 0, -0.26), Vector3(0.0, 0, -0.06)]
		PropFx.face(st, rim, skin)
		for p: Vector3 in [rim[1], rim[2], rim[3], rim[4], rim[5]]:
			var side := p.normalized().cross(Vector3.UP) * 0.014
			for y: float in [-0.008, 0.008]:
				var up := Vector3(0, y, 0)
				PropFx.face(st, [up + side, up - side, p + up - side * 0.4, p + up + side * 0.4], vein))


## A rhinoceros beetle's horn: a thick root, a rising neck and a wide fork
## toward +Z.
static func _horn() -> ArrayMesh:
	return PropFx.made("beetle_horn", func(st: SurfaceTool) -> void:
		var dark := PropFx.paint(HORN)
		var gold := PropFx.paint(Works.GOLD, 0.06)
		_limb(st, [Vector3(0, -0.06, -0.45), Vector3(0, -0.02, -0.1), Vector3(0, 0.08, 0.22)], [0.17, 0.12, 0.10], dark)
		for s: float in [-1.0, 1.0]:
			_limb(st, [Vector3(0, 0.06, 0.18), Vector3(0.18 * s, 0.10, 0.42), Vector3(0.30 * s, 0.10, 0.68), Vector3(0.20 * s, 0.05, 0.90)], [0.09, 0.075, 0.055, 0.005], gold)
		_limb(st, [Vector3(0, 0.05, -0.28), Vector3(0, 0.2, -0.12), Vector3(0, 0.26, 0.04)], [0.07, 0.045, 0.004], gold))


## A leg that stands on its claw at the middle and reaches back over its knee.
static func _leg() -> ArrayMesh:
	return PropFx.made("beetle_leg", func(st: SurfaceTool) -> void:
		var gold := PropFx.paint(Works.BRASS, 0.04)
		_limb(st, [Vector3(0, 0, 0.02), Vector3(0, 0.45, 0.10), Vector3(0, 1.05, -0.02)], [0.012, 0.085, 0.11], gold)
		_limb(st, [Vector3(0, 1.0, -0.02), Vector3(0, 0.95, -0.40), Vector3(0, 0.72, -0.75)], [0.12, 0.13, 0.09], PropFx.paint(HORN))
		for i in 3:
			var y := 0.35 + 0.22 * i
			_limb(st, [Vector3(0, y, 0.10), Vector3(0, y - 0.05, 0.27)], [0.045, 0.002], PropFx.paint(Works.RICH, 0.1)))


## A six-sided tube through `pts`, each as thick as in `r`.
static func _limb(st: SurfaceTool, pts: Array, r: Array, col: Color) -> void:
	var rings := []
	for i in pts.size():
		var way: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
		var up := side.cross(way)
		var ring := []
		for k in 6:
			var a := TAU * k / 6.0
			ring.append(pts[i] + (side * cos(a) + up * sin(a)) * float(r[i]))
		rings.append(ring)
	for i in pts.size() - 1:
		for k in 6:
			PropFx.face(st, [rings[i][k], rings[i][(k + 1) % 6], rings[i + 1][(k + 1) % 6], rings[i + 1][k]], col)


## A small gold scarab for SwarmFx.
static func _scarab() -> ArrayMesh:
	return RiseFx._made("war_scarab", func(st: SurfaceTool) -> void:
		SwarmFx._bug(st, [Vector2(0.0, -0.48), Vector2(0.24, -0.36), Vector2(0.34, -0.08), Vector2(0.30, 0.14), Vector2(0.17, 0.2), Vector2(0.15, 0.36), Vector2(0.0, 0.44)], [0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
		SwarmFx._wings(st, 0.5, 0.12, 0.3)
		for s: float in [-1.0, 1.0]:
			PropFx.box(st, Vector3(0.1 * s, 0.08, 0.4), Vector3(0.08, 0.08, 0.08), Color(1, 0, 0))
		PropFx.box(st, Vector3(0, 0.12, 0.52), Vector3(0.06, 0.06, 0.3), Color(0, 0, 0)))


# ---------------------------------------------------------- leaving, dying

## Somehow, it flies: the wash of two small wings and a very heavy beetle.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_dust(root, PuffFx.ring(18, 0.7 * sc, 1.0 * sc, 4.2, 0.5), 1.0, 0.55)
	var gusts := []
	for i in 4:
		gusts.append([Transform3D(Basis.from_scale(Vector3.ONE * (2.0 + 0.2 * i) * sc), Vector3(0, 0.2, 0)), 0.11 * i, 0.26])
	StrandFx.up(root, StrandFx.hoop(), [DUST[0].to_html(), "FFE6A0", "FFF8E0"], gusts, 0.5, {"swell": Vector2(0.2, 1.0), "taper": 0.0, "wriggle": 0.05, "strength": 0.6})
	_stones(root, 9, Vector3(0, 0.1, 0), {"ring": 0.7 * sc, "size": 0.1, "life": 0.7})
	return true


## On its back: two kicks raise two puffs, then dust settles over the shell.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	# On its back at 0.74 s, and the first kick; the second goes with it.
	for beat: float in [0.74, 1.03]:
		Works.later(root, beat, SKIN, func() -> void:
			_dust(root, PuffFx.ring(5, 0.7 * sc, 0.45 * sc, 1.0, 0.5), 0.6, 0.5))
	Works.later(root, VoyagerMoments.BODY_GONE, SKIN, func() -> void:
		_dust(root, PuffFx.ring(16, 0.8 * sc, 1.0 * sc, 2.2, 0.7), 1.1, 0.6)
		Works.toss(root, _case(), 6, Vector3(0, 0.5, 0), 1.8, 4.0, 0.42 * sc, 1.1)
		_sparks(root, Vector3(0, 0.5, 0), Vector3.UP, 14, 3.5))
	return true
