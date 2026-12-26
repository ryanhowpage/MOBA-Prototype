extends "res://entities/models/cordon.gd"
## Unbroken Line (Flagship), a skin for Cordon: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## ghosts are see-through and grow out of nothing, so scaling a pivot down to
## 0.001 puts them away.

var _wall_l: Node3D  ## Form 2 on: the ghost shields at the left, standing in line with the real one. Slide on x to open or lock the wall.
var _wall_r: Node3D  ## The same at the right.
var _wall_l2: Node3D  ## Form 3: the outer ghost shield of each side (a child of _wall_l, _wall_r).
var _wall_r2: Node3D
var _giant: Node3D  ## Form 3: the giant knight's bust of light behind them, at its breastbone.
var _giant_head: Node3D  ## Form 3: its helmet. Turn y to look, x to nod.
var _tabard: Node3D  ## All forms: the cloth that hangs in front of the hips.
var _cloak: Node3D  ## Form 2 on: the cloak. Turn x to blow it back (positive swings it out).
var _plume: Node3D  ## Form 3: the plume on the helmet.
var _sword: Node3D  ## All forms: the sheathed sword on the left hip, at the mouth of the sheath.

var _spirit_mat: ShaderMaterial  ## What the ghosts are made of: `power` for how bright, `solid` for how much there is of them.


func _build() -> void:
	super()
	_spirit_mat = ShaderMaterial.new()
	_spirit_mat.shader = preload("res://visuals/skins/spirit_light.gdshader")
	_spirit_mat.set_shader_parameter("body", Color("A3AEC2"))
	_spirit_mat.set_shader_parameter("edge", Color("FFFFFF"))
	_wall_l = pivot(Vector3(0.5, 1.0, 0.24))
	_wall_r = pivot(Vector3(-0.42, 1.0, 0.24))
	_wall_l2 = pivot(Vector3(0.2, 0, -0.18), _wall_l)
	_wall_r2 = pivot(Vector3(-0.24, 0, -0.18), _wall_r)
	_giant = pivot(Vector3(0, 0.70, -0.44), torso)
	_giant_head = pivot(Vector3(0, 0.46, 0.0), _giant)
	_tabard = pivot(Vector3(0, 0.1, 0.17), hips)
	_cloak = pivot(Vector3(0, 0.62, -0.2), torso)
	_plume = pivot(Vector3(0, 0.2, -0.02), head)
	_sword = pivot(Vector3(0.2, 0.06, 0.04), hips)
