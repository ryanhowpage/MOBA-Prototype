extends "res://entities/models/goobler.gd"
## Goobler in Pickle King: a cart seller in a paper crown, a king on a brined
## throne and a kingdom in a jar. New joints for the animation ("empty" means
## nothing hangs on it in that form):
##   _crown                 paper (form 1), gold (form 2), a gold wall with
##                          the lit towers of the town (form 3); it sits loose, so it may slip.
##   _stand                 what he carries on his back: the pickle cart (1), the
##                          throne (2), the jar with the kingdom in it (3).
##   _awning                on _stand: the cart's striped awning (1), the top of the
##                          throne (2), the jar's gold lid (3; the guard stands on it).
##   _wheel_l, _wheel_r     the cart's wheels, turn them round X (1; empty in 2 and 3).
##   _pickles[0..2]         pickles afloat in the cart's jars (1), the throne's
##                          glass (2) and the big jar (3). They bob by themselves.
##   _robe_top, _robe_low   the royal robe from the shoulders, two joints (1: the
##                          tails of his apron strings; 2 and 3: the robe).
##   _apron                 the cloth in front from the belt: apron (1), royal sash
##                          (2), tabard (3).
##   _guard                 the Pickler as a giant royal guard (3; empty in 1 and 2);
##                          _guard_head its head with the tall hat, _guard_arm the
##                          halberd it holds.
## The scepter is the launcher on his right arm (_launcher, its head _hook).

const BRINE := Color(0.72, 0.95, 0.30)

var _crown: Node3D
var _stand: Node3D
var _awning: Node3D
var _wheel_l: Node3D
var _wheel_r: Node3D
var _pickles: Array[Node3D] = []
var _robe_top: Node3D
var _robe_low: Node3D
var _apron: Node3D
var _guard: Node3D
var _guard_head: Node3D
var _guard_arm: Node3D


func _build() -> void:
	super()
	_crown = pivot(Vector3(0, 0.185, 0.0), head)
	_stand = pivot(Vector3(0, 0.42, -0.22), torso)
	_awning = pivot(Vector3(0, 0.40, -0.20), _stand)
	_wheel_l = pivot(Vector3(0.31, -0.20, -0.20), _stand)
	_wheel_r = pivot(Vector3(-0.31, -0.20, -0.20), _stand)
	for x in [-0.12, 0.0, 0.12]:
		_pickles.append(pivot(Vector3(x, 0.12, -0.20), _stand))
	_robe_top = pivot(Vector3(0, 0.66, -0.16), torso)
	_robe_low = pivot(Vector3(0, -0.62, -0.16), _robe_top)
	_apron = pivot(Vector3(0, 0.14, 0.21), hips)
	_guard = pivot(Vector3(0, 0.075, 0.0), _awning)
	_guard_head = pivot(Vector3(0, 0.21, 0.04), _guard)
	_guard_arm = pivot(Vector3(-0.10, 0.13, 0.04), _guard)


func _pose(delta: float) -> void:
	super(delta)
	# His jets run on brine.
	_jet_mat.emission = BRINE
	_jet_mat.albedo_color = BRINE
	_crack_mat.emission = BRINE
	_crack_mat.albedo_color = BRINE
	var run := move_blend
	for i in 3:
		_pickles[i].position.y = 0.12 + 0.018 * sin(time * 1.3 + i * 2.0)
		_pickles[i].rotation = Vector3(0.10 * sin(time * 0.9 + i), 0.3 * sin(time * 0.5 + i * 1.7), 0.14 * sin(time * 1.1 + i * 1.1))
	_wheel_l.rotation.x = gait_phase
	_wheel_r.rotation.x = gait_phase
	_robe_top.rotation = Vector3(0.16 * run + 0.04 * sin(gait_phase - 0.6) * run, 0, 0.02 * sin(time * 1.2))
	_robe_low.rotation = Vector3(0.22 * run + 0.10 * sin(gait_phase - 1.4) * run, 0, 0.03 * sin(time * 1.2 - 0.8))
	_apron.rotation.x = -0.10 * run + 0.10 * sin(gait_phase * 2.0) * run
	_crown.rotation = Vector3(0.03 * sin(gait_phase * 2.0 - 0.5) * run, 0, 0.05 * sin(gait_phase - 0.4) * run)
	_guard_head.rotation.y = 0.45 * sin(time * 0.6)
