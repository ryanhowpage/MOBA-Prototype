extends FxKit
## Quasar's effects: a hungry core. Black holes with bright discs, light bent
## around them, and jets that burst from the middle.

## Outer glow, the disc, the hottest light.
const CORE := ["5A1FC0", "B57CFF", "FFF6FF"]
const GAS := ["2C1B4A", "9C7BD6"]
## Where her core sits.
const CHEST := Vector3(0, 1.2, 0)


func _init() -> void:
	shader = preload("res://visuals/fx_kits/quasar.gdshader")
	grounds = ["feed", "jet_pulse", "lens", "recoil", "jets"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"jet_pulse":
			_infall(root, CHEST * sc, 1.5 * sc, 0.4, 3)
		"lens":
			_infall(root, CHEST * sc, 1.2 * sc, 0.45, 2)
		"recoil":
			# warn() and land() draw the blast she leaves from.
			_infall(root, CHEST * sc, 0.9 * sc, 0.25, 2)
		"jets":
			_infall(root, CHEST * sc, 2.4 * sc, 0.5, 5)
		_:
			_feed(root, rec.get("cue", ""), sc)


## Feed: light spirals into her core with each charge, twin jets burst from it
## when it is full, and the next spell lets it go.
func _feed(root: Node3D, cue: String, sc: float) -> void:
	var at := CHEST * sc
	match cue:
		"core_full":
			QuasarCoreFx.open(root, at + Vector3(0, 0.75 * sc, -0.25), 1.7 * sc, CORE, 0.95, {"open": 0.15})
			RayFx.light(root, CORE, [[at + Vector3(0, 0.8 * sc, -0.25), Vector3(0.5, 2.6, -0.2) * sc, 0.55 * sc, 0.08], [at + Vector3(0, 0.6 * sc, -0.25), Vector3(-0.4, -1.8, 0.1) * sc, 0.45 * sc, 0.08]], 0.7, {"tip": 0.75, "taper": 0.45, "flow": -7.0})
			_infall(root, at, 1.6 * sc, 0.5, 4)
		"core_spent":
			StrandFx.up(root, StrandFx.hoop(), CORE, [[Transform3D(Basis(Vector3.RIGHT, 0.35) * Basis.from_scale(Vector3.ONE * 1.7 * sc), at), 0.0, 0.45]], 0.4, {"swell": Vector2(0.15, 1.0), "taper": 0.0})
			AbilityFx.flash(root, at, Color(CORE[2]), 1.1 * sc, 0.2)
		_:
			_infall(root, at, 1.15 * sc, 0.5, 3)


## Streams of light that spiral in to `at`.
func _infall(root: Node3D, at: Vector3, r: float, life: float, count: int) -> void:
	var arms := []
	for i in count:
		var lean := Basis(Vector3(cos(i * 2.1), 0, sin(i * 2.1)), 0.35)
		arms.append([Transform3D(lean * Basis(Vector3.UP, TAU * i / count) * Basis.from_scale(Vector3.ONE * r), at), 0.03 * i, 0.32])
	StrandFx.up(root, _spiral(), CORE, arms, life, {"spin": 9.0, "swell": Vector2(1.0, 0.12), "beads": 2.0, "bead_speed": 2.0})


## Recoil: the hole opens where she stood...
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	QuasarCoreFx.open(tel, Vector3(0, 0.9, 0), area.radius * 1.3, CORE, area.delay + 0.4, {"open": maxf(area.delay * 0.8, 0.05), "speed": 5.0})
	_infall(tel, Vector3(0, 0.8, 0), area.radius, area.delay + 0.15, 4)


## ...and lets everything go: jets up and down its axis, light and gas all round.
func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	QuasarCoreFx.open(root, Vector3(0, 0.9, 0), r * 1.35, CORE, 0.42, {"open": 0.02, "shut": 0.3, "speed": 6.0})
	var rays := [RayFx.column(Vector3(0, 0.7, 0), 0.95, 4.4, 0.0, Vector3(0.7, 0, -0.5))]
	for i in 11:
		var a := TAU * (i + 0.5 * RiseFx.odd(i * 3)) / 11.0
		rays.append([Vector3(0, 0.55, 0), Vector3(sin(a), 0.16 + 0.22 * RiseFx.odd(i * 5), cos(a)) * r * (0.78 + 0.2 * RiseFx.odd(i * 7)), 0.5, 0.03 * RiseFx.odd(i)])
	RayFx.light(root, CORE, rays, 0.45, {"foot": 0.02, "tip": 0.7, "taper": 0.55, "flow": -8.0, "floor": r * 0.75})
	PuffFx.burst(root, Color(GAS[0]), Color(GAS[1]), PuffFx.ring(14, r * 0.4, r * 0.5, 4.6, 1.0, 0.03), 0.8, 0.4, {"glow": 0.5})
	StrandFx.up(root, StrandFx.hoop(), CORE, [[Transform3D(Basis.from_scale(Vector3(r * 0.95, 1, r * 0.95)), Vector3(0, 0.3, 0)), 0.0, 0.5]], 0.45, {"swell": Vector2(0.2, 1.0), "taper": 0.0})
	AbilityFx.particles(root, {"tex": "spark", "col": Color(rec.color).lightened(0.3), "pos": Vector3(0, 0.6, 0), "once": true, "amount": 26, "life": 0.55, "speed": r * 3.0, "spread": 180.0, "gravity": Vector3.ZERO, "damping": 4.0, "size": 0.1})


func _lens_offset(ev: Dictionary, u) -> Vector3:
	var aim := AbilityFx.aim_dir(ev, u)
	if not ev.has("px") or not ev.has("pz"):
		return aim * 1.25
	var offset := Vector3(ev.px - u.global_position.x, 0.0, ev.pz - u.global_position.z).limit_length(float(ev.get("rng", 8.0)))
	return offset if Game.viewer_sees_landing(u.team, u.global_position + offset) else aim * 1.25


## Recoil throws her backward: light closes up around her where she stops.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground == "recoil":
		var a := Arrival.new()
		a.kit = self
		a.unit = u
		a.from = Vector3(u.global_position.x, 0.0, u.global_position.z)
		AbilityFx.spawn_into_world(a, a.from)
	elif rec.ground == "lens":
		# Light runs out to where the lens opens.
		var to := _lens_offset(ev, u)
		if to.length() > 0.6:
			RayFx.light(_root, CORE, [[CHEST, to, 0.4]], 0.3, {"tip": 0.1, "taper": 0.0})


func _arrive(root: Node3D, sc: float) -> void:
	_infall(root, CHEST * sc, 2.0 * sc, 0.5, 5)
	StrandFx.up(root, StrandFx.hoop(), CORE, [[Transform3D(Basis.from_scale(Vector3(1.5, 1, 1.5) * sc), Vector3(0, 0.25, 0)), 0.0, 0.4], [Transform3D(Basis.from_scale(Vector3(1.2, 1, 1.2) * sc), Vector3(0, 1.3, 0)), 0.06, 0.3]], 0.45, {"swell": Vector2(1.0, 0.25), "taper": 0.0})
	PuffFx.burst(root, Color(GAS[0]), Color(GAS[1]), PuffFx.ring(8, 0.8 * sc, 0.8, -1.5, 1.0), 0.55, 0.3, {"glow": 0.5})


## The beams and the lens.
func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if thing is BeamEffect:
		var j := Jet.new()
		j.beam = thing
		j.kit = self
		j.rec = rec
		root.add_child(j)
		return true
	if thing is LensEffect:
		var l := Lens.new()
		l.lens = thing
		l.kit = self
		l.rec = rec
		root.add_child(l)
		return true
	return false


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground in ["jet_pulse", "recoil"]:
		StrandFx.up(root, StrandFx.hoop(), CORE, [[Transform3D(Basis(Vector3.RIGHT, 0.6) * Basis.from_scale(Vector3.ONE * 1.1 * sc), Vector3.ZERO), 0.0, 0.32]], 0.32, {"swell": Vector2(0.2, 1.0), "taper": 0.0})


static var _arm: ArrayMesh

## One arm of a galaxy, lying flat: from the rim of a unit circle in to near its
## middle.
static func _spiral() -> ArrayMesh:
	if _arm == null:
		var pts := []
		for i in 33:
			var u := i / 32.0
			var a := 3.6 * u
			pts.append(Vector3(cos(a), 0, sin(a)) * lerpf(1.0, 0.12, pow(u, 0.8)))
		_arm = StrandFx.strip(pts)
	return _arm


## Basic attack: a jet off her gauntlet, matter still circling its waist.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	RayFx.light(node, CORE, [[Vector3(0, 0, -0.1), Vector3(0, 0, 0.55), 0.24, 0.0], [Vector3(0, 0, -0.1), Vector3(0, 0, -1.3), 0.32, 0.0]], HandShots.FLIGHT, {"foot": 0.0, "tip": 0.7, "taper": 0.85, "flow": -9.0, "boil": 0.5})
	var tip := Node3D.new()
	tip.rotation = Vector3(0.35, 0, 0.3)
	tip.position.z = -0.1
	node.add_child(tip)
	StrandFx.up(tip, StrandFx.hoop(), CORE, [[Transform3D(HandShots.FORE * Basis.from_scale(Vector3.ONE * 0.28), Vector3.ZERO), 0.0, 0.13], [Transform3D(HandShots.FORE * Basis.from_scale(Vector3.ONE * 0.18), Vector3.ZERO), 0.0, 0.1]],
		HandShots.FLIGHT, {"taper": 0.0, "beads": 3.0, "bead_speed": 3.0})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, CORE, 0.34, 0.26)
	HandShots.burst(f, CORE, 5, 0.4, 0.12, 0.18)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	# Both jets blow through, and the disc flies apart.
	RayFx.light(root, CORE, [[Vector3.ZERO, Vector3(0, 0.75, 0.2), 0.24, 0.0], [Vector3.ZERO, Vector3(0, -0.6, 0.2), 0.24, 0.0]], 0.28, {"foot": 0.0, "tip": 0.8, "taper": 0.8})
	StrandFx.up(root, StrandFx.hoop(), CORE, [[Transform3D(Basis(Vector3.RIGHT, 0.3) * Basis.from_scale(Vector3.ONE * 0.6), Vector3.ZERO), 0.0, 0.16]], 0.32, {"swell": Vector2(0.3, 1.1), "taper": 0.0})
	HandShots.burst(root, CORE, 5, 0.45, 0.11, 0.26, -0.6)



