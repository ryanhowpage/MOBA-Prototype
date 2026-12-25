extends "res://entities/models/null.gd"
## Broken Idol, a skin for Null: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _halo: Node3D  ## The gold halo (Open Sky: the crown of light).
var _shards_l: Node3D  ## The loose slabs behind the left shoulder, later that wing.
var _shards_r: Node3D  ## The right ones.
var _mask: Node3D  ## The marble mask.
var _cape: Node3D  ## The stone sash.


func _build() -> void:
	super()
	_halo = pivot(Vector3(0, 0.05, -0.13), head)
	_shards_l = pivot(Vector3(0.2, 0.52, -0.2), torso)
	_shards_r = pivot(Vector3(-0.2, 0.52, -0.2), torso)
	_mask = pivot(Vector3(0, 0, 0.12), head)
	_cape = pivot(Vector3(0, 0.66, -0.17), torso)
