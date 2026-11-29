extends ChampionModel
## Apogee, Engage: a walking launch stage. A rocket-body torso with a nose-cone
## helm, three fins on the back and a booster nozzle that flares when she moves or casts.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _flame: MeshInstance3D


func _build() -> void:
	humanoid({"hip": 0.92, "hip_w": 0.15, "leg_w": 0.17, "torso_w": 0.5, "torso_h": 0.6, "torso_d": 0.4, "head_r": 0.0, "arm_w": 0.13})
	part(cyl(0.24, 0.27, 0.6, 14), mat_hull, Vector3(0, 0.47, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(cyl(0.245, 0.245, 0.06, 14), mat_team, Vector3(0, 0.62, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(cyl(0.0, 0.2, 0.42, 14), mat_tint, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.2, 0.05, 0.05), mat_core, Vector3(0, 0.0, 0.17), Vector3.ZERO, Vector3.ONE, head)
	for i in 3:
		var f := pivot(Vector3(0, 0.3, 0), torso)
		f.rotation.y = PI + (i - 1) * 1.0
		part(prism(0.03, 0.34, 0.26), mat_trim, Vector3(0, 0, 0.36), Vector3(0, 0, 0), Vector3.ONE, f)
	part(cyl(0.1, 0.16, 0.16, 10), mat_trim, Vector3(0, 0.2, -0.3), Vector3(70, 0, 0), Vector3.ONE, torso)
	_flame = part(cyl(0.11, 0.0, 0.5, 8), DarkRelay.glow_mat(tint, 3.0), Vector3(0, 0.08, -0.52), Vector3(70, 0, 0), Vector3.ONE, torso)
	for h in [hand_l, hand_r]:
		part(cyl(0.1, 0.08, 0.2, 8), mat_trim, Vector3(0, -0.06, 0), Vector3.ZERO, Vector3.ONE, h)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var f := maxf(move_blend, cast_pulse) * (0.8 + sin(time * 28.0) * 0.2)
	_flame.scale = Vector3(1, maxf(f, 0.05), 1)
	_flame.visible = f > 0.06
	arm_r.rotation.x -= windup_blend * 1.3 + attack_kick * 0.5
	torso.rotation.x += cast_pulse * 0.35
