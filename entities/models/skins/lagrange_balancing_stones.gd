extends "res://entities/models/lagrange.gd"
## Balancing Stones, a skin for Lagrange. The pivots hold parts of the skin's
## mesh (tools/voyager_meshes/skins/lagrange_balancing_stones.py) and rest at
## zero turn. Each stone turns round its own middle.

var _core: Array[Node3D] = []  ## The body's three stones: belly, ribs, shoulders.
var _stack: Array[Node3D] = []  ## The three stones over the face stone, bottom to top.
var _tree: Node3D  ## The ledge at the back with the bonsai; its foot is the stone's middle.


func _build() -> void:
	super()
	for y in [0.17, 0.385, 0.62]:
		_core.append(pivot(Vector3(0, y, 0), torso))
	for y in [0.225, 0.352, 0.452]:
		_stack.append(pivot(Vector3(0, y, 0), head))
	_tree = pivot(Vector3(0.1, 0.86, -0.3), torso)
