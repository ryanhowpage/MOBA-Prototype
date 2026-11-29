extends ChampionModel
## Equinox, Fighter: a duelist in balance. Two long blades, one bright and one
## dark, a balance-beam yoke across the shoulders and a half-and-half mask.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _bright: StandardMaterial3D
var _yoke: Node3D


func _build() -> void:
	humanoid({"hip": 0.98, "hip_w": 0.13, "leg_w": 0.14, "torso_w": 0.46, "torso_h": 0.54, "torso_d": 0.27, "head_r": 0.15, "arm_w": 0.11})
	lean = 0.24
	var dark := DarkRelay.hull_mat(Color(0.03, 0.04, 0.1))
	DarkRelay.add_rim(dark, team_color, 0.06, 3.0)
	_bright = DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.5), 2.6)
	part(box(0.13, 0.22, 0.05), _bright, Vector3(-0.066, 0.0, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.13, 0.22, 0.05), dark, Vector3(0.066, 0.0, 0.13), Vector3.ZERO, Vector3.ONE, head)
	_yoke = pivot(Vector3(0, 0.74, -0.16), torso)
	part(box(1.0, 0.04, 0.05), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _yoke)
	part(prism(0.1, 0.12, 0.05), mat_team, Vector3(0, 0.07, 0), Vector3.ZERO, Vector3.ONE, _yoke)
	part(cyl(0.09, 0.02, 0.05, 8), _bright, Vector3(-0.48, -0.12, 0), Vector3.ZERO, Vector3.ONE, _yoke)
	part(cyl(0.09, 0.02, 0.05, 8), dark, Vector3(0.48, -0.12, 0), Vector3.ZERO, Vector3.ONE, _yoke)
	part(box(0.47, 0.04, 0.28), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.04, 0.9, 0.09), _bright, Vector3(0, -0.02, 0.5), Vector3(90, 0, 0), Vector3.ONE, hand_r)
	part(box(0.16, 0.04, 0.04), mat_trim, Vector3(0, -0.02, 0.06), Vector3.ZERO, Vector3.ONE, hand_r)
	part(box(0.04, 0.9, 0.09), dark, Vector3(0, -0.02, 0.5), Vector3(90, 0, 0), Vector3.ONE, hand_l)
	part(box(0.16, 0.04, 0.04), mat_trim, Vector3(0, -0.02, 0.06), Vector3.ZERO, Vector3.ONE, hand_l)


func _pose(_delta: float) -> void:
	pose_humanoid()
	_yoke.rotation.z = sin(time * 1.1) * 0.12 + (attack_kick - cast_pulse) * 0.3
	arm_r.rotation = Vector3(-0.5 - windup_blend * 1.4 + attack_kick * 0.8, 0, -0.25)
	arm_l.rotation = Vector3(-0.5 - cast_pulse * 1.6, 0, 0.25)
	_bright.emission_energy_multiplier = 2.6 + windup_blend * 3.0
