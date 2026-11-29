extends ChampionModel
## T-Minus, Mage: a living launch clock. A round clock-face head with two glowing
## hands, a ring of ten countdown lights around the chest and a launch key staff.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _hand_a: Node3D
var _hand_b: Node3D
var _lights: Node3D
var _lamps: Array[MeshInstance3D] = []


func _build() -> void:
	humanoid({"hip": 0.96, "torso_w": 0.42, "torso_h": 0.54, "head_r": 0.0, "arm_w": 0.1})
	head.position.y += 0.2
	part(cyl(0.24, 0.24, 0.1, 20), mat_hull, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, head)
	part(cyl(0.2, 0.2, 0.11, 20), mat_trim, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, head)
	for i in 12:
		var a := TAU * i / 12.0
		part(box(0.02, 0.045, 0.02), mat_team if i % 3 == 0 else mat_tint, Vector3(sin(a) * 0.17, cos(a) * 0.17, 0.055), Vector3(0, 0, -rad_to_deg(a)), Vector3.ONE, head)
	_hand_a = pivot(Vector3(0, 0, 0.065), head)
	part(box(0.025, 0.15, 0.015), mat_core, Vector3(0, 0.075, 0), Vector3.ZERO, Vector3.ONE, _hand_a)
	_hand_b = pivot(Vector3(0, 0, 0.07), head)
	part(box(0.03, 0.1, 0.015), mat_core, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.ONE, _hand_b)
	_lights = pivot(Vector3(0, 0.48, 0), torso)
	for i in 10:
		var a := TAU * i / 10.0
		_lamps.append(part(sphere(0.04, 6), DarkRelay.glow_mat(tint, 2.5), Vector3(sin(a) * 0.36, 0, cos(a) * 0.36), Vector3.ZERO, Vector3.ONE, _lights))
	part(torus(0.34, 0.37, 24), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.6, 1), _lights)
	var staff := pivot(Vector3(0, -0.04, 0), hand_r)
	part(cyl(0.02, 0.02, 1.3, 6), mat_trim, Vector3(0, 0.25, 0), Vector3.ZERO, Vector3.ONE, staff)
	part(torus(0.07, 0.11, 12), mat_tint, Vector3(0, 0.98, 0), Vector3(90, 0, 0), Vector3.ONE, staff)
	part(box(0.1, 0.05, 0.03), mat_tint, Vector3(0.05, -0.36, 0), Vector3.ZERO, Vector3.ONE, staff)


func _pose(_delta: float) -> void:
	pose_humanoid()
	_hand_a.rotation.z = -time * 1.5
	_hand_b.rotation.z = -time * 0.125
	var lit := int(fmod(time, 10.0))
	if cast_pulse > 0.05:
		lit = -1
	for i in _lamps.size():
		_lamps[i].visible = i >= lit
	arm_r.rotation = Vector3(-0.5 - windup_blend * 0.8 - cast_pulse * 0.6, 0, -0.1)
