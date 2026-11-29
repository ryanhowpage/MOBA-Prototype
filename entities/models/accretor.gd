extends ChampionModel
## Accretor, Tank: he gathers everything. A squat, heavy body with a dark sphere
## in the chest and a tilted disk of rubble and dust that circles him and grows on a cast.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _disk: Node3D


func _build() -> void:
	humanoid({"hip": 0.86, "hip_w": 0.19, "leg_w": 0.22, "torso_w": 0.7, "torso_h": 0.6, "torso_d": 0.44, "head_r": 0.13, "arm_w": 0.18, "arm_len": 0.6})
	stride = 0.42
	step_rate = 9.0
	var void_mat := DarkRelay.hull_mat(Color(0.02, 0.02, 0.03))
	part(sphere(0.2, 14), void_mat, Vector3(0, 0.48, 0.17), Vector3.ZERO, Vector3.ONE, torso)
	part(torus(0.2, 0.25, 18), mat_core, Vector3(0, 0.48, 0.2), Vector3(90, 0, 0), Vector3.ONE, torso)
	part(box(0.2, 0.04, 0.05), mat_core, Vector3(0, 0.02, 0.11), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.72, 0.05, 0.46), mat_team, Vector3(0, 0.22, 0), Vector3.ZERO, Vector3.ONE, torso)
	for h in [hand_l, hand_r]:
		part(box(0.26, 0.24, 0.26), mat_trim, Vector3(0, -0.06, 0), Vector3.ZERO, Vector3.ONE, h)
	var tilt := pivot(Vector3(0, 1.2, 0))
	tilt.rotation = Vector3(0.22, 0, 0.12)
	_disk = pivot(Vector3.ZERO, tilt)
	part(torus(0.74, 0.8, 32), mat_tint, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.3, 1), _disk)
	part(torus(0.92, 0.95, 32), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.3, 1), _disk)
	var rock := DarkRelay.hull_mat(tint.darkened(0.45))
	for i in 11:
		var a := TAU * i / 11.0
		var r := 0.78 + (i % 3) * 0.08
		var sz := 0.07 + (i % 4) * 0.03
		part(box(sz, sz * 0.8, sz * 1.2), rock if i % 3 != 0 else mat_tint, Vector3(sin(a) * r, (i % 2) * 0.05 - 0.02, cos(a) * r), Vector3(i * 31, i * 47, 0), Vector3.ONE, _disk)


func _pose(_delta: float) -> void:
	pose_humanoid()
	_disk.rotation.y = time * 0.9 + cast_pulse * 3.0
	var g := 1.0 + cast_pulse * 0.45
	_disk.scale = Vector3(g, 1, g)
	arm_r.rotation.x -= windup_blend * 1.2 + attack_kick * 0.5
