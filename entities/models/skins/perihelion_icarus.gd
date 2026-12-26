extends "res://entities/models/perihelion.gd"
## Icarus (Flagship), a skin for Perihelion: pivots of its own. The mesh hangs
## on them (tools/voyager_meshes/skins/perihelion_icarus.py).

## The wings, three joints each, every form: the root between the shoulder
## blades, the elbow, the wrist with the longest feathers. Half open at rest.
## On the left wing rotation.z (positive) lifts and rotation.y (positive) sweeps
## back; the right wing is the mirror (negate both). rotation.x tips the edge.
var _wing_l: Node3D
var _wing_l2: Node3D
var _wing_l3: Node3D
var _wing_r: Node3D
var _wing_r2: Node3D
var _wing_r3: Node3D
## One feather that has come loose, on a thread under the right wrist joint.
## Form 1; in form 2 a lit one; empty in form 3.
var _loose: Node3D
## The free ends of the harness, at the left and right hip (every form).
var _strap_l: Node3D
var _strap_r: Node3D


func _build() -> void:
	super()
	_wing_l = pivot(Vector3(0.12, 0.56, -0.20), torso)
	_wing_l2 = pivot(Vector3(0.27, 0.22, -0.05), _wing_l)
	_wing_l3 = pivot(Vector3(0.25, -0.05, -0.02), _wing_l2)
	_wing_r = pivot(Vector3(-0.12, 0.56, -0.20), torso)
	_wing_r2 = pivot(Vector3(-0.27, 0.22, -0.05), _wing_r)
	_wing_r3 = pivot(Vector3(-0.25, -0.05, -0.02), _wing_r2)
	_loose = pivot(Vector3(0.02, -0.14, 0.03), _wing_r3)
	_strap_l = pivot(Vector3(0.20, 0.16, 0.10), hips)
	_strap_r = pivot(Vector3(-0.20, 0.16, 0.10), hips)
	acts_recall = true
	motion_style({
		"breath_rate": 2.6, "breath": 0.51, "sway": 0.14,
		"fidget": "bounce", "fidget_every": 5.0, "fidget_len": 1.4,
		"bounce": 0.21, "hip_roll": 0.25, "swagger": 0.49, "nod": 0.1, "crouch": 0.13,
		"atk_lean": 0.4, "atk_twist": 0.0, "atk_follow": 3.8, "cast_snap": 3.4,
		"cast_accent": "snap", "cast_amp": 1.2,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	arm_l.scale = Vector3.ONE
	if props.has("feathers"):
		props["feathers"].visible = false
	if dying:
		return
	var free := (1.0 - cast_env()) * (1.0 - attack_kick) * (1.0 - windup_blend)
	var idle := idle_weight() * free
	var walk := move_blend * free
	var shrug := sin(2.73 * time)
	var brace := smoothstep(-0.27, 0.85, sin(2.2 * time)) if form == 2 else 0.0
	var joy := smoothstep(0.09, 0.84, flourish())
	var reach := Vector3(-0.51, 0.19, 0.38)
	var base := -0.08
	if form == 1:
		torso.rotation.z += 0.13 * shrug * idle
		torso.rotation.y += 0.23 * cos(2.73 * time) * idle
		head.rotation.y -= 0.64 * shrug * idle
		reach.z += 0.28 * shrug
	elif form == 2:
		base = -0.51 + 0.59 * brace
		torso.rotation.x += (0.27 - 0.32 * brace) * idle
		reach = Vector3(0.93 + 0.7 * brace, 0, 0.69 + 0.39 * brace)
		head.rotation.z -= 0.15 * idle
	else:
		base = 0.24
		hips.position.y += 0.067 * idle
		torso.rotation.x -= 0.12 * idle
		head.rotation.x -= 0.29 * idle
		reach = Vector3(0.22, 0, 0.97)
	arm_l.rotation = arm_l.rotation.lerp(reach, idle)
	arm_r.rotation = arm_r.rotation.lerp(reach * Vector3(1, -1, -1), idle)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-2.17, -0.61, 0.1), joy)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(0.14, 0, -1.21), joy)
	arm_l.scale.y -= 0.31 * joy
	head.rotation = head.rotation.lerp(Vector3(-0.56, 0.18, 0.11), joy)
	torso.rotation.x -= 0.18 * joy
	hips.position.y += 0.09 * joy
	var cycle := time * 3.6
	var glide := smoothstep(-0.12, 0.71, sin(cycle)) * walk
	var beat := sin(cycle - 0.81) * walk
	hips.position.y += 0.19 * glide
	torso.rotation.x += 0.17 * walk + 0.23 * glide
	head.rotation.x -= 0.31 * glide
	leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.61, glide)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.29, glide)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(0.37, 0, 0.83), glide)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(0.56, 0, -0.78), glide)
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var roll := s * 0.21 * shrug if form == 1 else 0.06 * shrug
		var fan := (base + roll) * idle + 0.27 * joy + 0.28 * cast_env() + 0.18 * attack_kick
		_wing(s, fan - 0.53 * beat, 0.46 * fan + 0.27 * cos(cycle - 0.33) * walk, 0.49 * fan + 0.24 * cos(cycle - 0.8) * walk, 0.19 + 0.41 * walk - 0.39 * glide, 1.0)
	_loose.rotation = Vector3(0.32 * walk, 0.45 * shrug, 0.56 * sin(time * 4.8))
	_strap_l.rotation = Vector3(0.29 * gait_wave(-0.42), 0, 0.1 * shrug)
	_strap_r.rotation = Vector3(-0.29 * gait_wave(-0.42), 0, -0.08 * shrug)


