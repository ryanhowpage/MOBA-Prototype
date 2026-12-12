extends ChampionModel
## Null, Assassin: a slim stalker in a low crouch, the shortest of the melee
## champions, in a smooth faceless helmet. A violet slit appears only when it
## attacks. A long blade lies folded along the right forearm, and violet
## wisps trail off the shoulders and heels.

var _slit_mat: StandardMaterial3D
var _blade: Node3D
var _wisps: Array[MeshInstance3D] = []
var _wisp_mat: StandardMaterial3D


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "vanish", "W": "uppercut:r", "E": "sweep:r", "R": "lunge:l"}
	death_style = "spin"
	death_side = -1.0
	humanoid({"hip": 0.72, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.34, "torso_h": 0.48, "torso_d": 0.22, "head_r": 0.15, "arm_w": 0.09, "arm_len": 0.55})
	lean = 0.3
	stride = 0.65
	head.scale = Vector3(1, 1.1, 1.1)
	# The slit is dark until it attacks.
	_slit_mat = DarkRelay.glow_mat(tint, 0.0)
	part(box(0.16, 0.025, 0.04), _slit_mat, Vector3(0, 0.0, 0.14), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.35, 0.04, 0.23), mat_team, Vector3(0, 0.26, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Long blade along the right forearm, reaching past the hand.
	_blade = pivot(Vector3(-0.06, 0.1, 0), hand_r)
	part(box(0.02, 0.85, 0.08), mat_tint, Vector3(0, 0.05, 0.02), Vector3.ZERO, Vector3.ONE, _blade)
	part(prism(0.08, 0.14, 0.02), mat_tint, Vector3(0, -0.44, 0.02), Vector3(0, 90, 180), Vector3.ONE, _blade)
	# Trailing wisps.
	_wisp_mat = glass_mat(tint, 0.55)
	for i in 5:
		_wisps.append(part(sphere(0.06, 6), _wisp_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, self))


func _pose(_delta: float) -> void:
	pose_humanoid()
	torso.rotation.x += 0.25
	head.rotation.x = -0.3
	arm_l.rotation = Vector3(-0.4 - step * 0.4, 0, 0.35)
	# Blade arm swings across on an attack.
	arm_r.rotation = Vector3(-0.6 - windup_blend * 0.9 + attack_kick * 1.3, windup_blend * 0.4 - attack_kick * 0.8, -0.35)
	_slit_mat.emission_energy_multiplier = windup_blend * 3.5 + attack_kick * 4.0 + cast_pulse * 3.0
	_wisp_mat.albedo_color.a = 0.35 + cast_pulse * 0.5
	for i in _wisps.size():
		var t := fmod(time * 0.8 + i * 0.2, 1.0)
		var side := 1.0 if i % 2 == 0 else -1.0
		var base := Vector3(0.18 * side, 1.25 if i < 3 else 0.2, -0.15)
		_wisps[i].position = base + Vector3(0, t * 0.4, -t * (0.4 + move_blend * 0.6))
		_wisps[i].scale = Vector3.ONE * (1.0 - t) * (1.0 + cast_pulse)
