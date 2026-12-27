extends "res://visuals/fx_kits/comet.gd"
## Wish (Comet): a long tail of glitter and hoofprints of light. Gold paper
## first, then silver, then the colors of a galaxy. He is not cold, only bright;
## reach, timing and warnings are Comet's own.

const Heroes := preload("res://visuals/fx_kits/skins/small_heroes.gd")
## [low, high, how lit] of his stars, by form.
const STARS := [["E9B63A", "FFF0BE", 0.35], ["93A8EC", "EAF0FF", 0.7], ["9C78FF", "E6D6FF", 1.0]]
## Outer glow, body and heart of his tail, by form.
const GLITTER := [["B8800E", "FFD866", "FFFBE8"], ["4F68C4", "AFC2FF", "FFFFFF"], ["5A34D8", "AE86FF", "FFF4FF"]]
const DUST := [["B08A48", "FFF0C8"], ["7C88B0", "F2F5FF"], ["55409C", "DCCBFF"]]
const HOOF := ["FFD460", "B4C8FF", "B48CFF"]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/comet_wish.gdshader")
	motes = false


static func _star(f: int) -> ArrayMesh:
	return Heroes.star(STARS[f][0], STARS[f][1], STARS[f][2])


static func _stars(root: Node3D, f: int, count: int, at: Vector3, out: float, up: float, size: float, life := 0.8, delay := 0.0) -> void:
	Heroes.float_stars(root, _star(f), count + 2 * f, at, out, up, size, life, delay)
	Heroes.glitter(root, HOOF[f], count + 4 + 4 * f, at, out * 1.1, up, 0.08 + 0.01 * f, life, delay)


static func _mist(root: Node3D, f: int, puffs: Array, life := 0.6, thick := 0.3) -> void:
	PuffFx.burst(root, Color(DUST[f][0]), Color(DUST[f][1]), puffs, life, thick, {"glow": 0.4})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	match rec.ground:
		"sliver":
			_stars(root, f, 5, Vector3(0, 1.1, 0.4) * sc, 0.9 * sc, 0.5 * sc, 0.28 * sc, 0.6)
			Heroes.hoops(root, GLITTER[f], 0.8 * sc, 0.3 * sc, 1 + f, 0.45, 1.0)
		"coma":
			StrandFx.up(root, StrandFx.helix(1.6, 0.5), GLITTER[f], _wind(2 + f, 1.1 * sc, 1.7 * sc, 0.26), 0.7, {"spin": 6.0, "draw_time": 0.25, "beads": 6.0})
			_stars(root, f, 7, Vector3(0, 0.6, 0) * sc, 1.0 * sc, 1.4 * sc, 0.32 * sc, 0.9)
		"tailspin":
			Heroes.prints(root, Heroes.hoof(HOOF[f]), Heroes.round_prints(6, 0.6 * sc, 0.42 * sc, 0.2), 0.7)
		"longburn":
			# He kicks off: four hooves strike the deck and the glitter flies.
			Heroes.prints(root, Heroes.hoof(HOOF[f]), Heroes.round_prints(4, 0.55 * sc, 0.6 * sc, 0.1), 1.0, 1.4)
			Heroes.hoops(root, GLITTER[f], 1.5 * sc, 0.12, 2 + f, 0.6, 0.6, 0.22, Vector2(0.2, 1.1))
			_stars(root, f, 11, Vector3(0, 0.4, 0) * sc, 1.7 * sc, 1.5 * sc, 0.38 * sc, 1.0)
			_mist(root, f, PuffFx.ring(9, 0.5 * sc, 0.8 * sc, 2.6, 0.5), 0.7)
		_:
			# The wish is gathering: one star over his brow, prints of light below.
			Heroes.prints(root, Heroes.hoof(HOOF[f]), Heroes.round_prints(6, 0.7 * sc, 0.4 * sc, 0.45), 0.7)
			_stars(root, f, 5, Vector3(0, 0.4, 0) * sc, 0.8 * sc, 1.3 * sc, 0.26 * sc, 0.9)
			StrandFx.up(root, StrandFx.helix(1.2, 0.7), GLITTER[f], _wind(1 + f, 0.8 * sc, 1.5 * sc, 0.18), 0.7, {"spin": 5.0, "draw_time": 0.3})


