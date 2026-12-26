extends "res://entities/models/astronaut.gd"
## Moon Landing (Flagship), a skin for Astronaut: a school play costume, a
## flight suit, then a suit of moonlight. The tether, pack and glove move as
## they always do. Pivots of its own, for the animators:
##   _cape             the flag on its pole (form 2) and the moonlight cape (form 3): rotation.x swings it back
##   _cape_low         its lower half, a joint of _cape: rotation.x curls the hem
##   _star_l, _star_r  stars on strings from the shoulders (forms 1 and 3): they hang and swing
##   _crown            the crater crown and the crescent behind the head (form 3, on the head)
##   _earth            the marble of an Earth that floats beside him (form 3)

const EARTH := Vector3(0.55, 1.0, 0.06)

var _cape: Node3D
var _cape_low: Node3D
var _star_l: Node3D
var _star_r: Node3D
var _crown: Node3D
var _earth: Node3D


func _build() -> void:
	super()
	_cape = pivot(Vector3(0, 0.76, -0.19), torso)
	_cape_low = pivot(Vector3(0, -0.5, -0.09), _cape)
	_star_l = pivot(Vector3(0.245, 0.64, -0.215), torso)
	_star_r = pivot(Vector3(-0.245, 0.64, -0.215), torso)
	_crown = pivot(Vector3(0, 0.09, 0), head)
	_earth = pivot(EARTH, torso)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var gust := 0.05 * sin(time * 1.9) + 0.03 * sin(time * 3.1)
	_cape.rotation = Vector3(0.34 * move_blend + 0.22 * cast + gust * 0.6 + 0.05, 0, 0.04 * sin(time * 1.3) - 0.05 * step)
	_cape_low.rotation.x = 0.30 * move_blend + 0.10 * sin(time * 2.4 - 0.8) + 0.18 * cast
	for q: Array in [[_star_l, 0.0], [_star_r, 1.7]]:
		var s := sin(time * 2.6 + float(q[1]))
		(q[0] as Node3D).rotation = Vector3(0.16 * s + 0.5 * move_blend + 0.3 * cast, 0.5 * sin(time * 1.1 + float(q[1])), 0.12 * cos(time * 2.2 + float(q[1])))
	_earth.position = EARTH + Vector3(0.03 * sin(time * 0.9), 0.045 * sin(time * 1.4), 0.05 * cos(time * 0.9))
	_earth.rotation = Vector3(0.3, time * 0.5, 0)
