extends "res://entities/models/rover.gd"
## Best Friend (Flagship), a skin for Rover: a patched-up pet of a rover, then a
## steel wolf, then a hound of stars. The sensor mast is the neck: it stands in
## the middle and a little lower than Rover's own, in all three forms. In form 1
## the wheels carry it; in forms 2 and 3 four legs do. For the animators, all in
## every form unless noted:
##   _legs[i], _shins[i]   front left, front right, hind left, hind right (forms 2 and
##                         3): rotation.x swings the leg forward and back at the hip and
##                         the knee. The feet stand on the floor at rest
##   _tails[0..2]          the tail, joint after joint: rotation.y wags, rotation.x lifts
##   _jaw                  on the head: positive rotation.x opens the mouth
##   _ear_l, _ear_r        on the head: they hang in form 1 and stand in forms 2 and 3
##   _antenna, _pennants   the patched flag (form 1)
##   _panel                the solar deck (1), saddle blanket (2) or the mane along the spine (3)
##   _blade                the blade (1), the chest ram (2) or an arc of stars (3)
##   _hook                 a bone on the winch (1); forms 2 and 3 only show it, as a
##                         star, while the E is out

const NECK := Vector3(0, 0.2, 0.42)
const HEAD_AT := Vector3(0, 0.43, 0.12)
const HIPS: Array[Vector3] = [Vector3(0.2, 0, 0.36), Vector3(-0.2, 0, 0.36), Vector3(0.2, 0, -0.42), Vector3(-0.2, 0, -0.42)]
const KNEES: Array[Vector3] = [Vector3(0, -0.27, -0.03), Vector3(0, -0.27, -0.03), Vector3(0, -0.24, 0.06), Vector3(0, -0.24, 0.06)]

var _legs: Array[Node3D] = []
var _shins: Array[Node3D] = []
var _tails: Array[Node3D] = []
var _jaw: Node3D
var _ear_l: Node3D
var _ear_r: Node3D


func _build() -> void:
	super()
	_mast.position = NECK
	head.position = HEAD_AT
	for i in 4:
		var leg := pivot(HIPS[i], _body)
		_legs.append(leg)
		_shins.append(pivot(KNEES[i], leg))
	_tails.append(pivot(Vector3(0, 0.25, -0.6), _body))
	for i in 2:
		_tails.append(pivot(Vector3(0, 0, -0.155), _tails[i]))
	_jaw = pivot(Vector3(0, -0.085, 0.02), head)
	_ear_l = pivot(Vector3(0.095, 0.1, -0.05), head)
	_ear_r = pivot(Vector3(-0.095, 0.1, -0.05), head)
	acts_recall = true
	# Match the distance covered by a paw to the shorter legs.
	step_scale = 0.58 / hip_height
	stride = 0.61
	motion_style({
		"breath": 0.0, "sway": 0.0,
		"fidget": "tilt", "fidget_every": 6.3, "fidget_len": 2.2,
		"swagger": 0.18, "tilt": 0.05,
		"atk_twist": 0.45, "atk_follow": 3.5,
		"cast_snap": 2.2, "cast_accent": "twist", "cast_amp": 0.34,
	})


