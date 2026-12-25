extends "res://entities/models/corona.gd"
## Sun Eater, a skin for Corona: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _crown: Node3D  ## The ring of gold rays (Black Hole: the upright ring).
var _cape: Node3D  ## The cape.
var _ring_a: Node3D  ## Black Hole: the tilted rings round her head.
var _ring_b: Node3D  ## Black Hole: the ring round her waist.


func _build() -> void:
	super()
	_crown = pivot(Vector3(0, 0.08, -0.2), head)
	_cape = pivot(Vector3(0, 0.72, -0.24), torso)
	_ring_a = pivot(Vector3(0, 0.1, 0), head)
	_ring_b = pivot(Vector3(0, 0.15, 0), torso)
