extends "res://entities/models/drogue.gd"
## Owl Strike, a skin for Drogue: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## The wings at the shoulder blades, half open at rest. rotation.y folds one
## back (left: positive, right: negative), rotation.z lifts it (left: positive).
var _wing_l: Node3D
var _wing_r: Node3D
## Their outer halves with the long feathers, at the wrist: the same turns.
## Folding one back and down closes the fan.
var _tip_l: Node3D
var _tip_r: Node3D
var _fan: Node3D  ## The tail feathers. rotation.x lifts them (positive).
## The three claws of the striking talon on _piton, hinged at the knuckle.
## rotation.x opens them (_claws[0] and [1] positive, [2], the thumb, negative).
var _claws: Array[Node3D] = []


func _build() -> void:
	super()
	_wing_l = pivot(Vector3(0.1, 0.62, -0.15), torso)
	_wing_r = pivot(Vector3(-0.1, 0.62, -0.15), torso)
	_tip_l = pivot(Vector3(0.36, 0.17, -0.02), _wing_l)
	_tip_r = pivot(Vector3(-0.36, 0.17, -0.02), _wing_r)
	_fan = pivot(Vector3(0, 0.02, -0.12), hips)
	for i in 3:
		_claws.append(pivot(Vector3(-0.09 + [0.026, -0.026, 0.0][i], -0.15, [0.03, 0.03, -0.034][i]), _piton))
	acts_recall = true
	step_scale = 1.18
	foot_lift = 0.08
	motion_style({
		"breath_rate": 1.25, "breath": 0.0, "sway_rate": 0.75, "sway": 0.0,
		"fidget": "tilt", "fidget_every": 7.6, "fidget_len": 1.5,
		"bounce": 0.0, "hip_roll": 0.0, "swagger": 1.0, "nod": 0.0, "crouch": 0.0,
		"atk_lean": 0.8, "atk_twist": 0.35, "atk_follow": 5.6,
		"cast_snap": 3.0, "cast_accent": "hop", "cast_amp": 1.2,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var run := minf(stride_scale, 1.0)
	var land := 1.0 - ease01(absf(_chute_t - 0.35) / 0.55) if _chute_t < 1.2 else 0.0
	var strike := maxf(windup_blend, attack_kick)
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var quiet := 1.0 - ease01(3.0 * maxf(maxf(strike, cast), land))
	var perch := (1.0 - run) * quiet
	var tilt := ease01(flourish() * 1.28)
	# The talons keep Drogue's long planted stride. Absorb its vertical
	# travel in the spine and neck, leaving the eyes on the same horizon.
	_plant(quiet)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, quiet)
	var lean_in := 0.41 - 0.18 * run
	var level := hip_height - 0.10 - hips.position.y
	torso.position.y = level * 0.57 * quiet
	torso.rotation = torso.rotation.lerp(Vector3(lean_in, -0.095 * gait_wave(), 0), quiet)
	head.position.y = 0.77475 + (0.43 * level - 0.055 * (1.0 - run) + 0.085 * tilt) * quiet
	var watch := 2.08 * tanh(2.6 * sin(time * 1.27 - 0.86)) * perch * (1.0 - tilt)
	var gaze := Basis(Vector3.UP, watch) * Basis(Vector3.BACK, 2.32 * tilt)
	var neck := torso.quaternion.inverse() * gaze.get_rotation_quaternion()
	head.quaternion = head.quaternion.slerp(neck, quiet).normalized()
	_arm(arm_l, Vector3(-0.52 - 0.27 * gait_wave(), 0, 0.12), quiet)
	_arm(arm_r, Vector3(-0.52 + 0.27 * gait_wave(), 0, -0.12), quiet)
	var fold := 1.07 - 0.56 * run - 0.66 * cast - 0.85 * land - 0.28 * strike
	var lift := -0.51 + 0.49 * run + 0.13 * gait_wave(-0.55) + 0.54 * cast + 0.76 * land
	_wings(fold, lift, -0.68 * fold + 0.15 * gait_wave(-1.05), 1.0)
	_fan.rotation = Vector3(0.08 + 0.38 * run + 0.49 * land, 0, 0.13 * gait_wave())
	for i in 3:
		_claws[i].rotation.x = (0.55 * windup_blend - 0.25 * attack_kick + 0.22 * cast) * (1.0 if i < 2 else -1.0)


func _wings(fold: float, lift: float, wrist: float, w: float) -> void:
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var wing := _wing_l if i == 0 else _wing_r
		var tip := _tip_l if i == 0 else _tip_r
		wing.rotation = wing.rotation.lerp(Vector3(0, fold * side, lift * side), w)
		tip.rotation = tip.rotation.lerp(Vector3(0, 0.56 * fold * side, wrist * side), w)


func _recall_pose(w: float) -> void:
	torso.scale = Vector3.ONE
	hips.scale = Vector3.ONE
	if time <= 0.0 or w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var sink := smoothstep(0.0, 0.62, t)
	var turn := smoothstep(0.18, 2.76, t)
	var spread := smoothstep(2.43, 3.69, t)
	var flight := clampf((1.3 - left) / 1.3, 0.0, 1.0)
	var hold := sin(3.2 * t) * spread * (1.0 - smoothstep(0.0, 0.12, flight))
	var lift := smoothstep(0.04, 0.41, flight) * 0.35 + 0.82 * pow(flight, 2.7)
	# The beam takes the wings first, then the trailing feet.
	torso.scale = Vector3.ONE * (1.0 - 0.26 * w * smoothstep(0.79, 0.97, flight))
	hips.scale = Vector3.ONE * (1.0 - 0.999 * w * smoothstep(0.82, 0.98, flight))
	var beat := sin(TAU * 2.0 * flight)
	var wrist := sin(TAU * 2.0 * maxf(0.0, flight - 0.055))
	var tuck := smoothstep(0.13, 0.52, flight)
	var crouch := 0.36 + 0.18 * sink
	hips.position = hips.position.lerp(Vector3(0, hip_height * cos(crouch) + lift, 0), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	torso.position.y = lerpf(torso.position.y, -0.05 * sink * (1.0 - tuck), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.32 + 0.13 * sink - 0.59 * tuck, 0, 0), w)
	head.position.y = lerpf(head.position.y, 0.775 - 0.095 * sink + 0.12 * spread, w)
	# A full revolution while channeling, the shortest way home if broken.
	var aim := Quaternion(Vector3.UP, TAU * turn)
	head.quaternion = head.quaternion.slerp(torso.quaternion.inverse() * aim, w).normalized()
	_arm(arm_l, Vector3(-0.42 + 0.73 * tuck, 0, 0.14 + 0.25 * spread), w)
	_arm(arm_r, Vector3(-0.42 + 0.73 * tuck, 0, -0.14 - 0.25 * spread), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.52 * tuck, 0, crouch * (1.0 - tuck)), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.32 * tuck, 0, -crouch * (1.0 - tuck)), w)
	_wings(1.07 * (1.0 - spread), -0.51 + 0.64 * spread + 0.052 * hold + 0.92 * beat,
			-0.73 + 0.65 * spread - 0.076 * hold + 0.58 * wrist, w)
	_fan.rotation.x = lerpf(_fan.rotation.x, 0.15 + 0.36 * spread + 0.23 * wrist, w)


