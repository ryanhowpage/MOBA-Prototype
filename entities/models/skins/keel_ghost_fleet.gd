extends "res://entities/models/keel.gd"
## Ghost Fleet, a Flagship skin for Keel. First a young deckhand, then an
## admiral with torn sails for a cape, then the figurehead of a ghost fleet
## with three thin masts behind him. The anchor stays on _anchor.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins); each
## form fills only its own.

## The masts' feet, in the torso's space: middle, his left, his right. The outer
## two lean out by SPLAY.
const MASTS := [Vector3(0, 0.12, -0.34), Vector3(0.27, 0.12, -0.28), Vector3(-0.27, 0.12, -0.28)]
const SPLAY := 0.20

var _hat: Node3D  ## The sailor's cap, the bicorne, then the figurehead's crown.
var _scarf: Node3D  ## Form 1: the ends of his neckerchief, at the throat.
var _sail: Node3D  ## Form 2: the sail he wears for a cape, on its yard, and the lower half of it.
var _sail_low: Node3D
var _masts: Array[Node3D] = []  ## Form 3: three masts. Each leans from its foot.
var _canvas: Array[Node3D] = []  ## Their sails, at the top yard. rotation.x fills them.
var _flag: Node3D  ## Form 3: the pennant on the middle mast. rotation.y swings it.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.10, 0.0), head)
	_scarf = pivot(Vector3(0, 0.60, 0.15), torso)
	_sail = pivot(Vector3(0, 0.66, -0.20), torso)
	_sail_low = pivot(Vector3(0, -0.52, -0.04), _sail)
	for at: Vector3 in MASTS:
		var m := pivot(at, torso)
		m.rotation.z = -SPLAY * signf(at.x)
		_masts.append(m)
		_canvas.append(pivot(Vector3(0, 1.0 if at.x == 0.0 else 0.78, 0), m))
	_flag = pivot(Vector3(0, 1.17, 0), _masts[0])


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - smoothstep(0.0, 0.5, death_t) if dying else 1.0
	var walk := minf(stride_scale, 1.0)
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	_hat.rotation = Vector3(0.03 * sin(time * 1.2) + 0.05 * walk * sin(gait_phase * 2.0), 0, 0.02 * sin(time * 0.8)) * live
	_scarf.rotation = Vector3(-0.08 * sin(time * 1.9) - 0.22 * walk, 0, 0.12 * sin(time * 1.4)) * live
	_sail.rotation = Vector3(0.05 + 0.22 * move_blend + 0.04 * sin(time * 1.3) + 0.18 * cast + 0.12 * attack_kick, 0, 0.05 * walk * sin(gait_phase)) * live
	_sail_low.rotation = Vector3(0.10 * sin(time * 1.3 - 0.8) + 0.20 * move_blend + 0.20 * cast, 0, 0.06 * walk * sin(gait_phase - 0.7)) * live
	for i in _masts.size():
		var swell := sin(time * 0.9 - 0.5 * i)
		_masts[i].rotation = Vector3(0.03 * swell + 0.08 * walk, 0, 0.035 * sin(time * 0.7 - 0.6 * i) - 0.03 * walk * sin(gait_phase)) * live
		_masts[i].rotation.z -= SPLAY * signf(MASTS[i].x)
		_canvas[i].rotation = Vector3(0.05 * sin(time * 1.4 - 0.8 * i) + 0.16 * cast, 0, 0) * live
	_flag.rotation = Vector3(0, 0.35 * sin(time * 2.2), 0) * live
