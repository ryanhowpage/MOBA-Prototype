extends ChampionModel
## Oort, Warden: a keeper of the far ice. A heavy fur-collared frame with a frosted
## visor and three large ice blocks that orbit slowly, snapping to the front as a wall on a cast.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _blocks: Array[Node3D] = []
var _orbit: float = 0.0


func _build() -> void:
	humanoid({"hip": 0.93, "hip_w": 0.16, "leg_w": 0.18, "torso_w": 0.56, "torso_h": 0.56, "torso_d": 0.34, "head_r": 0.15, "arm_w": 0.14})
	var ice := glass_mat(Color(0.75, 0.92, 1.0), 0.55, 0.9)
	part(torus(0.16, 0.3, 14), mat_trim, Vector3(0, 0.7, 0), Vector3.ZERO, Vector3(1, 0.9, 1), torso)
	part(box(0.24, 0.07, 0.05), mat_core, Vector3(0, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.58, 0.05, 0.36), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	for h in [hand_l, hand_r]:
		part(box(0.2, 0.18, 0.2), ice, Vector3(0, -0.06, 0), Vector3(0, 30, 0), Vector3.ONE, h)
	for i in 3:
		var o := pivot(Vector3(0, 1.1, 0))
		var blk := pivot(Vector3(0, 0, 0.95), o)
		part(box(0.5, 0.7, 0.2), ice, Vector3.ZERO, Vector3(0, 0, 6 * (i - 1)), Vector3.ONE, blk)
		part(box(0.3, 0.4, 0.22), mat_tint, Vector3(0.03, -0.05, 0), Vector3(0, 0, 20), Vector3.ONE, blk)
		part(prism(0.2, 0.3, 0.16), ice, Vector3(0.1, 0.48, 0), Vector3.ZERO, Vector3.ONE, blk)
		_blocks.append(o)


func _pose(_delta: float) -> void:
	pose_humanoid()
	_orbit += _delta * 0.7
	var wall := ease01(cast_pulse * 2.0)
	for i in _blocks.size():
		var free := _orbit + TAU * i / 3.0
		var held := (i - 1) * 0.55
		_blocks[i].rotation.y = lerp_angle(free, held, wall)
		_blocks[i].position.y = 1.1 + sin(time * 1.5 + i * 2.0) * 0.08 * (1.0 - wall) - wall * 0.2
	arm_r.rotation.x -= windup_blend * 1.2 + attack_kick * 0.5
	arm_l.rotation.x -= cast_pulse * 1.3
