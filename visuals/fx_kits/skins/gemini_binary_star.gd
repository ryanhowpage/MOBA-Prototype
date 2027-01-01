extends "res://visuals/fx_kits/skins/gemini_duo.gd"
## Binary Star (Gemini): two small stars that are always circling each other.
## Embers at first, then suns with a stream between them, then a bright pair
## with arcs, a thin ring and planets of their own.

const GOLD_STAR := ["A85A0C", "FFC24A", "FFF7DC"]
const VIOLET_STAR := ["7A48A8", "DDB0FF", "FFFFFF"]
const EMBER := ["7A3A0C", "F0A038", "FFE2A0"]
const EMBER_V := ["5A3478", "BE8CE8", "F2DCFF"]
const ASH := [Color("3A343E"), Color("B8AEBC")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/gemini_binary_star.gdshader")


func _light(far: bool) -> Array:
	if _f == 1:
		return EMBER_V if far else EMBER
	return VIOLET_STAR if far else GOLD_STAR


## A little sun one unit across, bright all over with darker grains.
static func star(far: bool, ember := false) -> ArrayMesh:
	return PropFx.made("binary_star_%s_%s" % [far, ember], func(st: SurfaceTool) -> void:
		var hot := PropFx.paint("F6E6FF" if far else "FFF1BE", 1.0)
		var skin := PropFx.paint("CB92F6" if far else "FFB53A", 0.9)
		if ember:
			hot = PropFx.paint("C894F0" if far else "F2A43C", 0.8)
			skin = PropFx.paint("4A3458" if far else "5A3420", 0.15)
		for i in 16:
			for j in 9:
				for c: Array in [[0, 0], [1, 1], [0, 1], [0, 0], [1, 0], [1, 1]]:
					var a: float = TAU * (i + c[0]) / 16.0
					var b: float = PI * (j + c[1]) / 9.0
					var p := Vector3(cos(a) * sin(b), cos(b), sin(a) * sin(b))
					var grain := sin(p.x * 7.0 + 2.0 * sin(p.y * 6.0)) * sin(p.z * 8.0 + p.y * 5.0)
					st.set_color(skin.lerp(hot, smoothstep(-0.25, 0.35, grain)))
					st.set_normal(p)
					st.add_vertex(p * 0.5))


static func planet() -> ArrayMesh:
	return PropFx.made("binary_planet", func(st: SurfaceTool) -> void:
		PropFx.lathe(st, [[0.0, -0.5, PropFx.paint("8A6A9C", 0.1)], [0.36, -0.34, PropFx.paint("C9A6D8", 0.1)], [0.5, 0.0, PropFx.paint("8A6A9C", 0.1)], [0.36, 0.34, PropFx.paint("E8D2F0", 0.15)], [0.0, 0.5, PropFx.paint("E8D2F0", 0.15)]], 12))


## The pair at once, for `life` seconds: `place` gives where a star is, as
## place(far, t in seconds). Each has its halo.
func _pair(root: Node3D, life: float, size: float, place: Callable, only := []) -> void:
	for far: bool in ([false, true] if only.is_empty() else only):
		var cols := _light(far)
		var ember := _f == 1
		# A tight halo rides on each star, made of the same light.
		var halo := AbilityFx.sprite(Color(cols[1]), size * (1.9 + 0.2 * _f), "dot", Vector3.ZERO)
		root.add_child(halo)
		var glow: StandardMaterial3D = halo.material_override
		var tune := halo.create_tween()
		tune.tween_method(func(t: float) -> void:
			var k := clampf(PropFx.pop(t, life, 0.1, 0.14), 0.0, 1.0)
			halo.position = place.call(far, t)
			glow.albedo_color.a = (0.45 if ember else 0.6) * k, 0.0, life, life)
		tune.tween_callback(halo.queue_free)
		PropFx.play(root, star(far, ember), 1, life, 6.0, func(_i: int, t: float) -> Transform3D:
			var k := maxf(PropFx.pop(t, life, 0.1, 0.14), 0.01)
			return Transform3D(Basis(Vector3.UP, t * 3.0) * Basis.from_scale(Vector3.ONE * size * k), place.call(far, t)), {"glow": 1.9, "rough": 1.0})


## The path a star of _pair() takes, drawn as a ribbon of its light.
func _wake(root: Node3D, place: Callable, secs: float, width: float, fade := 0.24, only := []) -> void:
	for far: bool in ([false, true] if only.is_empty() else only):
		var path := []
		for i in 33:
			path.append(place.call(far, secs * i / 32.0))
		RibbonFx.strands(root, _light(far), [path], width, secs, 0.05, fade)


## Loops of light that stand up off a surface like a sun's, in a ring.
func _arcs(root: Node3D, far: bool, count: int, r: float, tall: float, life: float, y := 0.1, delay := 0.0) -> void:
	var out := []
	for i in count:
		var a := TAU * (i + 0.3) / count
		out.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.25) * Basis.from_scale(Vector3(tall * 0.55, 1, tall)), Vector3(sin(a) * r, y, cos(a) * r)), delay + 0.03 * i, 0.07 + 0.02 * _f])
	StrandFx.up(root, StrandFx.hoop(), _light(far), out, life, {"swell": Vector2(0.2, 1.0), "taper": 0.0, "beads": 3.0, "bead_speed": 2.0})


