extends ChampionModel
## Salvor, Engage: short and stocky in a round fishbowl EVA helmet with a
## brass reflection arc, a big winch drum on the back (the widest part of the
## body) and a heavy cargo hook on a glowing line in hand. The hook swings on
## an attack; on a cast it flies out on its line while the winch spins.

var _hook: Node3D
var _line: MeshInstance3D
var _drum: Node3D
var _line_mat: StandardMaterial3D


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "pull:r", "W": "guard", "E": "stomp", "R": "raise"}
	death_style = "back"
	death_side = -1.0
	humanoid({"hip": 0.75, "hip_w": 0.15, "leg_w": 0.18, "torso_w": 0.56, "torso_h": 0.52, "torso_d": 0.36, "head_r": 0.0, "arm_w": 0.14, "arm_len": 0.52})
	stride = 0.45
	# Fishbowl helmet with a brass arc and a small head inside.
	part(sphere(0.14, 8), mat_trim, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3.ONE, head)
	part(sphere(0.25, 14), glass_mat(tint.lerp(DarkRelay.SIGNAL, 0.6), 0.1, 0.15), Vector3(0, 0, 0), Vector3.ZERO, Vector3.ONE, head)
	part(torus(0.22, 0.25, 18), mat_tint, Vector3(0, 0.04, 0.02), Vector3(70, 0, 20), Vector3(1, 1, 0.4), head)
	part(sphere(0.025, 6), mat_core, Vector3(0, -0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.57, 0.05, 0.37), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Magnetized boots.
	for leg in [leg_l, leg_r]:
		part(box(0.22, 0.04, 0.34), mat_tint, Vector3(0, -0.74, 0.06), Vector3.ZERO, Vector3.ONE, leg)
	# Winch drum across the back.
	_drum = pivot(Vector3(0, 0.5, -0.32), torso)
	part(cyl(0.24, 0.24, 0.9, 12), mat_hull, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, _drum)
	for x in [-0.46, 0.46]:
		part(cyl(0.28, 0.28, 0.05, 12), mat_trim, Vector3(x, 0, 0), Vector3(0, 0, 90), Vector3.ONE, _drum)
	part(box(0.8, 0.04, 0.04), mat_tint, Vector3(0, 0.24, 0), Vector3.ZERO, Vector3.ONE, _drum)
	# Cargo hook on a glowing line from the right hand.
	_line_mat = DarkRelay.glow_mat(tint, 2.0)
	_line = part(box(0.025, 0.025, 1.0), _line_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, hand_r)
	_hook = pivot(Vector3(0, -0.2, 0), hand_r)
	part(torus(0.08, 0.13, 10), mat_hull, Vector3(0, -0.1, 0), Vector3(0, 90, 0), Vector3(1, 1, 1), _hook)
	part(box(0.06, 0.18, 0.06), mat_trim, Vector3(0, 0.06, 0), Vector3.ZERO, Vector3.ONE, _hook)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_r.rotation = Vector3(-0.5 - windup_blend * 0.8 + attack_kick * 0.6, 0, -0.2)
	# Throw: the hook flies out ahead along the arm's direction.
	var reach := 0.25 + ease01(cast_pulse * 1.4) * 1.6 + attack_kick * 0.3
	_hook.position = Vector3(0, -reach * 0.3, reach * 0.95)
	_line.position = _hook.position * 0.5
	_line.scale = Vector3(1, 1, _hook.position.length())
	_line.rotation.x = atan2(-_hook.position.y, _hook.position.z) if _hook.position.z != 0.0 else 0.0
	_drum.rotation.x = -time * (0.5 + cast_pulse * 12.0)
	_line_mat.emission_energy_multiplier = 1.6 + cast_pulse * 3.0
