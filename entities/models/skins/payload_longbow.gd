extends "res://entities/models/payload.gd"
## Longbow, a skin for Payload: pivots of its own. The mesh hangs on them
## (tools/voyager_meshes/skins/payload_longbow.py). The bow sits on _rifle:
## its grip and arrow run along _rifle's -Y, its limbs along Z.

## The string where the right hand holds it. position.y pulls it back
## (positive, 0.12 is a full draw) or lets it go straight (-0.16).
var _nock: Node3D
var _arrow: Node3D  ## The arrow on the string, at its nock. Hide it for a moment after a shot.
## The bow's limbs, at the grip. rotation.x bends one back (upper: positive,
## lower: negative).
var _limb_u: Node3D
var _limb_d: Node3D
var _cape: Node3D  ## The long cloak. Its lower half also follows the legs a little.
var _quiver: Node3D  ## The quiver on her right shoulder blade, at its strap.
var _hood: Node3D  ## The tip of the hood.


func _build() -> void:
	super()
	_limb_u = pivot(Vector3(0, -0.4, 0.06), _rifle)
	_limb_d = pivot(Vector3(0, -0.4, 0.06), _rifle)
	_nock = pivot(Vector3(0, 0, 0.06), _rifle)
	_arrow = pivot(Vector3(0, 0, 0.06), _rifle)
	_cape = pivot(Vector3(0, 0.6, -0.17), torso)
	_quiver = pivot(Vector3(-0.1, 0.6, -0.26), torso)
	_hood = pivot(Vector3(0, 0.2, -0.12), head)


func _pose(delta: float) -> void:
	super(delta)
	if dying:
		return
	# Until the animation pass: the string snaps on a shot and draws back again.
	var step := sin(2.0 * gait_phase) * move_blend
	var loosed := clampf(attack_kick * 1.6, 0.0, 1.0)
	_nock.position.y = lerpf(0.1 * windup_blend, -0.15, loosed)
	_arrow.position.y = _nock.position.y
	_arrow.visible = loosed < 0.35
	_cape.rotation = Vector3(0.03 + 0.32 * move_blend + 0.05 * step, 0, 0.03 * sin(time * 1.2))
	_quiver.rotation.z = 0.04 * step
	_hood.rotation.x = 0.12 * move_blend + 0.03 * sin(time * 1.5)


func on_revive() -> void:
	super()
	_arrow.visible = true
