extends "res://entities/models/regolith.gd"
## Dragonworks, a skin for Regolith: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _snout: Node3D  ## The dragon's head: snout, teeth, eyes and horns.
var _jaw: Node3D  ## Its lower jaw.
var _wing_l: Node3D  ## The left wing, at its shoulder.
var _wing_r: Node3D  ## The right one.
var _tail: Node3D  ## The tail.
## What it brings out for its recall and death (SkinProps), hidden until then.
var props := {}


func _build() -> void:
	super()
	_snout = pivot(Vector3(0, 0.72, 0.5), motion_body)
	_jaw = pivot(Vector3(0, 0.62, 0.62), motion_body)
	_wing_l = pivot(Vector3(0.36, 0.9, -0.42), motion_body)
	_wing_r = pivot(Vector3(-0.36, 0.9, -0.42), motion_body)
	_tail = pivot(Vector3(0, 0.35, -0.55), motion_body)


func setup(champion_tint: Color, team_col: Color) -> void:
	super(champion_tint, team_col)
	props = SkinProps.add(self)