## A four-pointed spark in one star's light, one unit across.
static func spark(far: bool, ember := false) -> ArrayMesh:
	return PropFx.made("binary_spark_%s_%s" % [far, ember], func(st: SurfaceTool) -> void:
		var tip := PropFx.paint("B07AE0" if far else "F2A02C", 0.6 if ember else 0.9)
		var mid := PropFx.paint("F8ECFF" if far else "FFF3C8", 0.7 if ember else 1.0)
		for i in 8:
			var a := TAU * i / 8.0
			var b := TAU * (i + 1) / 8.0
			var p := Vector3(cos(a), sin(a), 0) * (0.5 if i % 2 == 0 else 0.13)
			var q := Vector3(cos(b), sin(b), 0) * (0.13 if i % 2 == 0 else 0.5)
			for z in [0.1, -0.1]:
				var c := Vector3(0, 0, z)
				for v: Array in ([[p, tip], [c, mid], [q, tip]] if z > 0.0 else [[p, tip], [q, tip], [c, mid]]):
					st.set_color(v[1])
					st.set_normal((v[0] + c * 3.0).normalized())
					st.add_vertex(v[0]))


func _points(root: Node3D, far: bool, count: int, at: Vector3, out: float, up: float, size := 0.17, life := 0.7, aim := Vector3.ZERO) -> void:
	PropFx.play(root, spark(far, _f == 1), count, life, out + up + at.length() + 1.0, func(i: int, t: float) -> Transform3D:
		var x := PropFx.thrown(i, count, t, at, out, up, size * 1.35, life)
		if far:
			# Between the gold ones, not on top of them.
			x.origin = at + (x.origin - at).rotated(Vector3.UP, PI / count + 0.2) * Vector3(1.2, 0.9, 1.2)
		x.origin += aim * t * out * (0.5 + 0.5 * RiseFx.odd(i * 5))
		return x, {"glow": 1.9, "rough": 1.0})


func _start(root: Node3D, sc: float) -> void:
	if _f == 1:
		PuffFx.burst(root, ASH[0], ASH[1], PuffFx.ring(5, 0.4 * sc, 0.4 * sc, 1.4, 0.3), 0.45, 0.25)
	else:
		_arcs(root, false, 2 + _f, 0.55 * sc, 0.45 * sc, 0.4)


