extends FxKit
## Sharkbite's effects: the deck turns to water. Fins cut through it, spray
## goes up where he lands, and when Jarvis bites, rows of teeth close on you.

## Halo, body and heart of charged water, and of the bite.
const WATER := ["0C6C78", "2FEEEA", "F0FFFF"]
## Heavier water, that the light doesn't carry through.
const SEA := ["0A4350", "2FA3AC", "DDFBFF"]
const BITE := ["8E0F50", "FF3A9F", "FFE4F2"]
const FOAM := [Color("3C929C"), Color("EAFCFF")]
const TOOTH := Color("8FA6B0")
const HULL := Color("3E6E7C")

static var _fin_mesh: ArrayMesh
static var _tooth_mesh: ArrayMesh
static var _jet_mesh: ArrayMesh


func _init() -> void:
	shader = preload("res://visuals/fx_kits/sharkbite.gdshader")
	grounds = ["javelin", "circling", "fin_hop", "blood_trail", "chomp", "thrash", "deep_dive", "last_bite", "feeding", "surface", "dive", "javelin_pull"]
	shapes = ["jarvis_javelin", "trail_javelin"]


## A dorsal fin one unit tall, swept back from +Z.
static func _fin() -> ArrayMesh:
	if _fin_mesh == null:
		_fin_mesh = _blade([[0.0, 0.62, -0.42, 0.1], [0.35, 0.36, -0.36, 0.075], [0.7, 0.02, -0.42, 0.045], [1.0, -0.42, -0.62, 0.012]])
	return _fin_mesh


## A shark's tooth one unit tall and one wide, flat to +Z and hooked at the tip.
static func _tooth() -> ArrayMesh:
	if _tooth_mesh == null:
		_tooth_mesh = _blade([[0.0, 0.5, -0.5, 0.17], [0.2, 0.42, -0.4, 0.2], [0.6, 0.14, -0.24, 0.12], [1.0, -0.12, -0.16, 0.015]], Basis(Vector3.UP, PI / 2.0))
	return _tooth_mesh


## A blade built up in levels: [height, leading edge, trailing edge, half
## thickness], turned by `turn`.
static func _blade(levels: Array, turn := Basis.IDENTITY) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in levels.size() - 1:
		var rows := []
		for l: Array in [levels[i], levels[i + 1]]:
			var mid: float = lerpf(l[1], l[2], 0.45)
			rows.append([Vector3(0, l[0], l[1]), Vector3(l[3], l[0], mid), Vector3(0, l[0], l[2]), Vector3(-l[3], l[0], mid)])
		for k in 4:
			var n := (k + 1) % 4
			for v: Vector3 in [rows[0][k], rows[1][k], rows[1][n], rows[0][k], rows[1][n], rows[0][n]]:
				st.add_vertex(turn * v)
	st.generate_normals()
	return st.commit()


## A jet of water one unit tall that leaps up and falls away toward +Z.
static func _jet() -> ArrayMesh:
	if _jet_mesh == null:
		var pts := []
		for i in 13:
			var t := i / 12.0
			pts.append(Vector3(0, 1.0 - pow(1.0 - t * 1.45, 2.0), t))
		_jet_mesh = StrandFx.strip(pts)
	return _jet_mesh


## Spray thrown up in a ring `r` wide, with drops that fall back.
func _splash(root: Node3D, r: float, size: float, out: float, up: float, life := 0.85, drops := 14, delay := 0.0) -> void:
	PuffFx.burst(root, FOAM[0], FOAM[1], PuffFx.ring(maxi(int(r * 9.0), 8), r, size, out, up, delay), life, 0.55, {"rise": -0.4, "drag": 2.4})
	if drops > 0:
		TossFx.fling(root, RiseFx.crystal(), Color(WATER[0]), Color(WATER[1]), drops, Vector3(0, 0.15, 0),
			{"size": 0.17, "ring": r * 0.7, "out": out * 0.9, "up": 3.0 + up * 1.6, "life": life, "heat": 0.7, "metal": 0.0, "rough": 0.1, "delay": delay, "gravity": 13.0})


