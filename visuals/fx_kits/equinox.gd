extends FxKit
## Equinox's effects: one blade of light and one of night, always as a pair.

## Tail, body and edge of each blade's cut.
const LIGHT := ["7C8CFF", "E4E6FF", "FFFFFF"]
const NIGHT := ["2A1A70", "7A5CFF", "E9E2FF"]
const PEARL := ["9A90D8", "FFF6DC", "FFFFFF"]
const SHADE := [Color("0B0718"), Color("4A3C86")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/equinox.gdshader")
	grounds = ["measure", "crossing", "half_moons", "strides", "balance"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.key:
		"equinox:Q":
			_pair(root, 0.8 * sc, 1.05 * sc, 0.3, Vector2(0.7, 1.15))
		"equinox:E":
			PuffFx.burst(root, SHADE[0], SHADE[1], PuffFx.ring(6, 0.35 * sc, 0.7 * sc, 1.4, 0.4), 0.55, 0.45)
		"equinox:W":
			# Two half moons snap shut around her.
			_pair(root, 1.05 * sc, 1.05 * sc, 0.45, Vector2(1.5, 1.0))
		"equinox:R":
			_pair(root, 0.9 * sc, 1.5 * sc, 0.6, Vector2(0.5, 1.3))
			RayFx.light(root, PEARL, [RayFx.column(Vector3(0, 0, -0.2), 0.7 * sc, 8.0)], 0.5, {"flow": 4.0, "floor": 0.7 * sc})
		_:
			# Equal Measure: a small balance tips over her head.
			var beam := Node3D.new()
			beam.position = Vector3(0, 2.7 * sc, 0)
			root.add_child(beam)
			# Broadside to the camera, whichever way she faces.
			beam.global_rotation = Vector3.ZERO
			for i in 2:
				var col: Array = PEARL if i == 0 else NIGHT
				var end := Vector3(-0.85 if i == 0 else 0.85, 0, 0) * sc
				StrandFx.up(beam, StrandFx.hoop(), col, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.4 * sc), end + Vector3(0, -0.55, 0) * sc), 0.0, 0.2]], 0.9, {"taper": 0.0})
				StrandFx.up(beam, StrandFx.line(), col, [[Transform3D(Basis.from_scale(Vector3(1, 0.55 * sc, 1)), end + Vector3(0, -0.55, 0) * sc), 0.0, 0.12]], 0.9, {"taper": 0.0})
				StrandFx.up(beam, StrandFx.line(), col, [[Transform3D(Basis(Vector3.BACK, PI / 2.0 if i == 0 else -PI / 2.0) * Basis.from_scale(Vector3(1, 0.85 * sc, 1)), Vector3.ZERO), 0.0, 0.24]], 0.9, {"taper": 0.0})
			var tip := beam.create_tween()
			tip.tween_property(beam, "rotation:z", 0.45, 0.18).set_ease(Tween.EASE_OUT)
			tip.tween_property(beam, "rotation:z", 0.0, 0.4).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_BACK)


## Parry: the two half moons keep turning around her until she catches a hit.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.key != "equinox:W" or not AbilityFx._ok(u):
		return
	var last := maxf(float(ev.get("dur", 1.5)), 0.4)
	var held := AbilityFx.attach_root(u, last + 0.3)
	if held == null:
		return
	var sc: float = AbilityFx._scale(u)
	var guard := Guard.new()
	guard.unit = u
	guard.position = Vector3(0, 1.05 * sc, 0)
	held.add_child(guard)
	var tall := Basis(Vector3.BACK, PI / 2.0)
	for i in 2:
		var turn := Basis(Vector3.UP, PI * i) * tall
		SlashFx.cut(guard, LIGHT if i == 0 else NIGHT, 2.5, [[Transform3D(turn * Basis.from_scale(Vector3.ONE * 1.02 * sc), Vector3.ZERO), 0.0, 1.0 if i == 0 else -1.0]],
			last * 2.0, {"swell": Vector2.ONE, "sweep": 0.06, "body": 0.75, "dark": 0.0 if i == 0 else 1.0})


