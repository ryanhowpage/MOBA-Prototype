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
	acts_entrance = true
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


## Flip the driver end over end off the right palm, catch low and show it off.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var lift := ease01((t - 0.12) / 0.14)
	var flight := clampf((t - 0.24) / 0.36, 0.0, 1.0)
	var arc := 4.0 * flight * (1.0 - flight)
	var catch := sin(PI * ease01((t - 0.55) / 0.24))
	var proud := ease01((t - 0.65) / 0.28)
	var breath := sin(5.0 * (t - 0.88)) * proud
	torso.rotation.x += (0.18 * (1.0 - lift) + 0.21 * catch - 0.09 * proud) * w
	torso.rotation.y += (0.27 * lift - 0.53 * proud) * w
	head.rotation = head.rotation.lerp(Vector3(-0.51 * arc + 0.23 * catch - 0.08 * proud,
			-0.62 * lift + 0.83 * proud, -0.1 * proud), w)
	_arm(arm_l, Vector3(0.32 - 1.17 * proud, 0.0, 0.52 + 0.36 * arc - 0.94 * proud), w)
	_arm(arm_r, Vector3(-0.66 - 0.72 * lift + 0.43 * catch - 0.48 * proud,
			-0.37, -0.69 + 0.05 * breath), w)
	# Work in chest space so the spinning head clears his helmet.
	var wrist := arm_r.basis * hand_r.basis
	var shaft := Basis(Vector3.RIGHT, -0.36 - 2.44 * proud) * Basis(Vector3.BACK, -0.18)
	var turn := Basis(Vector3.RIGHT, TAU * flight)
	_driver.basis = _driver.basis.slerp(wrist.inverse() * turn * shaft, w)
	_driver.position = _driver.position.lerp(wrist.inverse() * Vector3(-0.12 * arc, 0.48 * arc, 0.0), w)
	_apron.rotation.x -= (0.14 * arc + 0.21 * catch) * w


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_r.rotation = Vector3(-2.3, 0, -0.25)
	_driver.rotation = Vector3(-1.48, 0.0, 0.0)
	_driver.position = Vector3(0, -0.08, 0)
	_apron.rotation = Vector3.ZERO
	_piston_mat.emission_energy_multiplier = 1.2 + windup_blend * 2.5
	if time == 0.0:
		return

	# A spent driver hangs longer after contact. Keep the hit on release.
	var spent := 0.0
	if not dying and act == "break" and act_t < 2.0:
		spent = ease01(act_t / 0.12) * (1.0 - ease01((act_t - 1.72) / 0.28))
	var swing := lerpf(attack_kick, attack_kick * (2.0 - attack_kick), spent)
	var hit := ease01(swing / 0.86)
	var load_arm := windup_blend * (1.0 - ease01(attack_kick / 0.38))
	var follow := sin(PI * ease01((0.91 - swing) / 0.62))
	var t := cast_t()
	var drive := ease01(t / 0.19) * cast_env()
	var calm := (1.0 - hit) * (1.0 - load_arm) * (1.0 - drive)
	# Only adjust the hat between swings. The free fist braces on the backswing.
	var tip := sin(PI * ease01(fmod(time, 5.5) / 1.6)) * idle_weight() * calm * (1.0 - ease01(death_t / 0.16))
	_arm(arm_l, Vector3(-2.7, 0.0, 0.1), tip)
	head.rotation.x -= 0.2 * tip
	_driver.rotation.x += 0.18 * pow(maxf(sin(time * 12.0), 0.0), 2.0) * tip
	arm_r.rotation.x += 0.1 * tip

	var pace := minf(stride_scale, 1.0)
	var roll := sin(gait_phase - 0.42) * pace
	var thump := sin(2.0 * gait_phase - 0.81) * pace
	var breath := sin(1.9 * time) * idle_weight()
	arm_r.rotation.x += (0.12 * roll - 0.035 * breath) * calm
	_driver.rotation.x += (0.09 * thump - 0.15 * roll + 0.05 * breath) * calm
	_driver.rotation.z = -0.09 * roll * calm
	torso.rotation.z -= 0.067 * roll
	arm_l.rotation.x -= 0.19 * step * calm

	# Cock the die above the shoulder. At contact the head is already out
	# in front. The shoulder rolls over it and then lifts the weight back.
	_arm(arm_r, Vector3(-2.91, 0.0, -0.47), load_arm)
	_arm(arm_l, Vector3(-1.12, 0.0, -0.33), load_arm)
	_driver.rotation.x -= 0.38 * load_arm
	torso.rotation.x -= 0.22 * load_arm
	torso.rotation.y -= 0.24 * load_arm
	# Plant the right boot under the advancing shoulder. The rear leg
	# swings back by the hip travel so its foot stays under the start.
	var plant := hit * (0.6 + 0.4 * swing) * (1.0 - move_blend) * (1.0 - cast_env())
	hips.position.z += 0.4 * plant
	hips.position.y -= 0.05 * plant
	leg_l.rotation.x += asin(0.4 * plant / hip_height)
	leg_r.rotation.x -= 0.045 * plant
	leg_r.position.y += 0.085 * sin(PI * plant)
	# Straighten the forearm and driver together through contact, only
	# letting the die drop once the swing has reached the target.
	_arm(arm_r, Vector3(-2.05 + 0.57 * follow, -0.28, -0.04), hit)
	_arm(arm_l, Vector3(0.72, 0.0, 0.54), hit)
	_driver.rotation.x = lerpf(_driver.rotation.x, -0.09 + 0.36 * follow, hit)
	torso.rotation.x += 0.53 * hit + 0.1 * follow
	torso.rotation.y += 0.31 * hit + 0.11 * follow
	head.rotation.y -= 0.46 * hit
	head.rotation.x -= 0.33 * hit
	_apron.rotation = Vector3(-0.18 * follow, 0.13 * load_arm - 0.17 * follow, 0.08 * hit)
	_apron.rotation.x -= pace * (0.13 + 0.085 * sin(2.0 * gait_phase - 1.13))
	_apron.rotation.z += 0.185 * sin(gait_phase - 0.81) * pace
	_apron.rotation.y -= 0.11 * roll
	var piston := 1.2 + windup_blend * 2.5
	piston += 2.0 * maxf(0.0, sin(TAU * 2.0 * flourish_t())) * flourish()
	var settle := sin(PI * ease01((t - 0.16) / 0.47))
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Bring the die down first, then bear down on the cycling piston.
			var pump := sin(TAU * (t - 0.19) * 5.0) * drive
			_arm(arm_r, Vector3(-0.61 + 0.052 * pump, 0.0, -0.31), drive)
			_arm(arm_l, Vector3(-0.93 + 0.13 * settle, 0.0, -0.92), drive)
			_driver.rotation.x = lerpf(_driver.rotation.x, 0.19, drive)
			_driver.position.y += 0.021 * pump
			hips.position.y -= (0.036 + 0.012 * pump) * drive * (1.0 - move_blend)
			torso.rotation.x += (0.29 + 0.12 * settle) * drive
			torso.rotation.y += 0.29 * drive
			head.rotation.x += 0.12 * drive
			_apron.rotation.x -= 0.17 * settle
			piston += 5.0 * drive + 2.0 * pump
		"W":
			# The left shoulder leads. Keep the heavy tool trailing outside the charge.
			torso.rotation.y -= (0.99 - 0.19 * settle) * drive
			torso.rotation.x += (0.39 - 0.13 * settle) * drive
			hips.position.y -= 0.055 * drive * (1.0 - move_blend)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.63, drive * (1.0 - move_blend))
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.48, drive * (1.0 - move_blend))
			_arm(arm_l, Vector3(-0.39, 0.0, -0.39), drive)
			_arm(arm_r, Vector3(-2.59, 0.0, -0.48), drive)
			_driver.rotation.x -= 0.43 * drive
			head.rotation.y += 0.62 * drive
			_apron.rotation.y += 0.32 * drive
			_apron.rotation.z -= 0.2 * settle
			piston += 1.5 * drive
		"E":
			# Punch the driver skyward, stagger the free fist by a beat.
			_arm(arm_r, Vector3(-2.97 + 0.18 * settle, 0.0, -0.26), drive)
			_driver.rotation.x = lerpf(_driver.rotation.x, -0.1 + 0.23 * settle, drive)
			_arm(arm_l, Vector3(0.57 - 1.42 * settle, 0.0, 0.45), drive)
			torso.rotation.x -= 0.16 * drive
			torso.rotation.z += 0.105 * drive
			head.rotation.x -= 0.29 * drive
			_apron.rotation.x -= 0.12 * settle
			piston += 4.0 * drive
		"R":
			# A short vault into the first strike, then diminishing hammer strokes.
			var lift := sin(PI * clampf(t / 0.2, 0.0, 1.0))
			var slam := ease01((t - 0.085) / 0.115) * cast_env()
			var pump := maxf(0.0, sin(TAU * (t - 0.2) * 4.6)) * slam * (1.0 - t)
			hips.position.y += 0.36 * lift - 0.054 * slam * (1.0 - move_blend)
			leg_l.rotation.x -= 0.61 * lift + 0.31 * slam
			leg_r.rotation.x += 0.29 * lift + 0.26 * slam
			_arm(arm_r, Vector3(-2.86, 0.0, -0.28), lift)
			_arm(arm_r, Vector3(-0.94 - 0.28 * pump, 0.0, 0.32), slam)
			_arm(arm_l, Vector3(-2.33, 0.0, -0.48), lift)
			_arm(arm_l, Vector3(-1.13 - 0.22 * pump, 0.0, -1.09), slam)
			_driver.rotation.x = lerpf(_driver.rotation.x, 0.40 + 0.12 * pump, slam)
			_driver.position.y -= 0.033 * pump
			torso.rotation.x += 0.53 * slam - 0.16 * lift - 0.13 * pump
			torso.rotation.y += 0.16 * slam
			_apron.rotation.x -= 0.23 * lift + 0.19 * settle
			piston += 3.0 * slam + 6.0 * pump
	if spent > 0.0:
		# The shoulders and back slump together. The heavy end dips last.
		var sag := spent * calm
		var drop := sag * (1.0 - ease01((act_t - 0.24) / 0.36))
		torso.rotation.x += 0.09 * sag + 0.33 * drop
		head.rotation.x += 0.22 * drop
		_arm(arm_l, Vector3(-0.36, 0.0, 0.24), sag)
		arm_r.rotation.x += 0.26 * sag + 0.54 * drop
		_driver.rotation.x += 0.41 * drop * ease01((act_t - 0.08) / 0.15)
		_apron.rotation.x -= 0.16 * drop
	if not dying and act == "nail" and cast_key == "W" and act_t < 0.3:
		# Come straight off the trailing shoulder and drive the die down.
		var blow := ease01(act_t / 0.095) * (1.0 - ease01((act_t - 0.14) / 0.16))
		var rebound := sin(PI * ease01((act_t - 0.095) / 0.13))
		torso.rotation = torso.rotation.lerp(Vector3(0.48 - 0.13 * rebound, 0.28, -0.11), blow)
		head.rotation = head.rotation.lerp(Vector3(-0.16, -0.25, 0), blow)
		_arm(arm_r, Vector3(-1.09 - 0.34 * rebound, -0.16, -0.1), blow)
		_arm(arm_l, Vector3(0.62, 0, 0.72), blow)
		_driver.rotation = _driver.rotation.lerp(Vector3(0.26 - 0.21 * rebound, 0, 0), blow)
		_apron.rotation.x -= 0.22 * blow
	_piston_mat.emission_energy_multiplier = piston


## Let the heavy end fall clear of the right arm before the chest hits the deck.
func _death_extra(d: float) -> void:
	var release := ease01((d - 0.12) / 0.5)
	var body := Transform3D(basis, Vector3(0.0, position.y, 0.0))
	var wrist := body * hips.transform * torso.transform * arm_r.transform * hand_r.transform
	var rest := Transform3D(Basis(Vector3.FORWARD, PI * 0.5) * Basis(Vector3.RIGHT, -0.76), Vector3(-0.67, 0.174, 0.6))
	var loose := (wrist * _driver.transform).interpolate_with(rest, release)
	loose.origin.x -= 0.18 * sin(PI * release)
	loose.origin.y += 0.08 * sin(PI * clampf((d - 0.62) / 0.14, 0.0, 1.0))
	_driver.transform = wrist.affine_inverse() * loose
	_apron.rotation = Vector3(-0.26 * sin(PI * ease01(d / 0.75)), 0.0, 0.0)
	_piston_mat.emission_energy_multiplier = 1.2 * (1.0 - release)
