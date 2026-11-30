extends ChampionModel
## Cordon, Warden: the tallest warden, upright and very still, behind a riot
## shield nearly as tall as the body wrapped in a sage hard-light outline,
## with a tether reel on the rim. The visor is a single horizontal line. The
## shield bashes forward on an attack, and the hard light flares and grows on
## a cast.

var _shield: Node3D
var _light: Node3D
var _light_mat: StandardMaterial3D


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "pull:r", "W": "bless:l", "E": "guard", "R": "raise"}
	death_style = "kneel"
	death_side = -1.0
	humanoid({"hip": 1.02, "torso_w": 0.44, "torso_h": 0.62, "torso_d": 0.28, "head_r": 0.15, "arm_len": 0.62})
	arm_swing = 0.15
	lean = 0.06
	part(box(0.22, 0.03, 0.05), mat_core, Vector3(0, 0.01, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.45, 0.04, 0.29), mat_team, Vector3(0, 0.32, 0), Vector3.ZERO, Vector3.ONE, torso)
	for s in [-1.0, 1.0]:
		part(box(0.18, 0.12, 0.32), mat_trim, Vector3(0.26 * s, 0.76, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Riot shield on the left arm, held in front.
	_shield = pivot(Vector3(0.22, 1.0, 0.42))
	part(box(0.62, 1.55, 0.07), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _shield)
	part(box(0.4, 0.08, 0.02), mat_tint, Vector3(0, 0.35, 0.045), Vector3.ZERO, Vector3.ONE, _shield)
	# Tether reel on the rim.
	part(cyl(0.09, 0.09, 0.08, 10), mat_trim, Vector3(0.33, 0.45, 0), Vector3(0, 0, 90), Vector3.ONE, _shield)
	part(torus(0.05, 0.08, 10), mat_tint, Vector3(0.38, 0.45, 0), Vector3(0, 0, 90), Vector3.ONE, _shield)
	# Hard-light outline.
	_light = pivot(Vector3.ZERO, _shield)
	_light_mat = DarkRelay.glow_mat(tint, 1.6)
	for y in [-0.81, 0.81]:
		part(box(0.7, 0.035, 0.035), _light_mat, Vector3(0, y, 0), Vector3.ZERO, Vector3.ONE, _light)
	for x in [-0.35, 0.35]:
		part(box(0.035, 1.66, 0.035), _light_mat, Vector3(x, 0, 0), Vector3.ZERO, Vector3.ONE, _light)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_l.rotation = Vector3(-1.1, 0, 0.1)
	_shield.position = Vector3(0.22, hips.position.y + 0.05, 0.42 + windup_blend * -0.08 + attack_kick * 0.25)
	_shield.rotation.y = -0.15 - attack_kick * 0.1
	_shield.rotation.x = move_blend * 0.08
	var s := 1.0 + cast_pulse * 0.25
	_light.scale = Vector3(s, s, 1)
	_light_mat.emission_energy_multiplier = 1.4 + cast_pulse * 4.0
