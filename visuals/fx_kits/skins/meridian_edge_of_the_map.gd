extends "res://visuals/fx_kits/meridian.gd"
## Edge Of The Map's effects: what an old map maker drew where the known world
## ended. Ink lines and compass roses at the drawing desk; then the monsters
## swim out of the paper; then the sea itself, with all of them in it.

const Sig := preload("res://visuals/fx_kits/skins/signals.gd")
const INK := ["1C2E9C", "5A86FF", "E4ECFF"]
const GOLD := ["A8740E", "F3CF7A", "FFF8E0"]
const SEA := [Color("14246E"), Color("5C8CF0"), Color("EEF4FF")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/meridian_edge_of_the_map.gdshader")


# ---------------------------------------------------------------- pieces

## Drops of ink thrown up from `at`.
static func _spill(root: Node3D, at: Vector3, count: int, size: float, out := 2.2, up := 3.4, delay := 0.0) -> void:
	TossFx.fling(root, BeltFx.rock(), Color("22358F"), Color(INK[1]), count, at, {"size": size, "out": out, "up": up, "life": 0.7, "heat": 0.35, "metal": 0.0, "rough": 0.15, "delay": delay})


## Rhumb lines, drawn out from the middle to `r`.
static func _rhumbs(root: Node3D, count: int, from: float, r: float, life: float, delay := 0.0, y := 0.1) -> void:
	var rows := []
	for i in count:
		var way := Vector3(sin(TAU * i / count), 0, cos(TAU * i / count))
		rows.append([Sig.span(way * from + Vector3(0, y, 0), way * r + Vector3(0, y, 0)), delay + 0.02 * i, 0.09])
	StrandFx.up(root, StrandFx.line(), INK, rows, life, {"taper": 0.0, "draw_time": 0.2})


## Monsters that come up in a ring `r` wide, look about and go under again.
static func _rise(root: Node3D, count: int, r: float, size: float, life: float, delay := 0.0) -> void:
	PropFx.play(root, Sig.monster(), count, life + delay, r + size * 2.0, func(i: int, t: float) -> Transform3D:
		var k := (t - delay - 0.06 * i) / (life - 0.06 * count)
		if k <= 0.0 or k >= 1.0:
			return PropFx.GONE
		var a := TAU * i / count + 0.6
		var up := sin(PI * minf(k * 1.15, 1.0))
		# The ones by the camera stay lower.
		var tall := size * (1.0 - 0.35 * maxf(cos(a), 0.0))
		return Transform3D(Basis(Vector3.UP, a + 1.1 * k) * Basis(Vector3.RIGHT, 0.5 * k) * Basis.from_scale(Vector3.ONE * tall), Vector3(sin(a) * r, -1.05 * tall * (1.0 - up), cos(a) * r)))


## A monster that swims the length of a line, `far` long, over and over, its
## back coming up behind it. `side` is how far off the middle it keeps.
static func _voyage(root: Node3D, far: float, side: float, size: float, life: float, speed := 2.2, start := 0.0, loops := 2) -> void:
	var run := func(k: int, t: float) -> Transform3D:
		var u := fposmod(start + (speed * t - 0.92 * size * k) / far, 1.0)
		var ends := smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.88, 1.0, u))
		var s := size * (1.0 - 0.13 * k) * ends * PropFx.pop(t, life, 0.25, 0.25)
		if s <= 0.01 or speed * t < 0.92 * size * k - start * far:
			return PropFx.GONE
		return Transform3D(Basis(Vector3.UP, 0.16 * sin(t * 2.4 - k)) * Basis.from_scale(Vector3.ONE * s), Vector3(side + 0.10 * sin(t * 2.0 - 0.8 * k), size * (0.12 * sin(5.0 * t - 1.1 * k) + 0.02), (u - 0.5) * far))
	PropFx.play(root, Sig.monster(), 1, life, far, func(_i: int, t: float) -> Transform3D: return run.call(0, t))
	PropFx.play(root, Sig.hump(), loops, life, far, func(i: int, t: float) -> Transform3D: return run.call(i + 1, t))


