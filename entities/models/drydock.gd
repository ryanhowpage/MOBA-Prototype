extends ChampionModel
## Drydock, Tank: a Kestrel repair rig that walked off its berth. A broad,
## boxy frame of yellow-striped gantry beams on two thick legs, welding arms
## folded at its sides, a cockpit lit in the team color and loose cable spools
## on its back. The right welding tip flares while an attack winds up. Each
## spell has its own pose: a recoiling rivet shot (Q), both arms swung out to
## raise the scaffold (W), a forward clamp (E) and arms planted wide as the
## dock goes up (R).

var _weld_mat: StandardMaterial3D
var _cockpit_mat: StandardMaterial3D
var _spools: Array = []


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "aim:r", "W": "summon", "E": "lunge:r", "R": "slam"}
	death_style = "forward"
	var frame := DarkRelay.hull_mat(Color(0.3, 0.3, 0.32))
	frame.roughness = 0.7
	frame.metallic = 0.4
	DarkRelay.add_rim(frame, team_color, 0.04, 2.0)
	mat_hull = frame
	humanoid({"hip": 0.85, "hip_w": 0.2, "leg_w": 0.24, "torso_w": 0.74, "torso_h": 0.62, "torso_d": 0.5, "head_r": 0.0, "arm_w": 0.18, "arm_len": 0.62})
	stride = 0.38
	arm_swing = 0.18
	var yellow := DarkRelay.hull_mat(Color(0.95, 0.78, 0.2))
	yellow.roughness = 0.6
	# Hazard stripes across the gantry beams.
	for i in 4:
		part(box(0.76, 0.05, 0.02), yellow if i % 2 == 0 else mat_trim, Vector3(0, 0.08 + i * 0.12, 0.26), Vector3(0, 0, 18), Vector3(1, 1, 1), torso)
	# Gantry beams up the corners.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			part(box(0.07, 0.68, 0.07), yellow, Vector3(0.36 * sx, 0.32, 0.24 * sz), Vector3.ZERO, Vector3.ONE, torso)
	# Thick legs with wide feet.
	for leg in [leg_l, leg_r]:
		part(box(0.34, 0.16, 0.42), mat_trim, Vector3(0, -0.82, 0.06), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.26, 0.08, 0.26), yellow, Vector3(0, -0.4, 0.0), Vector3.ZERO, Vector3.ONE, leg)
	# Welding arms: a claw on the left, a welding tip on the right.
	part(box(0.12, 0.16, 0.12), mat_trim, Vector3(0, -0.06, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	for s in [-1.0, 1.0]:
		part(box(0.04, 0.16, 0.05), yellow, Vector3(0.05 * s, -0.18, 0.03), Vector3(0, 0, 10 * s), Vector3.ONE, hand_l)
	part(cyl(0.05, 0.03, 0.16, 8), mat_trim, Vector3(0, -0.12, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	_weld_mat = DarkRelay.glow_mat(Color(0.6, 0.9, 1.0), 1.5)
	part(sphere(0.04, 8), _weld_mat, Vector3(0, -0.22, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	# Cable spools on the back.
	for s in [-1.0, 1.0]:
		var sp := pivot(Vector3(0.2 * s, 0.5, -0.3), torso)
		part(cyl(0.12, 0.12, 0.1, 14), mat_trim, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, sp)
		part(torus(0.07, 0.11, 12), DarkRelay.glow_mat(Color(1.0, 0.55, 0.2), 0.8), Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, sp)
		_spools.append(sp)
	# The cockpit: a squat box with a team-lit window.
	head = pivot(Vector3(0, 0.78, 0.06), torso)
	part(box(0.4, 0.26, 0.34), frame, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	_cockpit_mat = DarkRelay.glow_mat(team_color, 1.6)
	part(box(0.32, 0.12, 0.03), _cockpit_mat, Vector3(0, 0.03, 0.18), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.44, 0.04, 0.38), yellow, Vector3(0, 0.15, 0), Vector3.ZERO, Vector3.ONE, head)
	part(cyl(0.01, 0.01, 0.2, 6), mat_trim, Vector3(0.15, 0.25, -0.1), Vector3.ZERO, Vector3.ONE, head)
	part(sphere(0.025, 6), DarkRelay.glow_mat(Color(1.0, 0.6, 0.2), 3.0), Vector3(0.15, 0.36, -0.1), Vector3.ZERO, Vector3.ONE, head)


func _pose(delta: float) -> void:
	pose_humanoid()
	arm_r.rotation = Vector3(-windup_blend * 1.2 - attack_kick * 0.35 + step * 0.2, 0, -0.1)
	_weld_mat.emission_energy_multiplier = 1.5 + windup_blend * 5.0 + attack_kick * 6.0
	var cast := cast_pulse
	var t := 1.0 - cast
	var env := ease01(cast * 2.5)
	var spool_spin := 0.0
	if cast > 0.0:
		match cast_kind:
			"skillshot":
				# Rivet Gun: arm out, then a hard recoil.
				var kick := ease01(t * 5.0)
				arm_r.rotation = Vector3(-1.5 * env + 0.3 * kick * env, 0, -0.05)
				torso.rotation.x -= 0.12 * kick * env
				_weld_mat.emission_energy_multiplier += 6.0 * env
			"wall":
				# Scaffold Wall: both arms swing out wide, spools paying out cable.
				var open := ease01(t * 3.0)
				arm_l.rotation = Vector3(-0.6 * env, 0, 1.2 * open * env)
				arm_r.rotation = Vector3(-0.6 * env, 0, -1.2 * open * env)
				spool_spin = 20.0 * env
			"engage_dash":
				# Tow Clamp: leaning in, claw first.
				arm_l.rotation = Vector3(-1.6 * env, 0, 0.1)
				torso.rotation.x += 0.25 * env
			"dock_ring":
				# Dry Dock: arms planted wide and low, cockpit glaring.
				hips.position.y -= 0.12 * env
				arm_l.rotation = Vector3(0.4 * env, 0, 0.9 * env)
				arm_r.rotation = Vector3(0.4 * env, 0, -0.9 * env)
				leg_l.rotation.z = 0.15 * env
				leg_r.rotation.z = -0.15 * env
				spool_spin = 30.0 * env
	for sp in _spools:
		sp.rotation.x += delta * spool_spin
	_cockpit_mat.emission_energy_multiplier = 1.6 + cast * 3.0
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.1
	else:
		head.rotation.z = 0.0
