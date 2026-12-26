extends "res://entities/models/shear.gd"
## Samurai, a skin for Shear: pivots of its own. The mesh hangs on them
## (tools/voyager_meshes/skins/shear_samurai.py).

## The gold crescent on the helmet's brow. At death it falls beside them.
var _crest: Node3D
var _cape: Node3D  ## The red war cloak. Its lower half also follows the legs a little.
## The laced shoulder guards, at the shoulders and moving with the arms.
## rotation.z lifts one off the arm (left: positive, right: negative).
var _sode_l: Node3D
var _sode_r: Node3D
var _swords: Node3D  ## The two sheathed swords at the left hip.


func _build() -> void:
	super()
	_crest = pivot(Vector3(0, 0.215, 0.175), head)
	_cape = pivot(Vector3(0, 0.62, -0.2), torso)
	_sode_l = pivot(Vector3(0.09, 0.1, 0), arm_l)
	_sode_r = pivot(Vector3(-0.09, 0.1, 0), arm_r)
	_swords = pivot(Vector3(0.24, 0.12, 0.02), hips)


func _pose(delta: float) -> void:
	super(delta)
	if dying:
		return
	# Until the animation pass: the cloak trails, the plates rattle.
	var step := sin(2.0 * gait_phase) * move_blend
	_cape.rotation = Vector3(0.04 + 0.34 * move_blend + 0.05 * step + 0.2 * attack_kick, 0, 0.03 * sin(time * 1.4))
	_sode_l.rotation.z = 0.04 * step + 0.05
	_sode_r.rotation.z = -0.04 * step - 0.05
	_swords.rotation.x = 0.05 * step
