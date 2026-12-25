extends "res://entities/models/zerus.gd"
## Plague Doctor, a skin for Zerus: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## The wide black hat.
var _skirt: Node3D  ## The tail of the waxed coat.
var _cane: Node3D  ## The cane.
var _bottles: Node3D  ## The three bottles on the belt.
## What it brings out for its recall and death (SkinProps), hidden until then.
var props := {}


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.13, -0.02), head)
	_skirt = pivot(Vector3(0, 0.1, -0.12), hips)
	_cane = pivot(Vector3(0, 0, 0.08), hand_r)
	_bottles = pivot(Vector3(0, 0.0, 0.17), hips)


func setup(champion_tint: Color, team_col: Color) -> void:
	super(champion_tint, team_col)
	props = SkinProps.add(self)
