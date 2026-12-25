extends "res://entities/models/flashpoint.gd"
## Wood-Fired, a skin for Flashpoint: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).
## The heat halo is a pizza here (its topping faces +Y), so it only shows
## while a spell spins it.

var _hat: Node3D  ## The tall white hat.
var _peel: Node3D  ## The wooden peel and its pizza, at the middle of the right fist.
var _apron: Node3D  ## The checkered apron.
## The iron oven door, hinged on its right edge and shut at rest (rotation.y
## opens it, down to about -2). It only shows when a move needs it.
var _door: Node3D


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.2, 0), head)
	_peel = pivot(Vector3(0, -0.06, 0), hand_r)
	_apron = pivot(Vector3(0, 0.05, 0.36), hips)
	_door = pivot(Vector3(-0.215, 0.45, 0.395), torso)


func _pose(delta: float) -> void:
	super(delta)
	_halo.visible = false
	_door.visible = false
	if cast_pulse <= 0.0:
		return
	var t := cast_t()
	match cast_key:
		"W":
			# The pizza leaves with the shove.
			_halo.visible = t < 0.25
		"E":
			_halo.visible = true
			_halo.scale *= 0.72
		"R":
			# Tossed flat over the hat, wider with every turn.
			var up := ease01(t / 0.2) * cast_env()
			_halo.visible = true
			_halo.scale *= 0.8
			_halo.position = Vector3(0, 0.98 * up, 0.0)
			_halo.rotation = Vector3(0.12 * sin(time * 9.0), _halo_spin * 2.0, 0.12 * cos(time * 9.0))