## Violet-white points out of the launcher, more of them in each form.
func _shot(at: Node3D, big: float) -> void:
	var v := _light(true)
	var rays := [[Vector3.ZERO, Vector3(0, 0, 0.9 + 0.15 * _f) * big, 0.34 * big, 0.0]]
	for i in 2 * _f:
		var a := TAU * i / (2 * _f) + 0.5
		rays.append([Vector3.ZERO, Vector3(cos(a) * 0.45, sin(a) * 0.3, 0.6) * big, 0.10 * big, 0.0])
	RayFx.light(at, v, rays, 0.17, {"tip": 0.4, "taper": 0.85})
	HandShots.hoop(at, v, 0.42 * big, 0.26, 0.15, 0.09)
	_points(at, true, 3 + 2 * _f, Vector3.ZERO, 3.0 * big, 0.8, 0.13 * big, 0.45, Vector3.BACK)
	if _f == 3:
		HandShots.hoop(at, _light(false), 0.62 * big, 0.3, 0.3, 0.07, 0.03)


## The two of them wind round each other in front of the blade.
func _spear(ride: Node3D, sc: float) -> void:
	RayFx.light(ride, _light(false), [[Vector3(-0.1, 0, -1.3) * sc, Vector3(0, 0, 3.1) * sc, (0.26 + 0.06 * _f) * sc, 0.0]], 2.0, {"flow": -16.0, "foot": 0.5, "tip": 0.05, "taper": 0.8})
	_pair(ride, 0.7, (0.2 + 0.05 * _f) * sc, func(far: bool, t: float) -> Vector3:
		var a := t * 17.0 + (PI if far else 0.0)
		return Vector3(cos(a) * 0.4 - 0.1, sin(a) * 0.4, 1.0) * sc)


func _trail(root: Node3D, n: int, sc: float) -> void:
	RayFx.light(root, _light(false), [[Vector3(-0.1, 1.0, -0.6) * sc, Vector3(0, 0, 1.2) * sc, 0.2 * sc, 0.0]], 0.32, {"foot": 0.3, "tip": 0.3})
	# One gold arc stands up off the deck behind him with every step.
	var s := 1.0 if n % 2 == 0 else -1.0
	StrandFx.up(root, StrandFx.hoop(), _light(false), [[Transform3D(Basis(Vector3.UP, 0.5 * s) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(0.24, 1, 0.35 + 0.08 * _f) * sc), Vector3(0.2 * s, 0.1, 0)), 0.0, 0.07 + 0.02 * _f]], 0.55, {"swell": Vector2(0.2, 1.0), "taper": 0.0})


func _leap(from: Node3D, sc: float) -> void:
	for far in [false, true]:
		var s := 1.0 if far else -1.0
		RayFx.light(from, _light(far), [[Vector3(0.16 * s, 0.4, 0.1) * sc, Vector3(0.35 * s, -0.15, 1.5 + 0.2 * _f) * sc, (0.3 + 0.05 * _f) * sc, 0.0]], 0.34, {"tip": 0.7, "taper": 0.7, "boil": 0.4})
		_points(from, far, 3 + 2 * _f, Vector3(0, 0.3, 0.4) * sc, 2.6, 1.8, 0.15 * sc, 0.6, Vector3.BACK)
	PuffFx.burst(from, ASH[0], ASH[1], [[Vector3(0.2, 0.15, 0.4), Vector3(1.4, 0.5, 3.0), 0.65 * sc, 0.0], [Vector3(-0.2, 0.15, 0.4), Vector3(-1.4, 0.5, 3.0), 0.65 * sc, 0.0]], 0.6, 0.3)


