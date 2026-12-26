extends "res://entities/models/cordon.gd"
## Castle Gate, a skin for Cordon: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _gate: Node3D  ## The iron portcullis, hanging from the top of the arch. The oak door behind it stays on the shield.
var _flag: Node3D  ## The little flag and its pole, at the pole's foot on the helmet's tower.


func _build() -> void:
	super()
	_gate = pivot(Vector3(0, 0.62, 0.066), _shield)
	_flag = pivot(Vector3(0, 0.19, -0.05), head)
	acts_recall = true
	stride = 0.64
	foot_lift = 0.105
	arm_swing = 0.24
	lean = 0.11
	motion_style({
		"breath_rate": 1.3, "breath": 0.6, "sway_rate": 0.55, "sway": 0.3,
		"fidget": "settle", "fidget_every": 8.0, "fidget_len": 2.5,
		"bounce": 0.52, "swagger": 0.35, "nod": -0.8, "crouch": 0.1,
		"atk_lean": 0.6, "atk_twist": -0.2, "atk_follow": 3.0,
		"cast_snap": 2.85, "cast_accent": "brace", "cast_amp": 0.45,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - ease01(death_t / 0.32) if dying else ease01(time / 0.28)
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var free := live * (1.0 - cast) * (1.0 - ease01(4.0 * maxf(windup_blend, attack_kick)))
	var rest := idle_weight() * free
	var march := minf(stride_scale, 1.0) * free
	var bank := cos(gait_phase - 0.18) * march
	var lag := cos(gait_phase - 0.72) * march
	var strike := pow(absf(sin(gait_phase - 0.24)), 6.0) * march
	var u := flourish_t()
	var look := ease01(flourish() * 2.0) * live
	var lift := look * smoothstep(0.08, 0.34, u) * (1.0 - smoothstep(0.65, 0.72, u))
	var peek := look * smoothstep(0.26, 0.49, u) * (1.0 - smoothstep(0.58, 0.82, u))
	var knock := look * sin(PI * smoothstep(0.71, 0.84, u))

	# Plant the sill, then lean around the jamb as the bars draw up.
	_gate.position.y = 0.62 + 0.155 * lift + 0.025 * knock
	torso.rotation.z += 0.075 * rest + 0.19 * peek - 0.18 * bank
	torso.rotation.y += -0.16 * rest - 0.18 * peek
	head.rotation.y = lerpf(head.rotation.y, 0.19 + 0.14 * sin(time * 1.1) + 0.4 * peek, rest)
	head.rotation.x += 0.12 * rest + 0.24 * peek + 0.13 * knock
	head.rotation.z += 0.09 * lag - 0.13 * peek
	arm_r.rotation += Vector3(-0.36 * rest - 0.41 * peek, -0.22 * rest, -0.21 * rest - 0.12 * bank)
	_shield.position = _shield.position.lerp(Vector3(0.13 + 0.09 * peek, 0.81, 0.44), rest)
	_shield.rotation.y -= 0.17 * rest + 0.14 * peek
	# The shoulders cross first, then the masonry, then the pennant.
	_shield.position += Vector3(0.105 * lag, 0.06 * march - 0.035 * strike, 0.14 * march)
	_shield.rotation.z -= 0.13 * lag
	_shield.rotation.x += 0.08 * strike
	_flag.rotation = Vector3(-0.27 * march - 0.2 * strike - 0.26 * attack_kick,
			0.42 * sin(5.2 * time) + 0.17 * sin(9.1 * time) + 0.47 * cast,
			0.11 * sin(4.5 * time) - 0.29 * cos(gait_phase - 1.2) * march + 0.28 * knock) * live
	_hold()


## Draw the bars into the lintel, then let the ratchet slip three times.
func _ratchet(t: float) -> float:
	return smoothstep(0.0, 0.14, t) - 0.13 * sin(PI * smoothstep(0.14, 0.26, t))


func _recall_pose(w: float) -> void:
	_gate.scale = Vector3.ONE
	if w <= 0.0:
		return
	var t := recall_t
	var close := smoothstep(0.0, 0.72, t)
	var kneel := smoothstep(0.36, 1.38, t)
	var pull := smoothstep(0.06, 0.85, t)
	var clicks := _ratchet(t - 1.42) + _ratchet(t - 1.96) + _ratchet(t - 2.38)
	var open := pull - clicks / 3.0
	var jolt := sin(PI * (clicks - floorf(clicks))) * smoothstep(0.0, 0.15, t - 1.36)
	var exit := clampf(1.0 - recall_left / 1.5, 0.0, 1.0)
	var rise := ease01(exit)
	var swing := sin(TAU * exit) * sin(PI * exit)
	var drift := Vector3(0.17 * swing, 0.86 * rise, 0.04 * swing)
	var settle := 0.014 * sin(3.1 * t) * kneel
	var arc := sin(PI * close)

	_shield.position = _shield.position.lerp(Vector3(0.0, 0.81 + 0.17 * arc + 0.045 * jolt, 0.44 + 0.12 * arc) + drift, close * w)
	_shield.rotation = _shield.rotation.lerp(Vector3(-0.07 * jolt, 0.16 * swing, -0.12 * swing), close * w)
	_gate.position.y = lerpf(_gate.position.y, 0.62, w)
	_gate.scale.y = 1.0 - 0.65 * open * w
	hips.position += (Vector3(0.0, -0.45 * kneel + settle, -0.1 * kneel) + drift) * w
	leg_l.rotation = leg_l.rotation.lerp(Vector3(1.13, 0.0, 0.07), kneel * w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(1.13, 0.0, -0.07), kneel * w)
	torso.rotation = torso.rotation.lerp(Vector3(0.23 * kneel + settle, 0.0, -0.09 * swing), close * w)
	head.rotation = head.rotation.lerp(Vector3(0.46 * kneel + settle, 0.0, 0.0), close * w)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.78 - 0.08 * kneel, 0.46, 0.14), close * w)
	_flag.rotation.z += 0.32 * swing * w
	_hold()


func _death_extra(d: float) -> void:
	# Keep the inherited release of the fist, but hinge the gate on its sill.
	var body := Transform3D(basis, Vector3(0, position.y, 0))
	var start := body * _shield.transform
	super(d)
	var tip := clampf((d - 0.06) / 0.39, 0.0, 1.0)
	var rebound := sin(PI * smoothstep(0.45, 0.59, d)) + 0.28 * sin(PI * smoothstep(0.59, 0.67, d))
	var angle := PI * 0.5 * tip * tip - 0.19 * rebound
	var hinge := Vector3(0.13, 0.81 * cos(angle) + 0.18 * sin(angle), 0.44 + 0.79 * sin(angle))
	var gate := Transform3D(Basis(Vector3.RIGHT, angle), hinge)
	_shield.transform = body.affine_inverse() * start.interpolate_with(gate, ease01(d / 0.18))

	# The helmet goes down, but the standard rights itself and flutters out.
	var brace := smoothstep(0.52, 0.91, d)
	torso.rotation.x -= 0.41 * brace
	head.rotation.x -= 0.48 * brace
	var helmet := basis * hips.basis * torso.basis * head.basis
	var flutter := sin(PI * smoothstep(0.64, 0.99, d))
	var upright := Basis.from_euler(Vector3(0.0, 0.72 * sin(42.0 * d) * flutter, -0.21 * flutter))
	_flag.basis = _flag.basis.orthonormalized().slerp((helmet.inverse() * upright).orthonormalized(), smoothstep(0.18, 0.88, d))


func on_revive() -> void:
	super()
	_gate.scale = Vector3.ONE
