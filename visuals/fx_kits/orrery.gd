extends FxKit
## Orrery's effects: brass rings that swing shut like a sky machine, with
## starlight running along them.

const BRASS := ["A8660F", "FFCE63", "FFF3D0"]
const STAR := ["5A34D8", "B093FF", "F6F0FF"]

static var _metal: StandardMaterial3D
static var _rings := {}


func _init() -> void:
	shader = preload("res://visuals/fx_kits/orrery.gdshader")
	grounds = ["model", "set_orbit", "align", "gears", "grand_orrery"]
	shapes = ["planet"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.key:
		"orrery:Q":
			_machine(root, Vector3(0, 1.15 * sc, 0), 0.75 * sc, 2, 0.6, Vector2(0.3, 1.0))
		"orrery:W":
			# The line they fall into, standing over her.
			RayFx.light(root, STAR, [RayFx.column(Vector3(0, 0, -0.2), 0.55 * sc, 8.0)], 0.5, {"flow": 6.0, "floor": 0.8 * sc})
			_track(root, 1.15 * sc, 1.35, 0.6, 9.0)
		"orrery:E":
			_track(root, 1.15 * sc, 1.35, 1.1, 11.0)
			_machine(root, Vector3(0, 1.1 * sc, 0), 1.3 * sc, 2, 0.9, Vector2(0.6, 1.0), 9.0)
		"orrery:R":
			# The whole machine unfolds over her.
			_machine(root, Vector3(0, 1.7 * sc, -0.1), 1.9 * sc, 4, 1.35, Vector2(0.15, 1.0), 2.6)
			OrbFx.hang(root, OrbFx.SUN, BRASS, [[Vector3(0, 3.0 * sc, -0.4), 0.34 * sc, 0.1]], 1.15, {"dawn": 0.2, "dusk": 0.4, "boil": 0.6})
			RayFx.light(root, STAR, [RayFx.column(Vector3(0, 0, -0.2), 1.1 * sc, 9.0)], 0.7, {"flow": 3.0, "floor": 1.3 * sc})
			StrandFx.up(root, StrandFx.helix(1.4, 0.35), STAR, [[Transform3D(Basis.from_scale(Vector3(1.7, 2.8, 1.7) * sc), Vector3.ZERO), 0.0, 0.3],
				[Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(1.7, 2.8, 1.7) * sc), Vector3.ZERO), 0.0, 0.3]], 0.95, {"spin": 3.0, "wisp": 0.3})
			_stars(root, 1.2 * sc, 34)
		_:
			_track(root, 0.95 * sc, 1.2, 0.6, 5.0)


## Set Orbit and Grand Orrery on an ally: rings swing shut around them.
func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	if rec.key == "orrery:Q" and rec.cue == "shielded":
		var held := AbilityFx.attach_root(u, 1.7)
		if held != null:
			_machine(held, Vector3(0, 1.1 * sc, 0), 1.12 * sc, 3, 1.6, Vector2(1.9, 1.0), 3.0)
		StrandFx.up(root, StrandFx.helix(1.0, 0.8), STAR, [[Transform3D(Basis.from_scale(Vector3(0.95, 2.1, 0.95) * sc), Vector3.ZERO), 0.0, 0.3]], 0.6, {"spin": 6.0, "wisp": 0.3})
		_stars(root, 0.8 * sc, 14)
	elif rec.key == "orrery:R":
		_track(root, 1.15 * sc, 1.35, 1.0, 5.0)
		_stars(root, 0.8 * sc, 14)
	else:
		_track(root, 1.15 * sc, 1.35, 0.8, 9.0)
	if u != src and AbilityFx._ok(src) and AbilityFx._ok(u):
		StrandFx.cord(src, u, 0.45, STAR, [], 0.26)
	return true


