extends "res://visuals/fx_kits/lodestar.gd"
## North Star: eight long rays and warm candle halos. The Lamp Keeper strikes
## a light, the Lantern Saint stands candles round it, and the Star Child is
## the star. Every width, range and time is Lodestar's own.

const Midnight := preload("res://visuals/fx_kits/skins/midnight.gd")
## Halo, body and heart of candlelight, and of the star itself.
const CANDLE := ["C07A16", "FFC868", "FFF6DC"]
const PALE := ["B08A3C", "FFEFC2", "FFFFFA"]
const WAX := [Color("6A5230"), Color("FFE6B4")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/lodestar_north_star.gdshader")


static func _form(rec: Dictionary) -> int:
	return rec.get("skin_form", 1)


## Eight needles of light round a small heart, one unit across: every other
## ray is longer.
static func rays_mesh() -> ArrayMesh:
	var corners := []
	for i in 32:
		var a := TAU * i / 32.0
		var r: float = [0.5, 0.055, 0.036, 0.055, 0.33, 0.055, 0.036, 0.055][i % 8]
		corners.append(Vector2(sin(-a), cos(a)) * r)
	return PaneFx._made("north_star_rays", corners, 0.012)


## The star in every effect of hers: the needles face the camera, with a warm
## halo behind them.
func _star(root: Node3D, at: Vector3, size: float, life: float, look := {}) -> PaneFx.Panes:
	var star := PaneFx.up(root, rays_mesh(), PALE, [[Transform3D(Midnight.UP * Basis.from_scale(Vector3(size, size, 1) * 1.25), Vector3.ZERO), 0.0]], life, {"unfold": 1.0, "glass": 0.9, "edge": 1.4}.merged(look, true).merged({"spin": 0.0}, true))
	star.position = at
	star.tall += at.y
	for g: Array in [[CANDLE[1], 1.5, 0.30], [PALE[1], 0.6, 0.55]]:
		var glow := AbilityFx.sprite(Color(g[0], g[2] if size > 0.5 else g[2] * 0.5), size * g[1], "dot", Vector3.ZERO)
		star.add_child(glow)
		if life < 60.0:
			var tw := glow.create_tween()
			tw.tween_interval(life * 0.6)
			tw.tween_property(glow.material_override, "albedo_color:a", 0.0, life * 0.4)
	return star


## A halo the way a saint wears one: two thin hoops and short rays between.
func _circlet(root: Node3D, r: float, y: float, life: float, _colors: Array) -> void:
	StrandFx.up(root, StrandFx.hoop(), CANDLE, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, y, 0)), 0.0, 0.12], [Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.8), Vector3(0, y, 0)), 0.05, 0.07]], life, {"swell": Vector2(0.3, 1.0), "taper": 0.0})
	var ticks := []
	for i in 16:
		var a := TAU * i / 16.0
		var way := Vector3(sin(a), 0, cos(a))
		ticks.append([_line(way * r * 1.06 + Vector3.UP * y, way * r * (1.34 if i % 2 == 0 else 1.18) + Vector3.UP * y), 0.04 + 0.01 * i, 0.07])
	StrandFx.up(root, StrandFx.line(), PALE, ticks, life, {"draw_time": 0.1})


## Sparks off a match.
func _fling(root: Node3D, at: Vector3, count: int, size: float) -> void:
	PaneFx.up(root, rays_mesh(), PALE, PaneFx.splinters(count, at, size * 1.3), 0.6, {"unfold": 1.0, "fly": 4.0, "glass": 0.9, "edge": 1.3})
	AbilityFx.particles(root, {"tex": "spark", "col": Color(1.9, 1.35, 0.6), "sphere": 0.1, "pos": at, "amount": count * 2, "life": 0.6, "speed": 2.6, "dir": Vector3.UP, "spread": 75.0,
		"gravity": Vector3(0, -5.0, 0), "size": 0.08, "once": true})


