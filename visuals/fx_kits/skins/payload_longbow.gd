extends "res://visuals/fx_kits/payload.gd"
## Longbow (Payload): nothing falls from orbit here, only arrows. Paint is one
## great arrow loosed at the sky that comes down on the mark, Danger Close a
## whole volley, Overwatch a gray hawk that circles her, and Evac a bank of
## forest mist with three arrows left standing in it. Everything is pale gray
## and wood, with a touch of warm fletching.

const AIR := ["6E7684", "D6DCE6", "FFFFFF"]
const EMBER := ["9A5A14", "FFB45A", "FFF2DA"]
const MIST := [Color("5E6E68"), Color("D3DDD6")]
const EARTH := [Color("4C463C"), Color("B5A98E")]
const SHAFT := "C9A070"
const VANE := "E68A2E"


## This kit names its own colors, so the skin's tones leave them alone.
func _own() -> void:
	SkinKit.painting = null


# ---------------------------------------------------------------- pieces

## An arrow one meter long standing on its point at the origin, fletching up.
static func _arrow() -> ArrayMesh:
	return PropFx.made("longbow_arrow", func(st: SurfaceTool) -> void:
		var steel := PropFx.paint("E4E8EE", 0.35)
		var wood := PropFx.paint(SHAFT, 0.1)
		PropFx.lathe(st, [[0.0, 0.0, steel], [0.042, 0.11, steel], [0.016, 0.14, wood], [0.014, 0.97, PropFx.paint("D8B060", 0.2)], [0.018, 1.0, wood], [0.0, 1.0, wood]], 6)
		for i in 3:
			var turn := Basis(Vector3.UP, TAU * i / 3.0)
			var col := PropFx.paint("F6EBD8" if i == 0 else VANE, 0.3)
			PropFx.face(st, [turn * Vector3(0.012, 0.70, 0), turn * Vector3(0.075, 0.78, 0), turn * Vector3(0.085, 0.95, 0), turn * Vector3(0.012, 0.92, 0)], col))


## A hawk one meter across, flying toward +Z. `up` lifts its wings.
static func _hawk(up: int) -> ArrayMesh:
	return PropFx.made("longbow_hawk_%d" % up, func(st: SurfaceTool) -> void:
		var back := PropFx.paint("8E98A4", 0.18)
		var pale := PropFx.paint("DDE3EA", 0.28)
		var dark := PropFx.paint("5A6470", 0.12)
		# Body, head and beak as a chain of rings along Z.
		var rows := [[-0.26, 0.02], [-0.12, 0.075], [0.06, 0.085], [0.18, 0.05], [0.24, 0.055], [0.29, 0.03], [0.34, 0.0]]
		for k in rows.size() - 1:
			for i in 8:
				var ring := func(row: Array, j: int) -> Vector3: return Vector3(cos(TAU * j / 8.0) * row[1], sin(TAU * j / 8.0) * row[1] * 0.85, row[0])
				PropFx.face(st, [ring.call(rows[k], i), ring.call(rows[k + 1], i), ring.call(rows[k + 1], i + 1), ring.call(rows[k], i + 1)], PropFx.paint("E8B050", 0.3) if k == 5 else pale if i >= 4 else back)
		PropFx.face(st, [Vector3(-0.03, 0.01, -0.22), Vector3(-0.12, 0.01, -0.44), Vector3(0, 0.01, -0.47), Vector3(0.12, 0.01, -0.44), Vector3(0.03, 0.01, -0.22)], dark)
		var lift: float = [0.30, 0.04, -0.20][up]
		for s: float in [-1.0, 1.0]:
			var shoulder := Vector3(0.06 * s, 0.03, 0.10)
			var elbow := Vector3(0.28 * s, 0.03 + lift * 0.7, 0.15)
			var tip := Vector3(0.60 * s, 0.03 + lift, -0.02)
			PropFx.face(st, [shoulder, elbow, Vector3(0.28 * s, 0.03 + lift * 0.66, -0.10), Vector3(0.06 * s, 0.03, -0.12)], back)
			for i in 4:  # the fingers at the wing's end
				var u := i / 4.0
				var a := elbow.lerp(Vector3(0.28 * s, 0.03 + lift * 0.66, -0.10), u)
				var b := elbow.lerp(Vector3(0.28 * s, 0.03 + lift * 0.66, -0.10), u + 0.25)
				PropFx.face(st, [a, tip + Vector3(-0.05 * s * i, 0, 0.02 - 0.07 * i), tip + Vector3(-0.07 * s * i - 0.03 * s, 0, -0.02 - 0.07 * i), b], dark if i % 2 == 0 else back))


