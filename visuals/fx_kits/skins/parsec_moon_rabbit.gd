extends "res://visuals/fx_kits/parsec.gd"
## Moon Rabbit's effects: a gold moon, a wooden mallet and rice cakes. Folded
## space becomes moonlight and crescents, torn deck becomes dough, and pink
## petals drift down after it all. The reach, timing and warnings are all
## Parsec's own.

## Halo, body and heart of moonlight, and the pink of the blossom.
const LUNAR := ["B07A20", "FFE08A", "FFFDF0"]
const BLOSSOM := ["C04E8C", "FFB0D6", "FFF4FA"]
const FLOUR := [Color("A89C8C"), Color("FFFAF0")]
const LOOK := {"glow": 0.8, "rough": 0.6}


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/parsec_moon_rabbit.gdshader")
	motes = false


static func blossom() -> ArrayMesh:
	return DanceFx.petal("blossom", "FFB0D6", "FFE6F2")


static func petals(root: Node3D, count: int, r: float, high: float, size: float, life: float, out: float, up: float, delay := 0.0) -> void:
	DanceFx.drift(root, blossom(), count, r, high, size, life, out, up, delay)


static func flour(root: Node3D, count: int, r: float, size: float, out: float, life := 0.7, up := 0.6) -> void:
	PuffFx.burst(root, FLOUR[0], FLOUR[1], PuffFx.ring(count, r, size, out, up), life, 0.4)


## The big moon standing at `at`, that comes up by `rise` and fades by shrinking.
static func moon(root: Node3D, at: Vector3, size: float, life: float, rise := 0.8, delay := 0.0) -> void:
	PropFx.play(root, DanceFx.moon(), 1, life + delay, at.length() + size + absf(rise), func(_i: int, t: float) -> Transform3D:
		var k := t - delay
		var s := PropFx.pop(k, life, 0.2, 0.2)
		if s <= 0.0:
			return PropFx.GONE
		var up := 1.0 - pow(1.0 - clampf(k / (life * 0.7), 0.0, 0.999), 3.0)
		return Transform3D(Basis(Vector3.RIGHT, -0.4) * Basis.from_scale(Vector3.ONE * size * s), at + Vector3(0, rise * (up - 1.0), 0)), {"glow": 1.1, "rough": 0.7})


## The mallet swings over from behind and strikes the deck at `at` when `when`
## seconds have gone, bounces a little, and is gone.
static func pound(root: Node3D, at: Vector3, size: float, when: float, turn := 0.0, hold := 0.3) -> void:
	PropFx.play(root, DanceFx.mallet(), 1, when + hold, at.length() + size * 1.6, func(_i: int, t: float) -> Transform3D:
		var k := clampf(t / when, 0.0, 1.0)
		var after := maxf(t - when, 0.0)
		var swing := lerpf(-0.9, PI / 2.0 - 0.1, k * k * k) - 0.35 * absf(sin(after * 13.0)) * maxf(1.0 - after * 5.0, 0.0)
		var s := clampf(t / 0.08, 0.05, 1.0) * clampf((when + hold - t) / 0.12, 0.02, 1.0)
		# The head comes down on `at`; the hands are behind it.
		var b := Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, swing)
		return Transform3D(b * Basis.from_scale(Vector3.ONE * size * s), at + Basis(Vector3.UP, turn) * Vector3(0, 0.2, -0.86) * size), LOOK)


## The mark the mallet leaves: a round of light with crescents running out.
static func mark(root: Node3D, at: Vector3, r: float, life := 0.5, delay := 0.0) -> void:
	StrandFx.up(root, StrandFx.hoop(), LUNAR, [[Transform3D(Basis.from_scale(Vector3.ONE * r), at + Vector3(0, 0.07, 0)), delay, 0.2], [Transform3D(Basis.from_scale(Vector3.ONE * r * 0.72), at + Vector3(0, 0.09, 0)), delay + 0.08, 0.13]], life, {"swell": Vector2(0.2, 1.0), "taper": 0.0})


