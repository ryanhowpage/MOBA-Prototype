extends FxKit
## Eye Of The Storm's effects: wind drawn as curling lines and rain that falls
## in a ring. A shepherd's white clouds and bells first, then a black storm with
## lightning in it, then clear sky in the middle and an eye that looks down.

const Weather := preload("res://visuals/fx_kits/skins/weather.gd")
const Rock := preload("res://visuals/fx_kits/skins/fire_rock.gd")
## Her clouds by form: shade, lit side, light inside.
const CLOUDS := [["9DB2D6", "FFFFFF", "FFF3C4"], ["2A3046", "8C97B4", "FFE79A"], ["9FBCEC", "FFFFFF", "D8F0FF"]]
## Threads of wind by form: outer glow, body, heart.
const WIND := [["7FA6DE", "E6F3FF", "FFFFFF"], ["56648A", "B4C2DE", "FFFFFF"], ["6EA8F0", "CFE9FF", "FFFFFF"]]
const RAIN := ["8DB2EE", "FFFFFF"]
const SPARK := ["B8860C", "FFE17A", "FFFFF0"]
const SKY := ["5E9CF0", "BFE2FF", "FFFFFF"]
const SUNBEAM := ["C9A23A", "FFF0B8", "FFFFFF"]
## Seconds after death when her body, and the cloud over it, are gone.
const BODY_OUT := 1.72


func _init() -> void:
	shader = preload("res://visuals/fx_kits/skins/gyre_eye_of_the_storm.gdshader")
	grounds = ["low_pressure", "squall_line", "storm_wall", "calm_eye", "red_spot"]


