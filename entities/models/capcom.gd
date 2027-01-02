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

const CRATE_REST := Vector3(-0.62, 1.55, -0.05)


func _build() -> void:
	acts_entrance = true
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
		"atk_lean": 0.25, "atk_recoil": 0.2, "atk_follow": 3.4, "atk_twist": 0.0,
		"cast_snap": 3.2, "cast_accent": "snap", "cast_amp": 0.35,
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


# Only the drone restarts its orbit on revival. The rest of the model
# keeps the shared clock for gait, breathing and flourishes.
var _drone_epoch := 0.0


func _pose(_delta: float) -> void:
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
	# Cock the screen beside her shoulder, then drive the left shoulder
	# through the shot. Let the pointing hand open on the rebound.
	var pull := windup_blend * (1.0 - ease01(attack_kick * 3.0))
	var hit := ease01(attack_kick * 1.45)
	var trail := sin(PI * attack_kick)
	if time > 0.0:
		var check := ease01(flourish())
		var swing := sin(gait_phase - 0.65)
		var pace := swing * stride_scale
		var lift := swing * pace
		var breath := sin(time * 2.4) * still
		torso.rotation += Vector3(0.12 * check, 0.22 * check, -0.045 * pace)
		head.rotation += Vector3(0.29 * check + 0.09 * move_blend, 0.24 * check, -0.1 * check)
		arm_l.rotation += Vector3(-0.49 * check + 0.09 * pace, -0.25 * check, 0.14 * check)
		arm_r.rotation += Vector3(-1.24 * check, 0.48 * check, 0.22 * check)
		_boom.rotation.y = -0.3 * check
		torso.rotation += Vector3(-0.13 * pull + 0.23 * hit, 0.5 * pull - 0.52 * hit, -0.1 * trail)
		arm_l.rotation += Vector3(-0.78 * pull - 0.8 * hit, 0.36 * pull + 0.49 * hit, 0.74 * pull - 0.25 * hit + 0.4 * trail)
		arm_r.rotation += Vector3(-1.1 * pull - 1.58 * hit, 0.35 * hit, -0.45 * trail)
		head.rotation.y += 0.36 * hit - 0.36 * pull
		_jacket.rotation = Vector3(0.32 * move_blend + 0.08 * lift + 0.24 * trail,
				-0.18 * pull + 0.38 * trail - 0.2 * pace, 0.18 * pace + 0.05 * breath)
		_badge.rotation = Vector3(-0.24 * hit - 0.1 * check - 0.13 * lift, 0,
				0.42 * trail - 0.16 * pull + 0.31 * pace - 0.07 * breath)
	_antenna.scale = Vector3.ONE
	var flight := time - _drone_epoch
	var drone := CRATE_REST + Vector3(0.05 * sin(flight * 1.3), sin(flight * 2.4) * 0.06, -0.22 * move_blend)
	_crate_spin.rotation = Vector3(-0.15 * move_blend, flight * 1.2, 0.12 * trail)
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := ease01(t / 0.16) * cast_env()
		var sweep := sin(PI * t)
		# Loose equipment peaks after the hands, then swings back through.
		var lag := sin(TAU * (t - 0.12)) * ease01((t - 0.12) / 0.16) * cast_env()
		_jacket.rotation += Vector3(0.29 * sweep, 0.32 * lag, -0.17 * lag)
		_badge.rotation += Vector3(-0.23 * sweep, 0, 0.48 * lag)
		match cast_key:
			"Q":
				# Tap the near edge, then lift the pointing hand to follow the drop.
				var release := ease01((t - 0.19) / 0.4)
				_arm(arm_l, Vector3(-1.32, -0.21, -0.15), w)
				_arm(arm_r, Vector3(-1.42 - 0.38 * release, 0.32 - 0.48 * release, 0.28), w)
				head.rotation = head.rotation.lerp(Vector3(0.48 - 0.31 * release, -0.14 * release, 0), w)
				torso.rotation.x += (0.28 - 0.2 * release) * w
				var dive := ease01(t / 0.19) * (1.0 - ease01((t - 0.48) / 0.52))
				drone = drone.lerp(Vector3(-0.22, 0.47, 1.64), dive)
				drone += Vector3(-0.58, 0.32, 0) * sin(PI * dive) * release
				_crate_spin.rotation.x += (0.56 - 0.95 * release) * dive
			"W":
				# Call down the line, brace, then recoil behind the extended hand.
				var kick := ease01((t - 0.16) / 0.18) * (1.0 - ease01((t - 0.34) / 0.48))
				_arm(arm_r, Vector3(-1.92 + 0.22 * kick, -0.23, -0.12), w)
				_arm(arm_l, Vector3(-0.44 - 0.47 * kick, 0.2, 1.04), w)
				torso.rotation += Vector3(0.35 * w - 0.52 * kick, 0.38 * w, 0.1 * kick)
				head.rotation = head.rotation.lerp(Vector3(0.19 - 0.26 * kick, -0.31, 0), w)
				_boom.rotation.y = -0.35 * w
				_dish_arm.rotation = _dish_arm.rotation.lerp(Vector3(1.25, -0.36, 0), w)
				_antenna.rotation.x -= 0.55 * kick
				# Keep the gait intact in motion. At rest both boots reach
				# the floor at the same height on opposite sides of the brace.
				var brace := 0.28 * kick * still
				hips.position.y -= hip_height * (1.0 - cos(brace))
				leg_l.rotation.x += brace
				leg_r.rotation.x -= brace
			"E":
				# Sweep the beacon across the field and lock onto the recipient.
				var scan := lerpf(0.74, -0.71, ease01((t - 0.16) / 0.49))
				_arm(arm_l, Vector3(-1.74, -0.24, -0.18), w)
				_arm(arm_r, Vector3(-1.73, 0.29, 0.2), w)
				torso.rotation += Vector3(-0.07, scan, -0.12 * scan) * w
				head.rotation = head.rotation.lerp(Vector3(0.14, -0.15 * sweep, 0), w)
				_antenna.scale.y += 0.6 * w
				_dish_arm.rotation.y += TAU * ease01(t)
				drone += Vector3(-0.22, 0.19, -0.32 * scan) * w
			"R":
				# Compress, spring into a V, then open wider as the drone returns.
				var dip := ease01(t / 0.07) * (1.0 - ease01((t - 0.07) / 0.1))
				var launch := ease01((t - 0.06) / 0.13) * cast_env()
				var spread := 0.64 + 0.51 * sweep
				_arm(arm_l, Vector3(-2.85, 0, spread), launch)
				_arm(arm_r, Vector3(-2.85, 0, -spread), launch)
				var plant := 0.32 * dip * still
				leg_l.rotation.z += plant
				leg_r.rotation.z -= plant
				hips.position.y += 0.025 * launch * still - hip_height * (1.0 - cos(plant))
				torso.rotation.x += 0.24 * dip - 0.23 * launch
				head.rotation = head.rotation.lerp(Vector3(-0.55, 0, 0), launch)
				_dish.rotation.x = 0.98 * launch
				drone = drone.lerp(Vector3(0, 3.15 + 0.25 * sweep, 0), launch)
				_crate_spin.rotation.y += TAU * 2.0 * ease01(t)
	_crate.position = drone
	if stunned:
		head.rotation.z = sin(time * 9.0) * 0.15


