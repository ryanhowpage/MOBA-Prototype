extends "res://entities/models/truss.gd"
## Toy Blocks, a skin for Truss: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _blocks: Array[Node3D] = []  ## The four big bricks of the tower, from the bottom.


func _build() -> void:
	super()
	for y in [0.08, 0.27, 0.46, 0.65]:
		_blocks.append(pivot(Vector3(0, y, -0.1), _frame))