## Rice cakes that jump out of the blow and bounce.
static func cakes(root: Node3D, count: int, at: Vector3, size: float, out: float, up: float, life := 0.8) -> void:
	PropFx.play(root, DanceFx.rice_cake(), count, life, out * life + 3.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * (i + 0.5 * RiseFx.odd(i * 3)) / count
		var fast := up * (0.75 + 0.5 * RiseFx.odd(i * 7 + 1))
		var fly := fast / 7.0
		# One high jump, then a small one.
		var hop := t if t < fly else t - fly
		var h := fast * hop - 7.0 * hop * hop if t < fly else maxf(fast * 0.4 * hop - 7.0 * hop * hop, 0.0)
		var squash := 1.0 - 0.35 * exp(-absf(t - fly) * 22.0)
		var s := size * (0.8 + 0.4 * RiseFx.odd(i * 11)) * clampf(t / 0.06, 0.1, 1.0) * clampf((life - t) / 0.18, 0.02, 1.0)
		var way := Vector3(sin(a), 0, cos(a)) * out * (0.6 + 0.6 * RiseFx.odd(i * 5)) * minf(t, fly * 1.3)
		return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(2.0 - squash, squash, 2.0 - squash) * s), at + way + Vector3(0, maxf(h, 0.0), 0)), LOOK)


## Crescents take the place of the two triangles: horns up, one inside the other.
func _parallax() -> ArrayMesh:
	var pts := []
	for i in 13:
		var a := lerpf(-2.35, 2.35, i / 12.0)
		pts.append(Vector2(sin(a) * 0.46, 0.46 - cos(a) * 0.46))
	for i in 9:
		var a := lerpf(1.75, -1.75, i / 8.0)
		pts.append(Vector2(sin(a) * 0.36, 0.60 - cos(a) * 0.36))
	return StrandFx.sign_of("rabbit_crescent", pts)


func _flat() -> ArrayMesh:
	return StrandFx.hoop()


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"ram":
			_springs_of(root, sc, 0.8, 0.35)
			flour(root, 8, 0.45 * sc, 0.6 * sc, 3.0)
			petals(root, 6, 0.3 * sc, 0.7 * sc, 0.2 * sc, 0.8, 0.7 * sc, 0.4 * sc)
		"provoke":
			# Twice, always in time; land() is the second stroke.
			moon(root, Vector3(0, 1.75, -0.75) * sc, 0.95 * sc, 0.95)
			_signs(root, 3, 0.6 * sc, 0.8 * sc, 0.55, Vector2(0.6, 1.1), 0.0, LUNAR)
		"hop":
			_springs_of(root, sc, 1.2, 0.45)
			flour(root, 8, 0.35 * sc, 0.55 * sc, 2.6)
			petals(root, 8, 0.3 * sc, 0.6 * sc, 0.2 * sc, 0.9, 0.8 * sc, 0.8 * sc)
			mark(root, Vector3.ZERO, 0.95 * sc, 0.45)
		"parsec_jump":
			# The moon comes up behind him, and he is going there.
			moon(root, Vector3(0, 2.0, -0.9) * sc, 1.5 * sc, 1.2, 1.4 * sc)
			_springs_of(root, sc, 1.6, 0.7)
			RayFx.light(root, LUNAR, [RayFx.column(Vector3(0, 0, -0.4) * sc, 1.1 * sc, 10.0)], 0.8, {"flow": 9.0, "floor": 1.2 * sc})
			for i in 2:
				_signs(root, 3, 0.85 * sc, (1.2 - 0.3 * i) * sc, 0.75, Vector2(1.2, 0.7), 0.12 * i, LUNAR if i == 0 else BLOSSOM)
			petals(root, 18, 0.5 * sc, 1.6 * sc, 0.24 * sc, 1.3, 1.4 * sc, 0.8 * sc)
			flour(root, 11, 0.8 * sc, 0.8 * sc, 3.6, 0.9)
		_:
			# Distance braces him: the moon stands at his back for a moment.
			moon(root, Vector3(0, 1.45, -0.7) * sc, 0.8 * sc, 0.75, 0.4 * sc)
			_signs(root, 3, 0.95 * sc, 0.55 * sc, 0.6, Vector2(0.7, 1.05), 0.06, LUNAR)


