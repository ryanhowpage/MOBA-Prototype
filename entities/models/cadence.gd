extends ChampionModel
## Cadence, Enchanter: Halcyon's signal-keeper. A slender figure in pale
## Halcyon plating with a flared skirt of tuning fins, a crescent receiver
## crowning her head and a lyre-shaped antenna in her left hand whose glowing
## strings tremble as she works. Carrier-wave rings widen from the lyre on a
## cast. Each spell has its own pose: a flick of the right hand that sends the
## bouncing signal (Q), a sweeping strum across the strings (W), the lyre
## thrust forward like a jammer to fire the static line (E), and the lyre
## raised high over her head as she broadcasts (R).

var _lyre: Node3D
var _strings: Array[MeshInstance3D] = []
var _waves: Array[MeshInstance3D] = []
var _fins: Array[MeshInstance3D] = []
var _crown_mat: StandardMaterial3D
var _hand_mat: StandardMaterial3D


func _build() -> void:
	# Each ability has its own pose in _pose() (by cast_key), and the death
	# its own fall (ChampionModel death styles) with a flourish below.
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	var plate := DarkRelay.hull_mat(Color(0.82, 0.88, 0.94))
	plate.roughness = 0.4
	plate.emission_enabled = true
	plate.emission = Color(0.7, 0.85, 1.0)
	plate.emission_energy_multiplier = 0.12
	DarkRelay.add_rim(plate, team_color, 0.04, 2.0)
	mat_hull = plate
	humanoid({"hip": 1.0, "hip_w": 0.1, "leg_w": 0.12, "torso_w": 0.36, "torso_h": 0.52, "torso_d": 0.22, "head_r": 0.14, "arm_w": 0.085, "arm_len": 0.6})
	stride = 0.45
	arm_swing = 0.25
	var sky := DarkRelay.glow_mat(tint, 1.4)
	# A flared skirt of tuning fins around the hips.
	for i in 8:
		var a := TAU * i / 8.0
		var fin := part(box(0.1, 0.42, 0.02), mat_trim, Vector3(sin(a) * 0.2, -0.2, cos(a) * 0.2), Vector3(-18, rad_to_deg(a), 0), Vector3.ONE, hips)
		part(box(0.02, 0.38, 0.025), sky, Vector3(0, 0, 0.005), Vector3.ZERO, Vector3.ONE, fin)
		_fins.append(fin)
	# Face band and the crescent receiver.
	part(box(0.2, 0.04, 0.05), mat_core, Vector3(0, 0.02, 0.12), Vector3.ZERO, Vector3.ONE, head)
	_crown_mat = DarkRelay.glow_mat(tint, 2.0)
	part(torus(0.16, 0.19, 18), _crown_mat, Vector3(0, 0.12, -0.03), Vector3(-25, 0, 0), Vector3(1, 0.6, 1), head)
	for s in [-1.0, 1.0]:
		part(prism(0.05, 0.18, 0.03), _crown_mat, Vector3(0.17 * s, 0.22, -0.03), Vector3(0, 0, -25 * s), Vector3.ONE, head)
	part(box(0.37, 0.04, 0.23), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.18, 0.3, 0.02), sky, Vector3(0, 0.45, 0.115), Vector3.ZERO, Vector3.ONE, torso)
	# Shoulder caps like small speaker cones.
	for s in [-1.0, 1.0]:
		part(cyl(0.08, 0.04, 0.06, 12), mat_trim, Vector3(0.22 * s, 0.68, 0), Vector3(0, 0, 90 * s), Vector3.ONE, torso)
	_hand_mat = DarkRelay.glow_mat(tint.lightened(0.3), 1.0)
	part(sphere(0.065, 8), _hand_mat, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	# The lyre antenna in her left hand.
	_lyre = pivot(Vector3(0, 0.0, 0.1), hand_l)
	_lyre.rotation.x = PI * 0.5
	for s in [-1.0, 1.0]:
		part(box(0.03, 0.5, 0.03), sky, Vector3(0.14 * s, 0.26, 0), Vector3(0, 0, -14 * s), Vector3.ONE, _lyre)
		part(sphere(0.04, 6), mat_team, Vector3(0.2 * s, 0.52, 0), Vector3.ZERO, Vector3.ONE, _lyre)
	part(box(0.2, 0.06, 0.06), sky, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, _lyre)
	part(box(0.36, 0.025, 0.03), sky, Vector3(0, 0.46, 0), Vector3.ZERO, Vector3.ONE, _lyre)
	for i in 4:
		_strings.append(part(box(0.008, 0.42, 0.008), mat_core, Vector3(-0.075 + i * 0.05, 0.25, 0), Vector3.ZERO, Vector3.ONE, _lyre))
	for i in 3:
		_waves.append(part(torus(0.2 + i * 0.16, 0.215 + i * 0.16, 24), glass_mat(tint, 0.6 - i * 0.15, 1.6), Vector3(0, 0.28, 0), Vector3(90, 0, 0), Vector3.ONE, _lyre))


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_l.rotation = Vector3(-1.2, 0, 0.35)
	arm_r.rotation.x -= windup_blend * 1.0 + attack_kick * 0.3
	_hand_mat.emission_energy_multiplier = 1.0 + windup_blend * 3.0 + attack_kick * 4.0
	var cast := cast_pulse
	var t := 1.0 - cast
	var env := ease01(cast * 2.5)
	var tremble := 0.2 + windup_blend + cast
	var glow := 2.0
	if cast > 0.0:
		match cast_key:
			"Q":
				# Carrier: a quick flick of the right hand, the signal leaving it.
				var flick := ease01(t * 5.0)
				arm_r.rotation = Vector3(-1.3 * env, 0, -0.6 * (1.0 - flick) * env)
				torso.rotation.y = -0.25 * flick * env
			"W":
				# Tempo: a sweeping strum across the strings.
				arm_r.rotation = Vector3(-1.1 * env, 0, (-0.9 + 1.4 * ease01(t * 3.0)) * env)
				torso.rotation.y = 0.2 * sin(t * PI) * env
				tremble += 2.0 * env
			"E":
				# Static: the lyre thrust forward like a jammer.
				arm_l.rotation = Vector3(-1.6 * env, 0, 0.1)
				arm_r.rotation = Vector3(-1.4 * env, 0, -0.2)
				hips.position.z = -0.05 * env
				tremble += 3.0 * env
			"R":
				# Broadcast: the lyre raised high overhead, rising on her toes.
				var lift := ease01(t * 2.0)
				arm_l.rotation = Vector3(-2.9 * lift * env, 0, 0.2)
				arm_r.rotation = Vector3(-2.4 * lift * env, 0, -0.4)
				hips.position.y += 0.06 * env
				glow += 4.0 * env
				tremble += 2.0 * env
	for i in _strings.size():
		_strings[i].position.z = sin(time * 40.0 + i * 1.7) * 0.008 * tremble
		_strings[i].scale = Vector3.ONE
	for i in _waves.size():
		var p := fmod(time * 0.6 + i / 3.0, 1.0)
		var s := 0.6 + p * 0.9 + cast * 0.8
		_waves[i].scale = Vector3(s, s, s)
		_waves[i].visible = cast > 0.03 or windup_blend > 0.1
	for i in _fins.size():
		_fins[i].rotation.x = deg_to_rad(-18.0 - move_blend * 10.0 - sin(time * 3.0 + i) * 3.0)
	_crown_mat.emission_energy_multiplier = glow + sin(time * 2.0) * 0.4
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0


## Death: the lyre's strings go slack and the carrier rings fade out.
func _death_extra(d: float) -> void:
	for s in _strings:
		s.scale = Vector3(1, maxf(0.2, 1.0 - d), 1)
	for w in _waves:
		w.visible = false
