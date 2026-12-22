extends ChampionModel
## Magnetar, Mage: a Kestrel field researcher who became part of a collapsed
## star. A containment suit with a heavy collar and a long lab coat of armor
## plates; no head, just a small blinding core hovering over the collar,
## wrapped in three tilted field-line rings that spin. Two magnetic poles jut
## from the core, and ring-shaped field emitters circle each wrist. Each spell
## has its own hand-made pose: a locked arm with the core darting down the line
## and the rings snapping into one plane (Q); palms shoved out to the sides,
## rings and coat plates blown wide (W); a grab and yank that drags the core
## down into the collar (E); and a low cupped crouch where the core sinks
## between the hands, swells and then crushes small and white (R). The
## emitters brighten while an attack winds up.

var _core: MeshInstance3D
var _core_mat: StandardMaterial3D
var _fields: Array[Node3D] = []
var _field_tilts: Array[Node3D] = []
var _emitters: Array = []
var _emit_mat: StandardMaterial3D
var _coat: Array = []
var _ring_t := 0.0
## Loose things for the animations: the compass on its chain at the right hip,
## the bits of her old helmet hanging round the core, and the bolts that float
## over the collar.
var _compass: Node3D
var _shards: Node3D
var _drift: Node3D


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "kneel"
	humanoid({"hip": 0.97, "hip_w": 0.12, "leg_w": 0.14, "torso_w": 0.42, "torso_h": 0.52, "torso_d": 0.27, "head_r": 0.0, "arm_w": 0.11, "arm_len": 0.62})
	stride = 0.45
	arm_swing = 0.3
	# Motion: the star in the suit hums fast and deep, the core held level
	# over a smooth, gliding walk; now and then the core rolls round its
	# collar and the field rings wobble with it. Every spell sinks her down
	# into it.
	motion_style({
		"breath_rate": 2.6, "breath": 1.7, "sway_rate": 1.4, "sway": 1.2,
		"fidget": "stretch", "fidget_every": 10.0, "fidget_len": 2.4, "hip_roll": 0.2,
		"swagger": 0.8, "nod": -0.6, "atk_lean": 0.3, "atk_recoil": 0.2,
		"atk_follow": 4.5, "cast_snap": 2.2, "cast_accent": "dip", "cast_amp": 0.9,
	})
	# Containment collar and its team ring.
	part(cyl(0.2, 0.25, 0.12, 14), mat_trim, Vector3(0, 0.7, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(cyl(0.255, 0.255, 0.03, 14), mat_team, Vector3(0, 0.67, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Chest containment window showing the star's glow.
	part(box(0.18, 0.2, 0.03), mat_tint, Vector3(0, 0.45, 0.145), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.24, 0.26, 0.02), mat_trim, Vector3(0, 0.45, 0.14), Vector3.ZERO, Vector3.ONE, torso)
	# A long armored lab coat: plates hanging from the waist front and back.
	for z in [-1.0, 1.0]:
		for i in 3:
			var x := (float(i) - 1.0) * 0.14
			var plate := pivot(Vector3(x, 0.05, 0.14 * z), torso)
			part(box(0.13, 0.42, 0.03), mat_hull, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3.ONE, plate)
			part(box(0.02, 0.36, 0.035), mat_tint, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3.ONE, plate)
			_coat.append([plate, z])
	# The core floating above the collar, with its two poles.
	head.position.y += 0.3
	_core_mat = DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.6), 5.0)
	_core = part(sphere(0.13, 14), _core_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	for s in [-1.0, 1.0]:
		part(cyl(0.0, 0.05, 0.5, 6), mat_core, Vector3(0, 0.36 * s, 0), Vector3(0 if s > 0 else 180, 0, 0), Vector3.ONE, head)
	# Three tilted field-line rings.
	for i in 3:
		var r := pivot(Vector3.ZERO, head)
		r.rotation = Vector3(0.5 + i * 1.0, i * 2.1, 0)
		var spin := pivot(Vector3.ZERO, r)
		part(torus(0.3 + i * 0.07, 0.315 + i * 0.07, 28), mat_tint, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 1.5), spin)
		# A bead riding each ring, like a charge along a field line.
		part(sphere(0.03, 6), mat_core, Vector3(0.31 + i * 0.07, 0, 0), Vector3.ZERO, Vector3.ONE, spin)
		_fields.append(spin)
		_field_tilts.append(r)
	# Wrist field emitters.
	_emit_mat = DarkRelay.glow_mat(tint, 1.2)
	for h in [hand_l, hand_r]:
		part(torus(0.07, 0.1, 12), _emit_mat, Vector3(0, 0.06, 0), Vector3.ZERO, Vector3.ONE, h)
		part(sphere(0.06, 8), mat_trim, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3.ONE, h)
		_emitters.append(h)
	# Heavy boots with a magnetic sole glow.
	for leg in [leg_l, leg_r]:
		part(box(0.16, 0.04, 0.24), mat_tint, Vector3(0, -0.95, 0.05), Vector3.ZERO, Vector3.ONE, leg)
	_compass = pivot(Vector3(-0.255, 0.1, 0.03), hips)
	_shards = pivot(Vector3.ZERO, head)
	_drift = pivot(Vector3(0, 0.8, 0), torso)


func _pose(delta: float) -> void:
	pose_humanoid()
	var ring_speed := 1.0
	var glow := 5.0
	var core_size := 1.0
	var coat_flare := 0.0
	var fw := flourish()
	head.position = Vector3(0, 0.98 + sin(time * 2.0) * 0.03, 0)
	arm_l.rotation = Vector3(-0.5 - windup_blend * 0.8, 0, 0.45)
	arm_r.rotation = Vector3(-0.5 - windup_blend * 0.8 - attack_kick * 0.4, 0, -0.45)
	_emit_mat.emission_energy_multiplier = 1.2 + windup_blend * 4.0 + attack_kick * 5.0
	for i in _field_tilts.size():
		_field_tilts[i].rotation = Vector3(0.5 + i * 1.0, i * 2.1, 0)
		# The rings wobble round with the core's stretch flourish.
		_field_tilts[i].rotation.x += 0.3 * sin(TAU * flourish_t() + i * 2.1) * fw
		_field_tilts[i].scale = Vector3.ONE
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := cast_env()
		match cast_key:
			"Q":
				# Field Line: the right arm locks straight out, left hand braced
				# on the forearm; the core darts forward along the line and the
				# three rings snap into one line facing the target.
				var bolt := ease01(t / 0.06)
				var dart := bolt * (1.0 - ease01((t - 0.15) / 0.35))
				_arm(arm_r, Vector3(-1.57, 0.0, 0.05), bolt * w)
				_arm(arm_l, Vector3(-1.3, 0.0, -0.6), bolt * w)
				torso.rotation.y -= 0.25 * bolt * w
				leg_r.rotation.x -= 0.3 * w
				leg_l.rotation.x += 0.2 * w
				head.position.z += 0.3 * dart * w
				for f in _field_tilts:
					f.rotation = f.rotation.lerp(Vector3(PI * 0.5, 0.0, 0.0), bolt * w)
				ring_speed = 4.0
				coat_flare = 0.35 * w
				_emit_mat.emission_energy_multiplier += 6.0 * dart * w
			"W":
				# Repulse: both palms shoved out to the sides, chest out; the
				# rings blow wide and the coat plates flare.
				var shove := ease01(t / 0.07)
				_arm(arm_l, Vector3(-0.35, 0.0, 1.4), shove * w)
				_arm(arm_r, Vector3(-0.35, 0.0, -1.4), shove * w)
				torso.rotation.x -= 0.15 * shove * w
				leg_l.rotation.z = 0.15 * shove * w
				leg_r.rotation.z = -0.15 * shove * w
				for f in _field_tilts:
					f.scale = Vector3.ONE * (1.0 + 1.0 * shove * w)
				coat_flare = 0.6 * shove * w
				glow += 4.0 * w
			"E":
				# Attract: both hands reach out, clench and yank back to the
				# chest; the core is dragged down into the collar and the rings
				# cinch tight, spinning backwards.
				var grab := ease01(t / 0.07)
				var yank := ease01((t - 0.07) / 0.09)
				var x := lerpf(-1.6, -0.6, yank)
				_arm(arm_l, Vector3(x, 0.0, lerpf(0.25, -0.35, yank)), grab * w)
				_arm(arm_r, Vector3(x, 0.0, lerpf(-0.25, 0.35, yank)), grab * w)
				torso.rotation.x += lerpf(0.2, -0.15, yank) * w
				head.position.y -= 0.18 * yank * w
				for f in _field_tilts:
					f.scale = Vector3.ONE * (1.0 - 0.4 * yank * w)
				ring_speed = -3.0
				coat_flare = 0.3 * w
			"R":
				# Neutron Core: crouches with both hands cupped low in front;
				# the core sinks down between them and swells, then crushes
				# smaller and whiter while the rings race wider round it.
				var cup := ease01(t / 0.12)
				var crush := ease01((t - 0.2) / 0.6)
				var throb := sin(time * 30.0) * 0.05 * cup
				hips.position.y -= (0.05 * cup * w) * (1.0 - move_blend)
				leg_l.rotation.x -= 0.35 * cup * w
				leg_r.rotation.x += 0.3 * cup * w
				leg_l.rotation.z = 0.12 * cup * w
				leg_r.rotation.z = -0.12 * cup * w
				torso.rotation.x += 0.3 * cup * w
				_arm(arm_l, Vector3(-0.95, 0.0, -0.35), cup * w)
				_arm(arm_r, Vector3(-0.95, 0.0, 0.35), cup * w)
				head.position = head.position.lerp(Vector3(0.0, 0.45, 0.5), cup * w)
				core_size = 1.0 + (0.9 - 1.3 * crush + throb) * cup * w
				for f in _field_tilts:
					f.scale = Vector3.ONE * (1.0 + (0.2 + 0.5 * crush) * cup * w)
				ring_speed = 7.0
				glow += (4.0 + 8.0 * crush) * w
				coat_flare = 0.45 * cup * w
	_ring_t += delta * ring_speed
	for i in _fields.size():
		_fields[i].rotation.y = _ring_t * (1.2 + i * 0.5) * (1.0 if i % 2 == 0 else -1.0)
	_core_mat.emission_energy_multiplier = glow
	_core.scale = Vector3.ONE * (1.0 + sin(time * 14.0) * 0.06) * core_size
	# Coat plates swing with the stride (and flare on Repulse).
	for c in _coat:
		var plate: Node3D = c[0]
		plate.rotation.x = (-step * 0.25 + move_blend * 0.2 - coat_flare) * float(c[1])
	if stunned:
		head.position.x = sin(time * 9.0) * 0.04


## Death: the hovering core drops into the collar and shrinks to a spark, the
## field rings collapse inward round it and lie flat.
func _death_extra(d: float) -> void:
	var sink := ease01(d / 0.6)
	head.position = Vector3(0.0, lerpf(0.98, 0.62, sink), 0.0)
	_core.scale = Vector3.ONE * maxf(1.0 - 0.8 * sink, 0.05)
	var fold := ease01((d - 0.1) / 0.5)
	for i in _field_tilts.size():
		_field_tilts[i].rotation = _field_tilts[i].rotation.lerp(Vector3(0.0, i * 2.1, 0.0), fold)
		_field_tilts[i].scale = Vector3.ONE * maxf(1.0 - 0.75 * fold, 0.05)