## An orbit round both of them with the pair on it, and planets in form 3.
func _ward(on: Node3D, secs: float, sc: float) -> void:
	var r := 1.02 * sc
	var place := func(far: bool, t: float) -> Vector3:
		var a := t * 4.6 + (PI if far else 0.0)
		return Vector3(cos(a) * r, 0.75 * sc + 0.32 * sc * sin(a), sin(a) * r)
	_pair(on, secs + 0.3, (0.24 + 0.04 * _f) * sc, place)
	var tilt := Basis(Vector3.BACK, atan2(0.32 * sc, r)) * Basis.from_scale(Vector3(r * 1.02, 1, r))
	var hoops := [[Transform3D(tilt, Vector3(0, 0.75, 0) * sc), 0.05, 0.10]]
	if _f > 1:
		hoops.append([Transform3D(Basis.from_scale(Vector3(0.95, 1, 0.95) * sc), Vector3(0, 0.1, 0)), 0.0, 0.13])
	StrandFx.up(on, StrandFx.hoop(), _light(false), hoops, secs + 0.2, {"swell": Vector2(1.5, 1.0), "taper": 0.0, "beads": 6.0, "bead_speed": 2.0})
	if _f == 3:
		StrandFx.up(on, StrandFx.hoop(), _light(true), [[Transform3D(Basis(Vector3.BACK, -atan2(0.32 * sc, r)) * Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.85, 0) * sc), 0.1, 0.09]], secs + 0.2, {"swell": Vector2(1.5, 1.0), "taper": 0.0})
		PropFx.play(on, planet(), 3, secs + 0.3, 3.0, func(i: int, t: float) -> Transform3D:
			var a := -t * (2.0 + 0.4 * i) + TAU * i / 3.0
			return Transform3D(Basis.from_scale(Vector3.ONE * (0.12 + 0.04 * i) * sc * maxf(PropFx.pop(t, secs + 0.3), 0.01)), Vector3(cos(a) * r, 0.85 * sc - 0.32 * sc * cos(a), sin(a) * r)))


func _ward_breaks(root: Node3D, sc: float) -> void:
	for far in [false, true]:
		_points(root, far, 5 + 3 * _f, Vector3(0, 0.8, 0) * sc, 3.0, 2.8, 0.2 * sc, 0.7)


func _cross(root: Node3D, far: bool, sc: float) -> void:
	# Once round each other, and twice for the bright pair.
	var turns := 1.0 if _f < 3 else 2.0
	var place := func(side: bool, t: float) -> Vector3:
		var e := smoothstep(0.0, 1.0, clampf(t / 0.52, 0.0, 1.0))
		var a := (0.0 if side else PI) + PI * turns * e + (0.0 if turns == 1.0 else PI * e)
		return Vector3(cos(a) * (0.25 + 0.9 * sin(PI * e)), 0.95 + 0.35 * sin(PI * e) * (1.0 if side else -1.0), sin(a) * (0.25 + 0.9 * sin(PI * e))) * sc
	_pair(root, 0.58, (0.26 + 0.06 * _f) * sc, place)
	_wake(root, place, 0.5, (0.16 + 0.08 * _f) * sc)
	MomentKit.later(root, 0.44, func() -> void:
		AbilityFx.flash(root, Vector3(0, 1.1, 0) * sc, Color(_light(far)[1]), (0.8 + 0.2 * _f) * sc, 0.2)
		_arcs(root, far, 2 + 2 * _f, 0.6 * sc, (0.35 + 0.1 * _f) * sc, 0.45)
		_points(root, far, 4 + 3 * _f, Vector3(0, 1.0, 0) * sc, 2.2, 2.4, 0.17 * sc, 0.6))


## The stream between them is pulled out sideways until there are two.
func _part(root: Node3D, sc: float) -> void:
	var out := (1.0 + 0.2 * _f) * sc
	var place := func(far: bool, t: float) -> Vector3:
		var k := 1.0 - pow(1.0 - clampf(t / 0.55, 0.0, 1.0), 3.0)
		var s := -1.0 if far else 1.0
		return Vector3(s * out * k, 1.0 * sc + 0.25 * sc * sin(k * PI), 0.35 * sc * s * sin(k * PI))
	_pair(root, 0.95, (0.32 + 0.08 * _f) * sc, place)
	_wake(root, place, 0.5, (0.2 + 0.1 * _f) * sc, 0.45)
	for far in [false, true]:
		_arcs(root, far, 2 + _f, (0.6 + 0.2 * int(far)) * sc, (0.4 + 0.12 * _f) * sc, 0.6, 0.1, 0.05)
		_points(root, far, 5 + 4 * _f, Vector3(0, 0.9, 0) * sc, 3.0, 3.2, 0.19 * sc, 0.85)
	RayFx.light(root, _light(false), [[Vector3(0, 0.1, 0), Vector3(0, 1.6 + 0.4 * _f, 0) * sc, (0.24 + 0.08 * _f) * sc, 0.0]], 0.3, {"flow": 10.0})
	if _f == 3:
		StrandFx.up(root, StrandFx.hoop(), _light(true), [[Transform3D(Basis(Vector3.BACK, 0.22) * Basis.from_scale(Vector3(1.5, 1, 1.5) * sc), Vector3(0, 0.9, 0) * sc), 0.1, 0.09], [Transform3D(Basis(Vector3.BACK, -0.22) * Basis.from_scale(Vector3(1.5, 1, 1.5) * sc), Vector3(0, 0.9, 0) * sc), 0.15, 0.09]], 0.8, {"swell": Vector2(0.3, 1.0), "taper": 0.0})