func _wing(s: float, lift: float, bend: float, tip: float, sweep: float, w: float) -> void:
	var root := _wing_l if s > 0.0 else _wing_r
	var elbow := _wing_l2 if s > 0.0 else _wing_r2
	var wrist := _wing_l3 if s > 0.0 else _wing_r3
	root.rotation = root.rotation.lerp(Vector3(0.08 - 0.17 * lift, s * sweep, s * lift), w)
	elbow.rotation = elbow.rotation.lerp(Vector3(0, 0.21 * s * sweep, s * bend), w)
	wrist.rotation = wrist.rotation.lerp(Vector3(0, 0.14 * s * sweep, s * tip), w)


func _arc(p: float, start: float, end: float) -> float:
	var t := clampf((p - start) / (end - start), 0.0, 1.0)
	return 4.0 * t * (1.0 - t)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0:
		return
	var p := clampf(recall_t / maxf(0.1, recall_t + recall_left - 1.5), 0.0, 1.0)
	var shake := sin(5.0 * PI * p / 0.19) * _arc(p, 0.0, 0.19)
	var lip := smoothstep(0.1, 0.17, p) - smoothstep(0.18, 0.23, p)
	var test := smoothstep(0.18, 0.24, p) - smoothstep(0.27, 0.32, p)
	var first := _arc(p, 0.35, 0.5)
	var second := _arc(p, 0.585, 0.8)
	var jump := first + second
	var dip := _arc(p, 0.26, 0.35) + _arc(p, 0.5, 0.585)
	var kneel := smoothstep(0.79, 0.85, p) * smoothstep(1.01, 1.46, recall_left)
	var look := smoothstep(0.87, 0.99, p)
	var gather := 1.0 - smoothstep(1.14, 1.5, recall_left)
	var push := 1.0 - smoothstep(0.81, 1.16, recall_left)
	var climb := 1.0 - smoothstep(0.0, 1.1, recall_left)
	var launch := gather - push
	var height := 0.29 * first + 0.56 * second - 0.18 * dip - 0.395 * kneel + 1.08 * climb
	hips.position.y = lerpf(hips.position.y, hip_height + height, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.39 * dip + 0.53 * kneel - 0.21 * look - 0.12 * jump, 0, 0.07 * shake), w)
	head.rotation = head.rotation.lerp(Vector3(0.23 * lip - 0.4 * test + 0.22 * kneel - 0.59 * look - 0.22 * jump, 0.39 * test, 0), w)
	var hand := Vector3(0.55 * dip - 1.1 * jump - 0.57 * kneel - 3.03 * push, 0, 0.4 + 0.94 * jump - 0.29 * push)
	arm_r.rotation = arm_r.rotation.lerp(hand * Vector3(1, -1, -1), w)
	hand = hand.lerp(Vector3(-1.94, -0.96, 0), lip).lerp(Vector3(-2.79, 0, 0.45), test)
	arm_l.rotation = arm_l.rotation.lerp(hand, w)
	arm_l.scale.y = lerpf(arm_l.scale.y, 1.0 - 0.37 * lip, w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.75 * dip - 0.37 * jump - 1.16 * kneel, 0, 0.1 * kneel), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.76 * dip + 0.71 * jump + 1.03 * kneel, 0, -0.16 * kneel), w)
	_feet_on_floor()
	var down := _arc(p, 0.33, 0.44) + _arc(p, 0.56, 0.695)
	var open := 0.15 + 0.34 * shake + 0.57 * dip + 0.39 * jump - 0.87 * down - 0.59 * kneel + 0.62 * launch - 0.81 * push
	for s: float in [1.0, -1.0]:
		_wing(s, open, 0.35 * open + 0.19 * jump, 0.29 * shake + 0.32 * launch + 0.35 * jump, 0.16 + 0.32 * dip + 0.57 * push, w)
	_loose.rotation.z += 0.55 * shake * w


