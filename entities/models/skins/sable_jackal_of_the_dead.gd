extends "res://entities/models/sable.gd"
## Jackal Of The Dead, a skin for Sable: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _mask: Node3D  ## The whole jackal mask.
var _apron: Node3D  ## The linen front panel.


func _build() -> void:
	super()
	_mask = pivot(Vector3(0, 0.04, 0), head)
	_apron = pivot(Vector3(0, 0.02, 0.2), hips)
	acts_recall = true
	stride = 0.69
	foot_lift = 0.085
	arm_swing = 0.21
	lean = 0.045
	motion_style({
		"breath_rate": 1.75, "breath": 0.4, "sway_rate": 0.8, "sway": 0.25,
		"fidget": "tilt", "fidget_every": 6.0, "fidget_len": 1.6,
		"bounce": 0.0, "hip_roll": 0.08, "swagger": 0.52, "nod": 0.0, "crouch": 0.0,
		"atk_lean": 0.8, "atk_twist": 0.7, "atk_follow": 6.2,
		"cast_snap": 3.6, "cast_accent": "snap",
	})


func _pose(delta: float) -> void:
	super(delta)
	if _apron == null or time <= 0.0:
		return
	hand_l.rotation = Vector3.ZERO
	hand_r.rotation = Vector3.ZERO
	if not dying:
		hips.scale = Vector3.ONE
	var walk := minf(stride_scale, 1.0)
	var quiet := (1.0 - cast_env()) * (1.0 - ease01(maxf(windup_blend, attack_kick) * 1.7))
	quiet *= 1.0 - _stun_blend
	var still := quiet * (1.0 - walk)
	var judge := flourish() if not dying else 0.0
	var breath := sin(time * 1.75) if not dying else 0.0
	# Keep the measured foot travel. Take the rise of each step in the
	# waist so the eyes track a level line across the room.
	torso.position.y = (hip_height - hips.position.y - 0.078 * walk) * walk * quiet
	hips.position.x += 0.032 * still
	torso.rotation.y += (-0.53 + 0.19 * judge) * still
	head.rotation.y += (-0.56 + 0.58 * judge) * still - torso.rotation.y * walk * quiet
	head.rotation.x += (0.06 + 0.17 * judge) * still
	_arm(arm_r, Vector3(-0.78 + 0.16 * step, -0.28, -0.37 - 0.055 * breath), quiet)
	_arm(arm_l, Vector3(0.19 - 0.29 * step, 0.0, 0.23 + 0.1 * judge), quiet)
	_blade.rotation.x = lerpf(_blade.rotation.x, 1.29 - 0.12 * step - 0.18 * judge, quiet)
	_hold()
	_apron.rotation.x = -0.09 - 0.57 * absf(sin(gait_phase - 0.28)) * walk - 0.18 * cast_env() - 0.12 * attack_kick
	_apron.rotation.z = 0.1 * sin(gait_phase - 0.65) * walk
	_mask.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0))


