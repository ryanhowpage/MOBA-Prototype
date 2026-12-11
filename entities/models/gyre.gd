extends ChampionModel
## Gyre, Warden: a Kestrel weather pilot who came out of a gas giant's storm
## as its eye. Her head is a banded storm sphere with one great red spot for
## an eye; three storm rings spin round her waist and a cloak of cloud puffs
## hangs from the shoulders. Each hand cups a small spinning vortex. She is
## stocky and planted, a front-liner who never quite stands still: the bands
## on her head drift and the rings never stop turning.
##
## Each spell has its own pose over the cast pulse: a two-handed shove that
## throws the rings forward (Q Squall), one arm flung toward the ally while
## the rings spin up and tilt (W Storm Wall), a braced guard with the rings
## swung upright like a wheel (E Eye of the Storm), and both arms raised as
## the rings swell outward and the red spot flares (R Great Red Spot). Her
## basic attack is a flick of a vortex from the right hand.

var _rings: Node3D
var _ring_parts: Array[Node3D] = []
var _bands: Array[Node3D] = []
var _spot_mat: StandardMaterial3D
var _vortex: Array[Node3D] = []
var _puffs: Array[Node3D] = []
var _spin := 0.0


func _build() -> void:
	ability_anims = {"Q": "thrust:r", "W": "summon", "E": "guard", "R": "power"}
	death_style = "spin"
	humanoid({"hip": 0.88, "hip_w": 0.16, "leg_w": 0.18, "torso_w": 0.54, "torso_h": 0.52, "torso_d": 0.36, "head_r": 0.0, "arm_w": 0.14, "arm_len": 0.58})
	stride = 0.5
	arm_swing = 0.35
	var cream := DarkRelay.glow_mat(Color(1.0, 0.9, 0.75), 0.5)
	var rust := DarkRelay.glow_mat(Color(0.85, 0.45, 0.25), 0.8)
	# Banded storm head with a great red spot.
	head = pivot(Vector3(0, 0.98, 0.02), torso)
	part(sphere(0.25, 18), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	for i in 4:
		var b := pivot(Vector3(0, -0.13 + i * 0.085, 0), head)
		var r := sqrt(maxf(0.0, 0.25 * 0.25 - pow(-0.13 + i * 0.085, 2))) + 0.008
		part(torus(r - 0.018, r, 22), [mat_tint, cream, rust, mat_tint][i], Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.5, 1), b)
		_bands.append(b)
	_spot_mat = DarkRelay.glow_mat(Color(1.0, 0.3, 0.18), 3.0)
	part(sphere(0.07, 10), _spot_mat, Vector3(0.06, -0.04, 0.21), Vector3.ZERO, Vector3(1.4, 0.9, 0.6), head)
	part(torus(0.07, 0.09, 14), rust, Vector3(0.06, -0.04, 0.215), Vector3(90, 0, 0), Vector3(1.4, 1, 0.9), head)
	# Neck collar and chest plate with the team band.
	part(cyl(0.16, 0.2, 0.08, 14), mat_trim, Vector3(0, 0.74, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.56, 0.05, 0.38), mat_team, Vector3(0, 0.62, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.3, 0.22, 0.04), mat_tint, Vector3(0, 0.46, 0.18), Vector3.ZERO, Vector3.ONE, torso)
	# Cloud cloak: puffs over the shoulders and down the back.
	for i in 7:
		var x := (float(i % 4) - 1.5) * 0.15
		var y: float = 0.66 - floor(i / 4.0) * 0.22
		var p := part(sphere(0.11 + (i % 2) * 0.03, 10), cream, Vector3(x, y, -0.2), Vector3.ZERO, Vector3.ONE, torso)
		_puffs.append(p)
	for s in [-1.0, 1.0]:
		var p2 := part(sphere(0.13, 10), cream, Vector3(0.3 * s, 0.7, 0), Vector3.ZERO, Vector3(1, 0.8, 1), torso)
		_puffs.append(p2)
	# Storm rings round the waist.
	_rings = pivot(Vector3(0, 0.25, 0), torso)
	for i in 3:
		var rp := pivot(Vector3(0, i * 0.08, 0), _rings)
		part(torus(0.42 + i * 0.08, 0.46 + i * 0.08, 30), mat_tint if i % 2 == 0 else mat_team, Vector3.ZERO, Vector3(8 * i, 0, 6 * (i - 1)), Vector3(1, 0.45, 1), rp)
		for k in 3:
			var ang := TAU * k / 3.0 + i
			part(sphere(0.035, 6), cream, Vector3(cos(ang) * (0.44 + i * 0.08), 0, sin(ang) * (0.44 + i * 0.08)), Vector3.ZERO, Vector3.ONE, rp)
		_ring_parts.append(rp)
	# A spinning vortex cupped in each hand.
	for h in [hand_l, hand_r]:
		var v := pivot(Vector3(0, -0.08, 0.02), h)
		part(torus(0.04, 0.08, 12), rust, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, v)
		part(torus(0.02, 0.05, 10), mat_core, Vector3(0, 0.03, 0), Vector3(20, 0, 0), Vector3.ONE, v)
		_vortex.append(v)
	for leg in [leg_l, leg_r]:
		part(box(0.22, 0.12, 0.28), mat_trim, Vector3(0, -0.82, 0.03), Vector3.ZERO, Vector3.ONE, leg)


