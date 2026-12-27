extends FxKit
## Beepis's effects: a courier's railgun built from a buoy capacitor. Cyan
## plasma between two rails, arcs that jump from rung to rung, and an amber
## glow wherever the capacitor lets go.

## Halo, body and heart of what runs between the rails.
const RAIL := ["0B6E9E", "4FEFFF", "F2FFFF"]
const CAP := ["B5540A", "FFB52E", "FFF3C8"]
const SMOKE := [Color("1E2A36"), Color("93AAB8")]
const STEEL := Color("5B6675")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/beepis.gdshader")
	grounds = ["rail_spike", "thruster_burst", "charged_slug", "long_haul", "courier", "courier_second"]


## Two rails of light `far` long running out along +Z, with arcs for rungs.
func _rails(root: Node3D, far: float, apart: float, high: float, life: float, width := 0.2) -> void:
	var rays := []
	for s in [-1.0, 1.0]:
		rays.append([Vector3(s * apart, high, 0.35), Vector3(0, 0, far), width, 0.0])
	RayFx.light(root, RAIL, rays, life, {"flow": 14.0, "foot": 0.05, "tip": 0.45, "taper": 0.35})
	var rungs := []
	var count := maxi(int(far / 0.42), 3)
	for i in count:
		var z := 0.5 + far * 0.86 * i / count
		rungs.append(PilotFx.span(Vector3(-apart, high, z), Vector3(apart, high + 0.1 * RiseFx.odd(i), z + 0.12), 0.025 * i, 0.13))
	PilotFx.arcs(root, RAIL, rungs, life * 0.75, 0.16)


## Lightning running up from the deck to the gun, all around.
func _charge(root: Node3D, count: int, r: float, high: float, life: float, colors := RAIL, gap := 0.04, width := 0.17) -> void:
	var spans := []
	for i in count:
		var a := TAU * i / count + 0.4
		var foot := Vector3(sin(a) * r, 0.05, cos(a) * r)
		var knee := Vector3(sin(a + 0.5) * r * 0.85, high * 0.55, cos(a + 0.5) * r * 0.85)
		spans.append(PilotFx.span(foot, knee, gap * i, width))
		spans.append(PilotFx.span(knee, Vector3(0, high, 0.25), gap * i + 0.03, width * 0.8))
	PilotFx.arcs(root, colors, spans, life, 0.3)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"rail_spike":
			_charge(root, 4, 0.7 * sc, 1.15 * sc, 0.35)
			PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(7, 0.4 * sc, 0.6 * sc, 2.4, 0.5), 0.7, 0.4)
		"thruster_burst":
			FlameFx.light(root, RAIL, FlameFx.ring(6, 0.45 * sc, 0.6 * sc, 0.9 * sc), 0.4)
			PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(12, 0.5 * sc, 0.95 * sc, 3.6, 0.8), 0.95, 0.55)
		"charged_slug":
			# The capacitor dumps into the coils: amber climbs, cyan answers.
			_charge(root, 5, 0.95 * sc, 1.25 * sc, 0.5, CAP, 0.03, 0.2)
			_charge(root, 5, 0.75 * sc, 1.25 * sc, 0.5, RAIL, 0.05, 0.17)
			FlameFx.light(root, CAP, FlameFx.ring(8, 0.7 * sc, 0.7 * sc, 1.5 * sc), 0.55)
			_charge(root, 6, 1.1 * sc, 1.5 * sc, 0.4, RAIL, 0.07, 0.24)
		"long_haul":
			_charge(root, 6, 1.1 * sc, 1.3 * sc, 0.55, CAP, 0.03, 0.24)
			PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(12, 0.8 * sc, 1.1 * sc, 4.4, 0.7), 1.0, 0.55)
			RiseFx.up(root, RiseFx.slab(), STEEL, Color(CAP[1]), RiseFx.ring(8, 0.95 * sc, Vector3(0.5, 0.6, 0.5) * sc, 0.6), 0.7, 0.8, 0.82)
		"courier_second":
			_charge(root, 2, 0.45 * sc, 1.15 * sc, 0.22)
		_:
			# Three beeps: the visor's own signal, climbing over the gun.
			var beeps := []
			for i in 3:
				beeps.append([Transform3D(Basis.from_scale(Vector3(0.62, 1, 0.62) * sc * (1.0 - 0.18 * i)), Vector3(0, (0.7 + 0.42 * i) * sc, 0)), 0.09 * i, 0.15])
			StrandFx.up(root, StrandFx.hoop(), RAIL, beeps, 0.45, {"swell": Vector2(0.55, 1.0), "taper": 0.0, "beads": 4.0, "bead_speed": 3.0})
			_charge(root, 3, 0.6 * sc, 1.2 * sc, 0.4, CAP, 0.09, 0.15)


