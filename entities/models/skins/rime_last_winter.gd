extends "res://entities/models/rime.gd"
## Last Winter, a skin for Rime, in three forms: a sleeper in his pod, ice for
## armor, the winter dragon. Pivots of its own, for the animators (a form that
## has nothing on one leaves it empty):
## The pod's shell on his back (whole in form 1, burst in form 2) is part of
## _torso.
##   _clock       form 1 and 2: the alarm clock on his chest; shake it round Z
##   _wing_l, _wing_r   form 3: the dragon's wings, from the shoulder blades:
##                rotation.y folds them back, rotation.z lifts them
##   _tip_l, _tip_r     their outer halves, from the wrist
##   _jaw         form 3: the dragon's upper skull over the helmet, from the back
##                of the head; rotation.x opens it
##   _tail        form 3: the short tail of ice, from the hips
## For the recall: props["wings"], with props["wings/l"] and props["wings/r"].

var _clock: Node3D
var _wing_l: Node3D
var _wing_r: Node3D
var _tip_l: Node3D
var _tip_r: Node3D
var _jaw: Node3D
var _tail: Node3D


func _build() -> void:
	super()
	_clock = pivot(Vector3(0, 0.50, 0.26), torso)
	_wing_l = pivot(Vector3(0.13, 0.60, -0.26), torso)
	_wing_r = pivot(Vector3(-0.13, 0.60, -0.26), torso)
	_tip_l = pivot(Vector3(0.40, 0.44, -0.10), _wing_l)
	_tip_r = pivot(Vector3(-0.40, 0.44, -0.10), _wing_r)
	_jaw = pivot(Vector3(0, 0.06, -0.10), head)
	_tail = pivot(Vector3(0, 0.02, -0.20), torso)
	acts_recall = true
	stride = 0.53
	foot_lift = 0.062
	step_scale = 0.97
	motion_style({
		"breath_rate": 1.1, "breath": 0.86, "sway_rate": 0.75, "sway": 0.7,
		"fidget": "rock", "fidget_every": 8.6, "fidget_len": 2.0,
		"bounce": 0.38, "hip_roll": 0.57, "swagger": 0.65, "nod": 0.15, "tilt": 0.33,
		"atk_lean": 0.6, "atk_twist": 0.3, "atk_recoil": 0.4, "atk_follow": 2.5,
		"cast_snap": 2.65, "cast_accent": "dip", "cast_amp": 0.55,
	})


