extends ChampionModel
## Shear, Fighter: a lean, forward-leaning figure in a flipped-down welding
## mask with a narrow slit, a long plasma saw blade along the extended right
## forearm with a hot magenta edge, and sparks trailing behind it. The blade
## slashes across on an attack and the whole body lunges on a cast.

var _blade_mat: StandardMaterial3D
var _sparks: Array[MeshInstance3D] = []


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "spin", "W": "uppercut:r", "E": "lunge:r", "R": "sweep:l"}
	death_style = "side"
	death_side = -1.0
	humanoid({"hip": 0.95, "hip_w": 0.12, "leg_w": 0.13, "torso_w": 0.4, "torso_h": 0.55, "torso_d": 0.24, "head_r": 0.0, "arm_w": 0.1, "arm_len": 0.6})
	lean = 0.25
	# Welding mask with a narrow slit.
	part(box(0.26, 0.3, 0.26), mat_hull, Vector3(0, 0, 0), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.24, 0.26, 0.04), mat_trim, Vector3(0, -0.01, 0.14), Vector3(-8, 0, 0), Vector3.ONE, head)
	part(box(0.16, 0.022, 0.03), mat_core, Vector3(0, 0.03, 0.165), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.41, 0.04, 0.25), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Saw housing on the forearm and the long plasma blade.
	part(box(0.16, 0.3, 0.16), mat_trim, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	_blade_mat = DarkRelay.glow_mat(tint, 2.0)
	part(box(0.03, 0.95, 0.1), mat_hull, Vector3(-0.07, -0.2, 0.0), Vector3.ZERO, Vector3.ONE, hand_r)
	part(box(0.035, 0.95, 0.025), _blade_mat, Vector3(-0.07, -0.2, 0.06), Vector3.ZERO, Vector3.ONE, hand_r)
	var spark_mat := DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.5), 3.0)
	for i in 5:
		_sparks.append(part(box(0.03, 0.03, 0.03), spark_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, self))


func _pose(_delta: float) -> void:
	pose_humanoid()
	var lunge := ease01(cast_pulse * 1.5)
	torso.rotation.x += 0.12 + lunge * 0.25
	arm_l.rotation = Vector3(-0.3 - step * 0.4, 0, 0.3)
	arm_r.rotation = Vector3(-1.35 - lunge * 0.2, -0.5 + windup_blend * -0.6 + attack_kick * 1.4, -0.1)
	_blade_mat.emission_energy_multiplier = 1.8 + windup_blend * 2.5 + attack_kick * 3.0 + cast_pulse * 2.0
	if not is_inside_tree():
		return
	var tip := hand_r.global_position
	for i in _sparks.size():
		var t := fmod(time * 2.5 + i * 0.2, 1.0)
		var s := _sparks[i]
		s.global_position = tip + global_basis * Vector3(sin(i * 3.1) * 0.15, -0.25 * t, -0.3 * t - 0.1)
		s.scale = Vector3.ONE * (1.0 - t)
