extends "res://entities/models/goobler.gd"
## Swamp Thing, a skin for Goobler: a walking heap of moss with a frog on top.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _frog: Node3D  ## The frog and the lily pad it sits on, on top of the cowl.
var _moss: Node3D  ## Fronds hanging from the shoulders, front and back.
var _skirt_f: Node3D  ## Fronds hanging from the belt in front ...
var _skirt_b: Node3D  ## ... and behind.
var _reeds_l: Node3D  ## Cattails and grass standing behind his left shoulder ...
var _reeds_r: Node3D  ## ... and his right.
const MARSH := Color(0.8, 1.0, 0.36)


func _build() -> void:
	super()
	_frog = pivot(Vector3(0, 0.262, 0.0), head)
	_moss = pivot(Vector3(0, 0.7, 0.0), torso)
	_skirt_f = pivot(Vector3(0, 0.09, 0.2), hips)
	_skirt_b = pivot(Vector3(0, 0.09, -0.2), hips)
	_reeds_l = pivot(Vector3(0.23, 0.42, -0.4), torso)
	_reeds_r = pivot(Vector3(-0.23, 0.42, -0.4), torso)


func _pose(delta: float) -> void:
	super(delta)
	# Eyes and marsh gas keep the swamp's color whatever he casts.
	_crack_mat.emission = MARSH
	_crack_mat.albedo_color = MARSH
	_jet_mat.emission = MARSH
	_jet_mat.albedo_color = MARSH
