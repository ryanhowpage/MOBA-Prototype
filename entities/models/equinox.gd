extends ChampionModel
## Equinox, Fighter: a duelist in balance. Two long blades, one bright and one
## dark, a balance-beam yoke across the shoulders with a lit pan and a dark
## pan, and a half-and-half mask. The yoke tips toward whichever side of the
## fight is losing: it leans with his own health share, and on Even Scales
## the pans glow and level out.

var _bright: StandardMaterial3D
var _dark_glow: StandardMaterial3D
var _yoke: Node3D
var _blade_r: Node3D
var _blade_l: Node3D


func _build() -> void:
	ability_anims = {"Q": "sweep:r", "W": "guard:l", "E": "lunge:r", "R": "raise"}
	death_style = "side"
	humanoid({"hip": 0.98, "hip_w": 0.13, "leg_w": 0.14, "torso_w": 0.46, "torso_h": 0.54, "torso_d": 0.27, "head_r": 0.15, "arm_w": 0.11})
	lean = 0.24
	var dark := DarkRelay.hull_mat(Color(0.03, 0.04, 0.1))
	DarkRelay.add_rim(dark, team_color, 0.06, 3.0)
	_bright = DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.5), 2.6)
	_dark_glow = DarkRelay.glow_mat(Color("2A2F55"), 1.6)
	# Half-light, half-dark mask.
	part(box(0.13, 0.22, 0.05), _bright, Vector3(-0.066, 0.0, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.13, 0.22, 0.05), dark, Vector3(0.066, 0.0, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.02, 0.26, 0.06), mat_team, Vector3(0, 0.0, 0.135), Vector3.ZERO, Vector3.ONE, head)
	# The balance yoke: a beam, a fulcrum and two hanging pans.
	_yoke = pivot(Vector3(0, 0.74, -0.16), torso)
	part(box(1.0, 0.04, 0.05), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _yoke)
	part(prism(0.1, 0.12, 0.05), mat_team, Vector3(0, 0.07, 0), Vector3.ZERO, Vector3.ONE, _yoke)
	part(box(0.01, 0.12, 0.01), mat_trim, Vector3(-0.48, -0.06, 0), Vector3.ZERO, Vector3.ONE, _yoke)
	part(box(0.01, 0.12, 0.01), mat_trim, Vector3(0.48, -0.06, 0), Vector3.ZERO, Vector3.ONE, _yoke)
	part(cyl(0.09, 0.02, 0.05, 8), _bright, Vector3(-0.48, -0.14, 0), Vector3.ZERO, Vector3.ONE, _yoke)
	part(cyl(0.09, 0.02, 0.05, 8), _dark_glow, Vector3(0.48, -0.14, 0), Vector3.ZERO, Vector3.ONE, _yoke)
	part(box(0.47, 0.04, 0.28), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Bright blade in the right hand, dark blade in the left.
	_blade_r = pivot(Vector3.ZERO, hand_r)
	part(box(0.04, 0.9, 0.09), _bright, Vector3(0, -0.02, 0.5), Vector3(90, 0, 0), Vector3.ONE, _blade_r)
	part(box(0.16, 0.04, 0.04), mat_trim, Vector3(0, -0.02, 0.06), Vector3.ZERO, Vector3.ONE, _blade_r)
	_blade_l = pivot(Vector3.ZERO, hand_l)
	part(box(0.04, 0.9, 0.09), dark, Vector3(0, -0.02, 0.5), Vector3(90, 0, 0), Vector3.ONE, _blade_l)
	part(box(0.03, 0.8, 0.02), _dark_glow, Vector3(0, -0.02, 0.5), Vector3(90, 0, 0), Vector3.ONE, _blade_l)
	part(box(0.16, 0.04, 0.04), mat_trim, Vector3(0, -0.02, 0.06), Vector3.ZERO, Vector3.ONE, _blade_l)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var c = get_parent()
	var share := 1.0
	if c != null and c.get("max_hp") != null and c.max_hp > 0.0:
		share = clampf(c.hp / c.max_hp, 0.0, 1.0)
	var guarding: bool = c != null and c.get("parry_time") != null and c.parry_time > 0.0
	# The yoke leans toward the lit pan as he loses health (that's when he's
	# strongest), sways at rest and kicks with each swing.
	_yoke.rotation.z = (1.0 - share) * 0.35 + sin(time * 1.1) * 0.08 + (attack_kick - cast_pulse) * 0.3
	# Basic attack: alternate blades, bright on the wind-up, dark on the follow-through.
	arm_r.rotation = Vector3(-0.5 - windup_blend * 1.4 + attack_kick * 0.8, 0, -0.25)
	arm_l.rotation = Vector3(-0.5 - attack_kick * 0.5, 0, 0.25)
	if guarding:
		# Parry stance: both blades crossed in front of the chest.
		arm_r.rotation = Vector3(-1.3, 0, 0.55)
		arm_l.rotation = Vector3(-1.3, 0, -0.55)
	_bright.emission_energy_multiplier = 2.6 + windup_blend * 3.0 + (2.0 if guarding else 0.0)
	_dark_glow.emission_energy_multiplier = 1.6 + attack_kick * 2.0 + cast_pulse * 2.5
