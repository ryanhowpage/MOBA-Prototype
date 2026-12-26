extends "res://entities/models/corvid.gd"
## Raven Court, a skin for Corvid: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).
## Her wing cloak hangs on the default _wing_l and _wing_r, so it follows the
## default wings: rotation.z lifts a wing (left: positive).

var _crown: Node3D  ## The silver crown. Rolls away when she dies.
## The mantle's outer feathers, on the shoulders and behind. rotation.z lifts
## the left (positive) and right (negative), rotation.x the back (positive).
var _mantle_l: Node3D
var _mantle_r: Node3D
var _mantle_b: Node3D
var _train: Node3D  ## The long tail feathers behind her belt.
var _cage: Node3D  ## The birdcage lantern, hung from the ring in her left fist.
var _cage_door: Node3D  ## Its little door. rotation.y opens it (negative: outward).
var _spirit: Node3D  ## The raven of light on the swing inside.


func _build() -> void:
	super()
	_crown = pivot(Vector3(0, 0.17, -0.015), head)
	_mantle_l = pivot(Vector3(0.1, 0.7, 0), torso)
	_mantle_r = pivot(Vector3(-0.1, 0.7, 0), torso)
	_mantle_b = pivot(Vector3(0, 0.7, -0.1), torso)
	_train = pivot(Vector3(0, 0.03, -0.15), hips)
	_cage = pivot(Vector3.ZERO, hand_l)
	_cage_door = pivot(Vector3(0.05, -0.27, 0.078), _cage)
	_spirit = pivot(Vector3(0, -0.27, 0), _cage)


func _pose(delta: float) -> void:
	super(delta)
	if _cage == null or time <= 0.0:
		return
	# The lantern hangs straight down whatever the arm does, a beat late.
	var turn: Basis = (hips.basis * torso.basis * arm_l.basis * hand_l.basis).orthonormalized()
	var sway := Basis.from_euler(Vector3(0.10 * sin(time * 1.9) + 0.22 * step, 0, 0.07 * sin(time * 1.3)))
	_cage.basis = turn.inverse() * sway
	_spirit.position.y = -0.27 + 0.006 * sin(time * 2.6)
	_spirit.rotation.y = 0.5 * sin(time * 0.7)
	_train.rotation = Vector3(0.10 + 0.30 * move_blend + 0.05 * sin(time * 1.6), 0, 0.10 * step)
