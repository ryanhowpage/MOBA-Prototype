extends ChampionModel
## Corvid, Assassin: a Kestrel recon pilot wired into a swarm of scout drones.
## Slim, in dark recon armor made of overlapping drone shells, each with a
## pinpoint team-colored eye; a narrow visor slit and a crest of folded drone
## wings. Blades of drone shell on both forearms flick out while an attack
## winds up. Each spell has its own pose: a backhand fling of drones (Q), a
## crouch as the shells lift off (W), a lunge forward (E) and a low coil
## before Flock Strike (R). Scatter itself hides the body (StatusFx).

var _shells: Array = []
var _eye_mats: Array = []
var _visor_mat: StandardMaterial3D
var _blades: Array = []


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "sweep:r", "W": "vanish", "E": "lunge:l", "R": "spin:l"}
	death_style = "spin"
	death_side = -1.0
	var shell := DarkRelay.hull_mat(Color(0.14, 0.15, 0.2))
	shell.roughness = 0.3
	shell.metallic = 0.5
	DarkRelay.add_rim(shell, team_color, 0.035, 2.0)
	mat_hull = shell
	humanoid({"hip": 0.9, "hip_w": 0.12, "leg_w": 0.14, "torso_w": 0.38, "torso_h": 0.5, "torso_d": 0.26, "head_r": 0.0, "arm_w": 0.11, "arm_len": 0.58})
	stride = 0.55
	arm_swing = 0.45
	# Overlapping drone-shell plates down the torso and thighs, each with an eye.
	var rows := [[0.5, 3], [0.32, 3], [0.14, 2]]
	for r in rows:
		for i in int(r[1]):
			var x: float = (float(i) - (float(r[1]) - 1.0) / 2.0) * 0.13
			var p := part(box(0.12, 0.1, 0.05), shell, Vector3(x, r[0], 0.15), Vector3(-12, 0, 0), Vector3.ONE, torso)
			_shells.append(p)
			var em := DarkRelay.glow_mat(team_color, 2.0)
			_eye_mats.append(em)
			part(sphere(0.015, 6), em, Vector3(0, 0, 0.03), Vector3.ZERO, Vector3.ONE, p)
	for leg in [leg_l, leg_r]:
		part(box(0.15, 0.2, 0.18), shell, Vector3(0, -0.2, 0.02), Vector3(-8, 0, 0), Vector3.ONE, leg)
		part(box(0.14, 0.1, 0.24), mat_trim, Vector3(0, -0.86, 0.04), Vector3.ZERO, Vector3.ONE, leg)
	# Forearm blades.
	for arm in [arm_l, arm_r]:
		var bl := part(prism(0.03, 0.34, 0.08), DarkRelay.glow_mat(Color(1.0, 0.3, 0.35), 1.2), Vector3(0, -0.36, 0.06), Vector3(180, 0, 0), Vector3.ONE, arm)
		_blades.append(bl)
	part(sphere(0.08, 8), mat_trim, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	part(sphere(0.08, 8), mat_trim, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	# Folded drone wings on the back.
	for s in [-1.0, 1.0]:
		part(prism(0.04, 0.5, 0.2), shell, Vector3(0.12 * s, 0.4, -0.2), Vector3(-20, 0, 25 * s), Vector3.ONE, torso)
	# Narrow helmet with a visor slit and a crest of three small drones.
	head = pivot(Vector3(0, 0.78, 0.01), torso)
	part(sphere(0.17, 12), shell, Vector3.ZERO, Vector3.ZERO, Vector3(0.9, 1.05, 1.1), head)
	_visor_mat = DarkRelay.glow_mat(Color(1.0, 0.3, 0.35), 2.0)
	part(box(0.22, 0.03, 0.04), _visor_mat, Vector3(0, 0.02, 0.17), Vector3.ZERO, Vector3.ONE, head)
	for i in 3:
		part(box(0.06, 0.04, 0.14), shell, Vector3(0, 0.18 + i * 0.03, -0.04 - i * 0.07), Vector3(-20 - i * 10, 0, 0), Vector3.ONE, head)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_r.rotation = Vector3(-windup_blend * 1.2 - attack_kick * 0.5 + step * 0.4, 0, -0.1)
	for b in _blades:
		b.scale = Vector3(1, 1.0 + windup_blend * 0.6 + attack_kick * 0.4, 1)
	var cast := cast_pulse
	var t := 1.0 - cast
	var env := ease01(cast * 2.5)
	var lift := 0.0
	var eye := 2.0
	if cast > 0.0:
		match cast_kind:
			"skillshot":
				# Peck Swarm: a backhand fling across the body.
				var fling := ease01(t * 4.0)
				arm_r.rotation = Vector3(-1.4 * env, 0, lerpf(0.9, -0.6, fling) * env)
				torso.rotation.y = lerpf(0.4, -0.3, fling) * env
				eye += 3.0 * env
			"scatter":
				# Scatter: crouch, and the shells lift off the body.
				hips.position.y -= 0.12 * env
				lift = 0.12 * env
				eye += 4.0 * env
			"reform":
				# Reform: a lunge forward, blade arm leading.
				leg_l.rotation.x = -0.6 * env
				leg_r.rotation.x = 0.5 * env
				torso.rotation.x += 0.3 * env
				arm_r.rotation = Vector3(-1.6 * env, 0, -0.1)
			"flock_strike":
				# Flock Strike: a low coil, both blades back, eyes blazing.
				hips.position.y -= 0.18 * env
				arm_l.rotation = Vector3(0.8 * env, 0, 0.5 * env)
				arm_r.rotation = Vector3(0.8 * env, 0, -0.5 * env)
				torso.rotation.x += 0.35 * env
				eye += 6.0 * env
	for i in _shells.size():
		var p: Node3D = _shells[i]
		p.position.z = 0.15 + lift * (1.0 + float(i % 3) * 0.5)
	for m in _eye_mats:
		m.emission_energy_multiplier = eye + sin(time * 4.0) * 0.4
	_visor_mat.emission_energy_multiplier = eye
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0
