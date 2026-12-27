extends "res://entities/models/knell.gd"
## Lily Of The Valley, a skin for Knell: a flower that walks. The pivots hold
## parts of the skin's mesh (tools/voyager_meshes/skins/knell_lily_of_the_valley.py)
## and rest at zero turn unless the line says otherwise. Her great blossom is
## Knell's own `_bell`, the blossom of light on her shoulder is `_lantern`, and
## the dew drops at her belt are `_cords_l` and `_cords_r`.

var _petals: Array[Node3D] = []  ## The six turned-up tips of her white hood, from the left of her face (0) round the back to the right (5). Each rests with its y turn facing outward: turn x forward (up to 1.6) to fold it out and up, back (to -0.9) to close the flower.
var _blossoms: Array[Node3D] = []  ## Five small white bells on the bent stem, from the top (0) down. Each hangs from its stalk: turn x and z.
var _leaf_l: Node3D  ## The long leaf at her left hip: turn z to lift it out (positive), x to swing.
var _leaf_l_low: Node3D  ## Its lower half.
var _leaf_r: Node3D  ## The long leaf at her right hip: turn z to lift it out (negative), x to swing.
var _leaf_r_low: Node3D  ## Its lower half.
var _leaf_back: Node3D  ## The leaf down her back: turn x to lift it (positive), z to swing.
var _leaf_back_low: Node3D  ## Its lower half.

const PETAL_AT := [58.0, 104.0, 150.0, 210.0, 256.0, 302.0]
## Where the small blossoms hang, in the staff's space.
const STALK_AT := [Vector3(0, 1.395, 0.215), Vector3(0.05, 1.33, 0.02), Vector3(-0.05, 1.19, 0.03), Vector3(0.05, 1.05, 0.03), Vector3(-0.05, 0.90, 0.035)]


func _build() -> void:
	super()
	for i in 6:
		var a := deg_to_rad(PETAL_AT[i])
		var p := pivot(Vector3(sin(a) * 0.205, -0.03, cos(a) * 0.205 - 0.03), head)
		p.rotation.y = a
		_petals.append(p)
	for i in 5:
		_blossoms.append(pivot(STALK_AT[i], _staff))
	_leaf_l = pivot(Vector3(0.17, 0.12, 0), hips)
	_leaf_l_low = pivot(Vector3(0.10, -0.40, 0), _leaf_l)
	_leaf_r = pivot(Vector3(-0.17, 0.12, 0), hips)
	_leaf_r_low = pivot(Vector3(-0.10, -0.40, 0), _leaf_r)
	_leaf_back = pivot(Vector3(0, 0.12, -0.14), hips)
	_leaf_back_low = pivot(Vector3(0, -0.40, -0.10), _leaf_back)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var lag := sin(gait_phase - 0.7) * stride_scale
	var breath := sin(time * 1.7)
	for i in 6:
		_petals[i].rotation.x = 0.07 * sin(time * 1.7 - i * 0.5) + 0.12 * _ring_w - 0.10 * move_blend
	for i in 5:
		var ring := attack_kick + _ring_w + (cast_env() if cast_pulse > 0.0 else 0.0)
		_blossoms[i].rotation = Vector3(0.10 * sin(time * 2.1 - i * 0.7) + 0.22 * lag, 0, 0.12 * cos(time * 1.7 - i) + 0.35 * minf(ring, 1.0) * sin(time * 11.0 - i * 0.8))
	_leaf_l.rotation = Vector3(0.10 * move_blend + 0.10 * lag, 0, 0.03 + 0.03 * breath)
	_leaf_r.rotation = Vector3(0.10 * move_blend - 0.10 * lag, 0, -0.03 - 0.03 * breath)
	_leaf_back.rotation = Vector3(0.05 + 0.16 * move_blend + 0.03 * breath, 0, 0.06 * lag)
	_leaf_l_low.rotation = Vector3(0.08 * lag, 0, 0.04 * breath)
	_leaf_r_low.rotation = Vector3(-0.08 * lag, 0, -0.04 * breath)
	_leaf_back_low.rotation = Vector3(0.08 * move_blend + 0.04 * breath, 0, 0.08 * lag)
