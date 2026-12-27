extends "res://entities/models/tardigrade.gd"
## Kaiju, a Flagship skin for Tardigrade: a rubber monster suit, the real
## monster, the king of monsters. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/tardigrade_kaiju.py), are the same in all three
## forms and rest at zero turn.

var _tail: Array[Node3D] = []  ## Root to tip, four joints, each on the one before. It lies curled to his right: turn y to sweep it, x to lift it.
var _jaw_l: Node3D  ## His left tusks beside the mouth (form 1: that half of the cardboard teeth). y -0.4 opens them, on the right y +0.4.
var _jaw_r: Node3D
var _plates: Array[Node3D] = []  ## Six back plates from the neck (0) to the tail root (5), hinged at their foot. z rattles them.
var _copters: Array[Node3D] = []  ## Two tiny helicopters (form 3), each at its own middle, nose to +Z. They circle him.
var _rotors: Array[Node3D] = []  ## Their rotors, on the helicopters. Turn y.
var _skyline: Node3D  ## The cardboard city strapped to his back (form 1). It wobbles: x and z.
## The light inside each plate (form 3), same order as _plates.
var _plate_mats: Array[StandardMaterial3D] = []
## The glowing seams of his belly and throat (form 3).
var _seam_mat: StandardMaterial3D


func _build() -> void:
	super()
	var body_at := _at(0, 0.55, 0.6)
	var chest_at := _at(0, 0.1, 0.95)
	var head_at := _at(0, -0.42, 1.5)
	var on: Node3D = _body
	var was := body_at
	for p: Vector3 in [_at(0, 1.24, 0.50), _at(-0.03, 1.48, 0.34), _at(-0.14, 1.66, 0.22), _at(-0.33, 1.74, 0.16)]:
		on = pivot(p - was, on)
		was = p
		_tail.append(on)
	_jaw_l = pivot(_at(0.13, -0.78, 1.47) - head_at, head)
	_jaw_r = pivot(_at(-0.13, -0.78, 1.47) - head_at, head)
	_plates.append(pivot(_at(0, -0.24, 1.72) - head_at, head))
	_plates.append(pivot(_at(0, 0.08, 1.54) - chest_at, _chest))
	_plates.append(pivot(_at(0, 0.34, 1.36) - chest_at, _chest))
	_plates.append(pivot(_at(0, 0.62, 1.15) - body_at, _body))
	_plates.append(pivot(_at(0, 0.90, 0.95) - body_at, _body))
	_plates.append(pivot(_at(0, 1.14, 0.82) - body_at, _body))
	_skyline = pivot(_at(0, 0.36, 1.30) - chest_at, _chest)
	for i in 2:
		var c := pivot(_copter_at(i, 0.0), self)
		_copters.append(c)
		_rotors.append(pivot(Vector3(0, 0.062, 0), c))
	for i in 6:
		_plate_mats.append(DarkRelay.glow_mat(Color("FFA63A"), 2.0))
	_seam_mat = DarkRelay.glow_mat(Color("FFB04A"), 1.7)
	acts_recall = true


## Where helicopter `i` is at `t` seconds on its round.
func _copter_at(i: int, t: float) -> Vector3:
	var a := (0.7 + PI * i) + t * (0.55 if i == 0 else -0.45)
	return Vector3(sin(a) * 0.80, 1.52 + 0.20 * i + 0.05 * sin(t * 1.3 + i), cos(a) * 0.72)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	for i in 4:
		_tail[i].rotation = Vector3(0.03 * sin(time * 0.9 - 0.5 * i), 0.10 * sin(time * 0.8 - 0.6 * i) * still + 0.13 * gait_wave(-0.5 - 0.5 * i), 0)
	var open := 0.06 * sin(time * 1.1) * still + 0.35 * attack_kick + 0.45 * (cast_env() if cast_pulse > 0.0 else 0.0)
	_jaw_l.rotation.y = open
	_jaw_r.rotation.y = -open
	for i in 6:
		_plates[i].rotation.z = 0.04 * sin(time * 1.2 - 0.6 * i) * still + 0.07 * gait_wave(-0.3 * i)
		# The light runs from the tail to the head.
		_plate_mats[i].emission_energy_multiplier = 1.3 + 0.8 * pow(maxf(0.0, sin(time * 1.6 - (5 - i) * 0.55)), 3.0) + 1.4 * (cast_env() if cast_pulse > 0.0 else 0.0)
	_skyline.rotation = Vector3(0.05 * gait_wave(0.4) + 0.03 * sin(time * 1.9) * still, 0, 0.07 * sin(time * 1.4) * still + 0.10 * gait_wave(-0.4) * run)
	for i in 2:
		_copters[i].position = _copter_at(i, time)
		var ahead := _copter_at(i, time + 0.1) - _copters[i].position
		_copters[i].rotation = Vector3(0.12, atan2(ahead.x, ahead.z), 0.1 if i == 0 else -0.1)
		_rotors[i].rotation.y = fmod(time * 22.0, TAU)
