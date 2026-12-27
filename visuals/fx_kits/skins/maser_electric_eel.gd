extends "res://visuals/fx_kits/maser.gd"
## Electric Eel (Maser): white-gold sparks that crawl over the floor, ripples
## and small eels of light. Kick Pulse discharges a ring under them. Every
## width, range and time is Maser's own.

const SPARK := ["B98A2A", "FFE08C", "FFFDF2"]
const BELLY := Color("FFE9A8")
const RIPPLE := ["7C7450", "EFE3B0", "FFFDF0"]


# ------------------------------------------------------------------ pieces

## A crumb of light, one unit long down +Z.
static func crumb() -> ArrayMesh:
	return PropFx.made("eel_crumb", func(st: SurfaceTool) -> void:
		var lit := PropFx.paint("FFF3C8", 2.0)
		var rim := [Vector3(0.12, 0, 0), Vector3(0, 0.12, 0), Vector3(-0.12, 0, 0), Vector3(0, -0.12, 0)]
		for i in 4:
			var a: Vector3 = rim[i]
			var b: Vector3 = rim[(i + 1) % 4]
			PropFx.face(st, [Vector3(0, 0, 0.5), a, b], lit)
			PropFx.face(st, [Vector3(0, 0, -0.5), b, a], lit))


## One link of an eel of light: a smooth bead, one unit wide.
static func link() -> ArrayMesh:
	return PropFx.made("eel_link", func(st: SurfaceTool) -> void:
		var back := PropFx.paint("E9B84A", 0.9)
		var belly := PropFx.paint("FFF6D8", 1.5)
		PropFx.lathe(st, [[0.001, -0.5, belly], [0.36, -0.34, belly], [0.5, 0.0, back], [0.36, 0.34, back], [0.001, 0.5, back]], 10))


## Sparks that crawl over the floor from `r0` to `r1`, never straight: each
## stops, turns and runs on.
static func _crawl(root: Node3D, count: int, r0: float, r1: float, life: float, size := 0.30, at := Vector3.ZERO) -> void:
	var spot := func(i: int, t: float) -> Vector3:
		var u := clampf(t / life, 0.0, 1.0)
		# It runs in little rushes.
		var step := u * 5.0 + RiseFx.odd(i)
		var run := (floorf(step) + smoothstep(0.35, 1.0, step - floorf(step))) / 6.0
		var a := TAU * (i + 0.6 * RiseFx.odd(i * 3)) / count + 0.32 * sin(floorf(step) * 2.4 + i * 1.7) + 0.10 * sin(t * 40.0 + i)
		var r := lerpf(r0, r1, clampf(run, 0.0, 1.0))
		return at + Vector3(sin(a) * r, 0.09, cos(a) * r)
	PropFx.play(root, crumb(), count * 2, life, r1 + at.length() + 1.0, func(i: int, t: float) -> Transform3D:
		# Two crumbs a spark: a head and a shorter one behind it.
		var n := i / 2
		var late := t - 0.035 * (i % 2) - 0.05 * RiseFx.odd(n * 7)
		var s := PropFx.pop(late, life * (0.8 + 0.2 * RiseFx.odd(n * 5)), 0.05, 0.15) * size * (1.0 if i % 2 == 0 else 0.6)
		if s <= 0.0:
			return PropFx.GONE
		var p: Vector3 = spot.call(n, late)
		var way: Vector3 = spot.call(n, late + 0.03) - p
		var yaw := atan2(way.x, way.z) if way.length() > 0.002 else float(n)
		return Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(0.7, 0.7, 1.3) * s), p), {"glow": 2.0}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## An eel of light that swims along `path` (t -> Vector3) for `life` seconds.
