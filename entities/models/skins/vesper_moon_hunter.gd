extends "res://entities/models/vesper.gd"
## Moon Hunter, a skin for Vesper: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _moon: Node3D  ## The moon behind her.
var _cape: Node3D  ## The cape.
## What it brings out for its recall and death (SkinProps), hidden until then.
var props := {}


func _build() -> void:
	super()
	_moon = pivot(Vector3(0, 0.9, -0.55), torso)
	_cape = pivot(Vector3(0, 0.7, -0.24), torso)


func setup(champion_tint: Color, team_col: Color) -> void:
	super(champion_tint, team_col)
	props = SkinProps.add(self)
