extends FxKit
## Tachyon's effects: rounds that hang in the air waiting for their moment,
## and the clocks that count them down.

const GOLD := ["B8740A", "FFD043", "FFF8DC"]
const PALE := ["C79A2C", "FFEBA0", "FFFFFF"]
const DUST := [Color("5B5140"), Color("C9B98C")]
const DECK := Color("3A3D47")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/tachyon.gdshader")
	grounds = ["prefire", "echo", "lead", "backstep", "loop"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.key:
		"tachyon:Q":
			_dial(root, Transform3D(Basis.IDENTITY, Vector3(0, 1.1 * sc, 0)), 1.0 * sc, 0.7, Vector2(1.5, 1.0), -5.0)
		"tachyon:W":
			# The round goes up now; it comes down later.
			RayFx.light(root, GOLD, [RayFx.column(Vector3(0, 1.0 * sc, 0), 0.34 * sc, 8.0)], 0.3, {"flow": 10.0, "foot": 0.05})
			_dial(root, Transform3D(Basis.IDENTITY, Vector3(0, 2.3 * sc, 0)), 0.55 * sc, 0.5, Vector2(0.4, 1.2), 6.0)
			_dial(root, Transform3D(Basis.IDENTITY, Vector3(0, 3.0 * sc, 0)), 0.38 * sc, 0.45, Vector2(0.4, 1.3), -6.0)
		"tachyon:R":
			# Time folds back on itself around her.
			_dial(root, Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0)), 1.7 * sc, 0.9, Vector2(0.3, 1.0), -6.0)
			_dial(root, Transform3D(Basis.IDENTITY, Vector3(0, 2.4 * sc, 0)), 0.9 * sc, 0.9, Vector2(1.6, 1.0), 6.0)
			RayFx.light(root, GOLD, [RayFx.column(Vector3(0, 0, -0.2), 0.8 * sc, 9.0)], 0.5, {"flow": -5.0, "floor": 0.9 * sc})
			_shards(root, 1.1 * sc, 24)
		"tachyon:E":
			_dial(root, Transform3D(Basis.IDENTITY, Vector3(0, 0.9 * sc, 0)), 0.95 * sc, 0.5, Vector2(1.1, 0.4), -9.0)
		_:
			_dial(root, Transform3D(Basis.IDENTITY, Vector3(0, 1.0 * sc, 0)), 0.7 * sc, 0.35, Vector2(0.5, 1.1), 9.0)


## Echo Round and Causality Loop: the rounds she is holding circle her.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	var looping: bool = rec.key == "tachyon:R"
	var count := 6 if looping else 3
	var spin := AbilityFx.Spin.new()
	spin.rate = -3.6
	spin.position = Vector3(0, 1.15 * sc, 0)
	root.add_child(spin)
	var far := 0.95 * sc
	for i in count:
		var a := TAU * i / count
		# Each points the way it circles.
		_round(spin, Transform3D(Basis(Vector3.UP, -a + PI), Vector3(cos(a), 0.12 * sin(a * 2.0), sin(a)) * far), 0.42 * sc)
	var wakes := []
	for i in count:
		wakes.append([Transform3D(Basis(Vector3.UP, -TAU * i / count + PI / 2.0 - 0.42) * Basis.from_scale(Vector3.ONE * far), Vector3.ZERO), 0.0, 0.2])
	StrandFx.up(spin, StrandFx.arc(0.75), GOLD, wakes, life, {"wisp": 0.2})
	if looping:
		_eight(root, 1.45 * sc, 1.15 * sc, life, -2.2)


