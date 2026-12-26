extends "res://entities/models/corvid.gd"
## Murder Of Crows (Flagship), a skin for Corvid: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). Her
## eight _shells carry small crows in place of the drones.

var _cloak: Node3D  ## All forms: the feather cloak, under the collar. Turn x to blow it back (positive swings it out).
var _cloak_l: Node3D  ## All forms: its sides, over the arms. rotation.z lifts the left one with a positive turn, the right one with a negative.
var _cloak_r: Node3D
var _cloak_low: Node3D  ## All forms: the lower half of each, a joint of its own (a child of the upper half; the same turns).
var _cloak_low_l: Node3D
var _cloak_low_r: Node3D
var _sleeve_l: Node3D  ## All forms: the feathers round each cuff. Scale or turn x to ruffle them.
var _sleeve_r: Node3D
var _crows: Array[Node3D] = []  ## Form 2 on: six crows that come out of the cloak. Each pivot is the middle of the bird, which faces +Z.
var _crow_wings: Array[Node3D] = []  ## Form 2 on: their wings, left then right for each bird. Turn z to flap (left up: positive).
var _crown: Node3D  ## Form 3: the crown. It falls off when she dies.
var _hood: Node3D  ## All forms: the hood, which lands empty on the ground when she dies.

## Where the six crows are: behind her left and right shoulder, at the hips, and low behind.
const CROWS := [Vector3(0.42, 0.98, -0.16), Vector3(-0.42, 0.92, -0.2), Vector3(0.5, 0.42, -0.22),
		Vector3(-0.52, 0.34, -0.16), Vector3(0.24, 0.08, -0.5), Vector3(-0.22, 0.2, -0.54)]
const TURNS := [Vector3(-0.35, 0.5, 0), Vector3(-0.25, -0.6, 0), Vector3(-0.1, 0.9, 0), Vector3(-0.2, -0.8, 0), Vector3(0.15, 0.3, 0), Vector3(-0.3, -0.35, 0)]


func _build() -> void:
	super()
	_hood = pivot(Vector3.ZERO, head)
	_crown = pivot(Vector3(0, 0.15, -0.015), head)
	_cloak = pivot(Vector3(0, 0.6, -0.13), torso)
	_cloak_l = pivot(Vector3(0.14, 0.66, -0.02), torso)
	_cloak_r = pivot(Vector3(-0.14, 0.66, -0.02), torso)
	_cloak_low = pivot(Vector3(0, -0.45, -0.15), _cloak)
	_cloak_low_l = pivot(Vector3(0.15, -0.5, 0), _cloak_l)
	_cloak_low_r = pivot(Vector3(-0.15, -0.5, 0), _cloak_r)
	_sleeve_l = pivot(Vector3(0, -0.32, 0), arm_l)
	_sleeve_r = pivot(Vector3(0, -0.32, 0), arm_r)
	for i in 6:
		var c := pivot(CROWS[i], torso)
		c.rotation = TURNS[i]
		_crows.append(c)
		for side in [1.0, -1.0]:
			_crow_wings.append(pivot(Vector3(0.025 * side, 0.02, 0.0), c))