## One of her worlds on its way: a lit ball in a brass ring, trailing starlight.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var back := Vector3.FORWARD
	OrbFx.hang(node, OrbFx.MOON, STAR, [[Vector3.ZERO, w * 0.46, 0.0, 0.9]], 60.0, {"dawn": 0.03, "reach": 2.2})
	var ring := AbilityFx._mesh(node, _torus(0.09), _brass(), Vector3.ZERO, Vector3(24, 0, 18))
	ring.scale = Vector3.ONE * w * 0.85
	FlameFx.light(node, STAR, [[Vector3.ZERO, w * 1.25, w * 3.2, 0.0, back], [Vector3(w * 0.2, 0.05, 0), w * 0.7, w * 2.2, 0.0, back], [Vector3(-w * 0.2, 0.05, 0), w * 0.7, w * 2.5, 0.0, back]], 60.0)
	AbilityFx.particles(node, {"tex": "star", "col": Color(1.6, 1.4, 2.0, 1.0), "sphere": w * 0.35, "amount": 14, "life": 0.5, "speed": 0.4, "spread": 180.0, "size": 0.13, "world": true})


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.key != "orrery:W" and rec.key != "orrery:E":
		return
	# The world breaks on them.
	StrandFx.up(root, StrandFx.hoop(), STAR, [[Transform3D(Basis(Vector3.RIGHT, 0.6) * Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3.ZERO), 0.0, 0.3],
		[Transform3D(Basis(Vector3.BACK, 1.0) * Basis.from_scale(Vector3.ONE * 0.8 * sc), Vector3.ZERO), 0.03, 0.22]], 0.4, {"swell": Vector2(0.2, 1.0), "taper": 0.0})
	TossFx.fling(root, TossFx.shard(), Color("4A3590"), Color("D8C4FF"), 8, Vector3.ZERO, {"up": 3.0, "out": 3.0, "size": 0.2})
	PuffFx.burst(root, Color("4B3A96"), Color("CDBBFF"), PuffFx.ring(6, 0.3 * sc, 0.65 * sc, 1.6, 0.5), 0.5, 0.45, {"glow": 0.4})


# ----------------------------------------------------------------- pieces

