extends ChampionModel
## Goobler, Fighter: a debris-field wrangler in a scuffed, patched EVA suit.
## Burnt-orange plating over a dark undersuit, a cracked visor with a glowing
## seam, a tether-hook launcher strapped to the right forearm, and a frame of
## maneuvering jets on the back. Suit lights take the team color. The
## launcher's coil charges while an attack winds up and kicks on release.
## Each spell has its own pose: a pointing call with the launcher (Q), a fist
## raised as the jets flare gold (W), a beckoning two-arm pull (E) and a
## braced, arms-down roar with the jets at full burn (R).

var _suit: StandardMaterial3D
var _visor_mat: StandardMaterial3D
var _crack_mat: StandardMaterial3D
var _coil_mat: StandardMaterial3D
var _jet_mat: StandardMaterial3D
var _launcher: Node3D
var _hook: Node3D
var _jets: Array = []


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "thrust", "W": "raise", "E": "pull:l", "R": "summon"}
	death_style = "spin"
	# Burnt-orange suit, matte and dented, with the team's glowing edge.
	_suit = DarkRelay.hull_mat(Color(0.62, 0.36, 0.2))
	_suit.roughness = 0.8
	_suit.metallic = 0.15
	DarkRelay.add_rim(_suit, team_color, 0.04, 2.0)
	mat_hull = _suit
	humanoid({"hip": 0.9, "hip_w": 0.16, "leg_w": 0.19, "torso_w": 0.56, "torso_h": 0.55, "torso_d": 0.36, "head_r": 0.0, "arm_w": 0.16, "arm_len": 0.6})
	stride = 0.5
	arm_swing = 0.35
	# Heavy mag boots and ribbed joints in the dark undersuit.
	for leg in [leg_l, leg_r]:
		part(box(0.24, 0.18, 0.34), mat_trim, Vector3(0, -0.84, 0.05), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.25, 0.03, 0.35), mat_team, Vector3(0, -0.93, 0.05), Vector3.ZERO, Vector3.ONE, leg)
		part(torus(0.09, 0.12, 12), mat_trim, Vector3(0, -0.45, 0), Vector3.ZERO, Vector3(1, 0.6, 1), leg)
	for arm in [arm_l, arm_r]:
		part(torus(0.07, 0.1, 12), mat_trim, Vector3(0, -0.3, 0), Vector3.ZERO, Vector3(1, 0.6, 1), arm)
	part(sphere(0.1, 10), mat_trim, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	# Patches: mismatched plates riveted over old damage.
	part(box(0.2, 0.16, 0.03), mat_trim, Vector3(-0.14, 0.4, 0.19), Vector3(0, 0, 8), Vector3.ONE, torso)
	part(box(0.14, 0.12, 0.03), mat_tint, Vector3(0.16, 0.24, 0.19), Vector3(0, 0, -12), Vector3.ONE, torso)
	for i in 3:
		part(box(0.05, 0.025, 0.02), mat_team, Vector3(0.1 + i * 0.05, 0.56, 0.2), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.58, 0.04, 0.38), mat_team, Vector3(0, 0.18, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Tether-hook launcher on the right forearm: a barrel, a charge coil and
	# a three-pronged grapple head.
	_launcher = pivot(Vector3(0, -0.36, 0.06), arm_r)
	part(box(0.16, 0.26, 0.17), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _launcher)
	part(cyl(0.05, 0.05, 0.3, 10), mat_trim, Vector3(0, -0.08, 0.1), Vector3.ZERO, Vector3.ONE, _launcher)
	_coil_mat = DarkRelay.glow_mat(tint, 1.0)
	for i in 3:
		part(torus(0.045, 0.065, 10), _coil_mat, Vector3(0, 0.02 - i * 0.07, 0.1), Vector3.ZERO, Vector3(1, 0.5, 1), _launcher)
	_hook = pivot(Vector3(0, -0.25, 0.1), _launcher)
	for k in 3:
		part(prism(0.03, 0.1, 0.03), mat_tint, Vector3(0, -0.04, 0), Vector3(0, k * 120.0, 160), Vector3.ONE, _hook)
	# Maneuvering-jet frame on the back: a squat pack and four angled jets.
	part(box(0.44, 0.44, 0.2), _suit, Vector3(0, 0.44, -0.27), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.5, 0.05, 0.08), mat_trim, Vector3(0, 0.7, -0.33), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.5, 0.05, 0.08), mat_trim, Vector3(0, 0.2, -0.33), Vector3.ZERO, Vector3.ONE, torso)
	_jet_mat = DarkRelay.glow_mat(Color(1.0, 0.7, 0.35), 1.4)
	for sx in [-1.0, 1.0]:
		for sy in [0.0, 1.0]:
			var at := Vector3(0.27 * sx, 0.22 + sy * 0.46, -0.34)
			part(cyl(0.045, 0.055, 0.1, 8), mat_trim, at, Vector3(0, 0, 25 * sx), Vector3.ONE, torso)
			var j := part(cyl(0.04, 0.0, 0.18, 8), _jet_mat, at + Vector3(0.04 * sx, -0.11, 0), Vector3(180, 0, -25 * sx), Vector3.ONE, torso)
			_jets.append(j)
	# Boxy helmet with a cracked visor: a dark plate split by a glowing seam.
	head = pivot(Vector3(0, 0.85, 0.01), torso)
	part(box(0.42, 0.4, 0.42), _suit, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	part(torus(0.2, 0.27, 16), mat_trim, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3(1, 0.45, 1), head)
	_visor_mat = DarkRelay.glow_mat(team_color.lerp(Color(0.2, 0.25, 0.3), 0.55), 0.8)
	_visor_mat.metallic = 0.8
	_visor_mat.roughness = 0.2
	part(box(0.34, 0.2, 0.04), _visor_mat, Vector3(0, 0.02, 0.21), Vector3.ZERO, Vector3.ONE, head)
	_crack_mat = DarkRelay.glow_mat(Color(1.0, 0.75, 0.45), 2.0)
	part(box(0.012, 0.16, 0.012), _crack_mat, Vector3(0.05, 0.03, 0.235), Vector3(0, 0, 28), Vector3.ONE, head)
	part(box(0.01, 0.08, 0.012), _crack_mat, Vector3(0.09, -0.03, 0.235), Vector3(0, 0, -40), Vector3.ONE, head)
	# A headlamp and a bent antenna.
	part(cyl(0.03, 0.03, 0.04, 8), mat_core, Vector3(-0.16, 0.16, 0.2), Vector3(90, 0, 0), Vector3.ONE, head)
	part(cyl(0.008, 0.008, 0.24, 6), mat_trim, Vector3(0.15, 0.3, -0.1), Vector3(10, 0, -25), Vector3.ONE, head)


func _pose(delta: float) -> void:
	pose_humanoid()
	# The launcher comes up to aim while an attack winds up, and kicks on release.
	arm_r.rotation = Vector3(-windup_blend * 1.4 - attack_kick * 0.3 + step * 0.3, 0, -0.06)
	_coil_mat.emission_energy_multiplier = 1.0 + windup_blend * 4.0 + attack_kick * 6.0
	_hook.position.y = -0.25 - attack_kick * 0.25
	var cast := cast_pulse
	var t := 1.0 - cast
	var env := ease01(cast * 2.5)
	var jet := 0.5 + move_blend * 0.5
	var jet_color := Color(1.0, 0.7, 0.35)
	var crack := 2.0
	if cast > 0.0:
		match cast_kind:
			"pet_leap":
				# Intercept Course: snaps the launcher arm out at the target,
				# the other hand cupped at the helmet as he calls the pet in.
				var point := ease01(t * 4.0)
				arm_r.rotation = Vector3(-1.55 * point * env, 0, -0.05)
				arm_l.rotation = Vector3(-2.4 * env, 0, 0.55 * env)
				torso.rotation.y = -0.3 * point * env
				_coil_mat.emission_energy_multiplier += 6.0 * env
			"pet_frenzy":
				# Solar Flare: a fist punched straight up, chest out, jets
				# flaring gold.
				var up := ease01(t * 3.0)
				arm_l.rotation = Vector3(-2.9 * up * env, 0, 0.15)
				torso.rotation.x -= 0.18 * up * env
				jet += cast * 2.0
				jet_color = Color(1.0, 0.82, 0.25)
			"pet_heel":
				# Docking Burn: both arms reach out, then pull back to the chest
				# in a beckoning sweep while the visor seam flashes blue.
				var reach := 1.0 - ease01(t * 2.5)
				arm_l.rotation = Vector3(-1.4 * reach * env - 0.3 * env, 0, 0.4 * (1.0 - reach) * env)
				arm_r.rotation = Vector3(-1.4 * reach * env - 0.3 * env, 0, -0.4 * (1.0 - reach) * env)
				torso.rotation.x -= 0.15 * (1.0 - reach) * env
				jet_color = Color(0.45, 0.8, 1.0)
				crack += 4.0 * env
			"pet_grow":
				# Red Giant: drops into a wide brace, arms flung down and back,
				# and roars, jets at full burn and the visor crack glowing red.
				var brace := ease01(t * 2.0)
				arm_l.rotation = Vector3(0.7 * brace * env, 0, 0.7 * brace * env)
				arm_r.rotation = Vector3(0.7 * brace * env, 0, -0.7 * brace * env)
				hips.position.y -= 0.14 * env
				leg_l.rotation.x = -0.3 * env
				leg_r.rotation.x = 0.3 * env
				head.rotation.x = -0.25 * brace * env
				jet += cast * 3.0
				jet_color = Color(1.0, 0.3, 0.2)
				crack += 5.0 * env
	for j in _jets:
		j.scale = Vector3(1.0, jet, 1.0)
	_jet_mat.albedo_color = jet_color
	_jet_mat.emission = jet_color
	_jet_mat.emission_energy_multiplier = 1.2 + cast * 4.0
	_crack_mat.emission_energy_multiplier = crack + sin(time * 3.1) * 0.4
	if cast_kind == "pet_grow" and cast > 0.0:
		_crack_mat.emission = Color(1.0, 0.3, 0.2)
	else:
		_crack_mat.emission = Color(1.0, 0.75, 0.45)
	_hook.rotation.y += delta * (2.0 + windup_blend * 10.0)
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	elif cast <= 0.0:
		head.rotation.z = 0.0
		head.rotation.x = 0.0