static func _wind(count: int, r: float, tall: float, width: float) -> Array:
	var out := []
	for i in count:
		out.append([Transform3D(Basis(Vector3.UP, TAU * i / count) * Basis.from_scale(Vector3(r, tall, r)), Vector3(0, 0.1, 0)), 0.04 * i, width])
	return out


## Tail Spin: the whole length of his tail goes round, and hooves drum the ring.
## Coma Shell's burst: every star he had around him flies off.
func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	var r: float = area.radius
	if rec.ground == "coma":
		_stars(root, f, 16, Vector3(0, 0.8, 0), r * 0.95, 0.9, 0.38, 0.9)
		Heroes.hoops(root, GLITTER[f], r * 0.92, 0.2, 2, 0.5, 0.4, 0.26, Vector2(0.2, 1.0))
		_mist(root, f, PuffFx.ring(10, r * 0.4, 0.9, r * 1.1, 0.4), 0.7)
		return
	var arcs := []
	for i in 3 + 2 * f:
		var k := float(i) / (3 + 2 * f)
		arcs.append([Transform3D(Basis(Vector3.UP, TAU * k) * Basis.from_scale(Vector3.ONE * r * (0.94 - 0.28 * k)), Vector3(0, 0.25 + 0.9 * k, 0)), 0.02 * i, 0.62 - 0.2 * k])
	StrandFx.up(root, StrandFx.arc(2.5), GLITTER[f], arcs, 0.62, {"spin": -12.0, "wisp": 0.7, "swell": Vector2(0.45, 1.0), "wriggle": 0.06, "beads": 5.0})
	Heroes.prints(root, Heroes.hoof(HOOF[f]), Heroes.round_prints(int(r * 4.5), r * 0.72, 0.5, 0.3), 0.8, 1.4)
	_stars(root, f, 14, Vector3(0, 0.5, 0), r * 0.9, 1.0, 0.36, 0.85)
	_mist(root, f, PuffFx.ring(9, r * 0.55, 0.8, r * 0.8, 0.3), 0.6, 0.25)


## Coma Shell: the wishes people made keep him company while it lasts.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	Heroes.ring_stars(root, _star(f), 7 + 2 * f, 1.05 * sc, 0.95 * sc, 0.36 * sc, life, 2.4, 0.22)
	StrandFx.up(root, StrandFx.helix(1.25, 0.7), GLITTER[f], _wind(2, 1.0 * sc, 1.6 * sc, 0.26), life * 1.25, {"spin": 2.4, "wisp": 0.7, "beads": 5.0, "bead_speed": 0.6})
	if f > 0:
		Heroes.ring_stars(root, _star(f), 6, 0.8 * sc, 1.65 * sc, 0.22 * sc, life, -3.2, 0.1)
	Heroes.glitter(root, HOOF[f], 14 + 8 * f, Vector3(0, 0.9, 0) * sc, 1.2 * sc, 0.6, 0.08, life)


## A wish on its way: a star that spins at the head of a long glitter tail.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	PropFx.play(node, _star(f), 1, HandShots.FLIGHT, 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -0.9) * Basis(Vector3.BACK, t * 9.0) * Basis.from_scale(Vector3.ONE * w * 1.7), Vector3(0, 0, 0.1)), Heroes.LIT)
	var tails := [[Vector3(0, 0, 0.1), Vector3(0, 0, -w * (4.4 + f)), w * 1.0, 0.0]]
	for s: float in [-1.0, 1.0]:
		tails.append([Vector3(s * w * 0.35, 0.04, 0), Vector3(s * w * 0.15, 0.1, -w * (3.0 + f)), w * 0.4, 0.0])
	RayFx.light(node, GLITTER[f], tails, HandShots.FLIGHT, {"flow": 8.0, "tip": 0.9, "taper": 0.9, "boil": 0.6})
	node.add_child(AbilityFx.sprite(Color(Color(GLITTER[f][1]), 0.6), w * 1.6, "dot", Vector3.ZERO))
	PathFx.behind(node, 0.7, func(root: Node3D, _way: Vector3, _n: int) -> void:
		SkinKit.painting = null
		Heroes.glitter(root, HOOF[f], 5 + 3 * f, Vector3(0, 0.8, 0), 0.45, -0.4, 0.10, 0.8)
		if f > 0:
			Heroes.float_stars(root, _star(f), f, Vector3(0, 0.8, 0), 0.35, 0.1, 0.2, 0.6), 1.0)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	_stars(root, f, 6 if rec.ground != "longburn" else 10, Vector3.ZERO, 1.2 * sc, 0.5 * sc, 0.34 * sc, 0.75)
	HandShots.burst(root, GLITTER[f], 7, 1.0 * sc, 0.2, 0.3, 0.0)


