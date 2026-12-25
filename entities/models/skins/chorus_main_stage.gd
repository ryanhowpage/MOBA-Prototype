extends "res://entities/models/chorus.gd"
## Main Stage, a skin for Chorus: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _stack_l: Node3D  ## The left speaker stack.
var _stack_r: Node3D  ## The right one.
var _arch: Node3D  ## The lighting arch, its lamps and their beams.
var _star: Node3D  ## The star on top.
var _floor: Node3D  ## The lit round floor.
## What it brings out for its recall and death (SkinProps), hidden until then.
var props := {}


func _build() -> void:
	super()
	_stack_l = pivot(Vector3(0.56, -0.3, -0.02), motion_body)
	_stack_r = pivot(Vector3(-0.56, -0.3, -0.02), motion_body)
	_arch = pivot(Vector3(0, 0.9, -0.18), motion_body)
	_star = pivot(Vector3(0, 1.92, -0.2), motion_body)
	_floor = pivot(Vector3(0, -0.42, 0), motion_body)


func setup(champion_tint: Color, team_col: Color) -> void:
	super(champion_tint, team_col)
	props = SkinProps.add(self)