## Arrows that come down on `spots` ([where, seconds until it hits, length]),
## bite, quiver and stand until `life`.
func _volley(root: Node3D, spots: Array, life: float, lean := Vector3(0.10, 0, -0.16)) -> void:
	_own()
	var streaks := []
	for s: Array in spots:
		streaks.append([s[0], Vector3(lean.x, 1.0, lean.z) * 4.2, 0.16 * float(s[2]), maxf(float(s[1]) - 0.08, 0.0)])
	RayFx.light(root, AIR, streaks, 0.32, {"flow": 16.0, "tip": 0.8, "taper": 0.6})
	PropFx.play(root, _arrow(), spots.size(), life, 14.0, func(i: int, t: float) -> Transform3D:
		var s: Array = spots[i]
		var left: float = float(s[1]) - t
		var after := maxf(-left, 0.0)
		var quiver := 0.10 * exp(-7.0 * after) * sin(46.0 * after) if left <= 0.0 else 0.0
		var up := Vector3(lean.x + 0.10 * (RiseFx.odd(i) - 0.5) + quiver, 1.0, lean.z + 0.10 * (RiseFx.odd(i * 3) - 0.5)).normalized()
		var turn := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, i * 1.3)
		var size: float = s[2] * clampf((life - t) / 0.25, 0.0, 1.0)
		return Transform3D(turn * Basis.from_scale(Vector3(1.25, 1, 1.25) * maxf(size, 0.001)), (s[0] as Vector3) + up * maxf(left, 0.0) * 34.0 - up * 0.08 * float(s[2])))


## What an arrow kicks up where it bites.
func _bite(root: Node3D, at: Vector3, r: float, delay := 0.0) -> void:
	_own()
	StrandFx.up(root, StrandFx.hoop(), AIR, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), at + Vector3(0, 0.08, 0)), delay, 0.18]], 0.38, {"swell": Vector2(0.15, 1.0), "taper": 0.0})
	var puffs := []
	for i in 6:
		var a := TAU * i / 6.0
		puffs.append([at + Vector3(cos(a), 0.2, sin(a)) * r * 0.25, Vector3(cos(a) * 1.8, 0.9, sin(a) * 1.8), r * 0.55, delay + 0.01 * i])
	PuffFx.burst(root, EARTH[0], EARTH[1], puffs, 0.6, 0.42)


## An arrow loosed at the sky, and the ring its string leaves in the air.
func _loose_up(root: Node3D, sc: float, count := 1) -> void:
	_own()
	PropFx.play(root, _arrow(), count, 0.45, 14.0, func(i: int, t: float) -> Transform3D:
		var s := t - 0.05 * i
		if s <= 0.0:
			return PropFx.GONE
		var way := Vector3(0.16 * (i - (count - 1) * 0.5), 1.0, -0.12).normalized()
		return Transform3D(Basis(Quaternion(Vector3.UP, -way)) * Basis.from_scale(Vector3(1.2, 1, 1.2) * 1.1 * sc), Vector3(-0.2, 1.6, 0) * sc + way * (0.8 + 26.0 * s)))
	var rays := []
	for i in count:
		rays.append([Vector3(-0.2, 1.6, 0) * sc, Vector3(0.16 * (i - (count - 1) * 0.5), 1.0, -0.12) * 7.5, 0.18 * sc, 0.04 + 0.05 * i])
	RayFx.light(root, AIR, rays, 0.42, {"flow": 16.0, "tip": 0.7})
	StrandFx.up(root, StrandFx.hoop(), AIR, [[Transform3D(Basis.from_scale(Vector3(0.55, 1, 0.55) * sc), Vector3(-0.2, 1.9, 0) * sc), 0.04, 0.12]], 0.3, {"swell": Vector2(0.3, 1.2), "taper": 0.0})


