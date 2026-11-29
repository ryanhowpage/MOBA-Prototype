extends ChampionModel
## Photon, Marksman: a light-beam gunner. Slim white armor, a gold visor, a long
## light rifle and two small mirrors that hover by her shoulders.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _rifle: Node3D
var _mirrors: Node3D


func _build() -> void:
	humanoid({"hip": 1.0, "torso_w": 0.38, "torso_h": 0.56, "head_r": 0.15, "arm_w": 0.1, "arm_len": 0.64})
	var white := DarkRelay.hull_mat(Color(0.86, 0.86, 0.8))
	DarkRelay.add_rim(white, team_color, 0.04, 2.0)
	part(box(0.39, 0.4, 0.29), white, Vector3(0, 0.5, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.26, 0.07, 0.06), mat_core, Vector3(0, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	_rifle = pivot(Vector3(0, -0.1, 0.05), hand_r)
	_rifle.rotation.x = PI * 0.5
	part(box(0.07, 0.09, 0.9), mat_trim, Vector3(0, 0, 0.3), Vector3.ZERO, Vector3.ONE, _rifle)
	part(cyl(0.03, 0.03, 0.4, 8), mat_tint, Vector3(0, 0.02, 0.7), Vector3(90, 0, 0), Vector3.ONE, _rifle)
	var mirror := glass_mat(Color(1.0, 0.97, 0.75), 0.5, 1.2)
	_mirrors = pivot(Vector3(0, 0.9, 0), torso)
	for s in [-1.0, 1.0]:
		part(box(0.22, 0.3, 0.02), mirror, Vector3(0.46 * s, 0, 0), Vector3(0, 30 * s, 0), Vector3.ONE, _mirrors)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_r.rotation = Vector3(-1.2 - windup_blend * 0.2 + attack_kick * 0.2, 0, 0)
	arm_l.rotation = Vector3(-1.0, 0, 0.5)
	_mirrors.position.y = 0.9 + sin(time * 2.0) * 0.04
	_mirrors.rotation.y = sin(time * 0.8) * 0.3 + cast_pulse * 3.0
