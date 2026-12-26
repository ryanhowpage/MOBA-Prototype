extends "res://entities/models/geyser.gd"
## Hot Spring Monkey, a skin for Geyser: a snow monkey in a tub that walks.
## _tag carries the bath house's sign. The vents are gone, and steam comes off
## the water (visuals/skins). The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins).

var _monkey: Node3D  ## Everything of him above the water: he can sink on Y.
var _face: Node3D  ## His head, on the neck.
var _towel: Node3D  ## The folded towel on his head.
var _paw_l: Node3D  ## His arms from the shoulder, hands hooked over the rim.
var _paw_r: Node3D
var _fruit: Array[Node3D] = []  ## Three yuzu bobbing on the water.
var _tray: Node3D  ## A tea tray, floating in front of him.
var _ladle: Node3D  ## A bucket ladle on the water behind him, its handle on the rim.


func _build() -> void:
	super()
	_monkey = pivot(Vector3(0, 0.42, -0.07), _body)
	_face = pivot(Vector3(0, 0.51, 0.03), _monkey)
	_towel = pivot(Vector3(0, 0.215, -0.02), _face)
	_paw_l = pivot(Vector3(0.21, 0.27, 0.01), _monkey)
	_paw_r = pivot(Vector3(-0.21, 0.27, 0.01), _monkey)
	for at in [Vector3(0.24, 0.44, 0.4), Vector3(-0.44, 0.44, -0.1), Vector3(0.38, 0.44, -0.27)]:
		_fruit.append(pivot(at, _body))
	_tray = pivot(Vector3(-0.09, 0.435, 0.45), _body)
	_ladle = pivot(Vector3(-0.17, 0.45, -0.47), _body)
