extends "res://visuals/fx_kits/magnetar.gd"
## Obsidian Crown's effects: black glass with violet seams. Blades of it stand
## up along her field, the deck cracks violet under them, and the crown itself
## hangs over her ultimate. The reach, timing and warnings are all Magnetar's own.

## Outer glow, body and heart of a seam.
const SEAM := ["5B1FA8", "B469FF", "F6EAFF"]
const BLACK := Color("1A1426")
const EDGE := Color("B469FF")
const SMOKE := [Color("1E1830"), Color("6A5A8C")]
const LOOK := {"glow": 1.7, "rough": 0.12}


func _init() -> void:
	super()
	motes = false


## Blades of glass standing in a ring.
static func blades(root: Node3D, count: int, r: float, tall: float, life: float, o := {}) -> void:
	o = o.duplicate()
	o["look"] = LOOK
	if not o.has("uneven"):
		o["uneven"] = 0.4
	DanceFx.ring(root, DanceFx.glass(count % 3), count, r, Vector3(tall * 1.25, tall, tall * 1.25), life, o)


## Splinters of it thrown about from `at`.
static func splinters(root: Node3D, count: int, at: Vector3, size: float, out: float, up: float, life := 0.8) -> void:
	PropFx.play(root, DanceFx.glass(1), count, life, out * life + up + 1.0, func(i: int, t: float) -> Transform3D:
		return PropFx.thrown(i, count, t, at, out, up, size, life), LOOK)


## Splinters drawn in to `at` from a circle `r` wide.
static func gather(root: Node3D, at: Vector3, r: float, count: int, size: float, life: float, delay := 0.0) -> void:
	PropFx.play(root, DanceFx.glass(2), count, life + delay + 0.15, r + at.length() + 1.0, func(i: int, t: float) -> Transform3D:
		var k := (t - delay - 0.15 * RiseFx.odd(i * 3)) / life
		if k <= 0.0 or k >= 1.0:
			return PropFx.GONE
		var a := TAU * (i + 0.6 * RiseFx.odd(i * 7)) / count + 1.6 * k * k
		var from := Vector3(sin(a), 0, cos(a)) * r * (0.8 + 0.3 * RiseFx.odd(i * 5)) + Vector3(0, 0.1 + 0.5 * RiseFx.odd(i * 11), 0)
		var way := (at - from).normalized()
		var b := Basis(Quaternion(Vector3.UP, way)) * Basis(Vector3.UP, t * 9.0)
		return Transform3D(b * Basis.from_scale(Vector3.ONE * size * (0.7 + 0.6 * RiseFx.odd(i * 13)) * clampf(minf(k * 6.0, (1.0 - k) * 6.0), 0.02, 1.0)), from.lerp(at, k * k)), LOOK)


## Cracks that run out over the deck from the middle to `r`.
static func cracks(root: Node3D, r: float, life: float, count := 9, inner := 0.1, delay := 0.0, pull := false) -> void:
	var paths := []
	for i in count:
		var a := TAU * (i + 0.5 * RiseFx.odd(i * 3)) / count
		var path := []
		for n in 6:
			var u := lerpf(inner, 0.96 if i % 2 == 0 else 0.7, n / 5.0)
			var b := a + (RiseFx.odd(i * 7 + n) - 0.5) * 0.38
			path.append(Vector3(sin(b) * u * r, 0.075, cos(b) * u * r))
		if pull:
			path.reverse()
		paths.append(path)
	RibbonFx.strands(root, SEAM, paths, 0.16, 0.14, maxf(life - 0.35, 0.05), 0.25, delay)


static func smoke(root: Node3D, puffs: Array, life := 0.6, thick := 0.4) -> void:
	PuffFx.burst(root, SMOKE[0], SMOKE[1], puffs, life, thick, {"glow": 0.1})


