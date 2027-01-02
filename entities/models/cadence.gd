extends ChampionModel
## Cadence, Enchanter: Halcyon's signal-keeper. A slender figure in pale
## Halcyon plating with a flared skirt of tuning fins, a crescent receiver
## crowning her head and a lyre-shaped antenna in her left hand whose glowing
## strings tremble as she works. Carrier-wave rings widen from the lyre on a
## cast. Each spell has its own pose: a whipping flick of the right hand that
## sends the bouncing signal (Q), a dancing strum with a tapped foot (W), a
## lunge with the lyre thrust out like a jammer to fire the static line (E),
## and the lyre raised high as she arches back to broadcast (R).

var _lyre: Node3D
var _strings: Array[MeshInstance3D] = []
var _waves: Array[MeshInstance3D] = []
var _fins: Array[MeshInstance3D] = []
var _crown_mat: StandardMaterial3D
var _hand_mat: StandardMaterial3D
var _braid: Node3D  # patch cables plaited from the helmet's nape
var _cords: Node3D  # coil of patch cord on the left of the belt


func _build() -> void:
	acts_entrance = true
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
	stride = 0.29
	arm_swing = 0.25
	# Motion: she moves to a beat only she hears: quick light breaths, hips
	# rolling and shoulders swinging as she walks, head nodding in time; at
	# rest she sways and strums a few bars on the lyre. Every spell lifts her
	# up onto the note.
	motion_style({
		"breath_rate": 2.6, "breath": 0.9, "sway_rate": 1.8, "sway": 1.6,
		"fidget": "sway", "fidget_every": 6.0, "fidget_len": 2.0,
		"bounce": 0.15, "hip_roll": 0.7, "swagger": 1.5, "nod": 0.5, "tilt": 0.2,
		"atk_lean": 0.2, "atk_twist": 0.5, "atk_follow": 4.5,
		"cast_snap": 2.8, "cast_accent": "rise", "cast_amp": 0.45,
	})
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
	# Hanging pieces of the sculpted mesh (kept last, so no other node moves).
	_braid = pivot(Vector3(0, -0.06, -0.165), head)
	_cords = pivot(Vector3(0.194, 0.05, 0.082), hips)
	_cords.rotation_degrees = Vector3(-14, 67, 0)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_l.rotation = Vector3(-1.2, 0, 0.35)
	arm_r.rotation.x -= windup_blend * 1.0 + attack_kick * 0.3
	_hand_mat.emission_energy_multiplier = 1.0 + windup_blend * 3.0 + attack_kick * 4.0
	_lyre.rotation = Vector3(PI * 0.5, 0, 0)
	var cast := cast_pulse
	var t := cast_t()
	var env := cast_env()
	var live := 1.0 - ease01(death_t / 0.54) if dying else 1.0
	if time > 0.0:
		var lag := sin(gait_phase - 0.7) * stride_scale
		var beat := sin(time * 2.6) * idle_weight()
		var toss := sin(PI * t) * env if cast > 0.0 else 0.0
		_cords.rotation = Vector3(deg_to_rad(-14.0), deg_to_rad(67.0), 0)
		_cords.rotation += Vector3(0.22 * lag - 0.24 * toss, 0.12 * beat, 0.19 * step + 0.2 * attack_kick) * live
		_braid.rotation.z = (0.19 * lag + 0.09 * beat - 0.27 * toss + 0.2 * attack_kick) * live
		arm_r.rotation.z += 0.54 * windup_blend - 0.73 * attack_kick
		arm_r.rotation.x -= 0.93 * attack_kick
		arm_l.rotation.x += 0.13 * step - 0.18 * attack_kick
		_lyre.rotation.z += (0.11 * beat - 0.25 * attack_kick) * live
	var tremble := 0.2 + windup_blend + cast
	var glow := 2.0
	if cast > 0.0:
		match cast_key:
			"Q":
				# Carrier: winds the right hand across her chest, then flicks
				# it out wide to the right, the signal leaving it; shoulders
				# and head whip after it, the lyre swung back for balance.
				var flick := ease01((t - 0.075) / 0.12)
				var draw := ease01(t / 0.075) * env
				_arm(arm_r, Vector3(lerpf(-1.0, -1.45, flick), lerpf(0.66, -0.43, flick), lerpf(0.4, -0.74, flick)), draw)
				_arm(arm_l, Vector3(-0.4, 0, 0.85), flick * env)
				torso.rotation.y += lerpf(0.3, -0.5, flick) * draw
				head.rotation.y -= 0.45 * flick * env
				leg_r.rotation.x -= 0.12 * flick * env
				leg_l.rotation.x += 0.08 * flick * env
			"W":
				# Uptempo: a dancing strum, the right hand sweeping across the
				# strings while her shoulders sway against her hips and she
				# taps the beat out with a raised left foot, the lyre tipped
				# toward the strum.
				var strum := ease01((t - 0.07) / 0.13)
				var sway := sin(t * TAU * 1.5)
				_arm(arm_r, Vector3(-1.52, 0.35, lerpf(-0.66, 0.41, strum)), ease01(t / 0.12) * env)
				_arm(arm_l, Vector3(-1.12, -0.22, -0.05), ease01(t / 0.19) * env)
				_lyre.rotation.z += 0.42 * strum * env
				torso.rotation.y = 0.45 * sway * env
				torso.rotation.z = 0.15 * sway * env
				hips.rotation.y = -0.3 * sway * env
				leg_l.rotation.z = 0.13 * strum * env
				leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.18, strum * env)
				head.rotation.x = 0.2 * absf(sway) * env
				tremble += 2.0 * env
			"E":
				# Static: lunges into a jammer stance, the lyre thrust out
				# ahead at arm's length with its strings facing the line,
				# the right hand bracing the frame.
				var thrust := ease01(t / 0.18)
				_arm(arm_l, Vector3(-1.76, 0, -0.2), thrust * env)
				_arm(arm_r, Vector3(-1.91, 0, 0.26), thrust * env)
				_lyre.rotation.x = PI * 0.5 - 0.11 * thrust * env
				hips.position.y -= 0.018 * thrust * env
				hips.position.z += 0.1 * thrust * env
				torso.rotation.x += 0.3 * thrust * env
				leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.21, thrust * env)
				leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.19, thrust * env)
				head.rotation.x = -0.25 * thrust * env
				tremble += 3.0 * env
			"R":
				# Open Channel: raises the lyre high overhead with both hands
				# and arches back on her toes as she broadcasts, the lyre
				# slowly turning to send in every direction.
				var lift := ease01(t / 0.19)
				_arm(arm_l, Vector3(-2.83, 0, -0.23), lift * env)
				_arm(arm_r, Vector3(-2.32, -0.28, -0.93), lift * env)
				_lyre.rotation.y = 0.76 * sin(t * PI) * lift * env
				hips.position.y -= 0.012 * lift * env
				torso.rotation.x -= 0.32 * lift * env
				torso.rotation.y -= 0.48 * lift * env
				head.rotation.y += 0.34 * lift * env
				head.rotation.x = -0.45 * lift * env
				leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.12, lift * env)
				leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.12, lift * env)
				glow += 4.0 * env
				tremble += 2.0 * env
	# Swaying at rest: she strums a few bars to herself, the strings humming.
	var hum := ease01(_flourish()) * live
	if hum > 0.0:
		arm_r.rotation = arm_r.rotation.lerp(Vector3(-1.05, 0.0, 0.3 + 0.3 * sin(TAU * 3.0 * (motion.fidget_t(time) if motion else 0.0))), hum)
		tremble += 2.0 * hum
	for i in _strings.size():
		_strings[i].position.z = sin(time * 40.0 + i * 1.7) * 0.008 * tremble * live
		_strings[i].scale = Vector3.ONE
	for i in _waves.size():
		var p := fmod(time * 0.6 + i / 3.0, 1.0)
		var s := 0.6 + p * 0.9 * live + cast * 0.8
		_waves[i].scale = Vector3(s, s, s)
		_waves[i].visible = cast > 0.03 or windup_blend > 0.1
	for i in _fins.size():
		_fins[i].rotation.x = deg_to_rad(-18.0 - move_blend * 10.0 - sin(time * 3.0 + i) * 3.0 * live)
		if time > 0.0:
			# Swing each panel away from the thigh travelling underneath it.
			var a := TAU * i / 8.0
			var leg := leg_l if sin(a) > 0.0 else leg_r
			var push := -sin(leg.rotation.x) * cos(a) + sin(leg.rotation.z) * sin(a)
			# Round the handoff as the thigh passes under the fin.
			var width := 0.28 * stride_scale
			var flare := maxf(0.0, push)
			if absf(push) < width:
				flare = (push + width) * (push + width) / (4.0 * width)
			_fins[i].rotation.x -= 0.86 * flare * live
	_crown_mat.emission_energy_multiplier = glow + sin(time * 2.0) * 0.4 * live
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0
	_hang_braid()