# ---------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_own()
	match rec.ground:
		"grid_ref":
			_loose_up(root, sc)
		"flyover":
			# A whistle: rings off her raised hand call the hawk.
			var rings := []
			for i in 3:
				rings.append([Transform3D(Basis.from_scale(Vector3(0.8, 1, 0.8) * sc), Vector3(0, 1.9 + 0.12 * i, 0) * sc), 0.08 * i, 0.12])
			StrandFx.up(root, StrandFx.hoop(), AIR, rings, 0.45, {"swell": Vector2(0.15, 1.3), "taper": 0.0})
		"smoke_screen":
			PuffFx.burst(root, MIST[0], MIST[1], PuffFx.ring(9, 0.5 * sc, 0.8 * sc, 2.6, 0.6), 0.7, 0.42)
		"danger_close":
			_loose_up(root, sc, 5)
			PuffFx.burst(root, EARTH[0], EARTH[1], PuffFx.ring(8, 0.6 * sc, 0.7 * sc, 2.2, 0.3), 0.6, 0.35)
		_:
			_loose_up(root, sc)


## The mark: a thin thread of light and a ring that closes on it, and in the
## last quarter second the arrows themselves.
func warn(strike, tel: Node3D, rec: Dictionary) -> void:
	if not strike is DelayedStrike:
		return
	_own()
	var mark := Mark.new()
	mark.strike = strike
	mark.big = strike.mode == "point" and rec.ground == "danger_close"
	mark.r = strike.radius
	mark.kit = self
	tel.add_child(mark)


func land(strike, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	if not strike is DelayedStrike:
		return
	_own()
	var r: float = strike.radius
	if strike.mode == "unit":
		if not AbilityFx.viewer_sees(strike.target):
			return
		_volley(root, [[Vector3(0, 0.2, 0), 0.0, 1.5]], 0.7)
		_bite(root, Vector3.ZERO, 0.8)
		PilotFx.sparks(root, Color(EMBER[1]), Vector3(0, 0.7, 0), Vector3.ZERO, 8, 3.5, 0.13)
		return
	if rec.ground == "danger_close":
		_volley(root, spots(r, 0.0), 1.25)
		# The air they brought down with them.
		RayFx.light(root, AIR, [RayFx.column(Vector3.ZERO, r * 1.7, 9.0)], 0.4, {"flow": 16.0, "floor": r * 0.8, "foot": 0.02, "boil": 0.5, "tip": 0.8})
		StrandFx.up(root, StrandFx.hoop(), AIR, [[Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.98), Vector3(0, 0.12, 0)), 0.0, 0.34], [Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.7), Vector3(0, 0.12, 0)), 0.07, 0.22]], 0.45, {"swell": Vector2(0.3, 1.0), "taper": 0.0})
		PuffFx.burst(root, EARTH[0], EARTH[1], PuffFx.ring(13, r * 0.7, r * 0.6, 3.2, 0.7), 0.95, 0.45)
		TossFx.fling(root, TossFx.shard(), Color("59637A"), Color(EMBER[1]), 16, Vector3(0, 0.3, 0), {"size": 0.32, "out": 4.0, "up": 5.0, "life": 0.9, "heat": 0.3, "ring": r * 0.6})
		return
	# Paint: one great arrow, buried in the deck.
	_volley(root, [[Vector3.ZERO, 0.0, 2.8]], 1.0)
	_bite(root, Vector3.ZERO, r * 0.95)
	RayFx.light(root, AIR, [RayFx.column(Vector3.ZERO, 0.7, 9.0, 0.0, Vector3(0.9, 0, -1.4))], 0.35, {"flow": 16.0, "floor": r * 0.7, "tip": 0.8})
	RiseFx.up(root, RiseFx.slab(), DECK, Color(AIR[1]), RiseFx.ring(8, r * 0.55, Vector3(0.45, 0.55, 0.5), 0.6), 0.8, 0.3, 0.84)
	PilotFx.sparks(root, Color(EMBER[1]), Vector3(0, 0.3, 0), Vector3.UP, 12, 5.0, 0.14)


