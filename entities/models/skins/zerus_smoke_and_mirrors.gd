extends "res://entities/models/zerus.gd"
## Smoke And Mirrors, a skin for Zerus: a stage magician, then his cape turns to
## violet smoke, then a grinning smoke spirit in a floating top hat. The pivots
## hold parts of the skin's mesh
## (tools/voyager_meshes/skins/zerus_smoke_and_mirrors.py).

var _hat: Node3D  ## The top hat, in every form, standing on its brim. In the third form it floats above the head.
var _cape: Node3D  ## The opera cape on his back, in every form and in both of his shapes. Swings about X.
var _cane: Node3D  ## The cane, in every form: the knob is at the pivot, in his left hand, and the stick hangs down 0.75 m along -Y.
var _cards: Node3D  ## Playing cards that circle his waist (second and third form). Turns about Y.
var _grin: Node3D  ## The smoke spirit's grin and eyes (third form). Scale it to grin wider.
var _wisp: Node3D  ## The tail he has instead of legs (third form). Swings about X and Z.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.13, 0), head)
	_cape = pivot(Vector3(0, 0.67, -0.1), torso)
	_cane = pivot(Vector3(0, -0.04, 0.02), hand_l)
	_cards = pivot(Vector3(0, 0.16, 0), torso)
	_grin = pivot(Vector3(0, 0, 0.12), head)
	_wisp = pivot(Vector3(0, -0.02, 0), hips)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var lag := sin(gait_phase - 0.63) * move_blend
	_cape.rotation = Vector3(0.06 + 0.4 * move_blend + 0.04 * sin(time * 1.5) + 0.2 * spell, 0, 0.06 * lag + 0.04 * sin(time * 1.1))
	# The cane stays upright however the arm swings.
	_cane.rotation = Vector3(-arm_l.rotation.x - torso.rotation.x, 0, -arm_l.rotation.z * 0.8)
	_cards.rotation.y = time * 0.8
	_wisp.rotation = Vector3(0.12 + 0.5 * move_blend + 0.05 * sin(time * 1.7), 0, 0.09 * sin(time * 1.2))
	if form == 3 and not dying:
		_hat.position.y = 0.17 + 0.025 * sin(time * 1.6)
		_hat.rotation = Vector3(0.05 * sin(time * 1.1), 0, 0.09 * sin(time * 0.9))
