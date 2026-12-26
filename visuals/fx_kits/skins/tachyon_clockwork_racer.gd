extends "res://visuals/fx_kits/tachyon.gd"
## Clockwork Racer: every dial she calls up has the works to go with it. Brass
## wheels in mesh turn behind the light, a key winds the shot, and the way back
## is speed lines, exhaust and a wheel that came loose.

const Works := preload("res://visuals/fx_kits/skins/clockwork.gd")
const SKIN := "tachyon_clockwork_racer"
const SMOKE := [Color("6A6058"), Color("D8CFBE")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/tachyon_clockwork_racer.gdshader")


## A dial and the brass wheel it runs on: the wheel ticks, a notch at a time.
func _dial(root: Node3D, place: Transform3D, r: float, life: float, swell: Vector2, rate: float, delay := 0.0) -> void:
	super(root, place, r, life, swell, rate, delay)
	var teeth := 18 if r > 0.8 else 12
	PropFx.play(root, _rim(teeth), 1, life + delay, r * 2.0 + place.origin.length() + 1.0, func(_i: int, t: float) -> Transform3D:
		var on := t - delay
		var s := PropFx.pop(on, life, 0.1, 0.14)
		if s <= 0.0:
			return PropFx.GONE
		var wide := r * 1.86 * lerpf(swell.x, swell.y, smoothstep(0.0, 0.7, on / life))
		return place * Transform3D(Works.FLAT * Basis(Vector3.BACK, signf(rate) * _tick(on * absf(rate) * 0.5)) * Basis.from_scale(Vector3(wide * s, wide * s, minf(wide, 1.2))), Vector3.ZERO), Works.SHINE)


## `turn` radians, but in steps like an escapement's.
static func _tick(turn: float) -> float:
	const NOTCH := TAU / 18.0
	var k := turn / NOTCH
	return (floorf(k) + smoothstep(0.0, 0.4, k - floorf(k))) * NOTCH


## A thin toothed rim for a dial to sit in, one unit across.
static func _rim(teeth: int) -> ArrayMesh:
	return PropFx.made("racer_rim_%d" % teeth, func(st: SurfaceTool) -> void:
		var out := PackedVector2Array()
		for i in teeth:
			for k: Array in [[0.0, 0.445], [0.24, 0.445], [0.36, 0.5], [0.66, 0.5], [0.78, 0.445]]:
				var a := TAU * (i + float(k[0])) / teeth
				out.append(Vector2(cos(a), sin(a)) * float(k[1]))
		Works.band(st, out, 0.39, 0.05, PropFx.paint(Works.GOLD, 0.06), PropFx.paint("8A5A22")))


## Clock parts, not splinters of light.
func _shards(root: Node3D, r: float, count: int) -> void:
	super(root, r, count / 2)
	Works.toss(root, Works.cog(Works.BRASS, 8, 4), 5, Vector3(0, 0.9, 0), 1.2 + r, 4.2, 0.26, 0.75)
	Works.toss(root, Works.spring(Works.STEEL, 5.0), 3, Vector3(0, 0.9, 0), 1.0 + r, 5.0, 0.32, 0.8)


## A round she holds is a wound-up racer of its own: brass, with a little key.
func _round(root: Node3D, place: Transform3D, size: float) -> void:
	super(root, place, size)
	PropFx.play(root, Works.key(), 1, HandShots.FLIGHT, 3.0 + place.origin.length(), func(_i: int, t: float) -> Transform3D:
		# On its tail, turning as it runs down.
		return place * Transform3D(Basis(Vector3.BACK, t * 7.0) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3.ONE * size * 0.62), Vector3(0, 0, -0.62) * size), Works.SHINE)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	match rec.key:
		"tachyon:Q":
			# Three wheels in mesh, standing behind her shoulder.
			var up := Basis.from_scale(Vector3.ONE * sc)
			Works.spin(root, Works.cog(Works.GOLD, 12, 5), [[Transform3D(up * 0.95, Vector3(-0.05, 1.75, -0.75) * sc), 0.5, 0.0]], 0.75)
			Works.spin(root, Works.cog(Works.STEEL, 9, 4), [[Transform3D(up * 0.7, Vector3(0.68, 2.05, -0.75) * sc), -0.67, 0.05], [Transform3D(up * 0.7, Vector3(-0.76, 1.42, -0.75) * sc), -0.67, 0.1]], 0.75)
		"tachyon:W":
			_exhaust(root, sc, 6)
		"tachyon:E":
			_exhaust(root, sc, 5)
		"tachyon:R":
			# The key winds her up, all the way.
			PropFx.play(root, Works.key(Works.PALE), 1, 0.95, 4.0, func(_i: int, t: float) -> Transform3D:
				var s := maxf(PropFx.pop(t, 0.95, 0.12, 0.2), 0.001)
				return Transform3D(Basis(Vector3.UP, _tick(t * 13.0)) * Basis.from_scale(Vector3.ONE * 1.15 * sc * s), Vector3(0, 3.1 * sc, 0)), Works.SHINE)
			_exhaust(root, sc, 9)
			Works.orbit(root, Works.cog(Works.BRASS, 9, 4), 6, 1.35 * sc, 0.5 * sc, 0.5 * sc, -0.9, 0.95)


