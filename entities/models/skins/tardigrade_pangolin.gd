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


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	for i in 4:
		_tail[i].rotation = Vector3(0.03 * sin(time * 1.0 - 0.5 * i), 0.09 * sin(time * 0.9 - 0.6 * i) * still + 0.12 * gait_wave(-0.5 - 0.5 * i), 0)
	_muzzle.rotation = Vector3(0.05 * sin(time * 2.7) * still, 0.10 * sin(time * 0.8) * still, 0)
	_tongue.scale = Vector3(1, 1, 1.0 + 0.5 * maxf(0.0, sin(time * 0.7)) * still)
	var fan := maxf(cast_env() if cast_pulse > 0.0 else 0.0, 0.5 * attack_kick)
	for i in 3:
		_rows[i].rotation.x = 0.04 * sin(time - 0.7 * i) * still + 0.34 * fan
	for i in 4:
		_bells[i].rotation = Vector3(0.2 * gait_wave(-0.4 - 0.3 * i), 0, 0.12 * sin(time * 1.7 + i) * still + 0.25 * gait_wave(0.3 * i) * run)
