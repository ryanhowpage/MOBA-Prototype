extends FxKit
## Strafe's effects: two hot guns. The right one burns orange and the left
## one cyan, and everything Strafe does throws brass, sparks and gun smoke.

## Halo, body and heart of each gun's fire.
const RIGHT := ["B4480A", "FFA21E", "FFF1C0"]
const LEFT := ["12708F", "A8ECFF", "FFFFFF"]
const BRASS := Color("C99A4A")
const MAG := Color("3A3F4A")
const DUST := [Color("37322F"), Color("A79C90")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/strafe.gdshader")
	grounds = ["slide_step", "hot_mags", "pin_down", "overclock", "twin_rhythm", "tally", "true_shot"]
	shapes = ["twin_rounds"]


func _brass(root: Node3D, count: int, at: Vector3, up: float, size := 0.26, side := 0.0, delay := 0.0) -> void:
	TossFx.fling(root, TossFx.casing(), BRASS, Color(RIGHT[1]), count, at,
		{"size": size, "out": 2.0, "up": up, "life": 0.95, "heat": 0.35, "metal": 0.35, "delay": delay, "aim": Vector3(side, 0, -0.25) if side != 0.0 else Vector3.ZERO})


## Spent magazines, dropped hot.
func _mags(root: Node3D, sc: float) -> void:
	var mag := AbilityFx._box(Vector3(0.26, 1.0, 0.4))
	for s in [-1.0, 1.0]:
		TossFx.fling(root, mag, MAG, Color(LEFT[1] if s > 0.0 else RIGHT[1]), 1, Vector3(s * 0.4, 1.0, 0.25) * sc,
			{"size": 0.36 * sc, "out": 1.4, "up": 2.4, "life": 1.1, "heat": 0.5, "metal": 0.4, "spin": 6.0, "aim": Vector3(s, 0, 0)})


## The right gun's fire, licking up from `at`.
func _fire(root: Node3D, at: Vector3, wide: float, tall: float, life: float, way := Vector3(-0.3, 1, 0.1)) -> void:
	FlameFx.light(root, RIGHT, [[at, wide, tall, 0.0, way.normalized()], [at - Vector3(0, 0, 0.08), wide * 0.6, tall * 0.65, 0.05, (way + Vector3(-0.35, 0, -0.2)).normalized()]], life)


## The left gun's lightning: forks that jump out of `at` over and over for
## `life`, and ions drifting up.
func _volts(root: Node3D, at: Vector3, reach: float, life: float, count := 4, way := Vector3.ZERO) -> void:
	var spans := []
	var waves := maxi(int(life / 0.24), 1)
	for w in waves:
		for i in count:
			var a := TAU * (i + 0.5 * RiseFx.odd(w * 5 + i)) / count + 1.7 * w
			var out := Vector3(cos(a), 0.55 + 0.6 * RiseFx.odd(w + i * 3), sin(a)) * reach * 0.6 + way * reach
			var elbow := at + out * 0.55 + Vector3(0, 0.12, 0) * (1 if i % 2 == 0 else -1)
			spans.append(PilotFx.span(at, elbow, 0.24 * w + 0.02 * i, 0.15))
			spans.append(PilotFx.span(elbow, at + out, 0.24 * w + 0.02 * i, 0.12))
			spans.append(PilotFx.span(elbow, elbow + out.cross(Vector3.UP) * 0.35 + Vector3(0, 0.12, 0), 0.24 * w + 0.03 * i, 0.09))
	PilotFx.arcs(root, LEFT, spans, 0.26, 0.2)
	AbilityFx.particles(root, {"tex": "dot", "col": Color(LEFT[1]), "pos": at, "sphere": reach * 0.45, "dir": Vector3.UP, "spread": 25.0, "speed": 0.9,
		"amount": 12, "life": 0.6, "size": 0.09, "once": life < 0.7})


## Fire on the right gun and lightning on the left. The lightning is renewed
## as it goes, so a long buff never holds more than a few forks at a time.
func _hands(root: Node3D, sc: float, big: float, life: float) -> void:
	_fire(root, Vector3(-0.42, 0.95, 0.4) * sc, 0.55 * big * sc, 1.15 * big * sc, life)
	var crackle := func(at: Node3D, _n: int) -> void:
		_volts(at, Vector3(0.42, 1.0, 0.4) * sc, 0.75 * big * sc, 0.6, 3)
	if life < 0.8:
		crackle.call(root, 0)
	else:
		PilotFx.beat(root, 0.5, life, 0.9, crackle)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"slide_step":
			_mags(root, sc)
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(9, 0.4 * sc, 0.75 * sc, 2.8, 0.5), 0.8, 0.5)
		"hot_mags":
			_mags(root, sc)
			_hands(root, sc, 1.25, 0.6)
			_brass(root, 8, Vector3(0, 1.1, 0.2) * sc, 4.5)
		"pin_down":
			_brass(root, 5, Vector3(0, 1.1, 0.2) * sc, 4.5, 0.28)
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(8, 0.5 * sc, 0.7 * sc, 2.6, 0.4), 0.75, 0.45)
		"overclock":
			# Both guns let go at once: a thread of fire and a thread of
			# lightning wind up around each other, and brass rains.
			for s in [-1.0, 1.0]:
				var at := PI if s > 0.0 else 0.0
				StrandFx.up(root, StrandFx.helix(1.5, 0.55), LEFT if s > 0.0 else RIGHT, [[Transform3D(Basis(Vector3.UP, at) * Basis.from_scale(Vector3(0.95, 2.7, 0.95) * sc), Vector3.ZERO), 0.0, 0.3], [Transform3D(Basis(Vector3.UP, at + 0.5) * Basis.from_scale(Vector3(1.05, 2.4, 1.05) * sc), Vector3.ZERO), 0.06, 0.18]],
					0.8, {"spin": 7.0, "draw_time": 0.28, "swell": Vector2(0.85, 1.15), "wriggle": 0.22 if s > 0.0 else 0.0, "wriggle_size": 3.2})
			FlameFx.light(root, RIGHT, [[Vector3(-0.75, 0, -0.1) * sc, 0.9 * sc, 2.1 * sc, 0.0], [Vector3(-0.55, 0, 0.45) * sc, 0.6 * sc, 1.0 * sc, 0.05], [Vector3(-0.45, 0, -0.65) * sc, 0.75 * sc, 1.7 * sc, 0.08]], 0.6)
			_volts(root, Vector3(0.7, 0.1, 0) * sc, 1.5 * sc, 0.65, 4, Vector3(0, 0.5, 0))
			_brass(root, 18, Vector3(0, 1.2, 0) * sc, 6.5, 0.28)
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(11, 0.7 * sc, 0.95 * sc, 3.6, 0.7), 0.95, 0.5)
		"true_shot":
			_hands(root, sc, 1.1, 0.6)
			_brass(root, 11, Vector3(0, 1.2, 0) * sc, 6.0, 0.28)
			StrandFx.up(root, StrandFx.hoop(), RIGHT, [[Transform3D(Basis.from_scale(Vector3(1.0, 1, 1.0) * sc), Vector3(0, 0.3, 0)), 0.0, 0.2], [Transform3D(Basis.from_scale(Vector3(0.8, 1, 0.8) * sc), Vector3(0, 1.0, 0)), 0.08, 0.16]], 0.5, {"swell": Vector2(0.3, 1.1), "taper": 0.0})
		_:
			# A tally: one round flips up off the belt, and each gun answers
			# with a lick of its own.
			_fire(root, Vector3(-0.42, 0.95, 0.35) * sc, 0.35 * sc, 0.75 * sc, 0.4)
			_volts(root, Vector3(0.42, 1.0, 0.35) * sc, 0.5 * sc, 0.4, 3)
			_brass(root, 3, Vector3(0, 1.4, 0.2) * sc, 4.6, 0.28)
			PilotFx.sparks(root, Color(RIGHT[1]), Vector3(0, 1.5, 0.2) * sc, Vector3.ZERO, 7, 2.6, 0.13)