## His springs, in gold.
func _springs_of(root: Node3D, sc: float, tall: float, life: float) -> void:
	var coils := []
	for s in [-1.0, 1.0]:
		coils.append([Transform3D(Basis.from_scale(Vector3(0.22, tall, 0.22) * sc), Vector3(s * 0.24 * sc, 0.02, 0)), 0.0, 0.13])
	StrandFx.up(root, StrandFx.helix(4.0), LUNAR, coils, life, {"swell": Vector2(0.35, 1.15), "taper": 0.0})


## Provoke holds: small moons go round him, full on one side and thin on the
## other, for as long as he is braced.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	if rec.ground != "provoke":
		return
	var long := clampf(float(ev.get("dur", 3.0)), 0.8, 4.0)
	var on := PilotFx.held(u, long + 0.3)
	if on == null:
		return
	var sc := AbilityFx._scale(u)
	PropFx.play(on, DanceFx.moon(), 5, long, 2.5 * sc, func(i: int, t: float) -> Transform3D:
		var s := PropFx.pop(t - 0.1 - 0.05 * i, long - 0.35, 0.2, 0.25)
		if s <= 0.0:
			return PropFx.GONE
		var a := TAU * i / 5.0 + t * 1.5
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.15) * Basis.from_scale(Vector3(1, 1, 1.4) * 0.27 * s * sc), Vector3(sin(a) * 1.0, 0.55 + 0.06 * sin(t * 4.0 + i * 2.0), cos(a) * 1.0) * sc), {"glow": 1.0, "rough": 0.7})
	StrandFx.up(on, StrandFx.hoop(), LUNAR, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.0 * sc), Vector3(0, 0.55 * sc, 0)), 0.1, 0.09]], long, {"taper": 0.0, "beads": 5.0, "bead_speed": 1.0})


## Ram: the mallet leads, with a crescent of moonlight on it. Hop is springs
## and petals.
func dash(u, rec: Dictionary) -> bool:
	SkinKit.painting = null
	var ram: bool = rec.ground == "ram"
	if not ram and rec.ground != "hop":
		return false
	var f := PilotFx.dash(u, 0.0)
	if f == null:
		return true
	if ram:
		var prow := []
		for i in 3:
			prow.append([Transform3D(Basis(Vector3.UP, 0.0) * Basis.from_scale(Vector3.ONE * (0.75 + 0.3 * i)), Vector3(0, 0.75 - 0.12 * i, 0.45 - 0.45 * i)), 0.0, 0.2])
		StrandFx.up(f, StrandFx.arc(2.5), LUNAR, prow, 60.0, {"beads": 3.0, "bead_speed": 4.0})
		PropFx.play(f, DanceFx.mallet(), 1, 60.0, 3.0, func(_i: int, t: float) -> Transform3D:
			return Transform3D(Basis(Vector3.UP, 0.35 * sin(t * 30.0)) * Basis(Vector3.RIGHT, 1.35) * Basis.from_scale(Vector3.ONE * 1.25 * clampf(t / 0.06, 0.1, 1.0)), Vector3(0.0, 0.75, 0.1)), LOOK)
		var edge := []
		for s in [-1.0, 1.0]:
			for i in 2:
				edge.append([Vector3(s * 0.3, 0.4 + 0.6 * i, 0.9), Vector3(s * (0.8 - 0.2 * i), 0, -2.4), 0.36 - 0.08 * i, 0.0])
		RayFx.light(f, LUNAR, edge, 60.0, {"flow": 13.0, "foot": 0.05, "tip": 0.7, "taper": 0.6})
	else:
		var hoops := []
		for i in 3:
			hoops.append([Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(0.5 + 0.2 * i, 1, 0.5 + 0.2 * i)), Vector3(0, 0.95, 0.4 - 0.35 * i)), 0.0, 0.13])
		StrandFx.up(f, StrandFx.hoop(), LUNAR, hoops, 60.0, {"taper": 0.0})
	PilotFx.path(f, 0.8, func(root: Node3D, _way: Vector3, n: int) -> void:
		petals(root, 3, 0.2, 0.7, 0.19, 0.8, 0.6, 0.3)
		flour(root, 3, 0.25, 0.55, 1.0, 0.6, 0.4)
		if ram and n % 2 == 0:
			cakes(root, 2, Vector3(0, 0.1, 0), 0.26, 1.4, 3.0, 0.65), 1.1)
	return true


