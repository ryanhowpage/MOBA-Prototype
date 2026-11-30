extends ChampionModel
## Flashpoint, Mage: a bulky, rounded insulated suit, the widest of the mages,
## with two tall back vents and a ball of plasma cupped at the chest inside a
## heat halo. The plasma pushes forward on an attack; on a cast the vents
## blaze peach and the ball swells.

var _plasma: Node3D
var _ball: MeshInstance3D
var _ball_mat: StandardMaterial3D
var _vent_mat: StandardMaterial3D
var _halo: MeshInstance3D


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "thrust", "W": "throw:r", "E": "guard", "R": "slam"}
	death_style = "spin"
	humanoid({"hip": 0.82, "hip_w": 0.16, "leg_w": 0.19, "torso_w": 0.5, "torso_h": 0.6, "torso_d": 0.38, "head_r": 0.18, "arm_w": 0.16, "arm_len": 0.5})
	stride = 0.45
	# Padded, rounded body over the box torso.
	part(sphere(0.38, 14), mat_hull, Vector3(0, 0.48, 0), Vector3.ZERO, Vector3(1.05, 1.0, 0.85), torso)
	part(torus(0.34, 0.39, 18), mat_team, Vector3(0, 0.25, 0), Vector3.ZERO, Vector3(1.05, 0.4, 0.85), torso)
	# Scorched visor band with one bright slit.
	part(torus(0.15, 0.19, 14), mat_trim, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 0.5, 1), head)
	part(box(0.14, 0.025, 0.04), mat_core, Vector3(0, 0.02, 0.17), Vector3.ZERO, Vector3.ONE, head)
	# Two tall back vents.
	_vent_mat = DarkRelay.glow_mat(tint, 1.0)
	for s in [-1.0, 1.0]:
		part(cyl(0.08, 0.1, 0.75, 8), mat_hull, Vector3(0.16 * s, 0.85, -0.28), Vector3(-8, 0, 0), Vector3.ONE, torso)
		part(cyl(0.07, 0.07, 0.04, 8), _vent_mat, Vector3(0.16 * s, 1.23, -0.33), Vector3(-8, 0, 0), Vector3.ONE, torso)
	# Plasma at the chest, between the hands.
	_plasma = pivot(Vector3(0, 0.45, 0.38), torso)
	_ball_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.45), 3.0)
	_ball = part(sphere(0.13, 12), _ball_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _plasma)
	_halo = part(torus(0.17, 0.2, 18), mat_tint, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _plasma)
	for hand in [hand_l, hand_r]:
		part(sphere(0.09, 8), mat_trim, Vector3(0, -0.02, 0), Vector3.ZERO, Vector3.ONE, hand)


func _pose(delta: float) -> void:
	pose_humanoid()
	# Hands cup the plasma.
	arm_l.rotation = Vector3(-1.0 - attack_kick * 0.3, 0.5, 0.15)
	arm_r.rotation = Vector3(-1.0 - attack_kick * 0.3, -0.5, -0.15)
	_plasma.position.z = 0.38 + attack_kick * 0.25
	var s := 1.0 + windup_blend * 0.3 + cast_pulse * 0.8 + sin(time * 9.0) * 0.05
	_ball.scale = Vector3.ONE * s
	_ball_mat.emission_energy_multiplier = 2.5 + windup_blend * 2.0 + attack_kick * 2.0 + cast_pulse * 3.0
	_halo.rotation.z += delta * 2.0
	_halo.scale = Vector3.ONE * (1.0 + cast_pulse * 0.5)
	_vent_mat.emission_energy_multiplier = 1.0 + cast_pulse * 6.0 + windup_blend