func on_revive() -> void:
	# The base calls _pose(0.0) before syncing the sculpted bones.
	if dying:
		_drone_epoch = time
	super.on_revive()


## Death: the crate drone loses power and tumbles to the floor beside her
## (placed in the space she falls in, so it lands on the ground rather than
## riding the body down), the dish folds flat and the antenna droops.
func _death_extra(d: float) -> void:
	var fall := ease01((d - 0.09) / 0.41)
	var bounce := sin(PI * clampf((d - 0.5) / 0.18, 0.0, 1.0))
	var p := CRATE_REST.lerp(Vector3(-0.98, 0.18, 0.38), fall)
	p.y = lerpf(CRATE_REST.y, 0.18, fall * fall) + 0.15 * bounce
	p.x -= 0.17 * ease01((d - 0.5) / 0.18)
	_crate.position = transform.affine_inverse() * p
	# Anchor yaw to the start of the fall so a long match cannot unwind
	# hundreds of revolutions. At touchdown the turn is over.
	var yaw := (time - _drone_epoch - d * DEATH_TIME) * 1.2 if fall < 1.0 else 2.8
	_crate_spin.rotation = Vector3(PI * 0.5 * fall + 0.35 * bounce,
			lerp_angle(yaw, 2.8, fall) + d * DEATH_TIME * 1.2 * (1.0 - fall), 0.38 * bounce)
	var fold := ease01((d - 0.2) / 0.4)
	_dish.rotation.x = -1.2 * fold
	_dish_arm.rotation = Vector3(0.0, 0.0, -0.9 * fold)
	_antenna.rotation = Vector3(0.25 * fold, 0.0, 1.1 * fold)
	var settle := ease01((d - 0.48) / 0.31)
	_arm(arm_l, Vector3(-0.18, 0, 1.21), settle)
	_arm(arm_r, Vector3(-0.12, 0, -0.78), settle)
	_jacket.rotation = Vector3(0.36 * sin(PI * fold), 0, 0.22 * settle)
	_badge.rotation = Vector3(-0.42 * sin(PI * fold), 0, -0.3 * settle)


func _entrance_pose(w: float) -> void:
	# Catch the incoming crate on an open palm and check the manifest.
	var lift := ease01((entrance_t - 0.12) / 0.32)
	var dock := ease01((entrance_t - 0.25) / 0.36)
	var catch := sin(PI * dock)
	var brace := 0.27 * w
	leg_l.rotation.x -= 0.6 * brace
	leg_r.rotation.x += 0.6 * brace
	leg_l.rotation.z += 0.9 * brace
	leg_r.rotation.z -= 0.9 * brace
	hips.position.y -= 0.62 * hip_height * (1.0 - cos(brace))
	torso.rotation += Vector3(0.16 - 0.2 * lift, -0.36 * lift, -0.1 * dock) * w
	head.rotation += Vector3(0.14 - 0.25 * lift + 0.22 * dock, -0.32 * lift + 0.89 * dock, 0.06) * w
	_arm(arm_l, Vector3(-0.76 - 0.63 * dock, -0.28, 0.5 - 0.54 * dock), w)
	_arm(arm_r, Vector3(-0.38 - 1.17 * lift, 0, -0.44 - 0.82 * lift - 0.14 * catch), w)
	var palm := hips.transform * torso.transform * arm_r.transform * hand_r.position
	_crate.position = _crate.position.lerp(palm + Vector3(0, 0.24 + 0.025 * sin(7.0 * entrance_t), 0), dock * w)
	_crate.position.y += 0.24 * catch * w
	_dish_arm.rotation.y += 1.18 * lift * w
