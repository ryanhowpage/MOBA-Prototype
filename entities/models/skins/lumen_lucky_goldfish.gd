extends "res://entities/models/lumen.gd"
## Lucky Goldfish, a skin for Lumen: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _tail: Node3D  ## The tail fin.
var _dorsal: Node3D  ## The back fin.
var _side_l: Node3D  ## The soft left fin.
var _side_r: Node3D  ## The right one.
var _mouth: Node3D  ## The round mouth.
var _crown: Node3D  ## The small gold crown.
## What it brings out for its recall and death (SkinProps), hidden until then.
var props := {}


func _build() -> void:
	super()
	_tail = pivot(Vector3(0, 0, -0.36), motion_body)
	_dorsal = pivot(Vector3(0, 0.3, -0.05), motion_body)
	_side_l = pivot(Vector3(0.34, -0.08, 0.05), motion_body)
	_side_r = pivot(Vector3(-0.34, -0.08, 0.05), motion_body)
	_mouth = pivot(Vector3(0, -0.22, 0.4), motion_body)
	_crown = pivot(Vector3(0, 0.38, 0.12), motion_body)


func setup(champion_tint: Color, team_col: Color) -> void:
	super(champion_tint, team_col)
	props = SkinProps.add(self)