func _pin(root: Node3D, at: Vector3, tall: float, life: float) -> void:
	StrandFx.up(root, StrandFx.line(), GOLD, [[_line(at, at + Vector3(0, tall, 0)), 0.0, 0.14]], life, {"taper": 0.0, "draw_time": 0.1})
	Sig.roses(root, at + Vector3(0, 0.12, 0), 0.42, life, 1.5)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := Sig.form(rec)
	match rec.ground:
		"plotted":
			Sig.roses(root, Vector3(0, 0.1, 0), 1.0 * sc, 0.65)
			_rhumbs(root, 8, 1.0 * sc, 1.5 * sc, 0.5, 0.1)
			_spill(root, Vector3(0, 1.0, 0) * sc, 5 + 2 * f, 0.14 * sc)
		"benchmark":
			Sig.roses(root, Vector3(0, 0.1, 0), 1.2 * sc, 0.7, 2.0)
			_rhumbs(root, 8, 1.2 * sc, 1.8 * sc, 0.5, 0.1)
			if f > 0:
				Sig.swimmer(root, 1.3 * sc, 0.62 * sc, 0.9, 3, 4.5)
		"boundary":
			_pages(root, 3 + f, 1.0 * sc, 0.8 * sc, 0.6)
			_spill(root, Vector3(0, 1.0, 0) * sc, 5 + 2 * f, 0.14 * sc)
		"longitude":
			Sig.roses(root, Vector3(0, 0.1, 0), (1.5 + 0.25 * f) * sc, 1.0, 1.2)
			_rhumbs(root, 16, 1.5 * sc, (2.2 + 0.4 * f) * sc, 0.8, 0.1)
			_pages(root, 5 + f, 1.35 * sc, 1.0 * sc, 0.9)
			Sig.swimmer(root, 1.9 * sc, (0.75 + 0.15 * f) * sc, 1.2, 3 + f, 3.4)
			_spill(root, Vector3(0, 0.3, 0), 12 + 4 * f, 0.2 * sc, 3.0, 4.4)
		"toll":
			if not root.get_parent() is Unit:
				_pin(root, Vector3.ZERO, 0.9 * sc, 0.4)
		_:
			Sig.roses(root, Vector3(0, 0.1, 0), 0.8 * sc, 0.6)


## Pages standing in a ring, and blowing off it.
static func _pages(root: Node3D, count: int, r: float, tall: float, life: float) -> void:
	PropFx.play(root, Sig.page(), count, life, r + tall * 3.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / count + 2.2 * t
		var k := t / life
		var near := 1.0 - 0.35 * maxf(cos(a), 0.0)
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.2 + 0.7 * k) * Basis.from_scale(Vector3.ONE * tall * near * PropFx.pop(t, life, 0.12, 0.2)), Vector3(sin(a) * r, 0.25 + 1.3 * k * k, cos(a) * r)))