## Balance Cut: a cut of light, and one of night back across it.
func cone(strike, root: Node3D, _rec: Dictionary) -> bool:
	var reach: float = strike.length
	var wide := deg_to_rad(float(strike.angle)) * 1.08
	SlashFx.cut(root, LIGHT, wide, [[SlashFx.at(0.85, reach, 0.0, 0.28), 0.0, 1.0]], 0.42, {"swell": Vector2(0.85, 1.0), "body": 0.7})
	SlashFx.cut(root, NIGHT, wide, [[SlashFx.at(0.85, reach, 0.0, -0.28), 0.10, -1.0]], 0.46, {"swell": Vector2(0.85, 1.0), "body": 0.7, "dark": 1.0})
	var puffs := []
	for i in 6:
		var a := wide * (i / 5.0 - 0.5)
		var way := Vector3(sin(a), 0, cos(a))
		puffs.append([way * reach * 0.6 + Vector3(0, 0.4, 0), way * reach * 0.7, 0.6 + 0.3 * RiseFx.odd(i), 0.12])
	PuffFx.burst(root, SHADE[0], SHADE[1], puffs, 0.55, 0.42)
	for i in 2:
		AbilityFx.particles(root, {"tex": "dot", "col": Color(1.7, 1.6, 1.4, 1.0) if i == 0 else Color(0.8, 0.55, 1.9, 1.0), "pos": Vector3(0, 0.9, reach * 0.55),
			"box": Vector3(reach * 0.5, 0.25, 0.4), "amount": 16, "life": 0.45, "speed": reach * 1.2, "dir": Vector3(0, 0.25, 1), "spread": 50.0, "size": 0.1, "once": true})
	return true


## What the cut gives back to her: a ribbon of each winding up.
func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	if rec.cue != "healed":
		return rec.key == "equinox:W"
	for i in 2:
		StrandFx.up(root, StrandFx.helix(0.8, 0.5), LIGHT if i == 0 else NIGHT,
			[[Transform3D(Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(0.6, 1.7, 0.6) * sc), Vector3(0, 0.1, 0)), 0.0, 0.26]], 0.6, {"spin": 5.0, "wisp": 0.2})
	return true


## Step: two ribbons cross behind her, one of each.
func dash(u, _rec: Dictionary) -> bool:
	var f := AbilityFx.Follow.new()
	f.target = u
	f.offset = Vector3(0, 0.95, 0)
	f.until_not_dashing = true
	f.face_motion = true
	f.max_time = 1.5
	f.linger = 0.7
	if not AbilityFx.spawn_into_world(f, u.global_position + f.offset):
		return true
	var seen := Seen.new()
	seen.unit = u
	f.add_child(seen)
	for i in 2:
		var trail := Ribbon.new()
		trail.lead = f
		trail.side = -1.0 if i == 0 else 1.0
		trail.colors = LIGHT if i == 0 else NIGHT
		AbilityFx.spawn_into_world(trail, Vector3.ZERO)
		AbilityFx.particles(f, {"tex": "dot", "col": Color(1.7, 1.6, 1.4, 1.0) if i == 0 else Color(0.8, 0.55, 1.9, 1.0), "sphere": 0.4, "amount": 14, "life": 0.45,
			"speed": 0.4, "spread": 180.0, "size": 0.1, "world": true})
	return true


## A parried blow: both blades cross on it and ring.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.key != "equinox:W":
		return
	SlashFx.cut(root, LIGHT, 2.8, [[SlashFx.at(0.1, 1.5 * sc, 0.4, 0.75), 0.0, 1.0]], 0.4, {"swell": Vector2(0.6, 1.1)})
	SlashFx.cut(root, NIGHT, 2.8, [[SlashFx.at(0.1, 1.5 * sc, 0.4, -0.75), 0.04, -1.0]], 0.44, {"swell": Vector2(0.6, 1.1), "dark": 1.0})
	AbilityFx.particles(root, {"tex": "dot", "col": Color(2.0, 1.9, 1.7, 1.0), "sphere": 0.15, "amount": 26, "life": 0.4, "speed": 6.0, "spread": 180.0,
		"gravity": Vector3(0, -7, 0), "size": 0.1, "once": true})


