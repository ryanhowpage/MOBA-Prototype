extends "res://visuals/fx_kits/astronaut.gd"
## Moon Landing (Astronaut): stars cut out of paper for a school play, which
## turn into brass ones and then into real ones, and gray moon dust that takes
## its time to come down. Reach, timing and warnings are Astronaut's own.

const Heroes := preload("res://visuals/fx_kits/skins/small_heroes.gd")
## [low, high, how lit] of his stars, by form.
const STARS := [["E8B93C", "FFE58A", 0.25], ["F0B63A", "FFE9A0", 0.7], ["9DB2F6", "E8EEFF", 1.0]]
## Outer glow, body and heart of his light, by form.
const LIGHT := [["B87A14", "FFD25A", "FFF9E0"], ["B87A14", "FFD25A", "FFFBEA"], ["5A74D0", "B9CBFF", "FFFFFF"]]
const DUST := [Color("7E8088"), Color("D9DBE2")]
## The string his first star hangs on; later a braided line.
const STRING := [["8A6A3A", "E8D2A0", "FFF6DC"], ["5C6470", "D8DEE8", "FFFFFF"], ["5C6890", "DCE6FF", "FFFFFF"]]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/astronaut_moon_landing.gdshader")
	motes = false


static func _star(f: int) -> ArrayMesh:
	return Heroes.star(STARS[f][0], STARS[f][1], STARS[f][2])


static func _stars(root: Node3D, f: int, count: int, at: Vector3, out: float, up: float, size: float, life := 0.9, delay := 0.0) -> void:
	Heroes.float_stars(root, _star(f), count + 2 * f, at, out, up, size, life, delay)
	if f == 2:
		Heroes.glitter(root, "E6ECFF", count + 6, at, out, up, 0.09, life, delay)


## Dust that climbs slowly and hangs, the way it does with no air.
static func _dust(root: Node3D, count: int, r: float, size: float, out: float, up := 0.9, life := 1.0, delay := 0.0) -> void:
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(count, r, size, out, up, delay), life, 0.5, {"drag": 3.0, "grow": 1.8, "rise": 0.25, "glow": 0.1})