## The jump comes in: the moon hangs over the spot, and gets bigger.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	if rec.ground != "parsec_jump":
		return
	var r: float = area.radius
	var fall := maxf(area.delay, 0.2)
	PropFx.play(tel, DanceFx.moon(), 1, 60.0, 9.0, func(_i: int, t: float) -> Transform3D:
		var k := clampf(t / fall, 0.0, 1.0)
		return Transform3D(Basis(Vector3.RIGHT, -0.45) * Basis.from_scale(Vector3.ONE * r * lerpf(0.12, 0.4, k) * clampf(t / 0.15, 0.05, 1.0)), Vector3(0, 3.4 - 0.7 * k, -r * 0.75)), {"glow": 1.1, "rough": 0.7})
	var shaft := RayFx.light(tel, LUNAR, [RayFx.column(Vector3.ZERO, r * 0.5, 11.0)], 60.0, {"flow": -8.0, "floor": r * 0.45})
	shaft.power = 0.1
	shaft.create_tween().tween_property(shaft, "power", 0.7, fall).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	# The rim fills like the days of a month: crescents, one after another.
	var parts := []
	for i in 10:
		var a := TAU * i / 10.0
		var way := Vector3(sin(a), 0, cos(a))
		parts.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * (0.8 - 0.2 * maxf(way.z, 0.0))), way * r * 0.84 + Vector3(0, 0.06, 0)), fall * 0.07 * i, 0.14])
	StrandFx.up(tel, _parallax(), LUNAR, parts, fall * 1.6, {"taper": 0.0, "beads": 3.0, "bead_speed": 1.5})
	petals(tel, 12, r * 0.2, 2.4, 0.24, fall + 0.5, r * 0.6, 0.2)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	match rec.ground:
		"provoke":
			# The blow that everyone in reach hears.
			_strike(root, r, 0.7)
			_signs(root, 9, r * 0.45, r * 0.24, 0.65, Vector2(0.45, 1.75), 0.0, LUNAR)
			cakes(root, 9, Vector3(0, 0.1, 0), 0.32, r * 0.95, 3.6)
			flour(root, 11, r * 0.4, r * 0.32, 4.0, 0.8)
		"parsec_jump":
			# He comes down on the deck like the mallet on the dough.
			RayFx.light(root, LUNAR, [RayFx.column(Vector3.ZERO, r * 0.5, 11.0)], 0.45, {"flow": 12.0, "floor": r * 0.5})
			_strike(root, r, 1.0)
			for i in 3:
				var a := TAU * i / 3.0 + PI / 3.0
				pound(root, Vector3(sin(a), 0, cos(a)) * r * 0.62, 1.15, 0.2 + 0.1 * i, a + PI, 0.3)
				mark(root, Vector3(sin(a), 0, cos(a)) * r * 0.62, r * 0.3, 0.5, 0.2 + 0.1 * i)
			cakes(root, 18, Vector3(0, 0.1, 0), 0.5, r * 0.95, 5.4, 1.1)
			petals(root, 26, r * 0.4, 0.8, 0.28, 1.4, r * 0.5, 1.6)
			flour(root, 16, r * 0.42, r * 0.34, 4.6, 1.0, 0.8)
		"ram":
			_strike(root, r, 0.55)
			pound(root, Vector3.ZERO, 1.25, 0.11, 0.0, 0.32)
			cakes(root, 7, Vector3(0, 0.1, 0), 0.3, r * 1.2, 3.8)
			petals(root, 9, r * 0.3, 0.4, 0.22, 0.9, r * 0.6, 0.9)
			flour(root, 8, r * 0.4, r * 0.42, 2.8)