func _pose(delta: float) -> void:
	super(delta)
	head.position += HEAD_AT - Vector3(0, 0.8, 0)
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var out := cast if cast_key == "E" else 0.0
	_hook.scale = Vector3.ONE if form == 1 else Vector3.ONE * maxf(out, 0.001)
	_tails[0].rotation = Vector3(0.75, 0, 0)
	_tails[1].rotation = Vector3(0.3, 0, 0)
	_tails[2].rotation = Vector3(0.25, 0, 0)
	_jaw.rotation.x = 0.12
	if time <= 0.0:
		return
	_body.scale = Vector3.ONE
	if props.has("ball"):
		props["ball"].visible = false
	if fx != null:
		fx.visible = true
	if dying:
		return
	var quiet := (1.0 - cast) * (1.0 - attack_kick) * (1.0 - windup_blend)
	var idle := idle_weight() * quiet
	var walk := move_blend * quiet
	var noble := form == 3
	var tin := form == 1
	var breath := sin(2.36 * time)
	var bounce := cos(2.0 * gait_phase - 0.49) * walk
	var t := flourish_t()
	var bow := smoothstep(0.1, 0.71, flourish())
	var bark := sin(PI * smoothstep(0.53, 0.69, t)) * bow
	var wag := 0.36 if tin else (0.12 if noble else 0.24)
	_mast.rotation.z += (0.19 if tin else 0.034) * sin(time * 3.4) * idle
	_mast.rotation.x += (0.1 if tin else (-0.24 if noble else -0.11)) * idle
	head.rotation.x += (0.045 * breath - (0.15 if noble else 0.05)) * idle
	head.rotation.y *= 0.42 if noble else 1.0
	_jaw.rotation.x += (0.04 if noble else 0.13) * absf(sin(time * 4.2)) + 0.37 * attack_kick + 0.44 * cast + 0.51 * bark
	_ear_l.rotation = Vector3(-0.32 * walk + 0.22 * bounce - 0.48 * bark, 0, 0.09 * breath)
	_ear_r.rotation = Vector3(-0.26 * walk + 0.19 * bounce - 0.41 * bark, 0, -0.31 * maxf(0.0, sin(time * 2.1)) * idle)
	if not tin:
		_body.position.y = lerpf(_body.position.y, gait_hip(0.58), quiet)
		_body.rotation.x += 0.05 * walk
	_mast.rotation.x += (0.09 if noble else 0.23) * walk + 0.079 * bounce
	head.rotation.x -= 0.12 * walk + 0.11 * bounce
	for i in 4:
		var paw := leg_pose(0.0 if i == 0 or i == 3 else PI, 0.58)
		var flex := paw.y * (0.49 if noble else 0.78) * (1.0 if i < 2 else -1.0)
		_legs[i].rotation = Vector3(paw.x + flex * 0.49, 0, 0)
		_shins[i].rotation = Vector3(-flex, 0, 0)
	_body.position.y -= (0.065 if tin else 0.135) * bow
	_body.rotation.x += (0.17 if tin else 0.42) * bow
	_mast.rotation.x += 0.29 * bow - 0.41 * bark
	head.rotation.x -= 0.7 * bow + 0.15 * bark
	head.rotation.y *= 1.0 - bow
	for i in 2:
		_legs[i].rotation.x -= 1.39 * bow
		_shins[i].rotation.x -= 0.32 * bow
		_legs[i + 2].rotation.x -= 0.3 * bow
	_blade.rotation.x -= 0.29 * bow
	_antenna.rotation.z += 0.24 * sin(7.0 * time) * idle
	_wag(0.73 - 0.37 * walk + 0.17 * bounce + 0.18 * bow, wag + 0.17 * walk + 0.55 * bow, 7.2 * time + 5.0 * sin(PI * t) * bow)
	if tin:
		_level_wheels(bow)


func _wag(up: float, wide: float, phase: float) -> void:
	for i in 3:
		_tails[i].rotation = Vector3(up if i == 0 else 0.21, wide * sin(phase - 0.61 * i), 0)


