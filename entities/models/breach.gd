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
		"cast_snap": 1.8, "cast_accent": "twist", "cast_amp": 1.3,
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
	var still := idle_weight() * (1.0 - minf(cast_pulse * 3.0, 1.0))
	var cycle := fmod(time, 5.0)
	if cycle < 1.4:
		var k := sin(PI * cycle / 1.4) * still
		_ram.rotation.x = 0.35 * sin(cycle * 4.5) * k
		arm_l.rotation.z -= 0.25 * k
		arm_l.rotation.x -= 0.2 * k
		torso.rotation.y += 0.12 * k
		rings += 2.5 * maxf(sin(cycle * 14.0), 0.0) * k
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := cast_env()
		match cast_key:
			"Q":
				# Breaching Charge: drops a shoulder and drives the ram arm out
				# level, the ram slamming forward off the forearm; the free arm
				# pumps back.
				var go := ease01(t / 0.07)
				var punch := ease01((t - 0.03) / 0.06)
				torso.rotation.x += 0.4 * go * w
				torso.rotation.y += 0.3 * go * w
				hips.position.y -= (0.05 * go * w) * (1.0 - move_blend)
				leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.7, go * w)
				leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.55, go * w)
				_arm(arm_l, Vector3(-1.57, 0.0, -0.15), go * w)
				_arm(arm_r, Vector3(0.7, 0.0, -0.2), go * w)
				_ram.rotation.x = PI * 0.5 * go * w
				_ram.position = _ram.position.lerp(Vector3(0.0, -0.4, 0.0), punch * w)
				vent += 4.0 * w
				rings += 4.0 * punch * w
			"W":
				# Shockwave: pounds the ram straight down into the deck at his
				# feet, hunched over it, the vent blasting.
				var lift := ease01(t / 0.05)
				var pound := ease01((t - 0.05) / 0.06)
				hips.position.y -= (0.05 * pound * w) * (1.0 - move_blend)
				torso.rotation.x += (0.5 * pound - 0.15 * lift * (1.0 - pound)) * w
				leg_l.rotation.z = 0.15 * pound * w
				leg_r.rotation.z = -0.15 * pound * w
				_arm(arm_l, Vector3(lerpf(-2.2, -0.45, pound), 0.0, -0.1), lift * w)
				_arm(arm_r, Vector3(-0.3, 0.0, -0.6), lift * w)
				_ram.rotation.x = lerpf(0.0, PI * 0.5, pound) * w
				vent += 6.0 * pound * w
				rings += 3.0 * w
			"E":
				# Assault Plating: braces behind the ram held upright before his
				# chest like a bulkhead, right fist pressed to it, chest vent
				# blazing.
				var brace := ease01(t / 0.08)
				hips.position.y -= (0.05 * brace * w) * (1.0 - move_blend)
				leg_l.rotation.x -= 0.25 * brace * w
				leg_r.rotation.x += 0.2 * brace * w
				_arm(arm_l, Vector3(-1.25, 0.0, -0.55), brace * w)
				_arm(arm_r, Vector3(-1.2, 0.0, 0.6), brace * w)
				torso.rotation.x -= 0.1 * brace * w
				head.rotation.x += 0.15 * brace * w
				_ram.rotation.x = -0.35 * brace * w
				vent += 7.0 * brace * w
				rings += 2.0 * w
			"R":
				# Hull Breach: a coiled crouch, then he flies ram-first nearly
				# flat, legs trailing, the ram jack-hammering out and back as he
				# punches through, rings blazing.
				var coil := ease01(t / 0.05) * (1.0 - ease01((t - 0.05) / 0.05))
				var fly := ease01((t - 0.05) / 0.08)
				var hammer := maxf(sin(time * 28.0), 0.0) * fly
				hips.position.y += (0.22 * fly - 0.05 * coil * (1.0 - move_blend)) * w
				torso.rotation.x += (0.85 * fly + 0.3 * coil) * w
				leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.55, fly * w)
				leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.75, fly * w)
				_arm(arm_l, Vector3(-2.3, 0.0, -0.1), fly * w)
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


## Death: the ram arm drops dead, the ram slipping off the forearm, and its
## charge rings sputter out.
func _death_extra(d: float) -> void:
	var drop := ease01((d - 0.1) / 0.4)
	arm_l.rotation.x = lerpf(arm_l.rotation.x, 0.2, drop)
	_ram.position = Vector3(0.0, -0.05 + 0.05 * drop, 0.0)
	_ram.rotation = Vector3(0.4 * drop, 0.0, 0.0)
	_ring_mat.emission_energy_multiplier = 4.0 * float(fmod(d * 9.0, 1.0) < 0.3) * (1.0 - drop)