## Long rays that reach out over the deck from `at`, eight ways.
func _long(root: Node3D, at: Vector3, r: float, life: float, width := 0.3, rise := 0.0) -> void:
	var out := []
	for i in 8:
		var a := TAU * i / 8.0
		out.append([at, Vector3(sin(a), rise, cos(a)) * r * (1.0 if i % 2 == 0 else 0.66), width * (1.0 if i % 2 == 0 else 0.6), 0.01 * i])
	RayFx.light(root, PALE, out, life, {"tip": 0.9, "taper": 0.9, "boil": 0.1, "foot": 0.02})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	var f := _form(rec)
	if rec.ground == "true_heading":
		return
	var big: bool = rec.ground == "north_star"
	if f >= 2:
		Midnight.candles(root, 8, (1.25 if big else 0.95) * sc, 0.0, (0.55 if big else 0.36) * sc, 1.0 if big else 0.7, CANDLE)
	if f >= 3:
		_long(root, Vector3(0, 1.5, -0.1) * sc, (2.6 if big else 1.6) * sc, 0.6 if big else 0.45, 0.3 * sc, 0.25)
	if big:
		PuffFx.burst(root, WAX[0], WAX[1], PuffFx.ring(9, 0.7 * sc, 0.8 * sc, 1.9, 0.4), 0.8, 0.28, {"glow": 0.25})


## Starline: the star itself flies, its longest rays trailing behind it.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var f := _form(rec)
	var big := maxf(w, 0.45) * 2.3
	var front := PaneFx.up(node, rays_mesh(), PALE, [[Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.5) * Basis.from_scale(Vector3(big, big, 1)), Vector3.ZERO), 0.0]], 60.0, {"unfold": 1.0, "glass": 0.9, "edge": 1.4, "snap": 0.05})
	front.add_child(AbilityFx.sprite(Color(CANDLE[1], 0.5), big * 0.9, "dot", Vector3.ZERO))
	var tail := [[Vector3(0, 0, 0.1), Vector3(0, 0, -2.6), big * 0.5, 0.0]]
	for s: float in ([] if f < 2 else [-1.0, 1.0]):
		tail.append([Vector3(0.1 * s, 0, 0), Vector3(0.34 * s, 0, -2.0), big * 0.2, 0.0])
	if f >= 3:
		tail.append([Vector3(0, 0, 0.1), Vector3(0, 1.0, -2.2), big * 0.2, 0.0])
	RayFx.light(node, CANDLE, tail, 60.0, {"tip": 0.9, "taper": 0.8, "boil": 0.4, "flow": -9.0, "foot": 0.0})
	var path := StarPath.new()
	path.kit = self
	node.add_child(path)


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	super(root, rec, sc, u, src)
	if rec.ground == "starline":
		_long(root, Vector3.ZERO, (0.9 + 0.2 * _form(rec)) * sc, 0.35, 0.2 * sc)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	var out := super(root, rec, sc, u, src)
	if _form(rec) >= 2:
		Midnight.candles(root, 8 if _form(rec) >= 3 else 5, 0.9 * sc, 0.0, 0.32 * sc, 0.8, CANDLE)
	return out


