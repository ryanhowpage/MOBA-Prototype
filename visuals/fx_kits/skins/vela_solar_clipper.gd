extends "res://visuals/fx_kits/vela.gd"
## Solar Clipper's effects (Vela), which grow with her: one patched sail and a
## splash of light, then beaten gold canvas and long pennants, then the sunrise
## itself. Presentation only.

const Water := preload("res://visuals/fx_kits/skins/deep_water.gd")
const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
## The water of light she sails on: [deep, lit, crest], by form.
const LIGHT := [["C88A2A", "FFE09A", "FFFFFF"], ["D8860E", "FFC848", "FFFBE6"], ["E89A3C", "FFD27A", "FFF6E4"]]
const FLAG := [["F2E4C0", "5C9CC8"], ["F0B030", "FFF2C4"], ["FFD87A", "D070D8"]]


static func _sea(f: int) -> Array:
	return LIGHT[f].map(func(c: String) -> Color: return Color(c))


## A bow wave of light: two crests that peel off to both sides of `turn`.
static func bow_wave(root: Node3D, f: int, turn: float, size: float, life: float, delay := 0.0) -> void:
	var on := Node3D.new()
	on.rotation.y = turn
	root.add_child(on)
	for s: float in [-1.0, 1.0]:
		for i in 1 + f:
			var w := Sea.curl(on, _sea(f), 0.01, 0.01)
			w.life = life + delay + 0.06 * i
			w.position = Vector3(0.35 * s, 0, 0.75 - 0.55 * i) * size
			w.rotation.y = (0.95 + 0.25 * i) * s
			var tw := w.create_tween()
			tw.tween_interval(maxf(delay + 0.06 * i, 0.001))
			tw.tween_property(w, "scale", Vector3(1.0, 0.55, 0.52) * size * (1.0 - 0.15 * i), life * 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(w, "position", Vector3(1.0 * s, 0, 0.45 - 0.7 * i) * size, life * 0.95).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(w, "scale", Vector3(1.1, 0.02, 0.4) * size, life * 0.35).set_delay(life * 0.6)


## Pennants that stream out round her, `size` long.
static func pennants(root: Node3D, f: int, count: int, r: float, y: float, size: float, life: float, laps := 0.5) -> void:
	PropFx.play(root, Water.pennant(FLAG[f][0], FLAG[f][1]), count, life, r + size * 2.0, func(i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t - 0.03 * i, life - 0.03 * i, 0.2, 0.25)
		if k <= 0.0:
			return PropFx.GONE
		var a := TAU * i / count + TAU * laps * t
		var at := Vector3(sin(a) * r, y + 0.18 * sin(t * 5.0 + i * 2.1), cos(a) * r)
		return Transform3D(Basis(Vector3.UP, a + PI * 0.5) * Basis(Vector3.BACK, 0.3 * sin(t * 8.0 + i)) * Basis.from_scale(Vector3(1.0, 1.0, k) * size), at))


## Her sails, set behind her and to both sides, facing the way she goes.
static func set_sail(root: Node3D, f: int, turn: float, size: float, life: float) -> void:
	var back := Basis(Vector3.UP, turn)
	var places := []
	for i in 1 + f:
		for s: float in ([0.0] if f == 0 else [-1.0, 1.0]):
			places.append([back * Vector3(s * (0.55 + 0.35 * i) * size, 0.35 * size * i, (-0.45 - 0.2 * i) * size) + Vector3(0, 0.35, 0), turn + 0.25 * s, 0.05 * i])
	# The one nearest the camera is small, so that nobody is lost behind it.
	var far := places.filter(func(p: Array) -> bool: return p[0].z < 0.3)
	var near := places.filter(func(p: Array) -> bool: return p[0].z >= 0.3)
	Water.hoist(root, f, far, size * (1.0 - 0.12 * f), life)
	if not near.is_empty():
		Water.hoist(root, f, near, size * 0.4, life)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := Water.form(rec)
	var col: Color = _sea(f)[1]
	match rec.ground:
		"heading", "zigzag":
			_wind(root, col, 0.6 * sc, 1.3 * sc, 0.5, 1.1)
			Sea.splash(root, _sea(f), Vector3(0, 0.2, 0), (0.5 + 0.12 * f) * sc, 8 + 3 * f)
		"two_sails":
			_wind(root, col, 1.0 * sc, 1.9 * sc, 0.8, 1.6)
			pennants(root, f, 3 + f, 0.95 * sc, 1.2 * sc, 0.9 * sc, 0.9)
		"sun_rays":
			_wind(root, col, 0.95 * sc, 2.0 * sc, 0.9, 1.8)
			pennants(root, f, 4 + 2 * f, 1.1 * sc, 1.4 * sc, 1.2 * sc, 1.2)
			Water.hoops(root, LIGHT[f], [[1.6 * sc, 0.1, 0.0, 0.24], [1.2 * sc, 0.1, 0.1, 0.18]], 0.8)
		"compass_rose":
			set_sail(root, f, 0.0, 1.2 * sc, 0.8)
			_wind(root, col, 0.75 * sc, 1.5 * sc, 0.7, 1.3)
		"small_sun":
			_wind(root, col, 0.65 * sc, 1.3 * sc, 0.5, 1.0)
			_burst_rays(root, Vector3(0, 1.1 * sc, -0.2), (1.1 + 0.15 * f) * sc, col, 8 + 2 * f, 0.45)
		_:
			_wind(root, col, 0.7 * sc, 1.2 * sc, 0.6, 1.2)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	var f := Water.form(rec)
	var d := AbilityFx.aim_dir(ev, u)
	var sc := AbilityFx._scale(u)
	var turn := atan2(d.x, d.z)
	var col: Color = _sea(f)[1]
	match rec.ground:
		"heading":
			set_sail(root, f, turn, 1.0 * sc, 0.55)
			bow_wave(root, f, turn, 0.8 * sc, 0.6)
			var far := minf(float(ev.get("rng", 12.0)), 6.5)
			var lie := Basis(Quaternion(Vector3.UP, d))
			var path := []
			for i in 3 + f:
				path.append([Transform3D(lie * Basis(Vector3.UP, TAU * i / (3.0 + f)) * Basis.from_scale(Vector3(0.16 + 0.07 * i, far * (1.0 - 0.11 * i), 0.16 + 0.07 * i)), Vector3(0, 1.0, 0) + d * 0.9), 0.02 * i, 0.24])
			StrandFx.up(root, StrandFx.helix(1.6, 2.4), LIGHT[f], path, 0.55, {"draw_time": 0.2, "wisp": 0.85, "spin": 9.0})
		"two_sails":
			set_sail(root, f, turn, 1.6 * sc, 1.0)
			bow_wave(root, f, turn, 1.3 * sc, 0.8)
			_scraps(root, col, sc, 10 + 5 * f)
			var gust := []
			for i in 3:
				gust.append([Transform3D(Basis(Vector3.UP, turn + PI) * Basis.from_scale(Vector3.ONE * (0.8 + 0.5 * i) * sc), Vector3(0, 0.25 + 0.4 * i, 0)), 0.05 * i, 0.26])
			StrandFx.up(root, StrandFx.arc(2.2), LIGHT[f], gust, 0.7, {"swell": Vector2(0.5, 1.5), "wisp": 0.5})
		"zigzag":
			var wake := Wash.new()
			wake.rider = u
			wake.form = f
			AbilityFx.spawn_into_world(wake, u.global_position)
			var ride := AbilityFx.attach_root(u, 0.8)
			if ride != null:
				ride.global_basis = Basis.IDENTITY
				set_sail(ride, f, turn, 1.1 * sc, 0.65)
		"sun_rays":
			_rise(root, f, turn, sc)
			var secs := float(ev.get("dur", 6.0))
			var ride := AbilityFx.attach_root(u, secs + 0.5)
			if ride != null:
				var shine := Shine.new()
				shine.rider = u
				shine.left = secs
				ride.add_child(shine)


## Solar Sail: the sun comes up behind her on a sea of light.
func _rise(root: Node3D, f: int, turn: float, sc: float) -> void:
	var at := Vector3(0, 1.6 * sc, -1.0)
	var col: Color = _sea(f)[1]
	var sun := AbilityFx.sprite(Color(col, 0.65), (1.7 + 0.25 * f) * sc, "dot", at)
	root.add_child(sun)
	sun.scale = Vector3.ONE * 0.2
	var tw := sun.create_tween()
	tw.tween_property(sun, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(sun.material_override, "albedo_color:a", 0.0, 0.8).set_ease(Tween.EASE_IN)
	_burst_rays(root, at, (1.9 + 0.3 * f) * sc, col, 12 + 4 * f, 0.95)
	set_sail(root, f, turn, 1.8 * sc, 1.2)
	bow_wave(root, f, turn, 1.6 * sc, 0.95)
	Sea.pool(root, _sea(f), (1.7 + 0.2 * f) * sc, 1.2, {"thick": 0.4, "spread": 0.3})
	_scraps(root, col, sc, 12 + 6 * f)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "heading":
		return
	SkinKit.painting = null
	var f := Water.form(rec)
	_burst_rays(root, Vector3.ZERO, (0.85 + 0.12 * f) * sc, _sea(f)[1], 8 + 2 * f, 0.35)
	Sea.splash(root, _sea(f), Vector3.ZERO, (0.6 + 0.15 * f) * sc, 10 + 4 * f)


## Her ship has sailed out with the light (her own recall): its wake closes.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Water.form(rec)
	bow_wave(root, f, 0.0, 1.0 * sc, 0.9)
	Water.hoops(root, LIGHT[f], [[1.3 * sc, 0.08, 0.0, 0.2], [0.9 * sc, 0.08, 0.18, 0.14]], 1.0, Vector2(0.2, 1.2))
	AbilityFx.particles(root, {"tex": "spark", "col": _sea(f)[1], "ring": [0.1, 0.9 * sc], "pos": Vector3(0, 0.6, 0) * sc, "amount": 18 + 8 * f, "life": 1.3, "speed": 1.6, "dir": Vector3.UP, "spread": 15.0, "size": 0.12, "once": true})
	return true


## The gray sail is down over her at 1.23 s (her own death): the light under it
## is pressed out along the floor, and the last gold rises when she is gone.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Water.form(rec)
	var gold: Color = _sea(f)[1]
	MomentKit.later(root, 1.2, func() -> void:
		Water.hoops(root, LIGHT[f], [[1.5 * sc, 0.08, 0.0, 0.18]], 0.6, Vector2(0.5, 1.1))
		AbilityFx.particles(root, {"tex": "smoke", "col": Color("C8C0AC", 0.5), "add": false, "ring": [0.8 * sc, 1.0 * sc], "pos": Vector3(0, 0.1, 0), "amount": 10, "life": 0.7, "speed": 0.9, "dir": Vector3.UP, "spread": 70.0, "size": 0.3, "grow": 1.8, "once": true}))
	MomentKit.later(root, 1.56, func() -> void:
		Water.hoops(root, LIGHT[f], [[0.9 * sc, 0.08, 0.0, 0.16]], 1.0, Vector2(1.0, 0.2))
		_scraps(root, Color("C8C0AC"), sc, 8 + 4 * f)
		AbilityFx.particles(root, {"tex": "spark", "col": gold, "ring": [0.2, 0.8 * sc], "pos": Vector3(0, 0.1, 0), "amount": 12 + 5 * f, "life": 1.2, "speed": 1.0, "dir": Vector3.UP, "spread": 12.0, "size": 0.1, "once": true}))
	return true


## Tack's wake: a bow wave of light along the path she really took. It stops
## where the viewer can't see her.
class Wash extends Node3D:
	const STEP := 0.8
	var rider: Node3D
	var form := 0
	var _last := Vector3.INF
	var _dash_watch := AbilityFx.DashWatch.new()
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if not AbilityFx._ok(rider) or _t > 1.2 or (_dash_watch.over(rider, _t)):
			queue_free()
			return
		var here := Vector3(rider.global_position.x, 0, rider.global_position.z)
		if _last == Vector3.INF:
			_last = here
		var way := here - _last
		if way.length() < STEP:
			return
		var from := _last
		_last = here
		if not AbilityFx.viewer_sees(rider):
			return
		var root := AbilityFx.spawn_root(from, 0.9)
		if root == null:
			return
		var turn := atan2(way.x, way.z)
		load("res://visuals/fx_kits/skins/vela_solar_clipper.gd").bow_wave(root, mini(form, 1), turn, 0.7, 0.55)
		var side := way.normalized().cross(Vector3.UP)
		var lie := Basis(Quaternion(Vector3.UP, way.normalized()))
		var out := []
		for i in 3 + form:
			var at := side * (0.5 * RiseFx.odd(i * 5) - 0.25) + Vector3(0, 0.25 + 0.3 * i, 0)
			out.append([Transform3D(lie * Basis.from_scale(Vector3(1, way.length() * 2.0, 1)), at - way * 0.5), 0.02 * i, 0.26])
		StrandFx.up(root, StrandFx.line(), LIGHT[form], out, 0.6, {"wriggle": 0.14, "wriggle_size": 1.0, "wisp": 0.5})
