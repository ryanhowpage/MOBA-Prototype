extends "res://visuals/fx_kits/wingman.gd"
## Pegasus (Wingman). Carousel Horse: bulbs and wood chips. White Wings:
## feathers and wind. Constellation: stars joined by thin gold lines. Every
## width, range and time is Wingman's own.

const Wing := preload("res://visuals/fx_kits/skins/wing.gd")
const Myths := preload("res://visuals/fx_kits/skins/myths.gd")
const Heroes := preload("res://visuals/fx_kits/skins/small_heroes.gd")
const GOLD := ["A8761A", "FFD27A", "FFF8E6"]
const AIR := ["8C93A8", "E9EDF6", "FFFFFF"]
const WOOD := [Color("9A6A34"), Color("E8C88C")]
const PAINTS := ["F3E3C0", "E9B44A"]
const FEATHER := [Color("C9D0DE"), Color("FFFFFF")]
const WIND := [Color("8A90A0"), Color("F2F4FA")]
const NIGHT := [Color("2A2144"), Color("7A66A8")]


static func _form(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3)


# ------------------------------------------------------------------ pieces

## A round fairground bulb, one unit across.
static func bulb() -> ArrayMesh:
	return PropFx.made("pegasus_bulb", func(st: SurfaceTool) -> void:
		var lit := PropFx.paint("FFDF8E", 1.7)
		PropFx.lathe(st, [[0.001, -0.5, PropFx.paint("B8843A", 0.1)], [0.22, -0.46, PropFx.paint("B8843A", 0.1)], [0.24, -0.26, lit], [0.42, -0.02, lit], [0.42, 0.20, lit], [0.24, 0.42, lit], [0.001, 0.5, lit]], 10))


static func star() -> ArrayMesh:
	return Heroes.star("F0B95A", "FFF0C0", 1.3)