static func _grit(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.13, life := 1.1) -> void:
	Heroes.float_stars(root, _rock(), count, at, out, up, size, life, 0.0, 0.2)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	var glove := Vector3(0.2, 1.15, 0.35) * sc
	match rec.ground:
		"charge":
			_stars(root, f, 6, glove, 0.8 * sc, 0.5 * sc, 0.34 * sc, 0.8)
			PropFx.play(root, _star(f), 1, 0.55, 3.0 * sc, func(_i: int, t: float) -> Transform3D:
				return Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.BACK, t * 5.0) * Basis.from_scale(Vector3.ONE * maxf(PropFx.pop(t, 0.55, 0.12, 0.2), 0.001) * 0.75 * sc), glove), Heroes.LIT)
			AbilityFx.flash(root, glove, Color(LIGHT[f][1]), 0.8 * sc, 0.18)
		"leash":
			_reel(root, sc, STRING[f])
			_stars(root, f, 4, glove, 0.7 * sc, 0.3 * sc, 0.26 * sc, 0.6)
			_dust(root, 6, 0.4 * sc, 0.5 * sc, 1.4, 0.5, 0.7)
		"lifering":
			_reel(root, sc, LIGHT[f])
			_stars(root, f, 5, Vector3(0, 1.4, 0) * sc, 0.8 * sc, 0.8 * sc, 0.28 * sc, 0.8)
		"thrust":
			_dust(root, 9, 0.45 * sc, 0.6 * sc, 2.4, 0.6, 0.8)
			AbilityFx.flash(root, glove, Color(LIGHT[f][1]), 1.1 * sc, 0.18)
			_stars(root, f, 4, glove, 0.9 * sc, 0.3 * sc, 0.24 * sc, 0.55)
		"runway":
			# Lift-off: dust rolls away and the whole sky is let out of the box.
			_dust(root, 14, 0.6 * sc, 0.95 * sc, 3.6, 0.6, 1.1)
			_grit(root, 10, Vector3(0, 0.2, 0), 1.7 * sc, 1.5 * sc)
			_stars(root, f, 12, Vector3(0, 0.8, 0) * sc, 1.6 * sc, 1.7 * sc, 0.4 * sc, 1.2)
			Heroes.hoops(root, LIGHT[f], 1.2 * sc, 0.15, 3, 0.7, 2.6)
			if f > 0:
				RayFx.light(root, LIGHT[f], [RayFx.column(Vector3.ZERO, 0.9 * sc, 6.0)], 0.6, {"floor": 1.4 * sc, "flow": 5.0})


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	if rec.shape == "carabiner":
		# A star on a string, spinning flat out in front of him.
		PropFx.play(node, _star(f), 1, HandShots.FLIGHT, 2.0, func(_i: int, t: float) -> Transform3D:
			return Transform3D(Basis(Vector3.RIGHT, -PI * 0.36) * Basis(Vector3.BACK, t * 14.0) * Basis.from_scale(Vector3.ONE * w * 1.5), Vector3(0, 0.05, 0.1 * w)), Heroes.LIT)
		HandShots.streak(node, LIGHT[f], w * (2.0 + f), w * 0.4)
		_shed(node, f)
		return
	# Momentum Shot: his toy rocket. Cardboard first, then tin, then the real one.
	PropFx.play(node, _rocket(f), 1, HandShots.FLIGHT, 2.5, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, t * 5.0) * Basis.from_scale(Vector3.ONE * w * 1.5), Vector3(0, 0, -0.1 * w)), {"glow": 1.4, "rough": 0.6})
	var burn := []
	for i in 5:
		var a := TAU * i / 5.0
		burn.append([Vector3(cos(a) * 0.10, sin(a) * 0.10, -0.75) * w, 0.6 * w, (1.8 + 0.5 * f + 0.6 * RiseFx.odd(i)) * w, 0.0, Vector3.FORWARD])
	FlameFx.light(node, LIGHT[f], burn, HandShots.FLIGHT)
	_shed(node, f)


## Stars that come off a shot and stay behind for a moment.
static func _shed(node: Node3D, f: int) -> void:
	PathFx.behind(node, 0.9, func(root: Node3D, _way: Vector3, _n: int) -> void:
		SkinKit.painting = null
		Heroes.float_stars(root, _star(f), 2 + f, Vector3(0, 0.75, 0), 0.4, 0.2, 0.22, 0.65)
		_dust(root, 2, 0.15, 0.4, 0.4, 0.4, 0.6), 0.9)


func tether(shot, rec: Dictionary) -> bool:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	if rec.ground == "thrust":
		return true
	if AbilityFx._ok(shot.caster):
		var c := StrandFx.cord(shot.caster, shot, 3.0, LIGHT[f] if f > 0 else [], STRING[f], 0.2)
		if c != null:
			c.to_up = 0.0
			c.pay_out = 0.0
	return true


func caught(rec: Dictionary, u, src) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	var foe: bool = u.team != src.team
	var c := StrandFx.cord(src, u, 4.0 if foe else 0.6, LIGHT[f] if f > 0 else [], STRING[f], 0.2)
	if c == null:
		return
	c.pay_out = 0.0 if foe else 0.08
	if foe:
		c.sag = 0.25
		c.min_life = 0.5
		c.held = _on_leash.bind(weakref(u))
		var root := AbilityFx.spawn_root(u.global_position, 1.0)
		if root != null:
			_stars(root, f, 7, Vector3(0, 1.0, 0), 1.0, 0.6, 0.34, 0.85)
			_dust(root, 6, 0.4, 0.6, 1.2, 0.6, 0.8)


