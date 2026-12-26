extends "res://entities/models/bulkhead.gd"
## Bank Vault, a skin for Bulkhead: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).
## The round door hangs on the Voyager's own `_slats` (hinged on +X, with a
## dark empty safe behind it), the gold rides on `_sensor`, the ring of keys
## on `_tags`.

var _wheel: Node3D  ## The six-handled wheel on the door. Turns on rotation.z.
var _bolts: Node3D  ## The eight locking bars round the wheel: scale x and y to 0.8 to draw them in.
var _dials: Array[Node3D] = []  ## Combination dials beside the window, right and left. Turn on rotation.z.
var _gold: Array[Node3D] = []  ## Six gold bars, bottom row of three first, the top one last.
var _sacks: Array[Node3D] = []  ## Money sacks on the back, hung from their necks, right and left.


func _build() -> void:
	super()
	_wheel = pivot(Vector3(0, 0.285, 0.1), _slats)
	_bolts = pivot(Vector3(0, 0.285, 0.05), _slats)
	for s in [-1.0, 1.0]:
		_dials.append(pivot(Vector3(0.33 * s, 1.36, 0.25), _frame))
		_sacks.append(pivot(Vector3(0.29 * s, 0.63, -0.27), _frame))
	for row in [[-0.215, 0.06], [0.0, 0.06], [0.215, 0.06], [-0.108, 0.137], [0.108, 0.137], [0.0, 0.214]]:
		_gold.append(pivot(Vector3(row[0], row[1], -0.06), _sensor))
	motion_style({
		"breath_rate": 1.2, "breath": 0.0, "sway_rate": 0.5, "sway": 0.0,
		"fidget": "tilt", "fidget_every": 10.0, "fidget_len": 2.8,
		"bounce": 0.48, "hip_roll": 0.24, "swagger": 0.45, "nod": 0.26, "tilt": 0.43,
		"atk_lean": 0.8, "atk_follow": 2.2,
		"cast_snap": 1.8, "cast_accent": "brace", "cast_amp": 1.4,
	})
	acts_recall = true
	stride = 0.5
	step_scale = 1.42


# The tray is rigid. Give each ingot its own seat so nothing accumulates
# between footfalls or remains inside the vault after a cancelled recall.
const SEATS := [Vector2(-0.215, 0.06), Vector2(0, 0.06), Vector2(0.215, 0.06),
		Vector2(-0.108, 0.137), Vector2(0.108, 0.137), Vector2(0, 0.214)]


func _door(angle: float, w: float) -> void:
	var hinge := Vector3(0.42, 0, 0.1)
	var pivot_shift := hinge - Basis(Vector3.UP, angle) * hinge
	_slats.position = _slats.position.lerp(Vector3(0, 0.28, 0.205) + pivot_shift, w)
	_slats.rotation = _slats.rotation.lerp(Vector3(0, angle, 0), w)


func _lock_bars(open: float) -> void:
	var radius := 1.0 - 0.2 * open
	_bolts.scale = Vector3(radius, radius, 1)


func _notches(clock: float) -> float:
	return (floorf(clock) + ease01((fposmod(clock, 1.0) - 0.75) * 4.0)) * TAU / 12.0


func _pose(delta: float) -> void:
	if time > 0.0:
		for i in 2:
			_arms[i].scale = Vector3.ONE
			_arms[i].position.y = 0.85
			_legs[i].scale = Vector3.ONE
			_legs[i].position.x = (i * 2 - 1) * 0.28
			_legs[i].rotation = Vector3.ZERO
	super(delta)
	_slats.scale = Vector3.ONE
	if time <= 0.0:
		return
	var live := 0.0 if dying else 1.0
	var free := (1.0 - windup_blend) * (1.0 - attack_kick) * (1.0 - cast_env()) * live
	var quiet := idle_weight() * free
	var walk := move_blend * live
	var u := flourish_t()
	var inspect := ease01(flourish() * 2.4) * live
	var unlock := sin(PI * ease01(u)) * inspect
	var peek := ease01((u - 0.16) / 0.19) * (1.0 - ease01((u - 0.7) / 0.14)) * inspect
	var tally := sin(6.0 * PI * ease01((u - 0.32) / 0.4)) * peek
	var roll := cos(gait_phase) * walk
	var lag := gait_wave(-0.72) * live
	_frame.position.x += 0.041 * roll * free
	_frame.position.y -= 0.008 * sin(time * 1.8) * quiet
	_frame.rotation.z -= 0.053 * roll * free
	_frame.rotation.x += -0.07 * quiet + 0.23 * peek + 0.045 * tally
	_frame.rotation.y += 0.17 * peek - 0.065 * sin(time * 1.6) * quiet
	_sensor.rotation.y *= 1.0 - quiet
	_sensor.rotation.x = 0.19 * peek + 0.064 * tally
	_wheel.rotation.z = -2.84 * unlock
	_lock_bars(ease01(unlock * 1.72))
	if peek > 0.0:
		_door(0.73 * peek, 1.0)
	for i in 2:
		var side := float(2 * i - 1)
		_arms[i].rotation.z += side * (0.13 * free + 0.24 * peek)
		_arms[i].rotation.x -= 0.25 * quiet + 0.24 * peek + side * 0.11 * lag * free
		_dials[i].rotation.z = side * (_notches(time * 1.8 + i * 0.5) * live + 0.37 * tally)
		_sacks[i].rotation = Vector3(side * 0.35 * lag + 0.24 * attack_kick, 0, 0.21 * roll)
	for i in 6:
		var bar := _gold[i]
		var seat: Vector2 = SEATS[i]
		var hop := pow(absf(sin(gait_phase - 0.36 - i * 0.06)), 10.0) * walk
		var bump := (hop + attack_kick + cast_env()) * live
		bar.position = Vector3(seat.x + 0.012 * roll, seat.y + (0.005 + i * 0.005) * bump, -0.06)
		bar.rotation = Vector3(0.07 * bump, 0, 0.019 * i * roll)
		bar.scale = Vector3.ONE