## Bulbs in a ring that light up one after another.
static func _bulbs(root: Node3D, count: int, r: float, y: float, size: float, life: float, gap := 0.03) -> void:
	PropFx.play(root, bulb(), count, life, r + y + 1.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / count + 0.5 * t
		var s := PropFx.pop(t - gap * i, life - gap * i, 0.1, 0.2)
		return Transform3D(Basis.from_scale(Vector3.ONE * size * s * (1.0 if (i + int(t * 9.0)) % 2 == 0 else 0.72)), Vector3(sin(a) * r, y, cos(a) * r)) if s > 0.0 else PropFx.GONE, {"glow": 1.3}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## What comes off in form `f`: chips and bulbs, feathers and wind, or stars.
static func _shed(root: Node3D, f: int, at: Vector3, count: int, big := 1.0, out := 2.6, up := 2.6) -> void:
	match f:
		1:
			TossFx.fling(root, TossFx.shard(), WOOD[0], WOOD[1], count, at, {"size": 0.22 * big, "out": out, "up": up, "life": 0.8, "heat": 0.15, "metal": 0.0, "spin": 11.0})
			AbilityFx.particles(root, {"tex": "dot", "col": Color(GOLD[1]), "pos": at, "amount": count, "life": 0.45, "speed": out * 1.2, "dir": Vector3.UP, "spread": 85.0, "size": 0.13 * big, "gravity": Vector3(0, -4, 0), "once": true})
		2:
			Myths.drift(root, Myths.feather(), FEATHER[0], FEATHER[1], count, at, {"size": 0.40 * big, "out": out * 0.8, "up": up * 0.7, "life": 1.0})
			PuffFx.burst(root, WIND[0], WIND[1], PuffFx.ring(5, 0.2 * big, 0.45 * big, out * 0.6, 0.3).map(func(p: Array) -> Array: return [p[0] + at, p[1], p[2], p[3]]), 0.5, 0.3)
		3:
			Heroes.float_stars(root, star(), count, at, out * 0.42, 0.5 * big, 0.20 * big, 0.8)
			_unshaded(root)


## Stars are light: nothing under `root` that shines throws a shadow.
static func _unshaded(root: Node3D) -> void:
	for n in root.get_children():
		if n is PropFx.Props:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _hoops(root: Node3D, colors: Array, rows: Array, life: float, swell := Vector2(0.3, 1.0), look := {}) -> void:
	var out := []
	for r: Array in rows:
		out.append([Transform3D(Basis.from_scale(Vector3(r[0], 1, r[0])), Vector3(0, r[1], 0)), r[2], r[3] if r.size() > 3 else 0.13])
	StrandFx.up(root, StrandFx.hoop(), colors, out, life, {"swell": swell, "taper": 0.0}.merged(look, true))


## A star drawn in one stroke, facing the camera, with a light at each point.
static func _drawn_star(root: Node3D, at: Vector3, r: float, life: float) -> void:
	var tips := []
	var links := []
	for i in 5:
		var a := TAU * i / 5.0
		tips.append(at + Vector3(sin(a), cos(a) * 0.84, -cos(a) * 0.52) * r)
		links.append([i, (i + 2) % 5])
	Heroes.picture(root, star(), GOLD, tips, links, 0.30 * r, life, 0.22, 0.10)
	_unshaded(root)


# --------------------------------------------------------------- abilities

func _flash(root: Node3D, at: Vector3, way: Vector3, big: float) -> void:
	_pop(root, at, way, big, 1)


## The guns go off: a pop gun's cork and chips, a gust, or a star.
func _pop(root: Node3D, at: Vector3, way: Vector3, big: float, f: int) -> void:
	SkinKit.painting = null
	var glow: Array = AIR if f == 2 else GOLD
	RayFx.light(root, glow, [[at, way * 0.7 * big, 0.26 * big, 0.0]], 0.12, {"tip": 0.1, "taper": 0.9})
	match f:
		1:
			PuffFx.burst(root, WOOD[0], WOOD[1], [[at, way * 1.2 + Vector3.UP * 0.4, 0.32 * big, 0.0]], 0.4, 0.4)
			PilotFx.sparks(root, Color(GOLD[1]), at, way, 4, 4.0, 0.10 * big)
		2:
			PuffFx.burst(root, WIND[0], WIND[1], [[at, way * 2.2, 0.34 * big, 0.0]], 0.35, 0.35)
			TossFx.fling(root, Myths.feather(), FEATHER[0], FEATHER[1], 1, at, {"size": 0.26 * big, "out": 1.0, "up": 0.8, "life": 0.6, "gravity": 2.0, "spin": 3.0, "metal": 0.0, "heat": 0.5})
		3:
			Heroes.float_stars(root, star(), 2, at, 0.4, 0.2, 0.15 * big, 0.4)
			_unshaded(root)
			PilotFx.sparks(root, Color(GOLD[2]), at, way, 5, 5.0, 0.10 * big)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := _form(rec)
	var glow: Array = AIR if f == 2 else GOLD
	match rec.ground:
		"marker":
			_hoops(root, glow, [[0.85 * sc, 0.12, 0.0], [0.55 * sc, 0.12, 0.06]], 0.4)
			_shed(root, f, Vector3(0, 0.4, 0) * sc, 4, 0.8 * sc, 1.8, 1.4)
		"foil":
			_shed(root, f, Vector3(0, 1.1, 0) * sc, 16, sc, 3.2, 3.2)
			_hoops(root, glow, [[1.1 * sc, 0.3 * sc, 0.0], [1.25 * sc, 0.9 * sc, 0.06]], 0.5)
			if f == 1:
				_bulbs(root, 10, 1.0 * sc, 0.8 * sc, 0.17 * sc, 0.7)
		"formation":
			match f:
				1:
					_bulbs(root, 12, 1.05 * sc, 0.25 * sc, 0.18 * sc, 0.75, 0.02)
					_shed(root, 1, Vector3(0, 0.4, 0) * sc, 6, 0.9 * sc, 2.4, 1.8)
				2:
					_hoops(root, AIR, [[1.1 * sc, 0.1, 0.0, 0.2], [0.9 * sc, 0.5 * sc, 0.06], [0.7 * sc, 0.95 * sc, 0.12]], 0.55, Vector2(0.4, 1.25))
					_shed(root, 2, Vector3(0, 0.7, 0) * sc, 8, sc, 2.6, 1.8)
				3:
					Heroes.ring_stars(root, star(), 9, 1.05 * sc, 0.3 * sc, 0.24 * sc, 0.85, 1.4)
					_unshaded(root)
					_hoops(root, GOLD, [[1.05 * sc, 0.3 * sc, 0.0, 0.08]], 0.7, Vector2(0.4, 1.0), {"beads": 9.0})
		"scramble":
			_call_down(root, f, sc)
		_:
			_pop(root, Vector3(0, 1.0, 0.8) * sc, Vector3(0, 0.6, 0.8), sc, f)


## Scramble: the carousel lights up, great wings open, or the horse is drawn
## in the sky over him.
func _call_down(root: Node3D, f: int, sc: float) -> void:
	match f:
		1:
			for i in 3:
				_bulbs(root, 14, (1.25 - 0.25 * i) * sc, (0.35 + 1.05 * i) * sc, 0.21 * sc, 1.0, 0.015)
			StrandFx.up(root, StrandFx.helix(2.0, 0.55), GOLD, [[Transform3D(Basis.from_scale(Vector3(1.15, 3.0, 1.15) * sc), Vector3.ZERO), 0.0, 0.14]], 0.9, {"spin": 4.0, "draw_time": 0.35})
			_shed(root, 1, Vector3(0, 0.8, 0) * sc, 14, 1.1 * sc, 3.0, 3.6)
		2:
			var high := Node3D.new()
			high.position.y = 1.1 * sc
			root.add_child(high)
			Myths.wings(high, AIR, 2.0 * sc, 7, 0.45, 0.4)
			StrandFx.up(root, StrandFx.helix(1.6, 0.6), AIR, [[Transform3D(Basis.from_scale(Vector3(1.1, 3.4, 1.1) * sc), Vector3.ZERO), 0.0, 0.16], [Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(1.1, 3.4, 1.1) * sc), Vector3.ZERO), 0.05, 0.12]], 0.9, {"spin": 5.0, "draw_time": 0.3, "climb": 1.2, "wisp": 0.3})
			_shed(root, 2, Vector3(0, 1.2, 0) * sc, 18, 1.1 * sc, 3.0, 3.4)
			PuffFx.burst(root, WIND[0], WIND[1], PuffFx.ring(10, 0.7 * sc, 0.8 * sc, 3.0, 0.5), 0.8, 0.35)
		3:
			Heroes.picture(root, star(), GOLD, Wing.star_places(Vector3(0.2, 2.2, -0.9) * sc, 2.3 * sc), Wing.LINKS, 0.26 * sc, 1.25, 0.45, 0.09)
			_unshaded(root)
			RayFx.light(root, GOLD, [RayFx.column(Vector3.ZERO, 0.4 * sc, 9.0)], 0.6, {"flow": 12.0, "floor": 1.0 * sc}).power = 0.6
			Heroes.ring_stars(root, star(), 10, 1.2 * sc, 0.3 * sc, 0.22 * sc, 1.1, 1.6)
			_unshaded(root)
			PuffFx.burst(root, NIGHT[0], NIGHT[1], PuffFx.ring(10, 0.7 * sc, 0.75 * sc, 2.4, 0.4), 0.9, 0.3)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "marker":
		return
	var sc := AbilityFx._scale(u)
	var form := _form(rec)
	var f := PilotFx.aimed(root, AbilityFx.aim_dir(ev, u))
	PilotFx.beat(f, 0.09, 0.3, 0.5, func(at: Node3D, n: int) -> void:
		_pop(at, Vector3((1.0 if n % 2 == 0 else -1.0) * 0.55, 0.72, 0.95) * sc, Vector3(0, 0, 1), 1.0, form))


