extends ChampionModel
## Capcom, Enchanter: mission control on the ground. A light flight-director
## suit with a pale vest and mission patches, a headset with a boom mic and a
## gold visor, a glowing tablet in the left hand, a comms pack with a folding
## dish on the back, and a little supply drone-crate hovering at the shoulder.
## Each spell has its own hand-made pose:
##   Q Drop Crate: taps the drop in on the tablet, head down, and the crate
##                 drone dives out ahead to the drop point, then flies home.
##   W Comms Burst: leans in shouting into the boom mic, the dish flips over
##                  her shoulder to aim ahead and the right arm points down
##                  the line; the burst kicks her back a step.
##   E Ground Track: holds the tablet up at arm's length like a window and
##                   scans the ground left to right through it, whip antenna
##                   stretched tall, the dish spinning.
##   R Resupply: springs onto her toes with both arms flung up in a wide V,
##               tablet high, as the crate drone rockets straight up and
##               spins; the dish locks skyward.
## Basic attack: a flick of the tablet that zaps a comm bolt. Death: the
## crate drone loses power and tumbles to the floor beside her, the dish
## folds and the antenna droops.

var _crate: Node3D
var _crate_spin: Node3D
var _tablet: Node3D
var _tablet_glow: StandardMaterial3D
var _dish: Node3D
var _dish_arm: Node3D
var _antenna: Node3D
var _boom: Node3D
## Loose pieces for the animators: the flight jacket tied round her waist
## (hangs behind her) and the ID badge on its lanyard.
var _jacket: Node3D
var _badge: Node3D
var _visor_mat: StandardMaterial3D
var _cast_age := 9.0

const CRATE_REST := Vector3(-0.62, 1.55, -0.05)


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	humanoid({"hip": 0.96, "hip_w": 0.12, "leg_w": 0.14, "torso_w": 0.42, "torso_h": 0.54, "torso_d": 0.26, "head_r": 0.16, "arm_w": 0.1, "arm_len": 0.6})
	stride = 0.5
	arm_swing = 0.45
	# Motion: brisk and light, head dipping to the tablet as she walks; at
	# rest she nods along to the chatter in her headset. Her shots are crisp
	# with a small kick, and every call snaps her head and shoulders forward
	# like she's keying the mic.
	motion_style({
		"breath_rate": 2.4, "breath": 0.9, "sway_rate": 1.3, "sway": 0.8,
		"fidget": "nod", "fidget_every": 6.5, "fidget_len": 1.4,
		"bounce": 0.15, "hip_roll": 0.2, "swagger": 1.1, "nod": 0.35,
		"atk_lean": 0.25, "atk_recoil": 0.2, "atk_follow": 5.0,
		"cast_snap": 3.2, "cast_accent": "snap",
	})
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
	_visor_mat = glass_mat(tint, 0.18, 0.25)  # clear enough to see her eyes through
	part(box(0.24, 0.05, 0.05), _visor_mat, Vector3(0, 0.03, 0.14), Vector3.ZERO, Vector3.ONE, head)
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
	_crate = pivot(CRATE_REST)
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
	_jacket = pivot(Vector3(0, 0.15, -0.15), hips)
	_badge = pivot(Vector3(0, 0.5, 0.17), torso)


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	_cast_age = 0.0