func _recall_pose(w: float) -> void:
	if w <= 0.0:
		return
	var t := recall_t
	var phase := clampf((t - 0.77) / maxf(0.1, t + recall_left - 3.16), 0.0, 1.0)
	var swing := ease01((t - 0.18) / 0.64)
	var slam := ease01((2.36 - recall_left) / 0.36)
	var jolt := sin(PI * ease01((2.0 - recall_left) / 0.22))
	var lock := ease01((2.0 - recall_left) / 0.57)
	var lift := ease01((1.35 - recall_left) / 1.35)
	var lower := ease01((phase - 0.29) / 0.38)
	var sway := sin(PI * lift)
	_frame.position = _frame.position.lerp(Vector3(0.1 * sway, 0.5 - 0.45 * lower + 0.89 * lift, -0.048 * jolt), w)
	_frame.rotation = _frame.rotation.lerp(Vector3(-0.064 * jolt, -0.19 * swing + 0.59 * lift, 0.095 * sway), w)
	_sensor.rotation = _sensor.rotation.lerp(Vector3.ZERO, w)
	_door(1.67 * swing * (1.0 - slam) + 0.055 * jolt, w)
	_wheel.rotation.z = lerpf(_wheel.rotation.z, -PI * ease01(t / 0.32) + TAU * 1.5 * lock, w)
	_lock_bars(ease01(t / 0.23) * (1.0 - lock) * w)
	for i in 2:
		var side := float(i * 2 - 1)
		var arm := _arms[i]
		var leg := _legs[i]
		var draw := ease01((phase - 0.15 * i) / 0.21)
		var tuck := ease01((phase - 0.31 - 0.13 * i) / 0.21)
		arm.position = arm.position.lerp(Vector3(side * 0.52 * (1.0 - draw), 0.85 - 0.25 * draw, 0.05 + 0.35 * sin(PI * draw)), w)
		arm.rotation = arm.rotation.lerp(Vector3(-1.02 * sin(PI * draw), 0, side * 0.21 * swing), w)
		arm.scale = Vector3.ONE * (1.0 - 0.999 * draw * w)
		leg.position = leg.position.lerp(Vector3(0.28 * side * (1.0 - tuck), 0.5 + 0.18 * tuck, 0.15 * sin(PI * tuck)), w)
		leg.rotation = leg.rotation.lerp(Vector3(-0.68 * sin(PI * tuck), 0, 0), w)
		leg.scale = Vector3.ONE * (1.0 - 0.999 * tuck * w)
		_dials[i].rotation.z += side * TAU * 2.0 * lock * w
		_sacks[i].rotation.x += w * (0.28 * jolt - 0.3 * sway)
	for i in 6:
		var bar := _gold[i]
		var drop := ease01((phase - 0.62 - 0.045 * (5 - i)) / 0.155)
		var arc := sin(PI * drop)
		var seat: Vector2 = SEATS[i]
		bar.position = bar.position.lerp(Vector3(seat.x * (1.0 - drop), seat.y - (0.94 + seat.y) * drop * drop, -0.06 + 0.58 * arc), w)
		bar.rotation.x += w * PI * drop
		bar.scale = Vector3.ONE * (1.0 - 0.999 * ease01((drop - 0.76) / 0.24) * w)


func _death_extra(d: float) -> void:
	# Keep the hinge up and tip onto the opposite side. The last ingot
	# lands independently before the safe falls, and stays where it slid.
	var spin := ease01(d / 0.49)
	var open := ease01((d - 0.12) / 0.29)
	var lean := ease01((d - 0.39) / 0.3)
	var fall := ease01((d - 0.61) / 0.27)
	var bounce := sin(PI * ease01((d - 0.88) / 0.1))
	var angle := 0.27 * lean + (PI / 2 - 0.27) * fall - 0.055 * bounce
	scale = Vector3.ONE
	rotation = Vector3(0, 0, angle)
	position = Vector3(-0.15 * fall, 0.67 * sin(angle), 0)
	_frame.position = Vector3(0, 0.5, 0)
	_frame.rotation = Vector3.ZERO
	_sensor.rotation = Vector3.ZERO
	_tags.rotation = Vector3(-0.52 * open, 0, -angle)
	_strips_f.rotation = Vector3.ZERO
	_strips_b.rotation = Vector3.ZERO
	_wheel.rotation.z = 4.7 * ease01(d / 0.18)
	_lock_bars(open)
	_door(1.72 * open, 1.0)
	for i in 2:
		var side := float(i * 2 - 1)
		_dials[i].rotation.z = side * TAU * (2.0 + i) * spin
		_arms[i].rotation = Vector3(-0.46 * open, 0, side * 0.14 * lean)
		_sacks[i].rotation = Vector3(0.4 * open, 0, -0.41 * fall)
	var bar := _gold[5]
	var release := ease01((d - 0.21) / 0.14)
	var slide := ease01((d - 0.35) / 0.29)
	var tray := transform * _frame.transform * _sensor.transform
	var at := tray * bar.transform
	at.origin = at.origin.lerp(Vector3(0, 1.01, 0.16), release)
	at.origin += Vector3(0.28 * slide, -0.965 * slide * slide, 0.82 * slide)
	at.basis = Basis(Vector3.UP, 0.67 * slide)
	bar.transform = tray.affine_inverse() * at