## Form Up: a string of bulbs, feathers on the wind, or a trail of stars.
func dash(u, rec: Dictionary) -> bool:
	SkinKit.painting = null
	var f := PilotFx.dash(u, 0.9)
	if f != null:
		match _form(rec):
			1:
				HandShots.threads(f, GOLD, 2, 0.6, 2.0, 0.14, {"beads": 6.0, "bead_speed": -2.0, "bead_power": 1.6})
			2:
				HandShots.threads(f, AIR, 4, 0.7, 2.6, 0.13, {"wriggle": 0.10, "wisp": 0.45})
				AbilityFx.particles(f, {"tex": "dot", "col": Color(1, 1, 1, 0.7), "sphere": 0.5, "amount": 14, "life": 0.7, "speed": 0.4, "spread": 180.0, "size": 0.12, "world": true})
			3:
				HandShots.threads(f, GOLD, 3, 0.55, 2.8, 0.08, {"beads": 5.0, "bead_power": 1.4})
				AbilityFx.particles(f, {"tex": "star", "col": Color(1.7, 1.35, 0.75), "sphere": 0.6, "amount": 26, "life": 0.9, "speed": 0.2, "spread": 180.0, "size": 0.17, "world": true})
	return true


## The burst in flight: a big bulb with a string of small ones, a lance of
## wind with two feathers, or a shooting star.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	var f := _form(rec)
	var glow: Array = AIR if f == 2 else GOLD
	RayFx.light(node, glow, [[Vector3(0, 0, 0.35), Vector3(0, 0, -2.6 - 0.4 * f), w * 0.7, 0.0], [Vector3(0, 0, 0.5), Vector3(0, 0, -1.2), w * 0.34, 0.0]], 60.0, {"flow": 16.0, "foot": 0.5, "tip": 0.0, "taper": 0.7})
	match f:
		1:
			PropFx.play(node, bulb(), 5, 60.0, 4.0, func(i: int, t: float) -> Transform3D:
				var a := t * 9.0 + i * 2.2
				return Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * w * (0.62 if i == 0 else 0.30)), Vector3(cos(a) * 0.12 * i, sin(a) * 0.12 * i, 0.25 - 0.42 * i)), {"glow": 1.3}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		2:
			var vanes := []
			for s: float in [-1.0, 1.0]:
				vanes.append([Transform3D(Basis(Vector3.UP, 0.35 * s) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(w * 1.5, 1.5, w)), Vector3(0.10 * s, 0, 0.45)), 0.0])
			RiseFx.up(node, Myths.feather(), FEATHER[0], FEATHER[1], vanes, 60.0, 0.9)
			HandShots.threads(node, AIR, 3, 0.2, 2.6, 0.10, {"wriggle": 0.08})
		3:
			PropFx.play(node, star(), 1, 60.0, 2.0, func(_i: int, t: float) -> Transform3D:
				return Transform3D(Basis(Vector3.RIGHT, -0.9) * Basis(Vector3.BACK, t * 5.0) * Basis.from_scale(Vector3.ONE * w * 1.7), Vector3(0, 0, 0.3)), {"glow": 1.5}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			HandShots.threads(node, GOLD, 3, 0.22, 3.0, 0.09, {"beads": 5.0, "bead_speed": -2.0})
			AbilityFx.particles(node, {"tex": "star", "col": Color(1.7, 1.35, 0.75), "sphere": 0.2, "amount": 18, "life": 0.6, "speed": 0.3, "spread": 180.0, "size": 0.15, "world": true})


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	if rec.ground != "marker":
		return
	SkinKit.painting = null
	var f := _form(rec)
	var way := Vector3(0, 0, 1)
	if AbilityFx._ok(src) and AbilityFx._ok(u):
		way = (u.global_position - src.global_position) * Vector3(1, 0, 1)
	var aim := PilotFx.aimed(root, way)
	RayFx.light(aim, AIR if f == 2 else GOLD, [[Vector3(0, 0, -0.9) * sc, Vector3(0, 0, 2.2) * sc, 0.26 * sc, 0.0]], 0.22, {"flow": 18.0, "taper": 0.8})
	_shed(root, f, Vector3.ZERO, 7, sc, 3.0, 2.4)
	match f:
		1:
			_bulbs(root, 8, 0.85 * sc, 0.0, 0.20 * sc, 0.5, 0.01)
		2:
			StrandFx.up(aim, StrandFx.hoop(), AIR, [[Transform3D(HandShots.FORE * Basis.from_scale(Vector3.ONE * 0.9 * sc), Vector3.ZERO), 0.0, 0.15], [Transform3D(HandShots.FORE * Basis.from_scale(Vector3.ONE * 0.6 * sc), Vector3(0, 0, 0.5)), 0.06, 0.12]], 0.4, {"swell": Vector2(0.2, 1.0), "taper": 0.0})
		3:
			# Marker Burst draws a star on whoever it marks.
			_drawn_star(root, Vector3(0, 0.25, 0.25) * sc, 1.05 * sc, 0.85)


func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	SkinKit.painting = null
	var f := _form(rec)
	_hoops(root, AIR if f == 2 else GOLD, [[0.95 * sc, 0.25, 0.0], [0.8 * sc, 1.0 * sc, 0.07]], 0.55, Vector2(1.7, 1.0), {"beads": 14.0, "bead_speed": 0.6})
	match f:
		1:
			_bulbs(root, 10, 0.95 * sc, 0.6 * sc, 0.16 * sc, 0.7)
		2:
			_shed(root, 2, Vector3(0, 1.4, 0) * sc, 6, 0.9 * sc, 1.4, 1.2)
		3:
			Heroes.ring_stars(root, star(), 7, 0.95 * sc, 0.9 * sc, 0.22 * sc, 0.8, 1.6)
			_unshaded(root)
	return true


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	var f := _form(rec)
	var glow: Array = AIR if f == 2 else GOLD
	match what:
		"passive":
			_cover_in(ev, u, target, root, f)
		"e_land", "e_break":
			_hoops(root, glow, [[1.0, 0.1, 0.0]], 0.45)
			_shed(root, f, Vector3(0, 0.6, 0), 5, 0.9, 2.0, 1.4)
		"paid":
			if f == 3:
				_drawn_star(root, Vector3(0, 1.1, 0.2), 0.8, 0.5)
			_hoops(root, glow, [[1.0, 1.0, 0.0, 0.18]], 0.3, Vector2(1.0, 0.15))
			_shed(root, f, Vector3(0, 1.0, 0), 9, 1.0, 3.2, 2.6)
		"miss":
			_shed(root, f, Vector3(0, 1.3, 0), 7, 0.9, 3.0, 1.6)
		"block":
			_shed(root, f, Vector3(0, 1.1, 0), 10, 1.1, 3.4, 3.0)
			_hoops(root, glow, [[1.4, 1.1, 0.0]], 0.35)


## Cover Fire, as Wingman's own: from his gun, or from the horse over an ally.
func _cover_in(ev: Dictionary, u, target, root: Node3D, f: int) -> void:
	_cover(ev, u, target, root)
	if target != null:
		_shed(root, f, Vector3(0, 1.0, 0), 3, 0.7, 1.8, 1.4)


func shot_landed(root: Node3D, rec: Dictionary, _u) -> bool:
	SkinKit.painting = null
	var f := _form(rec)
	HandShots.burst(root, AIR if f == 2 else GOLD, 6, 0.55, 0.12, 0.22, 0.4)
	_shed(root, f, Vector3.ZERO, 3, 0.65, 1.8, 1.4)
	return true


# ----------------------------------------------------------- the cloud

## Foil Cloud: fairground bulbs and paper, feathers, or a round of stars.
func foil(zone) -> Node3D:
	SkinKit.painting = null
	var rec := FxCatalog.recipe("wingman:W", "", zone)
	var f := _form(rec)
	var look := Node3D.new()
	zone.add_child(look)
	var life: float = maxf(zone.total, 0.5) + 0.3
	for i in 3:
		var r: float = zone.radius * (0.86 - 0.24 * i)
		var y := 0.75 + 0.55 * i
		match f:
			1:
				BeltFx.ring(look, strip(), Color(PAINTS[i % 2]), Color("FFF0CC"), 16 - 4 * i, r, life, {"size": 0.30, "high_at": y, "rough_r": 0.4, "rough_y": 0.5, "speed": 0.9 + 0.35 * i, "from": 0.25, "open": 0.3, "shut": 0.3, "spin": 4.0, "bob": 0.15, "metal": 0.0, "glow": 0.5})
				_bulbs(look, 9 - 2 * i, r, y, 0.17, life, 0.02)
			2:
				BeltFx.ring(look, Myths.feather(), FEATHER[0], FEATHER[1], 22 - 5 * i, r, life, {"size": 0.50, "high_at": y, "rough_r": 0.45, "rough_y": 0.55, "speed": 1.0 + 0.35 * i, "from": 0.25, "open": 0.3, "shut": 0.3, "spin": 2.2, "bob": 0.22, "metal": 0.0, "glow": 0.7})
			3:
				Heroes.ring_stars(look, star(), 11 - 2 * i, r, y, 0.25, life, (4.5 - i) * (1.0 if i % 2 == 0 else -1.0), 0.22)
				_unshaded(look)
				StrandFx.up(look, StrandFx.hoop(), GOLD, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, y, 0)), 0.0, 0.05]], life, {"taper": 0.0, "strength": 0.6})
	AbilityFx.particles(look, {"tex": "star" if f == 3 else "dot", "col": Color(GOLD[2]), "pos": Vector3(0, 1.1, 0), "sphere": zone.radius * 0.8, "dir": Vector3.UP, "spread": 180.0, "speed": 0.3, "amount": 22, "life": 0.5, "size": 0.14})
	var deck := AbilityFx.ground_decal(look, Vector3.ZERO, rec, zone.radius, Game.team_color(zone.team), "foil")
	AbilityFx.mark_zone(deck, zone.team, null)
	deck.set_shader_parameter("edge_color", Color(GOLD[2]))
	deck.set_shader_parameter("intensity", 0.7)
	look.set_meta(&"deck", deck)
	return look


