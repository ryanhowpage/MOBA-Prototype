extends "res://entities/models/knell.gd"
## Thousand Lanterns, a skin for Knell in three forms: One Lantern, The River,
## All Of Them. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/knell_thousand_lanterns.py) and rest at zero turn
## unless the line says otherwise. The first small lantern, on her left
## shoulder in every form, is Knell's own `_lantern`; the bell is `_bell`.

var _fan: Node3D  ## Form 3: the tail of lanterns behind her shoulders. Scale it to open it, turn x to lay it back. Empty in forms 1 and 2.
var _ribs: Array[Node3D] = []  ## Form 3: its five ribs, from her left (0) over the middle (2) to her right (4). Each rests with its own z turn and grows along +Y: turn z to spread or fold.
var _lights: Array[Node3D] = []  ## Hanging lanterns in three groups, left (0), right (1) and back (2): turn x and z to swing, scale to let them go out. Form 1: a small paper charm at each hip. Form 2: the lanterns that float on her hem. Form 3: the rows of lanterns on her robe.
var _robe_l: Node3D  ## The left side of the over-robe (every form): turn z to lift it (positive), x to swing.
var _robe_l_low: Node3D  ## Its lower half.
var _robe_r: Node3D  ## The right side: turn z to lift it (negative), x to swing.
var _robe_r_low: Node3D  ## Its lower half.
var _robe_back: Node3D  ## The back of the over-robe (the traveling cloak in form 1): turn x to lift it (positive), z to swing.
var _robe_back_low: Node3D  ## Its lower half.
var _ribbon: Node3D  ## The ribbons of her hat, from the back of its brim (a hat in forms 1 and 2, a gold hair-pin crown on the hood in form 3): turn x and z.

const RIB_AT := [68.0, 34.0, 0.0, -34.0, -68.0]


func _build() -> void:
	super()
	_fan = pivot(Vector3(0, 0.40, -0.23), torso)
	for i in 5:
		var r := pivot(Vector3.ZERO, _fan)
		r.rotation.z = deg_to_rad(-RIB_AT[i])
		_ribs.append(r)
	_robe_l = pivot(Vector3(0.18, 0.11, 0), hips)
	_robe_l_low = pivot(Vector3(0.10, -0.42, 0), _robe_l)
	_robe_r = pivot(Vector3(-0.18, 0.11, 0), hips)
	_robe_r_low = pivot(Vector3(-0.10, -0.42, 0), _robe_r)
	_robe_back = pivot(Vector3(0, 0.11, -0.15), hips)
	_robe_back_low = pivot(Vector3(0, -0.42, -0.10), _robe_back)
	_lights.append(pivot(Vector3(0.20, 0.08, 0.02), hips))
	_lights.append(pivot(Vector3(-0.20, 0.08, 0.02), hips))
	_lights.append(pivot(Vector3(0, 0.08, -0.17), hips))
	_ribbon = pivot(Vector3(0, 0.27, -0.16), head)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var lag := sin(gait_phase - 0.7) * stride_scale
	var breath := sin(time * 1.5)
	var stir := maxf(attack_kick, _ring_w)
	_fan.rotation = Vector3(-0.05 - 0.12 * move_blend, 0, 0.03 * lag)
	_fan.scale = Vector3.ONE * (1.0 + 0.02 * breath + 0.05 * stir)
	for i in 5:
		_ribs[i].rotation.z = deg_to_rad(-RIB_AT[i]) * (1.0 + 0.04 * breath - 0.10 * move_blend) + 0.02 * sin(time * 1.9 - i)
	_robe_l.rotation = Vector3(0.10 * move_blend + 0.10 * lag, 0, 0.03 + 0.02 * breath)
	_robe_r.rotation = Vector3(0.10 * move_blend - 0.10 * lag, 0, -0.03 - 0.02 * breath)
	_robe_back.rotation = Vector3(0.04 + 0.15 * move_blend + 0.02 * breath, 0, 0.05 * lag)
	_robe_l_low.rotation = Vector3(0.08 * lag, 0, 0.03 * breath)
	_robe_r_low.rotation = Vector3(-0.08 * lag, 0, -0.03 * breath)
	_robe_back_low.rotation = Vector3(0.09 * move_blend + 0.03 * breath, 0, 0.07 * lag)
	# They hang on the cloth, so they go where it goes.
	_lights[0].rotation = _robe_l.rotation
	_lights[1].rotation = _robe_r.rotation
	_lights[2].rotation = _robe_back.rotation
	_ribbon.rotation = Vector3(0.25 * move_blend + 0.08 * sin(time * 2.2), 0, 0.10 * lag + 0.05 * breath)