## The rails fire where the gun points. Long Haul also locks on.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var way := AbilityFx.aim_dir(ev, u)
	var f := PilotFx.aimed(root, way)
	match rec.ground:
		"rail_spike":
			GunShots.at_muzzle(u, root, way, Vector3(0, 1.0, 1.1), 0.05, func(m: Node3D) -> void:
				_rails(m, 2.8, 0.13, 0.0, 0.4, 0.12)
				_muzzle(m, 0.7)
				PilotFx.sparks(m, Color(RAIL[1]), Vector3.ZERO, Vector3(0, 0.25, 1), 16, 8.0, 0.08))
		"long_haul":
			GunShots.at_muzzle(u, root, way, Vector3(0, 1.05, 1.2), 0.09, func(m: Node3D) -> void:
				_rails(m, 4.6, 0.2, 0.0, 0.6, 0.18)
				_muzzle(m, 1.1)
				PilotFx.sparks(m, Color(CAP[1]), Vector3.ZERO, Vector3(0, 0.4, 1), 22, 9.0, 0.1))
			# The kick: hot capacitor gas blown out behind.
			FlameFx.light(f, CAP, [[Vector3(0, 0.9, -0.5), 0.9, 1.9, 0.0, Vector3(0, 0.25, -1).normalized()],
				[Vector3(0.3, 0.7, -0.5), 0.6, 1.3, 0.04, Vector3(0.35, 0.35, -1).normalized()], [Vector3(-0.3, 0.7, -0.5), 0.6, 1.4, 0.03, Vector3(-0.35, 0.35, -1).normalized()]], 0.5)
			_lock(AbilityFx.lock_target(u, Vector3(ev.get("px", root.global_position.x), 0.0, ev.get("pz", root.global_position.z)), float(ev.get("rng", 26.0))))


## Plasma torn off the muzzle: a tongue ahead and one off each side.
func _muzzle(f: Node3D, k: float) -> void:
	var at := Vector3.ZERO
	FlameFx.light(f, RAIL, [[at, 0.8 * k, 1.5 * k, 0.0, Vector3(0, 0.02, 1).normalized()],
		[at, 0.45 * k, 0.85 * k, 0.0, Vector3(1, 0.25, 0.7).normalized()], [at, 0.45 * k, 0.85 * k, 0.0, Vector3(-1, 0.25, 0.7).normalized()],
		[at, 0.4 * k, 0.8 * k, 0.02, Vector3(0, 1, 0.6).normalized()]], 0.3).mat.set_shader_parameter("lean", 0.0)


## The targeting computer: brackets snap shut on whoever the slug will follow.
func _lock(t) -> void:
	if t == null or not AbilityFx.viewer_sees(t):
		return
	var root := AbilityFx.attach_root(t, 0.9)
	if root == null:
		return
	var bracket := StrandFx.sign_of("beepis_lock", [Vector2(-0.5, 0.22), Vector2(-0.5, 0.5), Vector2(-0.22, 0.5)], false)
	var parts := []
	for i in 4:
		var turn := Basis(Vector3.RIGHT, -0.6) * Basis(Vector3.BACK, PI / 2.0 * i)
		parts.append([Transform3D(turn * Basis.from_scale(Vector3.ONE * 1.9), Vector3.ZERO), 0.0, 0.16])
	var held := Node3D.new()
	held.position.y = 1.0
	held.top_level = false
	root.add_child(held)
	held.global_basis = Basis.IDENTITY
	StrandFx.up(held, bracket, CAP, parts, 0.75, {"swell": Vector2(2.0, 1.0), "taper": 0.0})


## The slug in the breech: arcs keep crawling between deck and gun, and the
## capacitor glows through the smoke.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	PilotFx.mortal(root, root.get_parent())
	AbilityFx.particles(root, {"tex": "dot", "col": Color(CAP[1]), "pos": Vector3(0, 0.1, 0), "ring": [0.5 * sc, 0.8 * sc], "ring_axis": Vector3.UP, "dir": Vector3.UP, "spread": 5.0,
		"speed": 2.0, "amount": 24, "life": 0.7, "size": 0.13})
	PilotFx.beat(root, 0.4, life, 0.8, func(at: Node3D, w: int) -> void:
		var spans := []
		for i in 3:
			var a := TAU * (i / 3.0 + 0.37 * w)
			var foot := Vector3(sin(a) * 0.75, 0.05, cos(a) * 0.75) * sc
			spans.append(PilotFx.span(foot, Vector3(sin(a + 1.0) * 0.35, 1.1, cos(a + 1.0) * 0.35) * sc, 0.06 * i, 0.26))
		PilotFx.arcs(at, RAIL if w % 2 == 0 else CAP, spans, 0.4, 0.3), 0.35)