static func _f(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


## Wind winding up around `r`, `tall` high, with curls riding round it.
func _twist(root: Node3D, f: int, r: float, tall: float, life: float, count := 3, top := 1.15) -> void:
	var lines := []
	for i in count + f:
		lines.append([Transform3D(Basis(Vector3.UP, TAU * i / (count + f)) * Basis.from_scale(Vector3(r, tall * (0.75 + 0.35 * RiseFx.odd(i + count)), r)), Vector3(0, 0.08, 0)), 0.05 * i, 0.2])
	StrandFx.up(root, StrandFx.helix(0.8, top), WIND[f], lines, life, {"spin": -7.0, "swell": Vector2(0.75, 1.1), "wisp": 0.6, "climb": 0.25})
	Weather.curls(root, count, r * 1.1, tall * 0.8, 1.1 * r + 0.25, life * 1.1, WIND[f], {"spin": -3.0})


## Lightning inside the storm of her second form; bells in the first, and a
## glimpse of clear sky in the third.
func _mark(root: Node3D, f: int, r: float, tall: float, life: float) -> void:
	match f:
		0:
			Rock.bells(root, 3, r, tall, 0.2, life, 0.9)
		1:
			var bolts := []
			for i in 4:
				var a := TAU * i / 4.0 + 0.5
				bolts.append([Vector3(cos(a) * r, tall, sin(a) * r), Vector3(cos(a + 0.7) * r, 0.05, sin(a + 0.7) * r), 0.45, 0.07 * i])
			ArcFx.strike(root, SPARK, bolts, life * 0.7, 0.35, {"power": 1.2})
		2:
			var light := RayFx.light(root, SKY, [RayFx.column(Vector3(0, 0, -0.2), r * 1.3, 8.0)], life, {"flow": 3.0, "floor": r * 0.8, "foot": 0.4})
			light.power = 0.5


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _f(rec)
	match rec.ground:
		"squall_line":
			_twist(root, f, 0.75 * sc, 1.3 * sc, 0.55)
			Weather.herd(root, 4 + f, 0.6 * sc, 0.5 * sc, 0.7 * sc, 0.6, CLOUDS[f], {"out": 1.6, "storm": 1.2 * (f % 2), "go": 0.3, "come": 0.08})
		"storm_wall", "red_spot":
			_twist(root, f, 0.7 * sc, 2.1 * sc, 0.8, 4, 1.5)
			Weather.herd(root, 5 + f, 0.6 * sc, 0.7 * sc, 0.85 * sc, 0.8, CLOUDS[f], {"out": 2.2, "storm": 1.4 * (f % 2), "come": 0.08})
			_mark(root, f, 0.85 * sc, 1.9 * sc, 0.75)
		"calm_eye":
			_twist(root, f, 0.85 * sc, 1.9 * sc, 0.7, 4, 0.7)
			Weather.rain(root, 0.7 * sc, 1.05 * sc, 40, 0.8, RAIN)
		_:
			_twist(root, f, 0.7 * sc, 1.1 * sc, 0.6)


## Pressure Front catches a dasher: a whirl drags at their feet and it rains on
## them alone.
func struck(_ev: Dictionary, _u, target, root: Node3D, rec: Dictionary) -> bool:
	var f := _f(rec)
	var sc: float = AbilityFx._scale(target)
	_twist(root, f, 0.9 * sc, 1.0 * sc, 0.9, 3, 0.8)
	Weather.cloud(root, Vector3(0, 2.5 * sc, -0.1), 1.05 * sc, 1.0, CLOUDS[f], {"storm": 1.5 * (f % 2), "seed": 2.0, "come": 0.12})
	Weather.rain(root, 0.0, 0.45 * sc, 26, 1.0, RAIN, {"tall": 2.3 * sc, "rate": 3.0})
	return true


## Squall: her clouds are driven down the cone with curling wind ahead of them.
func cone(strike, root: Node3D, rec: Dictionary) -> bool:
	var f := _f(rec)
	var far: float = strike.length
	var half := deg_to_rad(float(strike.angle) * 0.5)
	var arcs := []
	for i in 6:
		var odd := RiseFx.odd(i * 3 + 1)
		var size := far * (0.97 - 0.05 * (i % 3))
		arcs.append([Transform3D(Basis(Vector3.UP, half * 0.5 * (odd - 0.5)) * Basis.from_scale(Vector3(size, 1, size)), Vector3(0, 0.2 + 0.24 * i, 0)), 0.035 * i, 0.3])
	StrandFx.up(root, StrandFx.arc(half * 1.7), WIND[f], arcs, 0.62, {"swell": Vector2(0.12, 1.0), "wisp": 0.5})
	# Gusts that run out and curl over at the end.
	var gusts := []
	for i in 7:
		var a := half * 0.85 * (i / 3.0 - 1.0)
		var s := far * (0.42 + 0.14 * RiseFx.odd(i * 5))
		gusts.append([Transform3D(Basis(Vector3.UP, a - PI / 2.0) * Basis.from_scale(Vector3(s, s * 0.8, s)), Vector3(sin(a), 0, cos(a)) * far * (0.42 + 0.18 * RiseFx.odd(i * 3)) + Vector3(0, 0.45 + 0.7 * RiseFx.odd(i + 5), 0)), 0.03 + 0.03 * i, 0.2])
	StrandFx.up(root, Weather.curl(), WIND[f], gusts, 0.62, {"draw_time": 0.26, "taper": 0.3})
	# The clouds themselves: a flock of them, thrown hard and slowing down.
	for i in 6 + 2 * f:
		var odd := RiseFx.odd(i * 7 + 2)
		var a := half * 0.8 * (2.0 * (i + 0.5) / (6 + 2 * f) - 1.0)
		var way := Vector3(sin(a), 0, cos(a))
		var c := Weather.cloud(root, way * 0.8 + Vector3(0, 0.55, 0), 1.15 + 0.35 * odd, 0.75, CLOUDS[f], {"seed": float(i), "storm": 1.6 * (f % 2), "come": 0.06, "grow": 1.35, "wait": 0.02 * (i % 3)})
		c.create_tween().tween_property(c, "position", way * far * (0.66 + 0.26 * odd) + Vector3(0, 0.7, 0), 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	if f == 1:
		var bolts := []
		for i in 5:
			var a := half * 0.8 * (i / 2.0 - 1.0)
			var at := Vector3(sin(a), 0, cos(a)) * far * (0.6 + 0.12 * (i % 2))
			bolts.append([at + Vector3(0, 1.2, 0), at + Vector3(0.2, 0.05, 0.3), 0.5, 0.2 + 0.05 * i])
		ArcFx.strike(root, SPARK, bolts, 0.35, 0.2, {"power": 1.3})
	elif f == 2:
		var rays := []
		for i in 5:
			var a := half * 0.8 * (i / 2.0 - 1.0)
			rays.append([Vector3(0, 0.5, 0.4), Vector3(sin(a), 0, cos(a)) * far * 0.9, 0.7, 0.03 * absi(i - 2)])
		RayFx.light(root, SKY, rays, 0.5, {"flow": 8.0, "foot": 0.3, "tip": 0.3, "boil": 0.4})
	else:
		Rock.bells(root, 3, 0.9, 1.1, 0.2, 0.6, 1.2)
	return true


## Storm Wall and Great Red Spot (abilities/ally_storm.gd): a wall of wind and
## a ring of rain round whoever she guards, dry in the middle.
func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if not thing is AllyStorm:
		return false
	var f := _f(rec)
	# Her own floor and gusts, not Gyre's.
	thing.own_gusts = true
	thing._mat.set_shader_parameter("color", rec.color)
	thing._mat.set_shader_parameter("form", f + 1)
	var r: float = thing.radius
	var last: float = thing.duration
	var spot: bool = thing.push_every > 0.0
	var tall := 2.3 if spot else 1.8
	var c: Array = CLOUDS[f]
	VeilFx.raise(root, [c[0], c[1], WIND[f][2]], r * 0.93, tall, last, {"spin": 2.2, "climb": 1.0, "cover": [0.42, 0.72, 0.34][f], "thick": [0.6, 0.9, 0.5][f], "flare": 0.08})
	Weather.rain(root, r * 0.74, r * 0.97, 150 if spot else 90, last, RAIN, {"tall": 2.6, "rate": 2.2})
	var lines := []
	var count := 8 if spot else 6
	for i in count:
		var odd := RiseFx.odd(i * 3 + count)
		var size := r * (0.88 + 0.12 * odd)
		lines.append([Transform3D(Basis(Vector3.UP, TAU * (i + odd) / count) * Basis.from_scale(Vector3(size, 1, size)), Vector3(0, 0.2 + 1.5 * RiseFx.odd(i * 7), 0)), 0.0, 0.18])
	StrandFx.up(root, StrandFx.arc(1.3), WIND[f], lines, last, {"spin": -3.6, "wisp": 0.5})
	Weather.curls(root, 5, r * 0.96, 1.6, 1.5, last, WIND[f], {"spin": -2.4})
	# Her flock runs round on top of the wall.
	var ride := AbilityFx.Spin.new()
	ride.rate = -1.5
	root.add_child(ride)
	for i in 5 if not spot else 7:
		var a := TAU * i / (5.0 if not spot else 7.0)
		Weather.cloud(ride, Vector3(cos(a) * r * 0.95, 0.9 + 0.6 * RiseFx.odd(i * 3), sin(a) * r * 0.95), 1.25 if spot else 1.05, last, CLOUDS[f], {"seed": float(i), "solid": 0.85, "storm": 1.4 * (f % 2), "go": 0.5})
	if f == 1:
		PilotFx.beat(root, 0.55, last - 0.3, 0.6, func(at: Node3D, n: int) -> void:
			var a := n * 2.39996
			var foot := Vector3(cos(a), 0, sin(a)) * r * 0.9
			ArcFx.strike(at, SPARK, [[foot + Vector3(0, 1.9, 0), foot + Vector3(0.2, 0.05, 0.1), 0.55, 0.0]], 0.3, 0.2, {"power": 1.3}), 0.3)
	elif f == 2:
		# Clear sky over the middle: a soft fall of light, and the eye's ring.
		var up := Vector3(0, 4.6, -r * 0.3)
		var light := RayFx.light(root, SUNBEAM if spot else SKY, [[up, -up + Vector3(0, 0.05, 0), r * 0.85, 0.0]], last, {"flow": 1.2, "foot": 0.1, "tip": 0.9, "taper": 0.1})
		light.power = 0.4
		StrandFx.up(root, StrandFx.hoop(), SKY, [[Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.62), Vector3(0, 0.14, 0)), 0.0, 0.16]], last, {"taper": 0.0, "beads": 6.0, "bead_speed": 0.4, "spin": 0.5})
	else:
		Rock.bells(root, 4, r * 0.8, 1.5, 0.22, minf(last, 1.6), 0.8)
	if spot:
		# Every push throws a gust of wind and rain out to the rim.
		PilotFx.beat(root, thing.push_every, last - 0.1, 0.8, func(at: Node3D, _n: int) -> void:
			StrandFx.up(at, StrandFx.hoop(), WIND[f], [[Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.95), Vector3(0, 0.5, 0)), 0.0, 0.42], [Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.9), Vector3(0, 0.9, 0)), 0.05, 0.28]], 0.55, {"swell": Vector2(0.25, 1.0), "taper": 0.0, "wisp": 0.4})
			Weather.herd(at, 6, r * 0.3, 0.6, 0.9, 0.6, CLOUDS[f], {"out": r * 0.95, "come": 0.06, "go": 0.3}), thing.push_every)
	return true


