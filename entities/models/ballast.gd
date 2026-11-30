extends ChampionModel
## Ballast, Tank: a broad hauler in an exo-frame with a full cargo container
## strapped to its back, towering over its small head. Olive load lights run
## along the container's edges and flash on a cast; attacks are a heavy
## right-hand shove.

var _crate: Node3D
var _load_mat: StandardMaterial3D


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "lunge:r", "W": "guard", "E": "slam", "R": "leap"}
	death_style = "forward"
	humanoid({"hip": 0.85, "hip_w": 0.2, "leg_w": 0.22, "torso_w": 0.7, "torso_h": 0.55, "torso_d": 0.4, "head_r": 0.13, "arm_w": 0.17, "arm_len": 0.6})
	stride = 0.4
	lean = 0.2
	head.position += Vector3(0, -0.08, 0.06)
	part(box(0.16, 0.04, 0.06), mat_core, Vector3(0, 0.0, 0.12), Vector3.ZERO, Vector3.ONE, head)
	# Hydraulic struts down the outside of each leg.
	for leg in [leg_l, leg_r]:
		var s := 1.0 if leg == leg_l else -1.0
		part(cyl(0.035, 0.035, 0.7, 6), mat_tint, Vector3(0.13 * s, -0.42, -0.02), Vector3.ZERO, Vector3.ONE, leg)
	# Exo-frame shoulders around the head.
	for s in [-1.0, 1.0]:
		part(box(0.18, 0.3, 0.42), mat_trim, Vector3(0.3 * s, 0.82, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.74, 0.05, 0.41), mat_team, Vector3(0, 0.45, 0), Vector3.ZERO, Vector3.ONE, torso)
	# The container, taller than the head, with glowing load-light edges.
	_crate = pivot(Vector3(0, 0.95, -0.5), torso)
	part(box(0.9, 1.25, 0.55), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _crate)
	_load_mat = DarkRelay.glow_mat(tint, 1.2)
	for x in [-0.46, 0.46]:
		for z in [-0.28, 0.28]:
			part(box(0.035, 1.26, 0.035), _load_mat, Vector3(x, 0, z), Vector3.ZERO, Vector3.ONE, _crate)
	for y in [-0.63, 0.63]:
		part(box(0.92, 0.035, 0.035), _load_mat, Vector3(0, y, 0.28), Vector3.ZERO, Vector3.ONE, _crate)
		part(box(0.92, 0.035, 0.035), _load_mat, Vector3(0, y, -0.28), Vector3.ZERO, Vector3.ONE, _crate)
	for i in 3:
		part(box(0.8, 0.04, 0.02), mat_trim, Vector3(0, -0.4 + i * 0.4, -0.285), Vector3.ZERO, Vector3.ONE, _crate)
	# Big fists.
	for hand in [hand_l, hand_r]:
		part(box(0.22, 0.2, 0.24), mat_trim, Vector3(0, -0.06, 0.02), Vector3.ZERO, Vector3.ONE, hand)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_r.rotation.x += -windup_blend * 0.5 - attack_kick * 1.3
	_crate.rotation.x = -move_blend * 0.08 + sin(gait_phase * 2.0) * stride_scale * 0.03
	var heave := ease01(cast_pulse * 2.0 - 0.6)
	_crate.position.y = 0.95 + heave * 0.12
	torso.rotation.x += heave * 0.15
	_load_mat.emission_energy_multiplier = 1.0 + cast_pulse * 4.0
