extends "res://entities/models/bivouac.gd"
## Last Campfire (Flagship), a skin for Bivouac: a camper alone with a lantern,
## then a storyteller among shadow animals, then the bear itself. For the
## animators, all there in every form:
##   _lantern      the lantern, in every form (it hangs over the left shoulder)
##   _tarp         the bedroll under the pack (form 1)
##   _cloak        the storyteller's cloak (form 2), on the torso: rotation.x lifts it
##   _shades[0..4] hare, stag, bear, wolf and owl (form 2), on the torso, in a half
##                 circle behind; each stands on its own feet: rotation.x bows it,
##                 position lets it wander, scale shrinks it away
##   _bear         the bear's back (form 3), on the torso: rotation.x lifts it, scale swells it
##   _bear_head    its head, a hood on the camper's own head (form 3): rotation.x nods
##   _bear_jaw     its lower jaw under the chin (form 3): rotation.x opens it
##   _paw_l, _paw_r its paws over the shoulders (form 3): rotation.x lifts them off

const SHADES := [114.0, 145.0, 180.0, 215.0, 246.0]
const FEET := [0.3, 0.38, 0.42, 0.38, 0.42]

var _cloak: Node3D
var _shades: Array[Node3D] = []
var _bear: Node3D
var _bear_head: Node3D
var _bear_jaw: Node3D
var _paw_l: Node3D
var _paw_r: Node3D


func _build() -> void:
	super()
	_cloak = pivot(Vector3(0, 0.7, -0.2), torso)
	for i in SHADES.size():
		_shades.append(pivot(_shade_at(i), torso))
	_bear = pivot(Vector3(0, 0.7, -0.24), torso)
	_bear_head = pivot(Vector3(0, -0.1, -0.12), head)
	_bear_jaw = pivot(Vector3(0, -0.2, -0.08), head)
	_paw_l = pivot(Vector3(0.28, 0.66, -0.26), torso)
	_paw_r = pivot(Vector3(-0.28, 0.66, -0.26), torso)


static func _shade_at(i: int) -> Vector3:
	var a := deg_to_rad(SHADES[i])
	return Vector3(0.62 * sin(a), FEET[i], 0.52 * cos(a) - 0.12)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var walk := move_blend
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var sway := sin(time * 1.6)
	_cloak.rotation = Vector3(0.05 + 0.03 * sway + 0.22 * walk + 0.12 * cast, 0, 0.03 * sin(gait_phase) * walk)
	for i in _shades.size():
		# The listeners rock with the story, and leap when it gets good.
		var beat := time * 1.9 + i * 1.7
		var jump := absf(sin(beat * 1.7)) * (0.05 * walk + 0.10 * cast)
		_shades[i].position = _shade_at(i) + Vector3(0.02 * sin(beat), jump, 0)
		_shades[i].rotation = Vector3(0.10 * walk, 0, 0.07 * sin(beat))
	var breath := sin(time * 1.1)
	_bear.scale = Vector3.ONE * (1.0 + 0.012 * breath)
	_bear.rotation.x = 0.03 + 0.02 * breath + 0.16 * walk
	_bear_head.rotation.x = 0.03 * breath - 0.14 * cast - 0.10 * attack_kick
	_bear_jaw.rotation.x = 0.03 + 0.03 * breath + 0.25 * cast + 0.12 * attack_kick
	_paw_l.rotation.x = 0.02 * breath - 0.22 * cast
	_paw_r.rotation.x = 0.02 * breath - 0.22 * cast - 0.10 * attack_kick
