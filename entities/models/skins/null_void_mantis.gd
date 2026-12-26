extends "res://entities/models/null.gd"
## Void Mantis, a skin for Null: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## The folding blades. The claw turns at the shoulder and carries the spined
## arm; the shear is the violet blade, hinged at the arm's far end. At rest
## both are folded, as in prayer. shear.rotation.x: positive opens the blade.
var _claw_l: Node3D
var _claw_r: Node3D
var _shear_l: Node3D
var _shear_r: Node3D
var _feeler_l: Node3D  ## Antennae, on the brow. rotation.x tips them forward.
var _feeler_r: Node3D
## Green wing covers and the violet glass wings under them, on its back.
## rotation.z opens a wing (left: positive, right: negative).
var _wing_l: Node3D
var _wing_r: Node3D
var _hind_l: Node3D
var _hind_r: Node3D
var _abdomen: Node3D  ## Hangs behind the hips. rotation.x: positive lifts it.

const SHEAR := Vector3(0.30, -0.22, 0.30)  ## Blade hinge, from the shoulder.


func _build() -> void:
	super()
	_claw_l = pivot(Vector3(0.17, 0.55, -0.02), torso)
	_claw_r = pivot(Vector3(-0.17, 0.55, -0.02), torso)
	_shear_l = pivot(SHEAR, _claw_l)
	_shear_r = pivot(SHEAR * Vector3(-1, 1, 1), _claw_r)
	_feeler_l = pivot(Vector3(0.035, 0.10, 0.05), head)
	_feeler_r = pivot(Vector3(-0.035, 0.10, 0.05), head)
	_wing_l = pivot(Vector3(0.06, 0.50, -0.14), torso)
	_wing_r = pivot(Vector3(-0.06, 0.50, -0.14), torso)
	_hind_l = pivot(Vector3(0.05, 0.47, -0.125), torso)
	_hind_r = pivot(Vector3(-0.05, 0.47, -0.125), torso)
	_abdomen = pivot(Vector3(0, 0.04, -0.09), hips)


func _pose(delta: float) -> void:
	super(delta)
	if _claw_l == null or time <= 0.0:
		return
	var live := 1.0 - ease01(death_t / 0.52) if dying else 1.0
	var run := move_blend
	var lash := maxf(attack_kick, cast_env() * sin(PI * cast_t()))
	# A mantis rocks on the spot like a leaf, and its blades never quite rest.
	var rock := sin(time * 2.2) * (1.0 - run)
	for s in [1.0, -1.0]:
		var left: bool = s > 0.0
		var pray := 0.05 * sin(time * 2.2 + 0.6 * s)
		(_claw_l if left else _claw_r).rotation = Vector3(pray + 0.22 * windup_blend - 0.42 * lash + 0.12 * run, 0.0, (0.03 * rock + 0.10 * windup_blend) * s) * live
		(_shear_l if left else _shear_r).rotation = Vector3(0.10 + 0.06 * sin(time * 1.7 + s) + 1.05 * lash, 0, 0) * live
		(_feeler_l if left else _feeler_r).rotation = Vector3(0.12 * sin(time * 3.1 + 1.7 * s) - 0.35 * run, 0, 0.08 * sin(time * 2.3 + s))
		var open := 0.04 * sin(time * 1.6) + 0.20 * run + 0.55 * lash
		(_wing_l if left else _wing_r).rotation = Vector3(0.18 * run, 0, open * s) * live
		(_hind_l if left else _hind_r).rotation = Vector3(0.10 * run + 0.03 * sin(time * 23.0) * (run + lash), 0, open * 0.8 * s) * live
	_abdomen.rotation = Vector3(0.05 * sin(time * 2.9) + 0.16 * run + 0.22 * lash, 0.06 * rock - 0.10 * step, 0) * live
