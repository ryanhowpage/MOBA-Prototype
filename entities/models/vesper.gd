extends ChampionModel
## Vesper, Marksman: a sentry gunner kneeling low behind a very long coil
## cannon on a bipod, the barrel reaching far past the body, with a periwinkle
## scope lens and charge line, an antenna mast on the backpack and a single
## blinking mine at her feet. She rises to a crouch to move; the charge line
## fills on a wind-up and the cannon recoils on release.

var _gun: Node3D
var _bipod: Node3D
var _charge_mat: StandardMaterial3D
var _mine_mat: StandardMaterial3D
var _mine: Node3D


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "aim:r", "W": "throw:l", "E": "power", "R": "raise"}
	death_style = "back"
	humanoid({"hip": 0.9, "hip_w": 0.12, "leg_w": 0.13, "torso_w": 0.4, "torso_h": 0.5, "torso_d": 0.26, "head_r": 0.15, "arm_len": 0.55})
	stride = 0.45
	part(box(0.2, 0.035, 0.05), mat_core, Vector3(0, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.41, 0.04, 0.27), mat_team, Vector3(0, 0.28, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Backpack with an antenna mast.
	part(box(0.32, 0.36, 0.14), mat_trim, Vector3(0, 0.45, -0.2), Vector3.ZERO, Vector3.ONE, torso)
	part(cyl(0.012, 0.015, 0.7, 4), mat_trim, Vector3(0.1, 0.95, -0.22), Vector3.ZERO, Vector3.ONE, torso)
	part(sphere(0.03, 6), mat_tint, Vector3(0.1, 1.3, -0.22), Vector3.ZERO, Vector3.ONE, torso)
	# The long cannon, held at the shoulder.
	_gun = pivot(Vector3(-0.1, 0.55, 0.2), torso)
	part(box(0.12, 0.13, 2.2), mat_hull, Vector3(0, 0, 0.75), Vector3.ZERO, Vector3.ONE, _gun)
	part(box(0.18, 0.18, 0.4), mat_trim, Vector3(0, -0.02, -0.25), Vector3.ZERO, Vector3.ONE, _gun)
	_charge_mat = DarkRelay.glow_mat(tint, 1.0)
	part(box(0.03, 0.03, 1.9), _charge_mat, Vector3(0.065, 0.02, 0.8), Vector3.ZERO, Vector3.ONE, _gun)
	# Scope with a lens.
	part(cyl(0.04, 0.04, 0.3, 8), mat_trim, Vector3(0, 0.12, 0.05), Vector3(90, 0, 0), Vector3.ONE, _gun)
	part(cyl(0.035, 0.035, 0.02, 8), mat_core, Vector3(0, 0.12, 0.21), Vector3(90, 0, 0), Vector3.ONE, _gun)
	# Bipod near the muzzle.
	_bipod = pivot(Vector3(0, -0.05, 1.3), _gun)
	for s in [-1.0, 1.0]:
		part(box(0.025, 0.6, 0.025), mat_trim, Vector3(0.1 * s, -0.28, 0), Vector3(0, 0, 18 * s), Vector3.ONE, _bipod)
	# The mine, always near her feet.
	_mine = pivot(Vector3(0.35, 0.04, 0.3))
	part(cyl(0.1, 0.12, 0.06, 8), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _mine)
	_mine_mat = DarkRelay.glow_mat(tint, 2.0)
	part(sphere(0.03, 6), _mine_mat, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.ONE, _mine)


func _pose(_delta: float) -> void:
	pose_humanoid()
	# Kneel when still: left knee forward, right knee down.
	var kneel := 1.0 - smoothstep(0.0, 1.5, gait_speed)
	hips.position.y -= kneel * 0.38
	leg_l.rotation.x = lerpf(leg_l.rotation.x, -1.3, kneel)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.2, kneel)
	torso.rotation.x = 0.1 + move_blend * 0.1 - attack_kick * 0.1
	arm_l.rotation = Vector3(-1.4, -0.3, 0.1)
	arm_r.rotation = Vector3(-0.9, 0.2, -0.1)
	# Cannon level when kneeling, carried angled down when moving.
	_gun.rotation.x = move_blend * 0.25 - attack_kick * 0.12
	_gun.position.z = 0.2 - attack_kick * 0.2
	_bipod.rotation.x = -move_blend * 1.2
	_charge_mat.emission_energy_multiplier = 0.8 + windup_blend * 4.0 + attack_kick * 3.0
	var blink := 1.0 if fmod(time * (1.2 + cast_pulse * 6.0), 1.0) < 0.2 else 0.2
	_mine_mat.emission_energy_multiplier = 3.0 * blink
	_mine.visible = move_blend < 0.5