func _pose(delta: float) -> void:
	if time > 0.0:
		hips.scale = Vector3.ONE
		leg_l.scale = Vector3.ONE
		leg_r.scale = Vector3.ONE
		_lid.scale = Vector3.ONE
		_wing_l.scale = Vector3.ONE
		_wing_r.scale = Vector3.ONE
		_tail.scale = Vector3.ONE
		_jaw.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.06, -0.1))
		_clock.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0.26))
	super(delta)
	if time <= 0.0:
		return
	var t := time if not dying else 0.0
	var calm := (1.0 - attack_kick) * (1.0 - windup_blend) * (1.0 - cast_env()) if not dying else 0.0
	var walk := move_blend * calm
	var still := idle_weight() * calm
	var breath := sin(t * 1.3)
	var lag := gait_wave(-0.78)
	var spell := 0.35 * cast_env()
	var yawn := ease01(flourish() * 1.27) * calm * (1.0 - recall_w)
	var droop := ease01(fposmod(t, 3.3) / 2.57) - ease01((fposmod(t, 3.3) - 2.66) / 0.31)
	_clock.rotation.z = 0.13 * lag + 0.044 * breath
	if form == 1:
		torso.rotation.x += 0.16 * still + 0.21 * walk
		head.rotation.z += 0.24 * still * droop
		head.rotation.x += 0.51 * droop * still + 0.24 * walk
		_arm(arm_l, Vector3(-1.43, -0.78, 0.17), still)
		leg_l.rotation.x *= 1.0 - 0.34 * walk
		leg_r.rotation.x *= 1.0 - 0.34 * walk
	elif form == 2:
		torso.rotation.x += 0.11 * breath * still + 0.14 * walk
		arm_l.rotation.z += 0.13 * breath * still
		arm_r.rotation.z -= 0.13 * breath * still
		_lid.rotation.x += 0.16 * sin(t * 1.3 - 0.51) * still
		hips.position.y -= 0.045 * absf(lag)
	else:
		torso.rotation.z += 0.088 * lag
		leg_l.rotation.x *= 1.0 + 0.16 * walk
		leg_r.rotation.x *= 1.0 + 0.16 * walk
	_arm(arm_l, Vector3(-2.21, -0.69, 0.24), yawn)
	_arm(arm_r, Vector3(-0.48, 0.18, -0.93), yawn)
	head.rotation.x -= 0.83 * yawn
	torso.rotation.x -= 0.24 * yawn
	_wing_l.rotation = Vector3(0.13 * lag, 0.12 * breath + 0.67 * walk - spell, 0.12 * breath + 0.36 * yawn + 0.5 * spell)
	_wing_r.rotation = Vector3(-0.13 * lag, -_wing_l.rotation.y, -_wing_l.rotation.z)
	_tip_l.rotation = Vector3(0, 0.34 * walk, 0.18 * sin(t * 1.3 - 0.69) - 0.42 * walk + 0.4 * spell)
	_tip_r.rotation = -_tip_l.rotation
	_jaw.rotation = Vector3(-0.11 - 0.09 * breath - 0.54 * yawn - 0.25 * spell - 0.12 * attack_kick, 0.48 * sin(t * 0.92) * still, 0.14 * sin(t * 1.9) * still)
	_tail.rotation = Vector3(0.08 * lag, 0.14 * sin(t * 0.9) + 0.28 * lag, 0)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or dying:
		return
	var ice: Node3D = props["wings"]
	ice.visible = false
	props["wings/l"].position = Vector3(0.04, 0, -0.66)
	props["wings/r"].position = Vector3(-0.04, 0, -0.66)
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var look := sin(t * 4.8) * (1.0 - ease01((t - 0.87) / 0.44))
	var sit := ease01((t - 0.67) / 1.09)
	var cross := ease01((t - 1.23) / 0.96)
	var grow := ease01((t - 1.37) / 1.26)
	var shut := ease01((t - 2.54) / 1.34)
	var seal := ease01((shut - 0.58) / 0.39)
	var lift := ease01((1.5 - recall_left) / 1.5)
	var rock := sin(TAU * lift)
	var sleep := 0.023 * sin((t - 3.36) * 2.07) * shut
	hips.position = hips.position.lerp(Vector3(0, hip_height - 0.56 * sit + lift, 0.09 * sit), w)
	hips.rotation = hips.rotation.lerp(Vector3(0, 0.23 * look, 0), w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.49 * sit + 0.18 * cross, 0.29 * look, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.23 + 0.34 * cross, 0.91 * look, 0.24 * cross), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-1.33 * sit, 0, 0.12), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-1.24 * sit, 0, -0.12), w)
	_arm(arm_l, Vector3(-0.46 - 0.75 * cross, -1.28 * cross, 0.62 - 0.84 * cross), w)
	_arm(arm_r, Vector3(-0.68 - 0.74 * cross, 1.31 * cross, -0.63 + 0.71 * cross), w)
	_lid.scale = Vector3.ONE * (1.0 - 0.77 * cross * w)
	_wing_l.scale = Vector3.ONE * (1.0 - 0.98 * grow * w)
	_wing_r.scale = _wing_l.scale
	_tail.scale = _wing_l.scale
	hips.scale = Vector3.ONE * (1.0 - 0.995 * seal * w)
	if fx != null:
		fx.visible = seal * w < 0.48
	ice.visible = grow > 0.0
	ice.position = Vector3(0.19 * rock, 0.99 * lift + 0.095 * absf(rock), 0)
	ice.rotation = Vector3(0.09 * rock, 0.39 * lift, -0.19 * rock)
	ice.scale = Vector3.ONE * maxf(0.001, w * grow * (1.0 + sleep))
	var spread := 1.46 * (1.0 - shut)
	props["wings/l"].rotation = Vector3(-0.25 * (1.0 - grow), spread, 0)
	props["wings/r"].rotation = Vector3(-0.25 * (1.0 - grow), -spread, 0)


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var crack := ease01(d / 0.18)
	var shed := ease01((d - 0.08) / 0.35)
	var knees := ease01((d - 0.16) / 0.32)
	var fall := ease01((d - 0.43) / 0.31)
	var land := sin(PI * clampf((d - 0.74) / 0.11, 0.0, 1.0))
	var alarm := sin(PI * ease01((d - 0.72) / 0.11)) + sin(PI * ease01((d - 0.86) / 0.11))
	var ice: Node3D = props["wings"]
	ice.visible = d > 0.0 and shed < 1.0
	ice.transform = Transform3D.IDENTITY
	ice.scale = Vector3.ONE * maxf(0.001, 0.78 * ease01(d / 0.086) * (1.0 - shed))
	ice.position.y = 0.14 + 0.31 * sin(PI * shed)
	for side in 2:
		var wing: Node3D = props["wings/l"] if side == 0 else props["wings/r"]
		var s := 1.0 if side == 0 else -1.0
		wing.rotation = Vector3(0.75 * shed, s * (0.21 + 1.43 * crack), -s * 0.8 * shed)
		wing.position = Vector3(s * (0.04 + 0.92 * shed / maxf(0.08, 1.0 - shed)), 0, -0.66)
	hips.scale = Vector3.ONE * (1.0 - 0.29 * crack)
	hips.position = Vector3(0, hip_height * hips.scale.y - 0.36 * knees - 0.052 * fall + 0.032 * land, -0.24 * knees)
	hips.rotation = Vector3(0, 0, -0.11 * fall)
	leg_l.rotation = Vector3(1.28 * knees, 0, 0.14 * knees)
	leg_r.rotation = Vector3(1.29 * knees, 0, -0.15 * knees)
	torso.rotation = Vector3(0.22 * knees + 1.31 * fall - 0.1 * land, 0, 0)
	head.rotation = Vector3(0.21 * knees - 0.34 * fall, 0.57 * fall, 0)
	arm_l.rotation = Vector3(-0.91 * knees - 1.41 * fall, -0.43 * fall, 0.34)
	arm_r.rotation = Vector3(-0.76 * knees - 1.58 * fall, 0.51 * fall, -0.37)
	_lid.scale = Vector3.ONE * (1.0 - 0.72 * crack + 0.27 * alarm)
	_wing_l.scale = Vector3.ONE * (1.0 - 0.995 * shed)
	_wing_r.scale = _wing_l.scale
	_tail.scale = _wing_l.scale
	var chest := hips.transform * torso.transform
	var skull := chest * head.transform * _jaw.transform
	var tumble := ease01((d - 0.11) / 0.52)
	var drop := Vector3(-0.69, 0.092 + 0.49 * sin(PI * tumble), 0.22)
	_jaw.transform = (chest * head.transform).affine_inverse() * skull.interpolate_with(Transform3D(Basis.from_euler(Vector3(0.1, 0.88, -0.13)), drop), tumble)
	# Roll the clock out beside his shoulder, face up, for two last alarms.
	var clock := chest * _clock.transform
	var face := Transform3D(Basis.from_euler(Vector3(-1.16, 0, 0.47 * alarm)), Vector3(0.58, 0.092 + 0.095 * alarm, 0.52))
	_clock.transform = chest.affine_inverse() * clock.interpolate_with(face, fall)
	_clock.scale *= 1.0 + 0.63 * alarm
	if form == 3:
		# The dragon has no clock. Its shield carries a luminous eye instead.
		var shoulder := chest * arm_r.transform
		var shield := shoulder * _lid.transform
		var eye := Basis(Vector3.BACK, -1.56).scaled(Vector3.ONE * (0.39 + 0.24 * alarm))
		var beacon := Transform3D(eye, Vector3(0.57, 0.045 + 0.055 * alarm, 0.39))
		_lid.transform = shoulder.affine_inverse() * shield.interpolate_with(beacon, fall)


func on_revive() -> void:
	super()
	props["wings"].visible = false
	if fx != null:
		fx.visible = true
