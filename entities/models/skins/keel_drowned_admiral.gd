extends "res://entities/models/keel.gd"
## Drowned Admiral, a skin for Keel: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## The hat, its badge and starfish.
var _beard: Array[Node3D] = []  ## The tentacles, two on each: right, middle, left.
## What it brings out for its recall and death (SkinProps), hidden until then.
var props := {}


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.13, 0.03), head)
	for x in [-0.07, 0.0, 0.07]:
		_beard.append(pivot(Vector3(x, -0.08, 0.15), head))


func setup(champion_tint: Color, team_col: Color) -> void:
	super(champion_tint, team_col)
	props = SkinProps.add(self)
