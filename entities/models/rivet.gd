extends ChampionModel
## Rivet, Fighter: a broad, top-heavy dockworker with forearms bigger than the
## head, a battered hard hat with one lamp, a work apron past the knees, and a
## rivet driver slung over the right shoulder with a rust-orange piston light.
## The driver swings down over the shoulder on an attack. Idle: he bounces
## the driver on his shoulder and pushes his hard hat back. Each spell has its
## own hand-made pose, all built round the driver: planted head-down and
## revved (Q Rivet Slam); a side-on shoulder check with the driver still slung
## (W Shoulder Check); shoved straight up overhead, free fist pumped (E
## Overtime); and a leap that drives it into the deck to hammer (R Pneumatic
## Driver). On death the driver slips from his hand.

var _driver: Node3D
## The apron skirt hangs from this: turn it to swing it. The legs push it on
## their own.
var _apron: Node3D
var _piston_mat: StandardMaterial3D


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "forward"
	humanoid({"hip": 0.85, "hip_w": 0.15, "leg_w": 0.17, "torso_w": 0.62, "torso_h": 0.58, "torso_d": 0.36, "head_r": 0.14, "arm_w": 0.16, "arm_len": 0.56})
	livery(["shoulders", "shins"])
	stride = 0.45
	# Motion: a big, slow dockworker's breath and a swaggering, rolling walk,
	# head nodding with each step; now and then he nods to himself and the
	# driver's piston light pulses. Swings lean in and follow through long;
	# every spell he throws his weight into.
	motion_style({
		"breath_rate": 1.9, "breath": 1.4, "sway_rate": 0.9, "sway": 1.4,
		"fidget": "nod", "fidget_every": 6.5, "fidget_len": 1.6, "bounce": 0.5,
		"hip_roll": 0.6, "swagger": 1.5, "nod": 0.4, "tilt": 0.3, "atk_lean": 0.8,
		"atk_twist": 0.5, "atk_follow": 3.2, "cast_snap": 2.1, "cast_accent": "lean",
		"cast_amp": 1.1,
	})
	head.position += Vector3(0, -0.03, 0.04)
	# Big forearms.
	for hand in [hand_l, hand_r]:
		part(box(0.24, 0.32, 0.24), mat_hull, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE, hand)
		part(box(0.18, 0.14, 0.18), mat_trim, Vector3(0, -0.1, 0), Vector3.ZERO, Vector3.ONE, hand)
	# Hard hat with a lamp.
	part(sphere(0.17, 10), mat_trim, Vector3(0, 0.06, 0), Vector3.ZERO, Vector3(1, 0.6, 1.05), head)
	part(cyl(0.2, 0.2, 0.025, 12), mat_trim, Vector3(0, 0.04, 0.02), Vector3.ZERO, Vector3.ONE, head)
	part(cyl(0.04, 0.04, 0.04, 8), mat_core, Vector3(0, 0.1, 0.16), Vector3(90, 0, 0), Vector3.ONE, head)
	# Work apron.
	part(box(0.46, 0.8, 0.03), mat_trim, Vector3(0, 0.0, 0.2), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.63, 0.05, 0.37), mat_team, Vector3(0, 0.48, 0), Vector3.ZERO, Vector3.ONE, torso)
	_apron = pivot(Vector3(0, 0.15, 0.2), hips)
	# The rivet driver.
	_driver = pivot(Vector3(0, -0.08, 0), hand_r)
	part(cyl(0.04, 0.04, 0.9, 8), mat_trim, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3.ONE, _driver)
	part(box(0.3, 0.26, 0.3), mat_hull, Vector3(0, -0.5, 0), Vector3.ZERO, Vector3.ONE, _driver)
	_piston_mat = DarkRelay.glow_mat(tint, 1.4)
	part(cyl(0.06, 0.06, 0.32, 8), _piston_mat, Vector3(0, -0.5, 0), Vector3(90, 0, 0), Vector3(1, 1.2, 1), _driver)


