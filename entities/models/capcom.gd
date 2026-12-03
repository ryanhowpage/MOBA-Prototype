extends ChampionModel
## Capcom, Enchanter: mission control on the ground. A light flight-director
## suit with a pale vest and mission patches, a headset with a boom mic and a
## gold visor, a glowing tablet in the left hand, a comms pack with a folding
## dish on the back, and a little supply drone-crate hovering at the shoulder.
## Poses: Q points up and the crate drone shoots off to call the drop; W
## leans into the mic and pushes a burst out of the dish; E raises the tablet
## overhead and the dish sweeps round; R throws both arms up as the drone
## spins and the dish locks skyward. Basic attack: a flick of the tablet
## that zaps a comm bolt.

var _crate: Node3D
var _crate_spin: Node3D
var _tablet: Node3D
var _tablet_glow: StandardMaterial3D
var _dish: Node3D
var _dish_arm: Node3D
var _antenna: Node3D
var _boom: Node3D
var _cast_age := 9.0


func _build() -> void:
	ability_anims = {"Q": "plant:l", "W": "thrust:r", "E": "aim:r", "R": "summon"}
	death_style = "back"
	humanoid({"hip": 0.96, "hip_w": 0.12, "leg_w": 0.14, "torso_w": 0.42, "torso_h": 0.54, "torso_d": 0.26, "head_r": 0.16, "arm_w": 0.1, "arm_len": 0.6})
	stride = 0.5
	arm_swing = 0.45
	var vest := DarkRelay.hull_mat(tint.lerp(Color(0.85, 0.83, 0.76), 0.6))
	DarkRelay.add_rim(vest, team_color, 0.04, 2.0)
	# Vest over the suit, with pockets, a team stripe and a mission patch.
	part(box(0.45, 0.36, 0.3), vest, Vector3(0, 0.5, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.46, 0.04, 0.31), mat_team, Vector3(0, 0.34, 0), Vector3.ZERO, Vector3.ONE, torso)
	for s in [-1.0, 1.0]:
		part(box(0.1, 0.08, 0.04), mat_trim, Vector3(0.12 * s, 0.42, 0.16), Vector3.ZERO, Vector3.ONE, torso)
	part(cyl(0.05, 0.05, 0.02, 10), mat_tint, Vector3(-0.12, 0.6, 0.16), Vector3(90, 0, 0), Vector3.ONE, torso)
	part(box(0.07, 0.025, 0.01), mat_core, Vector3(0.11, 0.6, 0.165), Vector3.ZERO, Vector3.ONE, torso)
	# Shoulder pads and a utility belt.
	for s in [-1.0, 1.0]:
		part(box(0.14, 0.06, 0.18), mat_trim, Vector3(0.24 * s, 0.68, 0), Vector3(0, 0, 12 * s), Vector3.ONE, torso)
	part(box(0.44, 0.06, 0.28), mat_trim, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.08, 0.07, 0.05), mat_tint, Vector3(0.15, 0.1, 0.15), Vector3.ZERO, Vector3.ONE, torso)
	# Headset, boom mic and a gold visor band.
	part(torus(0.15, 0.175, 14), mat_trim, Vector3.ZERO, Vector3(0, 0, 90), Vector3(1, 0.5, 1), head)
	for s in [-1.0, 1.0]:
		part(cyl(0.065, 0.065, 0.05, 10), mat_tint, Vector3(0.165 * s, 0, 0), Vector3(0, 0, 90), Vector3.ONE, head)
	_boom = pivot(Vector3(0.16, -0.03, 0.02), head)
	part(box(0.02, 0.02, 0.17), mat_trim, Vector3(0, -0.03, 0.08), Vector3(12, -18, 0), Vector3.ONE, _boom)
	part(sphere(0.028, 6), mat_core, Vector3(-0.03, -0.06, 0.17), Vector3.ZERO, Vector3.ONE, _boom)
	part(box(0.24, 0.05, 0.05), glass_mat(tint, 0.75, 2.2), Vector3(0, 0.03, 0.14), Vector3.ZERO, Vector3.ONE, head)
	# Comms pack on the back: a box, a whip antenna and a folding dish.
	part(box(0.3, 0.32, 0.14), mat_hull, Vector3(0, 0.48, -0.2), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.26, 0.03, 0.02), mat_team, Vector3(0, 0.4, -0.275), Vector3.ZERO, Vector3.ONE, torso)
	for i in 3:
		part(box(0.03, 0.03, 0.01), mat_core, Vector3(-0.08 + i * 0.08, 0.56, -0.275), Vector3.ZERO, Vector3.ONE, torso)
	_antenna = pivot(Vector3(0.11, 0.64, -0.22), torso)
	part(cyl(0.008, 0.012, 0.55, 5), mat_trim, Vector3(0, 0.27, 0), Vector3.ZERO, Vector3.ONE, _antenna)
	part(sphere(0.025, 6), mat_core, Vector3(0, 0.56, 0), Vector3.ZERO, Vector3.ONE, _antenna)
	_dish_arm = pivot(Vector3(-0.1, 0.66, -0.22), torso)
	part(cyl(0.015, 0.015, 0.16, 6), mat_trim, Vector3(0, 0.08, 0), Vector3.ZERO, Vector3.ONE, _dish_arm)
	_dish = pivot(Vector3(0, 0.18, 0), _dish_arm)
	part(cyl(0.17, 0.05, 0.06, 14), mat_trim, Vector3.ZERO, Vector3(-60, 0, 0), Vector3.ONE, _dish)
	part(cyl(0.15, 0.04, 0.02, 14), mat_tint, Vector3(0, 0.02, 0.01), Vector3(-60, 0, 0), Vector3.ONE, _dish)
	part(cyl(0.008, 0.008, 0.12, 4), mat_trim, Vector3(0, 0.05, 0.06), Vector3(-60, 0, 0), Vector3.ONE, _dish)
	part(sphere(0.02, 6), mat_core, Vector3(0, 0.08, 0.1), Vector3.ZERO, Vector3.ONE, _dish)
	# Tablet in the left hand.
	_tablet = pivot(Vector3(0, -0.02, 0.06), hand_l)
	part(box(0.26, 0.02, 0.19), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _tablet)
	_tablet_glow = glass_mat(tint, 0.7, 1.6)
	part(box(0.22, 0.01, 0.15), _tablet_glow, Vector3(0, 0.014, 0), Vector3.ZERO, Vector3.ONE, _tablet)
	part(box(0.08, 0.012, 0.02), mat_core, Vector3(-0.05, 0.02, 0.04), Vector3.ZERO, Vector3.ONE, _tablet)
	# Gloves.
	for h in [hand_l, hand_r]:
		part(box(0.11, 0.09, 0.11), mat_trim, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3.ONE, h)
	# The supply drone-crate at the right shoulder: a crate with four rotors.
	_crate = pivot(Vector3(-0.62, 1.55, -0.05))
	_crate_spin = pivot(Vector3.ZERO, _crate)
	part(box(0.3, 0.26, 0.3), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _crate_spin)
	part(box(0.32, 0.04, 0.32), mat_tint, Vector3(0, 0.06, 0), Vector3.ZERO, Vector3.ONE, _crate_spin)
	part(box(0.32, 0.04, 0.32), mat_tint, Vector3(0, -0.06, 0), Vector3.ZERO, Vector3.ONE, _crate_spin)
	part(box(0.1, 0.02, 0.03), mat_core, Vector3(0, 0.14, 0), Vector3.ZERO, Vector3.ONE, _crate_spin)
	part(box(0.03, 0.02, 0.1), mat_core, Vector3(0, 0.14, 0), Vector3.ZERO, Vector3.ONE, _crate_spin)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		part(cyl(0.012, 0.012, 0.18, 4), mat_trim, Vector3(sin(a) * 0.2, 0.12, cos(a) * 0.2), Vector3(0, 0, 90), Vector3.ONE, _crate_spin).rotation.y = a
		part(cyl(0.08, 0.08, 0.01, 10), DarkRelay.glow_mat(team_color, 1.4), Vector3(sin(a) * 0.27, 0.15, cos(a) * 0.27), Vector3.ZERO, Vector3.ONE, _crate_spin)


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	_cast_age = 0.0