func warn(strike, tel: Node3D, rec: Dictionary) -> void:
	var wait := maxf(strike.delay, 0.05)
	if strike.mode == "unit":
		# The echo is already on its way: a ghost of the round hangs by them
		# while a ring closes. It shows only while the viewer sees them
		# (BeamFx.DelayDraw).
		strike.set_meta("fx_seen", AbilityFx.viewer_sees(strike.caster))
		StrandFx.up(tel, StrandFx.hoop(), GOLD, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.15), Vector3(0, 1.0, 0)), 0.0, 0.15]], wait * 1.8, {"swell": Vector2(1.0, 0.25), "taper": 0.0})
		return
	var r: float = strike.radius
	var from := _sky(strike)
	# The round hangs up there, sinking slower than anything should.
	var shell := Node3D.new()
	shell.position = from * 0.92
	tel.add_child(shell)
	var down := Basis(Quaternion(Vector3.BACK, -from.normalized()))
	_round(shell, Transform3D(down, Vector3.ZERO), 1.15)
	OrbFx.hang(shell, OrbFx.SUN, GOLD, [[Vector3.ZERO, 0.12, 0.0]], 60.0, {"reach": 5.0, "power": 0.6})
	shell.create_tween().tween_property(shell, "position", from * 0.62, wait).set_ease(Tween.EASE_OUT)
	# Clocks strung along the way it will fall, closing one after another.
	var along := Basis(Quaternion(Vector3.UP, from.normalized()))
	for i in 4:
		var u := 0.12 + 0.17 * i
		_dial(tel, Transform3D(along, from * u), r * (0.42 + 0.10 * i), wait * 1.7, Vector2(1.25, 0.5), 3.0 if i % 2 == 0 else -3.0, 0.02 * i)
	RayFx.light(tel, GOLD, [[Vector3.ZERO, from * 0.62, 0.16, 0.0]], wait * 1.6, {"flow": -1.0, "foot": 0.05, "tip": 0.9, "power": 0.7})


func land(strike, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	if strike.mode == "unit":
		if not AbilityFx.viewer_sees(strike.target):
			return
		_echo(root, strike)
		return
	var r: float = strike.radius
	var from := _sky(strike)
	RayFx.light(root, GOLD, [[from, -from, r * 0.75, 0.0], [from, -from, r * 0.3, 0.05]], 0.55, {"flow": 12.0, "foot": 0.02, "tip": 0.98, "taper": 0.0, "floor": r * 0.8})
	# The clocks burst outward as it goes through them.
	var along := Basis(Quaternion(Vector3.UP, from.normalized()))
	var hoops := []
	for i in 4:
		hoops.append([Transform3D(along * Basis.from_scale(Vector3.ONE * r * (0.95 - 0.12 * i)), from * (0.10 + 0.15 * i)), 0.03 * (3 - i), 0.3 - 0.03 * i])
	StrandFx.up(root, StrandFx.hoop(), GOLD, hoops, 0.5, {"swell": Vector2(0.25, 1.0), "taper": 0.0})
	RiseFx.up(root, RiseFx.slab(), DECK, Color("FFC23A"), RiseFx.ring(8, r * 0.62, Vector3(0.7, 0.62, 0.6), 0.75), 0.85, 0.9, 0.7)
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(12, r * 0.45, r * 0.7, r * 1.7, 0.9), 0.85, 0.5)
	TossFx.fling(root, TossFx.shard(), DECK, Color("FFB52E"), 10, Vector3(0, 0.2, 0), {"up": 5.0, "out": 3.0, "size": 0.26, "heat": 0.8})
	_shards(root, r * 0.5, 18)


## Step Back: she leaves gates of light standing where she passed, each one a
## beat behind her.
func dash(u, _rec: Dictionary) -> bool:
	var gates := Gates.new()
	gates.unit = u
	return AbilityFx.spawn_into_world(gates, Vector3.ZERO) or true


