extends ChampionModel
## Comet, Engage: an ice comet in a body. A frosted glass head trailing a long tail of
## ice chunks, slim legs, and frost-white fists. The tail streams harder while he runs.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _tail: Node3D


func _build() -> void:
	humanoid({"hip": 0.95, "torso_w": 0.42, "torso_h": 0.52, "head_r": 0.0, "arm_w": 0.12})
	var ice := glass_mat(Color(0.75, 0.95, 1.0), 0.45, 0.8)
	head.position.y += 0.06
	part(sphere(0.24, 16), ice, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	part(sphere(0.13, 12), mat_core, Vector3(0, 0, 0.02), Vector3.ZERO, Vector3.ONE, head)
	_tail = pivot(Vector3(0, 0.05, -0.12), head)
	for i in 6:
		var r := 0.18 - i * 0.025
		part(sphere(r, 10), ice if i % 2 == 0 else mat_tint, Vector3(0, -0.02 * i, -0.2 - i * 0.2), Vector3.ZERO, Vector3.ONE, _tail)
	for h in [hand_l, hand_r]:
		part(box(0.16, 0.16, 0.16), ice, Vector3(0, -0.05, 0), Vector3(0, 45, 0), Vector3.ONE, h)
	part(box(0.44, 0.06, 0.3), mat_team, Vector3(0, 0.5, 0), Vector3.ZERO, Vector3.ONE, torso)


func _pose(_delta: float) -> void:
	pose_humanoid()
	_tail.rotation = Vector3(-0.15 - move_blend * 0.35 + sin(time * 3.0) * 0.05, sin(time * 1.7) * 0.25, 0)
	arm_r.rotation.x -= windup_blend * 1.2 + attack_kick * 0.4
	torso.rotation.x += cast_pulse * 0.3
