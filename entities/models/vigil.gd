extends ChampionModel
## Vigil, Fighter: a broad hull guard in square plate with a short shield on
## the left arm and a huge violet crystal fused in place of the right arm,
## cracks glowing up her neck. The crystal flares brighter through a fight:
## on a wind-up, on each hit and most on a cast.

var _crystal_mat: StandardMaterial3D
var _crack_mat: StandardMaterial3D


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "lunge:r", "W": "uppercut:r", "E": "sweep:r", "R": "power"}
	death_style = "forward"
	humanoid({"hip": 0.98, "hip_w": 0.15, "leg_w": 0.18, "torso_w": 0.56, "torso_h": 0.6, "torso_d": 0.32, "head_r": 0.0, "arm_w": 0.14, "arm_len": 0.62})
	stride = 0.45
	# Square helmet with a visor line.
	part(box(0.3, 0.32, 0.3), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	part(box(0.26, 0.04, 0.04), mat_core, Vector3(0, 0.02, 0.16), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.58, 0.05, 0.34), mat_team, Vector3(0, 0.66, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Left pauldron and shield.
	part(sphere(0.17, 10), mat_hull, Vector3(0.36, 0.72, 0), Vector3.ZERO, Vector3(1, 0.7, 1), torso)
	part(box(0.06, 0.55, 0.42), mat_hull, Vector3(0.08, 0.02, 0.1), Vector3.ZERO, Vector3.ONE, hand_l)
	part(box(0.02, 0.4, 0.04), mat_team, Vector3(0.12, 0.02, 0.1), Vector3.ZERO, Vector3.ONE, hand_l)
	part(box(0.02, 0.04, 0.3), mat_team, Vector3(0.12, 0.08, 0.1), Vector3.ZERO, Vector3.ONE, hand_l)
	# The crystal arm: overlapping shards down the right arm to a big fist.
	_crystal_mat = glass_mat(DarkRelay.NEBULA.lightened(0.2), 0.85, 1.4)
	part(prism(0.22, 0.5, 0.2), _crystal_mat, Vector3(0, -0.2, 0), Vector3(180, 0, 0), Vector3.ONE, arm_r)
	part(prism(0.16, 0.34, 0.16), _crystal_mat, Vector3(-0.08, -0.05, 0.02), Vector3(160, 0, 20), Vector3.ONE, arm_r)
	part(box(0.26, 0.28, 0.26), _crystal_mat, Vector3(0, -0.08, 0), Vector3(30, 40, 10), Vector3.ONE, hand_r)
	part(prism(0.12, 0.3, 0.12), _crystal_mat, Vector3(-0.1, 0.25, 0), Vector3(0, 0, 25), Vector3.ONE, arm_r)
	# Cracks creeping up the neck.
	_crack_mat = DarkRelay.glow_mat(DarkRelay.NEBULA.lightened(0.4), 1.5)
	part(box(0.02, 0.22, 0.02), _crack_mat, Vector3(-0.1, 0.78, 0.12), Vector3(0, 0, 18), Vector3.ONE, torso)
	part(box(0.02, 0.14, 0.02), _crack_mat, Vector3(-0.06, 0.86, 0.13), Vector3(0, 0, -25), Vector3.ONE, torso)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_l.rotation = Vector3(-0.9 - step * 0.2, 0, 0.15)
	var punch := attack_kick * 1.3 - windup_blend * 0.4
	arm_r.rotation = Vector3(-0.5 - punch - cast_pulse * 0.6, 0, -0.18)
	var glow := 1.4 + windup_blend * 1.5 + attack_kick * 2.0 + cast_pulse * 3.0
	_crystal_mat.emission_energy_multiplier = glow
	_crack_mat.emission_energy_multiplier = glow