## Two jets and the smoke they lay down. The deck glows where they pass.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "thruster_burst":
		return false
	var f := PilotFx.dash(u, 0.85)
	if f == null:
		return true
	var back := Vector3(0, -0.18, -1).normalized()
	var tongues := []
	for s in [-1.0, 1.0]:
		tongues.append([Vector3(s * 0.24, 0.1, -0.15), 0.62, 2.0, 0.0, back])
		tongues.append([Vector3(s * 0.24, 0.1, -0.15), 0.34, 1.2, 0.0, (back + Vector3(s * 0.2, 0, 0)).normalized()])
	FlameFx.light(f, RAIL, tongues, 60.0)
	RayFx.light(f, RAIL, [[Vector3(0.24, 0.1, 0), back * 1.5, 0.3, 0.0], [Vector3(-0.24, 0.1, 0), back * 1.5, 0.3, 0.0]], 60.0, {"flow": 14.0, "tip": 0.8, "taper": 0.7})
	PilotFx.path(f, 0.55, func(root: Node3D, _way: Vector3, n: int) -> void:
		PuffFx.burst(root, SMOKE[0], SMOKE[1], [[Vector3(0.2, 0.35, 0), Vector3(0.5, 0.5, -0.8), 0.85, 0.0], [Vector3(-0.2, 0.3, -0.2), Vector3(-0.5, 0.3, -0.6), 0.75, 0.03]], 0.85, 0.42)
		if n % 2 == 0:
			FlameFx.light(root, CAP, [[Vector3(0.18, 0, 0), 0.4, 0.5, 0.0], [Vector3(-0.18, 0, 0.1), 0.4, 0.45, 0.04]], 0.4), 1.1)
	return true


## A spike going in: plasma out of the far side, arcs crawling over whoever
## it hit, splinters of rail.
func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	var big: bool = rec.ground == "long_haul"
	var k := (1.55 if big else 1.0) * sc
	var way := Vector3(0, 0, 1)
	if AbilityFx._ok(src) and AbilityFx._ok(u):
		way = u.global_position - src.global_position
		way.y = 0.0
	var f := PilotFx.aimed(root, way)
	FlameFx.light(f, RAIL, [[Vector3(0, 0, 0.1), 0.8 * k, 1.8 * k, 0.0, Vector3(0, 0.12, 1).normalized()],
		[Vector3(0, 0.1, 0), 0.5 * k, 1.1 * k, 0.03, Vector3(0.6, 0.6, 0.7).normalized()], [Vector3(0, 0.1, 0), 0.5 * k, 1.1 * k, 0.03, Vector3(-0.6, 0.6, 0.7).normalized()]], 0.4)
	var spans := []
	for i in (8 if big else 5):
		var a := TAU * i / (8.0 if big else 5.0)
		spans.append(PilotFx.span(Vector3(sin(a) * 0.55, -0.9, cos(a) * 0.55) * k, Vector3(sin(a + 1.4) * 0.4, 0.55, cos(a + 1.4) * 0.4) * k, 0.03 * i, 0.15))
	PilotFx.arcs(f, RAIL, spans, 0.5, 0.35)
	TossFx.fling(f, TossFx.shard(), STEEL, Color(RAIL[1]), 10 if big else 6, Vector3(0, 0, 0.2),
		{"size": 0.28 * k, "out": 3.6, "up": 3.4, "aim": Vector3(0, 0, 1), "life": 0.7, "heat": 1.0, "metal": 0.5, "deck": -0.95 * sc})
	if big:
		FlameFx.light(root, CAP, FlameFx.ring(7, 0.55 * k, 0.6 * k, 1.0 * k).map(func(t: Array) -> Array: return [t[0] - Vector3(0, 0.95 * sc, 0), t[1], t[2], t[3]]), 0.5)
		PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(8, 0.4 * k, 0.8 * k, 2.6, 0.6).map(func(p: Array) -> Array: return [p[0] - Vector3(0, 0.95 * sc, 0), p[1], p[2], p[3]]), 0.85, 0.5)


## Courier's Rhythm: the charge is all on Beepis. The second round shows a
## small muzzle flash and its spark on the target.
func struck(ev: Dictionary, u, _target, root: Node3D, _rec: Dictionary) -> bool:
	if ev.get("pe", "") != "double_shot_fire":
		return true
	if not AbilityFx.viewer_sees(u):
		# Shot from the fog: only the spark on the target shows.
		PilotFx.sparks(root, Color(RAIL[1]), Vector3(0, 1.0, 0), Vector3.ZERO, 8, 5.0, 0.13)
		return true
	var way: Vector3 = root.global_position - u.global_position
	var m := AbilityFx.spawn_root(Vector3(u.global_position.x, 0, u.global_position.z), 0.6)
	if m != null:
		GunShots.at_muzzle(u, m, way, Vector3(0.2, 1.05, 0.9), 0.0, func(f: Node3D) -> void: _muzzle(f, 0.45))
	PilotFx.sparks(root, Color(RAIL[1]), Vector3(0, 1.0, 0), way, 8, 5.0, 0.13)
	return true
