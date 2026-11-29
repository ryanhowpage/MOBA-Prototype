extends ChampionModel
## Meridian, Warden: a route keeper. A tall surveyor with a measuring staff
## marked in bands, a globe-grid ring around the waist and a lantern beacon on the staff head.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _grid: Node3D
var _staff: Node3D
var _lamp: MeshInstance3D


func _build() -> void:
	humanoid({"hip": 1.02, "hip_w": 0.13, "leg_w": 0.15, "torso_w": 0.48, "torso_h": 0.58, "torso_d": 0.29, "head_r": 0.15, "arm_w": 0.12})
	part(box(0.04, 0.2, 0.05), mat_core, Vector3(0, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(torus(0.15, 0.17, 14), mat_tint, Vector3.ZERO, Vector3(0, 0, 90), Vector3(1, 1, 1), head)
	part(box(0.49, 0.04, 0.3), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.3, 0.5, 0.02), mat_trim, Vector3(0, -0.12, -0.16), Vector3(8, 0, 0), Vector3.ONE, torso)
	_grid = pivot(Vector3(0, 0.2, 0), torso)
	part(torus(0.5, 0.52, 28), mat_tint, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _grid)
	part(torus(0.5, 0.52, 28), mat_tint, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _grid)
	part(torus(0.5, 0.52, 28), mat_trim, Vector3.ZERO, Vector3(90, 90, 0), Vector3.ONE, _grid)
	_staff = pivot(Vector3(0, -0.04, 0), hand_r)
	part(cyl(0.025, 0.025, 1.9, 6), mat_trim, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, _staff)
	for i in 6:
		part(cyl(0.03, 0.03, 0.1, 6), mat_tint if i % 2 == 0 else mat_team, Vector3(0, -0.4 + i * 0.3, 0), Vector3.ZERO, Vector3.ONE, _staff)
	_lamp = part(sphere(0.09, 10), DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.4), 3.5), Vector3(0, 1.34, 0), Vector3.ZERO, Vector3.ONE, _staff)
	part(torus(0.1, 0.12, 12), mat_trim, Vector3(0, 1.34, 0), Vector3(90, 0, 0), Vector3.ONE, _staff)


func _pose(_delta: float) -> void:
	pose_humanoid()
	_grid.rotation.y = time * 0.5
	_grid.scale = Vector3.ONE * (1.0 + cast_pulse * 0.5)
	arm_r.rotation = Vector3(-0.35 - windup_blend * 0.9 - cast_pulse * 0.4, 0, -0.12)
	_staff.rotation.x = -arm_r.rotation.x
	_lamp.scale = Vector3.ONE * (1.0 + sin(time * 3.0) * 0.08 + cast_pulse * 0.8)