## Where Danger Close's arrows land inside `r`, all by `at` seconds.
static func spots(r: float, at: float) -> Array:
	var out := []
	var n := 24
	for i in n:
		var a := i * 2.39996
		var far := r * 0.93 * sqrt((i + 0.5) / n)
		out.append([Vector3(cos(a) * far, 0, sin(a) * far), maxf(at - 0.05 * RiseFx.odd(i * 5), 0.0), 1.15 + 0.35 * RiseFx.odd(i * 3)])
	return out


## Overwatch: a gray hawk comes down, circles her, and climbs away again.
func help(root: Node3D, rec: Dictionary, sc: float, u, _src) -> bool:
	if rec.ground != "flyover":
		return false
	_own()
	StrandFx.up(root, StrandFx.hoop(), AIR, [[Transform3D(Basis.from_scale(Vector3(1.0, 1, 1.0) * sc), Vector3(0, 0.12, 0)), 0.0, 0.16]], 0.45, {"swell": Vector2(0.3, 1.1), "taper": 0.0})
	var a = AbilityFx._ability_of(u, "W")
	var life := float(rec.get("dur", a.duration if a != null and a.duration > 0.0 else 4.0))
	var stay := AbilityFx.attach_root(u, life)
	if stay == null:
		return true
	var where := func(t: float) -> Vector3:
		var in_ := 1.0 - pow(1.0 - clampf(t / 0.4, 0.0, 1.0), 3.0)
		var out := clampf((t - life + 0.45) / 0.45, 0.0, 1.0)
		var b := t * 2.5
		return Vector3(cos(b) * 1.05, 2.35 + 0.12 * sin(1.7 * t), sin(b) * 1.05 - 0.1) * sc + Vector3(0, (1.0 - in_) * 6.0 + out * out * 7.0, 0)
	for pose in 3:
		PropFx.play(stay, _hawk(pose), 1, life, 10.0, func(_i: int, t: float) -> Transform3D:
			# It beats its wings in bursts and glides in between.
			var beat := int(t * 9.0) % 18
			var now: int = [0, 1, 2, 1][beat % 4] if beat < 8 or t < 0.5 or t > life - 0.6 else 1
			if now != pose:
				return PropFx.GONE
			var p: Vector3 = where.call(t)
			var way: Vector3 = (where.call(t + 0.05) as Vector3) - p
			way.y *= 0.5
			return Transform3D(Basis.looking_at(-way.normalized(), Vector3.UP) * Basis(Vector3.BACK, 0.35) * Basis.from_scale(Vector3.ONE * 1.05 * sc), p))
	StrandFx.up(stay, StrandFx.arc(1.6), AIR, [[Transform3D(Basis.from_scale(Vector3(1.05, 1, 1.05) * sc), Vector3(0, 2.3, -0.1) * sc), 0.3, 0.10]], maxf(life - 0.6, 0.3), {"spin": -2.5, "strength": 0.55})
	return true


