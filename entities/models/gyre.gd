extends ChampionModel
## Gyre, Warden: a gas-giant storm. A banded orange sphere for a head, a heavy
## torso, and three storm rings that spin around the waist, faster when she casts.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _rings: Node3D


func _build() -> void:
	humanoid({"hip": 0.9, "hip_w": 0.16, "leg_w": 0.18, "torso_w": 0.56, "torso_h": 0.56, "torso_d": 0.36, "head_r": 0.0, "arm_w": 0.14})
	head.position.y += 0.08
	part(sphere(0.25, 16), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	for i in 3:
		part(torus(0.24, 0.27, 20), mat_tint if i != 1 else mat_core, Vector3(0, -0.1 + i * 0.1, 0), Vector3.ZERO, Vector3(1, 0.4, 1), head)
	part(sphere(0.05, 8), DarkRelay.glow_mat(Color(1.0, 0.35, 0.2), 3.0), Vector3(0.1, -0.05, 0.22), Vector3.ZERO, Vector3.ONE, head)
	_rings = pivot(Vector3(0, 0.3, 0), torso)
	for i in 3:
		part(torus(0.42 + i * 0.08, 0.45 + i * 0.08, 28), mat_tint if i % 2 == 0 else mat_team, Vector3(0, i * 0.08, 0), Vector3(8 * i, 0, 6 * (i - 1)), Vector3(1, 0.5, 1), _rings)
	for h in [hand_l, hand_r]:
		part(sphere(0.09, 10), mat_trim, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, h)


func _pose(_delta: float) -> void:
	pose_humanoid()
	_rings.rotation.y = time * (1.5 + cast_pulse * 6.0)
	arm_l.rotation.z += windup_blend * 0.8
	arm_r.rotation.z -= windup_blend * 0.8