func _death_extra(d: float) -> void:
	super(d)
	position.y = 0.0
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	var snap := smoothstep(0.0, 0.16, d)
	var fall := clampf((d - 0.13) / 0.365, 0.0, 1.0)
	var roll := smoothstep(0.15, 0.495, d)
	var bounce := _arc(d, 0.495, 0.575)
	var sink := smoothstep(0.51, 0.76, d)
	var high := 0.067 if form == 3 else 0.0
	hips.position = Vector3(0.1 * roll, lerpf(hip_height + high + 0.47 * snap, 0.287, fall * fall) + 0.046 * bounce, 0)
	hips.rotation = Vector3(0, 0, 1.56 * roll - 0.08 * bounce)
	torso.rotation = Vector3(0.25 * roll, 0, 0)
	head.rotation = Vector3(0.21 * roll, 0, 0.14 * roll)
	leg_l.rotation = Vector3(-0.57 * roll, 0, -0.12 * roll)
	leg_r.rotation = Vector3(0.06 * roll, 0, 0)
	arm_l.rotation = Vector3(-0.91 * snap, 0, 0.34 * (1.0 - roll))
	arm_r.rotation = Vector3(-1.95 * snap, 0.28 * roll, 0.65 * roll)
	_wing(-1.0, -0.56 * snap, -0.44 * snap, 0.51 * snap, 0.19 + 1.23 * snap, 1.0)
	_wing(1.0, -0.34 * snap + 0.54 * roll + 0.25 * bounce, -0.91 * (snap - roll) + 0.39 * sink, 0.71 * (snap - roll), 0.21 - 0.55 * snap + 1.45 * sink, 1.0)
	# Flatten the pre-tilted quills as the spars settle on the ground.
	_wing_r.rotation = _wing_r.rotation.lerp(Vector3(-0.62, -1.51, 0.12), roll)
	_wing_r2.rotation *= 1.0 - roll
	_wing_r3.rotation *= 1.0 - roll
	_wing_l.rotation = _wing_l.rotation.lerp(Vector3(-0.64, 1.48, 0.18), sink)
	_wing_l2.rotation *= 1.0 - sink
	_wing_l3.rotation *= 1.0 - sink
	_loose.rotation = Vector3(-0.52 * snap, 0, 0.11 * roll)
	_strap_l.rotation = Vector3(0, 0, -0.24 * roll)
	_strap_r.rotation = Vector3(0, 0, 0.26 * roll)
	if not props.has("feathers"):
		return
	props["feathers"].visible = d > 0.12
	for i in 4:
		var feather: Node3D = props["feathers/" + "abcd"[i]]
		var start := 0.12 + 0.055 * i
		var u := clampf((d - start) / (0.81 + 0.056 * i - start), 0.0, 1.0)
		var side := 1.0 if i % 2 == 0 else -1.0
		var wave := sin(3.5 * PI * u + i) * (1.0 - smoothstep(0.61, 1.0, u))
		var z: float = [0.76, 0.42, -0.64, 0.93][i]
		feather.position = Vector3(side * (0.59 + 0.23 * wave), 0.028 + (1.68 + 0.11 * i) * (1.0 - u) + 0.073 * wave, lerpf(-0.28, z, u))
		feather.rotation = Vector3(0.39 * wave, side * (i + 0.84 * wave), 0.67 * wave)
		feather.scale = Vector3.ONE * maxf(0.001, 1.36 * smoothstep(0.0, 0.14, u))


func on_revive() -> void:
	super()
	if props.has("feathers"):
		props["feathers"].visible = false