# ------------------------------------------------------- the small horses

func _escort() -> Escort:
	return Wing.Flier.new()


## The horse of the form he shows when he calls it.
func _jet(u) -> Node3D:
	var f: int = SkinKit.form_shown("wingman", u)
	var e := Wing.Flier.new()
	e.hull = Wing.horse(f)
	e.wing = Wing.horse_wing(f)
	e.hinge = Vector3(0.06, 0.12, 0.06)
	e.size = 0.85
	e.beat = [0.9, 1.5, 1.2][f - 1]
	e.wide = [0.16, 0.55, 0.45][f - 1]
	e.glow = 1.3
	e.ring = AIR if f == 2 else GOLD
	e.ally = u
	e.kit = self
	e.set_meta(&"form", f)
	return e if AbilityFx.spawn_into_world(e, u.global_position + Vector3(0, SKY, 0) - Vector3(sin(u.rotation.y), 0, cos(u.rotation.y)) * 6.0) else null


func trim(e) -> void:
	SkinKit.painting = null
	match int(e.get_meta(&"form")):
		2:
			AbilityFx.particles(e.body(), {"tex": "dot", "col": Color(1, 1, 1, 0.7), "pos": Vector3(0, 0, -0.4), "sphere": 0.2, "amount": 8, "life": 0.6, "speed": 0.2, "spread": 180.0, "size": 0.09, "world": true})
		3:
			AbilityFx.particles(e.body(), {"tex": "star", "col": Color(1.7, 1.35, 0.75), "pos": Vector3(0, 0, -0.4), "sphere": 0.25, "amount": 10, "life": 0.8, "speed": 0.15, "spread": 180.0, "size": 0.12, "world": true})


