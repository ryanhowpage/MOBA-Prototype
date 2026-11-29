extends ChampionModel
## Ansible, Enchanter: instant comms in a body. A violet comms suit, a dish antenna on
## her back and two linked orbs that circle her, always facing each other.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _orbs: Node3D


func _build() -> void:
	humanoid({"hip": 0.98, "torso_w": 0.4, "torso_h": 0.54, "head_r": 0.15, "arm_w": 0.1})
	part(box(0.28, 0.08, 0.05), mat_core, Vector3(0, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(cyl(0.01, 0.01, 0.25, 6), mat_trim, Vector3(0.1, 0.2, 0), Vector3.ZERO, Vector3.ONE, head)
	part(sphere(0.03, 6), mat_team, Vector3(0.1, 0.33, 0), Vector3.ZERO, Vector3.ONE, head)
	var dish := pivot(Vector3(0, 0.62, -0.2), torso)
	part(cyl(0.3, 0.1, 0.08, 18), mat_trim, Vector3.ZERO, Vector3(-70, 0, 0), Vector3.ONE, dish)
	part(sphere(0.05, 8), mat_tint, Vector3(0, 0.05, -0.12), Vector3.ZERO, Vector3.ONE, dish)
	_orbs = pivot(Vector3(0, 0.6, 0), torso)
	for s in [-1.0, 1.0]:
		part(sphere(0.08, 10), mat_core, Vector3(0.5 * s, 0, 0), Vector3.ZERO, Vector3.ONE, _orbs)
	part(box(1.0, 0.012, 0.012), DarkRelay.glow_mat(tint, 1.5), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _orbs)


func _pose(_delta: float) -> void:
	pose_humanoid()
	_orbs.rotation.y = time * 1.2 + cast_pulse * 4.0
	arm_r.rotation.x -= windup_blend * 1.0
