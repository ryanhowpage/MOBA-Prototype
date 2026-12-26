extends "res://entities/models/umbra.gd"
## Total Eclipse (Flagship), a skin for Umbra: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## sun behind his disc is on Umbra's own _halo, the cape on his _mantle.

var _disk: Node3D  ## The moon that covers his sun: slide it along X (and a little Y) across his face.
var _cape: Node3D  ## The long cape at his shoulders. rotation.x swings it back (positive).
var _cape_l: Node3D  ## Its left half, from the shoulder. rotation.y folds it round him.
var _cape_r: Node3D  ## Its right half.


func _build() -> void:
	super()
	_disk = pivot(Vector3(0, 0.02, 0.10), head)
	_cape = pivot(Vector3(0, 0.62, -0.20), torso)
	_cape_l = pivot(Vector3(0.14, -0.02, 0), _cape)
	_cape_r = pivot(Vector3(-0.14, -0.02, 0), _cape)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_cape.rotation.x = 0.30 * move_blend + 0.02 * sin(time * 1.5)
	_cape_l.rotation = Vector3(0.05 * move_blend * sin(gait_phase), 0, 0.02 * sin(time * 1.5 + 0.6))
	_cape_r.rotation = Vector3(-0.05 * move_blend * sin(gait_phase), 0, -0.02 * sin(time * 1.5 + 0.6))