## The barrels stay hot, one burning and one crackling, for as long as Hot
## Mags or Overclock lasts.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if not rec.ground in ["hot_mags", "overclock"]:
		return
	var long := clampf(float(ev.get("dur", 3.0)), 0.5, 14.0)
	var on := PilotFx.held(u, long + 0.6)
	if on != null:
		_hands(on, AbilityFx._scale(u), 0.9 if rec.ground == "overclock" else 0.7, long)


## Slide Step: boots grind sparks off the deck, a furrow of fire on each side.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "slide_step":
		return false
	var f := PilotFx.dash(u, 0.12)
	if f == null:
		return true
	FlameFx.light(f, RIGHT, [[Vector3(-0.3, 0, 0.35), 0.55, 1.4, 0.0, Vector3(-0.35, 0.45, -1).normalized()], [Vector3(-0.27, 0, 0.3), 0.4, 1.9, 0.0, Vector3(-0.1, 0.22, -1).normalized()]], 60.0)
	AbilityFx.particles(f, {"tex": "spark", "col": Color(RIGHT[1]), "pos": Vector3(-0.28, 0.05, 0.2), "dir": Vector3(-0.5, 0.7, -1).normalized(), "spread": 24.0, "speed": 6.5,
		"gravity": Vector3(0, -9, 0), "amount": 30, "life": 0.5, "size": 0.17, "world": true})
	AbilityFx.particles(f, {"tex": "dot", "col": Color(LEFT[1]), "pos": Vector3(0.28, 0.1, 0.1), "sphere": 0.2, "dir": Vector3.UP, "spread": 40.0, "speed": 1.4,
		"amount": 26, "life": 0.7, "size": 0.1, "world": true})
	PilotFx.path(f, 0.5, func(root: Node3D, _way: Vector3, n: int) -> void:
		PuffFx.burst(root, DUST[0], DUST[1], [[Vector3(-0.35, 0.12, 0), Vector3(-1.1, 0.7, -0.5), 0.7, 0.0], [Vector3(0.35, 0.12, -0.2), Vector3(0.9, 0.4, -0.4), 0.45, 0.02]], 0.75, 0.38)
		FlameFx.light(root, RIGHT, [[Vector3(-0.3, 0, 0), 0.5, 0.85, 0.0], [Vector3(-0.36, 0, 0.25), 0.35, 0.55, 0.05]], 0.5)
		PilotFx.arcs(root, LEFT, [PilotFx.span(Vector3(0.3, 0.05, -0.3), Vector3(0.36, 0.45, 0), 0.0, 0.14), PilotFx.span(Vector3(0.36, 0.45, 0), Vector3(0.28, 0.05, 0.3), 0.02, 0.14),
			PilotFx.span(Vector3(0.3, 0.05, -0.2), Vector3(0.6, 0.5, 0.1), 0.14, 0.11)], 0.35, 0.25)
		if n % 2 == 1:
			_brass(root, 2, Vector3(-0.2, 0.9, 0), 3.2, 0.26, -1.0), 1.1)
	return true


