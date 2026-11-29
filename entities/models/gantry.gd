extends ChampionModel
## Gantry, Fighter: a launch-tower worker. A broad frame in a yellow lattice
## harness with a crane arm on the right shoulder that ends in a cargo hook.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _crane: Node3D
var _boom: Node3D
var _hook: Node3D


func _build() -> void:
	humanoid({"hip": 0.95, "hip_w": 0.16, "leg_w": 0.18, "torso_w": 0.58, "torso_h": 0.58, "torso_d": 0.34, "head_r": 0.15, "arm_w": 0.14})
	part(cyl(0.18, 0.2, 0.08, 12), mat_tint, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.24, 0.04, 0.05), mat_core, Vector3(0, 0.0, 0.13), Vector3.ZERO, Vector3.ONE, head)
	for s in [-1.0, 1.0]:
		part(box(0.05, 0.6, 0.05), mat_tint, Vector3(0.15 * s, 0.46, 0.17), Vector3(0, 0, 14 * s), Vector3.ONE, torso)
		part(box(0.05, 0.6, 0.05), mat_tint, Vector3(0.15 * s, 0.46, 0.17), Vector3(0, 0, -14 * s), Vector3.ONE, torso)
	part(box(0.6, 0.05, 0.36), mat_team, Vector3(0, 0.26, 0), Vector3.ZERO, Vector3.ONE, torso)
	_crane = pivot(Vector3(-0.3, 0.8, -0.1), torso)
	part(cyl(0.08, 0.1, 0.16, 10), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _crane)
	_boom = pivot(Vector3(0, 0.08, 0), _crane)
	for s in [-1.0, 1.0]:
		part(box(0.03, 0.03, 1.1), mat_tint, Vector3(0.06 * s, 0.06, 0.5), Vector3.ZERO, Vector3.ONE, _boom)
		part(box(0.03, 0.03, 1.1), mat_trim, Vector3(0.06 * s, -0.06, 0.5), Vector3.ZERO, Vector3.ONE, _boom)
	for i in 6:
		part(box(0.15, 0.02, 0.02), mat_trim, Vector3(0, 0.06, 0.05 + i * 0.2), Vector3(0, 35 if i % 2 == 0 else -35, 0), Vector3.ONE, _boom)
	_hook = pivot(Vector3(0, 0, 1.02), _boom)
	part(cyl(0.008, 0.008, 0.4, 4), mat_trim, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3.ONE, _hook)
	part(torus(0.05, 0.085, 10), mat_core, Vector3(0, -0.46, 0), Vector3(90, 0, 0), Vector3.ONE, _hook)
	for h in [hand_l, hand_r]:
		part(box(0.18, 0.16, 0.18), mat_trim, Vector3(0, -0.06, 0), Vector3.ZERO, Vector3.ONE, h)


func _pose(_delta: float) -> void:
	pose_humanoid()
	_boom.rotation.x = -0.5 + windup_blend * 0.9 + attack_kick * 0.5
	_crane.rotation.y = sin(time * 0.7) * 0.2 + cast_pulse * 2.5
	_hook.rotation.x = -_boom.rotation.x + sin(time * 2.0) * 0.15
	arm_l.rotation.x -= windup_blend * 1.0