func _recall_pose(w: float) -> void:
	if props.is_empty():
		return
	var door: Node3D = props["doorway"]
	door.visible = w > 0.0
	hips.visible = true
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		door.scale = Vector3.ONE
		return
	var open := ease01((recall_t - 0.24) / 0.81) * ease01(recall_left / 0.57)
	door.scale = Vector3.ONE * maxf(0.01, w)
	door.rotation.y = PI
	props["doorway/leaf_l"].rotation.z = -1.86 * open * w
	props["doorway/leaf_r"].rotation.z = 1.86 * open * w

	# Four treads. The leading foot reaches forward before the weight
	# drops onto it. The last tread clears both ears before the lids move.
	var steps := clampf((3.0 - recall_left) / 0.6, 0.0, 4.0)
	var phase := fmod(steps, 1.0)
	var down := (floorf(steps) + ease01((phase - 0.2) / 0.8)) * 0.25
	var tread := sin(PI * steps)
	var pace := sin(PI * (steps - 0.5)) * ease01(steps * 2.0) * ease01(4.0 - steps)
	var enter := ease01(recall_t / 0.56)
	var watch := sin(recall_t * 2.15)
	var bow := ease01((3.55 - recall_left) / 0.68)
	hips.position = hips.position.lerp(Vector3(0.055 * tread, hip_height + 0.04 * enter - 2.42 * down, -0.47 * enter + 0.24 * steps), w)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.31 * pace, w)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.31 * pace, w)
	leg_l.position.y += 0.17 * maxf(tread, 0.0) * w
	leg_r.position.y += 0.17 * maxf(-tread, 0.0) * w
	torso.rotation = torso.rotation.lerp(Vector3(0.1 * bow, 0.06 * watch - 0.11 * pace, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.03 * watch + 0.31 * bow, -0.26 * sin(recall_t * 1.3), 0), w)
	var crossing := ease01((recall_t - 0.18) / 0.53)
	var reach := -1.12 - 0.06 * watch
	_arm(arm_r, Vector3(reach, 0.47 * crossing, -0.65 + 0.51 * crossing), w)
	_arm(arm_l, Vector3(reach - 0.09, -0.57 * crossing, 0.65 - 0.46 * crossing), w)
	_blade.rotation.x = lerpf(_blade.rotation.x, 1.14, w)
	# Roll the short knife inward across the crescent, hand and all.
	var short := Basis(Vector3.BACK, 0.89) * Basis(Vector3.RIGHT, -2.84)
	var long := Basis(Vector3.BACK, -0.76) * Basis(Vector3.RIGHT, -2.07)
	hand_l.basis = Basis.IDENTITY.slerp((arm_l.basis.inverse() * short).orthonormalized(), crossing * w)
	hand_r.basis = Basis.IDENTITY.slerp((arm_r.basis.inverse() * long).orthonormalized(), crossing * w)
	_hold()
	_apron.rotation.x -= 0.28 * absf(tread) * w
	hips.visible = down * w < 0.99
	if fx != null:
		fx.visible = hips.visible


func _death_extra(d: float) -> void:
	# The legs go first, then the chest and weapons fold into the heap.
	position.y = 0.0
	rotation.x = 0.0
	var sink := ease01(d / 0.43)
	var dust := ease01((d - 0.25) / 0.36)
	var heap := ease01(d / 0.58)
	var sand: Node3D = props["sand"]
	sand.visible = true
	sand.scale = Vector3(1.4, 1.22 + 0.23 * sin(PI * heap), 1.24) * maxf(0.01, heap)
	hips.position = Vector3(0, hip_height - 0.87 * sink, 0)
	hips.scale = Vector3.ONE * (1.0 - 0.99 * dust)
	torso.rotation = Vector3(0.16 * sink, -0.53 * (1.0 - sink), 0)
	head.rotation = Vector3(0.08 * sink, -0.56 * (1.0 - sink), 0)
	_arm(arm_l, Vector3(-0.36, 0, 0.68), sink)
	_arm(arm_r, Vector3(-0.52, 0, -0.73), sink)
	if fx != null:
		fx.visible = dust < 0.85

	# Leave the mask full size as its support gives way. A moment of
	# balance, then it rolls onto one cheek and rocks back against the sand.
	var carrier := hips.transform * torso.transform * head.transform
	var tip := ease01((d - 0.73) / 0.19)
	var rock := sin(PI * ease01((d - 0.92) / 0.08))
	var rest := Transform3D(Basis.from_euler(Vector3(0.04, -0.3, -1.52 * tip + 0.13 * rock)),
			Vector3(0.31 * tip, 0.49 - 0.14 * tip + 0.035 * rock, 0.08))
	var worn := (carrier * _mask.transform).orthonormalized()
	_mask.transform = carrier.affine_inverse() * worn.interpolate_with(rest, dust)


func on_revive() -> void:
	super()
	props["sand"].visible = false
	props["sand"].scale = Vector3.ONE
	_recall_pose(0.0)
