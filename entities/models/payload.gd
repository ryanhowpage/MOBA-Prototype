extends ChampionModel
## Payload, Marksman: an orbital spotter. A slim scout with a heavy antenna pack,
## a long designator rifle with a painter beam and a monocle sight.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _dish: Node3D
var _rifle: Node3D
var _beam: MeshInstance3D


func _build() -> void:
	humanoid({"hip": 0.97, "torso_w": 0.4, "torso_h": 0.54, "head_r": 0.15, "arm_w": 0.1, "arm_len": 0.62})
	part(cyl(0.05, 0.05, 0.05, 10), mat_core, Vector3(0.06, 0.03, 0.13), Vector3(90, 0, 0), Vector3.ONE, head)
	part(box(0.14, 0.03, 0.03), mat_trim, Vector3(-0.05, 0.03, 0.14), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.36, 0.42, 0.16), mat_trim, Vector3(0, 0.46, -0.21), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.38, 0.04, 0.17), mat_team, Vector3(0, 0.5, -0.21), Vector3.ZERO, Vector3.ONE, torso)
	_dish = pivot(Vector3(0.12, 0.72, -0.22), torso)
	part(cyl(0.012, 0.012, 0.5, 5), mat_trim, Vector3(0, 0.25, 0), Vector3.ZERO, Vector3.ONE, _dish)
	part(cyl(0.18, 0.04, 0.06, 12), mat_tint, Vector3(0, 0.52, 0), Vector3(-60, 0, 0), Vector3.ONE, _dish)
	part(cyl(0.008, 0.008, 0.7, 5), mat_trim, Vector3(-0.26, 0.35, 0), Vector3.ZERO, Vector3.ONE, _dish)
	part(sphere(0.03, 6), mat_team, Vector3(-0.26, 0.7, 0), Vector3.ZERO, Vector3.ONE, _dish)
	_rifle = pivot(Vector3(0, -0.08, 0.05), hand_r)
	_rifle.rotation.x = PI * 0.5
	part(box(0.08, 0.12, 0.7), mat_hull, Vector3(0, 0, 0.2), Vector3.ZERO, Vector3.ONE, _rifle)
	part(cyl(0.025, 0.025, 0.5, 8), mat_trim, Vector3(0, 0.02, 0.75), Vector3(90, 0, 0), Vector3.ONE, _rifle)
	part(cyl(0.04, 0.04, 0.22, 8), mat_tint, Vector3(0, 0.1, 0.2), Vector3(90, 0, 0), Vector3.ONE, _rifle)
	_beam = part(cyl(0.008, 0.008, 1.6, 4), DarkRelay.glow_mat(Color(1.0, 0.3, 0.2), 3.0), Vector3(0, 0.02, 1.8), Vector3(90, 0, 0), Vector3.ONE, _rifle)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_r.rotation = Vector3(-1.25 + attack_kick * 0.2, 0, 0)
	arm_l.rotation = Vector3(-1.05, 0, 0.5)
	_beam.visible = windup_blend > 0.1 or cast_pulse > 0.1
	_dish.rotation.y = time * 0.8 + cast_pulse * 5.0