static func _eel(root: Node3D, path: Callable, life: float, reach: float, size := 0.15, count := 13, delay := 0.0) -> void:
	PropFx.play(root, link(), count, life + delay, reach, func(i: int, t: float) -> Transform3D:
		var u := float(i) / (count - 1)
		var late := t - delay - 0.028 * i
		# Thick behind the head, thin at the tail.
		var s := PropFx.pop(late, life - 0.028 * count, 0.08, 0.12) * size * 1.45 * (0.75 if i == 0 else lerpf(1.0, 0.25, u))
		if s <= 0.0:
			return PropFx.GONE
		var p: Vector3 = path.call(late)
		return Transform3D(Basis.from_scale(Vector3(s, s * 0.9, s)), p), {"glow": 1.5}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## `count` eels that swim round a body from `low` to `high`.
static func _round(root: Node3D, count: int, r: float, low: float, high: float, life: float, laps := 1.2, size := 0.14) -> void:
	for k in count:
		_eel(root, func(t: float) -> Vector3:
			var u := t / life
			var a := TAU * (float(k) / count + laps * u)
			var rr := r * (1.0 + 0.10 * sin(t * 11.0 + k))
			return Vector3(sin(a) * rr, lerpf(low, high, u) + 0.07 * sin(t * 9.0 + k * 2.0), cos(a) * rr), life, r + high + 1.0, size)


static func _ripples(root: Node3D, rows: Array, life: float, y := 0.09, width := 0.12) -> void:
	var out := []
	for r: Array in rows:
		out.append([Transform3D(Basis.from_scale(Vector3(r[0], 1, r[0])), Vector3(0, y, 0)), r[1], width])
	StrandFx.up(root, StrandFx.hoop(), RIPPLE, out, life, {"swell": Vector2(0.15, 1.0), "taper": 0.0})


## A spark that jumps: a flash and short needles of light.
static func _snap(root: Node3D, at: Vector3, size: float, count := 7) -> void:
	AbilityFx.flash(root, at, Color(SPARK[1]), 1.1 * size, 0.16)
	var rays := []
	for i in count:
		var a := i * 2.39996
		var way := Vector3(sin(a), 0.7 * RiseFx.odd(i) + 0.1, cos(a)).normalized()
		rays.append([at, way * size * (0.5 + 0.5 * RiseFx.odd(i * 5)), 0.10 * size, 0.02 * RiseFx.odd(i * 3)])
	RayFx.light(root, SPARK, rays, 0.2, {"tip": 0.8, "taper": 0.8, "boil": 0.5})


# --------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"long_pulse":
			_ripples(root, [[1.4 * sc, 0.0], [0.9 * sc, 0.07]], 0.5)
			_crawl(root, 9, 0.3 * sc, 1.5 * sc, 0.55, 0.30 * sc)
			_snap(root, Vector3(0, 1.1, 0.5) * sc, 0.8 * sc)
		"held_note":
			_round(root, 3, 0.75 * sc, 0.15 * sc, 1.6 * sc, 0.95, 1.0, 0.16 * sc)
			_ripples(root, [[1.1 * sc, 0.0], [0.8 * sc, 0.1]], 0.6)
			PaneFx.pool(root, Color(SPARK[1]), 1.3 * sc, 0.8, 0.4)
		"kick_pulse":
			# The whole charge goes into the floor and runs out as a ring.
			RayFx.light(root, SPARK, [[Vector3(0, 1.0 * sc, 0.25 * sc), Vector3(0, -0.95 * sc, 0.1 * sc), 0.7 * sc, 0.0]], 0.22, {"tip": 0.02, "boil": 0.9, "flow": 14.0})
			StrandFx.up(root, StrandFx.hoop(), SPARK, [[Transform3D(Basis.from_scale(Vector3(3, 1, 3)), Vector3(0, 0.14, 0)), 0.0, 0.26], [Transform3D(Basis.from_scale(Vector3(2.3, 1, 2.3)), Vector3(0, 0.1, 0)), 0.06, 0.14]], 0.5, {"swell": Vector2(0.1, 1.0), "taper": 0.0, "wriggle": 0.10, "wriggle_size": 6.0})
			_crawl(root, 18, 0.3, 2.9, 0.6, 0.38)
			_ripples(root, [[2.6, 0.12], [1.6, 0.2]], 0.6)
			PaneFx.pool(root, Color(SPARK[1]), 3.0, 0.45, 0.6)
		"standing":
			_snap(root, Vector3(0, 1.2, 0.5) * sc, 1.2 * sc, 10)
			_round(root, 2, 0.7 * sc, 0.3 * sc, 1.5 * sc, 0.8, 1.3, 0.17 * sc)
			_crawl(root, 11, 0.3 * sc, 1.8 * sc, 0.65, 0.32 * sc)
			PaneFx.pool(root, Color(SPARK[1]), 1.8 * sc, 0.7, 0.55)
		_:
			_snap(root, Vector3(0, 1.1, 0.5) * sc, 0.55 * sc)


## Hold The Note: an eel keeps swimming up round them while it lasts.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	if rec.ground != "held_note":
		return
	SkinKit.painting = null
	_round(root, 2, 0.68 * sc, 0.35 * sc, 1.25 * sc, life, life * 0.55, 0.13 * sc)
	var out := []
	for i in int(life / 0.6):
		out.append([Transform3D(Basis.from_scale(Vector3(0.95, 1, 0.95) * sc), Vector3(0, 0.1, 0)), 0.6 * i, 0.09])
	StrandFx.up(root, StrandFx.hoop(), RIPPLE, out, 0.8, {"swell": Vector2(0.25, 1.0), "taper": 0.0})


## Long Pulse let go: Maser's own beam, with two eels running down it and
## sparks on the floor under it.
func lit(beam, a: Vector3, b: Vector3, w: float, rec: Dictionary) -> bool:
	var done := super(beam, a, b, w, rec)
	SkinKit.painting = null
	var way := b - a
	var root := AbilityFx.spawn_root(a, 1.0)
	if root == null or way.length() < 0.3:
		return done
	var wide: float = maxf(beam.width, w) * 0.34
	var dir := way.normalized()
	var side := dir.cross(Vector3.UP).normalized()
	for k in 2:
		var s := 1.0 if k == 0 else -1.0
		_eel(root, func(t: float) -> Vector3:
			var u := clampf(t / 0.42, 0.0, 1.0)
			return way * u + side * sin(u * 13.0 + PI * k) * wide + Vector3(0, 0.12 * s * cos(u * 13.0), 0), 0.75, way.length() + 1.0, 0.20, 12)
	PropFx.play(root, crumb(), 16, 0.7, way.length() + 2.0, func(i: int, t: float) -> Transform3D:
		var u := (i + 0.5 * RiseFx.odd(i)) / 16.0
		var s := PropFx.pop(t - 0.25 * u, 0.4, 0.05, 0.15) * 0.32
		var off := side * (RiseFx.odd(i * 3) - 0.5) * wide * 3.0 * (1.0 + t)
		return Transform3D(Basis(Vector3.UP, i * 2.1 + floorf(t * 14.0) * 0.8) * Basis.from_scale(Vector3.ONE * s), way * u + off + Vector3(0, 0.08 - a.y, 0)) if s > 0.0 else PropFx.GONE, {"glow": 2.0}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return done


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	SkinKit.painting = null
	if not rec.ground in ["long_pulse", "kick_pulse"]:
		return
	_snap(root, Vector3.ZERO, sc, 9)
	_round(root, 1, 0.55 * sc, -0.4 * sc, 0.4 * sc, 0.55, 1.1, 0.14 * sc)
	_crawl(root, 7, 0.2, 1.0 * sc, 0.45, 0.28, Vector3(0, -root.position.y, 0))


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	super(what, ev, u, target, root, rec)
	SkinKit.painting = null
	if what == "in_phase" or what.begins_with("passive_phase_"):
		var n := clampi(int(ev.get("n", 1)), 1, 5)
		_crawl(root, 2 + n, 0.2, 0.55 + 0.10 * n, 0.35 + 0.04 * n, 0.24)
		if n == 5:
			_round(root, 1, 0.6, 0.6, 1.5, 0.6, 1.3, 0.14)
	elif what == "r_break":
		_snap(root, Vector3(0, 1.05, 0), 1.2, 11)
		_crawl(root, 10, 0.2, 1.5, 0.5, 0.32)


func shot_landed(root: Node3D, _rec: Dictionary, _u) -> bool:
	SkinKit.painting = null
	_snap(root, Vector3.ZERO, 0.6, 5)
	return true


func _lock() -> Lock:
	return Current.new()


## Standing Wave with an eel of light that swims from one end to the other
## and back for as long as it holds.
class Current extends "res://visuals/fx_kits/maser.gd".Lock:
	const LINKS := 14
	var _eel_of: PropFx.Props

	func _ready() -> void:
		super()
		_eel_of = PropFx.play(self, load("res://visuals/fx_kits/skins/maser_electric_eel.gd").link(), LINKS, 600.0, 14.0, _swim, {"glow": 1.5})
		_eel_of.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	func _swim(i: int, t: float) -> Transform3D:
		if not AbilityFx._ok(to) or _gone > 0.0 or t < 0.12:
			return PropFx.GONE
		var way := to.global_position + Vector3(0, 1.05, 0) - global_position
		var late := (t - 0.03 * i) * 0.9
		var u := 0.5 - 0.5 * cos(late * PI)
		var side := way.cross(Vector3.UP).normalized()
		var at := way * lerpf(0.06, 0.94, u) + side * 0.26 * sin(late * 12.0) + Vector3(0, 0.16 * cos(late * 12.0), 0)
		var s := 0.27 * power * (0.75 if i == 0 else lerpf(1.0, 0.25, float(i) / (LINKS - 1)))
		return Transform3D(Basis.from_scale(Vector3.ONE * s), at)


# ------------------------------------------------- recall and death

## The cave is gone: one spark is left, and it runs off over the floor.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	_snap(root, Vector3(0, 0.75, 0.1) * sc, 0.55 * sc, 6)
	_ripples(root, [[1.1 * sc, 0.0], [0.7 * sc, 0.1]], 0.7)
	_crawl(root, 5, 0.2 * sc, 1.4 * sc, 0.9, 0.28 * sc)
	return true


## The last spark has jumped between the prongs. What is left crawls away.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	MomentKit.later(root, 1.55, func() -> void:
		_snap(root, Vector3(0, 0.4, 0.4) * sc, 0.8 * sc, 8)
		_ripples(root, [[1.4 * sc, 0.0], [0.9 * sc, 0.12]], 0.9)
		_crawl(root, 9, 0.2 * sc, 1.9 * sc, 1.2, 0.30 * sc))
	return true