func _level_wheels(w: float, lift := 0.0) -> void:
	for b in _bogies:
		b.rotation.x = lerpf(b.rotation.x, -_body.rotation.x, w)
		b.position.y = lerpf(b.position.y, (0.42 + lift - _body.position.y) / cos(_body.rotation.x), w)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0 or not props.has("ball"):
		return
	var p := clampf(recall_t / maxf(0.1, recall_t + recall_left - 1.5), 0.0, 1.0)
	var sit := smoothstep(0.0, 0.13, p) - smoothstep(0.6, 0.73, p)
	var tilt := smoothstep(0.07, 0.2, p) - smoothstep(0.25, 0.4, p)
	var spot := smoothstep(0.21, 0.29, p)
	var first := clampf((p - 0.21) / 0.25, 0.0, 1.0)
	var second := clampf((p - 0.46) / 0.18, 0.0, 1.0)
	var wiggle := smoothstep(0.51, 0.71, p) - smoothstep(0.9, 1.0, p)
	var hop := clampf((p - 0.72) / 0.18, 0.0, 1.0)
	var tuck := smoothstep(0.9, 1.0, p) * smoothstep(1.06, 1.5, recall_left)
	var throw_up := 1.0 - smoothstep(0.31, 1.5, recall_left)
	var leap := 1.0 - smoothstep(0.04, 1.24, recall_left)
	var vanish := 1.0 - smoothstep(0.02, 0.37, recall_left)
	var lift := 1.1 * hop * (1.0 - hop) + 0.99 * leap
	var ball: Node3D = props["ball"]
	ball.visible = spot > 0.0 and vanish < 1.0
	ball.position = Vector3(-0.96 + 1.41 * first - 0.32 * second, 0.12 + 3.74 * first * (1.0 - first) + 1.86 * second * (1.0 - second), 0.64 + 0.4 * first)
	ball.position.y += 2.18 * throw_up
	ball.scale = Vector3.ONE * maxf(0.001, 1.43 * w * spot * (1.0 - vanish))
	ball.rotation.x = TAU * (first + second + throw_up)
	var tin := form == 1
	var pitch := -(0.2 if tin else 0.46) * sit + 0.12 * tuck - 0.74 * leap
	var yaw := 0.27 * wiggle * sin(17.0 * recall_t)
	_body.rotation = _body.rotation.lerp(Vector3(pitch, yaw, 0), w)
	_body.position = _body.position.lerp(Vector3(0, 0.58 - (0.058 if tin else 0.17) * sit - 0.09 * tuck + lift, 0.14 * leap), w)
	_body.scale = Vector3.ONE * (1.0 - 0.999 * vanish * w)
	var aim := ball.position - _body.transform * NECK
	var look := clampf(-atan2(aim.y - 0.34, maxf(0.18, aim.z)), -0.85, 0.76)
	var pan := atan2(aim.x, maxf(0.2, aim.z))
	_mast.rotation = _mast.rotation.lerp(Vector3(0.28 * sit + 0.49 * look * spot, 0.57 * pan * spot, 0.24 * tilt), w)
	head.rotation = head.rotation.lerp(Vector3(0.51 * look * spot - pitch * 0.54, 0.43 * pan * spot - yaw, 0.35 * tilt), w)
	_jaw.rotation.x = lerpf(_jaw.rotation.x, 0.14 + 0.34 * wiggle + 0.53 * leap, w)
	_ear_l.rotation.x -= w * (0.33 * tilt + 0.69 * leap)
	_ear_r.rotation.x -= w * (0.21 * sit + 0.69 * leap)
	for i in 4:
		var front := i < 2
		var reach := 0.36 * sit - 1.04 * leap if front else -1.02 * sit + 1.54 * leap
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, reach - 0.49 * tuck, w)
		_shins[i].rotation.x = lerpf(_shins[i].rotation.x, (0.0 if front else 1.89 * sit) + 0.87 * tuck, w)
	for i in 3:
		var wag := (0.42 + 0.51 * wiggle) * sin(12.0 * recall_t - 0.43 * i)
		_tails[i].rotation = _tails[i].rotation.lerp(Vector3(0.54 - 0.74 * leap if i == 0 else 0.15, wag, 0), w)
	if tin:
		_level_wheels(w * (1.0 - leap), lift)
	if fx != null:
		fx.visible = vanish * w < 0.83


func _death_extra(d: float) -> void:
	super(d)
	var tin := form == 1
	var front := smoothstep(0.0, 0.23, d)
	var back := smoothstep(0.19, 0.43, d)
	var settle := smoothstep(0.32, 0.55, d)
	var glance := sin(PI * smoothstep(0.54, 0.78, d))
	var tap := sin(PI * smoothstep(0.53, 0.69, d)) + 0.62 * sin(PI * smoothstep(0.71, 0.98, d))
	_body.position.y = 0.58 - (0.062 if tin else 0.174) * (front + back)
	_body.rotation = Vector3((0.17 if tin else 0.4) * (front - back), 0, 0)
	for i in 4:
		var fore := i < 2
		_legs[i].rotation = Vector3(-1.12 * front if fore else -1.01 * back, 0, 0)
		_shins[i].rotation = Vector3(-0.21 * front if fore else 1.93 * back, 0, 0)
	if tin:
		_level_wheels(1.0)
		# The chassis hides the short spring tail from the front.
		_antenna.rotation.x += 0.56 * tap
		_pennants.rotation.z -= 0.51 * tap
	_mast.rotation = Vector3((1.67 if tin else 1.79) * settle - 0.31 * glance, 0, 0)
	head.rotation = Vector3(-1.59 * settle - 0.18 * glance, 0.16 * glance, -0.15 * settle)
	_jaw.rotation.x = 0.12 * (1.0 - settle)
	_ear_l.rotation = Vector3(-0.74 * settle + 0.4 * glance, 0, -0.39 * settle)
	_ear_r.rotation = Vector3(-0.79 * settle + 0.26 * glance, 0, 0.41 * settle)
	_blade.rotation.x = (-0.24 if tin else -0.47) * front
	_cable.visible = false
	_hook.position = HOOK_REST
	_hook.rotation = Vector3.ZERO
	var low := -1.18 if tin else (-0.83 if form == 2 else -0.73)
	_tails[0].rotation = Vector3(lerpf(0.75, low, settle) + 0.68 * tap, -1.38 * settle + 0.14 * tap, 0)
	_tails[1].rotation = Vector3(0.21 - 0.19 * settle + 0.13 * tap, -0.13 * settle, 0)
	_tails[2].rotation = Vector3(0.21 + 0.02 * settle, 0.05, 0)


func on_revive() -> void:
	super()
	_body.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
