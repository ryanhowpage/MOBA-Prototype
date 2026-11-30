extends ChampionModel
## Lodestar, Enchanter: Halcyon's navigation beacon in a body. Tall and calm,
## in white-and-gold Halcyon plating, with a slowly turning four-pointed star
## where a face would be and a long tabard of gold light lines. Her right hand
## gathers starlight while an attack winds up. Each spell has its own pose: a
## pointing throw (Q), a hand held out to the linked ally (W), both palms
## raised in a ward (E) and arms lifted high as she plants the star (R).

var _star: Node3D
var _star_mat: StandardMaterial3D
var _hand_mat: StandardMaterial3D
var _halo: MeshInstance3D


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "throw:r", "W": "pull:l", "E": "bless:r", "R": "plant:l"}
	death_style = "kneel"
	death_side = -1.0
	var plate := DarkRelay.hull_mat(Color(0.92, 0.9, 0.84))
	plate.roughness = 0.35
	plate.emission_enabled = true
	plate.emission = Color(0.95, 0.9, 0.8)
	plate.emission_energy_multiplier = 0.15
	DarkRelay.add_rim(plate, team_color, 0.04, 2.0)
	mat_hull = plate
	humanoid({"hip": 1.0, "hip_w": 0.13, "leg_w": 0.15, "torso_w": 0.42, "torso_h": 0.62, "torso_d": 0.28, "head_r": 0.0, "arm_w": 0.12, "arm_len": 0.66})
	stride = 0.4
	arm_swing = 0.2
	var gold := DarkRelay.glow_mat(Color(1.0, 0.82, 0.4), 1.2)
	# Gold trim at the joints and a long tabard front and back.
	for leg in [leg_l, leg_r]:
		part(torus(0.07, 0.1, 12), gold, Vector3(0, -0.5, 0), Vector3.ZERO, Vector3(1, 0.5, 1), leg)
		part(box(0.17, 0.12, 0.26), mat_trim, Vector3(0, -0.94, 0.04), Vector3.ZERO, Vector3.ONE, leg)
	part(box(0.3, 0.7, 0.03), gold, Vector3(0, -0.1, 0.16), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.3, 0.7, 0.03), gold, Vector3(0, -0.1, -0.16), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.44, 0.05, 0.3), mat_team, Vector3(0, 0.62, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Shoulder fins like compass needles.
	for s in [-1.0, 1.0]:
		part(prism(0.06, 0.34, 0.16), gold, Vector3(0.28 * s, 0.78, 0), Vector3(0, 0, -30 * s), Vector3.ONE, torso)
	part(sphere(0.09, 10), mat_trim, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	_hand_mat = DarkRelay.glow_mat(Color(1.0, 0.88, 0.5), 1.0)
	part(sphere(0.1, 10), _hand_mat, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	# The head: a slim neck collar and the turning four-pointed star.
	head = pivot(Vector3(0, 0.9, 0), torso)
	part(cyl(0.1, 0.13, 0.12, 12), mat_trim, Vector3(0, -0.16, 0), Vector3.ZERO, Vector3.ONE, head)
	_star = pivot(Vector3(0, 0.08, 0), head)
	_star_mat = DarkRelay.glow_mat(Color(1.0, 0.92, 0.6), 3.0)
	for i in 4:
		var ray := part(prism(0.09, 0.32, 0.05), _star_mat, Vector3.ZERO, Vector3(0, 0, 90.0 * i), Vector3.ONE, _star)
		ray.position = Vector3(sin(deg_to_rad(90.0 * i)) * -0.14, cos(deg_to_rad(90.0 * i)) * 0.14, 0)
	part(sphere(0.07, 10), DarkRelay.glow_mat(Color.WHITE, 4.0), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _star)
	_halo = part(torus(0.24, 0.27, 20), DarkRelay.glow_mat(team_color, 1.4), Vector3(0, 0.08, -0.06), Vector3(90, 0, 0), Vector3.ONE, head)


func _pose(delta: float) -> void:
	pose_humanoid()
	arm_r.rotation = Vector3(-windup_blend * 1.3 - attack_kick * 0.3 + step * 0.2, 0, -0.08)
	_hand_mat.emission_energy_multiplier = 1.0 + windup_blend * 4.0 + attack_kick * 5.0
	var cast := cast_pulse
	var t := 1.0 - cast
	var env := ease01(cast * 2.5)
	var spin := 0.6
	var glow := 3.0
	if cast > 0.0:
		match cast_kind:
			"skillshot":
				# Starline: a straight-armed point that throws the line of light.
				var throw := ease01(t * 4.0)
				arm_r.rotation = Vector3(-1.55 * env, 0, -0.05)
				torso.rotation.y = -0.25 * throw * env
				glow += 3.0 * env
			"ally_link":
				# Guiding Link: an open hand held out, the other at the chest.
				arm_r.rotation = Vector3(-1.2 * env, 0, -0.35 * env)
				arm_l.rotation = Vector3(-0.9 * env, 0, 0.6 * env)
				spin = 3.0
			"ally_shield":
				# Polaris Ward: both palms raised and forward.
				arm_l.rotation = Vector3(-1.9 * env, 0, 0.3 * env)
				arm_r.rotation = Vector3(-1.9 * env, 0, -0.3 * env)
				glow += 2.0 * env
			"beacon":
				# North Star: both arms lifted high, rising on her toes.
				var lift := ease01(t * 2.0)
				arm_l.rotation = Vector3(-2.9 * lift * env, 0, 0.25)
				arm_r.rotation = Vector3(-2.9 * lift * env, 0, -0.25)
				hips.position.y += 0.06 * env
				spin = 6.0
				glow += 5.0 * env
	_star.rotation.z += delta * spin
	_star_mat.emission_energy_multiplier = glow + sin(time * 1.3) * 0.3
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0