## Long Burn: he gallops, and what is behind him is all light.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "longburn":
		return false
	SkinKit.painting = null
	var f := Heroes.form(rec)
	var on := AbilityFx.Follow.new()
	on.target = u
	on.offset = Vector3(0, 0.75, 0)
	on.until_not_dashing = true
	on.face_motion = true
	on.max_time = 2.0
	on.linger = 0.9
	if not AbilityFx.spawn_into_world(on, u.global_position + on.offset):
		return true
	var seen := Seen.new()
	seen.unit = u
	on.add_child(seen)
	var lines := []
	for i in 6 + 2 * f:
		var a := TAU * i / (6 + 2 * f)
		var side := Vector3(cos(a), sin(a) * 0.75, 0)
		lines.append([side * 0.5 + Vector3(0, 0, 0.3), Vector3.FORWARD * (3.2 + 0.8 * f + 1.5 * RiseFx.odd(i)) + side * 0.4, 0.3, 0.0])
	RayFx.light(on, GLITTER[f], lines, 60.0, {"flow": 9.0, "tip": 0.8, "taper": 0.8, "boil": 0.6})
	StrandFx.up(on, StrandFx.arc(2.4), GLITTER[f], [[Transform3D(Basis.from_scale(Vector3(0.95, 1, 1.15)), Vector3(0, -0.2, 0.25)), 0.0, 0.36]], 60.0, {"wisp": 0.5})
	TrackFx.dash(u, 0.62, func(root: Node3D, way: Vector3, n: int) -> void:
		SkinKit.painting = null
		Heroes.glitter(root, HOOF[f], 5 + 3 * f, Vector3(0, 0.7, 0), 0.7, -0.4, 0.11, 0.85)
		if n % 2 == 0:
			Heroes.float_stars(root, _star(f), 2 + f, Vector3(0, 0.7, 0) - way * 0.2, 0.6, 0.5, 0.28, 0.8), 1.0)
	return true


## The road he leaves: hoofprints of light down both sides of it and glitter
## lying over it until it goes out. The plain floor keeps showing its edge.
func dress(line, root: Node3D, rec: Dictionary) -> bool:
	if not line is LineHazard:
		return false
	SkinKit.painting = null
	var f := Heroes.form(rec)
	var far := maxf(line.length(), 0.4)
	var wide: float = line.width
	var last := maxf(line.duration, 0.3)
	var steps := []
	var n := clampi(int(far * 1.8), 4, 44)
	for i in n:
		var u := (i + 0.5) / n
		steps.append([Vector3((0.22 if i % 2 == 0 else -0.22) * wide, 0, (u - 0.5) * far), 0.0, 0.56, 0.16 * u])
	Heroes.prints(root, Heroes.hoof(HOOF[f]), steps, last, 1.4)
	var sides := []
	for s: float in [-1.0, 1.0]:
		sides.append([Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1, far, 1)), Vector3(s * wide * 0.46, 0.12, -far * 0.5)), 0.0, 0.2])
	StrandFx.up(root, StrandFx.line(), GLITTER[f], sides, last, {"taper": 0.0, "draw_time": 0.15, "beads": far / 2.0, "bead_speed": 0.8, "strength": 0.7})
	var sparks := clampi(int(far * (3.0 + 2.0 * f)), 8, 90)
	PropFx.play(root, _star(f), sparks, last, far + 2.0, func(i: int, t: float) -> Transform3D:
		var beat := maxf(sin(t * 3.0 + i * 2.4), 0.0)
		var s := (0.06 + 0.13 * RiseFx.odd(i * 7)) * beat * clampf((last - t) / 0.3, 0.0, 1.0)
		if s <= 0.001:
			return PropFx.GONE
		return Transform3D(Basis(Vector3.RIGHT, -0.7) * Basis(Vector3.BACK, i + t) * Basis.from_scale(Vector3.ONE * s),
			Vector3((RiseFx.odd(i * 3) - 0.5) * wide * 0.9, 0.12 + 0.35 * RiseFx.odd(i * 5) * beat, (RiseFx.odd(i * 11 + 1) - 0.5) * far)), Heroes.LIT)
	return false