## They circle in and are one point of light for a moment.
func _join(root: Node3D, sc: float) -> void:
	var place := func(far: bool, t: float) -> Vector3:
		var k := clampf(t / 0.3, 0.0, 1.0)
		var a := t * 21.0 + (PI if far else 0.0)
		return Vector3(cos(a) * lerpf(1.2, 0.05, k), 1.0, sin(a) * lerpf(1.2, 0.05, k)) * sc
	_pair(root, 0.36, (0.32 + 0.06 * _f) * sc, place)
	_wake(root, place, 0.3, (0.16 + 0.07 * _f) * sc)
	MomentKit.later(root, 0.28, func() -> void:
		AbilityFx.flash(root, Vector3(0, 1.0, 0) * sc, Color("FFF4E8"), (1.2 + 0.3 * _f) * sc, 0.22)
		for far in [false, true]:
			StrandFx.up(root, StrandFx.hoop(), _light(far), [[Transform3D(Basis.from_scale(Vector3(1.25, 1, 1.25) * sc), Vector3(0, 0.95 if far else 0.45, 0) * sc), 0.0, 0.12 + 0.03 * _f]], 0.4, {"swell": Vector2(0.3, 1.15), "taper": 0.0})
			_points(root, far, 5 + 3 * _f, Vector3(0, 1.0, 0) * sc, 3.2, 3.0, 0.19 * sc, 0.75))


## A glowing stream, thicker in every form.
func _tie(u, half, secs: float) -> Variant:
	var line := StrandFx.cord(u, half, secs, _light(false), [], 0.18 + 0.07 * _f)
	if line != null:
		line.from_up = 0.95
		line.to_up = 0.95
		line.pay_out = 0.2
		line.sag = 0.12
	return line


## The violet star swings out from behind him and lets one point go.
func _aside(root: Node3D, way: Vector3, to: Vector3, sc: float) -> void:
	var f := PilotFx.aimed(root, way)
	var place := func(_far: bool, t: float) -> Vector3:
		var a := lerpf(PI, -0.3, smoothstep(0.0, 0.45, t))
		return Vector3(0.75 * absf(sin(a)) + 0.1, 1.15, 0.7 * cos(a) + 0.1) * sc
	_pair(f, 0.5, (0.26 + 0.05 * _f) * sc, place, [true])
	_wake(f, place, 0.4, 0.2 * sc, 0.2, [true])
	var from: Vector3 = f.basis * (Vector3(0.8, 1.15, 0.45) * sc)
	RayFx.light(root, _light(true), [[from, to - from, (0.14 + 0.05 * _f) * sc, 0.06]], 0.2, {"flow": 26.0, "taper": 0.3, "tip": 0.05})


