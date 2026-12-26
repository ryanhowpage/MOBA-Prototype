extends "res://entities/models/redshift.gd"
## Faster Than Light (Flagship), a skin for Redshift: pivots and moves of its
## own. The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## The third color-split copy. The first two are Redshift's own _ghosts.
var _copy: Node3D
## Streamers of light from the shoulders: amber on the left, violet on the right.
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
	_stream_l_low = pivot(Vector3(0, -0.20, -0.30), _stream_l)
	_stream_r_low = pivot(Vector3(0, -0.20, -0.30), _stream_r)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	# Always at least a step behind, so the first one shows when she stands.
	var back := minf(_ghosts[0].position.z, -0.27)
	_ghosts[0].position.z = back
	_ghosts[0].visible = true
	if form == 1:
		return
	# The copies split to both sides as well as back; amber on the left.
	var apart := (0.16 if form == 2 else 0.12) * (1.0 + 0.6 * move_blend)
	_ghosts[0].position.x = apart
	_ghosts[1].position.x = -apart
	_ghosts[1].position.z = back * (1.0 if form == 2 else 1.4)
	_copy.position = Vector3(0, 0, back * 1.9)
	_copy.visible = _ghosts[1].visible
	var lift := 0.35 * move_blend
	for s: Array in [[_stream_l, _stream_l_low, 1.0], [_stream_r, _stream_r_low, -1.0]]:
		s[0].rotation = Vector3(lift + 0.05 * sin(time * 2.1 + s[2]), 0.08 * s[2] * sin(time * 1.4), 0)
		s[1].rotation = Vector3(lift * 0.8 + 0.09 * sin(time * 2.1 - 0.9 + s[2]), 0.14 * s[2] * sin(time * 1.4 - 0.8), 0)