## A beam of hers: light gathers into the core, then a jet as wide as what it
## hits runs down each leg of the path, wound in two strands of light.
class Jet extends SkinKit.Trail:
	const LIFT := Vector3(0, 1.1, 0)
	var beam: Node
	var kit
	var rec: Dictionary
	var _legs: Array[Node3D] = []
	var _rays: Array = []
	var _strands: Array = []
	var _hole: QuasarCoreFx.Hole
	var _disc: Node3D
	var _end: CPUParticles3D
	var _lit := false

	func _ready() -> void:
		var big: bool = beam.channel
		_hole = QuasarCoreFx.open(self, _start(), 2.3 if big else 1.5, CORE, beam.delay + (beam.duration if big else 0.25) + 0.35, {"open": maxf(beam.delay * 0.8, 0.08), "speed": 5.0 if big else 3.5})

	func _start() -> Vector3:
		return (beam.points[0] if beam.points.size() > 0 else beam.global_position) + LIFT

	func _advance(_delta: float) -> void:
		if not is_instance_valid(beam) or beam.points.size() < 2:
			return
		_hole.global_position = _start()
		if not _lit and beam._fired:
			_lit = true
			_light()
		if beam.ended:
			# Also when she is stopped before it fires.
			_hole.close(0.3)
		if not _lit or not beam.channel or _legs.is_empty():
			return
		# A channel turns with her, and thins out when it ends.
		_place(_legs[0], beam.points[0], beam.points[1])
		_disc.global_transform = Transform3D(_legs[0].global_basis, _legs[0].global_position)
		_end.global_position = beam.points[1] + LIFT
		_end.visible = Game.viewer_sees_landing(beam.team, beam.points[1])
		_end.emitting = _end.visible and not beam.ended
		if beam.ended:
			var left := clampf(1.0 - (beam._time - beam._ended_at) / BeamEffect.LINGER, 0.0, 1.0)
			_end.emitting = false
			for r in _rays:
				r.power = left
			for s in _strands:
				s.mat.set_shader_parameter("strength", left)

	## Stands `leg` at `a` with its up axis running to `b`.
	func _place(leg: Node3D, a: Vector3, b: Vector3) -> void:
		var way := b - a
		if way.length() < 0.01:
			return
		way = way.normalized()
		var turn := Basis(Quaternion(Vector3.UP, way)) if way.y > -0.999 else Basis(Vector3.RIGHT, PI)
		leg.global_transform = Transform3D(turn, a + LIFT)

	func _light() -> void:
		var big: bool = beam.channel
		var life: float = 600.0 if big else BeamEffect.LINGER
		var w: float = beam.width
		for i in beam.points.size() - 1:
			var a: Vector3 = beam.points[i]
			var b: Vector3 = beam.points[i + 1]
			var far := a.distance_to(b)
			if far < 0.05:
				continue
			var leg := Node3D.new()
			add_child(leg)
			_place(leg, a, b)
			_legs.append(leg)
			_rays.append(RayFx.light(leg, CORE, [[Vector3.ZERO, Vector3(0, far, 0), w * 1.7]], life, {"foot": 0.02, "tip": 0.05, "flow": -9.0, "boil": 1.3}))
			var round_ := Basis.from_scale(Vector3(w * 0.52, far, w * 0.52))
			_strands.append(StrandFx.up(leg, StrandFx.helix(maxf(far * 0.32, 1.0)), CORE, [[Transform3D(round_, Vector3.ZERO), 0.0, 0.3], [Transform3D(Basis(Vector3.UP, PI) * round_, Vector3.ZERO), 0.0, 0.3]], life, {"spin": 11.0, "strength": 0.8}))
			# It bites where it ends, or bends.
			if not Game.viewer_sees_landing(beam.team, b):
				continue
			var end := AbilityFx.spawn_root(b + LIFT, 0.7)
			if end != null:
				AbilityFx.flash(end, Vector3.ZERO, rec.accent, w * 1.8, 0.2)
				PuffFx.burst(end, Color(GAS[0]), Color(GAS[1]), PuffFx.ring(7, 0.3, 0.7, 2.4, 0.4), 0.5, 0.35, {"glow": 0.6})
		# The disc it comes out of, square to the beam.
		_disc = Node3D.new()
		add_child(_disc)
		if not _legs.is_empty():
			_disc.global_transform = _legs[0].global_transform
		var wide := w * (1.15 if big else 1.0)
		var arcs := []
		for k in 3:
			arcs.append([Transform3D(Basis(Vector3.UP, TAU * k / 3.0) * Basis.from_scale(Vector3.ONE * wide * (1.0 - 0.18 * k)), Vector3(0, 0.12 + 0.35 * k, 0)), 0.0, 0.34])
		_strands.append(StrandFx.up(_disc, StrandFx.arc(4.4), CORE, arcs, life, {"spin": 9.0, "swell": Vector2(0.5, 1.0)}))
		if big:
			_end = AbilityFx.particles(self, {"tex": "spark", "col": Color(rec.color).lightened(0.3), "amount": 26, "life": 0.4, "speed": 4.5, "spread": 180.0, "gravity": Vector3.ZERO, "size": 0.12, "world": true})


