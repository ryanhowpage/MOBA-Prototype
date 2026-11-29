extends ChampionModel
## Drogue, Assassin: a drop trooper. Lean jump armor with a heat-shield shell on
## the back, a small drogue chute trailing on lines and a pair of short entry knives.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _chute: Node3D


func _build() -> void:
	humanoid({"hip": 0.96, "hip_w": 0.11, "leg_w": 0.13, "torso_w": 0.4, "torso_h": 0.5, "torso_d": 0.25, "head_r": 0.15, "arm_w": 0.1})
	lean = 0.28
	part(box(0.26, 0.05, 0.05), mat_core, Vector3(0, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(cyl(0.34, 0.2, 0.14, 14), mat_trim, Vector3(0, 0.46, -0.2), Vector3(90, 0, 0), Vector3.ONE, torso)
	part(cyl(0.345, 0.345, 0.03, 14), mat_team, Vector3(0, 0.46, -0.14), Vector3(90, 0, 0), Vector3.ONE, torso)
	_chute = pivot(Vector3(0, 0.6, -0.26), torso)
	for s in [-1.0, 1.0]:
		part(cyl(0.006, 0.006, 0.62, 4), mat_trim, Vector3(0.1 * s, 0.2, -0.24), Vector3(-50, 0, 18 * s), Vector3.ONE, _chute)
	var dome := sphere(0.3, 12)
	dome.is_hemisphere = true
	dome.height = 0.3
	var canopy_mat := DarkRelay.glow_mat(tint, 1.0)
	canopy_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	part(dome, canopy_mat, Vector3(0, 0.44, -0.52), Vector3(-50, 0, 0), Vector3(1, 0.6, 1), _chute)
	for h in [hand_l, hand_r]:
		part(prism(0.05, 0.34, 0.02), DarkRelay.glow_mat(tint, 1.8), Vector3(0, -0.05, 0.16), Vector3(90, 0, 0), Vector3.ONE, h)
	for leg in [leg_l, leg_r]:
		part(box(0.16, 0.08, 0.18), mat_trim, Vector3(0, -0.5, 0.02), Vector3.ZERO, Vector3.ONE, leg)


func _pose(_delta: float) -> void:
	pose_humanoid()
	_chute.rotation.x = -0.3 - move_blend * 0.7 + sin(time * 2.6) * 0.08
	_chute.scale = Vector3.ONE * (0.75 + move_blend * 0.35 + cast_pulse * 0.4)
	arm_r.rotation.x -= windup_blend * 1.5 + attack_kick * 0.6
	arm_l.rotation.x -= attack_kick * 1.0
