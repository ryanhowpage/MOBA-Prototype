extends "res://entities/models/lumen.gd"
## Guardian Angel, a skin for Lumen, in three forms: a paper ornament, a
## porcelain angel, an angel of light. The default's _fins are the first pair of
## wings. Pivots of its own, for the animators (a form that has nothing on one
## leaves it empty):
##   _up[i], _low[i]   form 3: the wings above and below the first pair (right,
##                then left, like _fins), from their roots; rotation.z flaps
##   _halo        the halo over it: a ring, a gold hoop with rays
##   _hands       form 3: the halo of eight hands behind it; turn it round Z
##   _gown        the gown under it, from its waist

var _up: Array[Node3D] = []
var _low: Array[Node3D] = []
var _halo: Node3D
var _hands: Node3D
var _gown: Node3D


func _build() -> void:
	super()
	for side in [-1.0, 1.0]:
		_up.append(pivot(Vector3(0.24 * side, 0.22, -0.20), _drone))
		_low.append(pivot(Vector3(0.26 * side, -0.20, -0.18), _drone))
	_halo = pivot(Vector3(0, 0.56, -0.04), _drone)
	_hands = pivot(Vector3(0, 0.06, -0.30), _drone)
	_gown = pivot(Vector3(0, -0.24, 0), _drone)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var beat := sin(time * 2.4 - 0.5)
	var open := 0.35 * cast_pulse + 0.18 * attack_kick
	for i in 2:
		var q := -1.0 if i == 0 else 1.0
		_fins[i].rotation.z += q * (0.10 * beat + 0.6 * open)
		_up[i].rotation.z = q * (0.08 * sin(time * 2.4 - 0.1) + open)
		_low[i].rotation.z = q * (0.10 * sin(time * 2.4 - 0.9) + 0.5 * open)
	_halo.rotation = Vector3(0.05 * sin(time * 1.1), 0, 0.05 * cos(time * 1.3))
	_hands.rotation.z = 0.25 * time
	_gown.rotation = Vector3(0.35 * move_blend + 0.05 * sin(time * 1.6), 0, 0.05 * sin(time * 1.2))