## Lifeline: a ring of stars drops over the ally and the line takes the strain.
func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	SkinKit.painting = null
	if rec.ground != "lifering":
		return false
	var f := Heroes.form(rec)
	var who := root.get_parent()
	if who.has_meta("life_ring"):
		return true
	var keep := Node3D.new()
	root.add_child(keep)
	who.set_meta("life_ring", true)
	keep.tree_exiting.connect(who.remove_meta.bind("life_ring"))
	const LIFE := 1.25
	PropFx.play(keep, _star(f), 9, LIFE, 4.0 * sc, func(i: int, t: float) -> Transform3D:
		var down := clampf(t / 0.26, 0.0, 1.0)
		var a := TAU * i / 9.0 + 1.4 * t
		var high := lerpf(2.6, 0.95, down * down) + 0.07 * sin(t * 5.0 + i)
		return Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.BACK, 0.4 * sin(t * 4.0 + i)) * Basis.from_scale(Vector3.ONE * maxf(PropFx.pop(t, LIFE, 0.14, 0.25), 0.001) * 0.42 * sc),
			Vector3(sin(a) * 0.95, high, cos(a) * 0.95) * sc), Heroes.LIT)
	Heroes.hoops(root, LIGHT[f], 0.95 * sc, 0.3 * sc, 2 + f, 0.8, 1.2)
	_dust(root, 7, 0.55 * sc, 0.5 * sc, 1.3, 0.4, 0.8, 0.2)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	match rec.ground:
		"thrust":
			var way := Vector3.RIGHT
			if AbilityFx._ok(src):
				way = ((u.global_position - src.global_position) * Vector3(1, 0, 1)).normalized()
			_stars(root, f, 10, Vector3.ZERO, 1.7 * sc, 0.7 * sc, 0.42 * sc, 0.95)
			PuffFx.burst(root, DUST[0], DUST[1], [[Vector3(0, -0.6, 0) * sc, way * 4.0, 1.0 * sc, 0.0], [Vector3(0.3, -0.6, 0) * sc, way * 3.0, 0.9 * sc, 0.03], [Vector3(-0.3, -0.5, 0) * sc, way * 3.2, 0.9 * sc, 0.05], [Vector3(0, -0.2, 0) * sc, way * 2.0 + Vector3.UP, 0.8 * sc, 0.02]], 0.9, 0.55)
			AbilityFx.flash(root, Vector3.ZERO, Color(LIGHT[f][1]), 1.5 * sc, 0.2)
		"charge":
			_stars(root, f, 6, Vector3.ZERO, 0.9 * sc, 0.4 * sc, 0.32 * sc, 0.7)