func _pose(_delta: float) -> void:
	pose_humanoid()
	# Driver head rests behind the right shoulder; it swings down on an attack.
	var strike := attack_kick * 2.4 - windup_blend * 0.4
	arm_r.rotation = Vector3(-2.3 + strike, 0, -0.25)
	_driver.rotation = Vector3(-1.48, 0.0, 0.0)
	_driver.position = Vector3(0, -0.08, 0)
	torso.rotation.x += attack_kick * 0.12
	var piston := 1.2 + windup_blend * 2.5
	# The piston light pulses with each nod of his idle flourish.
	piston += 2.0 * maxf(0.0, sin(TAU * 2.0 * flourish_t())) * flourish()
	# Idle: every 5.5 s he bounces the driver on his shoulder and pushes the
	# hard hat back with his free hand.
	var still := idle_weight() * (1.0 - minf(cast_pulse * 3.0, 1.0))
	var cycle := fmod(time, 5.5)
	if cycle < 1.6:
		var k := sin(PI * cycle / 1.6) * still
		_driver.rotation.x += 0.18 * maxf(sin(cycle * 12.0), 0.0) * k
		arm_r.rotation.x += 0.1 * maxf(sin(cycle * 12.0), 0.0) * k
		_arm(arm_l, Vector3(-2.7, 0.0, 0.1), k)
		head.rotation.x -= 0.2 * k
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := cast_env()
		match cast_key:
			"Q":
				# Rivet Slam: plants the driver head-down beside him, free hand
				# clamped on top, and revs it; the whole body judders with it.
				var plant := ease01(t / 0.08)
				var judder := sin(time * 60.0) * 0.025 * plant
				_arm(arm_r, Vector3(-0.35, 0.0, -0.35), plant * w)
				_driver.rotation.x = lerpf(_driver.rotation.x, 0.2, plant * w)
				_arm(arm_l, Vector3(-0.9 + judder, 0.0, -0.55), plant * w)
				hips.position.y -= ((0.05 * plant + judder) * w) * (1.0 - move_blend)
				torso.rotation.x += (0.3 + judder) * plant * w
				torso.rotation.y += 0.25 * plant * w
				piston += (5.0 + 3.0 * float(fmod(time * 12.0, 1.0) < 0.5)) * plant * w
			"W":
				# Shoulder Check: turns side-on and drives the left shoulder in,
				# low and leaning, the driver still slung on the right.
				var go := ease01(t / 0.07)
				torso.rotation.y -= 0.85 * go * w
				torso.rotation.x += 0.3 * go * w
				hips.position.y -= (0.05 * go * w) * (1.0 - move_blend)
				leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.7, go * w)
				leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.55, go * w)
				_arm(arm_l, Vector3(-0.35, 0.0, -0.25), go * w)
				head.rotation.y += 0.5 * go * w
				piston += 1.5 * w
			"E":
				# Overtime: shoves the driver straight up overhead one-handed
				# and pumps the free fist down, chin up, clocking in.
				var up := ease01(t / 0.08)
				_arm(arm_r, Vector3(-3.05, 0.0, -0.1), up * w)
				_driver.rotation.x = lerpf(_driver.rotation.x, 0.0, up * w)
				_arm(arm_l, Vector3(0.55, 0.0, 0.2), up * w)
				torso.rotation.x -= 0.15 * up * w
				head.rotation.x -= 0.35 * up * w
				hips.position.y += 0.03 * up * w
				piston += 4.0 * up * w
			"R":
				# Pneumatic Driver: a crouch, a leap with the driver hoisted
				# overhead in both hands, then he drives it down into the deck
				# on landing and it hammers, shaking him with every stroke.
				var crouch := ease01(t / 0.04) * (1.0 - ease01((t - 0.04) / 0.04))
				var air := sin(PI * clampf((t - 0.05) / 0.4, 0.0, 1.0))
				var drive := ease01((t - 0.4) / 0.07)
				var pump := maxf(sin(time * 34.0), 0.0) * drive
				hips.position.y += (0.55 * air - (0.05 * crouch + 0.05 * drive) * (1.0 - move_blend)) * w
				leg_l.rotation.x -= 0.6 * air * w
				leg_r.rotation.x -= 0.3 * air * w
				leg_l.rotation.x -= 0.3 * drive * w
				leg_r.rotation.x += 0.3 * drive * w
				torso.rotation.x += (0.5 * drive - 0.15 * air + 0.3 * crouch + 0.03 * pump) * w
				var x := lerpf(-2.9, -0.75, drive)
				_arm(arm_r, Vector3(x, 0.0, -0.15), w)
				_arm(arm_l, Vector3(x, 0.0, -0.4), w)
				_driver.rotation.x = lerpf(_driver.rotation.x, lerpf(-1.3, 0.0, drive), w)
				_driver.position.y -= 0.03 * pump * w
				piston += (3.0 + 6.0 * pump) * w
	_piston_mat.emission_energy_multiplier = piston


## Death: the driver rolls loose in his slack grip and its piston light dies.
func _death_extra(d: float) -> void:
	var fall := ease01((d - 0.05) / 0.35)
	_driver.rotation = Vector3(-1.48, 0.0, 2.6 * fall)
	_driver.position = Vector3(0.0, -0.08, 0.0)
	_piston_mat.emission_energy_multiplier = 1.2 * (1.0 - fall)