## A crown of water: jets that leap out of a ring, break up and fall outside it.
func _crown(root: Node3D, r: float, tall: float, life: float, count := 13, delay := 0.0) -> void:
	for layer in 2:
		var jets := []
		for i in maxi(count - 3, 6):
			var a := TAU * (i + 0.5 * layer + 0.4 * RiseFx.odd(i + 9 * layer)) / maxi(count - 3, 6)
			var way := Vector3(sin(a), 0, cos(a))
			var big := tall * (0.6 + 0.6 * RiseFx.odd(i * 3 + layer)) * (1.0 - 0.45 * maxf(way.z, 0.0)) * (1.0 - 0.3 * layer)
			jets.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(1, big, big * (0.42 + 0.3 * layer))), way * r * (1.0 - 0.25 * layer)), delay + 0.05 * RiseFx.odd(i) + 0.04 * layer, (0.46 + 0.16 * layer) * minf(tall, 1.6)])
		StrandFx.up(root, _jet(), SEA if layer == 0 else WATER, jets, life, {"swell": Vector2(0.45, 1.08), "wisp": 0.75 if layer == 0 else 0.95, "wriggle": 0.07, "draw_time": (delay + 0.16) if delay > 0.0 else 0.14, "strength": 0.95 if layer == 0 else 0.7})


## Teeth: a row up out of the deck and a row down from above, closing on the
## middle.
func _jaws(root: Node3D, r: float, high: float, life: float, delay := 0.0, colors := BITE, count := 9) -> void:
	var lower := []
	var upper := []
	for i in count:
		var a := TAU * (i + 0.5) / count
		var way := Vector3(sin(a), 0, cos(a))
		var near := maxf(way.z, 0.0)
		var tooth := Vector3(r * 0.62, high * (0.56 - 0.26 * near), r * 0.6)
		var turn := Basis(way.cross(Vector3.UP).normalized(), 0.42)
		lower.append([Transform3D(turn * Basis(Vector3.UP, a) * Basis.from_scale(tooth), way * r), delay + 0.02 * absf(i - count * 0.5) / count])
		if way.z < 0.75:
			var over := Basis(way.cross(Vector3.UP).normalized(), -0.42) * Basis(Vector3.RIGHT, PI)
			upper.append([Transform3D(over * Basis(Vector3.UP, a) * Basis.from_scale(tooth), way * r * 0.95 + Vector3(0, high, 0)), delay + 0.03])
	RiseFx.up(root, _tooth(), TOOTH, Color("F4F8FA"), lower, life, 0.25)
	RiseFx.up(root, _tooth(), TOOTH, Color("F4F8FA"), upper, life, 0.25)
	var gums := []
	for y in [0.06, high]:
		gums.append([Transform3D(Basis.from_scale(Vector3(r * 1.12, 1, r * 1.12)), Vector3(0, y, 0)), delay, 0.24])
	StrandFx.up(root, StrandFx.hoop(), colors, gums, life, {"swell": Vector2(1.25, 0.9), "taper": 0.0, "wriggle": 0.06})


