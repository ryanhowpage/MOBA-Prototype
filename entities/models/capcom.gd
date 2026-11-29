extends ChampionModel
## Capcom, Enchanter: mission control on the ground. A flight-director vest, a
## headset with a boom mic, a glowing tablet in one hand and a supply crate that hovers beside them.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _crate: Node3D


func _build() -> void:
	humanoid({"hip": 0.96, "torso_w": 0.42, "torso_h": 0.54, "head_r": 0.16, "arm_w": 0.1})
	var vest := DarkRelay.hull_mat(Color(0.82, 0.8, 0.72))
	DarkRelay.add_rim(vest, team_color, 0.04, 2.0)
	part(box(0.44, 0.34, 0.3), vest, Vector3(0, 0.5, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.1, 0.06, 0.02), mat_team, Vector3(-0.1, 0.56, 0.155), Vector3.ZERO, Vector3.ONE, torso)
	part(torus(0.15, 0.175, 14), mat_trim, Vector3.ZERO, Vector3(0, 0, 90), Vector3(1, 0.5, 1), head)
	for s in [-1.0, 1.0]:
		part(cyl(0.06, 0.06, 0.05, 8), mat_tint, Vector3(0.16 * s, 0, 0), Vector3(0, 0, 90), Vector3.ONE, head)
	part(box(0.02, 0.02, 0.16), mat_trim, Vector3(0.15, -0.07, 0.08), Vector3.ZERO, Vector3.ONE, head)
	part(sphere(0.025, 6), mat_core, Vector3(0.15, -0.07, 0.17), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.22, 0.04, 0.04), mat_core, Vector3(0, 0.03, 0.14), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.26, 0.02, 0.18), glass_mat(tint, 0.6, 1.4), Vector3(0, -0.04, 0.1), Vector3(20, 0, 0), Vector3.ONE, hand_l)
	_crate = pivot(Vector3(-0.7, 0.9, 0.1))
	part(box(0.34, 0.3, 0.34), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _crate)
	part(box(0.36, 0.05, 0.36), mat_tint, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _crate)
	part(box(0.05, 0.32, 0.36), mat_tint, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _crate)
	part(cyl(0.12, 0.0, 0.18, 8), DarkRelay.glow_mat(team_color, 2.0), Vector3(0, -0.26, 0), Vector3.ZERO, Vector3.ONE, _crate)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_l.rotation = Vector3(-1.1, 0, 0.25)
	arm_r.rotation.x -= windup_blend * 1.5 + cast_pulse * 1.2
	_crate.position.y = 0.9 + sin(time * 2.4) * 0.06 - cast_pulse * 0.4
	_crate.rotation.y = time * 0.6
