extends "res://entities/models/sable.gd"
## Jackal Of The Dead, a skin for Sable: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _mask: Node3D  ## The whole jackal mask.
var _apron: Node3D  ## The linen front panel.
## What it brings out for its recall and death (SkinProps), hidden until then.
var props := {}


func _build() -> void:
	super()
	_mask = pivot(Vector3(0, 0.04, 0), head)
	_apron = pivot(Vector3(0, 0.02, 0.2), hips)


func setup(champion_tint: Color, team_col: Color) -> void:
	super(champion_tint, team_col)
	props = SkinProps.add(self)
