extends ChampionModel
## Cinder, Assassin: a Drifter courier who came in too steep and never cooled
## down. Lean and fast, in scorched heat-shield armor split by glowing seams,
## a swept fin of ember shards down her back, a narrow re-entry helmet with a
## white-hot visor slit, and long heat blades along both forearms. Thruster
## heels flare when she dashes.
##
## Each spell has its own pose over the cast pulse: a wide two-blade sweep
## (Q Ember Slash), a stamp and fists-down crouch as every seam flares white
## (W Flashover), a sprinter's lean with heels blazing (E Re-entry), and a
## coiled launch crouch, blades back, before she streaks through (R Burnout).
## Her basic attack alternates slashes from each blade.

var _blade_mat: StandardMaterial3D
var _seam_mat: StandardMaterial3D
var _visor_mat: StandardMaterial3D
var _heel_mat: StandardMaterial3D
var _fin: Array[Node3D] = []
var _blades: Array[Node3D] = []
var _swing := 0


func _build() -> void:
	ability_anims = {"Q": "sweep:r", "W": "stomp", "E": "vanish", "R": "lunge"}
	death_style = "forward"
	var scorch := DarkRelay.hull_mat(Color(0.16, 0.1, 0.09))
	scorch.roughness = 0.8
	DarkRelay.add_rim(scorch, team_color, 0.035, 2.0)
	mat_hull = scorch
	humanoid({"hip": 0.98, "hip_w": 0.11, "leg_w": 0.13, "torso_w": 0.38, "torso_h": 0.5, "torso_d": 0.24, "head_r": 0.0, "arm_w": 0.1, "arm_len": 0.6})
	lean = 0.3
	stride = 0.7
	arm_swing = 0.5
	_seam_mat = DarkRelay.glow_mat(Color(1.0, 0.5, 0.2), 2.0)
	_blade_mat = DarkRelay.glow_mat(Color(1.0, 0.45, 0.15), 2.2)
	_heel_mat = DarkRelay.glow_mat(Color(1.0, 0.65, 0.3), 1.0)
	# Heat-shield plates with glowing seams between them.
	for i in 4:
		part(box(0.36, 0.1, 0.035), mat_trim, Vector3(0, 0.26 + i * 0.12, 0.125), Vector3(-8, 0, 0), Vector3.ONE, torso)
		part(box(0.37, 0.015, 0.03), _seam_mat, Vector3(0, 0.32 + i * 0.12, 0.13), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.02, 0.48, 0.03), _seam_mat, Vector3(0, 0.42, 0.135), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.4, 0.04, 0.26), mat_team, Vector3(0, 0.18, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Swept fin of ember shards down the back.
	for i in 5:
		var f := pivot(Vector3(0, 0.66 - i * 0.1, -0.13 - i * 0.025), torso)
		part(prism(0.06, 0.32 - i * 0.04, 0.05), _blade_mat, Vector3(0, 0.12, 0), Vector3(-40, 0, 0), Vector3.ONE, f)
		_fin.append(f)
	# Re-entry helmet: narrow, swept back, with a white-hot visor slit.
	head = pivot(Vector3(0, 0.8, 0.02), torso)
	part(sphere(0.15, 12), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3(0.9, 1.0, 1.25), head)
	part(prism(0.12, 0.2, 0.08), mat_trim, Vector3(0, 0.05, -0.16), Vector3(-75, 0, 0), Vector3.ONE, head)
	_visor_mat = DarkRelay.glow_mat(Color(1.0, 0.85, 0.6), 3.0)
	part(box(0.2, 0.025, 0.04), _visor_mat, Vector3(0, 0.01, 0.17), Vector3.ZERO, Vector3.ONE, head)
	# Heat blades along both forearms.
	for arm in [arm_l, arm_r]:
		var b := pivot(Vector3(0, -0.4, 0.06), arm)
		part(prism(0.035, 0.55, 0.1), _blade_mat, Vector3(0, -0.12, 0), Vector3(170, 0, 0), Vector3.ONE, b)
		part(box(0.05, 0.12, 0.08), mat_trim, Vector3(0, 0.08, -0.02), Vector3.ZERO, Vector3.ONE, b)
		_blades.append(b)
	part(sphere(0.07, 8), mat_trim, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	part(sphere(0.07, 8), mat_trim, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	# Shin guards and thruster heels.
	for leg in [leg_l, leg_r]:
		part(box(0.14, 0.3, 0.06), mat_trim, Vector3(0, -0.62, 0.08), Vector3.ZERO, Vector3.ONE, leg)
		part(cyl(0.04, 0.06, 0.1, 8), _heel_mat, Vector3(0, -0.93, -0.1), Vector3(-70, 0, 0), Vector3.ONE, leg)


func on_attack() -> void:
	super.on_attack()
	_swing = 1 - _swing


func _pose(_delta: float) -> void:
	pose_humanoid()
	# Attack: alternating slashes from each blade.
	var swing_arm := arm_r if _swing == 0 else arm_l
	var side := -1.0 if _swing == 0 else 1.0
	swing_arm.rotation.x -= windup_blend * 1.5 + attack_kick * 0.4
	swing_arm.rotation.z += side * (windup_blend * 0.4 - attack_kick * 0.9)
	var seam := 2.0 + sin(time * 5.0) * 0.3 + windup_blend
	var blade := 2.2 + windup_blend * 3.0 + attack_kick * 2.0
	var heel := 1.0 + move_blend * 2.0
	var t := 1.0 - cast_pulse
	var env := ease01(cast_pulse * 2.5)
	var key := cast_key if cast_pulse > 0.0 else ""
	match key:
		"Q":
			# Ember Slash: both blades sweep wide across in front.
			var cut := ease01((t - 0.1) * 5.0)
			arm_l.rotation = Vector3(-1.5 * env, 0, lerpf(1.2, -0.4, cut) * env)
			arm_r.rotation = Vector3(-1.5 * env, 0, lerpf(-1.2, 0.4, cut) * env)
			torso.rotation.y += lerpf(0.5, -0.5, cut) * env
			blade += 5.0 * env
		"W":
			# Flashover: a stamp and a fists-down crouch; every seam goes white.
			hips.position.y -= 0.15 * env
			arm_l.rotation = Vector3(0.2 * env, 0, 0.5 * env)
			arm_r.rotation = Vector3(0.2 * env, 0, -0.5 * env)
			torso.rotation.x += 0.25 * env
			leg_l.rotation.x = -0.4 * env
			seam += 7.0 * env
			heel += 3.0 * env
		"E":
			# Re-entry: a sprinter's lean, heels blazing.
			torso.rotation.x += 0.45 * env
			arm_l.rotation = Vector3(0.8 * env, 0, 0.2 * env)
			arm_r.rotation = Vector3(0.8 * env, 0, -0.2 * env)
			leg_l.rotation.x = -0.6 * env
			leg_r.rotation.x = 0.6 * env
			heel += 6.0 * env
		"R":
			# Burnout: a coiled launch crouch, blades back, everything flaring.
			hips.position.y -= 0.2 * env
			torso.rotation.x += 0.5 * env
			arm_l.rotation = Vector3(1.0 * env, 0, 0.6 * env)
			arm_r.rotation = Vector3(1.0 * env, 0, -0.6 * env)
			seam += 5.0 * env
			blade += 5.0 * env
			heel += 8.0 * env
	for i in _fin.size():
		_fin[i].rotation.x = sin(time * 6.0 + i) * 0.05 + move_blend * 0.25 + cast_pulse * 0.3
	_seam_mat.emission_energy_multiplier = seam
	_blade_mat.emission_energy_multiplier = blade
	_heel_mat.emission_energy_multiplier = heel
	_visor_mat.emission_energy_multiplier = 3.0 + cast_pulse * 3.0
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0