## Eye Of The Storm: the wind folds around them both, rain falls all round, and
## not a drop inside.
func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	var f := _f(rec)
	VeilFx.raise(root, [CLOUDS[f][0], CLOUDS[f][1], WIND[f][2]], 0.95 * sc, 1.7 * sc, 1.1, {"spin": 5.0, "climb": 1.6, "cover": [0.3, 0.5, 0.25][f], "thick": 0.55, "flare": -0.25})
	_twist(root, f, 0.95 * sc, 1.9 * sc, 1.0, 4, 0.45)
	Weather.rain(root, 0.95 * sc, 1.3 * sc, 60, 1.2, RAIN, {"tall": 2.5 * sc})
	_mark(root, f, 0.9 * sc, 1.8 * sc, 1.0)
	return true


## She rides the wind, her flock running behind her.
func dash(u, rec: Dictionary) -> bool:
	var f := _f(rec)
	var ride := PilotFx.dash(u, 0.8, 1.0)
	if ride == null:
		return true
	Weather.curls(ride, 3, 0.55, 0.6, 1.4, 1.6, WIND[f], {"spin": -6.0})
	PilotFx.path(ride, 0.8, func(root: Node3D, way: Vector3, n: int) -> void:
		var line := PilotFx.aimed(root, way)
		var rows := []
		for i in 3:
			rows.append([Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis.from_scale(Vector3(1.5, 0.9, 1.5)), Vector3((i - 1) * 0.42, 0.45 + 0.55 * RiseFx.odd(n * 3 + i), 0)), 0.02 * i, 0.15])
		StrandFx.up(line, Weather.curl(), WIND[f], rows, 0.5, {"draw_time": 0.2})
		Weather.cloud(root, Vector3(0.35 * (1 - 2 * (n % 2)), 0.4, 0), 0.75, 0.65, CLOUDS[f], {"seed": float(n), "storm": 1.4 * (f % 2), "come": 0.06, "drift": Vector3(0, 0.3, 0)})
		if n % 2 == 0:
			Weather.rain(root, 0.0, 0.5, 10, 0.6, RAIN, {"tall": 0.9}), 1.0)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var f := _f(rec)
	Weather.curls(root, 3, 0.6 * sc, 0.4 * sc, 0.8 * sc, 0.45, WIND[f], {"spin": -5.0})
	if f == 1:
		ArcFx.strike(root, SPARK, [[Vector3(0, 1.4, 0) * sc, Vector3(0.1, -0.9, 0.1) * sc, 0.5, 0.0]], 0.25, 0.1, {"power": 1.3})