## The mark of one blow, `r` wide: rings and a flower of moonlight.
func _strike(root: Node3D, r: float, power: float) -> void:
	mark(root, Vector3.ZERO, r * 0.96, 0.5 + 0.2 * power)
	var rays := []
	for i in 12:
		var a := TAU * i / 12.0
		var way := Vector3(sin(a), 0.12, cos(a))
		rays.append([way * r * 0.2, way * r * (0.72 if i % 2 == 0 else 0.5), r * 0.10, 0.0])
	RayFx.light(root, LUNAR, rays, 0.32, {"tip": 0.9, "taper": 0.7}).power = power
	AbilityFx.flash(root, Vector3(0, 0.3, 0), Color(LUNAR[1]), r * 0.5 * power + 0.4, 0.2)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	var feet := Node3D.new()
	feet.position.y = -1.0 * sc
	root.add_child(feet)
	mark(feet, Vector3.ZERO, 0.95 * sc, 0.45)
	petals(feet, 7, 0.2 * sc, 0.9 * sc, 0.2 * sc, 0.8, 0.8 * sc, 0.4 * sc)
	HandShots.burst(root, LUNAR if rec.ground != "provoke" else BLOSSOM, 8, 0.8 * sc, 0.15, 0.26, 0.0)


## One hop, and he is a small shape on the moon. It goes on up with him at work.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var life := 1.45
	var way := func(t: float) -> Vector3:
		return Vector3(0, 1.25 + 0.5 * t + 3.0 * t * t, -0.95) * sc
	var size := func(t: float) -> float:
		return (1.1 - 0.3 * t / life) * sc * clampf((life - t) / 0.2, 0.02, 1.0)
	PropFx.play(root, DanceFx.moon(), 1, life, 9.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -0.3) * Basis.from_scale(Vector3.ONE * size.call(t)), way.call(t)), {"glow": 1.1, "rough": 0.7})
	PropFx.play(root, DanceFx.rabbit_shape(), 1, life, 9.0, func(_i: int, t: float) -> Transform3D:
		var b := Basis(Vector3.RIGHT, -0.3)
		var s: float = size.call(t)
		return Transform3D(b * Basis(Vector3.BACK, 0.12 * sin(t * 14.0)) * Basis.from_scale(Vector3.ONE * 0.75 * s), way.call(t) + b * Vector3(0.0, -0.42, 0.14) * s), {"glow": 0.0})
	RayFx.light(root, LUNAR, [RayFx.column(Vector3(0, 0, -1.3) * sc, 1.0 * sc, 9.0)], 0.7, {"flow": 6.0, "floor": 1.0 * sc}).power = 0.5
	petals(root, 16, 0.4 * sc, 1.9 * sc, 0.22 * sc, 1.45, 1.2 * sc, 0.5 * sc)
	flour(root, 7, 0.4 * sc, 0.6 * sc, 2.0)
	return true


## The moon has gone down behind him. When he is gone its light goes too, and
## the petals settle.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	petals(root, 8, 0.5 * sc, 2.0 * sc, 0.2 * sc, 1.5, 0.7 * sc, 0.1 * sc, 0.1)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		SkinKit.painting = null
		# The last of its rim sinks into the deck.
		StrandFx.up(root, StrandFx.arc(3.0), LUNAR, [[Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis(Vector3.UP, 0.0) * Basis.from_scale(Vector3.ONE * 1.0 * sc), Vector3(0, -0.45, -0.9) * sc), 0.0, 0.16]], 0.9, {"climb": -0.5 * sc})
		StrandFx.up(root, StrandFx.hoop(), LUNAR, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.25 * sc), Vector3(0, 0.07, 0)), 0.0, 0.12]], 1.1, {"swell": Vector2(1.0, 0.1), "taper": 0.0})
		petals(root, 20, 0.5 * sc, 1.1 * sc, 0.22 * sc, 1.5, 0.9 * sc, 0.4 * sc))
	return true