# ------------------------------------------------------- recall and death

## It has jumped off and gallops up: what it leaves goes with it.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := _form(rec)
	RayFx.light(root, AIR if f == 2 else GOLD, [RayFx.column(Vector3(0, 2.2, 0) * sc, 0.4 * sc, 8.0)], 0.6, {"flow": 14.0, "tip": 0.9, "taper": 0.6}).power = 0.6
	_shed(root, f, Vector3(0, 2.2, 0) * sc, 12, sc, 2.2, 1.6)
	if f == 3:
		var up := Node3D.new()
		root.add_child(up)
		Heroes.picture(up, star(), GOLD, Wing.star_places(Vector3(0, 3.0, 0) * sc, 1.8 * sc), Wing.LINKS, 0.24 * sc, 1.0, 0.12, 0.08)
		_unshaded(up)
		up.create_tween().tween_property(up, "position", Vector3(1.6, 6.5, -1.0) * sc, 1.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	else:
		_hoops(root, AIR if f == 2 else GOLD, [[0.8 * sc, 2.3 * sc, 0.0], [0.6 * sc, 3.1 * sc, 0.08], [0.4 * sc, 3.9 * sc, 0.16]], 0.5)
	return true


## The wing covers them both. When they are gone, the last of it settles.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := _form(rec)
	MomentKit.later(root, 1.0, func() -> void: PuffFx.burst(root, WIND[0], WIND[1], PuffFx.ring(8, 0.5 * sc, 0.5 * sc, 1.0, 0.15), 0.8, 0.25))
	MomentKit.later(root, 1.58, func() -> void: _settle(root, f, sc))
	return true


func _settle(root: Node3D, f: int, sc: float) -> void:
	_hoops(root, AIR if f == 2 else GOLD, [[1.2 * sc, 0.1, 0.0], [0.7 * sc, 0.1, 0.1]], 0.9)
	match f:
		1:
			_bulbs(root, 9, 0.8 * sc, 0.3 * sc, 0.17 * sc, 1.2, 0.04)
			_shed(root, 1, Vector3(0, 0.4, 0) * sc, 8, 0.9 * sc, 1.4, 2.0)
		2:
			Myths.drift(root, Myths.feather(), FEATHER[0], FEATHER[1], 14, Vector3(0, 0.8, 0) * sc, {"size": 0.46 * sc, "out": 1.0, "up": 2.8, "life": 1.6, "gravity": 1.8})
		3:
			var up := Node3D.new()
			root.add_child(up)
			Heroes.picture(up, star(), GOLD, Wing.star_places(Vector3(0, 0.9, 0) * sc, 1.7 * sc), Wing.LINKS, 0.24 * sc, 1.35, 0.4, 0.08)
			_unshaded(up)
			up.create_tween().tween_property(up, "position:y", 1.6 * sc, 1.35).set_ease(Tween.EASE_IN)
