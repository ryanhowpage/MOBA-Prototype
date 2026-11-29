extends ChampionModel
## Tachyon, Marksman: shoots before she aims. Twin long-barrel pistols, a chest
## chronometer whose hand runs backwards and a visor with one lens ahead of the other.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _dial: Node3D
var _flashes: Array[MeshInstance3D] = []


func _build() -> void:
	humanoid({"hip": 0.97, "hip_w": 0.12, "leg_w": 0.13, "torso_w": 0.38, "torso_h": 0.52, "torso_d": 0.24, "head_r": 0.15, "arm_w": 0.1, "arm_len": 0.58})
	part(box(0.12, 0.05, 0.05), mat_core, Vector3(0.07, 0.03, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.12, 0.05, 0.05), mat_core, Vector3(-0.07, 0.03, 0.17), Vector3.ZERO, Vector3.ONE, head)
	part(cyl(0.11, 0.11, 0.04, 14), mat_trim, Vector3(0, 0.5, 0.13), Vector3(90, 0, 0), Vector3.ONE, torso)
	part(torus(0.1, 0.12, 14), mat_team, Vector3(0, 0.5, 0.14), Vector3(90, 0, 0), Vector3.ONE, torso)
	_dial = pivot(Vector3(0, 0.5, 0.155), torso)
	part(box(0.02, 0.09, 0.01), mat_core, Vector3(0, 0.045, 0), Vector3.ZERO, Vector3.ONE, _dial)
	for h in [hand_l, hand_r]:
		var g := pivot(Vector3(0, -0.06, 0.04), h)
		g.rotation.x = PI * 0.5
		part(box(0.06, 0.1, 0.2), mat_hull, Vector3(0, 0, 0.06), Vector3.ZERO, Vector3.ONE, g)
		part(cyl(0.022, 0.022, 0.46, 8), mat_trim, Vector3(0, 0.02, 0.38), Vector3(90, 0, 0), Vector3.ONE, g)
		part(cyl(0.035, 0.035, 0.06, 8), mat_tint, Vector3(0, 0.02, 0.6), Vector3(90, 0, 0), Vector3.ONE, g)
		_flashes.append(part(sphere(0.07, 8), DarkRelay.glow_mat(tint, 4.0), Vector3(0, 0.02, 0.68), Vector3.ZERO, Vector3.ONE, g))
	part(box(0.3, 0.3, 0.02), mat_trim, Vector3(0, -0.08, -0.14), Vector3(10, 0, 0), Vector3.ONE, torso)


func _pose(_delta: float) -> void:
	pose_humanoid()
	_dial.rotation.z = time * 3.0
	arm_r.rotation = Vector3(-1.4 + attack_kick * 0.35, 0, -0.05)
	arm_l.rotation = Vector3(-1.4 + windup_blend * 0.3 + cast_pulse * 0.3, 0, 0.05)
	_flashes[0].visible = cast_pulse > 0.4
	_flashes[1].visible = windup_blend > 0.2 or attack_kick > 0.3