## Pre-Fire: they were already hit. A clock face cracks open on them.
func struck(ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	if ev.get("pe", "prefire") != "prefire" or not AbilityFx._ok(u):
		return false
	var sc: float = AbilityFx._scale(target)
	var way: Vector3 = target.global_position - u.global_position if AbilityFx.viewer_sees(u) else Vector3.ZERO
	way.y = 0.0
	way = way.normalized() if way.length() > 0.1 else Vector3.RIGHT
	var face := Basis(Quaternion(Vector3.UP, way))
	_dial(root, Transform3D(face, Vector3(0, 1.1 * sc, 0) - way * 0.25), 0.8 * sc, 0.45, Vector2(0.35, 1.0), 7.0)
	RayFx.light(root, GOLD, [[Vector3(0, 1.1 * sc, 0) - way * 0.5, way * 2.2, 0.5, 0.0]], 0.25, {"flow": 12.0, "foot": 0.1, "tip": 0.1, "taper": 0.7})
	AbilityFx.particles(root, {"tex": "shard", "col": Color(1.8, 1.4, 0.6, 1.0), "sphere": 0.2, "pos": Vector3(0, 1.1 * sc, 0), "amount": 14, "life": 0.45,
		"speed": 5.0, "dir": way, "spread": 45.0, "gravity": Vector3(0, -5, 0), "size": 0.16, "once": true})
	return true


## Gates left standing along a dash.
class Gates extends SkinKit.Trail:
	const GAP := 0.6
	var unit
	var _last := Vector3.INF
	var _count := 0
	var _dash_watch := AbilityFx.DashWatch.new()
	var _t := 0.0

	func _advance(delta: float) -> void:
		_t += delta
		if not AbilityFx._ok(unit) or _t > 1.0 or (_dash_watch.over(unit, _t)):
			set_process(false)
			get_tree().create_timer(0.9, false).timeout.connect(queue_free)
			return
		var at: Vector3 = unit.global_position
		if _last != Vector3.INF and at.distance_to(_last) < GAP:
			return
		var way: Vector3 = (at - _last).normalized() if _last != Vector3.INF else unit.global_transform.basis.z
		_last = at
		if not AbilityFx.viewer_sees(unit):
			return
		way.y = 0.0
		var stand := Basis(Quaternion(Vector3.UP, way.normalized() if way.length() > 0.01 else Vector3.RIGHT))
		var here := Transform3D(stand, at + Vector3(0, 1.0, 0))
		_count += 1
		StrandFx.up(self, StrandFx.hoop(), GOLD, [[here * Transform3D(Basis.from_scale(Vector3.ONE * 0.95), Vector3.ZERO), 0.0, 0.3],
			[here * Transform3D(Basis.from_scale(Vector3.ONE * 0.7), Vector3.ZERO), 0.04, 0.16]], 0.5 + 0.06 * _count, {"swell": Vector2(1.1, 0.35), "taper": 0.0}).custom_aabb = AABB(at - Vector3.ONE * 3.0, Vector3.ONE * 6.0)
		AbilityFx.particles(self, {"tex": "dot", "col": SkinKit.toned(Color(1.7, 1.35, 0.5, 1.0)), "pos": here.origin, "sphere": 0.6, "amount": 9, "life": 0.6,
			"speed": 0.5, "spread": 180.0, "size": 0.1, "once": true})


# ----------------------------------------------------------------- pieces

## Where a Lead Shot comes from, seen from the spot it lands on: high up and
## back toward where she fired it, if the viewer saw her fire.
static func _sky(strike) -> Vector3:
	if not strike.has_meta("fx_seen"):
		strike.set_meta("fx_seen", AbilityFx.viewer_sees(strike.caster))
	var back: Vector3 = strike.origin - strike.global_position if strike.get_meta("fx_seen") else Vector3.ZERO
	back.y = 0.0
	back = back.normalized() * 1.7 if back.length() > 0.1 else Vector3(-1.7, 0, 0)
	return back + Vector3(0, 5.6, 0)


## An echo landing: the same shot again, straight through them. From a
## shooter the viewer can't see it comes from where she was last seen to fire,
## or from no place in particular.
func _echo(root: Node3D, strike) -> void:
	var way := Vector3.ZERO
	if AbilityFx.viewer_sees(strike.caster):
		way = root.global_position - strike.caster.global_position
	elif strike.get_meta("fx_seen", false):
		way = root.global_position - strike.origin
	way.y = 0.0
	way = way.normalized() if way.length() > 0.1 else Vector3.RIGHT
	var chest := Vector3(0, 1.1, 0)
	RayFx.light(root, GOLD, [[chest - way * 2.4, way * 3.4, 0.42, 0.0]], 0.3, {"flow": 12.0, "foot": 0.6, "tip": 0.15, "taper": 0.6})
	var stand := Basis(Quaternion(Vector3.UP, way))
	var hoops := []
	for i in 3:
		hoops.append([Transform3D(stand * Basis.from_scale(Vector3.ONE * (0.9 - 0.2 * i)), chest - way * (0.2 + 0.55 * i)), 0.03 * (2 - i), 0.24 - 0.04 * i])
	StrandFx.up(root, StrandFx.hoop(), PALE, hoops, 0.42, {"swell": Vector2(0.3, 1.0), "taper": 0.0})
	AbilityFx.particles(root, {"tex": "shard", "col": Color(1.8, 1.4, 0.6, 1.0), "sphere": 0.15, "pos": chest, "amount": 12, "life": 0.4,
		"speed": 4.5, "dir": way, "spread": 50.0, "gravity": Vector3(0, -5, 0), "size": 0.15, "once": true})


## A clock face in light, lying flat in `place`: its rim, twelve hours and
## two hands, turning `rate` radians a second.
func _dial(root: Node3D, place: Transform3D, r: float, life: float, swell: Vector2, rate: float, delay := 0.0) -> void:
	var at := place * Transform3D(Basis.from_scale(Vector3.ONE * r), Vector3.ZERO)
	StrandFx.up(root, StrandFx.hoop(), GOLD, [[at, delay, 0.22]], life, {"swell": swell, "taper": 0.0})
	StrandFx.up(root, _hours(), PALE, [[at, delay, 0.13]], life, {"swell": swell, "taper": 0.0, "spin": rate})


## A figure of eight around a body, its light running backward.
func _eight(root: Node3D, r: float, high: float, life: float, rate: float) -> void:
	var spin := AbilityFx.Spin.new()
	spin.rate = rate
	spin.position = Vector3(0, high, 0)
	root.add_child(spin)
	StrandFx.up(spin, _loop(), GOLD, [[Transform3D(Basis.from_scale(Vector3(r, r * 0.95, r)), Vector3.ZERO), 0.0, 0.3]], life, {"taper": 0.0, "beads": 5.0, "bead_speed": -1.2, "bead_power": 1.3})


func _shards(root: Node3D, r: float, count: int) -> void:
	AbilityFx.particles(root, {"tex": "shard", "col": Color(1.8, 1.45, 0.6, 1.0), "sphere": r, "pos": Vector3(0, 0.8, 0), "amount": count, "life": 0.7,
		"speed": 2.4, "dir": Vector3.UP, "spread": 60.0, "gravity": Vector3(0, -2.5, 0), "size": 0.15, "once": true})


## A live round `size` long, its nose toward +Z.
func _round(root: Node3D, place: Transform3D, size: float) -> void:
	var slug := AbilityFx._mesh(root, _slug(), DarkRelay.glow_mat(Color("FFC636"), 1.7), Vector3.ZERO, Vector3.ZERO)
	slug.transform = place * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO)


