extends "res://entities/models/crucible.gd"
## Bell Founder, a skin for Crucible: she wears the bells she casts.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _bell_l: Node3D  ## The bell on her left shoulder, hanging from its loop: it swings.
var _bell_r: Node3D  ## The same on her right shoulder.
var _striker: Node3D  ## The striker in her right hand, its shaft along +Y with the head on top; it turns in the fist.
var _chimes: Array[Node3D] = []  ## Five small bells hanging from the ring round her.


func _build() -> void:
	super()
	_bell_l = pivot(Vector3(0.03, 0.27, 0), arm_l)
	_bell_r = pivot(Vector3(-0.03, 0.27, 0), arm_r)
	_striker = pivot(Vector3.ZERO, hand_r)
	_striker.basis = Basis(Quaternion(Vector3.UP, Vector3(-0.42, 0.58, 0.72).normalized()))
	for i in 5:
		var a := deg_to_rad(i * 72.0)
		_chimes.append(pivot(Vector3(cos(a) * 0.9, 0, sin(a) * 0.9), _ring))