## Slingshot Corridor: a runway on the Moon. Bootprints light up down the
## middle, stars mark both sides, and from the second form Earth hangs at the
## far end.
func dress(lane, root: Node3D, rec: Dictionary) -> bool:
	SkinKit.painting = null
	if not lane is CorridorEffect:
		return false
	var f := Heroes.form(rec)
	var far: float = lane.length()
	var wide: float = lane.width * 0.5
	var life: float = maxf(lane.duration, 0.5)
	# The rails with light running down them.
	var rails := []
	for s: float in [-1.0, 1.0]:
		rails.append([Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1, far, 1)), Vector3(s * wide, 0.2, 0)), 0.0, 0.22])
	StrandFx.up(root, StrandFx.line(), LIGHT[f], rails, life, {"beads": far / 4.0, "bead_speed": 2.6, "bead_power": 1.0, "taper": 0.0, "draw_time": 0.35, "strength": 0.8})
	# Stars on their sticks along both sides, bobbing in a wave.
	var n := clampi(int(far / 2.2), 4, 20)
	PropFx.play(root, _star(f), n * 2, life, far + 3.0, func(i: int, t: float) -> Transform3D:
		var row := i / 2
		var s := 1.0 if i % 2 == 0 else -1.0
		var on := maxf(PropFx.pop(t - 0.04 * row, life - 0.04 * row, 0.2, 0.3), 0.001)
		var wave := maxf(sin(t * 4.0 - row * 0.7), 0.0)
		return Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.BACK, 0.3 * sin(t * 2.0 + row)) * Basis.from_scale(Vector3.ONE * on * (0.44 + 0.14 * wave)),
			Vector3(s * wide, 0.7 + 0.22 * wave, far * (row + 0.5) / n)), Heroes.LIT)
	# One small step after another.
	var steps := clampi(int(far / 0.75), 6, 40)
	var beat := 1.6
	var walk := []
	for k in ceili(life / beat):
		for i in steps:
			walk.append([Vector3(0.24 if i % 2 == 0 else -0.24, 0, far * (i + 0.5) / steps), 0.0, 0.62, beat * k + 0.03 * i])
	Heroes.prints(root, Heroes.boot("C9CEDC" if f < 2 else "E6ECFF"), walk, 0.7, 1.0 + 0.4 * f)
	_dust(root, 10, wide, 0.7, 1.6, 0.6, 1.0)
	# The gate he came through.
	var up := Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(wide, 1, wide * 1.15))
	StrandFx.up(root, StrandFx.hoop(), LIGHT[f], [[Transform3D(up, Vector3(0, 0.6, 0.3)), 0.0, 0.3], [Transform3D(up, Vector3(0, 0.6, far - 0.3)), 0.2, 0.3]], life, {"taper": 0.0, "beads": 4.0, "bead_speed": 1.2})
	if f > 0:
		var size := 0.9 if f == 1 else 1.3
		PropFx.play(root, _earth(), 1, life, far + 4.0, func(_i: int, t: float) -> Transform3D:
			var on := maxf(PropFx.pop(t - 0.3, life - 0.3, 0.5, 0.3), 0.001)
			return Transform3D(Basis(Vector3.BACK, 0.4) * Basis(Vector3.UP, t * 0.5) * Basis.from_scale(Vector3.ONE * on * size), Vector3(0, 2.0 + 0.1 * sin(t * 1.4), far)), {"glow": 0.8, "rough": 0.6})
	return true


## Basic attack: a star off his glove.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	PropFx.play(node, _star(f), 1, HandShots.FLIGHT, 1.5, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -0.8) * Basis(Vector3.BACK, t * 16.0) * Basis.from_scale(Vector3.ONE * 0.42), Vector3.ZERO), Heroes.LIT)
	HandShots.streak(node, LIGHT[f], 0.9 + 0.3 * f, 0.2)