## Basic attack: a small star thrown off his brow.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	PropFx.play(node, _star(f), 1, HandShots.FLIGHT, 1.5, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -0.8) * Basis(Vector3.BACK, t * 13.0) * Basis.from_scale(Vector3.ONE * 0.38), Vector3.ZERO), Heroes.LIT)
	HandShots.streak(node, GLITTER[f], 1.4 + 0.3 * f, 0.24)


func loose(f_: Node3D, rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	HandShots.hoop(f_, GLITTER[Heroes.form(rec)], 0.26, 0.2)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	Heroes.float_stars(root, _star(f), 3 + f, Vector3.ZERO, 0.5, 0.25, 0.18, 0.45)
	HandShots.burst(root, GLITTER[f], 6, 0.5, 0.13, 0.24, -0.6)


## He is through the top of the sky. The circle he ran still shines on the
## deck, and his tail hangs above it.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	Heroes.prints(root, Heroes.hoof(HOOF[f]), Heroes.round_prints(12, 0.95 * sc, 0.5 * sc, 0.35), 1.2, 1.4)
	RayFx.light(root, GLITTER[f], [[Vector3(0, 1.6, 0) * sc, Vector3(0.3, 6.5, -0.6) * sc, 0.6 * sc, 0.0]], 0.7, {"flow": 6.0, "tip": 0.6, "taper": 0.4, "boil": 0.6})
	StrandFx.up(root, StrandFx.helix(2.0, 0.35), GLITTER[f], _wind(2 + f, 0.8 * sc, 4.6 * sc, 0.24), 1.0, {"spin": 4.0, "draw_time": 0.2, "wisp": 0.6, "climb": 1.6})
	_stars(root, f, 12, Vector3(0, 1.6, 0) * sc, 0.9 * sc, 2.4 * sc, 0.32 * sc, 1.4)
	return true


## The model folds him into its own paper star, which flutters down and lies
## flat at 1.57 s. Glitter falls with it, and then one star goes back up.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	Heroes.glitter(root, HOOF[f], 20 + 6 * f, Vector3(0, 1.7, 0) * sc, 0.8 * sc, -1.6 * sc, 0.10, 1.1, 0.5)
	MomentKit.later(root, 1.6, func() -> void:
		SkinKit.painting = null
		_stars(root, f, 8, Vector3(0, 0.15, 0), 1.0 * sc, 0.5 * sc, 0.26 * sc, 1.15)
		Heroes.hoops(root, GLITTER[f], 1.0 * sc, 0.08, 1, 0.7, 0.0, 0.18, Vector2(0.15, 1.1))
		PropFx.play(root, _star(f), 1, 1.3, 6.0 * sc, func(_i: int, t: float) -> Transform3D:
			return Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.BACK, t * 4.0) * Basis.from_scale(Vector3.ONE * maxf(PropFx.pop(t, 1.3, 0.2, 0.4), 0.001) * 0.5 * sc), Vector3(0.15 * sin(t * 4.0), 0.2 + 2.6 * t * t, 0) * sc), Heroes.LIT)
		StrandFx.up(root, StrandFx.line(), GLITTER[f], [[Transform3D(Basis.from_scale(Vector3(1, 3.2, 1) * sc), Vector3(0, 0.1, 0)), 0.15, 0.16 * sc]], 1.0, {"draw_time": 0.7, "wisp": 0.6}))
	return true