func struck(_ev: Dictionary, _u, target, root: Node3D, rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(target)
	# Something under the line takes its toll.
	Sig.hoops(root, INK, [[Sig.flat(0.8 * sc), 0.0, 0.13]], 0.45, {"swell": Vector2(0.3, 1.0)})
	_spill(root, Vector3(0, 0.1, 0), 5, 0.14 * sc, 1.2, 3.0)
	if Sig.form(rec) > 0:
		_rise(root, 1, 0.75 * sc, 0.75 * sc, 0.55)
	return true


func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	var f := Sig.form(rec)
	Sig.roses(root, Vector3(0, 0.1, 0), 0.95 * sc, 0.9, 1.5)
	Sig.hoops(root, GOLD, [[Sig.flat(1.05 * sc, 0.1), 0.0, 0.1], [Sig.flat(1.05 * sc, 1.0 * sc), 0.08, 0.1]], 0.9, {"swell": Vector2(1.4, 1.0)})
	if f > 0:
		Sig.swimmer(root, 1.05 * sc, 0.55 * sc, 1.0, 2 + f, 4.0)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground in ["longitude", "benchmark"]:
		_spill(root, Vector3.ZERO, 8, 0.2 * sc, 2.4, 3.6)
		Sig.hoops(root, INK, [[Transform3D(Basis(Vector3.RIGHT, 0.6) * Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3.ZERO), 0.0, 0.2]], 0.4, {"swell": Vector2(0.2, 1.0)})


## Waypoint: a rose is stamped on the deck, the sea on the map breaks round it
## and whatever lives there comes up to look.
func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var f := Sig.form(rec)
	var r: float = area.radius
	Sig.roses(root, Vector3(0, 0.11, 0), r * 0.55, 0.95, 1.0)
	_rhumbs(root, 16, r * 0.5, r * 0.92, 0.7, 0.05)
	TideFx.wave(root, SEA, r * 0.35, r * 0.95, r * (0.24 + 0.06 * f), 0.7, {"swirl": 0.5, "thick": 0.5})
	_spill(root, Vector3(0, 0.2, 0), 10 + 4 * f, 0.22, r * 1.2, 4.6)
	if f > 0:
		_rise(root, 2 + f, r * 0.72, r * (0.62 + 0.1 * f), 0.95, 0.05)


func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	var f := Sig.form(rec)
	if thing is LineHazard:
		if thing.look == "meridian":
			_chart(thing, root, f)
		else:
			_sea_lane(thing, root, f)
		return true
	if thing is Construct:
		if thing.kind == "fence":
			_paper_wall(thing, root, f)
		elif thing.kind == "waypoint":
			_landfall(thing, root, f)
	return false


## Little pen waves along both edges of a line: the mark for "sea" on a map.
static func _wavelets() -> ArrayMesh:
	return Sig.strand("edge_wavelet", func() -> Array:
		return range(25).map(func(i: int) -> Vector3:
			var u := i / 24.0
			return Vector3(0, 0.34 * absf(sin(PI * 2.0 * u)), u - 0.5)))


## Draw Route: a sea lane inked across the deck. The waves run beside it, the
## arrows down it, and later the monsters swim it too.
func _sea_lane(line: LineHazard, root: Node3D, f: int) -> void:
	var far := maxf(line.length(), 0.3)
	var half := line.width * 0.5
	var life: float = line.duration
	var edges := []
	for s in [-1.0, 1.0]:
		edges.append([_line(Vector3(half * s, 0.14, -far * 0.5), Vector3(half * s, 0.14, far * 0.5)), 0.0, 0.2])
	StrandFx.up(root, StrandFx.line(), INK, edges, life, {"taper": 0.0, "draw_time": 0.35, "beads": maxf(far * 0.6, 2.0), "bead_speed": 2.0})
	var waves := []
	var n := maxi(3, roundi(far / 1.0))
	for i in n:
		for s in [-1.0, 1.0]:
			waves.append([Transform3D(Basis.from_scale(Vector3(1, 0.8, 0.85)), Vector3(half * s, 0.16, lerpf(-far * 0.5, far * 0.5, (i + 0.5) / n))), 0.35 * i / n, 0.12])
	StrandFx.up(root, _wavelets(), GOLD, waves, life, {"taper": 0.0, "draw_time": 0.12, "strength": 0.8})
	var glow := PaneFx.pool(root, Color("3F62D8"), 1.0, maxf(life, 0.3), 0.35)
	glow.scale = Vector3(half * 1.3, far * 0.6, 1)
	var arrows := Runner.new()
	arrows.far = far
	arrows.life = life
	root.add_child(arrows)
	for i in maxi(2, roundi(far / 1.9)):
		arrows.arrows.append(StrandFx.up(arrows, _chevron(), INK, [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.35) * Basis.from_scale(Vector3(half * 1.1, half * 0.85, 1)), Vector3.ZERO), 0.0, 0.24]], life + 1.0, {"taper": 0.0}))
	Sig.roses(root, Vector3(0, 0.12, far * 0.5 - half * 0.7), half * 0.62, life, 0.5, 0.25)
	if f > 0:
		_voyage(root, far, half * 0.55, 0.72, life, 2.4, 0.0, 2)
	if f > 1:
		_voyage(root, far, -half * 0.55, 0.66, life, 2.0, 0.45, 2)


