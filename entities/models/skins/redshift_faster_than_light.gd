extends "res://entities/models/redshift.gd"
## Faster Than Light (Flagship), a skin for Redshift: pivots and moves of its
## own. The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## The third color-split copy. The first two are Redshift's own _ghosts.
var _copy: Node3D
## Streamers of light from the shoulders: red on the left, blue on the right.
## rotation.x lifts one (positive), rotation.y swings it sideways.
var _stream_l: Node3D
var _stream_r: Node3D
## Their outer halves.
var _stream_l_low: Node3D
var _stream_r_low: Node3D


func _build() -> void:
	super()
	_copy = pivot(Vector3.ZERO)
	_stream_l = pivot(Vector3(0.13, 0.60, -0.12), torso)
	_stream_r = pivot(Vector3(-0.13, 0.60, -0.12), torso)
	_stream_l_low = pivot(Vector3(0, -0.12, -0.42), _stream_l)
	_stream_r_low = pivot(Vector3(0, -0.12, -0.42), _stream_r)