## Evac's screen is forest mist, low and pale, round three arrows she left.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	_own()
	var r: float = field.ability.radius
	var last := maxf(field.ability.duration, 0.5)
	PuffFx.burst(zone, MIST[0], MIST[1], PuffFx.disc(12, r * 0.75, r * 0.6, 0.5) + PuffFx.ring(9, r * 0.2, r * 0.55, 2.6, 0.3), last * 0.95, 0.34, {"drag": 2.4, "rise": 0.03, "grow": 1.6, "glow": 0.08})
	PuffFx.burst(zone, MIST[0], MIST[1], PuffFx.disc(9, r * 0.65, r * 0.55, 0.6, last * 0.35), last * 0.62, 0.3, {"drag": 2.0, "rise": 0.03, "grow": 1.6, "glow": 0.08})
	var at := []
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		at.append([Vector3(sin(a), 0, cos(a)) * r * 0.38, 0.03 + 0.05 * i, 1.2])
	_volley(zone, at, last)
	# Wind in long low lines through it.
	var wind := []
	for i in 4:
		wind.append([Transform3D(Basis(Vector3.UP, TAU * i / 4.0) * Basis.from_scale(Vector3.ONE * r * (0.4 + 0.15 * i)), Vector3(0, 0.25 + 0.1 * i, 0)), 0.0, 0.14])
	StrandFx.up(zone, StrandFx.arc(1.5), AIR, wind, last, {"spin": 0.9, "strength": 0.4, "wisp": 0.4})


## Her tuck and roll: gray lines of air and turned leaves of mist behind her.
func dash(u, _rec: Dictionary) -> bool:
	_own()
	var f := PilotFx.dash(u, 0.0)
	if f == null:
		return true
	for i in 3:
		var x: float = [-0.35, 0.35, 0.0][i]
		var y: float = [0.6, 0.9, 1.4][i]
		StrandFx.up(f, StrandFx.line(), AIR, [PilotFx.span(Vector3(x, y, 0.2), Vector3(x, y, -2.0 - 0.3 * i), 0.0, 0.14)], 60.0, {"taper": 0.8})
	PilotFx.path(f, 0.6, func(root: Node3D, way: Vector3, n: int) -> void:
		SkinKit.painting = null
		PuffFx.burst(root, MIST[0], MIST[1], [[Vector3(0.2 if n % 2 == 0 else -0.2, 0.3, 0), -way * 0.8 + Vector3(0, 0.5, 0), 0.8, 0.0], [Vector3(0, 0.2, 0), Vector3(0, 0.3, 0), 0.6, 0.04]], 0.7, 0.38), 1.0)
	return true


## A shot or a strike that hits: the shaft stands in them a moment.
func hit(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> void:
	_own()
	RayFx.light(root, AIR, [[Vector3(0, 0, 0), Vector3(0.5, 0.9, 0.3) * sc, 0.3 * sc, 0.0], [Vector3(0, 0, 0), Vector3(-0.6, 0.5, 0.3) * sc, 0.26 * sc, 0.0], [Vector3(0, 0, 0), Vector3(0.1, -0.7, 0.4) * sc, 0.24 * sc, 0.0]], 0.24, {"tip": 0.1, "taper": 0.8})
	PilotFx.sparks(root, Color(EMBER[1]), Vector3.ZERO, Vector3.ZERO, 7, 3.6, 0.12)


## Watches a strike's own clock, so Overwatch bringing it down sooner shows.
class Mark extends Node3D:
	const FALL := 0.26
	var strike: DelayedStrike
	var big := false
	var r := 1.0
	var kit
	var _thread: RayFx.Rays
	var _ring: Node3D
	var _shot := false

	func _ready() -> void:
		var point := strike.mode == "point"
		_thread = RayFx.light(self, AIR, [RayFx.column(Vector3.ZERO, 0.16 if point else 0.11, 11.0)], 60.0, {"flow": 4.0, "boil": 0.2, "foot": 0.0, "floor": 0.28})
		_ring = Node3D.new()
		add_child(_ring)
		StrandFx.up(_ring, StrandFx.hoop(), EMBER, [[Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)), 0.0, 0.11]], 60.0, {"taper": 0.0, "swell": Vector2(1, 1), "beads": 4.0, "bead_speed": 0.8})
		_process(0.0)

	func _process(_delta: float) -> void:
		if not is_instance_valid(strike):
			return
		var left := strike.time_left()
		var k := clampf(1.0 - left / maxf(strike.delay, 0.05), 0.0, 1.0)
		# A line this tall would point at a target the viewer has lost sight of.
		visible = not strike._landed and (strike.mode != "unit" or AbilityFx.viewer_sees(strike.target))
		_thread.power = lerpf(0.4, 1.2, k * k)
		var wide := (r if strike.mode == "point" else 0.9) * lerpf(0.9, 0.12, k * k)
		_ring.scale = Vector3(wide, 1.0, wide)
		_ring.rotation.y = 2.0 * k
		if left < FALL and not _shot:
			_shot = true
			SkinKit.painting = null
			var at: Array = kit.spots(r, left) if big else [[Vector3(0, 0.0 if strike.mode == "point" else 0.2, 0), left, 2.8 if strike.mode == "point" else 1.5]]
			kit._volley(self, at, left + 0.3)