## Even Scales: a balance hangs over the two of them, and tips by their health.
func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if rec.key != "equinox:R" or thing.get("caster") == null or thing.get("target") == null:
		return false
	var scales := Scales.new()
	scales.thing = thing
	root.add_child(scales)
	return true


## Two upright half moons, one of each, that go from swell.x to swell.y of
## their size on either side of her.
func _pair(root: Node3D, r: float, high: float, life: float, swell: Vector2) -> void:
	for i in 2:
		var turn := Basis(Vector3.UP, PI * i) * Basis(Vector3.BACK, PI / 2.0) * Basis(Vector3.UP, PI / 2.0)
		SlashFx.cut(root, LIGHT if i == 0 else NIGHT, 2.7, [[Transform3D(turn * Basis.from_scale(Vector3.ONE * r), Vector3(0, high, 0)), 0.0, 1.0]],
			life, {"swell": swell, "sweep": 0.3, "body": 0.55, "dark": 0.0 if i == 0 else 1.0})


## Turns the guard, and drops it the moment the parry is spent.
class Guard extends Node3D:
	var unit
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		rotation.y += delta * 4.5
		if not AbilityFx._ok(unit) or not unit.alive or (_t > 0.35 and unit.parry_time <= 0.0):
			queue_free()


## Hides a dash's light while the viewer can't see who is dashing.
class Seen extends Node:
	var unit

	func _process(_delta: float) -> void:
		var dash := get_parent() as AbilityFx.Follow
		if dash._done:
			return
		dash.visible = AbilityFx.viewer_sees(unit)
		for n in dash.get_children():
			if n is CPUParticles3D:
				n.emitting = dash.visible


## A band of light left along the way something moved.
class Ribbon extends SkinKit.Trail:
	var lead: Node3D
	var side := 1.0
	var colors: Array = []
	var _pts: Array = []
	var _line: StrandFx.Strands
	var _t := 0.0
	var _done := 0.0

	func _advance(delta: float) -> void:
		_t += delta
		if is_instance_valid(lead) and not lead._done and lead.target != null:
			var u = lead.target
			var way: Vector3 = lead.basis.x
			var at: Vector3 = lead.global_position + way * side * cos(_t * 16.0) * 0.42 + Vector3(0, 0.3 * side * sin(_t * 16.0), 0)
			if AbilityFx.viewer_sees(u) and (_pts.is_empty() or at.distance_to(_pts[-1]) > 0.12):
				_pts.append(at)
				if _pts.size() > 2:
					if _line != null:
						_line.multimesh.mesh = StrandFx.strip(_pts)
					else:
						_line = StrandFx.up(self, StrandFx.strip(_pts), colors, [[Transform3D.IDENTITY, 0.0, 0.8]], 60.0, {"taper": 1.0})
						_line.custom_aabb = AABB(at - Vector3.ONE * 8.0, Vector3.ONE * 16.0)
			return
		_done += delta
		if _line != null:
			_line.mat.set_shader_parameter("strength", 1.0 - _done / 0.7)
		if _done >= 0.7:
			queue_free()