# ----------------------------------------------------------- basic attack

## One small cloud off her palm, bowling along with a curl of wind behind it.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var f := _f(rec)
	Weather.cloud(node, Vector3(0, 0, 0.06), 0.52, HandShots.FLIGHT, CLOUDS[f], {"seed": 1.0 + f, "come": 0.05, "storm": 2.0 * (f % 2)})
	var spin := HandShots.spinner(node, 9.0)
	StrandFx.up(spin, StrandFx.helix(2.2, 0.15), WIND[f], [[Transform3D(HandShots.BACK * Basis.from_scale(Vector3(0.24, 0.95, 0.24)), Vector3(0, 0, 0.1)), 0.0, 0.07],
		[Transform3D(HandShots.BACK * Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.24, 0.8, 0.24)), Vector3(0, 0, 0.1)), 0.0, 0.07]], HandShots.FLIGHT, {"taper": 0.3, "wisp": 0.3})
	if f == 1:
		ArcFx.strike(node, SPARK, [[Vector3(0, 0, 0.1), Vector3(0.1, -0.1, -0.7), 0.24, 0.0]], HandShots.FLIGHT, 0.4)
	elif f == 2:
		HandShots.streak(node, SKY, 0.9, 0.24, Vector3(0, 0, 0.1))


func loose(at: Node3D, rec: Dictionary, _u) -> void:
	var f := _f(rec)
	HandShots.hoop(at, WIND[f], 0.36, 0.28)
	HandShots.hoop(at, WIND[f], 0.24, 0.28, 0.32, 0.1, 0.05)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	var f := _f(rec)
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		Weather.cloud(root, Vector3.ZERO, 0.42, 0.4, CLOUDS[f], {"seed": float(i), "come": 0.04, "go": 0.25, "drift": Vector3(cos(a), 0.7, sin(a)) * 1.3})
	Weather.curls(root, 2, 0.25, 0.2, 0.6, 0.4, WIND[f], {"spin": -8.0})
	if f == 1:
		ArcFx.strike(root, SPARK, [[Vector3(0, 0.9, 0), Vector3(0.05, -0.9, 0), 0.4, 0.0]], 0.2, 0.0)


