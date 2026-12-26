extends FxKit
## Corvid's effects: her flock of robot crows. They peck in threes, scatter out
## of a burst of black smoke, pour back together where she reforms, and wheel
## around whoever they strike, magenta eyes and trails all the way.

const GLOW := ["8A0F56", "FF4AA8", "FFFFFF"]
const CROW := ["2B2D3B", "6A7090", "FF4AA8"]
const SMOKE := [Color("14121C"), Color("565A72")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/corvid.gdshader")
	grounds = ["peck_tracks", "scatter_down", "reform_call", "strike_mark", "flock_tally"]
	shapes = ["crow_trio"]


func _smoke(root: Node3D, puffs: Array, life: float, thick := 0.6) -> void:
	PuffFx.burst(root, SMOKE[0], SMOKE[1], puffs, life, thick, {"glow": 0.08})


## Loose feathers, dark with a hot edge, that drift down.
func _feathers(root: Node3D, count: int, at: Vector3, out: float, up := 2.4) -> void:
	TossFx.fling(root, TossFx.shard(), Color("34364A"), Color(GLOW[1]), count, at, {"out": out, "up": up, "size": 0.16, "life": 0.95, "heat": 0.5, "gravity": 4.5, "drag": 2.2})


## Crows bursting away from `at`, each on its own curve.
func _burst(root: Node3D, count: int, at: Vector3, far: float, up: float, size: float, secs: float) -> void:
	var runs := []
	for i in count:
		var a := TAU * (i + 0.6 * RiseFx.odd(i)) / count
		var way := Vector3(cos(a), 0, sin(a))
		var side := way.cross(Vector3.UP) * (1.0 if i % 2 == 0 else -1.0)
		var top := up * (0.5 + 0.7 * RiseFx.odd(i * 3)) * (1.0 - 0.45 * maxf(way.z, 0.0))
		runs.append([at + way * 0.2, at + way * far * 0.7 + side * far * 0.7 + Vector3(0, -0.2, 0), at + way * far + side * far * 0.15 + Vector3(0, top, 0), 0.015 * i, secs * (0.8 + 0.4 * RiseFx.odd(i * 7))])
	FlockFx.fly(root, FlockFx.crow(), CROW, runs, size, {"flap": 0.75, "tail": 0.2})


## Crows pouring in from `from` to `to`, folding together there.
func _gather(root: Node3D, count: int, from: Vector3, to: Vector3, wide: float, size: float, secs: float) -> void:
	var way := (to - from) * Vector3(1, 0, 1)
	var side := way.normalized().cross(Vector3.UP) if way.length() > 0.05 else Vector3.RIGHT
	var runs := []
	for i in count:
		var s := (RiseFx.odd(i * 5 + 1) - 0.5) * 2.0
		var h := RiseFx.odd(i * 3 + 2)
		runs.append([from + side * s * wide * 0.5 + Vector3(0, h * 0.9 - 0.4, 0), (from + to) * 0.5 + side * s * wide * 1.6 + Vector3(0, 0.2 + 1.5 * h, 0),
			to + Vector3(0, 0.5 * (h - 0.5), 0), 0.018 * i, secs * (0.8 + 0.4 * RiseFx.odd(i * 11))])
	FlockFx.fly(root, FlockFx.crow(), CROW, runs, size, {"flap": 0.7, "tail": 0.2, "thick": 0.6})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var chest := Vector3(0, 1.1 * sc, 0)
	match rec.ground:
		"peck_tracks":
			_smoke(root, PuffFx.ring(6, 0.35 * sc, 0.6 * sc, 1.5, 0.5), 0.45, 0.4)
			_feathers(root, 5, chest, 1.8)
		"scatter_down":
			# She goes up in smoke and the flock leaves in every direction.
			_smoke(root, PuffFx.ring(14, 0.45 * sc, 1.25 * sc, 3.0, 1.5), 0.9, 0.72)
			_burst(root, 16, chest, 2.7 * sc, 1.9 * sc, 0.62 * sc, 0.75)
			_feathers(root, 12, chest, 2.6, 3.0)
			AbilityFx.flash(root, chest, Color(GLOW[1]), 1.6 * sc, 0.16)
		"reform_call":
			_smoke(root, PuffFx.ring(9, 0.4 * sc, 0.9 * sc, 1.8, 1.0), 0.6, 0.6)
			_feathers(root, 7, chest, 1.8)
		"strike_mark":
			# The flock musters over her for the moment before the dive.
			FlockFx.circle(root, FlockFx.crow(), CROW, 10, 1.25 * sc, 1.7 * sc, 1.3 * sc, 0.58 * sc, 0.6, 0.55, {"wide": Vector2(1.7, 0.6), "flap": 0.7})
			_smoke(root, PuffFx.ring(8, 0.5 * sc, 0.9 * sc, 1.6, 0.6), 0.65, 0.5)
		_:
			# What the flock brings back: they close around her as a shield.
			FlockFx.circle(root, FlockFx.crow(), CROW, 7, 1.1 * sc, 1.25 * sc, 1.1 * sc, 0.5 * sc, 0.6, 1.0, {"wide": Vector2(1.9, 1.0), "flap": 0.55, "delay": 0.15})
			StrandFx.up(root, StrandFx.hoop(), GLOW, [[Transform3D(Basis(Vector3.RIGHT, 0.35) * Basis.from_scale(Vector3.ONE * 1.15 * sc), Vector3(0, 1.35 * sc, 0)), 0.3, 0.2 * sc],
				[Transform3D(Basis(Vector3.RIGHT, -0.35) * Basis.from_scale(Vector3.ONE * 1.15 * sc), Vector3(0, 1.35 * sc, 0)), 0.36, 0.2 * sc]], 0.75, {"taper": 0.0, "spin": 5.0, "swell": Vector2(1.5, 1.0)})


## Scatter's buff: some of the flock stays on her, closing in as it ends.
func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	if rec.ground == "scatter_down":
		FlockFx.circle(root, FlockFx.crow(), CROW, 10, 1.15 * sc, 1.2 * sc, 1.5 * sc, 0.55 * sc, 0.8, 1.45, {"wide": Vector2(1.5, 0.55), "flap": 0.65, "delay": 0.1})
	return true


## Three crows wingtip to wingtip, beaks first.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	_wedge(node, w * 0.85, w * 1.3)


## Crows flying in place toward +Z, for a node that does the moving.
func _wedge(node: Node3D, spread: float, size: float) -> void:
	var at := [Vector3(0, 0, spread * 0.7), Vector3(-spread, 0.12, -spread * 0.2), Vector3(spread, -0.06, -spread * 0.35)]
	var runs := []
	var trails := []
	for p: Vector3 in at:
		runs.append([p, p + Vector3(0, 0, 3), p + Vector3(0, 0, 6), 0.0, 60.0])
		trails.append([p - Vector3(0, 0, size * 0.1), Vector3(0, 0, -size * 2.6), size * 0.36, 0.0])
	FlockFx.fly(node, FlockFx.crow(), CROW, runs, size, {"life": 60.0, "bob": 0.0, "strength": 0.0, "flap": 0.6})
	RayFx.light(node, GLOW, trails, 60.0, {"tip": 0.95, "taper": 0.8, "flow": 5.0}).power = 0.8


## Flock Strike's dash comes after its wind-up, so nothing else asks for a trail.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground == "strike_mark" and not ev.get("dash", false):
		dash(u, rec)


## Flock Strike's dive: she flies at the point of the flock.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "strike_mark":
		return false
	var f := Dive.new()
	f.target = u
	f.offset = Vector3(0, 1.1, 0)
	f.until_not_dashing = true
	f.max_time = 1.5
	f.linger = 0.35
	f.face_motion = true
	if not AbilityFx.spawn_into_world(f, u.global_position + f.offset):
		return true
	_wedge(f, 0.85, 0.75)
	RayFx.light(f, GLOW, [[Vector3(0, -0.2, 0.2), Vector3(0, 0, -3.4), 1.0, 0.0]], 60.0, {"tip": 0.95, "taper": 0.7, "flow": 5.0}).power = 0.7
	AbilityFx.particles(f, {"tex": "smoke", "col": Color(SMOKE[0], 0.7), "add": false, "amount": 22, "life": 0.55, "speed": 0.4, "spread": 180.0, "size": 0.8, "world": true, "grow": 1.6})
	f.look()
	return true


## Rides on the dive, unseen while she is. The cast comes a moment before she
## leaves the deck, so it waits for her.
class Dive extends AbilityFx.Follow:
	const WIND_UP := 0.8
	var _waited := 0.0
	var _off := false

	func _process(delta: float) -> void:
		if not _off:
			_waited += delta
			_off = AbilityFx._ok(target) and target.get("dashing") == true
			if not _off:
				if _waited > WIND_UP or not AbilityFx._ok(target):
					queue_free()
				return
			global_position = target.global_position + offset
		super(delta)
		if not _done:
			look()

	func look() -> void:
		visible = _off and AbilityFx.viewer_sees(target)
		for c in get_children():
			if c is CPUParticles3D:
				c.emitting = visible


## The flock that stays on the target (Construct "flock").
func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if rec.ground != "strike_mark":
		return false
	var life: float = maxf(thing.duration, 0.5) + 0.25
	FlockFx.circle(root, FlockFx.crow(), CROW, 13, 1.35, 1.25, 1.7, 0.6, 0.62, life, {"wide": Vector2(0.5, 1.15), "flap": 0.65, "tail": 0.24})
	_smoke(root, PuffFx.ring(9, 0.95, 0.9, 0.9, 0.5), life, 0.4)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	match rec.ground:
		"peck_tracks":
			_burst(root, 3, Vector3.ZERO, 1.5 * sc, 2.0, 0.5 * sc, 0.5)
			_feathers(root, 4, Vector3.ZERO, 2.4)
			_pecks(root, sc, 3, 0.9)
		"reform_call":
			# The whole flock arrives with her, from the way she came.
			if AbilityFx._ok(src) and AbilityFx.viewer_sees(src):
				var to: Vector3 = src.global_position + Vector3(0, 1.1, 0) - root.global_position
				var back: Vector3 = (src.global_position - u.global_position) * Vector3(1, 0, 1)
				if back.length() < 0.05:
					back = Vector3.FORWARD
				_gather(root, 18, to + back.normalized() * 4.2, to, 1.5, 0.62, 0.42)
			_pecks(root, sc, 5, 1.3)
			_feathers(root, 8, Vector3.ZERO, 2.6)
			_smoke(root, [[Vector3(0.5, -0.5, 0), Vector3(1.8, 0.8, 0), 1.0 * sc, 0.0], [Vector3(-0.5, -0.5, 0), Vector3(-1.8, 0.9, 0), 1.0 * sc, 0.02], [Vector3(0, -0.3, -0.4), Vector3(0, 1.4, -0.8), 1.2 * sc, 0.0]], 0.6, 0.5)
		"strike_mark":
			# Each pass, a pair of crows cuts straight through.
			var turn := RiseFx.odd(int(root.get_instance_id() % 97)) * TAU
			var runs := []
			for i in 2:
				var way := Basis(Vector3.UP, turn + 1.9 * i) * Vector3(1, 0, 0) * 2.3 * sc
				runs.append([way + Vector3(0, 0.9, 0), Vector3(0, -0.6, 0), -way + Vector3(0, 1.1, 0), 0.03 * i, 0.32])
			FlockFx.fly(root, FlockFx.crow(), CROW, runs, 0.75 * sc, {"flap": 0.3, "tail": 0.26, "thick": 0.8, "strength": 1.3})
			_pecks(root, sc, 4, 1.25)
			_feathers(root, 5, Vector3.ZERO, 2.8)


## Beak strikes: short bright slashes across the body.
func _pecks(root: Node3D, sc: float, count: int, size: float) -> void:
	var cuts := []
	for i in count:
		var a := 2.39996 * i + 0.6
		var way := Basis(Vector3.RIGHT, -0.6) * Vector3(cos(a), sin(a), 0)
		var at := Vector3(RiseFx.odd(i * 3) - 0.5, RiseFx.odd(i * 5) - 0.5, 0.35) * 0.7 * sc
		cuts.append([at - way * size * 0.5 * sc, way * size * sc, 0.2 * sc, 0.035 * i])
	RayFx.light(root, GLOW, cuts, 0.22, {"tip": 0.9, "taper": 0.9})


## Flock Mark goes off: the crows on the target burst up and fly home to her.
func struck(ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	if str(ev.get("pe", "")) != "flock_pop":
		return false
	var sc := AbilityFx._scale(target)
	var chest := Vector3(0, 1.1 * sc, 0)
	_smoke(root, PuffFx.ring(8, 0.4 * sc, 0.9 * sc, 2.0, 1.2), 0.6, 0.55)
	_feathers(root, 10, chest, 2.6, 3.0)
	_burst(root, 5, chest, 1.7 * sc, 1.8, 0.55 * sc, 0.55)
	AbilityFx.flash(root, chest, Color(GLOW[1]), 1.6 * sc, 0.18)
	if AbilityFx.viewer_sees(u):
		_gather(root, 9, chest, u.global_position - target.global_position + Vector3(0, 1.1, 0), 1.3, 0.55, 0.5)
	return true
