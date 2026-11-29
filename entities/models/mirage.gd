extends ChampionModel
## Mirage, Enchanter: a desert-light illusionist. A hooded robe with no legs showing,
## a glass veil over the face and two shimmer decoys that drift at her sides.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _decoys: Array[Node3D] = []


func _build() -> void:
	humanoid({"hip": 1.0, "hip_w": 0.09, "leg_w": 0.1, "torso_w": 0.4, "torso_h": 0.52, "torso_d": 0.24, "head_r": 0.14, "arm_w": 0.1})
	stride = 0.2
	part(cyl(0.22, 0.42, 0.95, 12), mat_hull, Vector3(0, -0.42, 0), Vector3.ZERO, Vector3.ONE, hips)
	part(cyl(0.425, 0.425, 0.04, 12), mat_team, Vector3(0, -0.86, 0), Vector3.ZERO, Vector3.ONE, hips)
	part(cyl(0.05, 0.22, 0.34, 10), mat_trim, Vector3(0, 0.08, -0.04), Vector3(-12, 0, 0), Vector3.ONE, head)
	part(box(0.2, 0.2, 0.02), glass_mat(tint, 0.55, 1.6), Vector3(0, -0.02, 0.14), Vector3.ZERO, Vector3.ONE, head)
	for arm in [arm_l, arm_r]:
		part(cyl(0.07, 0.14, 0.36, 8), mat_trim, Vector3(0, -0.46, 0), Vector3.ZERO, Vector3.ONE, arm)
	part(sphere(0.07, 10), mat_core, Vector3(0, -0.1, 0.06), Vector3.ZERO, Vector3.ONE, hand_l)
	for i in 2:
		var g := pivot(Vector3.ZERO)
		var m := glass_mat(tint, 0.28, 1.0)
		part(cyl(0.2, 0.38, 0.9, 10), m, Vector3(0, 0.55, 0), Vector3.ZERO, Vector3.ONE, g)
		part(box(0.36, 0.48, 0.2), m, Vector3(0, 1.38, 0), Vector3.ZERO, Vector3.ONE, g)
		part(cyl(0.05, 0.2, 0.32, 8), m, Vector3(0, 1.8, 0), Vector3.ZERO, Vector3.ONE, g)
		_decoys.append(g)


func _pose(_delta: float) -> void:
	pose_humanoid()
	hips.position.y = hip_height + sin(time * 1.8) * 0.04
	for i in _decoys.size():
		var s := 1.0 if i == 0 else -1.0
		var spread := 0.75 + sin(time * 1.1 + i) * 0.1 + cast_pulse * 0.7
		_decoys[i].position = Vector3(spread * s, sin(time * 1.8 + 1.0 + i) * 0.04, -0.2)
		_decoys[i].scale = Vector3.ONE * (0.85 + sin(time * 7.0 + i * 3.0) * 0.015)
	arm_l.rotation = Vector3(-1.0 - cast_pulse * 0.8, 0, 0.3)
	arm_r.rotation.x -= windup_blend * 1.2
