extends "res://entities/models/tardigrade.gd"
## Pangolin, a Deep Space skin for Tardigrade. The pivots hold parts of the
## skin's mesh (tools/voyager_meshes/skins/tardigrade_pangolin.py) and rest at
## zero turn. The curled-up ball (_ball) and the dry one (_husk) are both a
## ball of shut scales.

var _tail: Array[Node3D] = []  ## Root to tip, four joints, each on the one before. It rests curled round to his left: turn y to sweep it, x to lift it.
var _muzzle: Node3D  ## The long snout, from between the eyes: x tips it, y sniffs from side to side.
var _tongue: Node3D  ## At the tip of the snout. scale.z runs it out (0.3 nearly in, 2.5 far out).
var _rows: Array[Node3D] = []  ## Three bands of scales across his back (shoulders, middle, rump), hinged at their front edge. rotation.x up to 0.5 lifts them open.
var _bells: Array[Node3D] = []  ## Four small bells: chest left and right, blanket left and right. They hang: turn x and z.


func _build() -> void:
	super()
	var body_at := _at(0, 0.55, 0.6)
	var chest_at := _at(0, 0.1, 0.95)
	var head_at := _at(0, -0.42, 1.5)
	var on: Node3D = _body
	var was := body_at
	for p: Vector3 in [_at(0, 1.24, 0.50), _at(0.03, 1.48, 0.34), _at(0.14, 1.66, 0.21), _at(0.33, 1.74, 0.15)]:
		on = pivot(p - was, on)
		was = p
		_tail.append(on)
	_muzzle = pivot(_at(0, -0.70, 1.55) - head_at, head)
	_tongue = pivot(_at(0, -1.13, 1.385) - _at(0, -0.70, 1.55), _muzzle)
	_rows.append(pivot(_at(0, 0.30, 1.42) - chest_at, _chest))
	_rows.append(pivot(_at(0, 0.66, 1.12) - body_at, _body))
	_rows.append(pivot(_at(0, 0.95, 0.90) - body_at, _body))
	for s: float in [1.0, -1.0]:
		_bells.append(pivot(_at(0.20 * s, -0.47, 1.17) - chest_at, _chest))
	for s: float in [1.0, -1.0]:
		_bells.append(pivot(_at(0.60 * s, 0.16, 0.98) - chest_at, _chest))
	acts_recall = true


# Each joint cancels the next bend in the sculpted tail on the march.
const UNCOIL := [0.12, 0.42, 0.62, 0.55]


