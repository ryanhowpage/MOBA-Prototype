extends "res://entities/models/mirage.gd"
## Oasis, a skin for Mirage: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## skirt hangs on Mirage's own _robe, the lamp on _lantern (the staff's charm)
## and each copy of a form on _decoys. _tails and _hood_tip are empty.

var _gown_l: Node3D  ## Forms 2 and 3: the left half of the skirt. Hangs on the thigh.
var _gown_r: Node3D  ## The right half.
var _pack: Node3D  ## Form 1: the backpack with its bedroll, from between the shoulders.
var _cloak_l: Node3D  ## Forms 1 to 3: the left tail of the scarf, then of the water cloak. Swings about X.
var _cloak_r: Node3D  ## The right one.
var _cloak_b: Node3D  ## Forms 2 and 3: the middle of the cloak, down the back.
var _palm_l: Node3D  ## Form 2: the palm that leans over the left shoulder, from its root at the back.
var _palm_r: Node3D  ## Form 2: the one over the right shoulder.
var _pool: Node3D  ## Forms 2 and 3: the ring of water round the hem. Turns about Y.
var _palace: Node3D  ## Form 3: the palace of heat haze close behind the shoulders. May fade in width (scale X).
var _halo: Node3D  ## Form 3: the crescent pool behind the head. Turns about Z.


func _build() -> void:
	super()
	_gown_l = pivot(Vector3.ZERO, leg_l)
	_gown_r = pivot(Vector3.ZERO, leg_r)
	_pack = pivot(Vector3(0, 0.6, -0.16), torso)
	_cloak_l = pivot(Vector3(0.13, 0.68, -0.15), torso)
	_cloak_r = pivot(Vector3(-0.13, 0.68, -0.15), torso)
	_cloak_b = pivot(Vector3(0, 0.68, -0.17), torso)
	_palm_l = pivot(Vector3(0.09, 0.5, -0.2), torso)
	_palm_r = pivot(Vector3(-0.09, 0.5, -0.2), torso)
	_pool = pivot(Vector3(0, -0.86, 0), hips)
	_palace = pivot(Vector3(0, 0.3, -0.3), torso)
	_halo = pivot(Vector3(0, 0.2, -0.2), head)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var walk := minf(stride_scale, 1.0)
	var breeze := sin(time * 1.1)
	_pack.rotation = Vector3(0.05 * gait_wave(-0.5), 0, 0.03 * breeze)
	_cloak_l.rotation = Vector3(0.3 * walk + 0.05 * breeze, 0, 0.04 * sin(time * 0.8))
	_cloak_r.rotation = Vector3(0.3 * walk - 0.05 * breeze, 0, 0.04 * sin(time * 0.8 + 1.0))
	_cloak_b.rotation = Vector3(0.25 * walk + 0.04 * sin(time * 0.9), 0, 0)
	_palm_l.rotation = Vector3(0.05 * breeze, 0, 0.05 * sin(time * 0.9) - 0.08 * walk)
	_palm_r.rotation = Vector3(-0.05 * breeze, 0, 0.05 * sin(time * 0.9 + 0.7) + 0.08 * walk)
	_pool.rotation.y = fmod(time * 0.5, TAU)
	_palace.position.y = 0.3 + 0.015 * sin(time * 1.7)
	_halo.rotation.z = 0.10 * sin(time * 0.7)
