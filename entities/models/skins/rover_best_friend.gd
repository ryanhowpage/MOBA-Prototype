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


func _pose(delta: float) -> void:
	super(delta)
	head.position += HEAD_AT - Vector3(0, 0.8, 0)
	var live := time > 0.0
	var walk := move_blend if live else 0.0
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var wag := sin(time * (7.0 + 4.0 * walk)) * (0.32 + 0.2 * walk) if live else 0.0
	_tails[0].rotation = Vector3(0.75 - 0.35 * walk + 0.25 * cast, wag, 0)
	_tails[1].rotation = Vector3(0.3, wag * 0.8, 0)
	_tails[2].rotation = Vector3(0.25, wag * 0.8, 0)
	_jaw.rotation.x = 0.12 + (0.10 * absf(sin(time * 3.2)) if live else 0.0) + 0.35 * attack_kick + 0.4 * cast
	var perk := 0.10 * sin(time * 1.7) if live else 0.0
	_ear_l.rotation = Vector3(-0.35 * walk, 0, perk)
	_ear_r.rotation = Vector3(-0.35 * walk, 0, 0.6 * perk)
	for i in 4:
		# A trot: the legs move in crossed pairs.
		var beat := gait_phase + (0.0 if i == 0 or i == 3 else PI)
		var lift := maxf(0.0, cos(beat)) * walk
		_legs[i].rotation = Vector3(-0.55 * sin(beat) * walk - 0.25 * lift, 0, 0)
		_shins[i].rotation = Vector3(0.75 * lift, 0, 0)
	if form >= 2:
		# The star on the line only shows while it is thrown.
		var out := cast if cast_key == "E" else 0.0
		_hook.scale = Vector3.ONE * maxf(out, 0.001)
