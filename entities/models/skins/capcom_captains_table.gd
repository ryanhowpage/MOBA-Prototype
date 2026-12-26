extends "res://entities/models/capcom.gd"
## Captain's Table, a skin for Capcom: a dress coat, the ship's wheel on the
## back and a parrot where the supply drone was, with the crate in its claws.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## The captain's cap, at its band.
var _wheel: Node3D  ## The ship's wheel, at its hub. rotation.z turns it.
## The coat below the belt: left and right front panels and the back, hung at the
## waist. rotation.x swings one forward or back. The lower half of each also
## follows the legs a little.
var _coat_l: Node3D
var _coat_r: Node3D
var _coat_b: Node3D
var _parrot: Node3D  ## The whole parrot, at its belly, in place of the drone. It faces +Z.
var _parrot_head: Node3D  ## At the neck.
## The wings, at the shoulders, half spread. rotation.z flaps one (left:
## positive lifts it, right: negative).
var _wing_l: Node3D
var _wing_r: Node3D
var _tail: Node3D  ## The long tail feathers. rotation.x lifts and drops them.
var _chest: Node3D  ## The crate in its claws, at the handle: it can swing or be let go.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.10, 0), head)
	_wheel = pivot(Vector3(0, 0.74, -0.36), torso)
	_coat_l = pivot(Vector3(0.15, 0.16, 0.10), hips)
	_coat_r = pivot(Vector3(-0.15, 0.16, 0.10), hips)
	_coat_b = pivot(Vector3(0, 0.16, -0.14), hips)
	_parrot = pivot(Vector3(0, 0.06, 0), _crate_spin)
	_parrot_head = pivot(Vector3(0, 0.17, 0.05), _parrot)
	_wing_l = pivot(Vector3(0.10, 0.09, 0.0), _parrot)
	_wing_r = pivot(Vector3(-0.10, 0.09, 0.0), _parrot)
	_tail = pivot(Vector3(0, -0.10, -0.10), _parrot)
	_chest = pivot(Vector3(0, -0.17, 0.02), _parrot)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var walk := minf(stride_scale, 1.0)
	_coat_l.rotation = Vector3(0.12 * walk * sin(gait_phase), 0, 0.03 + 0.04 * walk)
	_coat_r.rotation = Vector3(-0.12 * walk * sin(gait_phase), 0, -0.03 - 0.04 * walk)
	_coat_b.rotation = Vector3(0.10 + 0.28 * move_blend + 0.05 * sin(time * 1.6), 0, 0.05 * walk * sin(gait_phase - 0.6))
	if dying:
		return
	# A bird does not spin like a drone: it looks where Capcom looks.
	_crate_spin.rotation.y = 0.25 * sin(time * 0.7) + (TAU * 2.0 * ease01(cast_t()) if cast_pulse > 0.0 and cast_key == "R" else 0.0)
	var flap := sin(time * 9.0)
	_wing_l.rotation = Vector3(0, 0, 0.30 * flap)
	_wing_r.rotation = Vector3(0, 0, -0.30 * flap)
	_tail.rotation.x = 0.10 * sin(time * 9.0 - 0.9)
	_chest.rotation.x = 0.08 * sin(time * 2.4)
	_parrot_head.rotation = Vector3(0, 0.5 * sin(time * 0.9), 0.18 * sin(time * 1.7))
	# The wheel answers a little to every step and turns hard with a spell.
	_wheel.rotation.z = 0.10 * sin(time * 0.8) + 0.12 * walk * sin(gait_phase) + TAU * 0.5 * (ease01(cast_t()) * cast_env() if cast_pulse > 0.0 else 0.0)
