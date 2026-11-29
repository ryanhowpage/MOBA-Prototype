extends ChampionModel
## Hab, Tank: an inflatable habitat. A big round pressure-dome torso with a
## lit window band, a small porthole head, stubby legs and airlock-door forearms.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _dome: Node3D


func _build() -> void:
	humanoid({"hip": 0.72, "hip_w": 0.2, "leg_w": 0.2, "torso_w": 0.5, "torso_h": 0.5, "torso_d": 0.4, "head_r": 0.0, "arm_w": 0.16, "arm_len": 0.5})
	stride = 0.4
	step_rate = 9.0
	var skin := DarkRelay.hull_mat(Color(0.8, 0.78, 0.68))
	DarkRelay.add_rim(skin, team_color, 0.04, 2.0)
	_dome = pivot(Vector3(0, 0.5, 0), torso)
	part(sphere(0.52, 18), skin, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.95, 0.95), _dome)
	part(cyl(0.525, 0.525, 0.12, 20), mat_core, Vector3(0, 0.08, 0), Vector3.ZERO, Vector3(1, 1, 0.95), _dome)
	for i in 8:
		var a := TAU * i / 8.0
		part(box(0.05, 0.14, 0.05), mat_hull, Vector3(sin(a) * 0.52, 0.08, cos(a) * 0.495), Vector3.ZERO, Vector3.ONE, _dome)
	part(torus(0.47, 0.53, 20), mat_team, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3(1, 0.6, 0.95), _dome)
	head.position = Vector3(0, 1.06, 0.05)
	part(cyl(0.16, 0.2, 0.18, 12), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	part(cyl(0.09, 0.09, 0.04, 12), glass_mat(tint, 0.6, 1.6), Vector3(0, 0.02, 0.16), Vector3(90, 0, 0), Vector3.ONE, head)
	arm_l.position.x = 0.56
	arm_r.position.x = -0.56
	for arm in [arm_l, arm_r]:
		arm.position.y = 0.62
		part(cyl(0.17, 0.17, 0.08, 12), mat_trim, Vector3(0, -0.4, 0.1), Vector3(90, 0, 0), Vector3.ONE, arm)
		part(box(0.22, 0.03, 0.03), mat_tint, Vector3(0, -0.4, 0.15), Vector3.ZERO, Vector3.ONE, arm)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var breathe := 1.0 + sin(time * 1.6) * 0.02 + cast_pulse * 0.14
	_dome.scale = Vector3.ONE * breathe
	arm_r.rotation.x -= windup_blend * 1.2 + attack_kick * 0.5
	arm_l.rotation.x -= cast_pulse * 1.2
	arm_r.rotation.x -= cast_pulse * 1.2
