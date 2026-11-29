extends ChampionModel
## Ferrite, Engage: a magnetic ore golem. Heavy rust-red ore plates over a dark
## core, a horseshoe magnet on his back and fists like ingots.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _magnet: Node3D


func _build() -> void:
	humanoid({"hip": 0.9, "hip_w": 0.18, "leg_w": 0.22, "torso_w": 0.66, "torso_h": 0.6, "torso_d": 0.42, "head_r": 0.13, "arm_w": 0.18, "arm_len": 0.64})
	var ore := DarkRelay.hull_mat(Color(0.48, 0.26, 0.16))
	ore.roughness = 0.9
	DarkRelay.add_rim(ore, team_color, 0.04, 2.0)
	for i in 5:
		part(box(0.22, 0.18, 0.08), ore, Vector3(-0.24 + i * 0.12, 0.3 + (i % 2) * 0.22, 0.22), Vector3(0, 0, -12 + i * 7), Vector3.ONE, torso)
	part(sphere(0.1, 10), mat_core, Vector3(0, 0.5, 0.24), Vector3.ZERO, Vector3.ONE, torso)
	_magnet = pivot(Vector3(0, 0.6, -0.28), torso)
	part(torus(0.18, 0.28, 18), mat_tint, Vector3.ZERO, Vector3(90, 0, 0), Vector3(1, 1, 1), _magnet)
	part(box(0.12, 0.12, 0.12), mat_team, Vector3(0.23, -0.2, 0), Vector3.ZERO, Vector3.ONE, _magnet)
	part(box(0.12, 0.12, 0.12), mat_team, Vector3(-0.23, -0.2, 0), Vector3.ZERO, Vector3.ONE, _magnet)
	for h in [hand_l, hand_r]:
		part(box(0.24, 0.2, 0.22), ore, Vector3(0, -0.08, 0), Vector3.ZERO, Vector3.ONE, h)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_r.rotation.x -= windup_blend * 1.3 + attack_kick * 0.5
	_magnet.rotation.z = sin(time * 1.2) * 0.05 + cast_pulse * 0.6
	torso.rotation.x += cast_pulse * 0.2