## Six pipes at once, up and out behind her.
func _exhaust(root: Node3D, sc: float, count: int) -> void:
	var puffs := []
	for i in count:
		var s := -1.0 if i % 2 else 1.0
		puffs.append([Vector3(s * (0.55 + 0.1 * (i / 2)), 1.7, -0.45) * sc, Vector3(s * 0.7, 1.7 + 0.5 * RiseFx.odd(i), -0.7), (0.34 + 0.16 * RiseFx.odd(i * 3)) * sc, 0.025 * i])
	PuffFx.burst(root, SMOKE[0], SMOKE[1], puffs, 0.7, 0.55)
	for s: float in [-1.0, 1.0]:
		Works.sparks(root, Vector3(s * 0.55, 1.7, -0.45) * sc, Vector3(s * 0.4, 1, -0.4).normalized(), 6, 3.4)


## Step Back: speed lines along the deck and a loose wheel bowling after her,
## between the gates.
func dash(u, rec: Dictionary) -> bool:
	super(u, rec)
	TrackFx.dash(u, 0.75, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP).normalized()
		var rays := []
		for i in 3:
			rays.append([side * (0.34 * (i - 1)) + Vector3(0, 0.35 + 0.55 * RiseFx.odd(n * 3 + i), 0) + way * 0.6, -way * (1.5 + RiseFx.odd(n + i)), 0.09, 0.02 * i])
		RayFx.light(root, GOLD, rays, 0.35, {"flow": 9.0, "foot": 0.1, "tip": 0.6, "taper": 0.6, "power": 0.8})
		PuffFx.burst(root, SMOKE[0], SMOKE[1], [[Vector3(0, 0.25, 0), -way * 0.8 + Vector3(0, 0.6, 0), 0.5, 0.0]], 0.6, 0.45)
		if n % 2 == 1:
			var roll := Basis(way, Vector3.UP, way.cross(Vector3.UP)).orthonormalized()
			PropFx.play(root, Works.cog(Works.GOLD, 10, 4), 1, 0.7, 3.0, func(_i: int, t: float) -> Transform3D:
				var s := maxf(PropFx.pop(t, 0.7), 0.001)
				return Transform3D(roll * Basis(Vector3.BACK, -t * 7.0) * Basis.from_scale(Vector3.ONE * 0.5 * s), side * 0.45 + way * t * 1.7 + Vector3(0, 0.25, 0)), Works.SHINE))
	return true