## The gold star swings through them on a wide arc.
func _dive(at: Node3D, sc: float) -> void:
	var place := func(_far: bool, t: float) -> Vector3:
		var a := lerpf(-2.4, 0.9, 1.0 - pow(1.0 - clampf(t / 0.36, 0.0, 1.0), 2.0))
		return Vector3(cos(a) * 1.2 - 0.4, 1.05, sin(a) * 1.2) * sc
	_pair(at, 0.42, (0.28 + 0.05 * _f) * sc, place, [false])
	_wake(at, place, 0.34, (0.2 + 0.08 * _f) * sc, 0.22, [false])
	var chest := Node3D.new()
	at.add_child(chest)
	chest.position = Vector3(0, sc, 0)
	MomentKit.later(at, 0.1, _lands.bind(chest, false, sc))


func _lands(at: Node3D, far: bool, sc: float) -> void:
	var cols := _light(far)
	AbilityFx.flash(at, Vector3.ZERO, Color(cols[1]), (0.7 + 0.15 * _f) * sc, 0.16)
	_points(at, far, 4 + 2 * _f, Vector3.ZERO, 2.8, 2.6, 0.17 * sc, 0.6)
	if far:
		HandShots.hoop(at, cols, (0.6 + 0.08 * _f) * sc, 0.3, -0.25, 0.10)
		if _f > 1:
			HandShots.burst(at, cols, 2 + 2 * _f, 0.7 * sc, 0.09, 0.24, 0.4)
		return
	StrokeFx.sweep(at, cols, 2.3, 0.2 + 0.03 * _f, [[StrokeFx.across(Vector3(0, 0.4, 0.4) * sc, 1.15 * sc, 0.75), 0.0]], 0.36)
	if _f == 3:
		StrokeFx.sweep(at, _light(true), 1.9, 0.12, [[StrokeFx.across(Vector3(0, 0.4, 0.45) * sc, 0.95 * sc, -0.75), 0.05]], 0.36)


func _follow(root: Node3D, far: bool, reach: float, sc: float) -> void:
	if far:
		var chest := Node3D.new()
		root.add_child(chest)
		chest.position = Vector3(0, sc, 0)
		_lands(chest, true, sc)
		# It is caught in an orbit of its own.
		var place := func(side: bool, t: float) -> Vector3:
			var a := t * 11.0 + (PI if side else 0.0)
			return Vector3(cos(a) * 0.7, 0.3, sin(a) * 0.7) * sc
		_pair(root, 0.8, 0.2 * sc, place)
		var hoops := []
		for i in _f:
			hoops.append([Transform3D(Basis.from_scale(Vector3(0.72, 1, 0.72) * sc), Vector3(0, 0.15 + 0.2 * i, 0) * sc), 0.05 * i, 0.12])
		StrandFx.up(root, StrandFx.hoop(), _light(true), hoops, 0.7, {"swell": Vector2(2.0, 0.95), "taper": 0.0, "beads": 6.0})
		return
	SlashFx.cut(root, _light(false), 3.0, [[SlashFx.at(0.75 * sc, reach, 0.0, 0.1), 0.0, 1.0], [SlashFx.at(0.75 * sc, reach, PI, 0.1), 0.05, 1.0]], 0.36, {"body": 0.4})
	_arcs(root, false, 3 + 2 * _f, reach * 0.62, 0.35 + 0.1 * _f, 0.5)
	_points(root, false, 6 + 4 * _f, Vector3(0, 0.7, 0) * sc, reach * 1.4, 2.8, 0.18 * sc, 0.65)


func _heals(root: Node3D, sc: float) -> void:
	StrandFx.up(root, StrandFx.helix(1.5, 0.7), _light(false), [[Transform3D(Basis.from_scale(Vector3(0.6, 1.5, 0.6) * sc), Vector3(0, 0.1, 0)), 0.0, 0.13]], 0.6, {"draw_time": 0.22, "climb": 0.6, "spin": 4.0})
	StrandFx.up(root, StrandFx.helix(1.5, 0.7), _light(true), [[Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.6, 1.5, 0.6) * sc), Vector3(0, 0.1, 0)), 0.04, 0.10]], 0.6, {"draw_time": 0.22, "climb": 0.6, "spin": 4.0})


# --------------------------------------------------------- shots and blows