func _pose(delta: float) -> void:
	if time > 0.0 and not dying:
		_frame.rotation = Vector3.ZERO
	super(delta)
	if time <= 0.0:
		return
	if dying:
		if death_t == 0.0:
			# Include the skin in the parent's snapshot of the last living pose.
			if not _joints.has(_muzzle):
				_joints.append(_muzzle)
				_joints.append(_tongue)
				_joints.append_array(_rows)
				_joints.append_array(_tail)
				_joints.append_array(_bells)
				_source.resize(_joints.size())
			_remember()
		return
	var action := maxf(windup_blend, maxf(attack_kick, cast_env() if cast_pulse > 0.0 else 0.0))
	action = maxf(action, maxf(_cling_w, maxf(_drink_w, _landing / 0.32)))
	action = maxf(action, maxf(_stretch, maxf(_ball_w, _husk_w)))
	var free := 0.0 if stunned else 1.0 - ease01(action * 2.6)
	var run := minf(stride_scale, 1.0)
	var idle := 1.0 - run
	var step := sin(gait_phase - 0.48) * run
	var breath := sin(time * 1.85)
	var search := sin(time * 1.47) * idle
	var sniff := pow(maxf(0.0, sin(time * 7.4)), 4.0) * idle
	var ft := flourish_t()
	var alarm := flourish() * ease01((ft - 0.08) / 0.055)
	var peek := ease01((ft - 0.52) / 0.24) * alarm
	var hide := alarm - 0.5 * peek
	_body.position.x += 0.045 * step * free
	_body.position.y -= (0.064 * hide + 0.018 * run) * free
	_body.rotation.z = lerpf(_body.rotation.z, 0.19 * step - 0.04 * search, free)
	_chest.rotation = _chest.rotation.lerp(Vector3(0.23 * idle + 0.04 * breath + 0.38 * hide,
			0.16 * search - 0.21 * step, -0.09 * step + 0.12 * peek), free)
	head.rotation = head.rotation.lerp(Vector3(0.21 * idle + 0.14 * sniff - 0.09 * run - 0.32 * peek,
			0.44 * search * (1.0 - hide) + 0.32 * peek, 0.12 * search - 0.09 * step), free)
	_muzzle.rotation = Vector3(0.09 * sniff + 0.13 * hide, 0.24 * sin(time * 1.47 + 0.7) * idle, 0) * free
	_tongue.scale.z = 0.36 + 1.58 * sniff * free * (1.0 - hide) + 0.65 * action
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var high := i < 2
		var hug := -0.96 if high else -0.82
		var lift := (0.12 if high else -0.05) - 0.12 * run + 0.08 * breath + 0.09 * step * side
		_arms[i].rotation = _arms[i].rotation.lerp(Vector3(lift + 0.22 * hide, hug * side, 0), free)
		_fores[i].rotation.x = lerpf(_fores[i].rotation.x, -0.35 + 0.22 * run - 0.24 * hide, free)
		_tail[i].rotation = Vector3((0.24 if i == 0 else 0.04) * run + 0.05 * hide,
				UNCOIL[i] * run + 0.10 * sin(time * 1.6 - i * 0.5) * idle - 0.08 * gait_wave(-0.45 * i), 0)
		var late := gait_phase - 0.85 - 0.29 * i
		_bells[i].rotation = Vector3(0.42 * sin(2.0 * late) * run - 0.34 * hide + action * 0.3,
				0, 0.56 * sin(late) * run + 0.13 * search)
	for i in 3:
		var wave := 0.26 + 0.23 * sin(time * 1.85 - 1.22 * i)
		_rows[i].rotation.x = lerpf(wave * idle + 0.11 * run, 0.38 * peek if i == 0 else 0.0, alarm) * free + 0.36 * action


func _recall_pose(w: float) -> void:
	if not props.has("burrow"):
		return
	var mound: Node3D = props["burrow"]
	var flap: Node3D = props["burrow/flap"]
	var t := recall_t
	var left := recall_left
	var dig := ease01((t - 0.46) / 0.22) * (1.0 - ease01((t - 1.35) / 0.25))
	var bow := ease01(t / 0.43) * (1.0 - ease01((t - 1.31) / 0.43))
	var rise := ease01((t - 0.72) / 0.9)
	var sink := ease01((1.5 - left) / 1.47)
	var enter := ease01((2.76 - left) / 0.96)
	var shut := ease01((2.06 - left) / 0.51)
	var size := rise * w
	mound.visible = size > 0.001 and sink < 0.994
	mound.position.y = -0.07 * ease01((sink - 0.78) / 0.22) * w
	mound.scale = Vector3(maxf(0.001, size), maxf(0.001, size * (1.0 - sink)), maxf(0.001, size)) if mound.visible else Vector3.ONE
	flap.scale.x = 1.0 - 0.8 * (1.0 - shut) * w
	if fx != null:
		fx.visible = enter * w < 0.99
	if w <= 0.0:
		return
	# Reserve the exit first, so even the shorter Spire recall gets three turns.
	var turns := clampf((t - 1.55) / maxf(0.6, t + left - 4.31), 0.0, 1.0)
	var angle := TAU * (3.0 * turns - 0.055 * sin(3.0 * TAU * turns))
	var spin := sin(PI * turns)
	var pace := angle * 2.0 + enter * TAU
	var paw := sin((t - 0.56) * TAU * 2.5) * dig
	_frame.rotation.y = wrapf(angle, -PI, PI) * w
	_frame.position += Vector3(0.11 * sin(angle), 0.32 * enter, 0.43 * rise - 0.9 * enter) * w
	_frame.scale *= 1.0 - w * (0.29 * rise + 0.709 * enter)
	_body.rotation = _body.rotation.lerp(Vector3(0.23 * bow, 0, 0.15 * paw + 0.12 * sin(pace) * spin), w)
	_chest.rotation = _chest.rotation.lerp(Vector3(0.52 * bow + 0.085 * paw + 0.25 * enter, 0.18 * spin, -0.19 * spin), w)
	head.rotation = head.rotation.lerp(Vector3(0.12 * bow - 0.18 * dig, 0.34 * sin(7.0 * t) * bow + 0.65 * enter, 0), w)
	_muzzle.rotation = _muzzle.rotation.lerp(Vector3(0.14 * sin(t * 16.0) * bow, 0, 0), w)
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var rake := paw * side
		_arms[i].rotation = _arms[i].rotation.lerp(Vector3(-0.33 * bow + 0.76 * rake, side * (-0.72 + 0.68 * bow), 0), w)
		_fores[i].rotation.x = lerpf(_fores[i].rotation.x, -0.42 + 0.65 * dig - 0.36 * rake, w)
		var beat := sin(pace + TAU * BEAT[i]) * (spin + sin(PI * enter))
		_legs[i].position.y += 0.13 * maxf(0.0, beat) * w
		_legs[i].rotation.x += 0.46 * beat * w
		_tail[i].rotation.y = lerpf(_tail[i].rotation.y, -0.26 * spin + 0.14 * paw, w)
		_bells[i].rotation.x += (0.48 * paw + 0.33 * beat) * w