## The crown at `at`, `size` in radius.
static func crown(root: Node3D, size: float, life: float, place: Callable) -> void:
	PropFx.play(root, DanceFx.crown(), 1, life, 8.0, func(_i: int, t: float) -> Transform3D:
		var x: Transform3D = place.call(t)
		var s := clampf(minf(t / 0.12, (life - t) / 0.12), 0.02, 1.0)
		return Transform3D(x.basis * Basis.from_scale(Vector3.ONE * size * s), x.origin), LOOK)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"field_line":
			blades(root, 5, 0.7 * sc, 0.6 * sc, 0.45, {"lean": 0.6})
			cracks(root, 1.2 * sc, 0.5, 6)
		"repulse":
			gather(root, Vector3(0, 1.0 * sc, 0), 1.3 * sc, 9, 0.45 * sc, 0.25)
		"attract":
			blades(root, 9, 1.15 * sc, 0.9 * sc, 0.55, {"lean": -0.5, "out": 0.6})
			gather(root, Vector3(0, 1.2 * sc, 0), 1.8 * sc, 12, 0.4 * sc, 0.4)
		"neutron":
			# The crown leaves its place over her head.
			crown(root, 0.75 * sc, 0.8, func(t: float) -> Transform3D:
				return Transform3D(Basis(Vector3.UP, t * 6.0), Vector3(0, (2.3 + 2.6 * t * t) * sc, 0)))
			blades(root, 11, 0.95 * sc, 1.2 * sc, 0.8, {"lean": 0.35, "step": 0.012})
			cracks(root, 1.7 * sc, 0.8, 9)
			smoke(root, PuffFx.ring(9, 0.7 * sc, 0.7 * sc, 2.0, 0.4), 0.8)
		_:
			# Flux: the seams in the deck flare round her as the pull goes out.
			cracks(root, 1.3 * sc, 0.55, 7)
			blades(root, 5, 0.85 * sc, 0.5 * sc, 0.5, {"lean": 0.5})


## Flux at four stacks: glass closes on the enemy from all sides, and a seam of
## light is torn off toward her.
func struck(_ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	cracks(root, 1.5, 0.6, 8, 0.15, 0.0, true)
	blades(root, 8, 1.15, 1.0, 0.55, {"lean": -0.35, "out": 0.55, "sink": 0.12})
	gather(root, Vector3(0, 1.0, 0), 1.5, 9, 0.4, 0.4)
	StrandFx.cord(target, u, 0.5, SEAM, [], 0.2)
	return true


## Attract's ring of blades leans in, and the crown hangs over Neutron Core,
## closing, for its whole charge.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	var wait: float = maxf(area.delay, 0.05)
	if rec.ground == "attract":
		blades(tel, 14, r * 0.88, 0.85, wait * 1.3, {"lean": -0.45, "step": wait * 0.02, "rise": wait * 0.4})
		cracks(tel, r, wait * 1.2, 10, 0.12, 0.0, true)
		return
	var from := Vector3(0, 2.9, -0.4)
	PropFx.play(tel, DanceFx.crown(), 1, wait * 1.5, r + 4.0, func(_i: int, t: float) -> Transform3D:
		var k := clampf(t / wait, 0.0, 1.0)
		# It turns faster and faster, trembles, and drops at the very end.
		var drop := clampf((k - 0.86) / 0.14, 0.0, 1.0)
		var size := lerpf(0.5, r * 0.34, k) * clampf(t / 0.15, 0.02, 1.0)
		if t > wait:
			return PropFx.GONE
		return Transform3D(Basis(Vector3.UP, 1.0 * t + 5.0 * k * k) * Basis(Vector3.RIGHT, 0.03 * sin(t * 50.0) * k) * Basis.from_scale(Vector3.ONE * size), from.lerp(Vector3(0, 0.1, 0), drop * drop)), LOOK)
	RayFx.light(tel, SEAM, [[from, -from + Vector3(0, 0.05, 0.1), r * 0.35, 0.1]], wait * 1.5, {"flow": 3.0, "foot": 0.3, "tip": 0.9, "taper": 0.1}).power = 0.45
	for wave in 3:
		gather(tel, from + Vector3(0, 0.3, 0), r * 0.85, 9, 0.5, wait * 0.34, wait * wave / 3.4)
	cracks(tel, r, wait * 1.2, 11, 0.12, wait * 0.2, true)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	match rec.ground:
		"repulse":
			# Glass bursts out of the deck, row after row, away from her.
			for row in 3:
				blades(root, 8 + 4 * row, r * (0.34 + 0.2 * row), 0.65 + 0.12 * row, 0.42, {"lean": 0.6, "delay": 0.05 * row, "rise": 0.07, "turn": 0.4 * row})
			cracks(root, r, 0.6, 12)
			splinters(root, 16, Vector3(0, 0.6, 0), 0.4, r * 1.5, 3.0)
			smoke(root, PuffFx.ring(12, r * 0.35, 0.7, r * 1.9, 0.4), 0.6)
		"attract":
			# It all shuts on one point.
			blades(root, 14, r * 0.88, 0.95, 0.4, {"lean": -0.7, "out": 0.12, "rise": 0.04, "sink": 0.1})
			gather(root, Vector3(0, 0.6, 0), r * 0.95, 20, 0.5, 0.3)
			StrandFx.up(root, StrandFx.hoop(), SEAM, [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.95), Vector3(0, 0.12, 0)), 0.0, 0.26]], 0.42, {"swell": Vector2(1.0, 0.1), "taper": 0.0})
			AbilityFx.flash(root, Vector3(0, 0.7, 0), Color(SEAM[1]), 1.4, 0.35)
		"neutron":
			# The crown comes down: its blades go through the deck and come up
			# all round, a throne of black glass.
			RayFx.light(root, SEAM, [RayFx.column(Vector3(0, 0.05, -0.2), r * 0.35, 9.0)], 0.5, {"floor": r * 0.6})
			crown(root, r * 0.36, 0.95, func(t: float) -> Transform3D:
				return Transform3D(Basis(Vector3.UP, 6.0 + 0.15 * t), Vector3(0, 0.05 - 0.5 * t * t, 0)))
			for row in 3:
				blades(root, 9 + 4 * row, r * (0.42 + 0.19 * row), 1.15 - 0.15 * row, 0.85 - 0.06 * row, {"lean": 0.3 + 0.15 * row, "delay": 0.05 * row, "rise": 0.08, "turn": 0.35 * row})
			cracks(root, r, 0.95, 14)
			splinters(root, 26, Vector3(0, 0.8, 0), 0.5, r * 1.1, 6.0, 1.0)
			StrandFx.up(root, StrandFx.hoop(), SEAM, [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.96), Vector3(0, 0.2, 0)), 0.0, 0.4]], 0.5, {"swell": Vector2(0.15, 1.0), "taper": 0.0})
			smoke(root, PuffFx.ring(13, r * 0.45, r * 0.38, r * 1.5, 0.5), 0.9, 0.45)


