extends ChampionModel
## Magnetar, Mage: a Kestrel field researcher who became part of a collapsed
## star. A containment suit with a heavy collar and a long lab coat of armor
## plates; no head, just a small blinding core hovering over the collar,
## wrapped in three tilted field-line rings that spin. Two magnetic poles jut
## from the core, and ring-shaped field emitters circle each wrist. Each spell
## has its own pose: a straight-armed bolt down the field line (Q), both palms
## shoving outward (W), a two-handed grab pulling back (E) and arms flung wide
## as the rings race and the core swells (R). The emitters brighten while an
## attack winds up.

var _core: MeshInstance3D
var _core_mat: StandardMaterial3D
var _fields: Array[Node3D] = []
var _field_tilts: Array[Node3D] = []
var _emitters: Array = []
var _emit_mat: StandardMaterial3D
var _coat: Array = []


func _build() -> void:
	# Body moves per ability (ChampionModel ability_anims) and the fall on death;
	# _pose() adds this Voyager's own prop and glow work on top.
	ability_anims = {"Q": "thrust:r", "W": "power", "E": "pull", "R": "summon"}
	death_style = "kneel"
	humanoid({"hip": 0.97, "hip_w": 0.12, "leg_w": 0.14, "torso_w": 0.42, "torso_h": 0.52, "torso_d": 0.27, "head_r": 0.0, "arm_w": 0.11, "arm_len": 0.62})
	stride = 0.45
	arm_swing = 0.3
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


func _pose(_delta: float) -> void:
	pose_humanoid()
	var ring_speed := 1.0
	var glow := 5.0
	head.position.y = 0.98 + sin(time * 2.0) * 0.03
	arm_l.rotation = Vector3(-0.5 - windup_blend * 0.8, 0, 0.45)
	arm_r.rotation = Vector3(-0.5 - windup_blend * 0.8 - attack_kick * 0.4, 0, -0.45)
	_emit_mat.emission_energy_multiplier = 1.2 + windup_blend * 4.0 + attack_kick * 5.0
	var cast := cast_pulse
	var t := 1.0 - cast
	var env := ease01(cast * 2.5)
	if cast > 0.0:
		match cast_key:
			"Q":
				# Field Line: a straight-armed bolt along the line.
				arm_r.rotation = Vector3(-1.55 * env, 0, -0.05)
				arm_l.rotation = Vector3(-0.3, 0, 0.6 * env)
				torso.rotation.y = -0.3 * ease01(t * 4.0) * env
				ring_speed = 3.0
			"W":
				# Repulse: both palms shove outward, rings flare.
				var shove := ease01(t * 5.0)
				arm_l.rotation = Vector3(-1.4 * env, 0, 0.9 * shove * env)
				arm_r.rotation = Vector3(-1.4 * env, 0, -0.9 * shove * env)
				for f in _field_tilts:
					f.scale = Vector3.ONE * (1.0 + 0.6 * env * shove)
				glow += 3.0 * env
			"E":
				# Attract: a two-handed grab pulled back to the chest.
				var pull := ease01(t * 3.0)
				arm_l.rotation = Vector3(-1.5 * env + pull * 0.9 * env, 0, 0.2)
				arm_r.rotation = Vector3(-1.5 * env + pull * 0.9 * env, 0, -0.2)
				torso.rotation.x -= 0.15 * pull * env
				ring_speed = -2.5
			"R":
				# Neutron Core: arms flung wide, rings racing, the core swelling.
				arm_l.rotation = Vector3(-0.4, 0, 2.2 * env)
				arm_r.rotation = Vector3(-0.4, 0, -2.2 * env)
				hips.position.y += 0.08 * env
				ring_speed = 7.0
				glow += 7.0 * env
	if cast <= 0.0 or cast_key != "W":
		for f in _field_tilts:
			f.scale = Vector3.ONE
	for i in _fields.size():
		_fields[i].rotation.y = time * (1.2 + i * 0.5) * (1.0 if i % 2 == 0 else -1.0) * ring_speed
	_core_mat.emission_energy_multiplier = glow
	_core.scale = Vector3.ONE * (1.0 + sin(time * 14.0) * 0.06 + cast * 0.6)
	# Coat plates swing with the stride.
	for c in _coat:
		var plate: Node3D = c[0]
		plate.rotation.x = -step * 0.25 * float(c[1]) + move_blend * 0.2 * float(c[1])
	if stunned:
		head.position.x = sin(time * 9.0) * 0.04
	else:
		head.position.x = 0.0