## Prime Meridian: the longest line on the map. Checks like a chart's border
## run beside it, a rose stands at each end, the great serpent swims it, and
## when it strikes the sea stands up along all of it.
func _chart(line: LineHazard, root: Node3D, f: int) -> void:
	var far := maxf(line.length(), 0.3)
	var life: float = line.duration
	var half := line.width * 0.5
	StrandFx.up(root, StrandFx.line(), GOLD, [[_line(Vector3(0, 0.12, -far * 0.5), Vector3(0, 0.12, far * 0.5)), 0.0, 0.3]], life, {"taper": 0.0, "draw_time": 0.3, "beads": far * 0.4, "bead_speed": 1.6})
	var checks := []
	var m := clampi(roundi(far / 1.4), 4, 24)
	for i in m:
		var s := 1.0 if i % 2 == 0 else -1.0
		var z := lerpf(-far * 0.5, far * 0.5, (i + 0.5) / m)
		checks.append([_line(Vector3(half * 0.86 * s, 0.12, z - 0.5 * far / m), Vector3(half * 0.86 * s, 0.12, z + 0.5 * far / m)), 0.3 * i / m, 0.26])
	StrandFx.up(root, StrandFx.line(), GOLD, checks, life, {"taper": 0.0, "draw_time": 0.12, "strength": 0.8})
	# The curtain over it: broad ink bands that sway like deep water.
	var bands := []
	for i in 3:
		var y := 0.35 + 0.42 * i
		bands.append([_line(Vector3(0, y, -far * 0.5), Vector3(0, y, far * 0.5)), 0.05 * i, 1.0 - 0.16 * i])
	StrandFx.up(root, _long_line(), ["16247C", "3F62D8", "A8C0FF"], bands, life, {"taper": 0.0, "draw_time": 0.35, "wriggle": 0.24, "wriggle_size": 0.7, "wisp": 0.55, "strength": 0.5})
	for s in [-1.0, 1.0]:
		Sig.roses(root, Vector3(0, 0.13, s * (far * 0.5 - half * 0.9)), half * 0.85, life, 0.5 * s, 0.2)
	_voyage(root, far, 0.0, 0.95 + 0.18 * f, life, 4.0, 0.0, 3 + f)
	if f > 1:
		_voyage(root, far, half * 0.5, 0.8, life, 3.0, 0.5, 3)
	var wait := line.burst_delay - maxf(_whole(line) - life, 0.0)
	if wait <= 0.05:
		return
	var n := clampi(roundi(far / 0.8), 4, 30)
	var jets := []
	for i in n:
		jets.append([Vector3(half * (RiseFx.odd(i * 3) - 0.5) * 1.2, 0, lerpf(-far * 0.5, far * 0.5, (i + 0.5) / n)), Vector3(0, 1.8 + 1.1 * RiseFx.odd(i * 5), 0), 1.0, wait + 0.10 * RiseFx.odd(i * 7)])
	RayFx.light(root, INK, jets, 0.55, {"tip": 0.75, "boil": 1.2})
	var up := clampi(roundi(far / 4.0), 2, 7) + f
	PropFx.play(root, Sig.monster(), up, wait + 0.9, far, func(i: int, t: float) -> Transform3D:
		var k := (t - wait - 0.03 * i) / 0.75
		if k <= 0.0 or k >= 1.0:
			return PropFx.GONE
		var s := 1.0 if i % 2 == 0 else -1.0
		var tall := 1.35 + 0.15 * f
		return Transform3D(Basis(Vector3.UP, s * (PI / 2.0 - 0.5 * k)) * Basis(Vector3.RIGHT, 0.5 * k) * Basis.from_scale(Vector3.ONE * tall), Vector3(-half * 0.55 * s, -1.05 * tall * (1.0 - sin(PI * k)), lerpf(-far * 0.5, far * 0.5, (i + 0.5) / up))))
	for i in 4:
		_spill(root, Vector3(0, 0.2, lerpf(-far * 0.4, far * 0.4, i / 3.0)), 6, 0.22, 2.2, 4.8, wait)