static func _slug() -> ArrayMesh:
	return RiseFx._made("tachyon_round", func(st: SurfaceTool) -> void:
		var spots := [[-0.5, 0.13], [-0.44, 0.17], [-0.38, 0.17], [-0.36, 0.13], [0.12, 0.14], [0.34, 0.09], [0.5, 0.0]]
		for i in spots.size() - 1:
			for k in 8:
				var a := TAU * k / 8.0
				var b := TAU * (k + 1) / 8.0
				var at := func(s: Array, w: float) -> Vector3: return Vector3(cos(w) * s[1], sin(w) * s[1], s[0])
				if spots[i + 1][1] <= 0.0:
					# The nose comes to a point.
					RiseFx._face(st, [at.call(spots[i], a), at.call(spots[i + 1], a), at.call(spots[i], b)])
				else:
					RiseFx._face(st, [at.call(spots[i], a), at.call(spots[i + 1], a), at.call(spots[i + 1], b), at.call(spots[i], b)]))


## Twelve hour marks and two hands in one strip, on a face one unit wide.
static func _hours() -> ArrayMesh:
	if not StrandFx._meshes.has("tachyon_hours"):
		var parts := []
		for i in 12:
			var a := TAU * i / 12.0
			var way := Vector3(cos(a), 0, sin(a))
			parts.append([way * (0.68 if i % 3 == 0 else 0.78), way * 0.92])
		parts.append([Vector3.ZERO, Vector3(0, 0, -0.62)])
		parts.append([Vector3.ZERO, Vector3(0.4, 0, 0.12)])
		var mesh := ArrayMesh.new()
		var st := SurfaceTool.new()
		for p: Array in parts:
			st.append_from(StrandFx.strip([p[0], p[0].lerp(p[1], 0.5), p[1]]), 0, Transform3D.IDENTITY)
		st.commit(mesh)
		StrandFx._meshes["tachyon_hours"] = mesh
	return StrandFx._meshes["tachyon_hours"]


## A figure of eight standing up, one unit from its middle to either end.
static func _loop() -> ArrayMesh:
	if not StrandFx._meshes.has("tachyon_loop"):
		var pts := []
		for i in 61:
			var a := TAU * i / 60.0
			# It passes in front of the body on one stroke and behind on the other.
			pts.append(Vector3(cos(a), 0.75 * sin(a) * cos(a), 0.55 * sin(a)))
		pts[60] = pts[0]
		StrandFx._meshes["tachyon_loop"] = StrandFx.strip(pts)
	return StrandFx._meshes["tachyon_loop"]