func _pose(delta: float) -> void:
	_cast_age += delta
	pose_humanoid()
	var still := 1.0 - minf(stride_scale, 1.0)
	# Idle: tablet held up in front, a glance at it now and then, the boom mic adjusted.
	arm_l.rotation = Vector3(-1.05 + sin(time * 1.3) * 0.04, 0, 0.25)
	head.rotation = Vector3(0.18 * still * (0.5 + 0.5 * sin(time * 0.7)), sin(time * 0.5) * 0.25 * still, 0)
	_tablet_glow.emission_energy_multiplier = 1.4 + 0.4 * sin(time * 5.0) + cast_pulse * 2.0
	_antenna.rotation = Vector3(-move_blend * 0.35 + sin(time * 3.0) * 0.05, 0, sin(time * 2.0) * 0.04)
	_dish_arm.rotation.y = sin(time * 0.6) * 0.6
	_boom.rotation.y = 0.0
	_dish.rotation.x = 0.0
	# Basic attack: a flick of the tablet and a point with the right hand.
	arm_r.rotation.x -= windup_blend * 1.2 + attack_kick * 0.9
	arm_l.rotation.x -= attack_kick * 0.35
	torso.rotation.y += attack_kick * 0.2
	# The crate drone bobs at the shoulder.
	var crate_home := Vector3(-0.62, 1.55 + sin(time * 2.4) * 0.06, -0.05)
	_crate_spin.rotation.y += delta * (1.2 + cast_pulse * 9.0)
	var p := cast_pulse
	if p > 0.0:
		match cast_key:
			"Q":
				# Points skyward and the drone shoots off to call the drop, then drifts back.
				arm_r.rotation = Vector3(-2.7 * p, 0, -0.2 * p)
				head.rotation.x -= 0.5 * p
				crate_home += Vector3(0.0, 2.2 * p * p, 0.5 * p)
			"W":
				# Leans into the mic and pushes the burst out with an open palm.
				torso.rotation.x += 0.25 * p
				arm_r.rotation = Vector3(-1.55 * p, 0, -0.1)
				_boom.rotation.y = -0.3 * p
				_dish_arm.rotation.y = 0.0
				_dish.rotation.x = -0.6 * p
			"E":
				# Raises the tablet overhead; the dish sweeps all the way round.
				arm_l.rotation = Vector3(-1.05 - 1.5 * p, 0, 0.25 - 0.15 * p)
				_dish_arm.rotation.y = _cast_age * 9.0 if p > 0.05 else _dish_arm.rotation.y
				head.rotation.x -= 0.35 * p
			"R":
				# Both arms up, dish locked skyward, the drone spins up overhead.
				arm_l.rotation = Vector3(-2.6 * p, 0, 0.5 * p)
				arm_r.rotation = Vector3(-2.6 * p, 0, -0.5 * p)
				_dish.rotation.x = 0.9 * p
				crate_home = crate_home.lerp(Vector3(0, 2.6, 0), p)
				hips.position.y += 0.06 * sin(minf(_cast_age, 0.4) * PI / 0.4) * p
	_crate.position = _crate.position.lerp(crate_home, clampf(delta * 10.0, 0.0, 1.0))
	if stunned:
		head.rotation.z = sin(time * 9.0) * 0.15