## A spear of black glass, splinters turning round it.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	_spear(node, w * 2.6, HandShots.FLIGHT)
	PropFx.play(node, DanceFx.glass(2), 4, HandShots.FLIGHT, 2.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / 4.0 + t * 11.0
		return Transform3D(HandShots.FORE * Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.3) * Basis.from_scale(Vector3.ONE * w * 0.95), Vector3(cos(a) * w * 0.55, sin(a) * w * 0.55, -w * 0.9)), LOOK)
	HandShots.streak(node, SEAM, w * 4.0, w * 0.8)


static func _spear(node: Node3D, long: float, life: float) -> void:
	PropFx.play(node, DanceFx.glass(1), 2, life, long * 2.0, func(i: int, t: float) -> Transform3D:
		var b := (HandShots.FORE if i == 0 else HandShots.BACK) * Basis(Vector3.UP, t * (9.0 if i == 0 else -9.0))
		return Transform3D(b * Basis.from_scale(Vector3(1.0, 0.7 if i == 0 else 0.4, 1.0) * long), Vector3(0, 0, -long * 0.15)), LOOK)


## Field Line's lasting line: a crack in the deck with black glass bristling out
## of it on both sides, for as long as it slows.
func dress(zone, root: Node3D, rec: Dictionary) -> bool:
	if rec.ground != "field_line":
		return super(zone, root, rec)
	SkinKit.painting = null
	var far: float = zone.a.distance_to(zone.b)
	var w: float = zone.width
	var life: float = maxf(zone.duration, 0.3)
	var m := clampi(int(far * 2.6), 6, 32)
	PropFx.play(root, DanceFx.glass(1), m, life + 0.1, far + 2.0, func(i: int, t: float) -> Transform3D:
		var u := float(i) / (m - 1)
		var s := PropFx.pop(t - 0.14 * u, life - 0.14 * u, 0.1, 0.35)
		if s <= 0.0:
			return PropFx.GONE
		var side := 1.0 if i % 2 == 0 else -1.0
		var x := side * w * (0.12 + 0.24 * RiseFx.odd(i * 5 + 2))
		var tall := 0.42 + 0.42 * RiseFx.odd(i * 11 + 3)
		return Transform3D(Basis(Vector3.BACK, -side * (0.35 + 0.35 * RiseFx.odd(i * 7))) * Basis(Vector3.UP, i * 1.7) * Basis.from_scale(Vector3(1.5, s, 1.5) * tall), Vector3(x, -0.02, (u - 0.5) * far)), LOOK)
	var spine := []
	for n in 14:
		spine.append(Vector3((RiseFx.odd(n * 3) - 0.5) * w * 0.35, 0.08, (n / 13.0 - 0.5) * far))
	var side_cracks := [spine]
	for n in 6:
		var from: Vector3 = spine[1 + 2 * n]
		var side := 1.0 if n % 2 == 0 else -1.0
		side_cracks.append([from, from + Vector3(side * w * 0.2, 0, 0.18), from + Vector3(side * w * 0.42, 0, 0.1)])
	RibbonFx.strands(root, SEAM, side_cracks, 0.2, 0.14, maxf(life - 0.5, 0.05), 0.35)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	var feet := Node3D.new()
	feet.position.y = -1.0 * sc
	root.add_child(feet)
	splinters(feet, 8 if rec.ground != "neutron" else 12, Vector3(0, 1.0 * sc, 0), 0.4 * sc, 2.4, 2.6, 0.65)
	HandShots.burst(root, SEAM, 7, 0.8 * sc, 0.13, 0.24, 0.0)


