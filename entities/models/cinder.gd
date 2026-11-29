extends ChampionModel
## Cinder, Assassin: a re-entry burn. Lean, scorched armor with glowing seams,
## a fin of ember shards on her back and heat blades on both forearms.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _blade_mat: StandardMaterial3D


func _build() -> void:
	humanoid({"hip": 0.98, "hip_w": 0.11, "leg_w": 0.13, "torso_w": 0.38, "torso_h": 0.52, "torso_d": 0.24, "head_r": 0.14, "arm_w": 0.1})
	lean = 0.3
	stride = 0.7
	var ember := DarkRelay.glow_mat(Color(1.0, 0.45, 0.15), 2.2)
	_blade_mat = ember
	for i in 4:
		part(prism(0.08, 0.3 - i * 0.04, 0.06), ember, Vector3(0, 0.62 - i * 0.12, -0.18 - i * 0.03), Vector3(-30, 0, 0), Vector3.ONE, torso)
	for arm in [arm_l, arm_r]:
		part(prism(0.04, 0.5, 0.1), ember, Vector3(0, -0.5, 0.08), Vector3(170, 0, 0), Vector3.ONE, arm)
	part(box(0.26, 0.05, 0.05), mat_core, Vector3(0, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.4, 0.04, 0.26), mat_team, Vector3(0, 0.45, 0), Vector3.ZERO, Vector3.ONE, torso)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_r.rotation.x -= windup_blend * 1.4 + attack_kick * 0.6
	_blade_mat.emission_energy_multiplier = 2.2 + windup_blend * 3.0 + cast_pulse * 4.0
