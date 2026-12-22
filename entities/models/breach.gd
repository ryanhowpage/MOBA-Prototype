extends ChampionModel
## Breach, Engage: a huge hunched juggernaut in boarding armor, head sitting
## low between massive shoulders, a breaching ram on the left arm ringed with
## coral charge rings. The chest vent glows as an attack winds up and blazes
## on a cast. Idle: he rolls the ram arm as its rings ripple. Each spell has
## its own hand-made pose, all built round the ram: a dropped-shoulder charge
## with the ram slamming off the forearm (Q Breaching Charge); the ram pounded
## down into the deck (W Shockwave); braced behind the ram held upright like a
## bulkhead (E Assault Plating); and a near-flat flying ram punch, the ram
## jack-hammering (R Hull Breach). On death the ram arm drops dead.

var _ram: Node3D
var _vent_mat: StandardMaterial3D
var _ring_mat: StandardMaterial3D
# Hanging gear, for the animators: the plated apron, a bunch of repair tags on
# the right hip and the tow line on the left.
var _apron: Node3D
var _tags: Node3D
var _tow: Node3D


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "side"
	humanoid({"hip": 0.9, "hip_w": 0.2, "leg_w": 0.22, "torso_w": 0.72, "torso_h": 0.6, "torso_d": 0.48, "head_r": 0.15, "arm_w": 0.2, "arm_len": 0.62})
	livery(["thighs", "shins"])
	stride = 0.45
	lean = 0.3
	# Motion: a hunched juggernaut, slow heavy breaths, each step thudding
	# down low with the head bobbing; idle, he hunches in and peers ahead.
	# The ram swing (left arm) drives his whole weight; every spell coils
	# and unwinds his bulk through the hips.
	motion_style({
		"breath_rate": 1.2, "breath": 1.9, "sway_rate": 0.5, "sway": 0.6,
		"fidget": "hunch", "fidget_every": 11.0, "fidget_len": 2.0, "bounce": 0.7,
		"hip_roll": 0.5, "swagger": 0.4, "nod": 0.5, "crouch": 0.3, "tilt": 0.2,
		"atk_lean": 0.9, "atk_twist": -0.7, "atk_recoil": 0.2, "atk_follow": 2.2,
		"cast_snap": 1.8, "cast_accent": "twist", "cast_amp": 0.45,
	})
	head.position += Vector3(0, -0.14, 0.18)
	# T-shaped visor.
	part(box(0.2, 0.035, 0.05), mat_core, Vector3(0, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.04, 0.12, 0.05), mat_core, Vector3(0, -0.04, 0.13), Vector3.ZERO, Vector3.ONE, head)
	# Massive shoulder plates.
	for s in [-1.0, 1.0]:
		part(box(0.36, 0.26, 0.5), mat_hull, Vector3(0.38 * s, 0.76, 0), Vector3(0, 0, -12 * s), Vector3.ONE, torso)
	part(box(0.74, 0.05, 0.49), mat_team, Vector3(0, 0.36, 0), Vector3.ZERO, Vector3.ONE, torso)
	_vent_mat = DarkRelay.glow_mat(tint, 0.8)
	part(box(0.26, 0.14, 0.04), _vent_mat, Vector3(0, 0.55, 0.25), Vector3.ZERO, Vector3.ONE, torso)
	# Breaching ram on the left forearm.
	_ram = pivot(Vector3(0, -0.05, 0), hand_l)
	part(cyl(0.16, 0.16, 0.7, 10), mat_hull, Vector3(0, 0, 0.12), Vector3(90, 0, 0), Vector3.ONE, _ram)
	part(cyl(0.2, 0.2, 0.1, 10), mat_trim, Vector3(0, 0, 0.5), Vector3(90, 0, 0), Vector3.ONE, _ram)
	_ring_mat = DarkRelay.glow_mat(tint, 1.4)
	for i in 3:
		part(torus(0.15, 0.19, 14), _ring_mat, Vector3(0, 0, -0.1 + i * 0.16), Vector3(90, 0, 0), Vector3.ONE, _ram)
	part(box(0.22, 0.2, 0.24), mat_trim, Vector3(0, -0.05, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	_apron = pivot(Vector3(0, 0.07, 0.24), hips)
	_tags = pivot(Vector3(-0.28, 0.07, 0.16), hips)
	_tow = pivot(Vector3(0.33, 0.07, -0.06), hips)


func _pose(_delta: float) -> void:
	pose_humanoid()
	# The ram arm is carried forward, ready.
	arm_l.rotation.x = -1.2 - windup_blend * 0.2 - attack_kick * 0.35
	_ram.position = Vector3(0, -0.05, attack_kick * 0.3)
	_ram.rotation = Vector3.ZERO
	torso.rotation.x += 0.12
	var vent := 0.8 + windup_blend * 3.0
	var rings := 1.2 + windup_blend * 2.0
	# Idle: every 5 s he works the ram arm in, the ram rocking on his forearm,
	# and the charge rings pulse up the ram in a ripple.
	var still := idle_weight() * (1.0 - windup_blend) * (1.0 - attack_kick) * (1.0 - minf(cast_pulse * 3.0, 1.0))
	var cycle := fmod(time, 5.0)
	if cycle < 1.4:
		var k := sin(PI * ease01(cycle / 1.4)) * still
		_ram.rotation.x = 0.35 * sin(cycle * 4.5) * k
		arm_l.rotation.z -= 0.25 * k
		arm_l.rotation.x -= 0.2 * k
		torso.rotation.y += 0.12 * k
		rings += 2.5 * maxf(sin(cycle * 14.0), 0.0) * k
	if time > 0.0:
		var pull := windup_blend * (1.0 - ease01(attack_kick * 2.8))
		var drive := ease01(attack_kick * 1.5)
		var rebound := sin(PI * attack_kick)
		torso.rotation += Vector3(-0.15 * pull + 0.18 * drive, 0.42 * pull - 0.27 * drive, -0.08 * rebound)
		arm_l.rotation.x += 0.54 * pull - 0.46 * drive
		arm_l.rotation.z += 0.37 * pull
		arm_r.rotation.x += -1.09 * pull + 0.57 * drive
		_ram.rotation.x += 0.47 * pull + 1.57 * drive
		_ram.position = Vector3(0, -0.05 - 0.21 * drive, 0)
		rings += 3.2 * drive
		var pace := sin(gait_phase - 0.66) * stride_scale
		var sway := sin(time * 1.2) * still
		var roll := flourish()
		arm_l.rotation.z += 0.31 * roll
		arm_r.rotation.z -= 0.42 * roll
		torso.rotation.z -= 0.07 * pace
		_apron.rotation = Vector3(-0.13 * pace * pace - 0.21 * drive, 0, -0.06 * pace)
		_tags.rotation = Vector3(-0.19 * pace * pace - 0.23 * rebound, 0, 0.31 * pace + 0.11 * sway)
		_tow.rotation = Vector3(0.24 * move_blend + 0.36 * rebound, -0.29 * pull, -0.24 * pace - 0.25 * rebound)
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := cast_env()
		var lag := sin(TAU * (t - 0.12)) * ease01((t - 0.12) / 0.16) * w
		_tow.rotation += Vector3(0.46, 0.2, -0.31) * lag
		_tags.rotation += Vector3(-0.23 * sin(PI * t), 0, 0.55 * lag)
		_apron.rotation.x -= 0.24 * sin(PI * t)
		match cast_key:
			"Q":
				# Breaching Charge: drops a shoulder and drives the ram arm out
				# level, the ram slamming forward off the forearm; the free arm
				# pumps back.
				var go := ease01(t / 0.135)
				var punch := ease01((t - 0.06) / 0.13)
				torso.rotation.x += 0.4 * go * w
				torso.rotation.y -= 0.24 * go * w
				_brace(0.4 * go * w * idle_weight())
				_arm(arm_l, Vector3(-2.08, 0.18, -0.15), go * w)
				_arm(arm_r, Vector3(0.7, 0.0, -0.2), go * w)
				_ram.rotation.x = PI * 0.5 * go * w
				_ram.position = _ram.position.lerp(Vector3(0.0, -0.4 + 0.07 * lag, 0.0), punch * w)
				vent += 4.0 * w
				rings += 4.0 * punch * w
			"W":
				# Shockwave: pounds the ram straight down into the deck at his
				# feet, hunched over it, the vent blasting.
				var lift := ease01(t / 0.08)
				var pound := ease01((t - 0.08) / 0.11)
				_brace(0.38 * pound * w * idle_weight(), true)
				torso.rotation.x += (0.5 * pound - 0.15 * lift * (1.0 - pound)) * w
				_arm(arm_l, Vector3(lerpf(-2.57, -0.63 + 0.08 * lag, pound), 0.0, -0.1), lift * w)
				_arm(arm_r, Vector3(-0.36, 0.0, -1.12), lift * w)
				_ram.rotation.x = lerpf(0.0, PI * 0.5, pound) * w
				vent += 6.0 * pound * w
				rings += 3.0 * w
			"E":
				# Assault Plating: braces behind the ram held upright before his
				# chest like a bulkhead, right fist pressed to it, chest vent
				# blazing.
				var brace := ease01(t / 0.16)
				_brace(0.37 * brace * w * idle_weight())
				_arm(arm_l, Vector3(-1.25, 0.0, -0.55), brace * w)
				_arm(arm_r, Vector3(-1.2, 0.0, 0.6), brace * w)
				torso.rotation.x -= (0.1 + 0.11 * lag) * brace * w
				head.rotation.x += 0.15 * brace * w
				_ram.rotation.x = -0.35 * brace * w
				vent += 7.0 * brace * w
				rings += 2.0 * w
			"R":
				# Hull Breach: a coiled crouch, then he flies ram-first nearly
				# flat, legs trailing, the ram jack-hammering out and back as he
				# punches through, rings blazing.
				var coil := ease01(t / 0.05) * (1.0 - ease01((t - 0.05) / 0.05))
				var fly := ease01((t - 0.05) / 0.14)
				var hammer := (0.5 + 0.5 * cos((t - 0.19) * TAU * 4.0)) * fly
				_brace(0.32 * coil * w * idle_weight(), true)
				hips.position.y += 0.28 * fly * w
				_tow.rotation.x += 0.61 * fly * w
				torso.rotation.x += (1.04 * fly + 0.3 * coil) * w
				leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.99, fly * w)
				leg_r.rotation.x = lerpf(leg_r.rotation.x, 1.21, fly * w)
				_arm(arm_l, Vector3(-2.72, 0.0, -0.1), fly * w)
				_arm(arm_r, Vector3(0.9, 0.0, -0.3), fly * w)
				head.rotation.x -= 0.6 * fly * w
				_ram.rotation.x = PI * 0.5 * fly * w
				_ram.position = _ram.position.lerp(Vector3(0.0, -0.25 - 0.3 * hammer, 0.0), fly * w)
				vent += 8.0 * w
				rings += 6.0 * w
	# Hunched in, peering ahead: the ram comes up and the vent smoulders.
	var f := flourish()
	if f > 0.0:
		_ram.rotation.x -= 0.18 * f
		vent += 1.8 * f
	_vent_mat.emission_energy_multiplier = vent
	_ring_mat.emission_energy_multiplier = rings


func _brace(angle: float, wide := false) -> void:
	hips.position.y -= hip_height * (1.0 - cos(angle))
	if wide:
		leg_l.rotation.z += angle
		leg_r.rotation.z -= angle
	else:
		leg_l.rotation.x -= angle
		leg_r.rotation.x += angle


## Death: the ram arm drops dead, the ram slipping off the forearm, and its
## charge rings sputter out.
func _death_extra(d: float) -> void:
	var drop := ease01((d - 0.1) / 0.4)
	arm_l.rotation.x = lerpf(arm_l.rotation.x, 0.2, drop)
	var slump := ease01((d - 0.41) / 0.35)
	# The upper arm falls across the suit whichever side hits first.
	if death_side > 0:
		_arm(arm_l, Vector3(-1.12, 0, -0.63), slump)
	else:
		_arm(arm_r, Vector3(-1.12, 0, 0.63), slump)
	# Slip free of the hand as the suit falls sideways. Solve in model
	# space so the ram rests on its side whichever shoulder lands first.
	var release := ease01((d - 0.29) / 0.42)
	var bounce := sin(PI * clampf((d - 0.71) / 0.15, 0.0, 1.0))
	var grip := transform * hips.transform * torso.transform * arm_l.transform * hand_l.transform
	var floor_at := Vector3(-0.87 * death_side, 0.24 + 0.07 * bounce, 0.86)
	var centre := (grip * Vector3(0, -0.05, 0)).lerp(floor_at, release)
	var rest := Basis(Vector3.UP, 0.48 * death_side)
	# Interpolate the scaled model frame and the ground frame separately from rotation.
	var turn := grip.basis.get_rotation_quaternion().slerp(rest.get_rotation_quaternion(), release)
	var basis_at := Basis(turn.normalized()).scaled(grip.basis.get_scale().lerp(Vector3.ONE, release))
	_ram.transform = grip.affine_inverse() * Transform3D(basis_at, centre)
	_apron.rotation = Vector3(-0.36 * drop, 0, 0)
	_tags.rotation = Vector3(-0.19 * release, 0, -0.63 * release * death_side)
	_tow.rotation = Vector3(0.44 * drop, 0, -0.75 * release * death_side)
	_ring_mat.emission_energy_multiplier = 4.0 * float(fmod(d * 9.0, 1.0) < 0.3) * (1.0 - drop)
