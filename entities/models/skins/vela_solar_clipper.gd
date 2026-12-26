extends "res://entities/models/vela.gd"
## Solar Clipper, a skin for Vela: a rowboat with one sail, a clipper under gold
## canvas, then a ship of light. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins). The sails themselves hang on _sails.

var _sail_tips: Array[Node3D] = []  ## Every form: the outer half of each sail, on _sails: right, then left. Turn on z to fold it.
var _boat: Node3D  ## Form 1: the rowboat on her back and its oars.
var _coat_l: Node3D  ## Forms 2 and 3: the two front skirts of the coat, at the belt.
var _coat_r: Node3D
var _coat_back: Node3D  ## Forms 2 and 3: its back skirt.
var _pennants: Array[Node3D] = []  ## Forms 2 and 3: long pennants from the mast: left, right.
var _pennant_ends: Array[Node3D] = []  ## Forms 2 and 3: the outer half of each.
var _sunrise: Node3D  ## Form 3: the half sun behind her shoulders. Turns about Z.
var _plume: Node3D  ## Form 2 and 3: what flies from the hat or helmet.


func _build() -> void:
	super()
	for i in _sails.size():
		_sail_tips.append(pivot(Vector3(-0.24 if i == 0 else 0.24, 0.24, 0), _sails[i]))
	_boat = pivot(Vector3(0, 0.4, -0.2), torso)
	_coat_l = pivot(Vector3(0.1, 0.08, 0.02), hips)
	_coat_r = pivot(Vector3(-0.1, 0.08, 0.02), hips)
	_coat_back = pivot(Vector3(0, 0.08, -0.13), hips)
	for s: float in [1.0, -1.0]:
		_pennants.append(pivot(Vector3(0.05 * s, 0.94, -0.22), torso))
		_pennant_ends.append(pivot(Vector3(0.1 * s, -0.14, -0.26), _pennants[-1]))
	_sunrise = pivot(Vector3(0, 0.62, -0.2), torso)
	_plume = pivot(Vector3(0, 0.16, -0.12), head)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - ease01(death_t / 0.6) if dying else 1.0
	var spell := cast_env() * live if cast_pulse > 0.0 else 0.0
	var lag := sin(gait_phase - 0.7) * move_blend
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		_sail_tips[i].rotation = Vector3(0, s * (0.06 * sin(time * 2.0 + i) - 0.12 * spell), s * 0.9 * (1.0 - live))
		var p := 1.0 if i == 0 else -1.0
		_pennants[i].rotation = Vector3(0.10 * sin(time * 2.3 + i) + 0.25 * move_blend, p * 0.12 * sin(time * 1.7 + i), 0.06 * sin(time * 1.4 + i))
		_pennant_ends[i].rotation = Vector3(0.18 * sin(time * 2.3 + i - 1.0) + 0.15 * move_blend, p * 0.18 * sin(time * 1.7 + i - 1.0), 0)
	_boat.rotation = Vector3(0, 0, 0.03 * sin(time * 1.3) + 0.04 * lag)
	_coat_back.rotation = Vector3(0.05 + 0.3 * move_blend + 0.04 * sin(time * 1.3), 0, 0.05 * lag)
	_coat_l.rotation = Vector3(-0.03 - 0.05 * lag, 0, 0.04 + 0.03 * sin(time * 1.1))
	_coat_r.rotation = Vector3(-0.03 + 0.05 * lag, 0, -0.04 - 0.03 * sin(time * 1.1))
	_sunrise.rotation.z = 0.05 * sin(time * 0.6)
	_plume.rotation = Vector3(0.10 * sin(time * 1.8) + 0.2 * move_blend, 0, 0.08 * sin(time * 1.3))