## Pin Down lands: rounds stitch through whoever it hit and shove them back.
func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	var way := Vector3(0, 0, 1)
	if AbilityFx._ok(src) and AbilityFx._ok(u):
		way = u.global_position - src.global_position
		way.y = 0.0
	var f := PilotFx.aimed(root, way)
	# Fire goes through on the right, lightning forks out on the left.
	RayFx.light(f, RIGHT, [[Vector3(-0.5, 0.25, -1.3) * sc, Vector3(1.1, -0.35, 3.0) * sc, 0.3 * sc, 0.0]], 0.32, {"flow": 18.0, "foot": 0.2, "tip": 0.5, "taper": 0.6})
	FlameFx.light(f, RIGHT, [[Vector3(-0.1, 0, 0.1) * sc, 0.9 * sc, 1.7 * sc, 0.0, Vector3(-0.45, 0.4, 1).normalized()], [Vector3(-0.2, -0.5, 0) * sc, 0.7 * sc, 1.2 * sc, 0.04, Vector3(-0.7, 1, 0.2).normalized()]], 0.42)
	PilotFx.sparks(f, Color(RIGHT[1]), Vector3.ZERO, Vector3(-0.3, 0.5, 1), 16, 7.0)
	_volts(f, Vector3(0.15, 0, 0.1) * sc, 1.3 * sc, 0.5, 5, Vector3(0.35, 0, 0.5))
	if not rec.ground == "pin_down" or not AbilityFx._ok(u):
		return
	# Their heels plow the deck on the way back.
	var skid := AbilityFx.Follow.new()
	skid.target = u
	skid.max_time = 0.32
	if AbilityFx.spawn_into_world(skid, u.global_position):
		PilotFx.path(skid, 0.45, func(at: Node3D, _way: Vector3, _n: int) -> void:
			PuffFx.burst(at, DUST[0], DUST[1], [[Vector3(0.3, 0.15, 0), Vector3(0.9, 0.9, 0), 0.85, 0.0], [Vector3(-0.3, 0.15, 0), Vector3(-0.9, 0.9, 0), 0.8, 0.02]], 0.75, 0.5)
			TossFx.fling(at, TossFx.shard(), Color("59637A"), Color(RIGHT[1]), 3, Vector3(0, 0.1, 0), {"size": 0.24, "out": 1.6, "up": 3.0, "life": 0.7, "heat": 0.3}))


## The basic attack's own look for each gun is drawn where the shots are.
func struck(_ev: Dictionary, _u, _target, _root: Node3D, _rec: Dictionary) -> bool:
	return true


## Pin Down in flight: a burning round and a crackling one, side by side.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var back := Vector3(0, 0, -1)
	var right := Vector3(-w * 0.32, 0, 0)
	RiseFx.up(node, TossFx.casing(), BRASS, Color(RIGHT[2]), [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(0.3, 0.6, 0.3)), right), 0.0]], 60.0, 1.2)
	FlameFx.light(node, RIGHT, [[right, w * 0.9, w * 2.6, 0.0, back], [right, w * 0.5, w * 3.6, 0.0, back]], 60.0)
	var left := -right
	RayFx.light(node, LEFT, [[left + Vector3(0, 0, 0.3), back * 1.3, w * 0.4, 0.0]], 60.0, {"flow": 16.0, "tip": 0.6, "taper": 0.5})
	PilotFx.arcs(node, LEFT, [PilotFx.span(left + Vector3(0, 0, 0.2), left + Vector3(0.1, 0.1, -1.8), 0.0, w * 0.32), PilotFx.span(left, left + Vector3(0.35, 0.2, -1.1), 0.0, w * 0.22), PilotFx.span(left, left + Vector3(0.05, -0.25, -1.2), 0.0, w * 0.22)], 60.0, 0.3)