## Lensing: a black hole that hangs over the spot until a beam bends around it.
class Lens extends SkinKit.Trail:
	const HIGH := Vector3(0, 1.35, 0)
	var lens: Node
	var kit
	var rec: Dictionary
	var _hole: QuasarCoreFx.Hole
	var _arms: StrandFx.Strands
	var _spent := false

	func _ready() -> void:
		var left: float = maxf(lens.time_left(), 0.4)
		_hole = QuasarCoreFx.open(self, HIGH, 2.5, CORE, left, {"open": 0.35})
		var arms := []
		for i in 3:
			arms.append([Transform3D(Basis(Vector3.RIGHT, 0.12) * Basis(Vector3.UP, TAU * i / 3.0) * Basis.from_scale(Vector3(0.88, 1, 0.88)), Vector3(0, 0.35, 0)), 0.1, 0.24])
		_arms = StrandFx.up(self, kit._spiral(), CORE, arms, left, {"spin": 2.4, "swell": Vector2(1.0, 1.0), "strength": 0.6, "beads": 2.0})

	func _advance(_delta: float) -> void:
		if _spent or not is_instance_valid(lens) or not lens.used:
			return
		_spent = true
		_hole.close(0.28)
		_arms.mat.set_shader_parameter("strength", 0.0)
		if not Game.viewer_sees_landing(lens.team, lens.global_position):
			return
		var root := AbilityFx.spawn_root(lens.global_position, 0.8)
		if root != null:
			AbilityFx.flash(root, HIGH, rec.accent, 1.8, 0.2)
			StrandFx.up(root, StrandFx.hoop(), CORE, [[Transform3D(Basis(Vector3.RIGHT, 0.3) * Basis.from_scale(Vector3.ONE * 1.7), HIGH), 0.0, 0.45], [Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis.from_scale(Vector3.ONE * 1.3), HIGH), 0.05, 0.35]], 0.4, {"swell": Vector2(0.2, 1.0), "taper": 0.0})


## Waits for her to land (online the jump shows a moment later), then draws the
## arrival there, if the viewer can see her.
class Arrival extends SkinKit.Trail:
	var kit
	var unit
	var from := Vector3.ZERO
	var _t := 0.0

	func _advance(delta: float) -> void:
		_t += delta
		if _t > 0.5 or not AbilityFx._ok(unit):
			queue_free()
			return
		if Game.flat_dist(unit.global_position, from) < 0.8:
			return
		if AbilityFx.viewer_sees(unit):
			var root := AbilityFx.spawn_root(Vector3(unit.global_position.x, 0.0, unit.global_position.z), 1.0)
			if root != null:
				kit._arrive(root, AbilityFx._scale(unit))
		queue_free()
