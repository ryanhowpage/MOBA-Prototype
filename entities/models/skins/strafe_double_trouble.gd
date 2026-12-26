extends "res://entities/models/strafe.gd"
## Double Trouble (Flagship), a skin for Strafe: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## All forms: the hat. It lands on the last card when she dies.
var _coat_l: Node3D  ## All forms: the coat's skirts, left and right of the split at the back. Turn x to blow one back (positive swings it out).
var _coat_r: Node3D
var _coat_low_l: Node3D  ## All forms: the lower half of each skirt, a joint of its own (a child of the upper half; the same turns).
var _coat_low_r: Node3D
var _sack: Node3D  ## Form 1: the money sack over her shoulder.
var _fan: Node3D  ## Form 3: the wheel of six guns behind her. Turns on rotation.z.
var _guns: Array[Node3D] = []  ## Form 3: the six guns, in firing order round the wheel, muzzles out. Move one along its own -Y to kick it back.
var _cards: Node3D  ## Form 2 on: the five cards that hang over her left shoulder.

const WHEEL := 0.4


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.12, 0), head)
	_coat_l = pivot(Vector3(0.09, 0.16, -0.1), torso)
	_coat_r = pivot(Vector3(-0.09, 0.16, -0.1), torso)
	_coat_low_l = pivot(Vector3(0.1, -0.36, -0.06), _coat_l)
	_coat_low_r = pivot(Vector3(-0.1, -0.36, -0.06), _coat_r)
	_sack = pivot(Vector3(0.05, 0.5, -0.16), torso)
	_fan = pivot(Vector3(0, 0.56, -0.34), torso)
	for i in 6:
		var g := pivot(Vector3.ZERO, _fan)
		var a := TAU * (i + 0.5) / 6.0
		g.position = Vector3(sin(a), cos(a), 0) * WHEEL
		g.rotation.z = -a
		_guns.append(g)
	_cards = pivot(Vector3(0.3, 0.86, -0.1), torso)
