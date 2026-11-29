extends ChampionModel
## Redshift, Assassin: so fast he leaves himself behind. A lean red runner with a
## long scarf and two fading afterimages that trail further back the faster he moves.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _scarf: Node3D
var _ghosts: Array[Node3D] = []


func _build() -> void:
	humanoid({"hip": 1.0, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.36, "torso_h": 0.5, "torso_d": 0.22, "head_r": 0.14, "arm_w": 0.09})
	lean = 0.34
	stride = 0.8
	step_rate = 14.0
	part(box(0.24, 0.035, 0.05), mat_core, Vector3(0, 0.02, 0.12), Vector3(0, 0, 0), Vector3.ONE, head)
	part(box(0.37, 0.04, 0.23), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	_scarf = pivot(Vector3(0, 0.7, -0.1), torso)
	part(cyl(0.13, 0.15, 0.08, 10), mat_tint, Vector3(0, 0, 0.1), Vector3.ZERO, Vector3.ONE, _scarf)
	for i in 5:
		part(box(0.12 - i * 0.015, 0.02, 0.2), mat_tint, Vector3(0.04, 0.02 * i, -0.12 - i * 0.18), Vector3(8 * i, 0, 0), Vector3.ONE, _scarf)
	part(prism(0.04, 0.5, 0.02), DarkRelay.glow_mat(tint, 2.2), Vector3(0, -0.05, 0.24), Vector3(90, 0, 0), Vector3.ONE, hand_r)
	for i in 2:
		var g := pivot(Vector3.ZERO)
		var m := glass_mat(Color(1.0, 0.2 + i * 0.1, 0.25), 0.3 - i * 0.12, 1.2)
		part(box(0.34, 0.5, 0.2), m, Vector3(0, 1.4, 0), Vector3(18, 0, 0), Vector3.ONE, g)
		part(sphere(0.14, 8), m, Vector3(0, 1.82, 0.12), Vector3.ZERO, Vector3.ONE, g)
		part(box(0.3, 0.9, 0.16), m, Vector3(0, 0.5, 0), Vector3(-6, 0, 0), Vector3.ONE, g)
		_ghosts.append(g)


func _pose(_delta: float) -> void:
	pose_humanoid()
	for i in _ghosts.size():
		var d := (0.12 + move_blend * 0.55 + cast_pulse * 0.4) * (i + 1)
		_ghosts[i].position = Vector3(0, 0, -d)
		_ghosts[i].visible = d > 0.2
	_scarf.rotation.x = -move_blend * 0.4 + sin(time * 5.0) * 0.08
	arm_r.rotation.x -= windup_blend * 1.5 + attack_kick * 0.7