func _death_extra(d: float) -> void:
	# Fold in midair, drop onto the left side and let the high wing
	# sweep over the chest. Keep the model root level for the loose quill.
	position.y = 0.0
	rotation = Vector3.ZERO
	var tuck := smoothstep(0.0, 0.22, d)
	var drop := pow(clampf((d - 0.21) / 0.33, 0.0, 1.0), 2.0)
	var side := smoothstep(0.19, 0.53, d)
	var settle := smoothstep(0.54, 0.75, d)
	var bounce := sin(PI * clampf((d - 0.54) / 0.13, 0.0, 1.0))
	hips.position = Vector3(-0.37 * side, lerpf(0.9 + 0.41 * tuck, 0.19, drop) + 0.075 * bounce, 0)
	hips.rotation = Vector3(0, 0, -PI * 0.5 * side)
	torso.position.y = 0.0
	torso.rotation = Vector3(0.41 + 0.46 * tuck - 0.49 * settle, 0, 0)
	head.position.y = 0.775 - 0.085 * tuck
	head.rotation = Vector3(-0.31 + 0.51 * tuck, -0.49 * side, 0)
	leg_l.rotation = Vector3(-0.93 * tuck + 0.48 * settle, 0, 0.24 * (1.0 - side))
	leg_r.rotation = Vector3(-1.22 * tuck + 0.58 * settle, 0, -0.24 * (1.0 - side))
	arm_l.rotation = Vector3(-0.51 - 0.41 * tuck, 0, -0.14 * side)
	arm_r.rotation = Vector3(-0.46 - 0.66 * tuck, 0, 0.26 * side)
	_wings(1.07 + 0.33 * tuck, -0.51 - 0.33 * tuck, -0.72, 1.0)
	_wing_r.rotation = _wing_r.rotation.lerp(Vector3(0.0, 1.19, 0.82), settle)
	_tip_r.rotation = _tip_r.rotation.lerp(Vector3(0, 0.79, 0.73), settle)
	_fan.rotation = Vector3(0.17 * tuck, 0, 0)
	_chute_open.visible = false
	var feather: Node3D = props["feather"]
	var drift := clampf((d - 0.24) / 0.74, 0.0, 1.0)
	var rock := sin(3.5 * PI * drift) * (1.0 - drift)
	feather.visible = d > 0.19
	feather.scale = Vector3.ONE * maxf(0.001, smoothstep(0.19, 0.29, d))
	feather.position = Vector3(0.11 + 0.62 * rock, lerpf(2.13, 0.49, drift) + 0.06 * rock, -0.12 + 0.38 * drift)
	feather.rotation = Vector3(0.36 * rock, 0.81 + 1.43 * rock, 0.94 * rock)


func on_revive() -> void:
	super()
	hips.scale = Vector3.ONE
	torso.scale = Vector3.ONE
	var feather: Node3D = props["feather"]
	feather.visible = false
	feather.transform = Transform3D.IDENTITY