## `count` brass rings, one inside the other, each turning about its own axis
## with starlight in its groove. They go from swell.x to swell.y of `r` as they
## open (or close), and shrink away at the end.
func _machine(root: Node3D, at: Vector3, r: float, count: int, life: float, swell: Vector2, rate := 4.0) -> void:
	var hub := Node3D.new()
	hub.position = at
	hub.scale = Vector3.ONE * swell.x
	root.add_child(hub)
	for i in count:
		var tilt := Node3D.new()
		tilt.rotation = Vector3(0.35 + 0.75 * i, 1.1 * i, 0.25 - 0.5 * i)
		hub.add_child(tilt)
		var spin := Turn.new()
		spin.rate = rate * (1.0 if i % 2 == 0 else -0.8)
		tilt.add_child(spin)
		var far := r * (1.0 - 0.13 * i)
		var ring := AbilityFx._mesh(spin, _torus(0.05), _brass(), Vector3.ZERO, Vector3.ZERO)
		ring.scale = Vector3(far, far, far)
		StrandFx.up(spin, StrandFx.hoop(), STAR if i % 2 == 0 else BRASS, [[Transform3D(Basis.from_scale(Vector3.ONE * far * 1.03), Vector3.ZERO), 0.0, 0.2]], life,
			{"taper": 0.0, "beads": 3.0, "bead_speed": 0.6, "bead_power": 1.6, "strength": 0.75})
		# A world on every ring.
		var bead := AbilityFx._mesh(spin, _ball(), _brass(), Vector3(far, 0, 0), Vector3.ZERO)
		bead.scale = Vector3.ONE * (0.08 + 0.03 * (i % 3)) * maxf(r, 0.8)
	var tw := hub.create_tween()
	tw.tween_property(hub, "scale", Vector3.ONE * swell.y, minf(0.32, life * 0.4)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(maxf(life - 0.32 - 0.2, 0.0))
	tw.tween_property(hub, "scale", Vector3.ONE * 0.02, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(hub.queue_free)


## Worlds running around their orbit so fast that they draw it.
func _track(root: Node3D, r: float, high: float, life: float, rate: float) -> void:
	var spin := AbilityFx.Spin.new()
	spin.rate = rate
	spin.position = Vector3(0, high, 0)
	root.add_child(spin)
	var runs := []
	for i in 3:
		runs.append([Transform3D(Basis(Vector3.UP, TAU * i / 3.0) * Basis(Vector3.BACK, 0.12) * Basis.from_scale(Vector3.ONE * r), Vector3.ZERO), 0.0, 0.34])
	StrandFx.up(spin, StrandFx.arc(1.5), STAR, runs, life, {"wisp": 0.25, "swell": Vector2(0.8, 1.05)})
	StrandFx.up(root, StrandFx.hoop(), BRASS, [[Transform3D(Basis.from_scale(Vector3.ONE * r), Vector3(0, high, 0)), 0.0, 0.13]], life, {"taper": 0.0, "swell": Vector2(0.8, 1.05)})


func _stars(root: Node3D, r: float, count: int) -> void:
	AbilityFx.particles(root, {"tex": "star", "col": Color(1.7, 1.5, 2.0, 1.0), "sphere": r, "pos": Vector3(0, 1.1, 0), "amount": count, "life": 0.8,
		"speed": 0.8, "dir": Vector3.UP, "spread": 60.0, "size": 0.16, "once": true})


## Basic attack: a small ringed world with a moon of its own.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	OrbFx.hang(node, OrbFx.MOON, STAR, [[Vector3.ZERO, 0.15, 0.0, 0.9]], HandShots.FLIGHT, {"dawn": 0.02, "reach": 2.0})
	AbilityFx._mesh(node, _torus(0.12), _brass(), Vector3.ZERO, Vector3(24, 0, 18)).scale = Vector3.ONE * 0.27
	var spin := AbilityFx.Spin.new()
	spin.axis = Vector3.UP
	spin.rate = 12.0
	node.add_child(spin)
	AbilityFx._mesh(spin, _ball(), _brass(), Vector3(0.36, 0.04, 0), Vector3.ZERO).scale = Vector3.ONE * 0.055
	HandShots.streak(node, STAR, 0.95, 0.28)
	HandShots.threads(node, BRASS, 2, 0.15, 0.7, 0.08, {"wriggle": 0.0})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, BRASS, 0.3, 0.26)
	HandShots.hoop(f, STAR, 0.2, 0.26, 0.18, 0.1, 0.03)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	# Its orbits spring open round the target.
	for i in 3:
		StrandFx.up(root, StrandFx.hoop(), BRASS if i % 2 == 0 else STAR, [[Transform3D(Basis(Vector3.UP, 1.1 * i) * Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3.ONE * (0.36 + 0.1 * i)), Vector3.ZERO), 0.03 * i, 0.1]],
			0.36, {"swell": Vector2(0.3, 1.0), "taper": 0.0, "beads": 1.0, "bead_speed": 4.0, "bead_power": 1.4})
	HandShots.burst(root, STAR, 6, 0.5, 0.12, 0.26, -0.6)
	AbilityFx.particles(root, {"tex": "star", "col": Color(1.7, 1.5, 2.0), "sphere": 0.15, "amount": 7, "life": 0.5, "speed": 1.8, "spread": 180.0, "size": 0.13, "once": true})



## Turns a ring about a line across it, so the ring itself tumbles.
class Turn extends Node3D:
	var rate := 4.0

	func _process(delta: float) -> void:
		rotate_object_local(Vector3.RIGHT, delta * rate * 0.6)
		rotate_object_local(Vector3.UP, delta * rate)


static func _brass() -> StandardMaterial3D:
	if _metal == null:
		_metal = StandardMaterial3D.new()
		_metal.albedo_color = Color("C98F35")
		_metal.metallic = 0.35
		_metal.roughness = 0.38
		_metal.emission_enabled = true
		_metal.emission = Color("7A4C10")
		_metal.emission_energy_multiplier = 0.55
	return _metal


## A ring one unit in radius, `thick` through.
static func _torus(thick: float) -> TorusMesh:
	if not _rings.has(thick):
		var ring := TorusMesh.new()
		ring.inner_radius = 1.0 - thick * 0.5
		ring.outer_radius = 1.0 + thick * 0.5
		ring.rings = 48
		ring.ring_segments = 6
		_rings[thick] = ring
	return _rings[thick]


static func _ball() -> SphereMesh:
	if not _rings.has("ball"):
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = 14
		ball.rings = 7
		_rings["ball"] = ball
	return _rings["ball"]