## Polaris Ward: the light comes down on them, a halo settles over their head
## and candles stand guard.
func _ward(root: Node3D, sc: float) -> void:
	var down := Node3D.new()
	down.position.y = 4.2 * sc
	root.add_child(down)
	_star(down, Vector3.ZERO, 1.1 * sc, 1.2)
	down.create_tween().tween_property(down, "position:y", 2.25 * sc, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	RayFx.light(root, CANDLE, [RayFx.column(Vector3.ZERO, 1.3 * sc, 6.0)], 0.55, {"floor": 1.2 * sc, "boil": 0.2}).power = 0.8
	_circlet(root, 0.5 * sc, 2.2 * sc, 1.0, CANDLE)
	Midnight.candles(root, 7, 1.0 * sc, 0.0, 0.42 * sc, 0.95, CANDLE)
	# The light runs from flame to flame.
	StrandFx.up(root, StrandFx.hoop(), PALE, [[Transform3D(Basis.from_scale(Vector3(1.0, 1, 1.0) * sc), Vector3(0, 0.46 * sc, 0)), 0.1, 0.09]], 0.8, {"taper": 0.0, "draw_time": 0.35, "beads": 7.0})


## North Star: Lodestar's beacon, with eight candles on its rim that go out
## one by one until the star does.
func _beacon(thing: Construct, root: Node3D) -> void:
	super(thing, root)
	var r: float = thing.ability.radius if thing.ability != null else 2.5
	var life: float = thing.delay + thing.duration
	var each := life / 9.0
	PropFx.play(root, Midnight.candle(), 8, life, r + 1.0, func(i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t - 0.03 * i, life - 0.03 * i, 0.15, 0.2)
		var a := TAU * (i + 0.5) / 8.0
		return Transform3D(Basis.from_scale(Vector3.ONE * 0.5 * k), Vector3(sin(a), 0, cos(a)) * r * 0.86) if k > 0.0 else PropFx.GONE)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		FlameFx.light(root, CANDLE, [[Vector3(sin(a) * r * 0.86, 0.45, cos(a) * r * 0.86), 0.26, 0.55, 0.1]], each * (i + 1.5), Vector2.ZERO, false)


func _nova(root: Node3D, r: float) -> void:
	super(root, r)
	_long(root, Vector3(0, 0.5, 0), r * 0.97, 0.6, 0.55)


func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var big := 0.55 + 0.06 * _form(rec)
	var star := PaneFx.up(node, rays_mesh(), PALE, [[Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.5) * Basis.from_scale(Vector3(big, big, 1)), Vector3.ZERO), 0.0]], HandShots.FLIGHT, {"unfold": 1.0, "glass": 0.9, "edge": 1.4, "snap": 0.02})
	star.add_child(AbilityFx.sprite(Color(CANDLE[1], 0.45), 0.5, "dot", Vector3.ZERO))
	HandShots.streak(node, CANDLE, 1.15, 0.26, Vector3(0, 0, 0.12), 9.0)
	if _form(rec) >= 2:
		AbilityFx.particles(node, {"tex": "spark", "col": Color(1.8, 1.3, 0.6), "sphere": 0.08, "amount": 8, "life": 0.45, "speed": 0.3, "spread": 180.0, "size": 0.07, "world": true})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.burst(f, CANDLE, 6, 0.4, 0.1, 0.2)
	HandShots.hoop(f, PALE, 0.28, 0.26)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	_long(root, Vector3.ZERO, 0.55 + 0.1 * _form(rec), 0.28, 0.14)
	_fling(root, Vector3.ZERO, 3 + _form(rec), 0.18)


## The point of light has gone up. Its trail thins out, and eight rays close
## on the place where she stood.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	RayFx.light(root, PALE, [RayFx.column(Vector3.ZERO, 0.34 * sc, 11.0)], 0.9, {"flow": 9.0, "tip": 0.9, "taper": 0.6, "floor": 0.6 * sc})
	var point := Node3D.new()
	root.add_child(point)
	point.position.y = 1.4 * sc
	_star(point, Vector3.ZERO, (0.5 + 0.12 * _form(rec)) * sc, 1.0)
	point.create_tween().tween_property(point, "position:y", 9.0, 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	StrandFx.up(root, StrandFx.hoop(), CANDLE, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.1 * sc), Vector3(0, 0.1, 0)), 0.0, 0.1]], 0.7, {"swell": Vector2(1.0, 0.1), "taper": 0.0})
	return true


## Eight candles stand round her and go out one after another. What is left is
## a thread of light where the last one was.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var gone: float = VoyagerMoments.BODY_GONE
	Midnight.ring(root, Midnight.candle(), 8, 1.0 * sc, 0.0, (0.34 + 0.05 * _form(rec)) * sc, gone + 0.9, 0.02)
	for i in 8:
		var a := TAU * i / 8.0
		var at := Vector3(sin(a), 0, cos(a)) * sc + Vector3.UP * 0.32 * sc
		var until := 0.35 + (gone + 0.3) * i / 7.0
		FlameFx.light(root, CANDLE, [[at, 0.18 * sc, 0.42 * sc, 0.05]], until, Vector2.ZERO, false)
		MomentKit.later(root, until, func() -> void: PuffFx.burst(root, WAX[0], WAX[1], [[at, Vector3(0.05, 0.7, 0), 0.22 * sc, 0.0]], 0.7, 0.35))
	MomentKit.later(root, gone + 0.35, func() -> void:
		RayFx.light(root, PALE, [RayFx.column(Vector3.ZERO, 0.2 * sc, 5.0)], 0.9, {"tip": 0.95, "taper": 0.7, "floor": 0.5 * sc}))
	return true