func _pose(delta: float) -> void:
	pose_humanoid()
	# Attack: a vortex flicked from the right hand.
	arm_r.rotation.x -= windup_blend * 1.2 + attack_kick * 0.5
	var spin_rate := 1.5 + cast_pulse * 6.0 + windup_blend
	var tilt := Vector3.ZERO
	var swell := 1.0
	var spot := 3.0 + sin(time * 1.6) * 0.4
	var ring_y := 0.25
	var t := 1.0 - cast_pulse
	var env := ease01(cast_pulse * 2.5)
	var key := cast_key if cast_pulse > 0.0 else ""
	match key:
		"Q":
			# Squall: a two-handed shove; the rings lurch forward with it.
			var push := ease01((t - 0.1) * 4.0)
			arm_l.rotation = Vector3(lerpf(-0.6, -1.6, push) * env, 0, 0.15 * env)
			arm_r.rotation = Vector3(lerpf(-0.6, -1.6, push) * env, 0, -0.15 * env)
			torso.rotation.x += lerpf(-0.1, 0.25, push) * env
			tilt.x = 0.5 * push * env
			ring_y += 0.15 * push * env
		"W":
			# Storm Wall: one arm flung toward the ally, rings spinning up and
			# tilting toward it.
			arm_l.rotation = Vector3(-1.5 * env, 0, 0.5 * env)
			torso.rotation.y += 0.35 * env
			tilt.z = 0.45 * env
			spin_rate += 6.0 * env
		"E":
			# Eye of the Storm: a braced guard, the rings swung upright like a
			# wheel she rides in on.
			hips.position.y -= 0.12 * env
			torso.rotation.x += 0.35 * env
			arm_l.rotation = Vector3(0.7 * env, 0, 0.4 * env)
			arm_r.rotation = Vector3(0.7 * env, 0, -0.4 * env)
			tilt.x = 1.4 * env
			spin_rate += 4.0 * env
		"R":
			# Great Red Spot: both arms up, the rings swell outward and the
			# spot burns.
			var rise := ease01(t * 2.0)
			arm_l.rotation = Vector3(-2.6 * rise * env, 0, 0.4 * env)
			arm_r.rotation = Vector3(-2.6 * rise * env, 0, -0.4 * env)
			torso.rotation.x -= 0.12 * env
			swell = 1.0 + 0.9 * env
			spot += 6.0 * env
			spin_rate += 5.0 * env
			ring_y += 0.25 * env
	_spin += delta * spin_rate
	_rings.rotation = tilt
	_rings.position.y = ring_y
	_rings.scale = Vector3(swell, 1.0, swell)
	for i in _ring_parts.size():
		_ring_parts[i].rotation.y = _spin * (1.0 + i * 0.3) * (1.0 if i % 2 == 0 else -1.0)
	for i in _bands.size():
		_bands[i].rotation.y = time * (0.3 + i * 0.15) * (1.0 if i % 2 == 0 else -1.0)
	for v in _vortex:
		v.rotation.y = _spin * 3.0
	for i in _puffs.size():
		var p: Node3D = _puffs[i]
		p.scale = Vector3.ONE * (1.0 + sin(time * 1.4 + i * 1.3) * 0.06 + cast_pulse * 0.15)
	_spot_mat.emission_energy_multiplier = spot
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0