func loose(f_: Node3D, rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	HandShots.hoop(f_, LIGHT[Heroes.form(rec)], 0.28)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	Heroes.float_stars(root, _star(f), 4 + f, Vector3.ZERO, 0.5, 0.3, 0.2, 0.5)
	HandShots.burst(root, LIGHT[f], 5, 0.5, 0.14, 0.22, -0.6)


## He is out of frame. What is left is the flag's own dust, hanging, and the
## stars he went up between.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	_dust(root, 12, 0.6 * sc, 0.8 * sc, 1.6, 0.5, 1.4)
	Heroes.float_stars(root, _star(f), 10 + 3 * f, Vector3(0, 1.7, 0) * sc, 1.0 * sc, 2.8 * sc, 0.36 * sc, 1.5)
	StrandFx.up(root, StrandFx.line(), LIGHT[f], [[Transform3D(Basis.from_scale(Vector3(1, 5.5, 1) * sc), Vector3(0, 0.1, 0)), 0.0, 0.3 * sc]], 0.7, {"draw_time": 0.2, "wisp": 0.5})
	if f == 2:
		Heroes.glitter(root, "FFFFFF", 26, Vector3(0, 0.6, 0) * sc, 1.3 * sc, 2.6 * sc, 0.1, 1.5)
	return true


## He lies like a snow angel. Two slow puffs where he bounced, and then the
## dust comes down over him.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Heroes.form(rec)
	MomentKit.later(root, 0.98, func() -> void:
		SkinKit.painting = null
		_dust(root, 9, 0.7 * sc, 0.7 * sc, 1.4, 0.7, 1.3)
		_grit(root, 8, Vector3(0, 0.2, 0), 1.2 * sc, 0.9 * sc, 0.12, 1.4)
		_dust(root, 6, 0.8 * sc, 0.45 * sc, 0.8, 0.35, 0.8, 0.33)
		_dust(root, 4, 0.8 * sc, 0.32 * sc, 0.5, 0.25, 0.6, 0.52))
	MomentKit.later(root, 1.6, func() -> void:
		SkinKit.painting = null
		PuffFx.burst(root, DUST[0], DUST[1], PuffFx.disc(12, 0.9 * sc, 0.8 * sc, 0.2), 1.3, 0.55, {"rise": -0.1, "drag": 2.0})
		_stars(root, f, 7, Vector3(0, 0.25, 0), 0.9 * sc, 1.5 * sc, 0.32 * sc, 1.2, 0.1))
	return true


# ----------------------------------------------------------------- pieces

## His rocket, nose at +Z and 1 m long.
static func _rocket(f: int) -> ArrayMesh:
	return PropFx.made("moon_rocket_%d" % f, func(st: SurfaceTool) -> void:
		var hull := PropFx.paint(["C99A5E", "D4DAE4", "F2F4FA"][f])
		var band := PropFx.paint(["F2E6C8", "E8A63A", "AFC2F0"][f], [0.0, 0.1, 0.5][f])
		var hot := PropFx.paint("FFE9A8", 1.0)
		var tip := PropFx.paint(["4F8AD8", "E8A63A", "DDE6FF"][f], [0.0, 0.1, 0.6][f])
		var rows := [[0.0, -0.44, hot], [0.13, -0.44, band], [0.17, -0.34, hull], [0.19, -0.05, band], [0.185, 0.05, hull], [0.15, 0.20, tip], [0.08, 0.38, tip], [0.0, 0.5, tip]]
		# lathe() stands it up; this lays it along +Z.
		var tall := SurfaceTool.new()
		tall.begin(Mesh.PRIMITIVE_TRIANGLES)
		PropFx.lathe(tall, rows, 9)
		for i in 3:
			var a := TAU * i / 3.0
			var out := Vector3(cos(a), 0, sin(a))
			var pts := [out * 0.15 + Vector3(0, -0.10, 0), out * 0.40 + Vector3(0, -0.42, 0), out * 0.38 + Vector3(0, -0.52, 0), out * 0.13 + Vector3(0, -0.42, 0)]
			PropFx.face(tall, pts, tip)
			pts.reverse()
			PropFx.face(tall, pts, tip)
		st.append_from(tall.commit(), 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)))


## The Earth, 1 m across: blue, with land and cloud in flat paint.
static func _earth() -> ArrayMesh:
	return PropFx.made("moon_earth", func(st: SurfaceTool) -> void:
		var at := func(i: int, k: int) -> Vector3:
			var e := PI * (k / 8.0 - 0.5)
			var a := TAU * i / 16.0
			return Vector3(cos(a) * cos(e), sin(e), sin(a) * cos(e)) * 0.5
		for i in 16:
			for k in 8:
				var land := sin(i * 1.1 + 1.3 * sin(k * 1.7)) + 0.6 * sin(k * 2.1 + i * 0.4)
				var c := PropFx.paint("EAF4FF", 0.6) if k in [0, 7] or sin(i * 0.9 + k * 2.6) > 0.86 else (PropFx.paint("C9B878", 0.4) if land > 0.75 else PropFx.paint("3F7FE0", 0.55))
				var pts := [at.call(i, k), at.call(i, k + 1), at.call(i + 1, k + 1), at.call(i + 1, k)]
				if k == 0:
					pts.remove_at(3)
				elif k == 7:
					pts.remove_at(2)
				PropFx.face(st, pts, c)
				pts.reverse()
				PropFx.face(st, pts, c))


## A crumb of moon rock.
static func _rock() -> ArrayMesh:
	return PropFx.made("moon_grit", func(st: SurfaceTool) -> void:
		PropFx.lathe(st, [[0.0, -0.4, PropFx.paint("8A8D96")], [0.42, -0.1, PropFx.paint("A6A9B3")], [0.34, 0.28, PropFx.paint("C9CCD6")], [0.0, 0.42, PropFx.paint("C9CCD6")]], 6))
