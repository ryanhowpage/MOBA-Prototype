extends ChampionModel
## Orrery, Enchanter: a clockwork model of a solar system. A brass-jointed figure with
## a gear halo and three small planets on thin arms that orbit at different speeds.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _gear: Node3D
var _planets: Array[Node3D] = []


func _build() -> void:
	humanoid({"hip": 0.97, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.4, "torso_h": 0.52, "torso_d": 0.25, "head_r": 0.15, "arm_w": 0.09})
	var brass := DarkRelay.hull_mat(Color(0.62, 0.48, 0.22))
	brass.metallic = 0.8
	brass.roughness = 0.3
	part(cyl(0.05, 0.05, 0.04, 8), mat_core, Vector3(0, 0.02, 0.14), Vector3(90, 0, 0), Vector3.ONE, head)
	_gear = pivot(Vector3(0, 0.06, -0.17), head)
	part(torus(0.2, 0.26, 16), brass, Vector3.ZERO, Vector3(90, 0, 0), Vector3(1, 0.4, 1), _gear)
	for i in 8:
		var a := TAU * i / 8.0
		part(box(0.06, 0.07, 0.03), brass, Vector3(sin(a) * 0.28, cos(a) * 0.28, 0), Vector3(0, 0, -rad_to_deg(a)), Vector3.ONE, _gear)
	for j in [leg_l, leg_r, arm_l, arm_r]:
		part(sphere(0.07, 8), brass, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, j)
	part(cyl(0.1, 0.1, 0.05, 12), brass, Vector3(0, 0.48, 0.13), Vector3(90, 0, 0), Vector3.ONE, torso)
	part(sphere(0.05, 8), mat_core, Vector3(0, 0.48, 0.16), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.41, 0.04, 0.26), mat_team, Vector3(0, 0.28, 0), Vector3.ZERO, Vector3.ONE, torso)
	var cols := [Color(0.5, 0.75, 1.0), Color(1.0, 0.7, 0.45), Color(0.75, 0.6, 1.0)]
	for i in 3:
		var o := pivot(Vector3(0, 1.15 + i * 0.22, 0))
		var r := 0.6 + i * 0.17
		part(box(0.012, 0.012, r), brass, Vector3(0, 0, r * 0.5), Vector3.ZERO, Vector3.ONE, o)
		part(sphere(0.1 - i * 0.015, 10), DarkRelay.glow_mat(cols[i], 1.8), Vector3(0, 0, r), Vector3.ZERO, Vector3.ONE, o)
		if i == 1:
			part(torus(0.12, 0.15, 14), brass, Vector3(0, 0, r), Vector3(20, 0, 0), Vector3(1, 0.3, 1), o)
		_planets.append(o)


func _pose(_delta: float) -> void:
	pose_humanoid()
	_gear.rotation.z = time * 0.7
	for i in _planets.size():
		_planets[i].rotation.y = time * (1.3 - i * 0.35) + i * 2.1 + cast_pulse * 2.5
	arm_l.rotation = Vector3(-0.8 - cast_pulse * 0.7, 0, 0.4)
	arm_r.rotation.x -= windup_blend * 1.1
