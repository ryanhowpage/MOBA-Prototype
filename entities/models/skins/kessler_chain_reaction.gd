extends "res://entities/models/kessler.gd"
## Chain Reaction, a skin for Kessler in three forms (One Satellite, Bright
## Scrap, Ring City). The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/kessler_chain_reaction.py) and rest at zero turn.
## What circles her hangs on Kessler's own _ring and _scraps: form 1 the one
## satellite on _scraps[0]; form 2 a big piece of scrap on each; form 3 a piece
## of the ruined city on each, so the ring can break up and close again.

var _bolt: Node3D  ## The one loose bolt, on a cord round her neck. Its middle.
var _dish: Node3D  ## Form 1: the dish on the back of the helmet. Form 3: the spires that crown it.
var _panel_l: Node3D  ## Form 1: the left solar panel; form 2: torn plates; form 3: the left dock tower.
var _panel_r: Node3D  ## The right one.
var _cape: Node3D  ## Forms 2 and 3: the cloak of scrap plates. Turn x to blow it back (positive).


func _build() -> void:
	super()
	_bolt = pivot(Vector3(0, 0.36, 0.185), torso)
	_dish = pivot(Vector3(0, 0.12, -0.10), head)
	_panel_l = pivot(Vector3(0.13, 0.50, -0.17), torso)
	_panel_r = pivot(Vector3(-0.13, 0.50, -0.17), torso)
	_cape = pivot(Vector3(0, 0.59, -0.16), torso)