## Fence: the edge of the sheet itself, stood on end from post to post.
func _paper_wall(thing: Construct, root: Node3D, f: int) -> void:
	var here := _along(thing, root)
	var far := Game.flat_dist(thing.a, thing.b)
	var life: float = thing.delay + thing.duration
	var n := maxi(2, roundi(far / 0.8))
	var tall := 1.55 + 0.12 * f
	PropFx.play(here, Sig.page(), n, life, far + 2.0, func(i: int, t: float) -> Transform3D:
		var s := PropFx.pop(t - thing.delay * 0.6 - 0.03 * i, life - thing.delay * 0.6 - 0.03 * i, 0.16, 0.2)
		if s <= 0.0:
			return PropFx.GONE
		return Transform3D(Basis(Vector3.UP, PI / 2.0 + 0.07 * sin(t * 2.0 + i)) * Basis.from_scale(Vector3(far / n / 0.76, tall * s, 1.0)), Vector3(0, 0, lerpf(-far * 0.5, far * 0.5, (i + 0.5) / n))))
	var wires := []
	for y: float in [0.12, 0.5 * tall, tall + 0.04]:
		wires.append([_line(Vector3(0, y, -far * 0.5), Vector3(0, y, far * 0.5)), thing.delay + 0.05, 0.16])
	StrandFx.up(here, StrandFx.line(), INK, wires, life, {"taper": 0.0, "draw_time": 0.18, "beads": far * 0.7, "bead_speed": 1.5})
	var glow := PaneFx.pool(here, Color(INK[1]), 1.0, maxf(life, 0.3), 0.3)
	glow.scale = Vector3(1.1, far * 0.62, 1)
	if f > 0:
		_voyage(here, far, 0.55, 0.6, life, 1.8, 0.0, 2)
	if f > 1:
		_voyage(here, far, -0.55, 0.6, life, 1.6, 0.4, 2)


## Waypoint's marker: a rose to steer by, and what circles it.
func _landfall(thing: Construct, root: Node3D, f: int) -> void:
	var life: float = thing.delay + thing.duration
	Sig.roses(root, Vector3(0, 0.11, 0), 0.8, life, 0.4, thing.delay)
	RayFx.light(root, INK, [RayFx.column(Vector3.ZERO, 0.5, 3.0, thing.delay)], life, {"tip": 0.85, "boil": 0.4, "power": 0.5, "floor": 0.9, "flow": 2.0})
	Sig.hoops(root, GOLD, [[Sig.flat(0.95, 0.12), thing.delay, 0.1]], life, {"beads": 4.0, "bead_speed": 0.6})
	if f > 0:
		Sig.swimmer(root, 0.95, 0.5 + 0.05 * f, life, 2 + f, 1.7, Vector3.ZERO, thing.delay)