func _death_extra(d: float) -> void:
	# Let the Voyager clear both shell forms and reset the leg and cargo pivots.
	super(1.0)
	var tuck := ease01(d / 0.23)
	var release := ease01((d - 0.26) / 0.32)
	var roll := ease01((d - 0.28) / 0.53)
	var settle := sin(PI * clampf((d - 0.81) / 0.17, 0.0, 1.0))
	var curl := tuck - 0.43 * release
	var tip := 1.52 * roll - 0.095 * settle
	rotation = Vector3(0, -1.02 * roll, tip)
	position = Vector3(0.36 * roll, 0.47 * (1.0 - cos(tip)) + 0.035 * settle, 0).rotated(Vector3.UP, rotation.y)
	_frame.rotation = Vector3.ZERO
	_body.rotation = Vector3(0.21 * curl, 0.16 * roll, 0)
	_chest.rotation = Vector3(0.71 * curl + 1.20 * roll, 0.42 * roll, 0)
	head.rotation = Vector3(0.87 * tuck, 0.38 * roll, -0.18 * roll)
	_muzzle.rotation = Vector3(0.24 * tuck, 0.15 * roll, 0)
	_tongue.scale.z = 0.3
	for i in 3:
		_rows[i].rotation.x = 0.5 * ease01((d - 0.24 - 0.115 * i) / 0.18)
	for i in 4:
		var fold := ease01((d - 0.53 - 0.035 * i) / 0.35)
		var side := 1.0 if i % 2 == 0 else -1.0
		_arms[i].rotation = Vector3(0.58 * curl, -0.85 * side * tuck, 0)
		_fores[i].rotation.x = 0.64 * curl
		_legs[i].rotation = Vector3(-0.88 * curl, 0, -0.22 * side * tuck)
		_bells[i].rotation = Vector3(-0.52 * curl, 0, -1.24 * roll + 0.26 * settle)
		_tail[i].rotation = Vector3(-0.24 * curl - (2.08 if i == 0 else 0.0) * fold,
				UNCOIL[i] * fold, 0)
	if d < 0.19:
		_blend_from_source(ease01(d / 0.19))


func on_revive() -> void:
	var first := _joints.find(_muzzle)
	if first >= 0:
		_joints.resize(first)
		_source.resize(first)
	super()
	_recall_pose(0.0)
