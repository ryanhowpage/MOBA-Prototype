extends "res://entities/models/oort.gd"
## Long Winter, a skin for Oort, in three forms: a trapper, the same trapper
## with icicles for a crown, the frost king. Pivots of its own, for the
## animators (a form that has nothing on one leaves it empty):
##   _flap_l, _flap_r   form 1: the ear flaps of the fur hat, from the brow
##   _cape        all forms: short pelts, a frozen fur cape, the king's long cloak
##                (its lower half also follows her legs), from the shoulders;
##                rotation.x swings it out
##   _belt        form 3: five small comets on a ring round her hips; turn it
##                round Y
## The default's _ring carries the crossed snowshoes in form 1 and a great
## snowflake in forms 2 and 3; its _crest[0] to [3] (front to back) carry the
## crown's spikes in forms 2 and 3 and nothing in form 1. For the recall and the
## death: props["drift"], props["shoot"].

var _flap_l: Node3D
var _flap_r: Node3D
var _cape: Node3D
var _belt: Node3D


func _build() -> void:
	super()
	_flap_l = pivot(Vector3(0.20, 0.06, 0), head)
	_flap_r = pivot(Vector3(-0.20, 0.06, 0), head)
	_cape = pivot(Vector3(0, 0.68, -0.22), torso)
	_belt = pivot(Vector3(0, 0.10, 0), hips)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var drag := gait_wave(-0.94)
	_flap_l.rotation = Vector3(0.18 * drag, 0, 0.10 + 0.07 * sin(time * 1.9))
	_flap_r.rotation = Vector3(-0.18 * drag, 0, -0.10 - 0.07 * sin(time * 1.9 + 0.6))
	_cape.rotation = Vector3(0.22 * move_blend + 0.05 * drag + 0.03 * sin(time * 1.3) - 0.5 * torso.rotation.x, 0, 0.04 * drag)
	_belt.rotation = Vector3(0.14 + 0.05 * sin(time * 0.6), time * 0.8 + 2.0 * cast_pulse, 0.10)