## Fins swimming around the middle of `root`, `r` out, for `life` seconds.
func _circle(root: Node3D, r: float, tall: float, count: int, life: float, rate := 4.5) -> void:
	var ring := AbilityFx.Spin.new()
	ring.rate = -rate
	root.add_child(ring)
	var fins := []
	var wakes := []
	for i in count:
		var a := TAU * i / count
		var at := Vector3(sin(a), 0, cos(a)) * r
		# It swims the way the ring turns: +Z along the circle.
		var turn := Basis(Vector3.UP, a - PI / 2.0)
		fins.append([Transform3D(turn * Basis.from_scale(Vector3(tall, tall, tall)), at), 0.05 * i])
		wakes.append([at + Vector3(0, 0.08, 0) - turn.z * 0.15, -turn.z * r * 0.95 + at.normalized() * r * -0.35, 0.34, 0.05 * i])
		AbilityFx.particles(ring, {"tex": "smoke", "col": Color(FOAM[1], 0.75), "add": false, "pos": at + Vector3(0, 0.1, 0), "sphere": 0.08, "amount": 16, "life": 0.5,
			"speed": 0.7, "dir": Vector3.UP, "spread": 60.0, "size": 0.2, "grow": 1.8, "world": true})
	RiseFx.up(ring, _fin(), HULL, Color(WATER[1]), fins, life, 0.3)
	RayFx.light(ring, WATER, wakes, life, {"flow": 8.0, "foot": 0.05, "tip": 0.7, "taper": -0.4})
	ring.add_child(AbilityFx.StopAfter.new(life))


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"javelin":
			_crown(root, 0.45 * sc, 1.0 * sc, 0.45, 8)
			_splash(root, 0.45 * sc, 0.6 * sc, 2.4, 0.6, 0.7, 7)
		"circling":
			_crown(root, 0.7 * sc, 1.3 * sc, 0.55)
			_splash(root, 0.7 * sc, 0.85 * sc, 2.6, 0.9)
		"fin_hop":
			_crown(root, 0.4 * sc, 1.5 * sc, 0.45, 9)
			_splash(root, 0.45 * sc, 0.75 * sc, 2.8, 1.0)
		"blood_trail":
			_crown(root, 0.7 * sc, 1.5 * sc, 0.55)
			RayFx.light(root, BITE, [[Vector3(0.35, 0.2, 0) * sc, Vector3(0, 2.4 * sc, 0), 0.7 * sc, 0.0]], 0.5, {"flow": 9.0, "tip": 0.6})
			_splash(root, 0.7 * sc, 0.9 * sc, 3.2, 0.8)
		"chomp", "thrash":
			_splash(root, 0.8 * sc, 0.9 * sc, 3.0, 0.9)
		"deep_dive":
			# He goes under: the water closes over the place.
			_crown(root, 0.65 * sc, 1.9 * sc, 0.5, 14)
			_splash(root, 0.7 * sc, 1.0 * sc, 2.2, 1.6, 0.9, 18)
			var rings := []
			for i in 3:
				rings.append([Transform3D(Basis.from_scale(Vector3(1.4, 1, 1.4) * sc), Vector3(0, 0.1, 0)), 0.12 * i, 0.24])
			StrandFx.up(root, StrandFx.hoop(), WATER, rings, 0.6, {"swell": Vector2(0.4, 1.15), "taper": 0.0})
		"last_bite":
			_splash(root, 0.9 * sc, 1.0 * sc, 3.4, 1.0)
			_circle(root, 1.2 * sc, 0.9 * sc, 2, 0.7, 7.0)
		"surface":
			# Jarvis comes up under him: a wall of water and his fin first.
			_crown(root, 1.5 * sc, 2.4 * sc, 0.75, 20)
			_crown(root, 0.7 * sc, 1.7 * sc, 0.6, 9, 0.06)
			_splash(root, 1.5 * sc, 1.5 * sc, 4.0, 2.0, 1.1, 26)
			_circle(root, 1.7 * sc, 1.05 * sc, 3, 1.0, 5.5)
		"dive":
			_crown(root, 1.0 * sc, 1.4 * sc, 0.6)
			_splash(root, 1.0 * sc, 1.1 * sc, 2.2, 0.9, 0.95, 16)
		"javelin_pull":
			_splash(root, 0.45 * sc, 0.6 * sc, 2.6, 0.7, 0.7, 8)
			_crown(root, 0.4 * sc, 0.9 * sc, 0.4, 7)
			if root.get_parent() is Unit:
				dash(root.get_parent(), rec)
		_:
			# The Shark Bar fills: Jarvis circles him, waiting.
			_circle(root, 1.15 * sc, 0.75 * sc, 1, 1.2, 6.0)
			_splash(root, 0.6 * sc, 0.6 * sc, 1.8, 0.4, 0.8, 0)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var way := AbilityFx.aim_dir(ev, u)
	var here: Vector3 = root.global_position
	match rec.ground:
		"fin_hop":
			dash(u, rec)
		"circling":
			# The fins stay with him while he is under.
			var on := PilotFx.held(u, 1.9)
			if on != null:
				_circle(on, 1.25, 0.8, 2, 1.7)
		"chomp":
			# The mouth shuts where the lunge ends.
			dash(u, rec)
			var reach := float(ev.get("rng", 3.0))
			var origin := Vector3(ev.get("x", here.x), 0, ev.get("z", here.z))
			var aim := Vector3(ev.get("px", origin.x), 0, ev.get("pz", origin.z)) - origin
			if aim.length() >= 0.01:
				way = aim.normalized()
			var land := AbilityFx.cast_landing(ev, origin + way * reach)
			reach = Game.flat_dist(origin, land)
			var at := AbilityFx.spawn_root(land + way * 1.1, 1.3)
			if at != null and Game.viewer_sees_landing(u.team, at.global_position):
				var f := PilotFx.aimed(at, way)
				_jaws(f, float(ev.get("ar", 2.0)) * 0.6, 1.9, 0.5, maxf(0.0, reach / 16.0 - 0.06))
				_splash(at, 0.8, 0.9, 3.0, 1.0, 0.8, 12, reach / 16.0 + 0.08)
		"thrash":
			var r := float(ev.get("ar", 2.5))
			var arcs := []
			for i in 3:
				for k in 2:
					arcs.append([Transform3D(Basis(Vector3.UP, TAU * i / 3.0) * Basis.from_scale(Vector3(r, 1, r) * (0.92 - 0.3 * k)), Vector3(0, 0.35 + 0.5 * k, 0)), 0.05 * k, 0.5])
			StrandFx.up(root, StrandFx.arc(1.7), WATER, arcs, 0.6, {"spin": -11.0, "swell": Vector2(0.55, 1.0), "wisp": 0.35})
			_crown(root, r * 0.78, 1.5, 0.55, 18, 0.08)
			_splash(root, r * 0.6, 1.2, 4.0, 1.1, 0.95, 20)
			_circle(root, r * 0.6, 1.0, 3, 0.6, 11.0)
		"deep_dive":
			var to := Vector3(float(ev.get("px", here.x)) - here.x, 0, float(ev.get("pz", here.z)) - here.z).limit_length(float(ev.get("rng", 5.0)))
			var land := AbilityFx.cast_landing(ev, here + to)
			if not Game.viewer_sees_landing(u.team, land):
				return
			var wait := float(ev.get("dl", 0.5))
			var at := AbilityFx.spawn_root(land, wait + 1.4)
			if at == null:
				return
			PilotFx.mortal(at, u, wait)
			var r := float(ev.get("ar", 2.0))
			# Rings ripple in over the spot, then he comes up through them.
			var rings := []
			for i in 4:
				rings.append([Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.9), Vector3(0, 0.1, 0)), wait * 0.2 * i, 0.22])
			StrandFx.up(at, StrandFx.hoop(), WATER, rings, wait * 0.6, {"swell": Vector2(1.0, 0.25), "taper": 0.0})
			_crown(at, r * 0.68, 2.3, 0.65, 18, wait)
			_splash(at, r * 0.6, 1.3, 3.8, 2.0, 1.0, 22, wait)
			RiseFx.up(at, _fin(), HULL, Color(WATER[1]), [[Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis.from_scale(Vector3.ONE * 1.6), Vector3.ZERO), wait * 0.55]], 0.55, 0.3)
		"last_bite":
			_last_bite(u, AbilityFx.lock_target(u, Vector3(float(ev.get("px", here.x)), 0, float(ev.get("pz", here.z))), float(ev.get("rng", 3.0))), float(ev.get("dl", 0.75)))


