extends ChampionModel
## Sextant, Warden: a navigator. A long coat, a wide-brimmed hat, a big brass
## sextant arc carried like a shield and a sighting scope on the other arm.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _arc: Node3D
var _index: Node3D


func _build() -> void:
	humanoid({"hip": 0.98, "torso_w": 0.44, "torso_h": 0.56, "head_r": 0.15, "arm_w": 0.11})
	part(cyl(0.3, 0.3, 0.02, 16), mat_trim, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE, head)
	part(cyl(0.13, 0.16, 0.14, 12), mat_trim, Vector3(0, 0.17, 0), Vector3.ZERO, Vector3.ONE, head)
	part(cyl(0.165, 0.165, 0.03, 12), mat_team, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.2, 0.04, 0.05), mat_core, Vector3(0, 0.0, 0.13), Vector3.ZERO, Vector3.ONE, head)
	for s in [-1.0, 1.0]:
		part(box(0.2, 0.62, 0.03), mat_trim, Vector3(0.14 * s, -0.1, -0.15), Vector3(8, 0, 5 * s), Vector3.ONE, torso)
		part(box(0.03, 0.62, 0.26), mat_trim, Vector3(0.23 * s, -0.1, -0.02), Vector3(0, 0, 5 * s), Vector3.ONE, torso)
	_arc = pivot(Vector3(0, -0.1, 0.12), hand_l)
	_arc.rotation.x = PI * 0.5
	var a0 := pivot(Vector3.ZERO, _arc)
	part(torus(0.36, 0.4, 20), mat_tint, Vector3(0, -0.1, 0), Vector3(90, 0, 0), Vector3(1, 1, 1), a0)
	part(box(0.03, 0.42, 0.03), mat_tint, Vector3(0.1, 0.1, 0), Vector3(0, 0, 28), Vector3.ONE, a0)
	part(box(0.03, 0.42, 0.03), mat_tint, Vector3(-0.1, 0.1, 0), Vector3(0, 0, -28), Vector3.ONE, a0)
	_index = pivot(Vector3(0, 0.28, 0.02), a0)
	part(box(0.025, 0.72, 0.02), mat_core, Vector3(0, -0.36, 0), Vector3.ZERO, Vector3.ONE, _index)
	part(box(0.1, 0.1, 0.02), glass_mat(tint, 0.6, 1.6), Vector3(0, 0, 0.02), Vector3.ZERO, Vector3.ONE, _index)
	part(cyl(0.035, 0.05, 0.4, 8), mat_tint, Vector3(0, -0.05, 0.14), Vector3(90, 0, 0), Vector3.ONE, hand_r)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_l.rotation = Vector3(-1.2 - cast_pulse * 0.4, 0, 0.2)
	_index.rotation.z = sin(time * 0.9) * 0.45
	arm_r.rotation.x -= windup_blend * 1.3 + attack_kick * 0.4