## Lead Shot comes down as clockwork and bursts as clockwork.
func land(strike, root: Node3D, rec: Dictionary, mat: ShaderMaterial) -> void:
	super(strike, root, rec, mat)
	if strike.mode == "unit":
		if AbilityFx.viewer_sees(strike.target):
			Works.toss(root, Works.cog(Works.BRASS, 8, 4), 4, Vector3(0, 1.1, 0), 1.8, 3.6, 0.2, 0.6)
		return
	var r: float = strike.radius
	Works.toss(root, Works.cog(Works.GOLD, 10, 4), 9, Vector3(0, 0.3, 0), r * 1.3, 6.0, 0.42, 0.95)
	Works.toss(root, Works.spring(Works.STEEL, 5.0), 5, Vector3(0, 0.3, 0), r, 7.0, 0.46, 1.0)


func struck(ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	if not super(ev, u, target, root, rec):
		return false
	Works.toss(root, Works.cog(Works.BRASS, 8, 4), 5, Vector3(0, 1.1 * AbilityFx._scale(target), 0), 2.0, 3.4, 0.2, 0.6)
	return true


## She shot straight up, wound down to nothing: the streak, six rings of
## exhaust, and her key, which spins a moment longer.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	RayFx.light(root, GOLD, [RayFx.column(Vector3.ZERO, 0.55 * sc, 11.0)], 0.4, {"flow": 14.0, "foot": 0.05})
	PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(12, 0.45 * sc, 0.7, 2.2, 0.4), 0.8, 0.55)
	Works.sparks(root, Vector3(0, 0.1, 0), Vector3.UP, 16, 5.0)
	PropFx.play(root, Works.key(Works.PALE), 1, 1.0, 4.0, func(_i: int, t: float) -> Transform3D:
		var s := maxf(clampf((1.0 - t) / 0.18, 0.0, 1.0), 0.001)
		return Transform3D(Basis(Vector3.UP, -26.0 * (t - 0.4 * t * t)) * Basis.from_scale(Vector3.ONE * 0.62 * sc * s), Vector3(0, 0.95 * sc - 0.7 * sc * smoothstep(0.55, 0.9, t), 0)), Works.SHINE)
	return true


## Wound down. A few wheels roll off when she goes; the spring is the model's.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	Works.sparks(root, Vector3(0, 1.0 * sc, -0.2), Vector3.BACK * -1.0 + Vector3.UP, 10, 3.0)
	Works.later(root, VoyagerMoments.BODY_GONE, SKIN, func() -> void:
		PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(10, 0.5 * sc, 0.7, 1.4, 0.6), 0.9, 0.5)
		# Her one spring is already out on the floor: only her gears are left.
		Works.toss(root, Works.cog(Works.STEEL, 8, 3), 4, Vector3(0, 0.4, 0), 1.4, 4.6, 0.24 * sc, 1.0)
		PropFx.play(root, Works.cog(Works.GOLD, 10, 4), 5, 1.3, 5.0, func(i: int, t: float) -> Transform3D:
			# Each rolls out on its rim, slows, and falls over.
			var a := TAU * i / 5.0 + 0.4
			var far := 1.9 * (1.0 - exp(-2.2 * t)) * (0.7 + 0.4 * RiseFx.odd(i))
			var size := (0.34 + 0.16 * RiseFx.odd(i * 3)) * sc
			var fall := smoothstep(0.7, 1.0, t) * PI * 0.5
			var out := Vector3(cos(a), 0, sin(a))
			var way := Basis(out, Vector3.UP, out.cross(Vector3.UP)).orthonormalized()
			var s := size * maxf(clampf((1.3 - t) / 0.18, 0.0, 1.0), 0.001)
			return Transform3D(way * Basis(Vector3.RIGHT, fall) * Basis(Vector3.BACK, -far / (size * 0.5)) * Basis.from_scale(Vector3.ONE * s), out * (0.3 + far) + Vector3(0, size * 0.5 * cos(fall) + 0.04, 0)), Works.SHINE))
	return true