## Basic attack: one long splinter, point first.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	_spear(node, 0.75, HandShots.FLIGHT)
	HandShots.streak(node, SEAM, 1.0, 0.15)


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	HandShots.hoop(f, SEAM, 0.26, 0.22, 0.0)
	HandShots.burst(f, SEAM, 5, 0.35, 0.09, 0.16)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	splinters(root, 5, Vector3.ZERO, 0.24, 2.2, 2.2, 0.45)
	HandShots.burst(root, SEAM, 6, 0.45, 0.11, 0.24, -0.6)


## She has broken into black shards. They go up, turning, and the crown goes
## last, by itself.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	for kind in 2:
		PropFx.play(root, DanceFx.glass(kind), 12, 1.35, 10.0, func(i: int, t: float) -> Transform3D:
			var n := i * 2 + kind
			var at := t - 0.25 * RiseFx.odd(n * 3)
			var s := clampf((1.1 - at) / 0.25, 0.0, 1.0)
			if s <= 0.0:
				return PropFx.GONE
			at = maxf(at, 0.0)
			var a := TAU * n / 24.0 * 5.0 + 1.6 * at
			var r := (0.14 + 0.34 * RiseFx.odd(n * 5) + 0.35 * at) * sc
			return Transform3D(Basis(Vector3(RiseFx.odd(n), 0.4, RiseFx.odd(n * 9)).normalized(), n + 5.0 * at) * Basis.from_scale(Vector3.ONE * (0.3 + 0.35 * RiseFx.odd(n * 7)) * s * sc),
				Vector3(sin(a) * r, (0.2 + 1.6 * RiseFx.odd(n * 11) + 5.5 * at * at) * sc, cos(a) * r)), LOOK)
	crown(root, 0.55 * sc, 1.6, func(t: float) -> Transform3D:
		var up := maxf(t - 0.35, 0.0)
		return Transform3D(Basis(Vector3.UP, 0.8 * t + 5.0 * up * up), Vector3(0, (2.05 + 4.6 * up * up) * sc, 0)))
	cracks(root, 1.2 * sc, 0.7, 7)
	RayFx.light(root, SEAM, [RayFx.column(Vector3.ZERO, 0.6 * sc, 9.0)], 0.6, {"flow": 6.0, "floor": 0.9 * sc}).power = 0.5
	return true


## She lies in a heap of black glass with the crown in it. When she is gone the
## heap sinks into its own seams, and the crown stays a moment longer.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	cracks(root, 1.1 * sc, 1.0, 7, 0.1, 0.1)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		SkinKit.painting = null
		PropFx.play(root, DanceFx.glass(0), 13, 0.95, 2.5 * sc, func(i: int, t: float) -> Transform3D:
			var s := clampf((0.55 + 0.03 * i - t) / 0.4, 0.0, 1.0)
			if s <= 0.0:
				return PropFx.GONE
			var a := TAU * i / 13.0 * 5.0
			var r := 0.4 * sqrt(RiseFx.odd(i * 3 + 1)) * sc
			return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.5 + 0.8 * RiseFx.odd(i * 7)) * Basis.from_scale(Vector3(1.3, s, 1.3) * 0.42 * sc), Vector3(sin(a) * r, 0.02, cos(a) * r)), LOOK)
		crown(root, 0.5 * sc, 1.45, func(t: float) -> Transform3D:
			var late := maxf(t - 0.8, 0.0)
			return Transform3D(Basis(Vector3.UP, 0.3 * t) * Basis(Vector3.RIGHT, 0.22), Vector3(0, (0.12 - 0.9 * late * late) * sc, 0)))
		cracks(root, 1.3 * sc, 1.2, 8)
		smoke(root, PuffFx.ring(7, 0.4 * sc, 0.6 * sc, 0.8, 0.3), 0.9, 0.35))
	return true
