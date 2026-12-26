extends "res://entities/models/beepis.gd"
## Night Express Mail, a skin for Beepis, in three forms: a postal flyer, a
## sleigh pulled by paper cranes, a comet with the mail behind it. Pivots of its
## own, for the animators (a form that has nothing on one leaves it empty):
##   _scarf       the loose ends of the scarf, from the back of the neck
##   _lantern     form 1: the lantern on its pole, hanging over the left shoulder
##   _wing_l, _wing_r   the wings on his back, from their roots; rotation.z flaps
##   _cranes[i]   form 2: a paper crane ahead of each shoulder (left, right) with
##                its ribbon; move the whole bird with it
##   _crane_wings[i]    its two wings (left of 0, right of 0, left of 1, right of
##                1), from the root; rotation.z flaps
##   _letters     form 3: six bright letters on a ring round him; turn it round Y

var _scarf: Node3D
var _lantern: Node3D
var _wing_l: Node3D
var _wing_r: Node3D
var _cranes: Array[Node3D] = []
var _crane_wings: Array[Node3D] = []
var _letters: Node3D


func _build() -> void:
	super()
	_scarf = pivot(Vector3(0, 0.71, -0.13), _torso)
	_lantern = pivot(Vector3(0.36, 1.0, -0.06), _torso)
	_wing_l = pivot(Vector3(0.10, 0.60, -0.30), _torso)
	_wing_r = pivot(Vector3(-0.10, 0.60, -0.30), _torso)
	for side in [1.0, -1.0]:
		var crane := pivot(Vector3(0.52 * side, 0.84, 0.24), _torso)
		_cranes.append(crane)
		for s in [1.0, -1.0]:
			_crane_wings.append(pivot(Vector3(0.022 * s, 0.03, 0), crane))
	_letters = pivot(Vector3(0, 0.40, -0.05), _torso)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var trail := gait_wave(-0.84)
	_scarf.rotation = Vector3(0.10 * sin(time * 2.1) + 0.45 * move_blend + 0.12 * trail, 0.08 * sin(time * 1.3), 0)
	_lantern.rotation = Vector3(0.22 * trail - 0.25 * attack_kick, 0, 0.10 * sin(time * 1.7))
	var beat := 0.05 * sin(time * 2.0) - 0.10 * cast_pulse
	_wing_l.rotation.z = beat
	_wing_r.rotation.z = -beat
	for i in _cranes.size():
		var t := time * 2.6 + i * 1.9
		_cranes[i].position.y = 0.84 + 0.030 * sin(t - 0.9)
		_cranes[i].rotation = Vector3(0.10 * move_blend, 0, 0.05 * sin(time * 1.1 + i))
		for s in 2:
			_crane_wings[i * 2 + s].rotation.z = (0.34 * sin(t) + 0.08) * (1.0 if s == 0 else -1.0)
	_letters.rotation = Vector3(0.10 * sin(time * 0.7), time * 0.7, 0.16)