## Splitter's bolt: the violet star, with the gold one circling it.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	_begin(rec)
	var f := _f
	PropFx.play(node, star(true, f == 1), 1, HandShots.FLIGHT, 3.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, t * 5.0) * Basis.from_scale(Vector3.ONE * w * (0.6 + 0.08 * f)), Vector3.ZERO), {"glow": 1.9, "rough": 1.0})
	PropFx.play(node, star(false, f == 1), 1, HandShots.FLIGHT, 3.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis.from_scale(Vector3.ONE * w * (0.26 + 0.05 * f)), Vector3(cos(t * 19.0) * w * 0.5, sin(t * 19.0) * w * 0.5, -0.05)), {"glow": 1.9, "rough": 1.0})
	node.add_child(AbilityFx.sprite(Color(_light(true)[1], 0.3 + 0.08 * f), w * 2.2, "dot", Vector3.ZERO))
	HandShots.streak(node, _light(true), 1.6 + 0.4 * f, w * (0.5 + 0.08 * f), Vector3(0, 0, -0.1), 14.0)
	if f > 1:
		StrandFx.up(node, StrandFx.helix(2.2, 0.35), _light(false), [[Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(w * 0.45, 0.6 + 0.4 * f, w * 0.45)), Vector3(0, 0, 0.1)), 0.0, 0.10]], HandShots.FLIGHT, {"beads": 4.0, "bead_speed": 3.0})


func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	_begin(rec)
	var reach := clampf(gap - 0.1, 1.0, 2.0)
	SlashFx.cut(pivot, _light(false), 1.6 + 0.15 * _f, [[SlashFx.at(0.0, reach, 0.0, 0.35), 0.0, 1.0]], 0.28, {"swell": Vector2(0.85, 1.0), "body": 0.4 + 0.06 * _f})
	if _f == 3:
		SlashFx.cut(pivot, _light(true), 1.2, [[SlashFx.at(0.05, reach * 0.85, 0.0, -0.3), 0.04, 1.0]], 0.26, {"swell": Vector2(0.85, 1.0), "body": 0.3})
	_points(pivot, false, 2 + _f, Vector3(0, 0, reach * 0.8), 1.6, 1.4, 0.13, 0.4)
	return true


# ------------------------------------------------------- leaving and dying

## The point of light has risen: it goes out high up, and the orbit fades.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_begin(rec)
	var high := Node3D.new()
	root.add_child(high)
	high.position = Vector3(0, 2.4, 0) * sc
	AbilityFx.flash(high, Vector3.ZERO, Color(_light(false)[1]), (0.4 + 0.1 * _f) * sc, 0.2)
	HandShots.burst(high, _light(false), 4, (0.5 + 0.12 * _f) * sc, 0.12, 0.3, 0.0)
	HandShots.burst(high, _light(true), 5, (0.4 + 0.1 * _f) * sc, 0.10, 0.3, 0.0)
	for far in [false, true]:
		_points(root, far, 4 + 3 * _f, Vector3(0, 2.4, 0) * sc, 1.3, 1.0, 0.17 * sc, 1.0)
	StrandFx.up(root, StrandFx.hoop(), _light(false), [[Transform3D(Basis.from_scale(Vector3(1.2, 1, 1.2) * sc), Vector3(0, 0.08, 0)), 0.0, 0.10]], 0.9, {"swell": Vector2(1.0, 0.2), "taper": 0.0})
	return true


## Two embers stay where they sat, one gold and one violet, and go out late.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_begin(rec)
	var was := _f
	MomentKit.later(root, 1.55, func() -> void:
		_f = 1
		PuffFx.burst(root, ASH[0], ASH[1], PuffFx.ring(7, 0.35 * sc, 0.45 * sc, 0.8, 0.4), 0.9, 0.3)
		_pair(root, 1.35, 0.24 * sc, func(far: bool, t: float) -> Vector3:
			return Vector3(-0.22 if far else 0.22, 0.14 + 0.02 * sin(t * 2.0 + (1.0 if far else 0.0)), 0.05) * sc)
		_f = was)
	return true
