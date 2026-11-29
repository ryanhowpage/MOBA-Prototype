extends ChampionModel
## Parsec, Engage: a long-jump trooper. A big twin-thruster pack with swept
## stabilizer wings, a ram-prow helmet and shock-absorber shins.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _pack: Node3D
var _jets: Array[MeshInstance3D] = []


func _build() -> void:
	humanoid({"hip": 0.96, "hip_w": 0.14, "leg_w": 0.16, "torso_w": 0.48, "torso_h": 0.56, "torso_d": 0.3, "head_r": 0.15, "arm_w": 0.12})
	lean = 0.3
	part(cyl(0.0, 0.16, 0.3, 4), mat_tint, Vector3(0, 0.03, 0.2), Vector3(90, 0, 0), Vector3(1, 1, 0.8), head)
	part(box(0.22, 0.04, 0.05), mat_core, Vector3(0, -0.02, 0.14), Vector3.ZERO, Vector3.ONE, head)
	_pack = pivot(Vector3(0, 0.5, -0.24), torso)
	part(box(0.5, 0.46, 0.2), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _pack)
	part(box(0.52, 0.05, 0.21), mat_team, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3.ONE, _pack)
	for s in [-1.0, 1.0]:
		part(cyl(0.11, 0.13, 0.56, 10), mat_hull, Vector3(0.2 * s, 0.02, -0.12), Vector3.ZERO, Vector3.ONE, _pack)
		part(cyl(0.09, 0.13, 0.1, 10), mat_tint, Vector3(0.2 * s, -0.3, -0.12), Vector3.ZERO, Vector3.ONE, _pack)
		part(prism(0.5, 0.26, 0.03), mat_hull, Vector3(0.52 * s, 0.14, -0.1), Vector3(0, 0, -72 * s), Vector3.ONE, _pack)
		_jets.append(part(cyl(0.09, 0.0, 0.6, 8), DarkRelay.glow_mat(tint, 3.2), Vector3(0.2 * s, -0.66, -0.12), Vector3.ZERO, Vector3.ONE, _pack))
	for leg in [leg_l, leg_r]:
		part(cyl(0.11, 0.11, 0.26, 8), mat_trim, Vector3(0, -0.66, 0), Vector3.ZERO, Vector3.ONE, leg)
		part(cyl(0.115, 0.115, 0.04, 8), mat_tint, Vector3(0, -0.6, 0), Vector3.ZERO, Vector3.ONE, leg)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var f := maxf(move_blend * 0.7, cast_pulse) * (0.85 + sin(time * 31.0) * 0.15)
	for j in _jets:
		j.scale = Vector3(1, maxf(f, 0.05), 1)
		j.position.y = -0.36 - 0.3 * maxf(f, 0.05)
		j.visible = f > 0.06
	hips.position.y += cast_pulse * 0.35
	arm_r.rotation.x -= windup_blend * 1.3 + attack_kick * 0.5
