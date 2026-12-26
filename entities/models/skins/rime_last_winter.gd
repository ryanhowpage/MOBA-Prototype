extends "res://entities/models/rime.gd"
## Last Winter, a skin for Rime, in three forms: a sleeper in his pod, ice for
## armor, the winter dragon. Pivots of its own, for the animators (a form that
## has nothing on one leaves it empty):
## The pod's shell on his back (whole in form 1, burst in form 2) is part of
## _torso.
##   _clock       form 1 and 2: the alarm clock on his chest; shake it round Z
##   _wing_l, _wing_r   form 3: the dragon's wings, from the shoulder blades:
##                rotation.y folds them back, rotation.z lifts them
##   _tip_l, _tip_r     their outer halves, from the wrist
##   _jaw         form 3: the dragon's upper skull over the helmet, from the back
##                of the head; rotation.x opens it
##   _tail        form 3: the short tail of ice, from the hips
## For the recall: props["wings"], with props["wings/l"] and props["wings/r"].

var _clock: Node3D
var _wing_l: Node3D
var _wing_r: Node3D
var _tip_l: Node3D
var _tip_r: Node3D
var _jaw: Node3D
var _tail: Node3D


func _build() -> void:
	super()
	_clock = pivot(Vector3(0, 0.50, 0.26), torso)
	_wing_l = pivot(Vector3(0.13, 0.60, -0.26), torso)
	_wing_r = pivot(Vector3(-0.13, 0.60, -0.26), torso)
	_tip_l = pivot(Vector3(0.40, 0.44, -0.10), _wing_l)
	_tip_r = pivot(Vector3(-0.40, 0.44, -0.10), _wing_r)
	_jaw = pivot(Vector3(0, 0.06, -0.10), head)
	_tail = pivot(Vector3(0, 0.02, -0.20), torso)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var heave := sin(time * 1.2)
	var swing := gait_wave(-0.6)
	var open := 0.35 * cast_env() if cast_pulse > 0.0 else 0.0
	_wing_l.rotation = Vector3(0, 0.10 * heave + 0.25 * move_blend - open, 0.05 * heave + 0.5 * open)
	_wing_r.rotation = Vector3(0, -_wing_l.rotation.y, -_wing_l.rotation.z)
	_tip_l.rotation = Vector3(0, 0, 0.08 * sin(time * 1.2 - 0.7) + 0.4 * open)
	_tip_r.rotation = -_tip_l.rotation
	_jaw.rotation.x = -0.03 - 0.03 * heave - 0.25 * open - 0.12 * attack_kick
	_tail.rotation = Vector3(0.08 * swing, 0.14 * sin(time * 0.9) + 0.15 * swing, 0)
