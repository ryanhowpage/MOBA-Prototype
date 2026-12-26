extends "res://entities/models/ion.gd"
## Plasma Peacock, a skin for Ion: pivots of its own. The mesh hangs on them
## (tools/voyager_meshes/skins/ion_plasma_peacock.py).

## The whole fan of tail feathers, at the small of the back. rotation.x tips
## it forward (positive) or lays it back (negative).
var _fan: Node3D
## The nine long feathers, each with a short one in front of it, from his
## right over the top to his left. They rest spread: set every rotation.z to 0
## to shut the fan, or move one down to drop it.
var _feathers: Array[Node3D] = []
var _crest: Node3D  ## The seven plumes on top of the hood.
var _train: Node3D  ## The feathers that hang down the front of the robe, at the belt.

const SPREAD := 25.0  ## Degrees between two long feathers.


func _build() -> void:
	super()
	_fan = pivot(Vector3(0, 0.4, -0.25), torso)
	for i in 9:
		var f := pivot(Vector3.ZERO, _fan)
		f.rotation.z = deg_to_rad(SPREAD * (4 - i))
		_feathers.append(f)
	_crest = pivot(Vector3(0, 0.33, -0.02), head)
	_train = pivot(Vector3(0, 0.1, 0.2), hips)


func _pose(delta: float) -> void:
	super(delta)
	if dying:
		return
	# Until the animation pass: the fan breathes, ripples and snaps wide on a cast.
	var show := cast_env()
	_fan.rotation = Vector3(-0.1 - 0.2 * move_blend + 0.14 * show, 0, 0.02 * sin(time * 0.9))
	for i in _feathers.size():
		var side := float(4 - i)
		var open := 0.93 + 0.07 * show - 0.16 * move_blend + 0.012 * sin(time * 1.5)
		_feathers[i].rotation.z = deg_to_rad(SPREAD * side) * open + 0.018 * sin(time * 2.1 + i * 0.8)
	_crest.rotation.x = -0.16 * move_blend + 0.05 * sin(time * 2.3) + 0.2 * attack_kick
	_train.rotation.x = -0.28 * move_blend * absf(sin(gait_phase)) + 0.02 * sin(time * 1.6)