# ---------------------------------------------------------- leaving, dying

## The eye has opened over her and she has risen into clear sky (the model's own
## recall). The ring of cloud opens wider and lets the light down on the spot.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	RayFx.light(root, SUNBEAM, [RayFx.column(Vector3(0, 0, -0.1), 1.5 * sc, 9.0)], 1.2, {"flow": 1.5, "floor": 1.0 * sc, "foot": 0.5})
	Weather.herd(root, 8, 1.0 * sc, 2.3 * sc, 0.8 * sc, 1.3, CLOUDS[0 if f == 0 else 2], {"out": 0.7, "go": 0.7})
	StrandFx.up(root, StrandFx.hoop(), SKY, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.5 * sc), Vector3(0, 0.12, 0)), 0.0, 0.2]], 1.1, {"swell": Vector2(0.4, 1.0), "taper": 0.0})
	return true


## The wind drops as she sits, and the model's own small cloud comes to rest
## over her at 1.39 s: here is its rain. When she is gone the cloud stays for a
## moment, rains itself out and lifts away.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	Weather.curls(root, 4, 0.8 * sc, 0.7 * sc, 1.0 * sc, 0.6, WIND[f], {"spin": -1.0})
	Weather.rain(root, 0.0, 0.36 * sc, 34, 1.25, RAIN, {"tall": 0.95 * sc, "rate": 2.2, "delay": 1.3})
	MomentKit.later(root, BODY_OUT, func() -> void:
		Weather.cloud(root, Vector3(0, 1.04, 0) * sc, 1.0 * sc, 0.95, ["6F7F9E", "DCE4F0", "FFFFFF"], {"seed": 2.0, "come": 0.05, "go": 0.5, "drift": Vector3(0, 0.35, 0) * sc}))
	return true