func _pose(delta: float) -> void:
	_cast_age += delta
	pose_humanoid()
	var still := idle_weight()
	# Idle: tablet held up in front, a glance at it now and then, the boom mic adjusted.
	arm_l.rotation = Vector3(-1.05 + sin(time * 1.3) * 0.04, 0, 0.25)
	head.rotation = Vector3(0.18 * still * (0.5 + 0.5 * sin(time * 0.7)), sin(time * 0.5) * 0.25 * still, 0)
	_tablet_glow.emission_energy_multiplier = 1.4 + 0.4 * sin(time * 5.0) + cast_pulse * 2.0
	_antenna.rotation = Vector3(-move_blend * 0.35 + sin(time * 3.0) * 0.05, 0, sin(time * 2.0) * 0.04)
	_dish_arm.rotation = Vector3(0.0, sin(time * 0.6) * 0.6 * still, 0.0)
	_boom.rotation.y = 0.0
	_dish.rotation.x = 0.0
	# Basic attack: a flick of the tablet and a point with the right hand.
	arm_r.rotation.x -= windup_blend * 1.2 + attack_kick * 0.9
	arm_l.rotation.x -= attack_kick * 0.35
	torso.rotation.y += attack_kick * 0.2
	# The crate drone bobs at the shoulder.
	var crate_home := CRATE_REST + Vector3(0.0, sin(time * 2.4) * 0.06, 0.0)
	_crate_spin.rotation.y += delta * (1.2 + cast_pulse * 9.0)
	_antenna.scale = Vector3.ONE
	_crate_spin.rotation.x = 0.0
	_crate_spin.rotation.z = 0.0
	var snap := false
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := cast_env()
		match cast_key:
			"Q":
				# Drop Crate: the right finger taps the drop in on the tablet,
				# head bowed over it; the crate drone dives out ahead and low
				# to the drop point, then climbs home.
				var tap := ease01(t / 0.06)
				var press := sin(PI * clampf((t - 0.04) / 0.1, 0.0, 1.0))
				_arm(arm_l, Vector3(-1.2, 0.0, -0.15), w)
				_arm(arm_r, Vector3(-1.05 + 0.2 * press, 0.0, 0.62), tap * w)
				head.rotation.x = lerpf(head.rotation.x, 0.55, w)
				head.rotation.y *= 1.0 - w
				torso.rotation.x += 0.18 * w
				var dive := ease01(t / 0.18) * (1.0 - ease01((t - 0.55) / 0.4))
				crate_home = crate_home.lerp(Vector3(-0.2, 0.55, 1.9), dive)
				_crate_spin.rotation.x = 0.5 * dive
				snap = true
			"W":
				# Comms Burst: chin into the mic, the dish swings over the
				# shoulder to point ahead, the right arm points down the line;
				# the burst kicks her back onto the rear foot.
				var aim := ease01(t / 0.06)
				var kick := ease01((t - 0.06) / 0.06) * (1.0 - ease01((t - 0.3) / 0.4))
				_arm(arm_r, Vector3(-1.5 - 0.35 * kick, 0.15, 0.05), aim * w)
				_arm(arm_l, Vector3(-0.35, 0.0, 0.55), aim * w)
				torso.rotation.x += (0.28 * aim - 0.4 * kick) * w
				torso.rotation.y += 0.25 * aim * w
				head.rotation.x = lerpf(head.rotation.x, 0.2 - 0.3 * kick, w)
				head.rotation.y *= 1.0 - w
				_boom.rotation.y = -0.35 * w
				_dish_arm.rotation = Vector3(1.25 * aim * w, 0.0, 0.0)
				_antenna.rotation.x -= 0.6 * kick * w
				leg_l.rotation.x += 0.3 * kick * w
				leg_r.rotation.x -= 0.15 * kick * w
			"E":
				# Ground Track: the tablet held up at arm's length like a
				# window, both hands on it, scanning the ground left to right;
				# the whip antenna stretches tall and the dish spins.
				var up := ease01(t / 0.08)
				var scan := lerpf(0.55, -0.55, ease01((t - 0.05) / 0.6))
				_arm(arm_l, Vector3(-1.75, 0.0, -0.3), up * w)
				_arm(arm_r, Vector3(-1.7, 0.0, 0.45), up * w)
				torso.rotation.y += scan * up * w
				torso.rotation.x -= 0.08 * up * w
				head.rotation = head.rotation.lerp(Vector3(0.15, 0.0, 0.0), w)
				_antenna.scale = Vector3(1.0, 1.0 + 0.6 * up * w, 1.0)
				_dish_arm.rotation.y = _cast_age * 9.0
			"R":
				# Resupply: a dip, then up on her toes with both arms flung up
				# in a wide V; the crate drone rockets straight up overhead and
				# spins hard, the dish locks skyward.
				var dip := ease01(t / 0.06) * (1.0 - ease01((t - 0.06) / 0.08))
				torso.rotation.x += 0.2 * dip * w
				var fling := ease01((t - 0.06) / 0.1)
				_arm(arm_l, Vector3(-2.75, 0.0, 0.75), fling * w)
				_arm(arm_r, Vector3(-2.75, 0.0, -0.75), fling * w)
				hips.position.y += 0.07 * fling * w
				leg_l.rotation.x -= 0.06 * fling * w
				leg_r.rotation.x += 0.06 * fling * w
				torso.rotation.x -= 0.18 * fling * w
				head.rotation = head.rotation.lerp(Vector3(-0.5, 0.0, 0.0), fling * w)
				_dish.rotation.x = 0.9 * w
				crate_home = crate_home.lerp(Vector3(0.0, 3.4, 0.0), fling * w)
				snap = true
	# Casts move the drone fast enough to read at the cast.
	_crate.position = _crate.position.lerp(crate_home, clampf(delta * (24.0 if snap else 10.0), 0.0, 1.0))
	if stunned:
		head.rotation.z = sin(time * 9.0) * 0.15


func on_revive() -> void:
	super.on_revive()
	_crate.position = CRATE_REST
	_crate_spin.rotation = Vector3.ZERO


## Death: the crate drone loses power and tumbles to the floor beside her
## (placed in the space she falls in, so it lands on the ground rather than
## riding the body down), the dish folds flat and the antenna droops.
func _death_extra(d: float) -> void:
	var fall := ease01((d - 0.05) / 0.45)
	var bounce := sin(PI * clampf((d - 0.5) / 0.2, 0.0, 1.0)) * 0.12
	var start := CRATE_REST
	var land := Vector3(-0.8, 0.17 + bounce, 0.35)
	var p := start.lerp(land, fall)
	p.y = lerpf(start.y, land.y, fall * fall)
	# Undo the body's own fall so the crate drops straight to the floor.
	_crate.position = transform.affine_inverse() * p
	_crate_spin.rotation = Vector3(0.9 * fall, _crate_spin.rotation.y, 0.5 * fall)
	var fold := ease01((d - 0.2) / 0.4)
	_dish.rotation.x = -1.2 * fold
	_dish_arm.rotation = Vector3(0.0, 0.0, -0.9 * fold)
	_antenna.rotation = Vector3(0.25 * fold, 0.0, 1.1 * fold)

