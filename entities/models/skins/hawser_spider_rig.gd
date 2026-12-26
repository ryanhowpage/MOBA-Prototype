extends "res://entities/models/hawser.gd"
## Spider Rig, a skin for Hawser: pivots and idle moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## The eight cable legs on her back, top pair first, left (even) then right.
## Each is three joints: _legs8 at the root, _knees8 at the top of the arch and
## _tips8 where the foot starts. rotation.z curls one in (left: negative).
var _legs8: Array[Node3D] = []
var _knees8: Array[Node3D] = []
var _tips8: Array[Node3D] = []
var _abdomen: Node3D  ## The spider's body behind her. rotation.x lifts it (positive).
var _fang_l: Node3D  ## Jaws under the mask. rotation.z opens one (left: positive).
var _fang_r: Node3D

## Root, knee and ankle of each left leg.
const LEGS := [
	[Vector3(0.075, 0.655, -0.3), Vector3(0.3, 1.2, -0.36), Vector3(0.52, 1.1, -0.25)],
	[Vector3(0.095, 0.605, -0.32), Vector3(0.46, 1.02, -0.38), Vector3(0.8, 0.86, -0.26)],
	[Vector3(0.095, 0.545, -0.33), Vector3(0.52, 0.78, -0.4), Vector3(0.9, 0.54, -0.28)],
	[Vector3(0.08, 0.49, -0.32), Vector3(0.46, 0.54, -0.4), Vector3(0.8, 0.22, -0.3)],
]


func _build() -> void:
	super()
	for leg in LEGS:
		for s: float in [1.0, -1.0]:
			var flip := Vector3(s, 1, 1)
			var root := pivot(leg[0] * flip, torso)
			var knee := pivot((leg[1] - leg[0]) * flip, root)
			_legs8.append(root)
			_knees8.append(knee)
			_tips8.append(pivot((leg[2] - leg[1]) * flip, knee))
	_abdomen = pivot(Vector3(0, 0.44, -0.27), torso)
	_fang_l = pivot(Vector3(0.05, -0.06, 0.17), head)
	_fang_r = pivot(Vector3(-0.05, -0.06, 0.17), head)


func _pose(delta: float) -> void:
	super(delta)
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var flare := maxf(attack_kick, cast)
	for i in _legs8.size():
		var s := 1.0 if i % 2 == 0 else -1.0
		var wave := sin(time * 1.3 + i * 1.1)
		var walk := sin(time * 9.0 + i * 1.7) * move_blend
		_legs8[i].rotation = Vector3(0.05 * walk, 0, s * (0.035 * wave + 0.1 * flare))
		_knees8[i].rotation = Vector3(0.06 * walk, 0, s * (0.04 * wave + 0.07 * walk + 0.14 * flare))
		# Now and then one foot taps the air, feeling for the line.
		var tap := pow(maxf(sin(time * 0.9 + i * 2.3), 0.0), 20.0) * absf(sin(time * 11.0))
		_tips8[i].rotation = Vector3(0, 0, s * (0.06 * wave + 0.1 * walk + 0.25 * tap - 0.1 * flare))
	_abdomen.rotation = Vector3(0.05 * sin(time * 1.1) - 0.1 * move_blend, 0.05 * sin(time * 0.7), 0)
	var chew := 0.5 + 0.5 * sin(time * 2.6)
	_fang_l.rotation.z = 0.1 * chew + 0.35 * flare
	_fang_r.rotation.z = -0.1 * chew - 0.35 * flare