## The mouth hangs open around its victim while Jarvis holds on, then shuts.
func _last_bite(u, t, wait: float) -> void:
	if t == null or not AbilityFx.viewer_sees(t):
		return
	var on := AbilityFx.spawn_root(Vector3(t.global_position.x, 0, t.global_position.z), wait + 1.2)
	if on == null:
		return
	# He died holding on: the mouth never shuts.
	PilotFx.mortal(on, u, wait)
	var open := []
	for i in 5:
		open.append([Transform3D(Basis.from_scale(Vector3(1.7, 1, 1.7)), Vector3(0, 0.1 + 0.5 * (i % 3), 0)), wait * 0.17 * i, 0.3])
	StrandFx.up(on, StrandFx.hoop(), BITE, open, wait * 0.45, {"swell": Vector2(1.0, 0.45), "taper": 0.0, "wriggle": 0.08})
	_circle(on, 1.35, 0.95, 2, wait, 8.0)
	_jaws(on, 1.25, 2.3, 0.6, maxf(wait - 0.1, 0.0), BITE, 11)
	_splash(on, 0.9, 1.1, 3.6, 1.3, 0.9, 18, wait)


## Fin Hop and the lunges: he skims over the water behind a fin of spray.
func dash(u, rec: Dictionary) -> bool:
	if not rec.ground in ["fin_hop", "chomp", "javelin_pull"]:
		return false
	var f := PilotFx.dash(u, 0.0)
	if f == null:
		return true
	RayFx.light(f, WATER, [[Vector3(0.18, 0.15, 0.3), Vector3(0.7, 0.35, -2.0), 0.5, 0.0], [Vector3(-0.18, 0.15, 0.3), Vector3(-0.7, 0.35, -2.0), 0.5, 0.0], [Vector3(0, 0.5, 0), Vector3(0, 0.2, -2.4), 0.45, 0.0]], 60.0, {"flow": 11.0, "foot": 0.05, "tip": 0.75, "taper": -0.4, "boil": 1.5})
	PilotFx.path(f, 0.65, func(root: Node3D, _way: Vector3, n: int) -> void:
		PuffFx.burst(root, FOAM[0], FOAM[1], [[Vector3(0.2, 0.15, 0), Vector3(1.5, 1.4, 0), 0.75, 0.0], [Vector3(-0.2, 0.15, 0), Vector3(-1.5, 1.4, 0), 0.75, 0.02]], 0.7, 0.5, {"rise": -0.4})
		if n % 2 == 0:
			RiseFx.up(root, _fin(), HULL, Color(WATER[1]), [[Transform3D(Basis.from_scale(Vector3.ONE * 0.6), Vector3.ZERO), 0.02]], 0.35, 0.3), 1.0)
	return true