func _motion() -> void:
	super()
	_hang_braid()


## The braid keeps hanging when she tips her head back, clear of her spine.
func _hang_braid() -> void:
	_braid.rotation.x = -1.4 * head.rotation.x if head.rotation.x < -0.001 else 0.0


## Death: the lyre's strings go slack and the carrier rings fade out.
func _death_extra(d: float) -> void:
	var settle := ease01(d / 0.74)
	hips.position.y = hip_height - 0.25 * ease01(d / 0.4)
	torso.rotation.z *= 1.0 - settle
	_lyre.rotation.z += 0.55 * settle
	_cords.rotation.x += 0.34 * settle
	_braid.rotation.z += 0.63 * settle
	for s in _strings:
		s.scale = Vector3(1, maxf(0.2, 1.0 - d), 1)
	for w in _waves:
		w.visible = false
	_hang_braid()


## Strength of the idle flourish for this model's own idle touch: the same
## calm gate ChampionModel._motion() uses (standing, not winding up,
## attacking or casting), so the touch never fights an attack or cast pose.
func _flourish() -> float:
	if motion == null:
		return 0.0
	var cast_w := cast_env() if cast_pulse > 0.0 else 0.0
	var calm := idle_weight() * (1.0 - windup_blend) * (1.0 - cast_w) * (1.0 - attack_kick)
	return motion.fidget_env(time) * calm


func _entrance_pose(w: float) -> void:
	# Gather at the strings, then release the last note with a conductor's sweep.
	var rise := ease01((entrance_t - 0.13) / 0.38)
	var sweep := ease01((entrance_t - 0.23) / 0.39)
	var beat := sin(PI * sweep)
	var sway := sin(5.0 * entrance_t)
	var step_out := 0.26 * w
	leg_l.rotation.z += step_out
	leg_r.rotation.z -= step_out
	hips.position.y -= hip_height * (1.0 - cos(step_out)) * 0.78
	hips.position.x += 0.075 * rise * w
	torso.rotation += Vector3(0.22 - 0.31 * rise, 0.32 - 0.63 * sweep, 0.14 * rise) * w
	head.rotation += Vector3(0.18 - 0.29 * rise, 0.35 * sweep, -0.09) * w
	_arm(arm_l, Vector3(-1.28 - 0.51 * rise, 0, -0.32 + 1.08 * rise), w)
	_lyre.rotation.z += (0.25 * rise + 0.13 * beat) * w
	_arm(arm_r, Vector3(-1.52 + 1.19 * sweep - 0.42 * beat, 0.14, 0.55 - 2.62 * sweep + 0.045 * sway), w)