# ---------------------------------------------------------------- moments

## She is on the arrow and gone: its gray trail stands in the sky a moment, and
## one feather of the fletching comes down.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	RayFx.light(root, AIR, [[Vector3(0, 0.3, 0), Vector3(0, 10, 0), 0.6 * sc, 0.0], [Vector3(0.1, 0.3, 0), Vector3(0, 10, 0), 0.2 * sc, 0.1]], 0.8, {"flow": 16.0, "tip": 0.7})
	StrandFx.up(root, StrandFx.hoop(), AIR, [[Transform3D(Basis.from_scale(Vector3(1.3, 1, 1.3) * sc), Vector3(0, 0.12, 0)), 0.0, 0.24], [Transform3D(Basis.from_scale(Vector3(0.7, 1, 0.7) * sc), Vector3(0, 1.4, 0) * sc), 0.03, 0.14], [Transform3D(Basis.from_scale(Vector3(0.5, 1, 0.5) * sc), Vector3(0, 2.6, 0) * sc), 0.06, 0.12]], 0.5, {"swell": Vector2(0.2, 1.1), "taper": 0.0})
	PuffFx.burst(root, EARTH[0], EARTH[1], PuffFx.ring(10, 0.5 * sc, 0.8 * sc, 3.0, 0.4), 0.8, 0.42)
	_feathers(root, 3, Vector3(0, 2.0, 0) * sc, 1.5)
	return true


## Where she lay down: three arrows stand in the deck, and the mist comes in.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		SkinKit.painting = null
		PuffFx.burst(root, MIST[0], MIST[1], PuffFx.ring(9, 0.7 * sc, 0.9 * sc, -0.8, 0.2), 1.3, 0.4)
		_volley(root, [[Vector3(-0.45, 0, 0.1) * sc, 0.40, 1.1 * sc], [Vector3(0.1, 0, -0.35) * sc, 0.54, 1.2 * sc], [Vector3(0.5, 0, 0.2) * sc, 0.68, 1.05 * sc]], 1.55)
		_feathers(root, 4, Vector3(0, 0.6, 0) * sc, 1.3))
	return true


## Warm fletching feathers rocking down to the deck.
func _feathers(root: Node3D, count: int, at: Vector3, life: float) -> void:
	_own()
	var vane := PropFx.made("longbow_vane", func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PackedVector2Array([Vector2(0, -0.5), Vector2(0.10, -0.3), Vector2(0.13, 0.25), Vector2(0.03, 0.5), Vector2(-0.10, 0.28), Vector2(-0.08, -0.3)]), 0.02, PropFx.paint(VANE, 0.35), Vector3.ZERO, PropFx.paint("F6EBD8", 0.3)))
	PropFx.play(root, vane, count, life, at.length() + 2.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * (i + 0.4) / count
		var rock := sin(4.0 * t + i * 2.0)
		return Transform3D(Basis(Vector3.UP, a + t) * Basis(Vector3.RIGHT, 1.2 + 0.5 * rock) * Basis.from_scale(Vector3.ONE * 0.4 * PropFx.pop(t, life, 0.1, 0.3)),
				at + Vector3(cos(a) * 0.5 * (1.0 + t) + 0.2 * rock, maxf(0.4 - 1.4 * t, 0.08 - at.y), sin(a) * 0.5 * (1.0 + t))))