## Basic attack: a flick of ink off the nib, and in time something swims in it.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var f := Sig.form(rec)
	node.add_child(AbilityFx.sprite(Color(0.55, 0.8, 1.7), 0.34, "dot", Vector3(0, 0, 0.1)))
	StrandFx.up(node, _long_line(), INK, [[Transform3D(HandShots.BACK * Basis.from_scale(Vector3(1, 0.95, 1)), Vector3(0, 0, 0.12)), 0.0, 0.26]], HandShots.FLIGHT, {"wriggle": 0.10, "wriggle_size": 5.0, "wisp": 0.2})
	if f == 0:
		StrandFx.up(node, _long_line(), GOLD, [[Transform3D(HandShots.BACK * Basis.from_scale(Vector3(1, 0.7, 1)), Vector3(0, 0.08, 0.05)), 0.0, 0.1]], HandShots.FLIGHT, {"wriggle": 0.08, "wriggle_size": 6.0})
		return
	var size := 0.42 + 0.1 * f
	PropFx.play(node, Sig.monster(), 1, HandShots.FLIGHT, 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, 0.35 + 0.12 * sin(t * 16.0)) * Basis.from_scale(Vector3.ONE * size), Vector3(0.03 * sin(t * 12.0), -0.7 * size, -0.05)))


func loose(at: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.burst(at, INK, 6, 0.42, 0.12, 0.2)
	HandShots.hoop(at, GOLD, 0.24, 0.24)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	_spill(root, Vector3.ZERO, 5 + Sig.form(rec), 0.12, 1.8, 2.2)
	StrandFx.up(root, contour(1), INK, [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.6) * Basis.from_scale(Vector3.ONE * 0.5), Vector3.ZERO), 0.0, 0.18]], 0.34, {"swell": Vector2(0.2, 1.0), "taper": 0.0})
	HandShots.burst(root, GOLD, 4, 0.36, 0.09, 0.22, -0.6)


## The scroll has gone up; a few loose pages follow it, and the rose shuts.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Sig.form(rec)
	PropFx.play(root, Sig.page(), 4 + f, 1.0, 5.0 * sc, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / (4 + f) + 5.0 * t
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.5 + t) * Basis.from_scale(Vector3.ONE * 0.6 * sc * PropFx.pop(t, 1.0, 0.1, 0.3)), Vector3(sin(a) * 0.7 * (1.0 - 0.7 * t), 1.3 + 2.8 * t * t + 0.12 * i, cos(a) * 0.7 * (1.0 - 0.7 * t)) * sc))
	Sig.roses(root, Vector3(0, 0.1, 0), 1.0 * sc, 0.6, 5.0)
	_rhumbs(root, 8, 0.2 * sc, 1.4 * sc, 0.45)
	if f > 0:
		Sig.swimmer(root, 1.2 * sc, 0.55 * sc, 0.9, 2 + f, 4.5)
	return true


## The pen snaps (0.22 s) and the ink runs down them, pools where they fall
## (1.17 s) in uneven rings and dries to nothing. The blank page the model
## drops on them settles at 1.5 s, and is what is left.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Sig.form(rec)
	_spill(root, Vector3(0, 1.0, 0) * sc, 5 + 2 * f, 0.12 * sc, 1.0, 1.2, 0.2)
	var runs := []
	for i in 9 + 2 * f:
		var a := i * 2.4
		var out := Vector3(sin(a) * 0.38, 0, cos(a) * 0.3) * sc
		runs.append([Sig.span(out + Vector3(0, 1.1 - 0.4 * RiseFx.odd(i), 0) * sc, out * 1.3 + Vector3(0, 0.05, 0)), 0.2 + 0.03 * (i % 6), 0.12])
	StrandFx.up(root, StrandFx.line(), INK, runs, 0.5, {"draw_time": 0.3, "taper": 0.4})
	var pools := []
	for i in 4:
		pools.append([Transform3D(Basis(Vector3.UP, i * 1.3) * Basis.from_scale(Vector3(0.5 + 0.27 * i, 1, 0.5 + 0.27 * i) * sc), Vector3(0, 0.05, 0)), 0.55 + 0.2 * i, 0.2 - 0.02 * i])
	StrandFx.up(root, contour(1), INK, pools, 1.3, {"swell": Vector2(0.35, 1.0), "taper": 0.0, "wriggle": 0.05})
	Sig.hoops(root, GOLD, [[Sig.flat(1.0 * sc), 1.6, 0.12]], 0.5, {"swell": Vector2(1.0, 0.1)})
	return true