## The balance: a post of light between them, a beam across it, and a pan on
## chains under each end, around each Voyager. The one with more health sinks.
class Scales extends Node3D:
	const HIGH := 3.5
	var thing
	var _arms: Array[StrandFx.Strands] = []
	var _post: StrandFx.Strands
	var _knob: OrbFx.Orbs
	var _pans: Array[Node3D] = []
	var _tip := 0.0
	var _t := 0.0

	func _ready() -> void:
		top_level = true
		visible = false
		_post = _add(StrandFx.up(self, StrandFx.line(), PEARL, [[Transform3D.IDENTITY, 0.0, 0.34]], 600.0, {"taper": 0.25}))
		_knob = OrbFx.hang(self, OrbFx.ECLIPSE, PEARL, [[Vector3.ZERO, 0.24, 0.0]], 600.0)
		for i in 2:
			var pan := Node3D.new()
			add_child(pan)
			_pans.append(pan)
			var col: Array = PEARL if i == 0 else NIGHT
			_arms.append(_add(StrandFx.up(self, StrandFx.line(), col, [[Transform3D.IDENTITY, 0.0, 0.34]], 600.0, {"taper": 0.0, "beads": 2.0, "bead_speed": 0.7, "bead_power": 1.0})))
			_add(StrandFx.up(pan, StrandFx.hoop(), col, [[Transform3D.IDENTITY, 0.0, 0.24], [Transform3D(Basis.from_scale(Vector3.ONE * 0.86), Vector3.ZERO), 0.0, 0.12]], 600.0, {"taper": 0.0, "beads": 4.0, "bead_speed": 0.5}))
			var chains := []
			for k in 3:
				var a := TAU * k / 3.0 + PI / 2.0
				var foot := Vector3(cos(a), 0, sin(a))
				var way := Vector3.UP - foot
				chains.append([Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())) * Basis.from_scale(Vector3(1, way.length(), 1)), foot), 0.0, 0.1])
			_add(StrandFx.up(pan, StrandFx.line(), col, chains, 600.0, {"taper": 0.0}))

	func _add(s: StrandFx.Strands) -> StrandFx.Strands:
		s.custom_aabb = AABB(Vector3.ONE * -12.0, Vector3.ONE * 24.0)
		return s

	func _process(delta: float) -> void:
		_t += delta
		var c = thing.caster if is_instance_valid(thing) else null
		var t = thing.target if is_instance_valid(thing) else null
		visible = AbilityFx._ok(c) and AbilityFx._ok(t) and c.alive and t.alive and AbilityFx.viewer_sees(c) and AbilityFx.viewer_sees(t)
		if not visible:
			return
		var share: float = t.hp / maxf(t.max_hp, 1.0) - c.hp / maxf(c.max_hp, 1.0)
		_tip = lerpf(_tip, clampf(share * 1.6, -0.75, 0.75), minf(delta * 5.0, 1.0))
		var rise := smoothstep(0.0, 0.3, _t)
		var a: Vector3 = c.global_position
		var b: Vector3 = t.global_position
		a.y = 0.0
		b.y = 0.0
		var mid := (a + b) * 0.5 + Vector3(0, 0, -0.25)
		global_transform = Transform3D.IDENTITY
		var ends := [a + Vector3(0, (HIGH + _tip) * rise, -0.25), b + Vector3(0, (HIGH - _tip) * rise, -0.25)]
		_post.transform = _along(mid, mid + Vector3(0, HIGH * rise + 0.35, 0))
		_knob.position = mid + Vector3(0, HIGH * rise, 0)
		for i in 2:
			_arms[i].transform = _along(_knob.position, ends[i])
			var low := (0.55 + (_tip if i == 0 else -_tip) * 0.6) * rise
			var foot: Vector3 = a if i == 0 else b
			var up: Vector3 = ends[i] - (foot + Vector3(0, low, 0))
			_pans[i].transform = Transform3D(Basis(Vector3(0.95, 0, 0), up, Vector3(0, 0, 0.95)), foot + Vector3(0, low, 0))

	static func _along(from: Vector3, to: Vector3) -> Transform3D:
		var way := to - from
		var far := maxf(way.length(), 0.05)
		# Flat on the deck, both ends share a spot: there is no way to turn to.
		way = way.normalized() if way.length() > 0.0001 else Vector3.UP
		return Transform3D(Basis(Quaternion(Vector3.UP, way)) * Basis.from_scale(Vector3(1, far, 1)), from)
