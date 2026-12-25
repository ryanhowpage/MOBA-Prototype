extends "res://entities/models/orrery.gd"
## Music Box Ballerina, a skin for Orrery: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _skirt: Node3D  ## The layered skirt.
var _crown: Node3D  ## The small gold crown.
var _bow: Node3D  ## The bow at her back.
## What it brings out for its recall and death (SkinProps), hidden until then.
var props := {}


func _build() -> void:
	super()
	_skirt = pivot(Vector3(0, 0.1, 0), hips)
	_crown = pivot(Vector3(0, 0.2, 0.02), head)
	_bow = pivot(Vector3(0, 0.12, -0.2), torso)


func setup(champion_tint: Color, team_col: Color) -> void:
	super(champion_tint, team_col)
	props = SkinProps.add(self)
