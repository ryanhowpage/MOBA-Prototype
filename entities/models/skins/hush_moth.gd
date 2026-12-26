extends "res://entities/models/hush.gd"
## Moth, a skin for Hush: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## Fore and hind wings, at the shoulder blades. rotation.y folds a wing back
## (left: positive, right: negative), rotation.z lifts it (left: positive).
var _wing_l: Node3D
var _wing_r: Node3D
var _hind_l: Node3D
var _hind_r: Node3D
## The feelers: the root on the brow, the outer half on the tip. rotation.x
## tips them forward (positive), rotation.z spreads them (left: negative).
var _feeler_l: Node3D
var _feeler_r: Node3D
var _feeler_tip_l: Node3D
var _feeler_tip_r: Node3D
var _ruff: Node3D  ## The fur round her neck. A little scale makes it bristle.


func _build() -> void:
	super()
	_wing_l = pivot(Vector3(0.07, 0.5, -0.13), torso)
	_wing_r = pivot(Vector3(-0.07, 0.5, -0.13), torso)
	_hind_l = pivot(Vector3(0.06, 0.4, -0.12), torso)
	_hind_r = pivot(Vector3(-0.06, 0.4, -0.12), torso)
	_feeler_l = pivot(Vector3(0.05, 0.12, 0.06), head)
	_feeler_r = pivot(Vector3(-0.05, 0.12, 0.06), head)
	_feeler_tip_l = pivot(Vector3(0.075, 0.15, 0.0), _feeler_l)
	_feeler_tip_r = pivot(Vector3(-0.075, 0.15, 0.0), _feeler_r)
	_ruff = pivot(Vector3(0, 0.55, 0), torso)


func _pose(delta: float) -> void:
	super(delta)
	if _wing_l == null or time <= 0.0:
		return
	var run := move_blend
	var busy := maxf(maxf(windup_blend, attack_kick), cast_env())
	# A slow open and close at rest, a soft flutter on the move.
	var fan := 0.10 * sin(time * 1.3) * (1.0 - run) + 0.12 * sin(time * 17.0) * run * (1.0 - busy)
	var back := 0.12 + 0.45 * run + 0.35 * busy + fan
	for s in [1.0, -1.0]:
		(_wing_l if s > 0.0 else _wing_r).rotation = Vector3(0, back * s, (0.05 * sin(time * 1.3) - 0.25 * run - 0.12 * busy) * s)
		(_hind_l if s > 0.0 else _hind_r).rotation = Vector3(0, (back * 0.9 + 0.04 * sin(time * 1.3 - 0.6)) * s, (0.04 * sin(time * 1.3 - 0.5) + 0.08 * run) * s)
		var feel := 0.06 * sin(time * 2.1 + s) + 0.18 * flourish()
		(_feeler_l if s > 0.0 else _feeler_r).rotation = Vector3(feel - 0.35 * run, 0, -0.05 * sin(time * 1.6) * s)
		(_feeler_tip_l if s > 0.0 else _feeler_tip_r).rotation = Vector3(1.4 * feel - 0.30 * run, 0, 0)
	_ruff.scale = Vector3.ONE * (1.0 + 0.015 * sin(time * 2.2) + 0.08 * busy)
