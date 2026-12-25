extends "res://entities/models/umbra.gd"
## The Count, a skin for Umbra: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _collar: Node3D  ## The tall collar, both layers.
var _wing_l: Node3D  ## The left bat wing, at its shoulder.
var _wing_r: Node3D  ## The right one.
var _cape: Node3D  ## The cape.
## What it brings out for its recall and death (SkinProps), hidden until then.
var props := {}


func _build() -> void:
	super()
	_collar = pivot(Vector3(0, 0.6, -0.2), torso)
	_wing_l = pivot(Vector3(0.2, 0.5, -0.34), torso)
	_wing_r = pivot(Vector3(-0.2, 0.5, -0.34), torso)
	_cape = pivot(Vector3(0, 0.6, -0.3), torso)


func setup(champion_tint: Color, team_col: Color) -> void:
	super(champion_tint, team_col)
	props = SkinProps.add(self)
