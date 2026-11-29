extends ChampionModel
## Magnetar, Mage: a collapsed star in a containment suit. No head, just a small
## blinding core floating over the collar, wrapped in tilted field-line rings that spin.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _core: MeshInstance3D
var _fields: Array[Node3D] = []


func _build() -> void:
	humanoid({"hip": 0.97, "torso_w": 0.44, "torso_h": 0.5, "head_r": 0.0, "arm_w": 0.11})
	part(cyl(0.2, 0.24, 0.1, 12), mat_trim, Vector3(0, 0.68, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(cyl(0.245, 0.245, 0.03, 12), mat_team, Vector3(0, 0.66, 0), Vector3.ZERO, Vector3.ONE, torso)
	head.position.y += 0.3
	_core = part(sphere(0.13, 14), DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.6), 5.0), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	for i in 3:
		var r := pivot(Vector3.ZERO, head)
		r.rotation = Vector3(0.5 + i * 1.0, i * 2.1, 0)
		var spin := pivot(Vector3.ZERO, r)
		part(torus(0.3 + i * 0.07, 0.315 + i * 0.07, 28), mat_tint, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 1.5), spin)
		_fields.append(spin)
	for s in [-1.0, 1.0]:
		part(cyl(0.0, 0.05, 0.5, 6), mat_core, Vector3(0, 0.36 * s, 0), Vector3(0 if s > 0 else 180, 0, 0), Vector3.ONE, head)
	for h in [hand_l, hand_r]:
		part(torus(0.07, 0.1, 10), mat_tint, Vector3(0, -0.02, 0), Vector3.ZERO, Vector3.ONE, h)


func _pose(_delta: float) -> void:
	pose_humanoid()
	for i in _fields.size():
		_fields[i].rotation.y = time * (1.2 + i * 0.5) * (1.0 if i % 2 == 0 else -1.0) + cast_pulse * 6.0
	head.position.y = 0.96 + sin(time * 2.0) * 0.03
	_core.scale = Vector3.ONE * (1.0 + sin(time * 14.0) * 0.06 + cast_pulse * 0.5)
	arm_l.rotation = Vector3(-0.6 - windup_blend * 0.8, 0, 0.5)
	arm_r.rotation = Vector3(-0.6 - windup_blend * 0.8, 0, -0.5)
