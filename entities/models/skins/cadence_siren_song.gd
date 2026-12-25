extends "res://entities/models/cadence.gd"
## Siren Song, a skin for Cadence: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _fin_l: Node3D  ## The fin at the left of the head.
var _fin_r: Node3D  ## The right one.
var _crest: Node3D  ## The fin along the top.
var _tail_fin: Node3D  ## The long fin behind the hips.
## What it brings out for its recall and death (SkinProps), hidden until then.
var props := {}


func _build() -> void:
	super()
	_fin_l = pivot(Vector3(0.14, 0, -0.02), head)
	_fin_r = pivot(Vector3(-0.14, 0, -0.02), head)
	_crest = pivot(Vector3(0, 0.08, -0.12), head)
	_tail_fin = pivot(Vector3(0, -0.1, -0.2), hips)


func setup(champion_tint: Color, team_col: Color) -> void:
	super(champion_tint, team_col)
	props = SkinProps.add(self)