## The javelin itself, tipped with Jarvis's fin, dragging water behind it.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var colors: Array = BITE if rec.shape == "trail_javelin" else WATER
	node.add_child(_javelin())
	var back := Vector3(0, 0, -1)
	RayFx.light(node, colors, [[Vector3(0, 0, 0.9), back * 3.2, maxf(w, 0.5) * 0.9, 0.0]], 60.0, {"flow": 11.0, "foot": 0.15, "tip": 0.7, "taper": 0.3})
	StrandFx.up(node, StrandFx.helix(2.0, 0.4), colors, [[Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(0.32, 2.6, 0.32)), Vector3(0, 0, 0.6)), 0.0, 0.16], [Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.32, 2.6, 0.32)), Vector3(0, 0, 0.6)), 0.0, 0.16]],
		60.0, {"spin": 14.0, "taper": 1.0})
	AbilityFx.particles(node, {"tex": "smoke", "col": Color(FOAM[1], 0.7), "add": false, "pos": back * 0.6, "sphere": 0.15, "amount": 26, "life": 0.45,
		"speed": 0.8, "spread": 180.0, "size": 0.22, "grow": 1.8, "world": true})


func _javelin() -> Node3D:
	return load("res://entities/models/sharkbite.gd").javelin_prop()


## Builds the javelin while the match loads, not when he first throws it.
func idle(_root: Node3D, _rec: Dictionary, _champ) -> void:
	_javelin().free()


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var feet := Node3D.new()
	feet.position.y = -1.0 * sc
	root.add_child(feet)
	var bite: bool = rec.ground in ["chomp", "last_bite", "blood_trail"]
	_crown(feet, 0.45 * sc, 1.3 * sc, 0.45, 9)
	_splash(feet, 0.45 * sc, 0.7 * sc, 2.6, 0.9, 0.75, 10)
	if bite:
		var cuts := []
		for i in 4:
			var x := (i - 1.5) * 0.24 * sc
			cuts.append([Vector3(x - 0.12, 0.75, 0.25) * sc, Vector3(0.3, -1.4, 0.15) * sc, 0.2 * sc, 0.025 * i])
		RayFx.light(root, BITE, cuts, 0.4, {"flow": 12.0, "foot": 0.3, "tip": 0.4, "taper": 0.4})


## The Shark Bar's own moments on somebody else.
func struck(ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	match str(ev.get("pe", "")):
		"javelin_stick":
			var stuck := Stuck.new()
			stuck.shark = u
			stuck.target = target
			stuck.left = float(ev.get("dur", 4.0))
			if AbilityFx.spawn_into_world(stuck, target.global_position):
				var jav := _javelin()
				# Thrown out of the fog, it stands the same way every time.
				var way := Vector3(0, 0, -1)
				if AbilityFx.viewer_sees(u):
					way = target.global_position - u.global_position
					way.y = 0.0
				if way.length() < 0.05:
					way = Vector3(0, 0, -1)
				jav.transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.RIGHT, 0.75), Vector3(0, 1.35, 0) - way.normalized() * 0.55)
				stuck.add_child(jav)
		"cash":
			_jaws(root, 0.75, 1.5, 0.36)
		"execute":
			_jaws(root, 1.35, 2.5, 0.6, 0.0, BITE, 11)
			_crown(root, 0.9, 2.0, 0.6, 14, 0.05)
			_splash(root, 0.9, 1.1, 3.6, 1.5, 0.95, 20)
	return true


## The javelin standing in whoever it hit, for as long as he can still pull
## himself to it.
class Stuck extends Node3D:
	var shark
	var target
	var left := 4.0
	var _age := 0.0
	var _seen := 0.0

	func _process(delta: float) -> void:
		left -= delta
		_age += delta
		if left <= 0.0 or not AbilityFx._ok(shark) or not AbilityFx._ok(target) or not target.alive:
			queue_free()
			return
		visible = AbilityFx.viewer_sees(target)
		# Online his recast window is unknown while the target is in the fog,
		# and arrives a moment after the target does.
		_seen = _seen + delta if visible else 0.0
		if minf(_age, _seen) > 0.3 and shark._recast_until.get("Q", 0.0) <= Game.match_time:
			queue_free()
			return
		global_position = target.global_position
